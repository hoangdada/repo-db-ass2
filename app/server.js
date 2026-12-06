const { once } = require('node:events');
const { join } = require('node:path');
const express = require('express');
const { createDbPool, assertDatabaseProcedures, sql } = require('./db');
const input = require('./input');
const queries = require('./queries');

const submitStatuses = ['ON_TIME', 'LATE'];
const gradeStatuses = ['GRADED', 'UNGRADED'];
const sortOptions = ['SUBMIT_DESC', 'SUBMIT_ASC', 'SCORE_DESC', 'SCORE_ASC', 'TITLE_ASC', 'TITLE_DESC'];
const constraintErrors = new Set([515, 547, 2601, 2627, 2628, 3609, 8152]);

function submissionKey(pool, submissionId, fields, idParameter = 'Submission_ID') {
  return pool.request()
    .input(idParameter, sql.SmallInt, input.integer(submissionId, 'id'))
    .input('Assignment_ID', sql.SmallInt, input.integer(fields.assignmentId, 'assignmentId'))
    .input('Student_ID', sql.SmallInt, input.integer(fields.studentId, 'studentId'));
}

function cleanSqlMessage(message) {
  return message.replace(/^(?:\[Microsoft\]|\[ODBC Driver [^\]]+\]|\[SQL Server\])+/i, '').trim();
}

async function executeProcedure(request, name) {
  const info = [];
  request.on('info', ({ message }) => {
    if (message) info.push(cleanSqlMessage(message));
  });
  const { recordset } = await request.execute(name);
  return { data: recordset ?? null, info };
}

