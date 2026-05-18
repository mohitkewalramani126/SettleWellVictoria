-- =====================================================================
-- null_check_master.sql  —  SettleWell Victoria Data Quality Check
-- Updated after migrations 020–028 (geometry, distances, spatial counts)
--
-- Pure SQL (no DO blocks, no temp tables). Runs as one statement.
-- Export: right-click result → Export Results → CSV
--
-- SECTIONS:
--   A. Row Counts
--   B. NULL Rates — core tables
--   C. Score Range Sanity
--   D. Cross-Table Integrity
--   E. Metro Baseline Completeness
--   F. Map Layer Cache Coverage
--   G. Cluster Completeness
--   H. Outliers (z-score > 4)
--   I. Historical Population (020)
--   J. Geometry & Spatial (026)
--   K. Distance Columns (027)
--   L. Facility Count Sanity (028 spatial correction)
-- =====================================================================

WITH

-- ── A: row count aggregates ───────────────────────────────────────────
sa2_agg AS (
    SELECT
        COUNT(*)                                                AS total,
        COUNT(*) FILTER (WHERE sa2_name IS NULL)                AS n_name,
        COUNT(*) FILTER (WHERE population_total IS NULL)        AS n_pop_total,
        COUNT(*) FILTER (WHERE population_65_plus IS NULL)      AS n_pop_65,
        COUNT(*) FILTER (WHERE median_household_income IS NULL) AS n_income,
        COUNT(*) FILTER (WHERE seifa_irsd IS NULL)              AS n_irsd,
        COUNT(*) FILTER (WHERE seifa_irsad IS NULL)             AS n_irsad,
        COUNT(*) FILTER (WHERE lone_person_household_pct IS NULL) AS n_lone,
        COUNT(*) FILTER (WHERE volunteering_rate IS NULL)       AS n_vol,
        COUNT(*) FILTER (WHERE centroid_lat IS NULL)            AS n_lat,
        COUNT(*) FILTER (WHERE centroid_lng IS NULL)            AS n_lng
    FROM sa2_profile
),
lga_agg    AS (SELECT COUNT(*) AS total FROM lga_dimension),
health_agg AS (
    SELECT
        COUNT(*)                                                   AS total,
        COUNT(*) FILTER (WHERE arthritis_pct IS NULL)              AS n_arth,
        COUNT(*) FILTER (WHERE asthma_pct IS NULL)                 AS n_asthma,
        COUNT(*) FILTER (WHERE diabetes_pct IS NULL)               AS n_diab,
        COUNT(*) FILTER (WHERE heart_disease_pct IS NULL)          AS n_heart,
        COUNT(*) FILTER (WHERE mental_health_pct IS NULL)          AS n_mental,
        COUNT(*) FILTER (WHERE stroke_pct IS NULL)                 AS n_stroke,
        COUNT(*) FILTER (WHERE kidney_disease_pct IS NULL)         AS n_kidney,
        COUNT(*) FILTER (WHERE lung_condition_pct IS NULL)         AS n_lung,
        COUNT(*) FILTER (WHERE dementia_pct IS NULL)               AS n_dem,
        COUNT(*) FILTER (WHERE need_assistance_total IS NULL)      AS n_assist,
        COUNT(*) FILTER (WHERE need_assistance_65_plus IS NULL)    AS n_assist65
    FROM health_indicators
),
aged_agg AS (
    SELECT
        COUNT(*)                                                   AS total,
        COUNT(*) FILTER (WHERE residential_places IS NULL)         AS n_res,
        COUNT(*) FILTER (WHERE home_care_packages IS NULL)         AS n_hcp,
        COUNT(*) FILTER (WHERE occupancy_rate_pct IS NULL)         AS n_occ,
        COUNT(*) FILTER (WHERE aged_care_places_per_1000 IS NULL)  AS n_acp
    FROM aged_care_metrics
),
afford_agg AS (
    SELECT
        COUNT(*)                                                   AS total,
        COUNT(*) FILTER (WHERE median_weekly_rent IS NULL)         AS n_rent,
        COUNT(*) FILTER (WHERE rental_stress_pct IS NULL)          AS n_stress,
        COUNT(*) FILTER (WHERE rent_to_pension_ratio IS NULL)      AS n_ratio,
        COUNT(*) FILTER (WHERE age_pension_weekly IS NULL)         AS n_pension,
        COUNT(*) FILTER (WHERE vacancy_rate IS NULL)               AS n_vacancy,
        MIN(median_weekly_rent)                                    AS rent_min,
        MAX(median_weekly_rent)                                    AS rent_max,
        AVG(median_weekly_rent)                                    AS rent_avg,
        MIN(rent_to_pension_ratio)                                 AS ratio_min,
        MAX(rent_to_pension_ratio)                                 AS ratio_max,
        AVG(rent_to_pension_ratio)                                 AS ratio_avg,
        MIN(rental_stress_pct)                                     AS stress_min,
        MAX(rental_stress_pct)                                     AS stress_max,
        AVG(rental_stress_pct)                                     AS stress_avg
    FROM affordability_metrics
),
scores_agg AS (
    SELECT
        COUNT(*)                                                         AS total,
        COUNT(*) FILTER (WHERE wellbeing_access_score IS NULL)           AS n_was,
        COUNT(*) FILTER (WHERE community_connectedness_score IS NULL)    AS n_ccs,
        COUNT(*) FILTER (WHERE transport_frequency_score IS NULL)        AS n_transport,
        COUNT(*) FILTER (WHERE volunteering_rate_percentile IS NULL)     AS n_vol_pct,
        COUNT(*) FILTER (WHERE lone_household_percentile IS NULL)        AS n_lone_pct,
        COUNT(*) FILTER (WHERE cluster_id IS NULL)                       AS n_cluster,
        MIN(wellbeing_access_score)                                      AS was_min,
        MAX(wellbeing_access_score)                                      AS was_max,
        AVG(wellbeing_access_score)                                      AS was_avg,
        MIN(community_connectedness_score)                               AS ccs_min,
        MAX(community_connectedness_score)                               AS ccs_max,
        AVG(community_connectedness_score)                               AS ccs_avg,
        MIN(transport_frequency_score)                                   AS tfs_min,
        MAX(transport_frequency_score)                                   AS tfs_max,
        AVG(transport_frequency_score)                                   AS tfs_avg
    FROM community_scores
),
safety_agg AS (
    SELECT
        COUNT(*)                                                       AS total,
        COUNT(*) FILTER (WHERE total_offences_per_100k IS NULL)        AS n_off,
        COUNT(*) FILTER (WHERE property_crime_rate IS NULL)            AS n_prop,
        COUNT(*) FILTER (WHERE violent_crime_rate IS NULL)             AS n_viol,
        COUNT(*) FILTER (WHERE family_violence_rate IS NULL)           AS n_fv,
        COUNT(*) FILTER (WHERE crime_data_period IS NULL)              AS n_period,
        COUNT(*) FILTER (WHERE safety_score IS NULL)                   AS n_ss,
        MIN(safety_score)                                              AS ss_min,
        MAX(safety_score)                                              AS ss_max,
        AVG(safety_score)                                              AS ss_avg
    FROM safety_metrics
),
geom_agg AS (
    SELECT
        COUNT(*)                                            AS total,
        COUNT(*) FILTER (WHERE geom IS NULL)               AS n_geom,
        COUNT(*) FILTER (WHERE geom_simplified IS NULL)    AS n_geom_s,
        COUNT(*) FILTER (WHERE bbox_min_lng IS NULL)       AS n_bbox
    FROM sa2_geometry
),
fac_agg AS (
    SELECT
        COUNT(*)                                                              AS total,
        COUNT(*) FILTER (WHERE geom IS NULL)                                 AS n_geom,
        COUNT(*) FILTER (WHERE sa2_code IS NULL)                             AS n_sa2,
        COUNT(*) FILTER (WHERE facility_type = 'gp')                         AS n_gp,
        COUNT(*) FILTER (WHERE facility_type = 'gp'    AND geom IS NOT NULL) AS n_gp_geom,
        COUNT(*) FILTER (WHERE facility_type = 'hospital')                   AS n_hosp,
        COUNT(*) FILTER (WHERE facility_type = 'hospital' AND geom IS NOT NULL) AS n_hosp_geom,
        COUNT(*) FILTER (WHERE facility_type = 'aged_care')                  AS n_ac,
        COUNT(*) FILTER (WHERE facility_type = 'aged_care' AND geom IS NOT NULL) AS n_ac_geom,
        COUNT(*) FILTER (WHERE facility_type = 'pharmacy')                   AS n_pharm,
        COUNT(*) FILTER (WHERE facility_type = 'pharmacy' AND geom IS NOT NULL) AS n_pharm_geom
    FROM facility_locations
),
lga_map_agg  AS (SELECT COUNT(*) AS total FROM sa2_lga_map),
post_map_agg AS (SELECT COUNT(*) AS total FROM sa2_postcode_map),
metro_agg    AS (SELECT COUNT(*) AS total FROM metro_baseline_metrics),

