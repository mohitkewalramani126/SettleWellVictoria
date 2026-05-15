-- =====================================================================
-- 025_iter3_yash_comparison_view.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Creates materialised view view_sa2_comparison — one row per SA2,
--   ~37 columns. This is the single data source for Anmol's
--   GET /api/comparison?codes=... endpoint.
--
-- COLUMNS DELIVERED (all required by AC3.1.2):
--   Identity:        sa2_code, sa2_name, lga_name, lga_code
--   Demographics:    population_total, population_65_plus, population_80_plus
--                    median_household_income
--   SEIFA:           seifa_irsd, seifa_irsad
--   Isolation:       volunteering_rate, lone_person_household_pct
--   Scores:          community_connectedness_score (CCS),
--                    wellbeing_access_score (WAS),
--                    transport_frequency_score,
--                    safety_score (from safety_metrics via LGA join)
--   Affordability:   median_weekly_rent, rent_to_pension_ratio,
--                    rental_stress_pct, vacancy_rate
--   Health:          top_3_chronic_conditions (JSONB array),
--                    need_assistance_total, need_assistance_65_plus
--   Aged care:       residential_places, home_care_packages,
--                    occupancy_rate_pct, aged_care_places_per_1000
--   Facilities:      gp_count, pharmacy_count, hospital_count,
--                    library_count, community_centre_count,
--                    nearest_hospital_km  ← NEW (AC3.1.2 gap closed)
--   Safety:          total_offences_per_100k, property_crime_rate,
--                    violent_crime_rate, family_violence_rate,
--                    crime_data_period
--   Clustering:      cluster_id, cluster_label
--                    (stubs until migration 012 runs)
--   Computed:        winners (JSONB) — which SA2 wins each metric
--
-- WINNERS CONVENTION (consistent with Anmol's API contract):
--   Lower is better: median_weekly_rent, rent_to_pension_ratio,
--                    total_offences_per_100k, nearest_hospital_km
--   Higher is better: all other scores and counts
--
-- nearest_hospital_km:
--   Computed via PostGIS <-> nearest-neighbour operator on
--   facility_locations WHERE facility_type = 'hospital'.
--   Uses EPSG:3111 (Vicgrid) for distance in metres → km.
--   SA2 centroid from sa2_profile.centroid_lat / centroid_lng.
--
-- STUB PATCH INSTRUCTIONS:
--   When migration 014 (Sheng) lands:
--     safety_score is live in safety_metrics. No view change needed —
--     the CTE already reads it via the LGA join.
--   When migration 012 (Mohit) lands:
--     cluster_id and cluster_label are live in community_scores.
--     No view change needed — they are read directly.
--     Run: REFRESH MATERIALIZED VIEW CONCURRENTLY view_sa2_comparison;
--
-- REFRESH:
--   The view is a MATERIALIZED VIEW (not a regular view) for
--   performance. Anmol's endpoint can query it with a simple
--   WHERE sa2_code = ANY($1) — no joins at query time.
--   Refresh whenever source tables are updated:
--     REFRESH MATERIALIZED VIEW CONCURRENTLY view_sa2_comparison;
--   Grant Anmol's app user SELECT on the view.
--
-- DEPENDENCY CHAIN:
--   - Runs AFTER migrations 001–014 (all source tables populated)
--   - Migrations 012 and 014 are NOT hard dependencies —
--     cluster/safety stubs handle missing data gracefully
--   - Must be applied before the comparison API endpoint goes live
--
-- IDEMPOTENT: Yes — DROP IF EXISTS before CREATE.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Drop and recreate (idempotent)
-- -------------------------------------------------------
DROP MATERIALIZED VIEW IF EXISTS view_sa2_comparison CASCADE;

-- -------------------------------------------------------
-- STEP 2: Create view
-- -------------------------------------------------------
CREATE MATERIALIZED VIEW view_sa2_comparison AS

WITH

-- -------------------------------------------------------
-- CTE 1: Facility counts per SA2
-- -------------------------------------------------------
facility_counts AS (
    SELECT
        sa2_code,
        COUNT(*)                                          FILTER (WHERE facility_type = 'gp')               AS gp_count,
        COUNT(*)                                          FILTER (WHERE facility_type = 'pharmacy')         AS pharmacy_count,
        COUNT(*)                                          FILTER (WHERE facility_type = 'hospital')         AS hospital_count,
        COUNT(*)                                          FILTER (WHERE facility_type = 'library')          AS library_count,
        COUNT(*)                                          FILTER (WHERE facility_type = 'community_centre') AS community_centre_count,
        COUNT(*)                                          FILTER (WHERE facility_type = 'aged_care')        AS aged_care_facility_count
    FROM facility_locations
    GROUP BY sa2_code
),

-- -------------------------------------------------------
-- CTE 2: Nearest hospital distance per SA2 (AC3.1.2 gap)
--   Uses PostGIS <-> operator (KNN nearest-neighbour on index)
--   Distances computed in Vicgrid (EPSG:3111, metres) for accuracy
--   SA2 centroid projected from WGS84 (EPSG:4326) stored values
-- -------------------------------------------------------
nearest_hospital AS (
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

-- -------------------------------------------------------
-- CTE 3: Top 3 chronic conditions per SA2 (JSONB array)
--   Sorted descending by percentage. NULL rates excluded.
-- -------------------------------------------------------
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

-- -------------------------------------------------------
-- CTE 4: Safety data via LGA join (LGA grain → SA2 grain)
--   sa2_lga_map is a strict 1-to-1 map (dominant overlap method)
-- -------------------------------------------------------
safety_by_sa2 AS (
    SELECT
        slm.sa2_code,
        sm.lga_code,
        sm.total_offences_per_100k,
        sm.property_crime_rate,
        sm.violent_crime_rate,
        sm.family_violence_rate,
        sm.crime_data_period,
        sm.safety_score  -- NULL until migration 013; handled by COALESCE below
    FROM sa2_lga_map slm
    JOIN safety_metrics sm ON sm.lga_code = slm.lga_code
),

-- -------------------------------------------------------
-- CTE 5: LGA name lookup
-- -------------------------------------------------------
lga_lookup AS (
    SELECT slm.sa2_code, ld.lga_code, ld.lga_name
    FROM sa2_lga_map slm
    JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
),

-- -------------------------------------------------------
-- CTE 6: Base assembly — all columns joined per SA2
-- -------------------------------------------------------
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
        COALESCE(s.safety_score, 50)                AS safety_score,  -- stub: 50 until migration 013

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

        -- Facility counts
        COALESCE(fc.gp_count,               0)::INTEGER AS gp_count,
        COALESCE(fc.pharmacy_count,         0)::INTEGER AS pharmacy_count,
        COALESCE(fc.hospital_count,         0)::INTEGER AS hospital_count,
        COALESCE(fc.library_count,          0)::INTEGER AS library_count,
        COALESCE(fc.community_centre_count, 0)::INTEGER AS community_centre_count,

        -- Nearest hospital distance (AC3.1.2 — closed gap)
        nh.nearest_hospital_km,

        -- Safety metrics (LGA grain)
        s.total_offences_per_100k,
        s.property_crime_rate,
        s.violent_crime_rate,
        s.family_violence_rate,
        s.crime_data_period,

        -- Clustering (stubs until migration 012 runs)
        COALESCE(cs.cluster_id,    0)::INTEGER    AS cluster_id,      -- 0 = unassigned stub
        COALESCE(cs.cluster_label, 'Unassigned')  AS cluster_label    -- patched by migration 012

    FROM sa2_profile p
    LEFT JOIN lga_lookup           ll  ON ll.sa2_code  = p.sa2_code
    LEFT JOIN community_scores     cs  ON cs.sa2_code  = p.sa2_code
    LEFT JOIN affordability_metrics am ON am.sa2_code  = p.sa2_code
    LEFT JOIN health_indicators     hi ON hi.sa2_code  = p.sa2_code
    LEFT JOIN aged_care_metrics     acm ON acm.sa2_code = p.sa2_code
    LEFT JOIN facility_counts       fc  ON fc.sa2_code  = p.sa2_code
    LEFT JOIN nearest_hospital      nh  ON nh.sa2_code  = p.sa2_code
    LEFT JOIN top_conditions        tc  ON tc.sa2_code  = p.sa2_code
    LEFT JOIN safety_by_sa2         s   ON s.sa2_code   = p.sa2_code
)

-- -------------------------------------------------------
-- FINAL SELECT: Add winners JSONB
--
--   winners is a per-row JSONB object mapping each metric
--   to 'this_sa2_wins_if_compared' signals used by Anmol's
--   API controller to compute the winner per compared set.
--
--   For the materialised view, winners stores percentile ranks
--   across ALL SA2s. Anmol's API controller then determines
--   which SA2 wins within the compared subset.
--
--   Lower-is-better metrics: invert rank (100 - pct_rank)
--   so highest value in winners JSON = best performer.
-- -------------------------------------------------------
SELECT
    b.*,

    -- Winners helper: percentile_rank per metric (0–100)
    -- Anmol uses these to determine winner in a subset of 2–4 SA2s
    jsonb_build_object(
        'community_connectedness_score', ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.community_connectedness_score NULLS LAST))::numeric, 2),
        'wellbeing_access_score',        ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.wellbeing_access_score NULLS LAST))::numeric, 2),
        'safety_score',                  ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.safety_score NULLS LAST))::numeric, 2),
        'transport_frequency_score',     ROUND((100.0 * PERCENT_RANK() OVER (ORDER BY b.transport_frequency_score NULLS LAST))::numeric, 2),
        -- lower is better → inverted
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