function createApp(pool) {
  const app = express();
  app.use(express.json());

  app.get('/api/lookups', async (req, res) => {
    const { recordsets } = await pool.request().query(queries.lookups);
    const [students, courses, semesterRows, departments, assignments] = recordsets;
    const semesters = semesterRows.map(({ semester }) => semester);
    res.json({ data: { students, courses, semesters, departments, assignments }, info: [] });
  });

  app.get('/api/submissions', async (req, res) => {
    const query = req.query;
    const request = pool.request()
      .input('Course_Code', sql.Char(6), input.filterText(query.courseCode, 'courseCode', 6))
      .input('Semester', sql.VarChar(10), input.semester(query.semester))
      .input('Assignment_ID', sql.SmallInt, input.optionalInteger(query.assignmentId, 'assignmentId'))
      .input('Student_ID', sql.SmallInt, input.optionalInteger(query.studentId, 'studentId'))
      .input('Keyword', sql.NVarChar(250), input.filterText(query.keyword, 'keyword', 250))
      .input('Submit_Status', sql.VarChar(10), input.choice(query.submitStatus, 'submitStatus', submitStatuses))
      .input('Grade_Status', sql.VarChar(10), input.choice(query.gradeStatus, 'gradeStatus', gradeStatuses))
      .input('Sort_By', sql.VarChar(20), input.choice(query.sortBy, 'sortBy', sortOptions) ?? 'SUBMIT_DESC');
    const { data, info } = await executeProcedure(request, 'dbo.sp_SearchSubmissions');
    res.json({ data: data.map((row) => ({ ...row, File_Urls: JSON.parse(row.File_Urls) })), info });
  });

  app.post('/api/submissions', async (req, res) => {
    const body = req.body ?? {};
    const fileUrls = input.attachmentUrls(body.fileUrls);
    const request = pool.request()
      .input('Assignment_ID', sql.SmallInt, input.integer(body.assignmentId, 'assignmentId'))
      .input('Student_ID', sql.SmallInt, input.integer(body.studentId, 'studentId'))
      .input('Title', sql.NVarChar(250), input.text(body.title, 'title', 250))
      .input('Submit_Time', sql.DateTime2, input.submitTime(body.submitTime))
      .input('File_Url', sql.VarChar(300), input.text(body.fileUrl, 'fileUrl', 300) || null);
    if (fileUrls !== null) request.input('File_Urls', sql.NVarChar(sql.MAX), JSON.stringify(fileUrls));
    const { data: [submission], info } = await executeProcedure(request, 'dbo.sp_InsertSubmission');
    res.json({ data: submission, info });
  });

  app.put('/api/submissions/:id', async (req, res) => {
    const body = req.body ?? {};
    const fileUrls = input.attachmentUrls(body.fileUrls);
    const request = submissionKey(pool, req.params.id, body)
      .input('New_title', sql.NVarChar(250), input.text(body.newTitle, 'newTitle', 250))
      .input('File_Url', sql.VarChar(300), input.text(body.fileUrl, 'fileUrl', 300) || null);
    if (fileUrls !== null) request.input('File_Urls', sql.NVarChar(sql.MAX), JSON.stringify(fileUrls));
    res.json(await executeProcedure(request, 'dbo.sp_UpdateSubmission'));
  });

  app.delete('/api/submissions/:id', async (req, res) => {
    const request = submissionKey(pool, req.params.id, req.query, 'ID');
    res.json(await executeProcedure(request, 'dbo.sp_DeleteSubmission'));
  });

  app.post('/api/submissions/:id/grade', async (req, res) => {
    const body = req.body ?? {};
    const request = submissionKey(pool, req.params.id, body)
      .input('Final_Score', sql.Decimal(4, 2), input.score(body.finalScore, 'finalScore', -99.99, 99.99));
    res.json(await executeProcedure(request, 'dbo.sp_GradeSubmission'));
  });

  app.get('/api/reports/assignment-stats', async (req, res) => {
    const query = req.query;
    const minAvgScore = input.isBlank(query.minAvgScore) ? null : input.score(query.minAvgScore, 'minAvgScore', 0, 10);
    const request = pool.request()
      .input('Department_ID', sql.SmallInt, input.optionalInteger(query.departmentId, 'departmentId'))
      .input('Course_Code', sql.Char(6), input.filterText(query.courseCode, 'courseCode', 6))
      .input('Semester', sql.VarChar(10), input.semester(query.semester))
      .input('Min_Submissions', sql.Int, input.optionalInteger(query.minSubmissions, 'minSubmissions', 0, 2147483647) ?? 0)
      .input('Min_Late_Count', sql.Int, input.optionalInteger(query.minLateCount, 'minLateCount', 0, 2147483647) ?? 0)
      .input('Min_Avg_Score', sql.Decimal(4, 2), minAvgScore);
    res.json(await executeProcedure(request, 'dbo.sp_ReportAssignmentSubmissionStats'));
  });

  app.get('/api/students/:id/summary', async (req, res) => {
    const { recordset: [data] } = await pool.request()
      .input('Student_ID', sql.SmallInt, input.integer(req.params.id, 'id'))
      .input('Course_Code', sql.Char(6), input.filterText(req.query.courseCode, 'courseCode', 6) ?? 'CO2013')
      .input('Semester', sql.VarChar(10), input.semester(req.query.semester) ?? '261')
      .query(queries.studentSummary);
    if (!data) return res.status(404).json({ error: 'Student not found.' });
    res.json({ data, info: [] });
  });

  app.use('/api', (req, res) => res.status(404).json({ error: 'API route not found.' }));
  app.use(express.static(join(__dirname, 'public')));
  app.use((error, req, res, next) => {
    if (res.headersSent) return next(error);
    if (error instanceof input.InputError || error.code === 'EPARAM') {
      return res.status(400).json({ error: error.message });
    }
    if (error.type === 'entity.parse.failed') {
      return res.status(400).json({ error: 'The request body must be valid JSON.' });
    }
    if (error.type === 'entity.too.large') {
      return res.status(413).json({ error: 'The request body is too large.' });
    }

    const sqlError = [...(error.precedingErrors ?? []), error]
      .find(({ number }) => number >= 50000 || constraintErrors.has(number));
    if (sqlError) {
      return res.status(400).json({ error: cleanSqlMessage(sqlError.message) });
    }

    console.error(error);
    res.status(500).json({ error: 'The request could not be completed. Try again.' });
  });
  return app;
}

async function start() {
  require('dotenv').config({ path: join(__dirname, '.env'), quiet: true });
  const pool = createDbPool();
  try {
    await pool.connect();
    await assertDatabaseProcedures(pool);
    const port = Number(process.env.PORT ?? 3000);
    const server = createApp(pool).listen(port, '127.0.0.1');
    await once(server, 'listening');
    console.log(`http://127.0.0.1:${server.address().port}`);
  } catch (error) {
    await pool.close();
    throw error;
  }
}

start().catch((error) => {
  console.error('Could not start the API:', error.message);
  process.exitCode = 1;
});
