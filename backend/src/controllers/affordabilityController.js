// Epic 2.2 - Rental Affordability Calculator
//
// Endpoints planned:
//   POST /api/affordability/calculate
//     Body: { weekly_income, max_rent_share, regions?: [sa3_code|lga_code] }
//     Returns SA2s where median rent fits within the user's budget, sorted
//     by affordability score, with a flag for "fits Age Pension only".
//
//   GET /api/affordability/areas?max_rent=NNN&limit=NN
//     Lighter-weight endpoint for the affordability map overlay. Returns
//     SA2 code, name, median rent, and a green/amber/red bucket.
//
// Acceptance criteria (Master Plan Epic 2.2):
//   - User enters income or accepts the Age Pension default.
//   - Output lists affordable SA2s and shows where they sit on the map.
//   - Threshold of 30% rent-to-income flags rental stress visually.
//
// Owner: Anmol (API), Sheng (data refresh), Leticia (frontend form + list).

async function calculateAffordability(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.2',
    received: req.body || null,
  });
}

async function listAffordableAreas(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.2',
    filters: req.query,
  });
}

module.exports = { calculateAffordability, listAffordableAreas };
