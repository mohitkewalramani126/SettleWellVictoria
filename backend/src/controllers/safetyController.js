const service = require('../services/safetyService');

async function getAreaSafety(req, res, next) {
  try {
    const { sa2_code } = req.params;
    const data = await service.getAreaSafety(sa2_code);
    if (!data) {
      return res.status(404).json({ error: 'Area not found' });
    }
    res.json(data);
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaSafety };
