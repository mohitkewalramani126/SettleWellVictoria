// Epic 2.1 - Isolation Risk Dashboard
//
// Endpoints planned:
//   GET /api/isolation/:sa2_code
//     Returns CCS breakdown for one area (volunteering rate, lone-person
//     household share, POI counts, transport frequency) plus the headline
//     score and a plain-language label.
//
//   GET /api/isolation/compare?codes=CSV
//     Side-by-side CCS for up to 3 SA2s. Used by the comparison panel in
//     the dashboard. Returns one row per SA2 with each subscore.
//
// Acceptance criteria (Master Plan Epic 2.1):
//   - Score for a chosen SA2 with all subcomponents shown.
//   - Comparison view across 2-3 SA2s.
//   - Methodology link returns the same weights as community_scores table.
//
// Owner: Anmol (API), Mohit (CCS formula), Leticia (frontend).

async function getIsolationScore(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.1',
    sa2_code: req.params.sa2_code,
  });
}

async function compareIsolationScores(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.1',
    codes: req.query.codes || null,
  });
}

module.exports = { getIsolationScore, compareIsolationScores };