-- ── Historical population (020) ───────────────────────────────────────
hist_agg AS (
    SELECT
        COUNT(*)                                                       AS total,
        COUNT(*) FILTER (WHERE pop_65plus_2011    IS NOT NULL)         AS has_2011,
        COUNT(*) FILTER (WHERE pop_65plus_2016    IS NOT NULL)         AS has_2016,
        COUNT(*) FILTER (WHERE pop_65_74_2021     IS NOT NULL)         AS has_bands,
        COUNT(*) FILTER (WHERE remoteness_area    IS NOT NULL)         AS has_ra,
        COUNT(*) FILTER (WHERE seifa_irsd_decile  IS NOT NULL)         AS has_decile,
        COUNT(*) FILTER (WHERE median_age_2021    IS NOT NULL)         AS has_medage,
        COUNT(*) FILTER (WHERE area_sqkm          IS NOT NULL)         AS has_area,
        COUNT(*) FILTER (WHERE population_density_2021 IS NOT NULL)    AS has_density,
        -- 3-point trend tier (2011+2016+2021 all present)
        COUNT(*) FILTER (
            WHERE pop_65plus_2011 IS NOT NULL
              AND pop_65plus_2016 IS NOT NULL
              AND population_65_plus IS NOT NULL
        )                                                              AS tier3,
        -- 2-point trend tier
        COUNT(*) FILTER (
            WHERE pop_65plus_2011 IS NULL
              AND pop_65plus_2016 IS NOT NULL
              AND population_65_plus IS NOT NULL
        )                                                              AS tier2,
        -- 1-point only
        COUNT(*) FILTER (
            WHERE pop_65plus_2016 IS NULL
              AND population_65_plus IS NOT NULL
        )                                                              AS tier1
    FROM sa2_profile
),

-- ── Distance columns (027) ────────────────────────────────────────────
dist_agg AS (
    SELECT
        COUNT(*) FILTER (WHERE km_to_nearest_gp IS NOT NULL)          AS has_gp,
        COUNT(*) FILTER (WHERE km_to_nearest_hospital IS NOT NULL)     AS has_hosp,
        COUNT(*) FILTER (WHERE km_to_nearest_aged_care IS NOT NULL)    AS has_ac,
        COUNT(*) FILTER (WHERE km_to_nearest_pharmacy IS NOT NULL)     AS has_pharm,
        COUNT(*)                                                        AS total
    FROM sa2_profile
),
dist_stats AS (
    SELECT
        MIN(km_to_nearest_gp)::numeric          AS gp_min,
        MAX(km_to_nearest_gp)::numeric          AS gp_max,
        ROUND(AVG(km_to_nearest_gp)::numeric,1) AS gp_avg,
        MIN(km_to_nearest_hospital)::numeric    AS hosp_min,
        MAX(km_to_nearest_hospital)::numeric    AS hosp_max,
        ROUND(AVG(km_to_nearest_hospital)::numeric,1) AS hosp_avg,
        MIN(km_to_nearest_aged_care)::numeric   AS ac_min,
        MAX(km_to_nearest_aged_care)::numeric   AS ac_max,
        ROUND(AVG(km_to_nearest_aged_care)::numeric,1) AS ac_avg,
        MIN(km_to_nearest_pharmacy)::numeric    AS ph_min,
        MAX(km_to_nearest_pharmacy)::numeric    AS ph_max,
        ROUND(AVG(km_to_nearest_pharmacy)::numeric,1) AS ph_avg
    FROM sa2_profile
),

