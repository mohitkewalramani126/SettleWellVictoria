const db = require('../db');

async function searchAreas(req, res, next) {
  try {
    const { q } = req.query;

    if (!q || q.trim().length < 2) {
      return res.status(400).json({ error: 'Search query must be at least 2 characters' });
    }

    const result = await db.query(
      `SELECT sa2_code, sa2_name, lga_name
       FROM sa2_profile
       WHERE sa2_name ILIKE $1
          OR lga_name ILIKE $1
       ORDER BY sa2_name
       LIMIT 10`,
      [`%${q.trim()}%`]
    );

    res.json(result.rows);
  } catch (err) {
    next(err);
  }
}

module.exports = { searchAreas };
