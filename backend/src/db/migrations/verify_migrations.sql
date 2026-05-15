-- =====================================================================
-- 024_verify_migrations.sql
-- Run this AFTER 020, 021, 023 have all committed successfully.
-- Verifies that all three migrations applied correctly.
-- =====================================================================

-- -------------------------------------------------------
-- 1. Columns from 020 (historical population)
-- -------------------------------------------------------
SELECT
    COUNT(*) FILTER (WHERE pop_65plus_2011 IS NOT NULL)    AS has_2011_data,
    COUNT(*) FILTER (WHERE pop_65plus_2016 IS NOT NULL)    AS has_2016_data,
    COUNT(*) FILTER (WHERE pop_65_74_2021  IS NOT NULL)    AS has_2021_bands,
    COUNT(*) FILTER (WHERE remoteness_area IS NOT NULL)    AS has_remoteness,
    COUNT(*) FILTER (WHERE seifa_irsd_decile IS NOT NULL)  AS has_seifa,
    COUNT(*) FILTER (WHERE median_age_2021 IS NOT NULL)    AS has_median_age,
    COUNT(*)                                                AS total_rows
FROM sa2_profile;

-- -------------------------------------------------------
-- 2. Tier breakdown from 020
-- -------------------------------------------------------
SELECT
    CASE
        WHEN pop_65plus_2011 IS NOT NULL AND pop_65plus_2016 IS NOT NULL
            THEN '3-point trend (2011+2016+2021)'
        WHEN pop_65plus_2011 IS NULL AND pop_65plus_2016 IS NOT NULL
            THEN '2-point trend (2016+2021 only)'
        WHEN pop_65plus_2016 IS NULL
            THEN '1-point only (new 2021 boundary)'
    END AS trend_model_tier,
    COUNT(*) AS sa2_count
FROM sa2_profile
WHERE population_65_plus IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- -------------------------------------------------------
-- 3. Cross-check 020: G04B vs G01 population_65_plus
--    Should return 0 rows if data is clean (tolerance > 5)
-- -------------------------------------------------------
SELECT
    sp.sa2_code,
    sp.population_65_plus               AS pop_65plus_existing,
    s.pop_65plus_2021_check             AS pop_65plus_g04b,
    ABS(sp.population_65_plus::int - s.pop_65plus_2021_check) AS diff
FROM sa2_profile sp
JOIN staging_population_historical s ON s.sa2_code = sp.sa2_code
WHERE ABS(sp.population_65_plus::int - s.pop_65plus_2021_check) > 5
ORDER BY diff DESC
LIMIT 20;

-- -------------------------------------------------------
-- 4. Columns from 023 (pre-computed metrics)
-- -------------------------------------------------------
SELECT
    COUNT(*) FILTER (WHERE area_sqkm IS NOT NULL)               AS has_area,
    COUNT(*) FILTER (WHERE population_density_2021 IS NOT NULL) AS has_density,
    COUNT(*) FILTER (WHERE gp_count IS NOT NULL)                AS has_gp_count,
    SUM(gp_count)                                               AS total_gps,
    SUM(hospital_count)                                         AS total_hospitals,
    SUM(pharmacy_count)                                         AS total_pharmacies,
    COUNT(*) FILTER (WHERE area_sqkm IS NULL)                   AS missing_area
FROM sa2_profile;

-- -------------------------------------------------------
-- 5. Indexes from 021 — confirm new ones exist
-- -------------------------------------------------------
SELECT tablename, indexname
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
    'idx_sa2_profile_remoteness_area',
    'idx_sa2_profile_cluster_id',
    'idx_community_scores_cluster_id',
    'idx_sa2_geometry_sa2_code'
  )
ORDER BY tablename, indexname;

-- -------------------------------------------------------
-- 6. Melbourne spot-check (all columns together)
-- -------------------------------------------------------
SELECT
    sa2_code, sa2_name,
    pop_65plus_2011, pop_65plus_2016, population_65_plus AS pop_65plus_2021,
    median_age_2021, remoteness_area,
    seifa_irsd_decile, seifa_irsad_decile,
    area_sqkm, population_density_2021,
    gp_count, hospital_count, pharmacy_count
FROM sa2_profile
WHERE sa2_name ILIKE '%Melbourne%'
LIMIT 10;


-- 1. What are the actual population column names in sa2_profile?
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'sa2_profile'
  AND column_name ILIKE '%pop%'
ORDER BY column_name;

-- 2. Did area_sqkm get populated even if density didn't?
SELECT
    COUNT(*) FILTER (WHERE area_sqkm IS NOT NULL)               AS has_area,
    COUNT(*) FILTER (WHERE population_density_2021 IS NOT NULL) AS has_density
FROM sa2_profile;

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'sa2_geometry'
ORDER BY ordinal_position;

SELECT COUNT(*)
FROM sa2_profile sp
JOIN sa2_geometry sg ON sg.sa2_code = sp.sa2_code;

SELECT
    COUNT(*) FILTER (WHERE area_sqkm IS NOT NULL)               AS has_area,
    COUNT(*) FILTER (WHERE population_density_2021 IS NOT NULL) AS has_density,
    ROUND(AVG(population_density_2021)::numeric, 1)             AS avg_density,
    MAX(population_density_2021)                                AS max_density
FROM sa2_profile;

-- sa2_geometry codes
SELECT sa2_code, length(sa2_code) AS len
FROM sa2_geometry
LIMIT 5;

-- sa2_profile codes
SELECT sa2_code::text, length(sa2_code::text) AS len
FROM sa2_profile
LIMIT 5;