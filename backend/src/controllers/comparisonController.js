const service = require('../services/comparisonService');

async function getComparison(req, res, next) {
  try {
    const codes = req.sa2Codes;
    const data = await service.getComparison(codes);

    if (data.areas.length === 0) {
      return res.status(404).json({
        error: 'No areas found for the supplied SA2 codes',
      });
    }
    if (data.areas.length !== codes.length) {
      const found = new Set(data.areas.map(a => a.sa2_code));
      const missing = codes.filter(c => !found.has(c));
      return res.status(404).json({
        error: 'One or more SA2 codes did not match any area',
        missing,
      });
    }

    res.json(data);
  } catch (err) {
    next(err);
  }
}

module.exports = { getComparison };
