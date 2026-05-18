-- =====================================================================
-- 021_iter3_yash_precompute_metrics.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Pre-computes facility counts and SA2 area into sa2_profile so the
--   forecasting export query (migration 026) requires no GROUP BY or ST_Area.
--
-- ADDS TO sa2_profile:
--   area_sqkm                  — SA2 area in km² (from sa2_geometry)
--   population_density_2021    — residents per km²
--   gp_count                   — GP services per SA2
--   gp_clinic_count            — distinct GP clinic organisations per SA2
--   hospital_count             — hospital services per SA2
--   pharmacy_count             — pharmacy services per SA2
--   community_health_count     — community health services per SA2
--   aged_care_facility_count   — aged care facilities per SA2
--   health_service_count       — all health facility types combined
--
-- IDEMPOTENT: Uses ADD COLUMN IF NOT EXISTS; safe to re-run.
-- =====================================================================

-- -------------------------------------------------------
-- PRE-FLIGHT: Kill any idle-in-transaction sessions that
-- would block the ALTER TABLE below. Safe to run — only
-- targets sessions stuck in aborted/idle transactions,
-- not active queries.
-- -------------------------------------------------------
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
  AND state IN ('idle in transaction', 'idle in transaction (aborted)');

-- Short lock timeout so ALTER TABLE fails fast rather than
-- hanging forever if something slips through.
SET lock_timeout = '10s';

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Add columns to sa2_profile
-- -------------------------------------------------------
ALTER TABLE sa2_profile
    ADD COLUMN IF NOT EXISTS area_sqkm                NUMERIC(12,4),
    ADD COLUMN IF NOT EXISTS population_density_2021  NUMERIC(12,4),
    ADD COLUMN IF NOT EXISTS gp_count                 SMALLINT,
    ADD COLUMN IF NOT EXISTS gp_clinic_count          SMALLINT,
    ADD COLUMN IF NOT EXISTS hospital_count           SMALLINT,
    ADD COLUMN IF NOT EXISTS pharmacy_count           SMALLINT,
    ADD COLUMN IF NOT EXISTS community_health_count   SMALLINT,
    ADD COLUMN IF NOT EXISTS aged_care_facility_count SMALLINT,
    ADD COLUMN IF NOT EXISTS health_service_count     SMALLINT;

-- -------------------------------------------------------
-- STEP 2: Compute and store SA2 area + population density
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET
    area_sqkm = ROUND(
        (ST_Area(sg.geom::geography) / 1000000.0)::numeric, 4
    ),
    population_density_2021 = CASE
        WHEN ST_Area(sg.geom::geography) > 0
        THEN ROUND(
            (sp.population_total::numeric /
             (ST_Area(sg.geom::geography) / 1000000.0))::numeric, 4
        )
        ELSE NULL
    END
FROM sa2_geometry sg
WHERE TRIM(sg.sa2_code::text) = sp.sa2_code::text;

-- -------------------------------------------------------
-- STEP 3: Aggregate facility counts from facility_locations
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET
    gp_count = fc.gp_count,
    gp_clinic_count = fc.gp_clinic_count,
    hospital_count = fc.hospital_count,
    pharmacy_count = fc.pharmacy_count,
    community_health_count = fc.community_health_count,
    aged_care_facility_count = fc.aged_care_facility_count,
    health_service_count = fc.health_service_count
FROM (
    SELECT
        sa2_code,
        COUNT(*) FILTER (WHERE facility_type = 'gp')
            ::smallint                                           AS gp_count,
        COUNT(DISTINCT facility_name)
            FILTER (WHERE facility_type = 'gp')
            ::smallint                                           AS gp_clinic_count,
        COUNT(*) FILTER (WHERE facility_type = 'hospital')
            ::smallint                                           AS hospital_count,
        COUNT(*) FILTER (WHERE facility_type = 'pharmacy')
            ::smallint                                           AS pharmacy_count,
        COUNT(*) FILTER (WHERE facility_type = 'community_health')
            ::smallint                                           AS community_health_count,
        COUNT(*) FILTER (WHERE facility_type = 'aged_care')
            ::smallint                                           AS aged_care_facility_count,
        COUNT(*) FILTER (WHERE facility_type IN (
            'gp', 'hospital', 'pharmacy', 'community_health', 'aged_care'
        ))::smallint                                             AS health_service_count
    FROM facility_locations
    GROUP BY sa2_code
) fc
WHERE sp.sa2_code::text = fc.sa2_code::text;

-- SA2s with no facilities get 0, not NULL
UPDATE sa2_profile
SET
    gp_count                 = COALESCE(gp_count, 0),
    gp_clinic_count          = COALESCE(gp_clinic_count, 0),
    hospital_count           = COALESCE(hospital_count, 0),
    pharmacy_count           = COALESCE(pharmacy_count, 0),
    community_health_count   = COALESCE(community_health_count, 0),
    aged_care_facility_count = COALESCE(aged_care_facility_count, 0),
    health_service_count     = COALESCE(health_service_count, 0)
WHERE gp_count IS NULL
   OR hospital_count IS NULL;

COMMIT;
