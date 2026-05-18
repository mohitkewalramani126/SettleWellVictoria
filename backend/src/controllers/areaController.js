const db = require('../db');
const clusterService = require('../services/clusterService');

// Chronic condition keys from health_indicators.
const CONDITION_KEYS = [
  'arthritis_pct', 'asthma_pct', 'diabetes_pct', 'heart_disease_pct',
  'mental_health_pct', 'stroke_pct', 'kidney_disease_pct',
  'lung_condition_pct', 'dementia_pct',
];

const CONDITION_LABELS = {
  arthritis_pct:      'Arthritis',
  asthma_pct:         'Asthma',
  diabetes_pct:       'Diabetes',
  heart_disease_pct:  'Heart disease',
  mental_health_pct:  'Mental health conditions',
  stroke_pct:         'Stroke',
  kidney_disease_pct: 'Kidney disease',
  lung_condition_pct: 'Lung conditions',
  dementia_pct:       'Dementia',
};

// Returns the top N conditions sorted by prevalence.
function topConditions(row, n = 3) {
  if (!row) return [];
  return CONDITION_KEYS
    .filter(k => row[k] != null)
    .sort((a, b) => parseFloat(row[b]) - parseFloat(row[a]))
    .slice(0, n)
    .map(k => ({
      key:   k.replace('_pct', ''),
      label: CONDITION_LABELS[k],
      pct:   parseFloat(row[k]),
    }));
}

// Migration 030 pre-computes rent_affordability_score_pct as the
// inverse percentile of rent_to_pension_ratio across Victoria. The
// score (0-100) is great for sorting and visualisation but reads
// "Good affordability" for every top-percentile area regardless of
// the absolute rent burden. The label below uses the absolute
// rent-to-pension ratio with the standard housing-stress thresholds
// so "Good fit" actually means rent fits comfortably in the pension.
function rentAffordabilityLabel(rentToPensionRatio) {
  if (rentToPensionRatio == null) return null;
  const r = parseFloat(rentToPensionRatio);
  if (!Number.isFinite(r)) return null;
  if (r <= 30) return 'Good affordability';
  if (r <= 45) return 'Moderate affordability';
  return 'Limited affordability';
}

// Community Connectedness Score using Mohit's Option A formula.
//
// CCS = 0.30 * volunteering_rate_percentile
//     + 0.25 * (100 - lone_household_percentile)
//     + 0.20 * norm_community_poi_count       (0-100 normalised count)
//     + 0.15 * norm_library_count             (0-100 normalised count)
//     + 0.10 * norm_community_centre_count    (0-100 normalised count)
//
// If the DB has pre-computed community_connectedness_score (set by Mohit's
// pipeline or the percentile SQL migration), use that directly.
// This fallback only runs when percentile columns are still null.
function communityScore(dbScore, volunteeringPct, lonePct) {
  // Trust the DB's pre-computed score first
  if (dbScore != null) return Math.round(parseFloat(dbScore));

  // Fallback: estimate from the two percentile columns only.
  // This matches the weights for the first two terms of Option A but drops
  // the POI terms since normalised counts aren't available per-request.
  // Weight ratio is preserved: 0.30 vol / 0.25 lone → 0.55 total → rescale to 100.
  if (volunteeringPct == null && lonePct == null) return null;
  const v = volunteeringPct != null ? parseFloat(volunteeringPct) : 50;
  const l = lonePct != null ? (100 - parseFloat(lonePct)) : 50;
  return Math.round((v * 0.30 + l * 0.25) / 0.55);
}

function communityScoreLabel(score) {
  if (score == null) return null;
  if (score >= 65) return 'Good support';
  if (score >= 40) return 'Some support';
  return 'Limited support';
}

function healthcareRating(gpCount, pop65) {
  if (gpCount == null) return null;
  if (pop65 == null || pop65 === 0) {
    if (gpCount >= 8) return 'Good';
    if (gpCount >= 4) return 'Fair';
    return 'Limited';
  }
  const per1000 = (gpCount / pop65) * 1000;
  if (per1000 >= 2.5) return 'Good';
  if (per1000 >= 1.2) return 'Fair';
  return 'Limited';
}

