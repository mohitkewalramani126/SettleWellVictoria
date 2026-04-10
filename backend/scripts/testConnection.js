require('dotenv').config({ path: require('path').join(__dirname, '../.env') });
const { Pool } = require('pg');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: false,
  connectionTimeoutMillis: 5000,
});

async function run() {
  let client;
  try {
    client = await pool.connect();
    console.log('DB connection: OK');

    const pg = await client.query('SELECT version()');
    console.log('PostgreSQL:', pg.rows[0].version.split(' ').slice(0, 2).join(' '));

    const postgis = await client.query('SELECT PostGIS_Version()');
    console.log('PostGIS:', postgis.rows[0].postgis_version.trim());
  } catch (err) {
    if (err.message.includes('function postgis_version')) {
      console.error('PostGIS is not installed on this database. Run: CREATE EXTENSION postgis;');
    } else {
      console.error('Connection failed:', err.message);
    }
    process.exit(1);
  } finally {
    if (client) client.release();
    await pool.end();
  }
}

run();
