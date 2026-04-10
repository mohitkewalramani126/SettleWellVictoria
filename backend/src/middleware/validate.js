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

module.exports = { validateSA2Code, validateSearchQuery, POSTCODE_RE };
