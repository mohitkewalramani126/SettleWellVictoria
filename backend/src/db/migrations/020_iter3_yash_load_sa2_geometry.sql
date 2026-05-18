-- =====================================================================
-- 020_iter3_yash_load_sa2_geometry.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Loads SA2 polygon geometry into sa2_geometry and refreshes
--   centroid_lat / centroid_lng in sa2_profile.
--
-- PREREQUISITE:
--   Run 020_export_sa2_geometry.py locally first to generate the CSV,
--   then upload it to the server:
--     /var/lib/postgresql/data_ingest/sa2_geometry_staging.csv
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
DROP TABLE IF EXISTS staging_sa2_geometry;

CREATE TABLE staging_sa2_geometry (
    sa2_code             VARCHAR(9)    NOT NULL,
    geom_wkb             TEXT          NOT NULL,  -- WKB hex, EPSG:4326
    geom_simplified_wkb  TEXT          NOT NULL,  -- WKB hex, EPSG:4326
    bbox_min_lng         NUMERIC(9,6),
    bbox_min_lat         NUMERIC(9,6),
    bbox_max_lng         NUMERIC(9,6),
    bbox_max_lat         NUMERIC(9,6),
    centroid_lat         NUMERIC(9,6),
    centroid_lng         NUMERIC(9,6)
);

COPY staging_sa2_geometry (
    sa2_code, geom_wkb, geom_simplified_wkb,
    bbox_min_lng, bbox_min_lat, bbox_max_lng, bbox_max_lat,
    centroid_lat, centroid_lng
)
FROM '/var/lib/postgresql/data_ingest/sa2_geometry_staging.csv'
DELIMITER ','
CSV HEADER
NULL '';

-- -------------------------------------------------------
-- STEP 2: Upsert into sa2_geometry
-- -------------------------------------------------------
INSERT INTO sa2_geometry (
    sa2_code,
    geom,
    geom_simplified,
    bbox_min_lng, bbox_min_lat,
    bbox_max_lng, bbox_max_lat
)
SELECT
    s.sa2_code::char(9),
    ST_SetSRID(s.geom_wkb::geometry,            4326),
    ST_SetSRID(s.geom_simplified_wkb::geometry,  4326),
    s.bbox_min_lng, s.bbox_min_lat,
    s.bbox_max_lng, s.bbox_max_lat
FROM staging_sa2_geometry s
-- Only insert rows where the SA2 exists in sa2_profile (FK guard)
WHERE EXISTS (
    SELECT 1 FROM sa2_profile sp
    WHERE sp.sa2_code::text = s.sa2_code
)
ON CONFLICT (sa2_code) DO UPDATE SET
    geom            = EXCLUDED.geom,
    geom_simplified = EXCLUDED.geom_simplified,
    bbox_min_lng    = EXCLUDED.bbox_min_lng,
    bbox_min_lat    = EXCLUDED.bbox_min_lat,
    bbox_max_lng    = EXCLUDED.bbox_max_lng,
    bbox_max_lat    = EXCLUDED.bbox_max_lat;

-- -------------------------------------------------------
-- STEP 3: Refresh centroid_lat / centroid_lng in sa2_profile
-- (PostGIS-derived values are more precise than the original CSV)
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET centroid_lat = s.centroid_lat,
    centroid_lng = s.centroid_lng
FROM staging_sa2_geometry s
WHERE sp.sa2_code::text = s.sa2_code;

INSERT INTO lga_dimension (lga_code, lga_name)
VALUES ('29399', 'French Island (Unincorporated)')
ON CONFLICT (lga_code) DO NOTHING;

COMMIT;

-- -------------------------------------------------------
-- STEP 4: Verification
-- -------------------------------------------------------

-- Row counts — expect 522 in both columns
SELECT
    COUNT(*)                                            AS total_rows,
    COUNT(*) FILTER (WHERE geom IS NOT NULL)            AS has_geom,
    COUNT(*) FILTER (WHERE geom_simplified IS NOT NULL) AS has_geom_simplified
FROM sa2_geometry;

-- Melbourne spot-check — area and centroid should look sensible
SELECT
    sp.sa2_name,
    ROUND((ST_Area(sg.geom::geography) / 1e6)::numeric, 2)  AS area_sqkm,
    ROUND(ST_X(ST_Centroid(sg.geom))::numeric, 4)           AS centroid_lng,
    ROUND(ST_Y(ST_Centroid(sg.geom))::numeric, 4)           AS centroid_lat
FROM sa2_geometry sg
JOIN sa2_profile  sp ON sp.sa2_code::text = sg.sa2_code
WHERE sp.sa2_name ILIKE '%Melbourne%'
LIMIT 5;

-- Confirm no orphan geometry rows (should return 0)
SELECT COUNT(*) AS orphan_count
FROM sa2_geometry sg
LEFT JOIN sa2_profile sp ON sp.sa2_code::text = sg.sa2_code
WHERE sp.sa2_code IS NULL;
