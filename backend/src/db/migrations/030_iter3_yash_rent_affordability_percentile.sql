-- =====================================================================
-- 030_iter3_yash_rent_affordability_percentile.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Replace the fixed-band min-max formula for rent affordability score
--   (calibrated against 2021 Census rents) with a percentile-rank score
--   that is robust to absolute rent level changes.
--
-- BACKGROUND:
--   The previous formula:
--     score = CLAMP(((0.85 − r) / (0.85 − 0.25)) × 100, 0, 100)
--   was calibrated against 2021 rents where r (rent_to_pension_ratio / 100)
--   typically fell in the 0.40–0.70 range. After the Sep 2025 DFFH refresh
--   (migration 017), r ≥ 0.85 for most Victorian SA2s, pinning almost every
--   score to 0 and every label to "Limited affordability".
--
--   The new score is:
--     rent_affordability_score_pct = (1 - PERCENT_RANK() OVER
--       (ORDER BY rent_to_pension_ratio)) * 100
--   PERCENT_RANK = 0 for the SA2 with the lowest ratio (most affordable),
--   so inverting gives score 100. PERCENT_RANK = 1 for the SA2 with the
--   highest ratio (least affordable), so inverting gives score ~0.
--   Scores therefore mean "X% of Victorian SA2s are less affordable than
--   this one", which is interpretable to users and stable across rent cycles.
--
-- LABEL CUTOFFS (unchanged — they read correctly as percentile language):
--   ≥ 70  → "Good affordability"     (top ~30% of Victoria)
--   ≥ 45  → "Moderate affordability" (middle band)
--   < 45  → "Limited affordability"  (bottom ~45% of Victoria)
--
-- CONTROLLER CHANGES REQUIRED (not in this migration):
--   backend/src/controllers/areaController.js          — rentAffordabilityScore()
--   backend/src/controllers/affordabilityController.js — affordabilityScore()
--   Both should read rent_affordability_score_pct from the DB rather than
--   computing the JS formula. See comments at the bottom of this file.
--
-- DEPENDENCY CHAIN:
--   Requires migration 017 (DFFH rent refresh — rent_to_pension_ratio updated).
--   Requires migrations 001–009 (affordability_metrics populated).
--
-- IDEMPOTENT: Yes — ADD COLUMN IF NOT EXISTS; UPDATE is a full rewrite.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Add the new column (safe to re-run)
-- -------------------------------------------------------
ALTER TABLE affordability_metrics
    ADD COLUMN IF NOT EXISTS rent_affordability_score_pct NUMERIC(6,2);

-- -------------------------------------------------------
-- STEP 2: Capture pre-change values for audit
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS rent_affordability_score_audit AS
SELECT
    sa2_code,
    rent_to_pension_ratio,
    -- Reconstruct what the old JS formula would have produced,
    -- so we can show the before/after shift in the audit table.
    ROUND(
        GREATEST(0, LEAST(100,
            ((0.85 - COALESCE(rent_to_pension_ratio, 0) / 100.0) / (0.85 - 0.25)) * 100
        ))::numeric, 2
    ) AS old_formula_score,
    NULL::numeric AS new_percentile_score,
    NOW() AS captured_at
FROM affordability_metrics;

DO $$
DECLARE v_rows INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_rows FROM rent_affordability_score_audit;
    RAISE NOTICE '030: Captured % SA2 rows in audit table', v_rows;
END$$;

-- -------------------------------------------------------
-- STEP 3: Compute and store percentile-rank score
--
--   Rows with NULL rent_to_pension_ratio are excluded from the
--   ranking window (PARTITION BY is not needed — we rank across all
--   Victorian SA2s). They receive NULL in rent_affordability_score_pct
--   so the controllers can fall back gracefully (return null / skip band).
-- -------------------------------------------------------
WITH ranked AS (
    SELECT
        sa2_code,
        ROUND(
            ((1.0 - PERCENT_RANK() OVER (ORDER BY rent_to_pension_ratio)) * 100)::numeric
        , 2) AS score_pct
    FROM affordability_metrics
    WHERE rent_to_pension_ratio IS NOT NULL
)
UPDATE affordability_metrics am
SET rent_affordability_score_pct = r.score_pct
FROM ranked r
WHERE am.sa2_code = r.sa2_code;

-- -------------------------------------------------------
-- STEP 4: Populate audit table with new scores
-- -------------------------------------------------------
UPDATE rent_affordability_score_audit a
SET new_percentile_score = am.rent_affordability_score_pct
FROM affordability_metrics am
WHERE a.sa2_code = am.sa2_code;

