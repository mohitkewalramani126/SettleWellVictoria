const db = require('../db');

async function getAreaProfile(req, res, next) {
  try {
    const { sa2_code } = req.params;

    const result = await db.query(
      'SELECT * FROM sa2_profile WHERE sa2_code = $1',
      [sa2_code]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Area not found' });
    }

    res.json(result.rows[0]);
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaProfile };
