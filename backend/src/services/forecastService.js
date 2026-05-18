const db = require('../db');

// Mohit's v4.1 ensemble forecast (handover §4.1). Table: health_service_forecast,
// ~512 rows. We expose a curated subset for the dashboard, the
// full row for the map popup, and the whole table for the CSV export (AC3.4.8).
// Migration 029 cleaned out 42 duplicate columns; sa2_name, lga_name and
// remoteness_area are now joined from sa2_profile + lga_dimension.

// Order must match the priority_category values Mohit's pipeline
// writes to the DB (worst to best). Frontend legend renders these as
// chips in this order.
const PRIORITY_ORDER = ['Very High', 'High', 'Moderate', 'Low', 'Minimal'];

// Columns unique to health_service_forecast (post-migration 029).
// Identity columns (sa2_name, lga_name, remoteness_area) come from
// the joined tables in getAreaForecast below.
const FORECAST_DASHBOARD_COLUMNS = [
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
  const forecastCols = FORECAST_DASHBOARD_COLUMNS.map(c => `f.${c}`).join(', ');
  const result = await db.query(
    `SELECT f.sa2_code,
            p.sa2_name,
            ld.lga_name,
            p.remoteness_area,
            ${forecastCols}
     FROM health_service_forecast f
     JOIN sa2_profile p ON p.sa2_code = f.sa2_code
     LEFT JOIN sa2_lga_map slm ON slm.sa2_code = f.sa2_code
     LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
     WHERE f.sa2_code = $1`,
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
// sa2_name, lga_name and remoteness_area are joined back in from
// sa2_profile + lga_dimension so the CSV stays self-contained for
// downstream analytical consumers even after migration 029's cleanup.
async function buildForecastCsv() {
  const result = await db.query(
    `SELECT f.*,
            p.sa2_name,
            ld.lga_name,
            p.remoteness_area
     FROM health_service_forecast f
     JOIN sa2_profile p ON p.sa2_code = f.sa2_code
     LEFT JOIN sa2_lga_map slm ON slm.sa2_code = f.sa2_code
     LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
     ORDER BY f.sa2_code`
  );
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
