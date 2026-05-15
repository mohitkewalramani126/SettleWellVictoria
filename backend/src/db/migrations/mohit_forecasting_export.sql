-- =====================================================================
-- 022_mohit_forecasting_export.sql
-- Full export for Mohit's health service demand forecasting model.
--
-- PREREQUISITES:
--   023_precompute_metrics.sql    — area, density, facility counts
--   025_load_sa2_area.sql         — area_sqkm, population_density_2021
--   026_load_sa2_geometry.sql     — sa2_geometry polygons
--   027_compute_distances.sql     — km_to_nearest_* columns
--   028_recount_facilities_spatial.sql — spatially-corrected facility counts
--
-- EXCLUDED: SA2s with population_65_plus <= 10
--   Removes zero-population non-residential SA2s (airports, parks, industrial)
--   and near-zero SA2s (Alps - West pop=8, Braeside pop=3) where ABS perturbation
--   makes individual metrics statistically unreliable.
--   512 SA2s exported.
--
-- NOT AVAILABLE (NULL columns — flagged for Mohit):
--   housing_growth_rate_2016_2021  — needs ABS Census G31 dwelling data
--   dwelling_count_2016/2021       — needs ABS Census G31
--   dwelling_approvals_recent      — separate ABS building approvals product
--   net_internal_migration         — requires ABS TableBuilder custom query
--   older_population_migration_rate — derived from migration data
--   low_income_65plus_household_pct — requires ABS G33 age x income cross-tab
--
-- PROXY (flagged for Mohit):
--   lone_person_household_pct — overall lone household pct used as isolation
--                               proxy; 65+-specific cross-tab not available
--
-- DISTANCE COLUMNS (new — from 027):
--   km_to_nearest_gp/hospital/aged_care/pharmacy
--   Computed via PostGIS KNN from SA2 centroid to nearest facility point.
--   Distances in km, rounded to 2 dp. Uses Vicgrid (EPSG:3111) for accuracy.
--   Facility counts (gp_count etc.) corrected by spatial join in 028.
--
-- DATA YEAR CONSTANTS (same for all rows — dataset-level metadata):
--   gp_data_year = 2023, aged_care_data_year = 2021,
--   health_service_data_year = 2023
-- =====================================================================

SELECT
    -- Identifiers
    sp.sa2_code,
    sp.sa2_name,
    COALESCE(ld.lga_name, 'South Gippsland')           AS lga_name,
    sp.remoteness_area,

    -- Historical older population — 65+
    sp.pop_65plus_2011,
    sp.pop_65plus_2016,
    sp.population_65_plus                              AS pop_65plus_2021,

    -- Historical older population — 65-74
    sp.pop_65_74_2011,
    sp.pop_65_74_2016,
    sp.pop_65_74_2021,

    -- Historical older population — 75-84
    sp.pop_75_84_2011,
    sp.pop_75_84_2016,
    sp.pop_75_84_2021,

    -- Historical older population — 85+
    sp.pop_85plus_2011,
    sp.pop_85plus_2016,
    sp.pop_85plus_2021,

    -- Health service supply (counts spatially corrected by 028)
    sp.gp_count,
    sp.gp_clinic_count,
    sp.health_service_count,
    am.residential_places::integer                     AS aged_care_places,
    sp.aged_care_facility_count,
    sp.hospital_count,
    sp.pharmacy_count,
    sp.community_health_count                          AS community_health_service_count,

    -- Nearest-facility distances — km (from 027)
    sp.km_to_nearest_gp,
    sp.km_to_nearest_hospital,
    sp.km_to_nearest_aged_care,
    sp.km_to_nearest_pharmacy,

    -- Data year metadata (dataset-level constants)
    2023                                               AS gp_data_year,
    2021                                               AS aged_care_data_year,
    2023                                               AS health_service_data_year,

    -- Need for assistance (2021 Census)
    hi.need_assistance_65_plus                         AS need_assistance_65plus_count,
    CASE
        WHEN sp.population_65_plus > 0
        THEN ROUND(
            hi.need_assistance_65_plus::numeric
            / sp.population_65_plus::numeric * 100, 2)
        ELSE NULL
    END                                                AS need_assistance_65plus_rate,

    -- Vulnerability indicators
    sp.lone_person_household_pct                       AS lone_person_household_pct,
    NULL::numeric                                      AS low_income_65plus_household_pct,

    -- SEIFA 2021
    sp.seifa_irsd                                      AS seifa_irsd_score,
    sp.seifa_irsd_decile::integer,
    sp.seifa_irsad                                     AS seifa_irsad_score,
    sp.seifa_irsad_decile::integer,

    -- Project-calculated scores
    cs.transport_frequency_score                       AS transport_access_score,
    cs.wellbeing_access_score,
    cs.community_connectedness_score,

    -- Housing / migration (not available — source data not in scope)
    NULL::numeric                                      AS housing_growth_rate_2016_2021,
    NULL::integer                                      AS dwelling_count_2016,
    NULL::integer                                      AS dwelling_count_2021,
    NULL::integer                                      AS dwelling_approvals_recent,
    NULL::numeric                                      AS net_internal_migration_2016_2021,
    NULL::numeric                                      AS older_population_migration_rate,

    -- Demographics
    sp.median_age_2021,
    sp.population_density_2021

FROM sa2_profile sp
LEFT JOIN sa2_lga_map       slm ON slm.sa2_code = sp.sa2_code
LEFT JOIN lga_dimension     ld  ON ld.lga_code  = slm.lga_code
LEFT JOIN aged_care_metrics am  ON am.sa2_code  = sp.sa2_code
LEFT JOIN health_indicators hi  ON hi.sa2_code  = sp.sa2_code
LEFT JOIN community_scores  cs  ON cs.sa2_code  = sp.sa2_code
WHERE sp.sa2_code NOT IN ('297979799', '299999499')
  AND sp.population_65_plus > 10
ORDER BY sp.sa2_code;
