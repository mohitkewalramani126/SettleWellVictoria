// Epic 2.1 - Isolation Risk Dashboard
//
// GET /api/isolation/:sa2_code
//   CCS for one SA2 plus the subscores that drive it.
//
// GET /api/isolation/compare?codes=A,B[,C]
//   Same shape, but for 2-3 SA2s side by side. Caller order is preserved.
//
// Reads only existing tables (sa2_profile, community_scores). Mohit's
// migration 008 refreshes the score values; this controller does not
// depend on that migration having run - if a score is null the API
// returns null and the frontend shows "score not yet available".

const db = require('../db');

const SA2_CODE_RE = /^\d{9}$/;

function ccsLabel(score) {
  if (score == null) return null;
  if (score >= 50) return 'Well connected';
  if (score >= 35) return 'Moderately connected';
  return 'Less connected';
}

function num(v) {
  return v == null ? null : parseFloat(v);
}

function buildPayload(row) {
  const score = row.community_connectedness_score == null
    ? null
    : Math.round(parseFloat(row.community_connectedness_score));

  return {
    sa2_code: row.sa2_code,
    sa2_name: row.sa2_name,
    score,
    label: ccsLabel(score),
    subscores: {
      volunteering_rate_percentile: num(row.volunteering_rate_percentile),
      lone_household_percentile:    num(row.lone_household_percentile),
      transport_frequency_score:    num(row.transport_frequency_score),
    },
    counts: {
      community_pois:    row.community_poi_count    ?? 0,
      libraries:         row.library_count          ?? 0,
      community_centres: row.community_centre_count ?? 0,
      sports_clubs:      row.sports_club_count      ?? 0,
      churches:          row.church_count           ?? 0,
    },
    raw: {
      volunteering_rate:         num(row.volunteering_rate),
      lone_person_household_pct: num(row.lone_person_household_pct),
    },
  };
}

const SCORE_COLUMNS = `
  p.sa2_code, p.sa2_name,
  p.volunteering_rate, p.lone_person_household_pct,
  cs.community_connectedness_score,
  cs.volunteering_rate_percentile,
  cs.lone_household_percentile,
  cs.community_poi_count,
  cs.library_count,
  cs.community_centre_count,
  cs.sports_club_count,
  cs.church_count,
  cs.transport_frequency_score
`;

async function getIsolationScore(req, res, next) {
  try {
    const { sa2_code } = req.params;
    const result = await db.query(
      `SELECT ${SCORE_COLUMNS}
       FROM sa2_profile p
       LEFT JOIN community_scores cs ON cs.sa2_code = p.sa2_code
       WHERE p.sa2_code = $1`,
      [sa2_code]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Area not found' });
    }
    res.json(buildPayload(result.rows[0]));
  } catch (err) {
    next(err);
  }
}

async function compareIsolationScores(req, res, next) {
  try {
    const raw = (req.query.codes || '').trim();
    if (!raw) {
      return res.status(400).json({ error: 'codes query param is required' });
    }

    // Dedupe while preserving the caller's order.
    const seen = new Set();
    const codes = [];
    for (const part of raw.split(',')) {
      const c = part.trim();
      if (c && !seen.has(c)) {
        seen.add(c);
        codes.push(c);
      }
    }

    if (codes.length < 1 || codes.length > 3) {
      return res.status(400).json({ error: 'Provide 1 to 3 SA2 codes' });
    }
    if (codes.some(c => !SA2_CODE_RE.test(c))) {
      return res.status(400).json({ error: 'Each code must be a 9-digit SA2 code' });
    }

    const result = await db.query(
      `SELECT ${SCORE_COLUMNS}
       FROM sa2_profile p
       LEFT JOIN community_scores cs ON cs.sa2_code = p.sa2_code
       WHERE p.sa2_code = ANY($1)`,
      [codes]
    );

    const byCode = new Map(result.rows.map(r => [r.sa2_code, r]));
    const areas = codes.map(code => {
      const row = byCode.get(code);
      if (!row) {
        return {
          sa2_code: code,
          sa2_name: null,
          score:    null,
          label:    null,
          missing:  true,
        };
      }
      return buildPayload(row);
    });

    res.json({ areas });
  } catch (err) {
    next(err);
  }
}

module.exports = { getIsolationScore, compareIsolationScores };
