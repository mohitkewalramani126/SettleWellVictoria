const db = require('../db');

const METRO_BASELINE_KEY = 'safety_total_offences';

async function fetchAreaSafety(sa2Code) {
  const result = await db.query(
    `SELECT p.sa2_code, p.sa2_name,
            slm.lga_code, ld.lga_name,
            sm.crime_data_period,
            sm.total_offences_per_100k,
            sm.property_crime_rate,
            sm.violent_crime_rate,
            sm.family_violence_rate,
            sm.safety_score
     FROM sa2_profile p
     LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
     LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
     LEFT JOIN safety_metrics sm ON sm.lga_code = slm.lga_code
     WHERE p.sa2_code = $1`,
    [sa2Code]
  );
  return result.rows[0] || null;
}

async function fetchMetroBaseline() {
  const result = await db.query(
    `SELECT metric_label, metro_avg_value
     FROM metro_baseline_metrics
     WHERE metric_key = $1`,
    [METRO_BASELINE_KEY]
  );
  return result.rows[0] || null;
}

function buildComparison(lgaValue, metroValue) {
  if (lgaValue == null || metroValue == null) return null;
  const lga = parseFloat(lgaValue);
  const metro = parseFloat(metroValue);
  if (!Number.isFinite(lga) || !Number.isFinite(metro) || metro === 0) return null;

  const diff_pct = Math.round(((lga - metro) / metro) * 100);
  let label;
  if (diff_pct === 0) {
    label = 'About the same as the Greater Melbourne average';
  } else if (diff_pct > 0) {
    label = `${diff_pct}% higher than the Greater Melbourne average`;
  } else {
    label = `${Math.abs(diff_pct)}% lower than the Greater Melbourne average`;
  }
  return {
    metro_avg_per_100k: Math.round(metro * 100) / 100,
    total_offences_diff_pct: diff_pct,
    label,
  };
}

async function getAreaSafety(sa2Code) {
  const [row, baseline] = await Promise.all([
    fetchAreaSafety(sa2Code),
    fetchMetroBaseline(),
  ]);

  if (!row) return null;

  return {
    sa2_code: row.sa2_code,
    sa2_name: row.sa2_name,
    lga_code: row.lga_code,
    lga_name: row.lga_name,
    crime_data_period:       row.crime_data_period       ?? null,
    total_offences_per_100k: row.total_offences_per_100k ?? null,
    property_crime_rate:     row.property_crime_rate     ?? null,
    violent_crime_rate:      row.violent_crime_rate      ?? null,
    family_violence_rate:    row.family_violence_rate    ?? null,
    safety_score:            row.safety_score            ?? null,
    vs_greater_melbourne: buildComparison(
      row.total_offences_per_100k,
      baseline?.metro_avg_value
    ),
  };
}

module.exports = { getAreaSafety };
