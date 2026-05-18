-- =====================================================================
-- 019_iter3_yash_load_sa2_area.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
-- Loads SA2 area (km²) from ABS ASGS 2021 GeoPackage attribute table
-- and computes population_density_2021.
--
-- SOURCE: ASGS_2021_Main_Structure_GDA2020.gpkg, layer SA2_2021_AUST_GDA2020
--         Column: AREA_ALBERS_SQKM (Albers equal-area projection, km²)
--
-- PREREQUISITE: Run 020_prepare_population_data.py to generate sa2_area_sqkm.csv
--   python 020_prepare_population_data.py  -- already handles this via gpkg
--   OR: the CSV was generated separately as sa2_area_sqkm.csv
--
-- IDEMPOTENT: Safe to re-run.
-- =====================================================================

-- -------------------------------------------------------
-- PRE-FLIGHT: Kill idle-in-transaction blockers
-- -------------------------------------------------------
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
  AND state IN ('idle in transaction', 'idle in transaction (aborted)');

SET lock_timeout = '10s';

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Staging table
-- -------------------------------------------------------
DROP TABLE IF EXISTS staging_sa2_area;

CREATE TABLE staging_sa2_area (
    sa2_code          VARCHAR(9) NOT NULL,
    area_albers_sqkm  NUMERIC(12,4)
);

COPY staging_sa2_area (sa2_code, area_albers_sqkm)
FROM '/var/lib/postgresql/data_ingest/sa2_area_sqkm.csv'
DELIMITER ','
CSV HEADER
NULL '';

-- -------------------------------------------------------
-- STEP 2: Apply area to sa2_profile
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET area_sqkm = s.area_albers_sqkm
FROM staging_sa2_area s
WHERE sp.sa2_code::text = s.sa2_code::text;

-- -------------------------------------------------------
-- STEP 3: Compute population density
-- -------------------------------------------------------
UPDATE sa2_profile
SET population_density_2021 = CASE
    WHEN area_sqkm > 0
    THEN ROUND((population_total::numeric / area_sqkm), 4)
    ELSE NULL
END
WHERE area_sqkm IS NOT NULL;

-- -------------------------------------------------------
-- STEP 4: Verify
-- -------------------------------------------------------
SELECT
    COUNT(*) FILTER (WHERE area_sqkm IS NOT NULL)               AS has_area,
    COUNT(*) FILTER (WHERE population_density_2021 IS NOT NULL) AS has_density,
    ROUND(AVG(population_density_2021)::numeric, 1)             AS avg_density,
    MAX(population_density_2021)                                AS max_density,
    MIN(population_density_2021)                                AS min_density
FROM sa2_profile;

COMMIT;
