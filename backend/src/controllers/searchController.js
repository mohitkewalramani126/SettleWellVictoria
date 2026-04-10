const db = require('../db');
const { POSTCODE_RE } = require('../middleware/validate');

async function searchAreas(req, res, next) {
  try {
    const q = req.query.q.trim();
    const isPostcode = POSTCODE_RE.test(q);

    let result;

    if (isPostcode) {
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name, p.lga_name, p.postcode
         FROM sa2_profile p
         JOIN sa2_postcode_map pm ON pm.sa2_code = p.sa2_code
         WHERE pm.postcode = $1
         ORDER BY p.sa2_name
         LIMIT 10`,
        [q]
      );
    } else {
      result = await db.query(
        `SELECT sa2_code, sa2_name, lga_name, postcode
         FROM sa2_profile
         WHERE sa2_name ILIKE $1
            OR lga_name ILIKE $1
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

module.exports = { searchAreas };