// One plain-language sentence for the "Quick Insight" card.
function quickInsight(areaName, rentScore, gpCount) {
  const name = areaName || 'This area';

  const rentPart = rentScore != null
    ? rentScore >= 70 ? 'rent is affordable on the pension'
    : rentScore >= 45 ? 'rent takes a moderate share of the pension'
    : 'rent is a stretch on the pension'
    : null;

  const gpPart = gpCount != null
    ? gpCount >= 8 ? 'GP access is strong'
    : gpCount >= 4 ? 'GP access is limited'
    : 'very few GPs are nearby'
    : null;

  if (rentPart && gpPart) return `In ${name}, ${rentPart} and ${gpPart}.`;
  if (rentPart) return `In ${name}, ${rentPart}.`;
  if (gpPart)   return `In ${name}, ${gpPart}.`;
  return `${name} data is still being loaded. Check back once the full dataset is live.`;
}

// Wraps optional table queries so one bad table doesn't break the whole response.
// Returns { rows: [] } on failure and logs a warning for debugging.
async function safeQuery(label, sql, params) {
  try {
    return await db.query(sql, params);
  } catch (err) {
    console.warn(`[area] ${label} query failed: ${err.message}`);
    return { rows: [] };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Schema notes (Yash's actual DB, confirmed from SQL script):
//
// - sa2_profile has NO lga_code/lga_name columns. LGA info lives in
//   lga_dimension and is linked via correspondence_sa2_lga.
//   An SA2 can span multiple LGAs - we pick the dominant one by population_ratio.
//
// - aged_care_metrics is a separate table (not columns on health_indicators).
//   Column names: residential_places, occupancy_rate_pct (not residential_care_places,
//   aged_care_occupancy_pct as our original migration assumed).
//
// - safety_metrics is keyed by lga_code (not sa2_code). We reach it by joining
//   through correspondence_sa2_lga, again using the dominant LGA.
//   Columns: total_offences_per_100k, property_crime_rate, violent_crime_rate,
//   family_violence_rate, crime_data_period. No top_offence_1/2/3 columns.
// ─────────────────────────────────────────────────────────────────────────────

async function getAreaProfile(req, res, next) {
  try {
    const { sa2_code } = req.params;

    // Run all queries in parallel. Failure in any optional section returns
    // empty rows rather than a 500 - the frontend shows "not yet available".
    const [
      profileResult,
      healthResult,
      agedCareResult,
      communityResult,
      affordabilityResult,
      safetyResult,
      facilitiesResult,
      postcodesResult,
      clusterBlock,
    ] = await Promise.all([

      // Core profile - required. 404 if missing.
      // sa2_profile no longer carries postcode or lga_name (Iter 2
      // schema refactor). Postcode is sourced from sa2_postcode_map
      // separately; LGA from sa2_lga_map.
      db.query(
        `SELECT p.sa2_code, p.sa2_name, p.sa3_code,
                p.population_total, p.population_65_plus, p.population_80_plus,
                p.median_household_income, p.seifa_irsd, p.seifa_irsad,
                p.lone_person_household_pct, p.volunteering_rate,
                p.centroid_lat, p.centroid_lng,
                slm.lga_code, ld.lga_name
         FROM sa2_profile p
         LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
         LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
         WHERE p.sa2_code = $1`,
        [sa2_code]
      ),

      // Health indicators - Sheng's Census pipeline (G18, G20)
      safeQuery('health_indicators',
        `SELECT arthritis_pct, asthma_pct, diabetes_pct, heart_disease_pct,
                mental_health_pct, stroke_pct, kidney_disease_pct,
                lung_condition_pct, dementia_pct,
                need_assistance_total, need_assistance_65_plus
         FROM health_indicators
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Aged care - separate table in Yash's schema.
      // Note: column is residential_places (not residential_care_places).
      safeQuery('aged_care_metrics',
        `SELECT residential_places, home_care_packages,
                occupancy_rate_pct, aged_care_places_per_1000
         FROM aged_care_metrics
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Community scores - Mohit's connectedness pipeline
      safeQuery('community_scores',
        `SELECT community_connectedness_score, wellbeing_access_score,
                volunteering_rate_percentile, lone_household_percentile,
                community_poi_count, library_count, community_centre_count,
                sports_club_count, church_count, transport_frequency_score
         FROM community_scores
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Affordability - Yash's rental pipeline. Migration 029 dropped
      // affordability_metrics.age_pension_weekly; pension_rate_config
      // is the canonical source now and is fetched separately by the
      // affordability calculator when needed. Migration 030 added the
      // pre-computed percentile-rank score read below.
      safeQuery('affordability_metrics',
        `SELECT median_weekly_rent, rent_to_pension_ratio,
                rental_stress_pct, vacancy_rate,
                rent_affordability_score_pct
         FROM affordability_metrics
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Safety - LGA-level data. Join through correspondence to find
      // the dominant LGA for this SA2, then pull that LGA's crime stats.
      safeQuery('safety_metrics',
        `SELECT sm.total_offences_per_100k, sm.property_crime_rate,
                sm.violent_crime_rate, sm.family_violence_rate,
                sm.crime_data_period
         FROM correspondence_sa2_lga c
         JOIN safety_metrics sm ON sm.lga_code = c.lga_code
         WHERE c.sa2_code = $1
         ORDER BY c.population_ratio DESC
         LIMIT 1`,
        [sa2_code]
      ),

      // Facility counts grouped by type - Yash's OSM pipeline
      safeQuery('facility_locations',
        `SELECT facility_type, COUNT(*)::int AS count
         FROM facility_locations
         WHERE sa2_code = $1
         GROUP BY facility_type`,
        [sa2_code]
      ),

      // All postcodes mapped to this SA2 from sa2_postcode_map.
      // Iter 2 carry-over fix: the single sa2_profile.postcode column
      // is unreliable (Carlton was stored as 3000), so the API now
      // returns the full sorted array as the source of truth.
      safeQuery('sa2_postcode_map',
        `SELECT array_agg(postcode ORDER BY postcode) AS postcodes
         FROM sa2_postcode_map
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Iter 3 (Epic 3.4) - cluster assignment + plain-language description.
      // Returns null gracefully if migration 012 has not been applied (clusters
      // stub) - the frontend hides the section when cluster is null.
      clusterService.getAreaCluster(sa2_code).catch(err => {
        console.warn(`[area] cluster lookup failed: ${err.message}`);
        return null;
      }),
    ]);

    if (profileResult.rows.length === 0) {
      return res.status(404).json({ error: 'Area not found' });
    }

    const p  = profileResult.rows[0];
    const h  = healthResult.rows[0]        || {};
    const ac = agedCareResult.rows[0]      || {};
    const c  = communityResult.rows[0]     || {};
    const a  = affordabilityResult.rows[0] || {};
    const s  = safetyResult.rows[0]        || {};
    const postcodes = postcodesResult.rows[0]?.postcodes || [];

    // Build facility map. Defaults to 0 - Yash's pipeline is complete so
    // null and zero mean the same thing now (no facilities of that type nearby).
    // Iter 3 added place_of_worship (replacing the church type),
    // cultural_venue, swimming_pool and police_station.
    const facilities = {
      hospital: 0, gp: 0, pharmacy: 0, aged_care: 0,
      community_health: 0, library: 0, community_centre: 0,
      sports_club: 0,
      place_of_worship: 0, cultural_venue: 0, swimming_pool: 0,
      police_station: 0,
      church: 0,
    };
    for (const row of facilitiesResult.rows) {
      if (Object.prototype.hasOwnProperty.call(facilities, row.facility_type)) {
        facilities[row.facility_type] = row.count;
      }
    }

    // Derived scores - all null-safe.
    // communityScore prefers the DB's pre-computed value (Mohit's pipeline),
    // falling back to the two-percentile estimate when the DB value is null.
    const rentScore = a.rent_affordability_score_pct != null
      ? Math.round(parseFloat(a.rent_affordability_score_pct))
      : null;
    const cScore    = communityScore(
      c.community_connectedness_score,
      c.volunteering_rate_percentile,
      c.lone_household_percentile
    );
    const gpCount   = facilities.gp;

    res.json({
      sa2_code:     p.sa2_code,
      sa2_name:     p.sa2_name,
      lga_code:     p.lga_code  || '',
      lga_name:     p.lga_name  || '',
      postcode:     postcodes[0] || null,
      postcodes,
      sa3_code:     p.sa3_code,
      centroid_lat: p.centroid_lat,
      centroid_lng: p.centroid_lng,

      // Flat fields - what the dashboard template reads directly.
      population_65_plus:       p.population_65_plus,
      median_weekly_rent:       a.median_weekly_rent    ?? null,
      gp_count:                 gpCount,
      hospital_count:           facilities.hospital,
      pharmacy_count:           facilities.pharmacy,
      rent_affordability_score: rentScore,
      rent_affordability_label: rentAffordabilityLabel(a.rent_to_pension_ratio),
      community_score:          cScore,
      community_score_label:    communityScoreLabel(cScore),
      healthcare_rating:        healthcareRating(gpCount, p.population_65_plus),
      quick_insight:            quickInsight(p.sa2_name, rentScore, gpCount),

      // Nested structure for future dashboard sections
      demographics: {
        population_total:          p.population_total,
        population_65_plus:        p.population_65_plus,
        population_80_plus:        p.population_80_plus,
        median_household_income:   p.median_household_income,
        seifa_irsd:                p.seifa_irsd,
        seifa_irsad:               p.seifa_irsad,
        lone_person_household_pct: p.lone_person_household_pct,
        volunteering_rate:         p.volunteering_rate,
      },
      health: {
        top_conditions: topConditions(h),
        conditions: {
          arthritis_pct:      h.arthritis_pct      ?? null,
          asthma_pct:         h.asthma_pct         ?? null,
          diabetes_pct:       h.diabetes_pct       ?? null,
          heart_disease_pct:  h.heart_disease_pct  ?? null,
          mental_health_pct:  h.mental_health_pct  ?? null,
          stroke_pct:         h.stroke_pct         ?? null,
          kidney_disease_pct: h.kidney_disease_pct ?? null,
          lung_condition_pct: h.lung_condition_pct ?? null,
          dementia_pct:       h.dementia_pct       ?? null,
        },
        need_assistance_total:   h.need_assistance_total   ?? null,
        need_assistance_65_plus: h.need_assistance_65_plus ?? null,
        // aged_care_metrics is a separate table - ac alias, not h
        aged_care: {
          residential_places:      ac.residential_places      ?? null,
          home_care_packages:      ac.home_care_packages      ?? null,
          occupancy_pct:           ac.occupancy_rate_pct      ?? null,
          places_per_1000_over_65: ac.aged_care_places_per_1000 ?? null,
        },
      },
      community: {
        connectedness_score:          c.community_connectedness_score   ?? null,
        wellbeing_access_score:       c.wellbeing_access_score          ?? null,
        volunteering_rate_percentile: c.volunteering_rate_percentile    ?? null,
        lone_household_percentile:    c.lone_household_percentile       ?? null,
        transport_frequency_score:    c.transport_frequency_score       ?? null,
        poi_counts: {
          total:             c.community_poi_count    ?? null,
          libraries:         c.library_count          ?? null,
          community_centres: c.community_centre_count ?? null,
          sports_clubs:      c.sports_club_count      ?? null,
          churches:          c.church_count           ?? null,
        },
      },
      affordability: {
        median_weekly_rent:    a.median_weekly_rent    ?? null,
        rent_to_pension_ratio: a.rent_to_pension_ratio ?? null,
        rental_stress_pct:     a.rental_stress_pct     ?? null,
        vacancy_rate:          a.vacancy_rate          ?? null,
      },
      // Safety columns match Yash's actual schema.
      // top_offence_1/2/3 and melbourne_avg_crime_rate don't exist in safety_metrics.
      safety: {
        total_offences_per_100k: s.total_offences_per_100k ?? null,
        property_crime_rate:     s.property_crime_rate     ?? null,
        violent_crime_rate:      s.violent_crime_rate      ?? null,
        family_violence_rate:    s.family_violence_rate    ?? null,
        crime_data_period:       s.crime_data_period       ?? null,
      },
      facilities,
      cluster: clusterBlock,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaProfile };
