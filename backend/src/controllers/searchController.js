const db = require('../db');
const { POSTCODE_RE } = require('../middleware/validate');

// Columns we'd like to return if they exist in sa2_profile.
// Yash's data load may have used a different schema than our migration,
// so we introspect once and adapt rather than crashing on a missing column.
// This gets resolved the first time search runs, then cached for the process.
let resolvedColumns = null;

async function resolveAvailableColumns() {
  if (resolvedColumns) return resolvedColumns;

  const result = await db.query(`
    SELECT column_name
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name   = 'sa2_profile'
      AND column_name  IN ('sa2_code', 'sa2_name', 'lga_name', 'lga_code', 'postcode')
  `);

  const found = new Set(result.rows.map(r => r.column_name));

  resolvedColumns = {
    // These are absolutely required - if they're missing the table is broken
    hasSa2Code:  found.has('sa2_code'),
    hasSa2Name:  found.has('sa2_name'),
    // These are optional - we degrade gracefully if absent
    hasLgaName:  found.has('lga_name'),
    hasLgaCode:  found.has('lga_code'),
    hasPostcode: found.has('postcode'),
  };

  // Log once on first call so Anmol can see what Yash's schema actually has
  const missing = Object.entries(resolvedColumns)
    .filter(([, v]) => !v)
    .map(([k]) => k.replace('has', '').toLowerCase());

  if (missing.length > 0) {
    console.warn(
      `[search] sa2_profile is missing columns: ${missing.join(', ')}. ` +
      'Results will omit these fields until the schema is updated.'
    );
  }

  return resolvedColumns;
}

// Builds the SELECT list based on what the DB actually has.
// Always includes sa2_code and sa2_name. Optional columns get NULL placeholders
// so the frontend always receives the same shape even when data is missing.
function buildSelectList(cols) {
  const parts = ['sa2_code', 'sa2_name'];
  parts.push(cols.hasLgaName  ? 'lga_name'  : "NULL AS lga_name");
  parts.push(cols.hasLgaCode  ? 'lga_code'  : "NULL AS lga_code");
  parts.push(cols.hasPostcode ? 'postcode'  : "NULL AS postcode");
  return parts.join(', ');
}

async function searchAreas(req, res, next) {
  try {
    const q = req.query.q.trim();
    const isPostcode = POSTCODE_RE.test(q);

    // Resolve actual DB columns (cached after first call)
    const cols = await resolveAvailableColumns();
    const select = buildSelectList(cols);

    let result;

    if (isPostcode) {
      // Postcode search joins sa2_postcode_map.
      // If the postcode column doesn't exist on sa2_profile we still use
      // the map table which has its own postcode column.
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name,
                ${cols.hasLgaName  ? 'p.lga_name'  : 'NULL AS lga_name'},
                ${cols.hasLgaCode  ? 'p.lga_code'  : 'NULL AS lga_code'},
                ${cols.hasPostcode ? 'p.postcode'  : 'pm.postcode AS postcode'}
         FROM sa2_profile p
         JOIN sa2_postcode_map pm ON pm.sa2_code = p.sa2_code
         WHERE pm.postcode = $1
         ORDER BY p.sa2_name
         LIMIT 10`,
        [q]
      );
    } else {
      // Name/LGA search. Only include lga_name in the WHERE clause if the
      // column actually exists - that was the cause of the original crash.
      const whereClause = cols.hasLgaName
        ? 'sa2_name ILIKE $1 OR lga_name ILIKE $1'
        : 'sa2_name ILIKE $1';

      result = await db.query(
        `SELECT ${select}
         FROM sa2_profile
         WHERE ${whereClause}
         ORDER BY sa2_name
         LIMIT 10`,
        [`%${q}%`]
      );
    }

    res.json(result.rows);
  } catch (err) {
    next(err);
  }
}

// Expose the column resolver so the health check or area controller can
// call it at startup to warm the cache before the first real request.
module.exports = { searchAreas, resolveAvailableColumns };
