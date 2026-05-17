-- =====================================================================
-- 029_schema_cleanup_combined.sql
-- Poplytics TP-22 — Schema Deduplication & Housekeeping
--
-- PURPOSE:
--   Single idempotent file that applies every schema cleanup change
--   agreed during the Iteration 3 review session. Run this once,
--   in order. All blocks are wrapped in their own transactions so
--   a failure in one block does not roll back the others.
--
-- BLOCKS IN THIS FILE:
--   BLOCK A  — Drop 42 duplicate columns from health_service_forecast
--   BLOCK B  — Drop duplicate columns from sa2_lga_map, lga_geometry,
--               community_scores, affordability_metrics
--   BLOCK C  — Refresh view_sa2_comparison (cluster_label now joined
--               from cluster_profiles, not community_scores.cluster_label)
--   BLOCK D  — Rename iter3 audit tables/view (remove iteration prefix)
--
-- IDEMPOTENT: Yes — DROP COLUMN IF EXISTS, ALTER TABLE ... IF EXISTS,
--   DROP MATERIALIZED VIEW IF EXISTS, IF NOT EXISTS where applicable.
--   BLOCK D renames are guarded with DO $$ blocks.
--
-- HOW TO RUN:
--   psql $DATABASE_URL -f 029_schema_cleanup_combined.sql
--   or execute in DBeaver as a script.
--
-- AFTER RUNNING:
--   1. Update Anmol's API: health_service_forecast queries must JOIN
--      sa2_profile for the dropped columns instead of reading them
--      directly from health_service_forecast.
--   2. Confirm view_sa2_comparison reads cluster_label from
--      cluster_profiles (verify with SELECT cluster_label FROM
--      view_sa2_comparison LIMIT 5 — should show real labels not NULL).
--   3. Update any queries referencing iter3_score_recalibration_*
--      to use the new names (score_recalibration_*).
-- =====================================================================


-- =====================================================================
-- BLOCK A: Drop 42 duplicate columns from health_service_forecast
-- =====================================================================
-- These columns duplicate data that already lives in normalised tables.
-- The canonical source for each group is noted below.
-- All forecast-specific outputs (growth projections, pressure scores,
-- priority ranking, cluster assignment, model metadata) are RETAINED.
-- =====================================================================

BEGIN;

ALTER TABLE health_service_forecast

    -- ── Group A: Identity / geography (→ sa2_profile, lga_dimension) ──
    DROP COLUMN IF EXISTS sa2_name,
    DROP COLUMN IF EXISTS lga_name,
    DROP COLUMN IF EXISTS remoteness_area,

    -- ── Group B: Historical population bands (→ sa2_profile) ──────────
    -- Added to sa2_profile in migration 018 from ABS census data.
    DROP COLUMN IF EXISTS pop_65plus_2011,
    DROP COLUMN IF EXISTS pop_65plus_2016,
    DROP COLUMN IF EXISTS pop_65plus_2021,
    DROP COLUMN IF EXISTS pop_65_74_2011,
    DROP COLUMN IF EXISTS pop_65_74_2016,
    DROP COLUMN IF EXISTS pop_65_74_2021,
    DROP COLUMN IF EXISTS pop_75_84_2011,
    DROP COLUMN IF EXISTS pop_75_84_2016,
    DROP COLUMN IF EXISTS pop_75_84_2021,
    DROP COLUMN IF EXISTS pop_85plus_2011,
    DROP COLUMN IF EXISTS pop_85plus_2016,
    DROP COLUMN IF EXISTS pop_85plus_2021,

    -- ── Group C: Facility counts (→ sa2_profile + aged_care_metrics) ──
    -- Counts in sa2_profile computed live from facility_locations (mig 021).
    -- aged_care_places lives in aged_care_metrics.aged_care_places.
    DROP COLUMN IF EXISTS gp_count,
    DROP COLUMN IF EXISTS gp_clinic_count,
    DROP COLUMN IF EXISTS health_service_count,
    DROP COLUMN IF EXISTS aged_care_places,
    DROP COLUMN IF EXISTS aged_care_facility_count,
    DROP COLUMN IF EXISTS hospital_count,
    DROP COLUMN IF EXISTS pharmacy_count,
    DROP COLUMN IF EXISTS community_health_service_count,

    -- ── Group D: Distances (→ sa2_profile) ────────────────────────────
    -- Computed via PostGIS KNN in migration 023.
    DROP COLUMN IF EXISTS km_to_nearest_gp,
    DROP COLUMN IF EXISTS km_to_nearest_hospital,
    DROP COLUMN IF EXISTS km_to_nearest_aged_care,
    DROP COLUMN IF EXISTS km_to_nearest_pharmacy,

    -- ── Group E: Data year provenance (ephemeral snapshot metadata) ───
    DROP COLUMN IF EXISTS gp_data_year,
    DROP COLUMN IF EXISTS aged_care_data_year,
    DROP COLUMN IF EXISTS health_service_data_year,

    -- ── Group F: Person-level demographics (→ sa2_profile / community_scores) ─
    -- need_assistance columns: sa2_profile after migration 018.
    -- lone_person_household_pct: community_scores.
    DROP COLUMN IF EXISTS need_assistance_65plus_count,
    DROP COLUMN IF EXISTS need_assistance_65plus_rate,
    DROP COLUMN IF EXISTS lone_person_household_pct,
    DROP COLUMN IF EXISTS seifa_irsd_score,
    DROP COLUMN IF EXISTS seifa_irsd_decile,
    DROP COLUMN IF EXISTS seifa_irsad_score,
    DROP COLUMN IF EXISTS seifa_irsad_decile,

    -- ── Group G: Composite scores (→ community_scores) ────────────────
    -- transport_access_score = community_scores.transport_frequency_score.
    -- wellbeing_access_score and community_connectedness_score in
    -- community_scores. median_age_2021 and population_density_2021
    -- in sa2_profile after migration 018/021.
    DROP COLUMN IF EXISTS transport_access_score,
    DROP COLUMN IF EXISTS wellbeing_access_score,
    DROP COLUMN IF EXISTS community_connectedness_score,
    DROP COLUMN IF EXISTS median_age_2021,
    DROP COLUMN IF EXISTS population_density_2021;

