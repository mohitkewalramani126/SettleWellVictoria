const db = require('../db');
const { POSTCODE_RE } = require('../middleware/validate');

// Postcodes live in sa2_postcode_map (area-weighted dominant per
// Yash's pipeline). LGA codes live in sa2_lga_map; LGA names live
// in lga_dimension since migration 029 dropped the denormalised
// lga_name column from sa2_lga_map. Both are joined per-row here so
// the response shape stays the same for the frontend (sa2_code,
// sa2_name, postcode, postcodes[], lga_code, lga_name).

async function searchAreas(req, res, next) {
  try {
    const q = req.query.q.trim();
    const isPostcode = POSTCODE_RE.test(q);

    let result;

    if (isPostcode) {
      result = await db.query(
        `SELECT p.sa2_code, p.sa2_name,
                slm.lga_code, ld.lga_name,
                pcs.postcodes,
                pcs.postcodes[1] AS postcode
         FROM sa2_postcode_map pm
         JOIN sa2_profile p ON p.sa2_code = pm.sa2_code
         LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
         LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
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
        `SELECT p.sa2_code, p.sa2_name,
                slm.lga_code, ld.lga_name,
                pcs.postcodes,
                pcs.postcodes[1] AS postcode
         FROM sa2_profile p
         LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
         LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
         LEFT JOIN LATERAL (
           SELECT array_agg(postcode ORDER BY postcode) AS postcodes
           FROM sa2_postcode_map
           WHERE sa2_code = p.sa2_code
         ) pcs ON true
         WHERE p.sa2_name ILIKE $1
            OR ld.lga_name ILIKE $1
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