-- ── Facility count sanity (028 spatial correction) ────────────────────
fac_count_agg AS (
    SELECT
        SUM(gp_count)                 AS sum_gp,
        SUM(hospital_count)           AS sum_hosp,
        SUM(pharmacy_count)           AS sum_pharm,
        SUM(aged_care_facility_count) AS sum_ac,
        SUM(community_health_count)   AS sum_ch,
        MAX(gp_count)                 AS max_gp,
        MAX(hospital_count)           AS max_hosp,
        COUNT(*) FILTER (WHERE gp_count = 0 AND km_to_nearest_gp < 5)
                                      AS gp_artefacts,   -- should be 0 after 028
        COUNT(*) FILTER (WHERE gp_count = 0 AND km_to_nearest_gp > 10
                           AND population_65_plus > 50)
                                      AS gp_true_deserts
    FROM sa2_profile
),

-- ── Cross-table integrity ─────────────────────────────────────────────
orphan_cs AS (
    SELECT COUNT(*) AS n FROM community_scores
    WHERE sa2_code NOT IN (SELECT sa2_code FROM sa2_profile)
),
orphan_am AS (
    SELECT COUNT(*) AS n FROM affordability_metrics
    WHERE sa2_code NOT IN (SELECT sa2_code FROM sa2_profile)
),
missing_lga_map AS (
    SELECT COUNT(*) AS n FROM sa2_profile
    WHERE sa2_code NOT IN (SELECT sa2_code FROM sa2_lga_map)
),
missing_cs AS (
    SELECT COUNT(*) AS n FROM sa2_profile
    WHERE sa2_code NOT IN (SELECT sa2_code FROM community_scores)
),
missing_hi AS (
    SELECT COUNT(*) AS n FROM sa2_profile
    WHERE sa2_code NOT IN (SELECT sa2_code FROM health_indicators)
),
missing_am AS (
    SELECT COUNT(*) AS n FROM sa2_profile
    WHERE sa2_code NOT IN (SELECT sa2_code FROM affordability_metrics)
),
missing_geom AS (
    SELECT COUNT(*) AS n FROM sa2_profile
    WHERE sa2_code::text NOT IN (SELECT sa2_code FROM sa2_geometry)
),
missing_safety AS (
    SELECT COUNT(DISTINCT lga_code) AS n FROM sa2_lga_map
    WHERE lga_code NOT IN (SELECT lga_code FROM safety_metrics)
),
missing_fac_geom AS (
    SELECT COUNT(*) AS n FROM facility_locations WHERE geom IS NULL
),
missing_geom_s AS (
    SELECT COUNT(*) AS n FROM sa2_geometry WHERE geom_simplified IS NULL
),

-- ── Metro baseline expected keys ──────────────────────────────────────
metro_keys AS (
    SELECT k FROM (VALUES
        ('gp_per_1000_over_65'),
        ('pharmacy_per_1000_over_65'),
        ('hospital_per_1000_over_65'),
        ('aged_care_places_per_1000_over_65'),
        ('safety_total_offences')
    ) AS t(k)
),

-- ── Map layer cache ───────────────────────────────────────────────────
layer_cache AS (
    SELECT layer, COUNT(*) AS cached
    FROM map_layer_cache
    GROUP BY layer
),

-- ── Outlier stats ─────────────────────────────────────────────────────
rent_stats AS (
    SELECT AVG(median_weekly_rent) AS avg, STDDEV(median_weekly_rent) AS sd
    FROM affordability_metrics
),
crime_stats AS (
    SELECT AVG(total_offences_per_100k) AS avg, STDDEV(total_offences_per_100k) AS sd
    FROM safety_metrics
),
aged_stats AS (
    SELECT AVG(aged_care_places_per_1000) AS avg, STDDEV(aged_care_places_per_1000) AS sd
    FROM aged_care_metrics WHERE aged_care_places_per_1000 IS NOT NULL
)

