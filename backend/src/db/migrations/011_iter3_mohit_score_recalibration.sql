-- =====================================================================
-- 011_iter3_mohit_score_recalibration.sql
-- Iteration 3 — Mohit (MAI), Poplytics TP-22
--
-- Task: Score refinement and recalibration
--
-- Purpose:
--   Recompute Community Connectedness Score (CCS) and Wellbeing Access
--   Score (WAS) after the Iteration 3 transport pipeline has populated
--   community_scores.transport_frequency_score.
--
-- Key changes from Iteration 2:
--   1. Replaces raw min-max scaling with percentile-rank scaling for
--      facility-heavy terms so outlier SA2s do not compress the rest of
--      Victoria into the lower end of the scale.
--   2. Uses the real transport_frequency_score from migration 010 rather
--      than the previous neutral COALESCE(..., 50) placeholder.
--   3. Preserves the Iteration 2 weighting structure because no confirmed
--      usability-testing evidence was provided that required a weight change.
--   4. Captures the previous scores in an audit table and exposes a
--      Spearman rank-correlation view for before/after validation.
--
-- Expected order:
--   010_iter3_transport_scores.sql must be applied before this file.
--
-- Re-run behaviour:
--   The score UPDATEs are safe to re-run. The baseline table is created only
--   once so the first pre-recalibration scores remain available for audit.
-- =====================================================================

BEGIN;

-- 0. Required columns. These should already exist from Iteration 2, but the
--    migration stays defensive so it can run on a slightly older database.
ALTER TABLE community_scores
    ADD COLUMN IF NOT EXISTS volunteering_rate_percentile NUMERIC(6,2),
    ADD COLUMN IF NOT EXISTS lone_household_percentile NUMERIC(6,2),
    ADD COLUMN IF NOT EXISTS community_connectedness_score NUMERIC(6,2),
    ADD COLUMN IF NOT EXISTS wellbeing_access_score NUMERIC(6,2),
    ADD COLUMN IF NOT EXISTS transport_frequency_score NUMERIC(6,2);

-- 1. Make sure every SA2 has a community_scores row.
INSERT INTO community_scores (sa2_code)
SELECT sa2_code
FROM sa2_profile
ON CONFLICT (sa2_code) DO NOTHING;

-- 2. Capture the Iteration 2 baseline before overwriting scores.
--    If this migration is re-run, the original baseline is not replaced.
CREATE TABLE IF NOT EXISTS iter3_score_recalibration_baseline AS
SELECT
    cs.sa2_code,
    cs.community_connectedness_score AS iter2_community_connectedness_score,
    cs.wellbeing_access_score        AS iter2_wellbeing_access_score,
    NOW()                            AS captured_at
FROM community_scores cs;

-- 3. Give a clear warning if migration 010 has not actually populated transport.
--    We do not fail the migration because a small number of SA2s may legitimately
--    have zero or missing transport coverage, but a full null column means the
--    migration order is wrong.
DO $$
DECLARE
    total_rows INTEGER;
    null_transport_rows INTEGER;
BEGIN
    SELECT COUNT(*), COUNT(*) FILTER (WHERE transport_frequency_score IS NULL)
    INTO total_rows, null_transport_rows
    FROM community_scores;

    IF total_rows > 0 AND null_transport_rows = total_rows THEN
        RAISE NOTICE 'All transport_frequency_score values are NULL. Apply 010_iter3_transport_scores.sql before relying on these recalibrated scores.';
    ELSIF null_transport_rows > 0 THEN
        RAISE NOTICE '% SA2 rows have NULL transport_frequency_score. They will be treated as 0, not neutral 50.', null_transport_rows;
    END IF;
END $$;

-- 4. Compute all normalised features for the recalibrated scores.
--    Percentile rank = 0 to 100 where 100 is the strongest observed value.
--    For lone-person households, higher values imply weaker community support,
--    so the final formula uses (100 - lone_household_percentile).
DROP TABLE IF EXISTS iter3_score_recalibration_working;

CREATE TEMP TABLE iter3_score_recalibration_working AS
WITH gp_counts AS (
    SELECT sa2_code, COUNT(*) AS gp_count
    FROM facility_locations
    WHERE LOWER(facility_type) IN ('gp', 'general_practice', 'general practice', 'doctor', 'medical_centre', 'medical centre')
    GROUP BY sa2_code
),
pharmacy_counts AS (
    SELECT sa2_code, COUNT(*) AS pharmacy_count
    FROM facility_locations
    WHERE LOWER(facility_type) IN ('pharmacy', 'chemist')
    GROUP BY sa2_code
),
raw_metrics AS (
    SELECT
        p.sa2_code,
        COALESCE(p.volunteering_rate, 0) AS volunteering_rate,
        COALESCE(p.lone_person_household_pct, 0) AS lone_person_household_pct,
        COALESCE(cs.community_poi_count, 0) AS community_poi_count,
        COALESCE(cs.library_count, 0) AS library_count,
        COALESCE(cs.community_centre_count, 0) AS community_centre_count,
        COALESCE(cs.transport_frequency_score, 0) AS transport_frequency_score,
        CASE
            WHEN COALESCE(p.population_65_plus, 0) > 0
            THEN COALESCE(g.gp_count, 0)::numeric * 1000 / p.population_65_plus
            ELSE 0
        END AS gp_per_1000_over_65,
        CASE
            WHEN COALESCE(p.population_65_plus, 0) > 0
            THEN COALESCE(ph.pharmacy_count, 0)::numeric * 1000 / p.population_65_plus
            ELSE 0
        END AS pharmacy_per_1000_over_65,
        COALESCE(ac.aged_care_places_per_1000, 0) AS aged_care_places_per_1000
    FROM sa2_profile p
    LEFT JOIN community_scores cs ON cs.sa2_code = p.sa2_code
    LEFT JOIN gp_counts g ON g.sa2_code = p.sa2_code
    LEFT JOIN pharmacy_counts ph ON ph.sa2_code = p.sa2_code
    LEFT JOIN aged_care_metrics ac ON ac.sa2_code = p.sa2_code
),
ranked AS (
    SELECT
        sa2_code,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY volunteering_rate))::numeric, 2) AS volunteering_rate_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY lone_person_household_pct))::numeric, 2) AS lone_household_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY community_poi_count))::numeric, 2) AS community_poi_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY library_count))::numeric, 2) AS library_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY community_centre_count))::numeric, 2) AS community_centre_percentile,
        LEAST(GREATEST(transport_frequency_score, 0), 100) AS transport_frequency_score,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY gp_per_1000_over_65))::numeric, 2) AS gp_per_1000_over_65_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY pharmacy_per_1000_over_65))::numeric, 2) AS pharmacy_per_1000_over_65_percentile,
        ROUND((100 * PERCENT_RANK() OVER (ORDER BY aged_care_places_per_1000))::numeric, 2) AS aged_care_places_per_1000_percentile,
        community_poi_count,
        library_count,
        community_centre_count,
        gp_per_1000_over_65,
        pharmacy_per_1000_over_65,
        aged_care_places_per_1000
    FROM raw_metrics
)
SELECT
    sa2_code,
    volunteering_rate_percentile,
    lone_household_percentile,
    community_poi_percentile,
    library_percentile,
    community_centre_percentile,
    transport_frequency_score,
    gp_per_1000_over_65_percentile,
    pharmacy_per_1000_over_65_percentile,
    aged_care_places_per_1000_percentile,
    community_poi_count,
    library_count,
    community_centre_count,
    gp_per_1000_over_65,
    pharmacy_per_1000_over_65,
    aged_care_places_per_1000,

    -- CCS v3 formula:
    -- 0.25 volunteering + 0.20 inverse lone-household + 0.15 POI
    -- + 0.10 library + 0.10 community centre + 0.20 real transport.
    ROUND((
          0.25 * COALESCE(volunteering_rate_percentile, 50)
        + 0.20 * (100 - COALESCE(lone_household_percentile, 50))
        + 0.15 * COALESCE(community_poi_percentile, 50)
        + 0.10 * COALESCE(library_percentile, 50)
        + 0.10 * COALESCE(community_centre_percentile, 50)
        + 0.20 * COALESCE(transport_frequency_score, 0)
    )::numeric, 2) AS recalibrated_community_connectedness_score,

    -- WAS v3 formula:
    -- 0.30 GP access + 0.15 pharmacy access + 0.10 library
    -- + 0.10 community centre + 0.15 aged-care capacity + 0.20 real transport.
    -- Health access ratios are also percentile-ranked because GP/pharmacy/aged-care
    -- ratios can be strongly affected by small-population SA2s.
    ROUND((
          0.30 * COALESCE(gp_per_1000_over_65_percentile, 50)
        + 0.15 * COALESCE(pharmacy_per_1000_over_65_percentile, 50)
        + 0.10 * COALESCE(library_percentile, 50)
        + 0.10 * COALESCE(community_centre_percentile, 50)
        + 0.15 * COALESCE(aged_care_places_per_1000_percentile, 50)
        + 0.20 * COALESCE(transport_frequency_score, 0)
    )::numeric, 2) AS recalibrated_wellbeing_access_score
FROM ranked;

-- 5. Apply recalibrated scores back into community_scores.
UPDATE community_scores cs
SET
    volunteering_rate_percentile = w.volunteering_rate_percentile,
    lone_household_percentile = w.lone_household_percentile,
    community_connectedness_score = w.recalibrated_community_connectedness_score,
    wellbeing_access_score = w.recalibrated_wellbeing_access_score
FROM iter3_score_recalibration_working w
WHERE cs.sa2_code = w.sa2_code;

-- 6. Persist the before/after audit output for documentation and screenshots.
DROP TABLE IF EXISTS iter3_score_recalibration_audit;