-- -------------------------------------------------------
-- STEP 5: Sanity checks
-- -------------------------------------------------------
DO $$
DECLARE
    v_total        INTEGER;
    v_populated    INTEGER;
    v_null_score   INTEGER;
    v_min          NUMERIC;
    v_max          NUMERIC;
    v_avg          NUMERIC;
    v_old_zero_pct NUMERIC;   -- % of SA2s that scored 0 under old formula
    v_new_zero_pct NUMERIC;   -- % of SA2s that score < 5 under new formula
    v_good         INTEGER;
    v_moderate     INTEGER;
    v_limited      INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM affordability_metrics;
    SELECT COUNT(*) INTO v_populated
        FROM affordability_metrics WHERE rent_affordability_score_pct IS NOT NULL;
    SELECT COUNT(*) INTO v_null_score
        FROM affordability_metrics WHERE rent_affordability_score_pct IS NULL;

    SELECT MIN(rent_affordability_score_pct),
           MAX(rent_affordability_score_pct),
           AVG(rent_affordability_score_pct)
    INTO v_min, v_max, v_avg
    FROM affordability_metrics;

    SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE old_formula_score = 0) / NULLIF(COUNT(*), 0), 1)
    INTO v_old_zero_pct
    FROM rent_affordability_score_audit;

    SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE rent_affordability_score_pct < 5) / NULLIF(COUNT(*), 0), 1)
    INTO v_new_zero_pct
    FROM affordability_metrics;

    SELECT
        COUNT(*) FILTER (WHERE rent_affordability_score_pct >= 70),
        COUNT(*) FILTER (WHERE rent_affordability_score_pct >= 45 AND rent_affordability_score_pct < 70),
        COUNT(*) FILTER (WHERE rent_affordability_score_pct < 45)
    INTO v_good, v_moderate, v_limited
    FROM affordability_metrics
    WHERE rent_affordability_score_pct IS NOT NULL;

    RAISE NOTICE '030: Total SA2s = %, populated = %, NULL = %',
        v_total, v_populated, v_null_score;
    RAISE NOTICE '030: Score range: min=% max=% avg=%',
        v_min, v_max, ROUND(v_avg, 1);
    RAISE NOTICE '030: Old formula — % of SA2s scored exactly 0 (expected ≈ most of Victoria)',
        v_old_zero_pct;
    RAISE NOTICE '030: New formula — % of SA2s score < 5 (expected ≈ a few %%)',
        v_new_zero_pct;
    RAISE NOTICE '030: Label bands — Good (≥70): %  Moderate (45-69): %  Limited (<45): %',
        v_good, v_moderate, v_limited;

    IF v_populated = 0 THEN
        RAISE EXCEPTION '030: No scores computed — check rent_to_pension_ratio is populated (run migration 017 first)';
    END IF;

    IF v_max < 99 THEN
        RAISE WARNING '030: Max score is % (expected ~100 for the most affordable SA2)', v_max;
    END IF;

    IF v_good = 0 THEN
        RAISE WARNING '030: No SA2s in Good band — review label cutoffs';
    END IF;
END$$;

COMMIT;

-- =====================================================================
-- CONTROLLER CHANGES REQUIRED AFTER THIS MIGRATION
-- =====================================================================
--
-- 1. backend/src/controllers/areaController.js
--    In your SELECT query that fetches area data, add:
--      am.rent_affordability_score_pct
--    Replace the rentAffordabilityScore() JS function body (~lines 40-45):
--
--      BEFORE:
--        function rentAffordabilityScore(rentToPensionRatio) {
--          const r = rentToPensionRatio / 100;
--          const score = ((0.85 - r) / (0.85 - 0.25)) * 100;
--          return Math.max(0, Math.min(100, score));
--        }
--        // called as: area.rent_affordability_score = rentAffordabilityScore(area.rent_to_pension_ratio)
--
--      AFTER:
--        // Score pre-computed in DB (migration 030). Read directly:
--        area.rent_affordability_score = area.rent_affordability_score_pct ?? null;
--
-- 2. backend/src/controllers/affordabilityController.js
--    In your SELECT query, add am.rent_affordability_score_pct to the columns.
--    Replace the affordabilityScore() JS function body (~lines 43-49):
--
--      BEFORE:
--        function affordabilityScore(rentToPensionRatio) {
--          const r = rentToPensionRatio / 100;
--          const score = ((0.85 - r) / (0.85 - 0.25)) * 100;
--          return Math.max(0, Math.min(100, score));
--        }
--        // called as: row.score = affordabilityScore(row.rent_to_pension_ratio)
--
--      AFTER:
--        // Score pre-computed in DB (migration 030). Read directly:
--        row.score = row.rent_affordability_score_pct ?? null;
--
-- 3. Label cutoffs in rentAffordabilityLabel() and bandClass() are UNCHANGED.
--    ≥ 70 / ≥ 45 / < 45 now mean percentile rank, which is better language:
--    "this SA2 is in the top 30% for affordability across Victoria."
--
-- =====================================================================
-- Verification queries
-- =====================================================================

-- Distribution across old vs new formula:
-- SELECT
--     ROUND(old_formula_score / 10) * 10 AS old_score_bucket,
--     ROUND(new_percentile_score / 10) * 10 AS new_score_bucket,
--     COUNT(*) AS sa2_count
-- FROM rent_affordability_score_audit
-- GROUP BY 1, 2
-- ORDER BY 1, 2;

-- Label band distribution after change:
-- SELECT
--     CASE
--         WHEN rent_affordability_score_pct >= 70 THEN 'Good affordability'
--         WHEN rent_affordability_score_pct >= 45 THEN 'Moderate affordability'
--         ELSE 'Limited affordability'
--     END AS label,
--     COUNT(*) AS sa2_count,
--     ROUND(AVG(rent_to_pension_ratio), 1) AS avg_ratio
-- FROM affordability_metrics
-- WHERE rent_affordability_score_pct IS NOT NULL
-- GROUP BY 1 ORDER BY 2 DESC;

-- Most and least affordable SA2s:
-- SELECT p.sa2_name, am.rent_to_pension_ratio, am.rent_affordability_score_pct
-- FROM affordability_metrics am
-- JOIN sa2_profile p ON p.sa2_code = am.sa2_code
-- WHERE am.rent_affordability_score_pct IS NOT NULL
-- ORDER BY am.rent_affordability_score_pct DESC
-- LIMIT 10;
