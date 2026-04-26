const db = require('../db');
const { POSTCODE_RE } = require('../middleware/validate');

// sa2_profile has no lga_name column - LGA info lives in lga_dimension and is
// linked through correspondence_sa2_lga. Both queries below use a LATERAL
// subquery to pick the dominant LGA (highest population_ratio) for each SA2.
//
// Postcodes are returned as a sorted array per SA2, sourced from
// sa2_postcode_map. The legacy single-value `postcode` field stays in the
// payload for any caller that still reads it, but the array is the truth.
// This is the Iter 2 carry-over fix for the "Carlton shows as 3000" issue.

async function searchAreas(req, res, next) {
  try {
    const q = req.query.q.trim();
    const isPostcode = POSTCODE_RE.test(q);

    let result;

    if (isPostcode) {
      // Join through sa2_postcode_map, then resolve dominant LGA and
      // aggregate every postcode mapped to each hit.
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name, p.postcode,
                lga.lga_code, lga.lga_name,
                pcs.postcodes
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
         LEFT JOIN LATERAL (
           SELECT array_agg(postcode ORDER BY postcode) AS postcodes
           FROM sa2_postcode_map
           WHERE sa2_code = p.sa2_code
         ) pcs ON true
         WHERE pm.postcode = $1
         ORDER BY p.sa2_name
         LIMIT 10`,
        [q]
      );
    } else {
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name, p.postcode,
                lga.lga_code, lga.lga_name,
                pcs.postcodes
         FROM sa2_profile p
         LEFT JOIN LATERAL (
           SELECT ld.lga_code, ld.lga_name
           FROM correspondence_sa2_lga c
           JOIN lga_dimension ld ON ld.lga_code = c.lga_code
           WHERE c.sa2_code = p.sa2_code
           ORDER BY c.population_ratio DESC
           LIMIT 1
         ) lga ON true
         LEFT JOIN LATERAL (
           SELECT array_agg(postcode ORDER BY postcode) AS postcodes
           FROM sa2_postcode_map
           WHERE sa2_code = p.sa2_code
         ) pcs ON true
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