CREATE TABLE iter3_score_recalibration_audit AS
SELECT
    w.sa2_code,
    p.sa2_name,
    b.iter2_community_connectedness_score,
    w.recalibrated_community_connectedness_score AS iter3_community_connectedness_score,
    ROUND((w.recalibrated_community_connectedness_score - b.iter2_community_connectedness_score)::numeric, 2) AS ccs_change,
    b.iter2_wellbeing_access_score,
    w.recalibrated_wellbeing_access_score AS iter3_wellbeing_access_score,
    ROUND((w.recalibrated_wellbeing_access_score - b.iter2_wellbeing_access_score)::numeric, 2) AS was_change,
    w.volunteering_rate_percentile,
    w.lone_household_percentile,
    w.community_poi_percentile,
    w.library_percentile,
    w.community_centre_percentile,
    w.transport_frequency_score,
    w.gp_per_1000_over_65_percentile,
    w.pharmacy_per_1000_over_65_percentile,
    w.aged_care_places_per_1000_percentile
FROM iter3_score_recalibration_working w
LEFT JOIN iter3_score_recalibration_baseline b ON b.sa2_code = w.sa2_code
LEFT JOIN sa2_profile p ON p.sa2_code = w.sa2_code;

-- 7. Spearman rank-correlation view.
--    Spearman rho is implemented as Pearson correlation over rank positions.
DROP VIEW IF EXISTS iter3_score_recalibration_spearman;

CREATE VIEW iter3_score_recalibration_spearman AS
WITH ccs_ranked AS (
    SELECT
        RANK() OVER (ORDER BY iter2_community_connectedness_score) AS iter2_rank,
        RANK() OVER (ORDER BY iter3_community_connectedness_score) AS iter3_rank
    FROM iter3_score_recalibration_audit
    WHERE iter2_community_connectedness_score IS NOT NULL
      AND iter3_community_connectedness_score IS NOT NULL
),
was_ranked AS (
    SELECT
        RANK() OVER (ORDER BY iter2_wellbeing_access_score) AS iter2_rank,
        RANK() OVER (ORDER BY iter3_wellbeing_access_score) AS iter3_rank
    FROM iter3_score_recalibration_audit
    WHERE iter2_wellbeing_access_score IS NOT NULL
      AND iter3_wellbeing_access_score IS NOT NULL
)
SELECT
    'community_connectedness_score'::text AS score_name,
    ROUND(CORR(iter2_rank::numeric, iter3_rank::numeric)::numeric, 4) AS spearman_rho,
    COUNT(*) AS compared_sa2s,
    CASE
        WHEN CORR(iter2_rank::numeric, iter3_rank::numeric) BETWEEN 0.60 AND 0.85 THEN 'expected range'
        WHEN CORR(iter2_rank::numeric, iter3_rank::numeric) < 0.60 THEN 'check: too much movement'
        ELSE 'check: too little movement'
    END AS interpretation
FROM ccs_ranked
UNION ALL
SELECT
    'wellbeing_access_score'::text AS score_name,
    ROUND(CORR(iter2_rank::numeric, iter3_rank::numeric)::numeric, 4) AS spearman_rho,
    COUNT(*) AS compared_sa2s,
    CASE
        WHEN CORR(iter2_rank::numeric, iter3_rank::numeric) BETWEEN 0.60 AND 0.85 THEN 'expected range'
        WHEN CORR(iter2_rank::numeric, iter3_rank::numeric) < 0.60 THEN 'check: too much movement'
        ELSE 'check: too little movement'
    END AS interpretation
FROM was_ranked;

COMMIT;

-- -------------------------------------------------------
-- Suggested verification queries after applying this migration
-- -------------------------------------------------------

-- Coverage and score ranges.
-- SELECT
--     COUNT(*) AS total_rows,
--     COUNT(community_connectedness_score) AS has_ccs,
--     COUNT(wellbeing_access_score) AS has_was,
--     ROUND(AVG(community_connectedness_score)::numeric, 1) AS avg_ccs,
--     ROUND(AVG(wellbeing_access_score)::numeric, 1) AS avg_was,
--     MIN(community_connectedness_score) AS min_ccs,
--     MAX(community_connectedness_score) AS max_ccs,
--     MIN(wellbeing_access_score) AS min_was,
--     MAX(wellbeing_access_score) AS max_was
-- FROM community_scores;

-- Spearman validation against the captured Iteration 2 baseline.
-- SELECT * FROM iter3_score_recalibration_spearman;

-- Largest CCS movements for methodology screenshots.
-- SELECT sa2_name, iter2_community_connectedness_score, iter3_community_connectedness_score, ccs_change
-- FROM iter3_score_recalibration_audit
-- ORDER BY ABS(ccs_change) DESC NULLS LAST
-- LIMIT 10;

-- Largest WAS movements for methodology screenshots.
-- SELECT sa2_name, iter2_wellbeing_access_score, iter3_wellbeing_access_score, was_change
-- FROM iter3_score_recalibration_audit
-- ORDER BY ABS(was_change) DESC NULLS LAST
-- LIMIT 10;