-- =====================================================================
-- A. ROW COUNTS
-- =====================================================================
SELECT 'A. Row Counts' AS section, 'sa2_profile'          AS check_name, 'expected ~524'    AS detail, total::text AS value, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END AS status FROM sa2_agg
UNION ALL
SELECT 'A. Row Counts', 'lga_dimension',           'expected ~79',    total::text, CASE WHEN total BETWEEN 77 AND 85  THEN 'OK' ELSE 'WARN' END FROM lga_agg
UNION ALL
SELECT 'A. Row Counts', 'health_indicators',       'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM health_agg
UNION ALL
SELECT 'A. Row Counts', 'aged_care_metrics',       'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM aged_agg
UNION ALL
SELECT 'A. Row Counts', 'affordability_metrics',   'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM afford_agg
UNION ALL
SELECT 'A. Row Counts', 'community_scores',        'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM scores_agg
UNION ALL
SELECT 'A. Row Counts', 'safety_metrics',          'expected ~79',    total::text, CASE WHEN total BETWEEN 77 AND 81  THEN 'OK' ELSE 'WARN' END FROM safety_agg
UNION ALL
SELECT 'A. Row Counts', 'sa2_lga_map',             'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM lga_map_agg
UNION ALL
SELECT 'A. Row Counts', 'sa2_postcode_map',        'expected ~524',   total::text, CASE WHEN total BETWEEN 520 AND 530 THEN 'OK' ELSE 'WARN' END FROM post_map_agg
UNION ALL
SELECT 'A. Row Counts', 'sa2_geometry',            'expected 522',    total::text, CASE WHEN total BETWEEN 520 AND 525 THEN 'OK' ELSE 'WARN' END FROM geom_agg
UNION ALL
SELECT 'A. Row Counts', 'facility_locations (all)', 'all types',      total::text, 'INFO' FROM fac_agg
UNION ALL
SELECT 'A. Row Counts', 'facility_locations — gp', 'expected 2152',   n_gp::text,  CASE WHEN n_gp BETWEEN 2100 AND 2200 THEN 'OK' ELSE 'WARN' END FROM fac_agg
UNION ALL
SELECT 'A. Row Counts', 'facility_locations — hospital', 'expected 324', n_hosp::text, CASE WHEN n_hosp BETWEEN 300 AND 360 THEN 'OK' ELSE 'WARN' END FROM fac_agg
UNION ALL
SELECT 'A. Row Counts', 'facility_locations — aged_care', 'expected 1761', n_ac::text, CASE WHEN n_ac BETWEEN 1700 AND 1850 THEN 'OK' ELSE 'WARN' END FROM fac_agg
UNION ALL
SELECT 'A. Row Counts', 'facility_locations — pharmacy', 'expected 1435', n_pharm::text, CASE WHEN n_pharm BETWEEN 1400 AND 1500 THEN 'OK' ELSE 'WARN' END FROM fac_agg
UNION ALL
SELECT 'A. Row Counts', 'metro_baseline_metrics',  'expected >= 4',   total::text, CASE WHEN total >= 4 THEN 'OK' ELSE 'WARN' END FROM metro_agg

