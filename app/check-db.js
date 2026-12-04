require('dotenv').config({ quiet: true });

const { createDbPool, assertAttachmentProcedures, sql } = require('./db');

async function checkDatabase() {
  const pool = createDbPool();

  try {
    await pool.connect();
    await assertAttachmentProcedures(pool);
    const { recordset: [database] } = await pool.request().query(`
      SELECT
        DB_NAME() AS databaseName,
        CONNECTIONPROPERTY('auth_scheme') AS authentication,
        (SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0) AS procedureCount,
        (SELECT COUNT(*) FROM sys.objects WHERE type IN ('FN', 'IF', 'TF') AND is_ms_shipped = 0) AS functionCount;
    `);

    const { recordset: submissions } = await pool.request()
      .input('Sort_By', sql.VarChar(20), 'SUBMIT_DESC')
      .execute('dbo.sp_SearchSubmissions');

    console.log(JSON.stringify({
      ...database,
      submissionCount: submissions.length,
    }, null, 2));
  } finally {
    await pool.close();
  }
}

checkDatabase().catch((error) => {
  console.error('SQL Server check failed:', error.message);
  process.exitCode = 1;
});
