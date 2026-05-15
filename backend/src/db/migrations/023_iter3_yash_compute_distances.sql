-- =====================================================================
-- 023_iter3_yash_compute_distances.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Adds and populates four nearest-facility distance columns to sa2_profile:
--     km_to_nearest_gp          NUMERIC(8,2)
--     km_to_nearest_hospital    NUMERIC(8,2)
--     km_to_nearest_aged_care   NUMERIC(8,2)
--     km_to_nearest_pharmacy    NUMERIC(8,2)
--
-- APPROACH:
--   Uses the same KNN nearest-neighbour pattern as migration 025.
--   - Distances computed in Vicgrid (EPSG:3111, metres) for accuracy
--     across Victoria, then converted to km.
--   - SA2 centroid from centroid_lat / centroid_lng in sa2_profile
--     (populated from migration 001; optionally refreshed by migration 020).
--   - Facility points from facility_locations (geom already populated
--     and GIST-indexed via migration 001).
--   - DISTINCT ON ensures exactly one nearest facility per SA2 even
--     if two facilities are equidistant.
--
-- PREREQUISITES:
--   - Migration 001: facility_locations table with geom column
--   - centroid_lat / centroid_lng populated in sa2_profile
--     (loaded by migration 001; optionally refreshed by migration 020)
--
-- NOTE: Split into two commits:
--   COMMIT 1 — populate facility_locations.geom + build index
--   COMMIT 2 — compute the four distance columns
--   This ensures geom is preserved even if a distance query fails.
--
-- IDEMPOTENT: Safe to re-run. Columns are added with IF NOT EXISTS;
--   UPDATEs overwrite previous values.
-- =====================================================================

-- -------------------------------------------------------
-- PRE-FLIGHT: Kill idle-in-transaction blockers
-- -------------------------------------------------------
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
  AND state IN ('idle in transaction', 'idle in transaction (aborted)');

SET lock_timeout = '10s';

-- =====================================================================
-- COMMIT 1: Populate geom and build GIST index
-- Run this block first and confirm it commits before proceeding.
-- =====================================================================

BEGIN;

ALTER TABLE sa2_profile
  ADD COLUMN IF NOT EXISTS km_to_nearest_gp          NUMERIC(8,2),
  ADD COLUMN IF NOT EXISTS km_to_nearest_hospital     NUMERIC(8,2),
  ADD COLUMN IF NOT EXISTS km_to_nearest_aged_care    NUMERIC(8,2),
  ADD COLUMN IF NOT EXISTS km_to_nearest_pharmacy     NUMERIC(8,2);

UPDATE facility_locations
SET geom = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)
WHERE geom IS NULL
  AND latitude  IS NOT NULL
  AND longitude IS NOT NULL;

COMMIT;

-- Build GIST index outside transaction (faster, no lock issues)
CREATE INDEX IF NOT EXISTS idx_facility_geom
    ON facility_locations USING GIST (geom);

-- Verify geom populated before continuing
SELECT
    COUNT(*) FILTER (WHERE geom IS NOT NULL) AS geom_populated,
    COUNT(*) FILTER (WHERE geom IS NULL)     AS geom_still_null,
    COUNT(*)                                 AS total
FROM facility_locations;

-- =====================================================================
-- COMMIT 2: Compute nearest-facility distances
-- Only run after COMMIT 1 has succeeded and geom_populated = total above.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- Nearest GP
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET km_to_nearest_gp = nearest.dist_km
FROM (
    SELECT DISTINCT ON (p.sa2_code)
        p.sa2_code,
        ROUND((
            ST_Distance(
                ST_Transform(
                    ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326),
                    3111
                ),
                ST_Transform(f.geom, 3111)
            ) / 1000.0
        )::numeric, 2) AS dist_km
    FROM sa2_profile p
    JOIN facility_locations f ON f.facility_type = 'gp'
    WHERE p.centroid_lat IS NOT NULL
      AND p.centroid_lng IS NOT NULL
      AND f.geom IS NOT NULL
    ORDER BY
        p.sa2_code,
        ST_Transform(ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326), 3111)
        <->
        ST_Transform(f.geom, 3111)
) nearest
WHERE sp.sa2_code = nearest.sa2_code;

