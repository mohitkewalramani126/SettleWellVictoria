const db = require('../db');

// Chronic condition keys as they come back from health_indicators.
// Keeping these in one place makes it easy to add/remove conditions later.
const CONDITION_KEYS = [
  'arthritis_pct', 'asthma_pct', 'diabetes_pct', 'heart_disease_pct',
  'mental_health_pct', 'stroke_pct', 'kidney_disease_pct',
  'lung_condition_pct', 'dementia_pct',
];

// Human-readable labels for the dashboard cards.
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

// Returns the top N conditions by prevalence percentage for this area.
// Filters out nulls so we don't surface empty rows before data is loaded.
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

// Converts rent_to_pension_ratio into a 0-100 score the dashboard can display.
// A ratio of 0.25 (rent is 25% of pension) scores 100 (great).
// A ratio of 0.85+ (rent is nearly all of pension) scores 0 (very stressed).
// Returns null if the ratio isn't loaded yet - Yash's data pipeline covers this.
function rentAffordabilityScore(ratio) {
  if (ratio == null) return null;
  const r = parseFloat(ratio);
  // Clamp to a 0-100 range based on 0.25 (ideal) to 0.85 (severe stress)
  const score = Math.round(((0.85 - r) / (0.85 - 0.25)) * 100);
  return Math.min(100, Math.max(0, score));
}

// Plain English label for the rent affordability score.
function rentAffordabilityLabel(score) {
  if (score == null) return null;
  if (score >= 70) return 'Good affordability';
  if (score >= 45) return 'Moderate affordability';
  return 'Limited affordability';
}

// Community score uses what Sheng's pipeline provides: volunteering percentile
// and lone household percentile (inverted - fewer lone households = better).
// More data will flow in from Mohit's Connectedness Score later.
// Returns null if neither percentile is available yet.
function communityScore(volunteeringPct, lonePct) {
  if (volunteeringPct == null && lonePct == null) return null;
  const v = volunteeringPct != null ? parseFloat(volunteeringPct) : 50;
  // Lone household percentile is inverted: a high rate of lone households
  // is a risk factor for isolation, so we flip it before averaging.
  const l = lonePct != null ? (100 - parseFloat(lonePct)) : 50;
  return Math.round((v + l) / 2);
}

// Label for the community score. Kept simple for a 60+ audience.
function communityScoreLabel(score) {
  if (score == null) return null;
  if (score >= 65) return 'Good support';
  if (score >= 40) return 'Some support';
  return 'Limited support';
}

// Rough healthcare rating based on GP count relative to the 65+ population.
// Yash's OSM pipeline will populate facility_locations - until then this
// returns null rather than showing misleading data.
function healthcareRating(gpCount, pop65) {
  if (gpCount == null) return null;
  if (pop65 == null || pop65 === 0) {
    // Fall back to a simple headcount if population isn't loaded yet
    if (gpCount >= 8) return 'Good';
    if (gpCount >= 4) return 'Fair';
    return 'Limited';
  }
  const per1000 = (gpCount / pop65) * 1000;
  if (per1000 >= 2.5) return 'Good';
  if (per1000 >= 1.2) return 'Fair';
  return 'Limited';
}

// Builds a one-sentence plain-language summary for the "Quick Insight" card.
// Written to Grade 8 reading level - no jargon, no expanded acronyms.
// Returns a generic fallback if we don't have enough data to say anything useful.
function quickInsight(area, rentScore, gpCount) {
  const name = area.sa2_name || 'This area';

  const rentPart = rentScore != null
    ? rentScore >= 70 ? 'rent is affordable for retirees'
    : rentScore >= 45 ? 'rent takes a moderate share of the pension'
    : 'rent is a stretch on the pension'
    : null;

  const gpPart = gpCount != null
    ? gpCount >= 8 ? 'GP access is strong'
    : gpCount >= 4 ? 'GP access is limited'
    : 'very few GPs are nearby'
    : null;

  if (rentPart && gpPart) {
    return `In ${name}, ${rentPart} and ${gpPart}.`;
  }
  if (rentPart) {
    return `In ${name}, ${rentPart}.`;
  }
  if (gpPart) {
    return `In ${name}, ${gpPart}.`;
  }
  // Not enough data to say anything specific yet
  return `Data for ${name} is still loading. Check back once the full dataset is live.`;
}

