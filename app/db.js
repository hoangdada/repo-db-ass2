const sql = require('mssql/msnodesqlv8');

function createDbPool() {
  const pool = new sql.ConnectionPool({
    server: process.env.DB_SERVER || 'localhost',
    database: process.env.DB_NAME || 'bk_db_ass2',
    driver: process.env.DB_DRIVER || 'ODBC Driver 17 for SQL Server',
    options: {
      trustedConnection: true,
      trustServerCertificate: true,
      useUTC: true,
    },
  });

  pool.on('error', (error) => {
    console.error('SQL Server pool error:', error.message);
  });

  return pool;
}

async function assertDatabaseProcedures(pool) {
  const { recordset: [schema] } = await pool.request().query(`
    SELECT DB_NAME() AS databaseName,
      CASE WHEN EXISTS (
        SELECT 1 FROM sys.parameters
        WHERE object_id = OBJECT_ID(N'dbo.sp_InsertSubmission') AND name = N'@File_Urls'
      ) AND EXISTS (
        SELECT 1 FROM sys.parameters
        WHERE object_id = OBJECT_ID(N'dbo.sp_UpdateSubmission') AND name = N'@File_Urls'
      ) AND EXISTS (
        SELECT 1
        FROM sys.dm_exec_describe_first_result_set_for_object(OBJECT_ID(N'dbo.sp_SearchSubmissions'), 0)
        WHERE name = N'File_Urls'
      ) AND 2 = (
        SELECT COUNT(*)
        FROM sys.dm_exec_describe_first_result_set_for_object(OBJECT_ID(N'dbo.sp_ReportAssignmentSubmissionStats'), 0)
        WHERE name IN (N'Total_Reviews_Given', N'Expected_Reviews')
      ) THEN 1 ELSE 0 END AS proceduresReady;
  `);
  if (!schema.proceduresReady) {
    throw new Error(`Database "${schema.databaseName}" needs updated submission and review procedures. Apply 04_procedures_2.1.sql and 06_procedures_2.3.sql to the configured database, then restart the app.`);
  }
}

module.exports = { createDbPool, assertDatabaseProcedures, sql };
