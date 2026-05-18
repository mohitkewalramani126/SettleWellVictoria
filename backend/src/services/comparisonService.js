const db = require('../db');

// The keys exposed in view_sa2_comparison.winners, per the iter3 DB handover §5.2.
// The view pre-computes percentile ranks across all Victorian SA2s, inverting
// lower-is-better metrics so that "highest value wins" is always correct.
const WINNER_KEYS = [
  'community_connectedness_score',
  'wellbeing_access_score',
  'safety_score',
  'transport_frequency_score',
  'gp_count',
  'aged_care_places_per_1000',
  'seifa_irsd',
  'volunteering_rate',
  'median_weekly_rent',
  'rent_to_pension_ratio',
  'total_offences_per_100k',
  'nearest_hospital_km',
];

async function fetchRows(sa2Codes) {
  const result = await db.query(
    `SELECT *
     FROM view_sa2_comparison
     WHERE sa2_code = ANY($1::char(9)[])`,
    [sa2Codes]
  );
  return result.rows;
}

// For each winners key, the SA2 with the highest value within the supplied
// subset wins. Ties resolve to the first SA2 in input order.
function pickWinners(rows) {
  const out = {};
  for (const key of WINNER_KEYS) {
    let bestCode = null;
    let bestVal = -Infinity;
    for (const row of rows) {
      const raw = row.winners?.[key];
      if (raw == null) continue;
      const num = Number(raw);
      if (!Number.isFinite(num)) continue;
      if (num > bestVal) {
        bestVal = num;
        bestCode = row.sa2_code;
      }
    }
    if (bestCode != null) out[key] = bestCode;
  }
  return out;
}

function shapeArea(row) {
  // winners is internal to winner-selection; the frontend doesn't need it.
  const { winners, ...rest } = row;
  return rest;
}

async function getComparison(sa2Codes) {
  const rows = await fetchRows(sa2Codes);

  // Preserve the caller's order so the UI columns line up with the input.
  const byCode = new Map(rows.map(r => [r.sa2_code, r]));
  const ordered = sa2Codes.map(c => byCode.get(c)).filter(Boolean);

  return {
    areas: ordered.map(shapeArea),
    winners: pickWinners(ordered),
  };
}

module.exports = { getComparison, WINNER_KEYS };
