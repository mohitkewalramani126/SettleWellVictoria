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

module.exports = {
  validateSA2Code,
  validateSearchQuery,
  validateComparisonCodes,
  POSTCODE_RE,
};