-- -------------------------------------------------------
-- Nearest Hospital
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET km_to_nearest_hospital = nearest.dist_km
FROM (
    SELECT DISTINCT ON (p.sa2_code)
        p.sa2_code,
        ROUND((
            ST_Distance(
                ST_Transform(
                    ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326),
                    3111
                ),
                ST_Transform(f.geom, 3111)
            ) / 1000.0
        )::numeric, 2) AS dist_km
    FROM sa2_profile p
    JOIN facility_locations f ON f.facility_type = 'hospital'
    WHERE p.centroid_lat IS NOT NULL
      AND p.centroid_lng IS NOT NULL
      AND f.geom IS NOT NULL
    ORDER BY
        p.sa2_code,
        ST_Transform(ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326), 3111)
        <->
        ST_Transform(f.geom, 3111)
) nearest
WHERE sp.sa2_code = nearest.sa2_code;

-- -------------------------------------------------------
-- Nearest Aged Care Facility
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET km_to_nearest_aged_care = nearest.dist_km
FROM (
    SELECT DISTINCT ON (p.sa2_code)
        p.sa2_code,
        ROUND((
            ST_Distance(
                ST_Transform(
                    ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326),
                    3111
                ),
                ST_Transform(f.geom, 3111)
            ) / 1000.0
        )::numeric, 2) AS dist_km
    FROM sa2_profile p
    JOIN facility_locations f ON f.facility_type = 'aged_care'
    WHERE p.centroid_lat IS NOT NULL
      AND p.centroid_lng IS NOT NULL
      AND f.geom IS NOT NULL
    ORDER BY
        p.sa2_code,
        ST_Transform(ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326), 3111)
        <->
        ST_Transform(f.geom, 3111)
) nearest
WHERE sp.sa2_code = nearest.sa2_code;

-- -------------------------------------------------------
-- Nearest Pharmacy
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET km_to_nearest_pharmacy = nearest.dist_km
FROM (
    SELECT DISTINCT ON (p.sa2_code)
        p.sa2_code,
        ROUND((
            ST_Distance(
                ST_Transform(
                    ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326),
                    3111
                ),
                ST_Transform(f.geom, 3111)
            ) / 1000.0
        )::numeric, 2) AS dist_km
    FROM sa2_profile p
    JOIN facility_locations f ON f.facility_type = 'pharmacy'
    WHERE p.centroid_lat IS NOT NULL
      AND p.centroid_lng IS NOT NULL
      AND f.geom IS NOT NULL
    ORDER BY
        p.sa2_code,
        ST_Transform(ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326), 3111)
        <->
        ST_Transform(f.geom, 3111)
) nearest
WHERE sp.sa2_code = nearest.sa2_code;

COMMIT;

-- -------------------------------------------------------
-- VERIFICATION
-- -------------------------------------------------------

-- Column population counts (expect ~522 for all four)
SELECT
    COUNT(*) FILTER (WHERE km_to_nearest_gp IS NOT NULL)         AS has_gp_dist,
    COUNT(*) FILTER (WHERE km_to_nearest_hospital IS NOT NULL)    AS has_hosp_dist,
    COUNT(*) FILTER (WHERE km_to_nearest_aged_care IS NOT NULL)   AS has_ac_dist,
    COUNT(*) FILTER (WHERE km_to_nearest_pharmacy IS NOT NULL)    AS has_pharm_dist,
    COUNT(*)                                                       AS total_sa2s
FROM sa2_profile;

-- Sanity: rural SA2s should have largest distances
SELECT sa2_name, remoteness_area,
       km_to_nearest_gp,
       km_to_nearest_hospital,
       km_to_nearest_aged_care,
       km_to_nearest_pharmacy
FROM sa2_profile
ORDER BY km_to_nearest_gp DESC NULLS LAST
LIMIT 10;

-- Sanity: inner Melbourne should all be < 2 km
SELECT sa2_name,
       km_to_nearest_gp,
       km_to_nearest_hospital,
       km_to_nearest_aged_care,
       km_to_nearest_pharmacy
FROM sa2_profile
WHERE sa2_name ILIKE '%Melbourne%'
ORDER BY sa2_name;

-- SA2s with gp_count=0 but nearest GP < 5 km (boundary artefacts from geocoding; expect 0 after migration 022)
SELECT sa2_name, gp_count, km_to_nearest_gp
FROM sa2_profile
WHERE gp_count = 0
  AND population_65_plus > 100
  AND km_to_nearest_gp < 5.0
ORDER BY population_65_plus DESC
LIMIT 20;
