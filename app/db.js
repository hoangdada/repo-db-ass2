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

module.exports = { createDbPool, sql };