-- Update table comment to document current scope
COMMENT ON TABLE health_service_forecast IS
    'ML pipeline snapshot (v4.1) of forecast health service demand per SA2. '
    'Contains forecast outputs, model metadata, pressure scores, priority '
    'rankings, and cluster assignments only. Demographic, geographic, facility '
    'count, distance, and composite score columns were removed in migration 029 '
    '— join sa2_profile, community_scores, and aged_care_metrics for those. '
    'Loaded from forecast_results_sa2_v4_1.csv via migration 026.';

-- Verify
SELECT COUNT(*) AS remaining_columns
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name   = 'health_service_forecast';

COMMIT;


-- =====================================================================
-- BLOCK B: Drop duplicate columns from other tables
-- =====================================================================
-- Four isolated column removals across three tables.
-- =====================================================================

BEGIN;

-- B1: sa2_lga_map — lga_name duplicates lga_dimension.lga_name
--     view_sa2_master_dashboard reads lm.lga_name from this table.
--     DROP CASCADE drops that view; we recreate it immediately below
--     reading lga_name from lga_dimension instead.
ALTER TABLE sa2_lga_map
    DROP COLUMN IF EXISTS lga_name CASCADE;

-- Recreate view_sa2_master_dashboard — lga_name now joined from lga_dimension
-- (previously read from sa2_lga_map.lga_name which no longer exists)
DROP VIEW IF EXISTS view_sa2_master_dashboard;
CREATE VIEW view_sa2_master_dashboard AS
SELECT
    p.sa2_code,
    p.sa2_name,
    pm.postcode,
    ld.lga_name,                              -- ← now from lga_dimension (canonical)
    p.population_total,
    p.population_65_plus,
    p.seifa_irsad,
    h.dementia_pct,
    h.arthritis_pct,
    a.aged_care_places_per_1000,
    a.residential_places,
    c.community_poi_count,
    c.wellbeing_access_score,
    m.median_weekly_rent
FROM sa2_profile p
LEFT JOIN sa2_postcode_map    pm ON pm.sa2_code  = p.sa2_code
LEFT JOIN sa2_lga_map         lm ON lm.sa2_code  = p.sa2_code
LEFT JOIN lga_dimension       ld ON ld.lga_code  = lm.lga_code   -- ← new join
LEFT JOIN health_indicators    h ON h.sa2_code   = p.sa2_code
LEFT JOIN aged_care_metrics    a ON a.sa2_code   = p.sa2_code
LEFT JOIN community_scores     c ON c.sa2_code   = p.sa2_code
LEFT JOIN affordability_metrics m ON m.sa2_code  = p.sa2_code;

-- B2: lga_geometry — lga_name duplicates lga_dimension.lga_name
--     No dependent views on this column — plain drop is safe.
ALTER TABLE lga_geometry
    DROP COLUMN IF EXISTS lga_name;

-- B3: community_scores — cluster_label duplicates cluster_profiles.cluster_label
--     Canonical source: cluster_profiles (FK via cluster_id)
--     CASCADE drops the existing view_sa2_comparison (which reads this column).
--     Block C immediately recreates it reading cluster_label from cluster_profiles.
ALTER TABLE community_scores
    DROP COLUMN IF EXISTS cluster_label CASCADE;

-- B4: affordability_metrics — age_pension_weekly duplicates
--     pension_rate_config.weekly_amount (canonical, bi-annual refresh)
ALTER TABLE affordability_metrics
    DROP COLUMN IF EXISTS age_pension_weekly;

COMMIT;


-- =====================================================================
-- BLOCK C: Refresh view_sa2_comparison
-- =====================================================================
-- cluster_label previously read from community_scores.cluster_label
-- (which is dropped in BLOCK B). Updated to join from cluster_profiles
-- via cluster_id FK. All other columns unchanged.
-- =====================================================================

BEGIN;

DROP MATERIALIZED VIEW IF EXISTS view_sa2_comparison CASCADE;

CREATE MATERIALIZED VIEW view_sa2_comparison AS

WITH

-- ── CTE 1: Facility counts per SA2 ───────────────────────────────────
facility_counts AS (
    SELECT
        sa2_code,
        COUNT(*) FILTER (WHERE facility_type = 'gp')               AS gp_count,
        COUNT(*) FILTER (WHERE facility_type = 'pharmacy')         AS pharmacy_count,
        COUNT(*) FILTER (WHERE facility_type = 'hospital')         AS hospital_count,
        COUNT(*) FILTER (WHERE facility_type = 'library')          AS library_count,
        COUNT(*) FILTER (WHERE facility_type = 'community_centre') AS community_centre_count,
        COUNT(*) FILTER (WHERE facility_type = 'aged_care')        AS aged_care_facility_count
    FROM facility_locations
    GROUP BY sa2_code
),

-- ── CTE 2: Nearest hospital distance per SA2 ─────────────────────────
nearest_hospital AS (
    SELECT DISTINCT ON (p.sa2_code)
        p.sa2_code,
        ROUND((
            ST_Distance(
                ST_Transform(ST_SetSRID(ST_Point(p.centroid_lng, p.centroid_lat), 4326), 3111),
                ST_Transform(f.geom, 3111)
            ) / 1000.0
        )::numeric, 2) AS nearest_hospital_km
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
),

-- ── CTE 3: Top 3 chronic conditions per SA2 ──────────────────────────
condition_arrays AS (
    SELECT
        sa2_code,
        jsonb_build_array(
            jsonb_build_object('name', 'arthritis',     'pct', arthritis_pct),
            jsonb_build_object('name', 'asthma',        'pct', asthma_pct),
            jsonb_build_object('name', 'diabetes',      'pct', diabetes_pct),
            jsonb_build_object('name', 'heart disease', 'pct', heart_disease_pct),
            jsonb_build_object('name', 'mental health', 'pct', mental_health_pct),
            jsonb_build_object('name', 'stroke',        'pct', stroke_pct),
            jsonb_build_object('name', 'kidney',        'pct', kidney_disease_pct),
            jsonb_build_object('name', 'lung',          'pct', lung_condition_pct),
            jsonb_build_object('name', 'dementia',      'pct', dementia_pct)
        ) AS all_conditions
    FROM health_indicators
),
top_conditions AS (
    SELECT
        sa2_code,
        jsonb_agg(elem ORDER BY pct DESC) AS top_3_chronic_conditions
    FROM (
        SELECT
            ca.sa2_code,
            elem,
            (elem->>'pct')::numeric AS pct,
            ROW_NUMBER() OVER (
                PARTITION BY ca.sa2_code
                ORDER BY (elem->>'pct')::numeric DESC
            ) AS rn
        FROM condition_arrays ca,
             jsonb_array_elements(ca.all_conditions) AS elem
        WHERE (elem->>'pct') IS NOT NULL
          AND (elem->>'pct')::numeric > 0
    ) ranked
    WHERE rn <= 3
    GROUP BY sa2_code
),

-- ── CTE 4: Safety data via LGA join ──────────────────────────────────
safety_by_sa2 AS (
    SELECT
        slm.sa2_code,
        sm.lga_code,
        sm.total_offences_per_100k,
        sm.property_crime_rate,
        sm.violent_crime_rate,
        sm.family_violence_rate,
        sm.crime_data_period,
        sm.safety_score
    FROM sa2_lga_map slm
    JOIN safety_metrics sm ON sm.lga_code = slm.lga_code
),

-- ── CTE 5: LGA name lookup ────────────────────────────────────────────
lga_lookup AS (
    SELECT slm.sa2_code, ld.lga_code, ld.lga_name
    FROM sa2_lga_map slm
    JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
),

-- ── CTE 6: Base assembly ──────────────────────────────────────────────
base AS (
    SELECT
        -- Identity
        p.sa2_code,
        p.sa2_name,
        ll.lga_code,
        ll.lga_name,

        -- Demographics
        p.population_total,
        p.population_65_plus,
        p.population_80_plus,
        p.median_household_income,

        -- SEIFA
        p.seifa_irsd,
        p.seifa_irsad,

        -- Isolation
        p.volunteering_rate,
        p.lone_person_household_pct,

        -- Composite scores
        cs.community_connectedness_score,
        cs.wellbeing_access_score,
        COALESCE(cs.transport_frequency_score, 50) AS transport_frequency_score,
        COALESCE(s.safety_score, 50)                AS safety_score,

        -- Affordability
        am.median_weekly_rent,
        am.rent_to_pension_ratio,
        am.rental_stress_pct,
        am.vacancy_rate,

        -- Health
        tc.top_3_chronic_conditions,
        hi.need_assistance_total,
        hi.need_assistance_65_plus,

        -- Aged care
        acm.residential_places,
        acm.home_care_packages,
        acm.occupancy_rate_pct,
        acm.aged_care_places_per_1000,

        -- Facility counts (computed live from facility_locations)
        COALESCE(fc.gp_count,               0)::INTEGER AS gp_count,
        COALESCE(fc.pharmacy_count,         0)::INTEGER AS pharmacy_count,
        COALESCE(fc.hospital_count,         0)::INTEGER AS hospital_count,
        COALESCE(fc.library_count,          0)::INTEGER AS library_count,
        COALESCE(fc.community_centre_count, 0)::INTEGER AS community_centre_count,

        -- Nearest hospital distance
        nh.nearest_hospital_km,

        -- Safety metrics (LGA grain)
        s.total_offences_per_100k,
        s.property_crime_rate,
        s.violent_crime_rate,
        s.family_violence_rate,
        s.crime_data_period,

        -- Clustering — cluster_label now joined from cluster_profiles
        -- (community_scores.cluster_label dropped in migration 029 BLOCK B)
        COALESCE(cs.cluster_id,    0)::INTEGER    AS cluster_id,
        COALESCE(cp.cluster_label, 'Unassigned')  AS cluster_label

    FROM sa2_profile p
    LEFT JOIN lga_lookup           ll  ON ll.sa2_code   = p.sa2_code
    LEFT JOIN community_scores     cs  ON cs.sa2_code   = p.sa2_code
    LEFT JOIN cluster_profiles     cp  ON cp.cluster_id = cs.cluster_id   -- ← NEW JOIN
    LEFT JOIN affordability_metrics am ON am.sa2_code   = p.sa2_code
    LEFT JOIN health_indicators     hi ON hi.sa2_code   = p.sa2_code
    LEFT JOIN aged_care_metrics    acm ON acm.sa2_code  = p.sa2_code
    LEFT JOIN facility_counts       fc ON fc.sa2_code   = p.sa2_code
    LEFT JOIN nearest_hospital      nh ON nh.sa2_code   = p.sa2_code
    LEFT JOIN top_conditions        tc ON tc.sa2_code   = p.sa2_code
    LEFT JOIN safety_by_sa2         s  ON s.sa2_code    = p.sa2_code
)

