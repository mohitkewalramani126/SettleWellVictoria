-- =====================================================================
-- 010_iter3_mohit_transport_scores.sql
-- Iteration 3 — Mohit (MAI), Poplytics TP-22
--
-- PURPOSE:
--   Populate community_scores.transport_frequency_score for every
--   Victorian SA2 using real PTV GTFS data.
--
-- APPROACH (real PTV GTFS pipeline):
--   PolygonPTVGTFS.ipynb processes all PTV GTFS modal folders
--   (modes 1–6: regional rail, metro rail, tram, metro bus,
--   regional coach, regional bus). It counts unique weekday trip IDs
--   per SA2 (stop-in-polygon assignment using ASGS 2021 boundaries),
--   caps at the 95th percentile, normalises to 0–100 using min-max
--   scaling, and writes two CSV files:
--       transport_frequency_scores_polygon_method.csv  — full validation output
--       database_transport_scores_polygon_method.csv   — DB-ready (sa2_code + score only)
--   Copy the DB-ready CSV to /var/lib/postgresql/data_ingest/ before
--   running this migration.
--
-- NORMALISATION:
--   score = CLIP(raw_count, 0, p95) / p95 * 100
--   Scores above p95 receive 100. Score 0 = no matched weekday service.
--
-- DATA SOURCE:
--   PTV Open Data Portal — GTFS static feed (May 2026)
--   SA2 boundaries — ASGS 2021 GeoPackage (EPSG:7844 / EPSG:3577 projected)
--   Methodology: SettleWell_Transport_Frequency_Methodology_Report.docx
--
-- DEPENDENCY CHAIN:
--   - Runs after migrations 001–009 (schema + iter2 data in place)
--   - Must run BEFORE 011 (score recalibration reads real transport)
--   - Must run BEFORE 015 (comparison view reads transport via CCS/WAS)
--
-- IDEMPOTENT: Yes — UPDATEs overwrite existing values.
--
-- HOW TO APPLY:
--   1. Run PolygonPTVGTFS.ipynb (GTFS folders must be pre-extracted)
--   2. Copy database_transport_scores_polygon_method.csv to
--      /var/lib/postgresql/data_ingest/
--   3. psql $DATABASE_URL -f 010_iter3_mohit_transport_scores.sql
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Staging table for GTFS pipeline output
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS staging_transport_scores (
    sa2_code                  CHAR(9)      PRIMARY KEY,
    raw_weekday_trips         INTEGER,     -- raw_weekday_service_count from notebook (nullable)
    transport_frequency_score NUMERIC(5,2),-- 95th-pct-capped min-max score 0–100
    pipeline_run_at           TIMESTAMPTZ  DEFAULT NOW(),
    data_source               VARCHAR(50)  DEFAULT 'gtfs_pipeline'
);

-- Truncate staging before reload (idempotent re-run)
TRUNCATE staging_transport_scores;

-- -------------------------------------------------------
-- STEP 2: Load real GTFS pipeline output
--   Produced by PolygonPTVGTFS.ipynb (Mohit)
--   File: database_transport_scores_polygon_method.csv
--   Columns in file: sa2_code, transport_frequency_score
-- -------------------------------------------------------
COPY staging_transport_scores (sa2_code, transport_frequency_score)
FROM '/var/lib/postgresql/data_ingest/database_transport_scores_polygon_method.csv'
DELIMITER ',' CSV HEADER;

-- -------------------------------------------------------
-- STEP 3: Apply scores to community_scores
-- -------------------------------------------------------
-- Ensure every SA2 has a community_scores row
INSERT INTO community_scores (sa2_code)
SELECT sa2_code FROM sa2_profile
ON CONFLICT (sa2_code) DO NOTHING;

-- Write transport_frequency_score from staging to community_scores
UPDATE community_scores cs
SET transport_frequency_score = st.transport_frequency_score
FROM staging_transport_scores st
WHERE cs.sa2_code = st.sa2_code
  AND st.transport_frequency_score IS NOT NULL;

-- -------------------------------------------------------
-- STEP 4: Re-run CCS now that transport is populated
--   (same formula as migration 008 but transport is real)
-- -------------------------------------------------------
WITH ranges AS (
    SELECT
        MIN(community_poi_count)    AS min_poi, MAX(community_poi_count)    AS max_poi,
        MIN(library_count)          AS min_lib, MAX(library_count)          AS max_lib,
        MIN(community_centre_count) AS min_cc,  MAX(community_centre_count) AS max_cc
    FROM community_scores
)
UPDATE community_scores cs
SET community_connectedness_score = ROUND((
        0.25 * COALESCE(cs.volunteering_rate_percentile, 50)
      + 0.20 * (100 - COALESCE(cs.lone_household_percentile, 50))
      + 0.15 * CASE WHEN r.max_poi = r.min_poi THEN 50
                    ELSE 100.0 * (cs.community_poi_count - r.min_poi) / (r.max_poi - r.min_poi) END
      + 0.10 * CASE WHEN r.max_lib = r.min_lib THEN 50
                    ELSE 100.0 * (cs.library_count - r.min_lib) / (r.max_lib - r.min_lib) END
      + 0.10 * CASE WHEN r.max_cc = r.min_cc THEN 50
                    ELSE 100.0 * (cs.community_centre_count - r.min_cc) / (r.max_cc - r.min_cc) END
      -- Transport is now real, no longer COALESCE to 50
      + 0.20 * COALESCE(cs.transport_frequency_score, 50)
    )::numeric, 2)
