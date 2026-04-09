const db = require('../db');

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

async function getAreaProfile(req, res, next) {
  try {
    const { sa2_code } = req.params;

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

    const facilities = {
      hospital: 0, gp: 0, pharmacy: 0, aged_care: 0,
      community_health: 0, library: 0, community_centre: 0,
      sports_club: 0, church: 0,
    };
    for (const row of facilitiesResult.rows) {
      facilities[row.facility_type] = row.count;
    }

    res.json({
      sa2_code:  r.sa2_code,
      sa2_name:  r.sa2_name,
      lga_code:  r.lga_code,
      lga_name:  r.lga_name,
      postcode:  r.postcode,
      data_year: r.data_year,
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
