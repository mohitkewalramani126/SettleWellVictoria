const SA2_CODE_RE = /^\d{9}$/;
const POSTCODE_RE = /^\d{4}$/;

function validateSA2Code(req, res, next) {
  const { sa2_code } = req.params;
  if (!SA2_CODE_RE.test(sa2_code)) {
    return res.status(400).json({ error: 'SA2 code must be a 9-digit number' });
  }
  next();
}

function validateSearchQuery(req, res, next) {
  const { q } = req.query;
  if (!q || q.trim().length < 2) {
    return res.status(400).json({ error: 'Search query must be at least 2 characters' });
  }
  if (q.trim().length > 100) {
    return res.status(400).json({ error: 'Search query too long' });
  }
  next();
}

function validateComparisonCodes(req, res, next) {
  const raw = (req.query.codes || '').trim();
  if (!raw) {
    return res.status(400).json({
      error: 'Provide between 2 and 4 SA2 codes via ?codes=',
    });
  }
  const codes = raw.split(',').map(s => s.trim()).filter(Boolean);
  if (codes.length < 2 || codes.length > 4) {
    return res.status(400).json({
      error: 'Provide between 2 and 4 SA2 codes via ?codes=',
    });
  }
  if (!codes.every(c => SA2_CODE_RE.test(c))) {
    return res.status(400).json({
      error: 'Each SA2 code must be a 9-digit number',
    });
  }
  if (new Set(codes).size !== codes.length) {
    return res.status(400).json({
      error: 'Duplicate SA2 codes are not allowed',
    });
  }
  req.sa2Codes = codes;
  next();
}

const INCOME_SOURCES = ['age_pension', 'part_pension_super', 'custom'];
const TENANCY_TYPES  = ['private_rental', 'community_housing', 'rooming_house', 'other'];
const HOUSEHOLD_TYPES = ['single', 'couple'];

function isFiniteNumber(v) {
  return typeof v === 'number' && Number.isFinite(v);
}

function validateRenterEligibility(req, res, next) {
  const body = req.body || {};
  const {
    income_source,
    weekly_income,
    weekly_rent,
    tenancy_type,
    sa2_code,
    user_age,
    is_aboriginal,
    household_type,
  } = body;

  if (!INCOME_SOURCES.includes(income_source)) {
    return res.status(400).json({
      error: `income_source must be one of: ${INCOME_SOURCES.join(', ')}`,
    });
  }
  if (!isFiniteNumber(weekly_income) || weekly_income < 0 || weekly_income > 5000) {
    return res.status(400).json({
      error: 'weekly_income must be a number between 0 and 5000',
    });
  }
  if (!isFiniteNumber(weekly_rent) || weekly_rent < 0 || weekly_rent > 2000) {
    return res.status(400).json({
      error: 'weekly_rent must be a number between 0 and 2000',
    });
  }
  if (!TENANCY_TYPES.includes(tenancy_type)) {
    return res.status(400).json({
      error: `tenancy_type must be one of: ${TENANCY_TYPES.join(', ')}`,
    });
  }
  if (!SA2_CODE_RE.test(String(sa2_code || ''))) {
    return res.status(400).json({
      error: 'sa2_code must be a 9-digit number',
    });
  }
  if (user_age != null && (!isFiniteNumber(user_age) || user_age < 0 || user_age > 130)) {
    return res.status(400).json({ error: 'user_age must be between 0 and 130' });
  }
  if (is_aboriginal != null && typeof is_aboriginal !== 'boolean') {
    return res.status(400).json({ error: 'is_aboriginal must be true or false' });
  }
  if (household_type != null && !HOUSEHOLD_TYPES.includes(household_type)) {
    return res.status(400).json({
      error: `household_type must be one of: ${HOUSEHOLD_TYPES.join(', ')}`,
    });
  }

  next();
}

module.exports = {
  validateSA2Code,
  validateSearchQuery,
  validateComparisonCodes,
  validateRenterEligibility,
  POSTCODE_RE,
};
