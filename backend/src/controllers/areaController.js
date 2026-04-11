const db = require('../db');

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
// Filters out nulls in case some columns haven't been populated yet.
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

// Converts rent_to_pension_ratio to a 0-100 score.
// 0.25 ratio (rent = 25% of pension) = 100 points.
// 0.85+ (almost all pension goes to rent) = 0 points.
function rentAffordabilityScore(ratio) {
  if (ratio == null) return null;
  const r = parseFloat(ratio);
  const score = Math.round(((0.85 - r) / (0.85 - 0.25)) * 100);
  return Math.min(100, Math.max(0, score));
}

function rentAffordabilityLabel(score) {
  if (score == null) return null;
  if (score >= 70) return 'Good affordability';
  if (score >= 45) return 'Moderate affordability';
  return 'Limited affordability';
}

// Community score from Sheng's two percentile columns.
// Lone household percentile is inverted (higher lone % = worse community score).
function communityScore(volunteeringPct, lonePct) {
  if (volunteeringPct == null && lonePct == null) return null;
  const v = volunteeringPct != null ? parseFloat(volunteeringPct) : 50;
  const l = lonePct != null ? (100 - parseFloat(lonePct)) : 50;
  return Math.round((v + l) / 2);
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
// Grade 8 reading level: short, direct, no jargon.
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

// ─────────────────────────────────────────────────────────────────────────────
// Schema-adaptive table query helpers.
//
// Yash's data load may have used a different SQL schema than our migration
// defines. Rather than crashing on a missing column or table, each section
// below runs its query independently with try/catch. If a section fails, the
// response includes null for that section instead of a 500 error. Once Yash
// shares his SQL script we can reconcile column names and remove the guards.
// ─────────────────────────────────────────────────────────────────────────────

// Tries a query and returns { rows: [] } on any SQL error.
// Logs the failure so Anmol can see what needs fixing in the schema.
async function safeQuery(label, sql, params) {
  try {
    return await db.query(sql, params);
  } catch (err) {
    console.warn(`[area] ${label} query failed (schema mismatch?): ${err.message}`);
    return { rows: [] };
  }
}

async function getAreaProfile(req, res, next) {
  try {
    const { sa2_code } = req.params;

    // Run all queries in parallel. safeQuery catches column/table errors
    // per section so one bad table doesn't take down the whole response.
    const [
      profileResult,
      healthResult,
      communityResult,
      affordabilityResult,
      safetyResult,
      facilitiesResult,
    ] = await Promise.all([

      // Core profile - required. If this fails, return 404/500.
      db.query(
        `SELECT sa2_code, sa2_name,
                COALESCE(lga_code, '') AS lga_code,
                COALESCE(lga_name, lga_code, '') AS lga_name,
                postcode,
                population_total, population_65_plus, population_80_plus,
                median_household_income, seifa_irsd, seifa_irsad,
                lone_person_household_pct, volunteering_rate, data_year
         FROM sa2_profile
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Health indicators - optional until Sheng's pipeline finishes loading
      safeQuery('health_indicators',
        `SELECT arthritis_pct, asthma_pct, diabetes_pct, heart_disease_pct,
                mental_health_pct, stroke_pct, kidney_disease_pct,
                lung_condition_pct, dementia_pct,
                need_assistance_total, need_assistance_65_plus,
                residential_care_places, home_care_packages,
                aged_care_occupancy_pct, aged_care_places_per_1000
         FROM health_indicators
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Community scores - optional, sparse until Mohit's score runs
      safeQuery('community_scores',
        `SELECT community_connectedness_score,
                volunteering_rate_percentile, lone_household_percentile,
                community_poi_count, library_count, community_centre_count,
                sports_club_count, church_count, transport_frequency_score
         FROM community_scores
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Affordability - optional until Yash's pipeline loads
      safeQuery('affordability_metrics',
        `SELECT median_weekly_rent, rent_to_pension_ratio,
                rental_stress_pct, vacancy_rate, age_pension_weekly
         FROM affordability_metrics
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Safety - optional, LGA-level data mapped to SA2
      safeQuery('safety_metrics',
        `SELECT total_crime_rate_per_100k, family_violence_rate,
                top_offence_1, top_offence_2, top_offence_3,
                melbourne_avg_crime_rate
         FROM safety_metrics
         WHERE sa2_code = $1`,
        [sa2_code]
      ),

      // Facility counts - optional until Yash's OSM pipeline loads
      safeQuery('facility_locations',
        `SELECT facility_type, COUNT(*)::int AS count
         FROM facility_locations
         WHERE sa2_code = $1
         GROUP BY facility_type`,
        [sa2_code]
      ),
    ]);

    if (profileResult.rows.length === 0) {
      return res.status(404).json({ error: 'Area not found' });
    }

    const p = profileResult.rows[0];
    const h = healthResult.rows[0]        || {};
    const c = communityResult.rows[0]     || {};
    const a = affordabilityResult.rows[0] || {};
    const s = safetyResult.rows[0]        || {};

    // Build the facilities map from the grouped count query.
    // Defaults to null (not 0) so the frontend shows "not available" correctly.
    const facilities = {
      hospital: null, gp: null, pharmacy: null, aged_care: null,
      community_health: null, library: null, community_centre: null,
      sports_club: null, church: null,
    };
    for (const row of facilitiesResult.rows) {
      facilities[row.facility_type] = row.count;
    }

    // If no facilities data loaded at all, keep them all null
    const hasFacilityData = facilitiesResult.rows.length > 0;
    if (!hasFacilityData) {
      Object.keys(facilities).forEach(k => { facilities[k] = null; });
    }

    // Compute derived scores - all null-safe
    const rentScore = rentAffordabilityScore(a.rent_to_pension_ratio);
    const cScore    = communityScore(c.volunteering_rate_percentile, c.lone_household_percentile);
    const gpCount   = facilities.gp;

    res.json({
      sa2_code:  p.sa2_code,
      sa2_name:  p.sa2_name,
      lga_code:  p.lga_code,
      lga_name:  p.lga_name,
      postcode:  p.postcode,
      data_year: p.data_year,

      // Flat fields - what the current dashboard template reads directly.
      // Duplicated at the top level so Vue templates don't need to know
      // about the nested section structure below.
      population_65_plus:       p.population_65_plus,
      median_weekly_rent:       a.median_weekly_rent    ?? null,
      gp_count:                 gpCount,
      hospital_count:           facilities.hospital,
      pharmacy_count:           facilities.pharmacy,
      rent_affordability_score: rentScore,
      rent_affordability_label: rentAffordabilityLabel(rentScore),
      community_score:          cScore,
      community_score_label:    communityScoreLabel(cScore),
      healthcare_rating:        healthcareRating(gpCount, p.population_65_plus),
      quick_insight:            quickInsight(p.sa2_name, rentScore, gpCount),

      // Full nested structure for future dashboard sections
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
        aged_care: {
          residential_care_places: h.residential_care_places ?? null,
          home_care_packages:      h.home_care_packages      ?? null,
          occupancy_pct:           h.aged_care_occupancy_pct ?? null,
          places_per_1000_over_65: h.aged_care_places_per_1000 ?? null,
        },
      },
      community: {
        connectedness_score:          c.community_connectedness_score   ?? null,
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
        age_pension_weekly:    a.age_pension_weekly    ?? null,
      },
      safety: {
        total_crime_rate_per_100k: s.total_crime_rate_per_100k ?? null,
        family_violence_rate:      s.family_violence_rate      ?? null,
        top_offences:              [s.top_offence_1, s.top_offence_2, s.top_offence_3].filter(Boolean),
        melbourne_avg_crime_rate:  s.melbourne_avg_crime_rate  ?? null,
      },
      facilities,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaProfile };
