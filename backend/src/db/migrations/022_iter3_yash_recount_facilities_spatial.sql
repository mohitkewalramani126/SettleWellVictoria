-- =====================================================================
-- 022_iter3_yash_recount_facilities_spatial.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Recounts facility types in sa2_profile using PostGIS point-in-polygon
--   (ST_Within) instead of the original sa2_code lookup.
--
-- WHY:
--   The original counts (gp_count, hospital_count, etc.) were built by
--   grouping facility_locations on its sa2_code column, assigned during
--   geocoding. A GP clinic sitting on an SA2 boundary can be assigned to
--   the wrong SA2, producing gp_count = 0 for a suburb with a GP 0.8 km away.
--
-- FIX:
--   Count every facility whose point geometry (geom) falls inside each SA2's
--   polygon (sa2_geometry.geom). This is authoritative regardless of which
--   sa2_code the facility record carries.
--
-- PREREQUISITE:
--   020_iter3_yash_load_sa2_geometry.sql must be applied first — sa2_geometry
--   must have geom populated, and facility_locations.geom must be populated
--   (done by 023_iter3_yash_compute_distances.sql, step 1).
--
-- IDEMPOTENT: Safe to re-run.
-- =====================================================================

-- -------------------------------------------------------
-- PRE-FLIGHT
-- -------------------------------------------------------
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
  AND state IN ('idle in transaction', 'idle in transaction (aborted)');

SET lock_timeout = '10s';

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Build spatial counts in a staging CTE and apply
-- -------------------------------------------------------

-- GP count
UPDATE sa2_profile sp
SET gp_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(fl.facility_id) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'gp'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

-- GP clinic count (distinct clinic locations — group by lat/lng)
UPDATE sa2_profile sp
SET gp_clinic_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(DISTINCT ROUND(ST_X(fl.geom)::numeric,4) || ',' ||
                          ROUND(ST_Y(fl.geom)::numeric,4)) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'gp'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

-- Hospital count
UPDATE sa2_profile sp
SET hospital_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(fl.facility_id) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'hospital'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

-- Pharmacy count
UPDATE sa2_profile sp
SET pharmacy_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(fl.facility_id) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'pharmacy'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

-- Aged care facility count
UPDATE sa2_profile sp
SET aged_care_facility_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(fl.facility_id) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'aged_care'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

-- Community health count
UPDATE sa2_profile sp
SET community_health_count = counts.n
FROM (
    SELECT sg.sa2_code,
           COUNT(fl.facility_id) AS n
    FROM sa2_geometry sg
    LEFT JOIN facility_locations fl
           ON fl.facility_type = 'community_health'
          AND ST_Within(fl.geom, sg.geom)
    GROUP BY sg.sa2_code
) counts
WHERE sp.sa2_code::text = counts.sa2_code;

COMMIT;

-- -------------------------------------------------------
-- STEP 2: Verification
-- -------------------------------------------------------

-- Total facility counts should be plausible
SELECT
    SUM(gp_count)                AS total_gps,
    SUM(gp_clinic_count)         AS total_gp_clinics,
    SUM(hospital_count)          AS total_hospitals,
    SUM(pharmacy_count)          AS total_pharmacies,
    SUM(aged_care_facility_count) AS total_aged_care,
    SUM(community_health_count)  AS total_community_health
FROM sa2_profile;

-- Previously-zero SA2s — should now have non-zero counts
-- (the boundary artefact SA2s identified in 023 verification)
SELECT sa2_name, remoteness_area,
       gp_count, km_to_nearest_gp,
       hospital_count, pharmacy_count
FROM sa2_profile
WHERE sa2_name IN (
    'Surrey Hills (East) - Mont Albert',
    'Murrumbeena',
    'Seabrook',
    'Gowanbrae',
    'Delahey',
    'Rowville - North'
)
ORDER BY sa2_name;

-- Remaining true GP deserts: gp_count = 0 AND km > 10 km
-- These are genuine access gaps
SELECT sa2_name, remoteness_area,
       population_65_plus,
       gp_count,
       km_to_nearest_gp
FROM sa2_profile
WHERE gp_count = 0
  AND km_to_nearest_gp > 10
  AND population_65_plus > 50
ORDER BY km_to_nearest_gp DESC;
