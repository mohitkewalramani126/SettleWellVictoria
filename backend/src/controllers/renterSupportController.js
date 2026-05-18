const service = require('../services/renterSupportService');

async function postEligibility(req, res, next) {
  try {
    const data = await service.findEligible(req.body);
    res.json(data);
  } catch (err) {
    next(err);
  }
}

async function getPrograms(req, res, next) {
  try {
    const region = req.query.region ? String(req.query.region) : null;
    const type   = req.query.type   ? String(req.query.type)   : null;

    const ALLOWED_REGIONS = ['national', 'victoria'];
    const ALLOWED_TYPES   = ['financial', 'housing', 'legal', 'social'];

    if (region && !ALLOWED_REGIONS.includes(region) && !region.startsWith('lga:')) {
      return res.status(400).json({
        error: `region must be one of: ${ALLOWED_REGIONS.join(', ')} or "lga:<code>"`,
      });
    }
    if (type && !ALLOWED_TYPES.includes(type)) {
      return res.status(400).json({
        error: `type must be one of: ${ALLOWED_TYPES.join(', ')}`,
      });
    }

    const programs = await service.listPrograms({ region, type });
    res.json({ region: region || 'all', type: type || 'all', programs });
  } catch (err) {
    next(err);
  }
}

module.exports = { postEligibility, getPrograms };
