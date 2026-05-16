// Epic 2.3 - Health Service Gap Finder
//
// GET /api/health-gap/:sa2_code
//   GP / pharmacy / hospital / aged-care counts for the SA2 vs the
//   Greater Melbourne baseline. Each metric is bucketed as above /
//   on_par / below. If Yash's metro_baseline_metrics table is missing
//   or empty (migration 006 not run yet), we still return the SA2's
//   own counts and rates with baseline_available = false.
//
// GET /api/health-gap/filter?min_gp_per_1000=N&min_pharmacy_per_1000=N&...
//   SA2s that meet every supplied per-1000 threshold, sorted by GP
//   rate descending.

const db = require('../db');

const FACILITY_KEYS = ['gp', 'pharmacy', 'hospital'];

const METRIC_LABELS = {
  gp:        'GP clinics',
  pharmacy:  'Pharmacies',
  hospital:  'Hospitals',
  aged_care: 'Residential aged-care places',
};

const BASELINE_KEY_MAP = {
  gp:        'gp_per_1000_over_65',
  pharmacy:  'pharmacy_per_1000_over_65',
  hospital:  'hospital_per_1000_over_65',
  aged_care: 'aged_care_places_per_1000_over_65',
};

const ABOVE_THRESHOLD = 1.10;
const BELOW_THRESHOLD = 0.90;

function bucket(rate, baseline) {
  if (rate == null || baseline == null || baseline === 0) return null;
  if (rate >= baseline * ABOVE_THRESHOLD) return 'above';
  if (rate <= baseline * BELOW_THRESHOLD) return 'below';
  return 'on_par';
}

function ratePer1000(count, pop65) {
  if (pop65 == null || pop65 === 0) return null;
  return Math.round((count / pop65) * 1000 * 100) / 100;
}

async function loadBaselines() {
  // Returns { metric_key: numeric_value }. Empty object if table is
  // missing or has no rows.
  try {
    const r = await db.query(
      `SELECT metric_key, metro_avg_value FROM metro_baseline_metrics`
    );
    const map = {};
    for (const row of r.rows) {
      map[row.metric_key] = parseFloat(row.metro_avg_value);
    }
    return map;
  } catch (err) {
    return {};
  }
}

async function getHealthGap(req, res, next) {
  try {
    const { sa2_code } = req.params;

    const profileResult = await db.query(
      `SELECT p.sa2_code, p.sa2_name, p.population_65_plus,
              lga.lga_name
       FROM sa2_profile p
       LEFT JOIN LATERAL (
         SELECT ld.lga_name
         FROM correspondence_sa2_lga c
         JOIN lga_dimension ld ON ld.lga_code = c.lga_code
         WHERE c.sa2_code = p.sa2_code
         ORDER BY c.population_ratio DESC
         LIMIT 1
       ) lga ON true
       WHERE p.sa2_code = $1`,
      [sa2_code]
    );
    if (profileResult.rows.length === 0) {
      return res.status(404).json({ error: 'Area not found' });
    }
    const profile = profileResult.rows[0];
    const pop65 = profile.population_65_plus;

    const [facilityResult, agedCareResult, baselines] = await Promise.all([
      db.query(
        `SELECT facility_type, COUNT(*)::int AS count
         FROM facility_locations
         WHERE sa2_code = $1
         GROUP BY facility_type`,
        [sa2_code]
      ),
      db.query(
        `SELECT residential_places
         FROM aged_care_metrics
         WHERE sa2_code = $1`,
        [sa2_code]
      ).catch(() => ({ rows: [] })),
      loadBaselines(),
    ]);

    const facilityCounts = {};
    for (const row of facilityResult.rows) facilityCounts[row.facility_type] = row.count;

    const agedCarePlaces = agedCareResult.rows[0]?.residential_places ?? 0;
    const baselineAvailable = Object.keys(baselines).length > 0;

    const metrics = FACILITY_KEYS.map(key => {
      const count    = facilityCounts[key] ?? 0;
      const rate     = ratePer1000(count, pop65);
      const baseline = baselines[BASELINE_KEY_MAP[key]] ?? null;
      return {
        key,
        label:           METRIC_LABELS[key],
        count,
        rate_per_1000:   rate,
        baseline_per_1000: baseline,
        delta:           rate != null && baseline != null
          ? Math.round((rate - baseline) * 100) / 100
          : null,
        bucket:          bucket(rate, baseline),
      };
    });

    // Aged care comes from a different table - same shape so the
    // frontend can iterate uniformly.
    const acRate     = ratePer1000(agedCarePlaces, pop65);
    const acBaseline = baselines[BASELINE_KEY_MAP.aged_care] ?? null;
    metrics.push({
      key:               'aged_care',
      label:             METRIC_LABELS.aged_care,
      count:             agedCarePlaces,
      rate_per_1000:     acRate,
      baseline_per_1000: acBaseline,
      delta:             acRate != null && acBaseline != null
        ? Math.round((acRate - acBaseline) * 100) / 100
        : null,
      bucket:            bucket(acRate, acBaseline),
    });

    const summary = { above: 0, on_par: 0, below: 0, no_baseline: 0 };
    for (const m of metrics) {
      if (m.bucket) summary[m.bucket] += 1;
      else summary.no_baseline += 1;
    }

    res.json({
      sa2_code:           profile.sa2_code,
      sa2_name:           profile.sa2_name,
      lga_name:           profile.lga_name,
      population_65_plus: pop65,
      baseline_available: baselineAvailable,
      metrics,
      summary,
    });
  } catch (err) {
    next(err);
  }
}