-- =====================================================================
-- B. NULL RATES — sa2_profile core
-- =====================================================================
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.sa2_name',                 n_name::text    ||' of '||total::text||' NULL', ROUND(n_name    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_name    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_name    >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.population_total',          n_pop_total::text||' of '||total::text||' NULL', ROUND(n_pop_total*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_pop_total*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_pop_total>0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.population_65_plus',        n_pop_65::text  ||' of '||total::text||' NULL', ROUND(n_pop_65  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_pop_65  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_pop_65  >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.median_household_income',   n_income::text  ||' of '||total::text||' NULL', ROUND(n_income  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_income  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_income  >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.seifa_irsd',                n_irsd::text    ||' of '||total::text||' NULL', ROUND(n_irsd    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_irsd    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_irsd    >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.seifa_irsad',               n_irsad::text   ||' of '||total::text||' NULL', ROUND(n_irsad   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_irsad   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_irsad   >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.lone_person_household_pct', n_lone::text    ||' of '||total::text||' NULL', ROUND(n_lone    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_lone    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_lone    >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.volunteering_rate',         n_vol::text     ||' of '||total::text||' NULL', ROUND(n_vol     *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_vol     *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_vol     >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.centroid_lat',              n_lat::text     ||' of '||total::text||' NULL', ROUND(n_lat     *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_lat     *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_lat     >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_profile.centroid_lng',              n_lng::text     ||' of '||total::text||' NULL', ROUND(n_lng     *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_lng     *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_lng     >0 THEN 'NOTE' ELSE 'OK' END FROM sa2_agg

UNION ALL SELECT 'B. NULL Rates', 'health_indicators.arthritis_pct',          n_arth::text   ||' of '||total::text||' NULL', ROUND(n_arth   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_arth   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_arth   >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.asthma_pct',             n_asthma::text ||' of '||total::text||' NULL', ROUND(n_asthma *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_asthma *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_asthma >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.diabetes_pct',           n_diab::text   ||' of '||total::text||' NULL', ROUND(n_diab   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_diab   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_diab   >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.heart_disease_pct',      n_heart::text  ||' of '||total::text||' NULL', ROUND(n_heart  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_heart  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_heart  >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.mental_health_pct',      n_mental::text ||' of '||total::text||' NULL', ROUND(n_mental *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_mental *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_mental >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.stroke_pct',             n_stroke::text ||' of '||total::text||' NULL', ROUND(n_stroke *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_stroke *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_stroke >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.kidney_disease_pct',     n_kidney::text ||' of '||total::text||' NULL', ROUND(n_kidney *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_kidney *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_kidney >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.lung_condition_pct',     n_lung::text   ||' of '||total::text||' NULL', ROUND(n_lung   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_lung   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_lung   >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.dementia_pct',           n_dem::text    ||' of '||total::text||' NULL', ROUND(n_dem    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_dem    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_dem    >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.need_assistance_total',  n_assist::text ||' of '||total::text||' NULL', ROUND(n_assist *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_assist *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_assist >0 THEN 'NOTE' ELSE 'OK' END FROM health_agg
UNION ALL SELECT 'B. NULL Rates', 'health_indicators.need_assistance_65_plus',n_assist65::text||' of '||total::text||' NULL',ROUND(n_assist65*100.0/NULLIF(total,0),1)||'%',CASE WHEN n_assist65*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_assist65>0 THEN 'NOTE' ELSE 'OK' END FROM health_agg

UNION ALL SELECT 'B. NULL Rates', 'aged_care_metrics.residential_places',         n_res::text||' of '||total::text||' NULL', ROUND(n_res*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_res*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_res>0 THEN 'NOTE' ELSE 'OK' END FROM aged_agg
UNION ALL SELECT 'B. NULL Rates', 'aged_care_metrics.home_care_packages',          n_hcp::text||' of '||total::text||' NULL', ROUND(n_hcp*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_hcp*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_hcp>0 THEN 'NOTE' ELSE 'OK' END FROM aged_agg
UNION ALL SELECT 'B. NULL Rates', 'aged_care_metrics.occupancy_rate_pct',          n_occ::text||' of '||total::text||' NULL', ROUND(n_occ*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_occ*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_occ>0 THEN 'NOTE' ELSE 'OK' END FROM aged_agg
UNION ALL SELECT 'B. NULL Rates', 'aged_care_metrics.aged_care_places_per_1000',   n_acp::text||' of '||total::text||' NULL', ROUND(n_acp*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_acp*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_acp>0 THEN 'NOTE' ELSE 'OK' END FROM aged_agg

UNION ALL SELECT 'B. NULL Rates', 'affordability_metrics.median_weekly_rent',     n_rent::text   ||' of '||total::text||' NULL', ROUND(n_rent   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_rent   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_rent   >0 THEN 'NOTE' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'B. NULL Rates', 'affordability_metrics.rental_stress_pct',      n_stress::text ||' of '||total::text||' NULL', ROUND(n_stress *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_stress *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_stress >0 THEN 'NOTE' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'B. NULL Rates', 'affordability_metrics.rent_to_pension_ratio',  n_ratio::text  ||' of '||total::text||' NULL', ROUND(n_ratio  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_ratio  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_ratio  >0 THEN 'NOTE' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'B. NULL Rates', 'affordability_metrics.age_pension_weekly',     n_pension::text||' of '||total::text||' NULL', ROUND(n_pension*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_pension*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_pension>0 THEN 'NOTE' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'B. NULL Rates', 'affordability_metrics.vacancy_rate',           n_vacancy::text||' NULL (expected — not populated)', 'INFO', 'INFO' FROM afford_agg

UNION ALL SELECT 'B. NULL Rates', 'community_scores.wellbeing_access_score',         n_was::text      ||' of '||total::text||' NULL', ROUND(n_was      *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_was      *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_was      >0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'B. NULL Rates', 'community_scores.community_connectedness_score',  n_ccs::text      ||' of '||total::text||' NULL', ROUND(n_ccs      *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_ccs      *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_ccs      >0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'B. NULL Rates', 'community_scores.transport_frequency_score',      n_transport::text||' of '||total::text||' NULL', ROUND(n_transport*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_transport*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_transport>0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'B. NULL Rates', 'community_scores.volunteering_rate_percentile',   n_vol_pct::text  ||' of '||total::text||' NULL', ROUND(n_vol_pct  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_vol_pct  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_vol_pct  >0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'B. NULL Rates', 'community_scores.lone_household_percentile',      n_lone_pct::text ||' of '||total::text||' NULL', ROUND(n_lone_pct *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_lone_pct *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_lone_pct >0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'B. NULL Rates', 'community_scores.cluster_id',                     n_cluster::text  ||' of '||total::text||' NULL', ROUND(n_cluster  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_cluster  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_cluster  >0 THEN 'NOTE' ELSE 'OK' END FROM scores_agg

UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.total_offences_per_100k', n_off::text   ||' of '||total::text||' NULL', ROUND(n_off   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_off   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_off   >0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.property_crime_rate',     n_prop::text  ||' of '||total::text||' NULL', ROUND(n_prop  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_prop  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_prop  >0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.violent_crime_rate',      n_viol::text  ||' of '||total::text||' NULL', ROUND(n_viol  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_viol  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_viol  >0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.family_violence_rate',    n_fv::text    ||' of '||total::text||' NULL', ROUND(n_fv    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_fv    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_fv    >0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.crime_data_period',       n_period::text||' of '||total::text||' NULL', ROUND(n_period*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_period*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_period>0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'B. NULL Rates', 'safety_metrics.safety_score',            n_ss::text    ||' of '||total::text||' NULL', ROUND(n_ss    *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_ss    *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_ss    >0 THEN 'NOTE' ELSE 'OK' END FROM safety_agg

UNION ALL SELECT 'B. NULL Rates', 'sa2_geometry.geom',           n_geom::text  ||' of '||total::text||' NULL', ROUND(n_geom  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_geom  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_geom  >0 THEN 'NOTE' ELSE 'OK' END FROM geom_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_geometry.geom_simplified', n_geom_s::text||' of '||total::text||' NULL', ROUND(n_geom_s*100.0/NULLIF(total,0),1)||'%', CASE WHEN n_geom_s*100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_geom_s>0 THEN 'NOTE' ELSE 'OK' END FROM geom_agg
UNION ALL SELECT 'B. NULL Rates', 'sa2_geometry.bbox_min_lng',   n_bbox::text  ||' of '||total::text||' NULL', ROUND(n_bbox  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_bbox  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_bbox  >0 THEN 'NOTE' ELSE 'OK' END FROM geom_agg
UNION ALL SELECT 'B. NULL Rates', 'facility_locations.geom',     n_geom::text  ||' of '||total::text||' NULL', ROUND(n_geom  *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_geom  *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_geom  >0 THEN 'NOTE' ELSE 'OK' END FROM fac_agg
UNION ALL SELECT 'B. NULL Rates', 'facility_locations.sa2_code', n_sa2::text   ||' of '||total::text||' NULL', ROUND(n_sa2   *100.0/NULLIF(total,0),1)||'%', CASE WHEN n_sa2   *100.0/NULLIF(total,0)>5 THEN 'FLAG' WHEN n_sa2   >0 THEN 'NOTE' ELSE 'OK' END FROM fac_agg

-- =====================================================================
-- C. SCORE RANGE SANITY
-- =====================================================================
UNION ALL SELECT 'C. Score Ranges', 'community_connectedness_score',  'min='||ROUND(ccs_min::numeric,2)||'  max='||ROUND(ccs_max::numeric,2), 'avg='||ROUND(ccs_avg::numeric,2), CASE WHEN ccs_min<0 OR ccs_max>100 THEN 'OUT OF BOUNDS' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'C. Score Ranges', 'wellbeing_access_score',         'min='||ROUND(was_min::numeric,2)||'  max='||ROUND(was_max::numeric,2), 'avg='||ROUND(was_avg::numeric,2), CASE WHEN was_min<0 OR was_max>100 THEN 'OUT OF BOUNDS' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'C. Score Ranges', 'transport_frequency_score',      'min='||ROUND(tfs_min::numeric,2)||'  max='||ROUND(tfs_max::numeric,2), 'avg='||ROUND(tfs_avg::numeric,2), CASE WHEN tfs_min<0 OR tfs_max>100 THEN 'OUT OF BOUNDS' ELSE 'OK' END FROM scores_agg
UNION ALL SELECT 'C. Score Ranges', 'safety_score',                   'min='||ROUND(ss_min::numeric,2)||'  max='||ROUND(ss_max::numeric,2),   'avg='||ROUND(ss_avg::numeric,2),  CASE WHEN ss_min<0  OR ss_max>100  THEN 'OUT OF BOUNDS' ELSE 'OK' END FROM safety_agg
UNION ALL SELECT 'C. Score Ranges', 'median_weekly_rent',     'min=$'||ROUND(rent_min::numeric,0)||'  max=$'||ROUND(rent_max::numeric,0),    'avg=$'||ROUND(rent_avg::numeric,0),  CASE WHEN rent_min<50 THEN 'WARN — low' WHEN rent_max>2500 THEN 'WARN — high' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'C. Score Ranges', 'rent_to_pension_ratio',  'min='||ROUND(ratio_min::numeric,1)||'%  max='||ROUND(ratio_max::numeric,1)||'%', 'avg='||ROUND(ratio_avg::numeric,1)||'%', CASE WHEN ratio_min<0 OR ratio_max>300 THEN 'WARN' ELSE 'OK' END FROM afford_agg
UNION ALL SELECT 'C. Score Ranges', 'rental_stress_pct',      'min='||ROUND(stress_min::numeric,1)||'%  max='||ROUND(stress_max::numeric,1)||'%', 'avg='||ROUND(stress_avg::numeric,1)||'%', CASE WHEN stress_min<0 OR stress_max>100 THEN 'OUT OF BOUNDS' ELSE 'OK' END FROM afford_agg

-- =====================================================================
-- D. CROSS-TABLE INTEGRITY
-- =====================================================================
UNION ALL SELECT 'D. Integrity', 'community_scores orphans',           'rows with no sa2_profile parent',       n::text, CASE WHEN n=0 THEN 'OK' ELSE 'FAIL' END FROM orphan_cs
UNION ALL SELECT 'D. Integrity', 'affordability_metrics orphans',      'rows with no sa2_profile parent',       n::text, CASE WHEN n=0 THEN 'OK' ELSE 'FAIL' END FROM orphan_am
UNION ALL SELECT 'D. Integrity', 'sa2_profile → sa2_lga_map',         'SA2s with no LGA mapping',              n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_lga_map
UNION ALL SELECT 'D. Integrity', 'sa2_profile → community_scores',    'SA2s missing from community_scores',    n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_cs
UNION ALL SELECT 'D. Integrity', 'sa2_profile → health_indicators',   'SA2s missing from health_indicators',   n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_hi
UNION ALL SELECT 'D. Integrity', 'sa2_profile → affordability_metrics','SA2s missing from affordability_metrics',n::text,CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_am
UNION ALL SELECT 'D. Integrity', 'sa2_profile → sa2_geometry',        'SA2s missing geometry (expect 2)',      n::text, CASE WHEN n<=2 THEN 'OK' ELSE 'WARN' END FROM missing_geom
UNION ALL SELECT 'D. Integrity', 'sa2_lga_map → safety_metrics',      'LGAs in map with no safety data',       n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_safety
UNION ALL SELECT 'D. Integrity', 'facility_locations.geom',           'facilities missing PostGIS geometry',   n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_fac_geom
UNION ALL SELECT 'D. Integrity', 'sa2_geometry.geom_simplified',      'SA2s missing simplified geometry',      n::text, CASE WHEN n=0 THEN 'OK' ELSE 'WARN' END FROM missing_geom_s

-- =====================================================================
-- E. METRO BASELINE COMPLETENESS
-- =====================================================================
UNION ALL
SELECT 'E. Metro Baseline', m.metric_key,
    'metro_avg=' || m.metro_avg_value || '  unit=' || COALESCE(m.unit, '?'),
    m.calculated_at::text, 'PRESENT'
FROM metro_baseline_metrics m
UNION ALL
SELECT 'E. Metro Baseline', mk.k, 'expected key is missing', NULL, 'MISSING'
FROM metro_keys mk
WHERE NOT EXISTS (SELECT 1 FROM metro_baseline_metrics WHERE metric_key = mk.k)

-- =====================================================================
-- F. MAP LAYER CACHE COVERAGE
-- =====================================================================
UNION ALL
SELECT 'F. Map Layer Cache', lc.layer,
    lc.cached || ' of ' || sa2_agg.total || ' SA2s cached',
    ROUND(lc.cached * 100.0 / NULLIF(sa2_agg.total, 0), 1) || '% coverage',
    CASE WHEN lc.cached >= sa2_agg.total * 0.95 THEN 'OK' ELSE 'WARN — incomplete' END
FROM layer_cache lc CROSS JOIN sa2_agg
UNION ALL
SELECT 'F. Map Layer Cache', '(all layers)', 'map_layer_cache is empty', NULL, 'WARN'
WHERE NOT EXISTS (SELECT 1 FROM map_layer_cache)

-- =====================================================================
-- G. CLUSTER COMPLETENESS
-- =====================================================================
UNION ALL SELECT 'G. Clusters', 'community_scores.cluster_id coverage',
    n_cluster::text || ' of ' || total::text || ' NULL',
    ROUND(n_cluster*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN n_cluster = 0 THEN 'OK' WHEN n_cluster*100.0/total < 5 THEN 'NOTE' ELSE 'FLAG' END
FROM scores_agg
UNION ALL
SELECT 'G. Clusters', 'cluster_id — distinct values',
    'expected 5 clusters (k=5)',
    COUNT(DISTINCT cluster_id)::text,
    CASE WHEN COUNT(DISTINCT cluster_id) = 5 THEN 'OK' ELSE 'WARN' END
FROM community_scores WHERE cluster_id IS NOT NULL
UNION ALL
SELECT 'G. Clusters', 'cluster ' || cluster_id::text || ' — SA2 count',
    'min ~80, max ~150 expected',
    COUNT(*)::text,
    CASE WHEN COUNT(*) BETWEEN 50 AND 200 THEN 'OK' ELSE 'WARN — skewed' END
FROM community_scores
WHERE cluster_id IS NOT NULL
GROUP BY cluster_id

-- =====================================================================
-- H. OUTLIERS  (z-score > 4)
-- =====================================================================
UNION ALL
SELECT 'H. Outliers',
    'median_weekly_rent — ' || p.sa2_name,
    'sa2_code=' || am.sa2_code,
    '$' || am.median_weekly_rent || '  z=' || ROUND(((am.median_weekly_rent - s.avg) / NULLIF(s.sd, 0))::numeric, 2),
    'OUTLIER'
FROM affordability_metrics am
JOIN sa2_profile p ON p.sa2_code = am.sa2_code
CROSS JOIN rent_stats s
WHERE am.median_weekly_rent IS NOT NULL
  AND ABS((am.median_weekly_rent - s.avg) / NULLIF(s.sd, 0)) > 4
UNION ALL
SELECT 'H. Outliers',
    'total_offences_per_100k — ' || lm.lga_name,
    'lga_code=' || sm.lga_code,
    sm.total_offences_per_100k || '  z=' || ROUND(((sm.total_offences_per_100k - s.avg) / NULLIF(s.sd, 0))::numeric, 2),
    'OUTLIER'
FROM safety_metrics sm
JOIN lga_dimension lm ON lm.lga_code = sm.lga_code
CROSS JOIN crime_stats s
WHERE sm.total_offences_per_100k IS NOT NULL
  AND ABS((sm.total_offences_per_100k - s.avg) / NULLIF(s.sd, 0)) > 4
UNION ALL
SELECT 'H. Outliers',
    'aged_care_places_per_1000 — ' || p.sa2_name,
    'sa2_code=' || acm.sa2_code,
    acm.aged_care_places_per_1000 || '  z=' || ROUND(((acm.aged_care_places_per_1000 - s.avg) / NULLIF(s.sd, 0))::numeric, 2),
    'OUTLIER'
FROM aged_care_metrics acm
JOIN sa2_profile p ON p.sa2_code = acm.sa2_code
CROSS JOIN aged_stats s
WHERE acm.aged_care_places_per_1000 IS NOT NULL
  AND ABS((acm.aged_care_places_per_1000 - s.avg) / NULLIF(s.sd, 0)) > 4

-- =====================================================================
-- I. HISTORICAL POPULATION (migration 020)
-- =====================================================================
UNION ALL SELECT 'I. Historical Pop', 'pop_65plus_2011 coverage',
    has_2011::text || ' of ' || total::text || ' populated',
    ROUND(has_2011*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_2011*100.0/NULLIF(total,0) >= 60 THEN 'OK' ELSE 'WARN — low coverage' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'pop_65plus_2016 coverage',
    has_2016::text || ' of ' || total::text || ' populated',
    ROUND(has_2016*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_2016*100.0/NULLIF(total,0) >= 80 THEN 'OK' ELSE 'WARN — low coverage' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'pop_65_74/75_84/85+ bands (2021)',
    has_bands::text || ' of ' || total::text || ' populated',
    ROUND(has_bands*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_bands*100.0/NULLIF(total,0) >= 95 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'remoteness_area coverage',
    has_ra::text || ' of ' || total::text || ' populated',
    ROUND(has_ra*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_ra*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'seifa_irsd_decile coverage',
    has_decile::text || ' of ' || total::text || ' populated',
    ROUND(has_decile*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_decile*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'median_age_2021 coverage',
    has_medage::text || ' of ' || total::text || ' populated',
    ROUND(has_medage*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_medage*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'area_sqkm coverage',
    has_area::text || ' of ' || total::text || ' populated',
    ROUND(has_area*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_area*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'population_density_2021 coverage',
    has_density::text || ' of ' || total::text || ' populated',
    ROUND(has_density*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_density*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'trend tier — 3-point (2011+2016+2021)',
    tier3::text || ' SA2s', ROUND(tier3*100.0/NULLIF(total,0),1)||'%', 'INFO'
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'trend tier — 2-point (2016+2021)',
    tier2::text || ' SA2s', ROUND(tier2*100.0/NULLIF(total,0),1)||'%', 'INFO'
FROM hist_agg
UNION ALL SELECT 'I. Historical Pop', 'trend tier — 1-point (2021 only)',
    tier1::text || ' SA2s', ROUND(tier1*100.0/NULLIF(total,0),1)||'%', 'INFO'
FROM hist_agg

-- =====================================================================
-- J. GEOMETRY & SPATIAL (migration 026)
-- =====================================================================
UNION ALL SELECT 'J. Geometry', 'sa2_geometry rows loaded',
    total::text || ' (expect 522)',
    ROUND(total*100.0/524.0,1)||'% of sa2_profile',
    CASE WHEN total BETWEEN 520 AND 524 THEN 'OK' ELSE 'WARN' END
FROM geom_agg
UNION ALL SELECT 'J. Geometry', 'sa2_geometry.geom null count',
    n_geom::text || ' NULL', NULL,
    CASE WHEN n_geom = 0 THEN 'OK' ELSE 'FAIL' END
FROM geom_agg
UNION ALL SELECT 'J. Geometry', 'sa2_geometry.geom_simplified null count',
    n_geom_s::text || ' NULL', NULL,
    CASE WHEN n_geom_s = 0 THEN 'OK' ELSE 'WARN' END
FROM geom_agg
UNION ALL SELECT 'J. Geometry', 'sa2_geometry.bbox populated',
    n_bbox::text || ' NULL bbox', NULL,
    CASE WHEN n_bbox = 0 THEN 'OK' ELSE 'WARN' END
FROM geom_agg
UNION ALL SELECT 'J. Geometry', 'facility_locations.geom — gp',
    n_gp_geom::text || ' of ' || n_gp::text || ' have geom',
    ROUND(n_gp_geom*100.0/NULLIF(n_gp,0),1)||'%',
    CASE WHEN n_gp_geom = n_gp THEN 'OK' ELSE 'FAIL' END
FROM fac_agg
UNION ALL SELECT 'J. Geometry', 'facility_locations.geom — hospital',
    n_hosp_geom::text || ' of ' || n_hosp::text || ' have geom',
    ROUND(n_hosp_geom*100.0/NULLIF(n_hosp,0),1)||'%',
    CASE WHEN n_hosp_geom = n_hosp THEN 'OK' ELSE 'FAIL' END
FROM fac_agg
UNION ALL SELECT 'J. Geometry', 'facility_locations.geom — aged_care',
    n_ac_geom::text || ' of ' || n_ac::text || ' have geom',
    ROUND(n_ac_geom*100.0/NULLIF(n_ac,0),1)||'%',
    CASE WHEN n_ac_geom = n_ac THEN 'OK' ELSE 'FAIL' END
FROM fac_agg
UNION ALL SELECT 'J. Geometry', 'facility_locations.geom — pharmacy',
    n_pharm_geom::text || ' of ' || n_pharm::text || ' have geom',
    ROUND(n_pharm_geom*100.0/NULLIF(n_pharm,0),1)||'%',
    CASE WHEN n_pharm_geom = n_pharm THEN 'OK' ELSE 'FAIL' END
FROM fac_agg

-- =====================================================================
-- K. DISTANCE COLUMNS (migration 027)
-- =====================================================================
UNION ALL SELECT 'K. Distances', 'km_to_nearest_gp coverage',
    has_gp::text || ' of ' || total::text || ' populated',
    ROUND(has_gp*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_gp*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM dist_agg
UNION ALL SELECT 'K. Distances', 'km_to_nearest_hospital coverage',
    has_hosp::text || ' of ' || total::text || ' populated',
    ROUND(has_hosp*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_hosp*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM dist_agg
UNION ALL SELECT 'K. Distances', 'km_to_nearest_aged_care coverage',
    has_ac::text || ' of ' || total::text || ' populated',
    ROUND(has_ac*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_ac*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM dist_agg
UNION ALL SELECT 'K. Distances', 'km_to_nearest_pharmacy coverage',
    has_pharm::text || ' of ' || total::text || ' populated',
    ROUND(has_pharm*100.0/NULLIF(total,0),1)||'%',
    CASE WHEN has_pharm*100.0/NULLIF(total,0) >= 99 THEN 'OK' ELSE 'WARN' END
FROM dist_agg
UNION ALL SELECT 'K. Distances', 'km_to_nearest_gp range',
    'min=' || gp_min || ' km  max=' || gp_max || ' km',
    'avg=' || gp_avg || ' km',
    CASE WHEN gp_min >= 0 AND gp_max < 200 THEN 'OK' ELSE 'WARN — check extremes' END
FROM dist_stats
UNION ALL SELECT 'K. Distances', 'km_to_nearest_hospital range',
    'min=' || hosp_min || ' km  max=' || hosp_max || ' km',
    'avg=' || hosp_avg || ' km',
    CASE WHEN hosp_min >= 0 AND hosp_max < 400 THEN 'OK' ELSE 'WARN — check extremes' END
FROM dist_stats
UNION ALL SELECT 'K. Distances', 'km_to_nearest_aged_care range',
    'min=' || ac_min || ' km  max=' || ac_max || ' km',
    'avg=' || ac_avg || ' km',
    CASE WHEN ac_min >= 0 AND ac_max < 400 THEN 'OK' ELSE 'WARN — check extremes' END
FROM dist_stats
UNION ALL SELECT 'K. Distances', 'km_to_nearest_pharmacy range',
    'min=' || ph_min || ' km  max=' || ph_max || ' km',
    'avg=' || ph_avg || ' km',
    CASE WHEN ph_min >= 0 AND ph_max < 300 THEN 'OK' ELSE 'WARN — check extremes' END
FROM dist_stats

-- =====================================================================
-- L. FACILITY COUNT SANITY (migration 028 spatial correction)
-- =====================================================================
UNION ALL SELECT 'L. Facility Counts', 'total GPs across all SA2s',
    sum_gp::text, 'max single SA2: ' || max_gp,
    CASE WHEN sum_gp BETWEEN 1800 AND 2500 THEN 'OK' ELSE 'WARN' END
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'total hospitals across all SA2s',
    sum_hosp::text, 'max single SA2: ' || max_hosp,
    CASE WHEN sum_hosp BETWEEN 250 AND 400 THEN 'OK' ELSE 'WARN' END
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'total pharmacies across all SA2s',
    sum_pharm::text, NULL,
    CASE WHEN sum_pharm BETWEEN 1200 AND 1600 THEN 'OK' ELSE 'WARN' END
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'total aged care facilities',
    sum_ac::text, NULL,
    CASE WHEN sum_ac BETWEEN 1400 AND 2000 THEN 'OK' ELSE 'WARN' END
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'total community health services',
    sum_ch::text, NULL, 'INFO'
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'boundary artefacts remaining (gp_count=0 AND km<5)',
    gp_artefacts::text || ' SA2s',
    'should be 0 after migration 028',
    CASE WHEN gp_artefacts = 0 THEN 'OK' WHEN gp_artefacts <= 30 THEN 'NOTE — urban boundary gaps, expected' ELSE 'WARN — re-run 028' END
FROM fac_count_agg
UNION ALL SELECT 'L. Facility Counts', 'genuine GP deserts (gp_count=0 AND km>10 AND pop65>50)',
    gp_true_deserts::text || ' SA2s',
    'real access gaps — expected ~10',
    CASE WHEN gp_true_deserts BETWEEN 5 AND 20 THEN 'OK' ELSE 'NOTE — review' END
FROM fac_count_agg

ORDER BY section, status DESC, check_name;