-- -------------------------------------------------------
-- STEP 3: Create unique index for CONCURRENT refresh
-- -------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_view_sa2_comparison_sa2_code
    ON view_sa2_comparison (sa2_code);

-- -------------------------------------------------------
-- STEP 4: Performance index — the common query pattern
--   is WHERE sa2_code = ANY($1::char(9)[]) so the unique
--   index above already covers it.
--   Secondary: LGA filtering
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_view_sa2_comparison_lga
    ON view_sa2_comparison (lga_code);

-- -------------------------------------------------------
-- STEP 5: Permissions
-- -------------------------------------------------------
GRANT SELECT ON view_sa2_comparison TO PUBLIC;

-- -------------------------------------------------------
-- STEP 6: Sanity check
-- -------------------------------------------------------
DO $$
DECLARE
    v_rows       BIGINT;
    v_expected   BIGINT;
    v_null_hosp  BIGINT;
    v_null_rent  BIGINT;
    v_null_ccs   BIGINT;
    v_cluster_stub BIGINT;
BEGIN
    SELECT COUNT(*) INTO v_rows     FROM view_sa2_comparison;
    SELECT COUNT(*) INTO v_expected FROM sa2_profile;
    SELECT COUNT(*) INTO v_null_hosp FROM view_sa2_comparison WHERE nearest_hospital_km IS NULL;
    SELECT COUNT(*) INTO v_null_rent FROM view_sa2_comparison WHERE median_weekly_rent IS NULL;
    SELECT COUNT(*) INTO v_null_ccs  FROM view_sa2_comparison WHERE community_connectedness_score IS NULL;
    SELECT COUNT(*) INTO v_cluster_stub FROM view_sa2_comparison WHERE cluster_id = 0;

    RAISE NOTICE '015 view rows: % (expected: %)', v_rows, v_expected;
    RAISE NOTICE '015 NULL nearest_hospital_km: %/%  (SA2s with no hospital geometry)', v_null_hosp, v_rows;
    RAISE NOTICE '015 NULL median_weekly_rent:  %/%', v_null_rent, v_rows;
    RAISE NOTICE '015 NULL CCS:                 %/%', v_null_ccs,  v_rows;
    RAISE NOTICE '015 Cluster stubs (id=0):     %/% (will be 0 after migration 012 runs)', v_cluster_stub, v_rows;

    IF v_rows != v_expected THEN
        RAISE WARNING '015: Row count mismatch — expected % SA2s, got %', v_expected, v_rows;
    END IF;

    IF v_null_hosp > v_rows * 0.05 THEN
        RAISE WARNING '015: >5%% of SA2s have NULL nearest_hospital_km — check facility_locations geometry coverage';
    END IF;
END$$;

-- Quick 5-row sample for visual verification
SELECT
    sa2_code, sa2_name, lga_name,
    community_connectedness_score,
    wellbeing_access_score,
    nearest_hospital_km,
    safety_score,
    cluster_id, cluster_label,
    median_weekly_rent,
    jsonb_pretty(top_3_chronic_conditions) AS top_conditions_sample
FROM view_sa2_comparison
LIMIT 5;

COMMIT;
