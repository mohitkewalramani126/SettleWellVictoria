// Epic 2.3 - Health Service Gap Finder
//
// Endpoints planned:
//   GET /api/health-gap/:sa2_code
//     Returns GP, hospital, pharmacy and aged-care counts for the SA2,
//     each compared to the Greater Melbourne average and bucketed as
//     above / on par / below. Includes nearest-facility distance where
//     available.
//
//   GET /api/health-gap/filter?min_gp=N&min_pharmacy=N&max_distance_km=N
//     Returns SA2s that meet the user's combined threshold filter. Used
//     by the "find areas with at least X" view.
//
// Acceptance criteria (Master Plan Epic 2.3):
//   - Show service counts vs Melbourne metro baseline.
//   - Allow combined filtering across multiple service types.
//   - Highlight high-gap SA2s in the list and on the map layer.
//
// Owner: Anmol (API), Yash (facility pipeline + Melbourne baseline),
//        Leticia (frontend).

async function getHealthGap(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.3',
    sa2_code: req.params.sa2_code,
  });
}

async function filterHealthGap(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.3',
    filters: req.query,
  });
}

module.exports = { getHealthGap, filterHealthGap };
