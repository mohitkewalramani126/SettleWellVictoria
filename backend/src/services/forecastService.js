const db = require('../db');

// Mohit's v4.1 ensemble forecast (handover §4.1). Table: health_service_forecast,
// ~512 rows, 115 columns. We expose a curated subset for the dashboard, the
// full row for the map popup, and the whole table for the CSV export (AC3.4.8).

const PRIORITY_ORDER = ['critical', 'high', 'moderate', 'low', 'minimal'];

const DASHBOARD_COLUMNS = [
  'sa2_code', 'sa2_name', 'lga_name', 'remoteness_area',
  'forecast_pop_65plus_2026_low',
  'forecast_pop_65plus_2026_expected',
  'forecast_pop_65plus_2026_high',
  'forecast_method', 'forecast_confidence',
  'service_pressure_score',
  'pressure_intensity_rank', 'priority_category',
  'primary_pressure_reason', 'secondary_pressure_reason',
  'current_gp_per_1000_65plus', 'forecast_gp_per_1000_65plus',
  'current_aged_care_per_1000_65plus', 'forecast_aged_care_per_1000_65plus',
  'current_hospital_per_1000_65plus', 'forecast_hospital_per_1000_65plus',
  'current_pharmacy_per_1000_65plus', 'forecast_pharmacy_per_1000_65plus',
  'gp_gap_to_state_benchmark', 'aged_care_gap_to_state_benchmark',
  'hospital_gap_to_state_benchmark', 'pharmacy_gap_to_state_benchmark',
  'gp_desert', 'below_state_gp_rate', 'below_state_aged_care_rate',
  'small_population_caution', 'data_quality_flag',
];

async function getAreaForecast(sa2Code) {
  const cols = DASHBOARD_COLUMNS.join(', ');
  const result = await db.query(
    `SELECT ${cols}
     FROM health_service_forecast
     WHERE sa2_code = $1`,
    [sa2Code]
  );
  return result.rows[0] || null;
}

async function getForecastLayer() {
  const result = await db.query(
    `SELECT sa2_code,
            priority_category,
            service_pressure_score,
            pressure_intensity_rank,
            primary_pressure_reason,
            forecast_pop_65plus_2026_expected
     FROM health_service_forecast
     WHERE priority_category IS NOT NULL
     ORDER BY pressure_intensity_rank`
  );
  return result.rows;
}

// Returns the CSV body for the full forecast table. Header row first, then
// the 512 data rows. Stream-friendly: builds chunks as strings via the cursor.
async function buildForecastCsv() {
  const result = await db.query(`SELECT * FROM health_service_forecast ORDER BY sa2_code`);
  if (result.rows.length === 0) return 'no_data\n';

  const headers = Object.keys(result.rows[0]);
  const escape = (v) => {
    if (v == null) return '';
    const s = typeof v === 'string' ? v : JSON.stringify(v);
    if (/[",\n]/.test(s)) return `"${s.replace(/"/g, '""')}"`;
    return s;
  };

  const lines = [headers.join(',')];
  for (const row of result.rows) {
    lines.push(headers.map(h => escape(row[h])).join(','));
  }
  return lines.join('\n') + '\n';
}

module.exports = {
  getAreaForecast,
  getForecastLayer,
  buildForecastCsv,
  PRIORITY_ORDER,
};