const FILTER_KEYS = {
  min_gp_per_1000:        'gp',
  min_pharmacy_per_1000:  'pharmacy',
  min_hospital_per_1000:  'hospital',
  min_aged_care_per_1000: 'aged_care',
};

// Iter 3 (handover §6.1): sa2_profile now carries pre-computed
// nearest-facility distances via PostGIS KNN. The filter accepts an
// upper-bound on each distance so a carer can ask "areas where the
// nearest hospital is within 10 km" alongside the per-1000 thresholds.
const DISTANCE_KEYS = {
  max_km_to_gp:        'km_to_nearest_gp',
  max_km_to_hospital:  'km_to_nearest_hospital',
  max_km_to_aged_care: 'km_to_nearest_aged_care',
  max_km_to_pharmacy:  'km_to_nearest_pharmacy',
};

async function filterHealthGap(req, res, next) {
  try {
    // Parse health thresholds. Anything that isn't a positive number is dropped.
    const thresholds = {};
    for (const [param, key] of Object.entries(FILTER_KEYS)) {
      const v = parseFloat(req.query[param]);
      if (Number.isFinite(v) && v > 0) thresholds[key] = v;
    }

    // AC2.3.6 - combined filter: also accept Community Connectedness
    // Score minimum and rent-to-pension ratio cap.
    const minCcs = parseFloat(req.query.min_ccs);
    const maxRentRatio = parseFloat(req.query.max_rent_ratio);
    const wellbeingFilters = {};
    if (Number.isFinite(minCcs)       && minCcs       > 0) wellbeingFilters.min_ccs = minCcs;
    if (Number.isFinite(maxRentRatio) && maxRentRatio > 0) wellbeingFilters.max_rent_ratio = maxRentRatio;

    // Iter 3 distance caps (km). Each accepts a positive number; absent
    // or zero means no upper bound on that distance.
    const distanceFilters = {};
    for (const [param, column] of Object.entries(DISTANCE_KEYS)) {
      const v = parseFloat(req.query[param]);
      if (Number.isFinite(v) && v > 0) distanceFilters[column] = v;
    }

    if (
      Object.keys(thresholds).length === 0
      && Object.keys(wellbeingFilters).length === 0
      && Object.keys(distanceFilters).length === 0
    ) {
      return res.status(400).json({
        error: 'Provide at least one threshold (health, distance, CCS, or rent ratio).',
      });
    }

    let limit = parseInt(req.query.limit, 10);
    if (!Number.isFinite(limit) || limit <= 0) limit = 50;
    limit = Math.min(200, limit);

    // Pre-aggregate facility counts, aged care places, CCS and rent
    // ratio per SA2 so a single query can apply every threshold.
    const sql = `
      WITH facility_counts AS (
        SELECT sa2_code,
               COUNT(*) FILTER (WHERE facility_type = 'gp')       AS gp_count,
               COUNT(*) FILTER (WHERE facility_type = 'pharmacy') AS pharmacy_count,
               COUNT(*) FILTER (WHERE facility_type = 'hospital') AS hospital_count
        FROM facility_locations
        GROUP BY sa2_code
      ),
      base AS (
        SELECT p.sa2_code, p.sa2_name, p.population_65_plus,
               COALESCE(fc.gp_count, 0)        AS gp_count,
               COALESCE(fc.pharmacy_count, 0)  AS pharmacy_count,
               COALESCE(fc.hospital_count, 0)  AS hospital_count,
               COALESCE(ac.residential_places, 0) AS aged_care_count,
               CASE WHEN p.population_65_plus > 0
                    THEN COALESCE(fc.gp_count, 0)::numeric * 1000 / p.population_65_plus
                    ELSE 0 END AS gp_per_1000,
               CASE WHEN p.population_65_plus > 0
                    THEN COALESCE(fc.pharmacy_count, 0)::numeric * 1000 / p.population_65_plus
                    ELSE 0 END AS pharmacy_per_1000,
               CASE WHEN p.population_65_plus > 0
                    THEN COALESCE(fc.hospital_count, 0)::numeric * 1000 / p.population_65_plus
                    ELSE 0 END AS hospital_per_1000,
               CASE WHEN p.population_65_plus > 0
                    THEN COALESCE(ac.residential_places, 0)::numeric * 1000 / p.population_65_plus
                    ELSE 0 END AS aged_care_per_1000,
               cs.community_connectedness_score AS ccs,
               am.rent_to_pension_ratio         AS rent_to_pension_ratio,
               am.median_weekly_rent            AS median_weekly_rent,
               p.km_to_nearest_gp,
               p.km_to_nearest_hospital,
               p.km_to_nearest_aged_care,
               p.km_to_nearest_pharmacy
        FROM sa2_profile p
        LEFT JOIN facility_counts fc ON fc.sa2_code = p.sa2_code
        LEFT JOIN aged_care_metrics ac ON ac.sa2_code = p.sa2_code
        LEFT JOIN community_scores cs  ON cs.sa2_code = p.sa2_code
        LEFT JOIN affordability_metrics am ON am.sa2_code = p.sa2_code
        WHERE p.population_65_plus > 0
      )
      SELECT * FROM base
      WHERE gp_per_1000        >= $1
        AND pharmacy_per_1000  >= $2
        AND hospital_per_1000  >= $3
        AND aged_care_per_1000 >= $4
        AND ($5::numeric IS NULL OR ccs >= $5)
        AND ($6::numeric IS NULL OR rent_to_pension_ratio <= $6)
        AND ($7::numeric  IS NULL OR km_to_nearest_gp        <= $7)
        AND ($8::numeric  IS NULL OR km_to_nearest_hospital  <= $8)
        AND ($9::numeric  IS NULL OR km_to_nearest_aged_care <= $9)
        AND ($10::numeric IS NULL OR km_to_nearest_pharmacy  <= $10)
      ORDER BY gp_per_1000 DESC
      LIMIT $11
    `;

    const params = [
      thresholds.gp        ?? 0,
      thresholds.pharmacy  ?? 0,
      thresholds.hospital  ?? 0,
      thresholds.aged_care ?? 0,
      wellbeingFilters.min_ccs        ?? null,
      wellbeingFilters.max_rent_ratio  ?? null,
      distanceFilters.km_to_nearest_gp        ?? null,
      distanceFilters.km_to_nearest_hospital  ?? null,
      distanceFilters.km_to_nearest_aged_care ?? null,
      distanceFilters.km_to_nearest_pharmacy  ?? null,
      limit,
    ];
    const result = await db.query(sql, params);

    const round = (v) => v == null ? null : Math.round(parseFloat(v) * 100) / 100;
    const areas = result.rows.map(r => ({
      sa2_code:           r.sa2_code,
      sa2_name:           r.sa2_name,
      population_65_plus: r.population_65_plus,
      gp:        { count: r.gp_count,        per_1000: round(r.gp_per_1000),        km: round(r.km_to_nearest_gp) },
      pharmacy:  { count: r.pharmacy_count,  per_1000: round(r.pharmacy_per_1000),  km: round(r.km_to_nearest_pharmacy) },
      hospital:  { count: r.hospital_count,  per_1000: round(r.hospital_per_1000),  km: round(r.km_to_nearest_hospital) },
      aged_care: { count: r.aged_care_count, per_1000: round(r.aged_care_per_1000), km: round(r.km_to_nearest_aged_care) },
      ccs:       r.ccs == null ? null : Math.round(parseFloat(r.ccs)),
      rent_to_pension_ratio: round(r.rent_to_pension_ratio),
      median_weekly_rent:    round(r.median_weekly_rent),
    }));

    res.json({
      thresholds: { ...thresholds, ...wellbeingFilters, ...distanceFilters },
      total_returned: areas.length,
      areas,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { getHealthGap, filterHealthGap };