async function getAreaProfile(req, res, next) {
  try {
    const { sa2_code } = req.params;

    // Run both queries in parallel - the profile join and the facility counts.
    // This keeps the response time down even when the tables are large.
    const [profileResult, facilitiesResult] = await Promise.all([
      db.query(
        `SELECT
           p.sa2_code, p.sa2_name, p.lga_code, p.lga_name, p.postcode,
           p.population_total, p.population_65_plus, p.population_80_plus,
           p.median_household_income, p.seifa_irsd, p.seifa_irsad,
           p.lone_person_household_pct, p.volunteering_rate, p.data_year,
           h.arthritis_pct, h.asthma_pct, h.diabetes_pct, h.heart_disease_pct,
           h.mental_health_pct, h.stroke_pct, h.kidney_disease_pct,
           h.lung_condition_pct, h.dementia_pct,
           h.need_assistance_total, h.need_assistance_65_plus,
           h.residential_care_places, h.home_care_packages,
           h.aged_care_occupancy_pct, h.aged_care_places_per_1000,
           c.community_connectedness_score,
           c.volunteering_rate_percentile, c.lone_household_percentile,
           c.community_poi_count, c.library_count, c.community_centre_count,
           c.sports_club_count, c.church_count, c.transport_frequency_score,
           a.median_weekly_rent, a.rent_to_pension_ratio,
           a.rental_stress_pct, a.vacancy_rate, a.age_pension_weekly,
           s.total_crime_rate_per_100k, s.family_violence_rate,
           s.top_offence_1, s.top_offence_2, s.top_offence_3,
           s.melbourne_avg_crime_rate
         FROM sa2_profile p
         LEFT JOIN health_indicators     h ON h.sa2_code = p.sa2_code
         LEFT JOIN community_scores      c ON c.sa2_code = p.sa2_code
         LEFT JOIN affordability_metrics a ON a.sa2_code = p.sa2_code
         LEFT JOIN safety_metrics        s ON s.sa2_code = p.sa2_code
         WHERE p.sa2_code = $1`,
        [sa2_code]
      ),
      db.query(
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

    const r = profileResult.rows[0];

    // Build the facilities map. Defaults to 0 so the frontend never gets undefined.
    // Yash's OSM pipeline will populate this - until then everything is 0.
    const facilities = {
      hospital: 0, gp: 0, pharmacy: 0, aged_care: 0,
      community_health: 0, library: 0, community_centre: 0,
      sports_club: 0, church: 0,
    };
    for (const row of facilitiesResult.rows) {
      facilities[row.facility_type] = row.count;
    }

    // Compute the derived scores. Each function is null-safe - if the underlying
    // column is null (data pipeline not run yet) the score comes back null too,
    // and the frontend shows "Data not available" rather than a misleading 0.
    const rentScore = rentAffordabilityScore(r.rent_to_pension_ratio);
    const cScore    = communityScore(r.volunteering_rate_percentile, r.lone_household_percentile);
    const gpCount   = facilities.gp || null;

    res.json({
      sa2_code:  r.sa2_code,
      sa2_name:  r.sa2_name,
      lga_code:  r.lga_code,
      lga_name:  r.lga_name,
      postcode:  r.postcode,
      data_year: r.data_year,

      // Flat fields - what the current dashboard template reads directly.
      // Keeping these at the top level means the Vue components don't need
      // to know about the nested structure below.
      population_65_plus:       r.population_65_plus,
      median_weekly_rent:       r.median_weekly_rent,
      gp_count:                 gpCount,
      hospital_count:           facilities.hospital || null,
      pharmacy_count:           facilities.pharmacy || null,
      rent_affordability_score: rentScore,
      rent_affordability_label: rentAffordabilityLabel(rentScore),
      community_score:          cScore,
      community_score_label:    communityScoreLabel(cScore),
      healthcare_rating:        healthcareRating(gpCount, r.population_65_plus),
      quick_insight:            quickInsight(r, rentScore, gpCount),

      // Full nested data for future dashboard sections (affordability deep-dive,
      // health gap finder, isolation risk, etc.)
      demographics: {
        population_total:          r.population_total,
        population_65_plus:        r.population_65_plus,
        population_80_plus:        r.population_80_plus,
        median_household_income:   r.median_household_income,
        seifa_irsd:                r.seifa_irsd,
        seifa_irsad:               r.seifa_irsad,
        lone_person_household_pct: r.lone_person_household_pct,
        volunteering_rate:         r.volunteering_rate,
      },
      health: {
        top_conditions: topConditions(r),
        conditions: {
          arthritis_pct:      r.arthritis_pct,
          asthma_pct:         r.asthma_pct,
          diabetes_pct:       r.diabetes_pct,
          heart_disease_pct:  r.heart_disease_pct,
          mental_health_pct:  r.mental_health_pct,
          stroke_pct:         r.stroke_pct,
          kidney_disease_pct: r.kidney_disease_pct,
          lung_condition_pct: r.lung_condition_pct,
          dementia_pct:       r.dementia_pct,
        },
        need_assistance_total:   r.need_assistance_total,
        need_assistance_65_plus: r.need_assistance_65_plus,
        aged_care: {
          residential_care_places: r.residential_care_places,
          home_care_packages:      r.home_care_packages,
          occupancy_pct:           r.aged_care_occupancy_pct,
          places_per_1000_over_65: r.aged_care_places_per_1000,
        },
      },
      community: {
        connectedness_score:          r.community_connectedness_score,
        volunteering_rate_percentile: r.volunteering_rate_percentile,
        lone_household_percentile:    r.lone_household_percentile,
        transport_frequency_score:    r.transport_frequency_score,
        poi_counts: {
          total:             r.community_poi_count,
          libraries:         r.library_count,
          community_centres: r.community_centre_count,
          sports_clubs:      r.sports_club_count,
          churches:          r.church_count,
        },
      },
      affordability: {
        median_weekly_rent:    r.median_weekly_rent,
        rent_to_pension_ratio: r.rent_to_pension_ratio,
        rental_stress_pct:     r.rental_stress_pct,
        vacancy_rate:          r.vacancy_rate,
        age_pension_weekly:    r.age_pension_weekly,
      },
      safety: {
        total_crime_rate_per_100k: r.total_crime_rate_per_100k,
        family_violence_rate:      r.family_violence_rate,
        top_offences:              [r.top_offence_1, r.top_offence_2, r.top_offence_3].filter(Boolean),
        melbourne_avg_crime_rate:  r.melbourne_avg_crime_rate,
      },
      facilities,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { getAreaProfile };