FROM ranges r;

-- -------------------------------------------------------
-- STEP 5: Re-run WAS now that transport is populated
-- -------------------------------------------------------
WITH gp_counts AS (
    SELECT sa2_code, COUNT(*) AS cnt
    FROM facility_locations WHERE facility_type = 'gp' GROUP BY sa2_code
),
pharm_counts AS (
    SELECT sa2_code, COUNT(*) AS cnt
    FROM facility_locations WHERE facility_type = 'pharmacy' GROUP BY sa2_code
),
metrics AS (
    SELECT
        p.sa2_code,
        CASE WHEN p.population_65_plus > 0
             THEN COALESCE(g.cnt, 0)::numeric * 1000 / p.population_65_plus ELSE 0 END AS gp_per_1000,
        CASE WHEN p.population_65_plus > 0
             THEN COALESCE(ph.cnt, 0)::numeric * 1000 / p.population_65_plus ELSE 0 END AS pharm_per_1000,
        COALESCE(ac.aged_care_places_per_1000, 0) AS aged_care_per_1000
    FROM sa2_profile p
    LEFT JOIN gp_counts    g  ON g.sa2_code  = p.sa2_code
    LEFT JOIN pharm_counts ph ON ph.sa2_code = p.sa2_code
    LEFT JOIN aged_care_metrics ac ON ac.sa2_code = p.sa2_code
),
ranges AS (
    SELECT
        MIN(gp_per_1000)        AS min_gp,  MAX(gp_per_1000)        AS max_gp,
        MIN(pharm_per_1000)     AS min_ph,  MAX(pharm_per_1000)     AS max_ph,
        MIN(aged_care_per_1000) AS min_ac,  MAX(aged_care_per_1000) AS max_ac
    FROM metrics
),
poi_ranges AS (
    SELECT
        MIN(library_count)          AS min_lib, MAX(library_count)          AS max_lib,
        MIN(community_centre_count) AS min_cc,  MAX(community_centre_count) AS max_cc
    FROM community_scores
)
UPDATE community_scores cs
SET wellbeing_access_score = ROUND((
        0.30 * CASE WHEN r.max_gp = r.min_gp THEN 50
                    ELSE 100.0 * (m.gp_per_1000 - r.min_gp) / (r.max_gp - r.min_gp) END
      + 0.15 * CASE WHEN r.max_ph = r.min_ph THEN 50
                    ELSE 100.0 * (m.pharm_per_1000 - r.min_ph) / (r.max_ph - r.min_ph) END
      + 0.10 * CASE WHEN pr.max_lib = pr.min_lib THEN 50
                    ELSE 100.0 * (cs.library_count - pr.min_lib) / (pr.max_lib - pr.min_lib) END
      + 0.10 * CASE WHEN pr.max_cc = pr.min_cc THEN 50
                    ELSE 100.0 * (cs.community_centre_count - pr.min_cc) / (pr.max_cc - pr.min_cc) END
      + 0.15 * CASE WHEN r.max_ac = r.min_ac THEN 50
                    ELSE 100.0 * (m.aged_care_per_1000 - r.min_ac) / (r.max_ac - r.min_ac) END
      -- Transport is now real
      + 0.20 * COALESCE(cs.transport_frequency_score, 50)
    )::numeric, 2)
FROM metrics m
CROSS JOIN ranges r
CROSS JOIN poi_ranges pr
WHERE cs.sa2_code = m.sa2_code;

-- -------------------------------------------------------
-- STEP 6: Sanity check — confirm coverage
-- -------------------------------------------------------
DO $$
DECLARE
    v_total_sa2    INTEGER;
    v_transport_ok INTEGER;
    v_ccs_ok       INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_total_sa2 FROM sa2_profile;
    SELECT COUNT(*) INTO v_transport_ok
      FROM community_scores WHERE transport_frequency_score IS NOT NULL;
    SELECT COUNT(*) INTO v_ccs_ok
      FROM community_scores WHERE community_connectedness_score IS NOT NULL;

    RAISE NOTICE '010 transport scores (real GTFS): %/% SA2s populated', v_transport_ok, v_total_sa2;
    RAISE NOTICE '010 CCS refresh:      %/% SA2s have CCS', v_ccs_ok, v_total_sa2;

    IF v_transport_ok < v_total_sa2 * 0.99 THEN
        RAISE WARNING '010: >1%% of SA2s still have NULL transport_frequency_score';
    END IF;
END$$;

COMMIT;
