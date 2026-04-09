require('dotenv').config({ path: require('path').join(__dirname, '../.env') });
const { Pool } = require('pg');
const fs = require('fs');
const path = require('path');

const file = process.argv[2];
if (!file) {
  console.error('Usage: node scripts/applySQL.js <path-to-sql-file>');
  process.exit(1);
}

const sqlPath = path.resolve(file);
if (!fs.existsSync(sqlPath)) {
  console.error(`File not found: ${sqlPath}`);
  process.exit(1);
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: false,
});

async function run() {
  const sql = fs.readFileSync(sqlPath, 'utf8');
  try {
    await pool.query(sql);
    console.log(`Applied: ${path.basename(sqlPath)}`);
  } catch (err) {
    console.error(`Failed: ${err.message}`);
    process.exit(1);
  } finally {
    await pool.end();
  }
}

run();