SELECT
    b.*,
    jsonb_build_object(
        'community_connectedness_score', ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.community_connectedness_score NULLS LAST))::numeric, 2),
        'wellbeing_access_score',        ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.wellbeing_access_score NULLS LAST))::numeric, 2),
        'safety_score',                  ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.safety_score NULLS LAST))::numeric, 2),
        'transport_frequency_score',     ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.transport_frequency_score NULLS LAST))::numeric, 2),
        -- lower is better → inverted rank
        'median_weekly_rent',            ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.median_weekly_rent DESC NULLS LAST))::numeric, 2),
        'rent_to_pension_ratio',         ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.rent_to_pension_ratio DESC NULLS LAST))::numeric, 2),
        'total_offences_per_100k',       ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.total_offences_per_100k DESC NULLS LAST))::numeric, 2),
        'nearest_hospital_km',           ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.nearest_hospital_km DESC NULLS LAST))::numeric, 2),
        -- higher is better
        'gp_count',                      ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.gp_count NULLS LAST))::numeric, 2),
        'aged_care_places_per_1000',     ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.aged_care_places_per_1000 NULLS LAST))::numeric, 2),
        'seifa_irsd',                    ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.seifa_irsd NULLS LAST))::numeric, 2),
        'volunteering_rate',             ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.volunteering_rate NULLS LAST))::numeric, 2)
    ) AS winners
FROM base b;

CREATE UNIQUE INDEX IF NOT EXISTS idx_view_sa2_comparison_sa2_code
    ON view_sa2_comparison (sa2_code);

CREATE INDEX IF NOT EXISTS idx_view_sa2_comparison_lga
    ON view_sa2_comparison (lga_code);

GRANT SELECT ON view_sa2_comparison TO PUBLIC;

-- Verify cluster_label is populated (should not show 'Unassigned' once migration 012 has run)
SELECT cluster_id, cluster_label, COUNT(*) AS sa2_count
FROM view_sa2_comparison
GROUP BY cluster_id, cluster_label
ORDER BY cluster_id;

COMMIT;


-- =====================================================================
-- BLOCK D: Rename iter3 audit tables and view (remove iteration prefix)
-- =====================================================================
-- Tables/views created in migration 011 with iter3_ prefix.
-- Renamed for cleanliness — no iteration-specific names in live schema.
--
-- Old name                           → New name
-- iter3_score_recalibration_baseline → score_recalibration_baseline
-- iter3_score_recalibration_audit    → score_recalibration_audit
-- iter3_score_recalibration_spearman → score_recalibration_spearman  (VIEW)
-- =====================================================================

BEGIN;

-- Rename baseline snapshot table
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_tables
        WHERE schemaname = 'public'
          AND tablename  = 'iter3_score_recalibration_baseline'
    ) THEN
        ALTER TABLE iter3_score_recalibration_baseline
            RENAME TO score_recalibration_baseline;
        RAISE NOTICE 'Renamed iter3_score_recalibration_baseline → score_recalibration_baseline';
    ELSE
        RAISE NOTICE 'iter3_score_recalibration_baseline not found — skipping (already renamed?)';
    END IF;
END$$;

-- Rename audit table
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_tables
        WHERE schemaname = 'public'
          AND tablename  = 'iter3_score_recalibration_audit'
    ) THEN
        ALTER TABLE iter3_score_recalibration_audit
            RENAME TO score_recalibration_audit;
        RAISE NOTICE 'Renamed iter3_score_recalibration_audit → score_recalibration_audit';
    ELSE
        RAISE NOTICE 'iter3_score_recalibration_audit not found — skipping (already renamed?)';
    END IF;
END$$;

-- Rename Spearman validation view
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_views
        WHERE schemaname = 'public'
          AND viewname   = 'iter3_score_recalibration_spearman'
    ) THEN
        ALTER VIEW iter3_score_recalibration_spearman
            RENAME TO score_recalibration_spearman;
        RAISE NOTICE 'Renamed iter3_score_recalibration_spearman → score_recalibration_spearman';
    ELSE
        RAISE NOTICE 'iter3_score_recalibration_spearman not found — skipping (already renamed?)';
    END IF;
END$$;

-- Verify: confirm no iter3_ tables/views remain
SELECT table_type, table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name   LIKE 'iter%'
ORDER BY table_name;

COMMIT;
