const db = require('../db');
const { POSTCODE_RE } = require('../middleware/validate');

// sa2_profile has no lga_name column - LGA info lives in lga_dimension and is
// linked through correspondence_sa2_lga. Both queries below use a LATERAL
// subquery to pick the dominant LGA (highest population_ratio) for each SA2.

async function searchAreas(req, res, next) {
  try {
    const q = req.query.q.trim();
    const isPostcode = POSTCODE_RE.test(q);

    let result;

    if (isPostcode) {
      // Join through sa2_postcode_map, then resolve dominant LGA for each hit.
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name, pm.postcode,
                lga.lga_code, lga.lga_name
         FROM sa2_postcode_map pm
         JOIN sa2_profile p ON p.sa2_code = pm.sa2_code
         LEFT JOIN LATERAL (
           SELECT ld.lga_code, ld.lga_name
           FROM correspondence_sa2_lga c
           JOIN lga_dimension ld ON ld.lga_code = c.lga_code
           WHERE c.sa2_code = p.sa2_code
           ORDER BY c.population_ratio DESC
           LIMIT 1
         ) lga ON true
         WHERE pm.postcode = $1
         ORDER BY p.sa2_name
         LIMIT 10`,
        [q]
      );
    } else {
      // Name search across sa2_name. Also checks lga_name so typing "Ballarat"
      // returns all SA2s within that LGA, not just those with it in their name.
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name, p.postcode,
                lga.lga_code, lga.lga_name
         FROM sa2_profile p
         LEFT JOIN LATERAL (
           SELECT ld.lga_code, ld.lga_name
           FROM correspondence_sa2_lga c
           JOIN lga_dimension ld ON ld.lga_code = c.lga_code
           WHERE c.sa2_code = p.sa2_code
           ORDER BY c.population_ratio DESC
           LIMIT 1
         ) lga ON true
         WHERE p.sa2_name ILIKE $1
            OR lga.lga_name ILIKE $1
         ORDER BY p.sa2_name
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
