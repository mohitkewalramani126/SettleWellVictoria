-- ============================================================
-- Migration 002: compute community score percentiles and CCS
-- ============================================================
--
-- Run this AFTER the initial data load (Yash's Phase 3) is complete.
-- It computes the two percentile columns that Mohit's Option A formula
-- needs, then writes the final community_connectedness_score.
--
-- Safe to re-run: each statement is an UPDATE, not an INSERT.
-- All writes go to community_scores which is already seeded with one
-- row per SA2 (seeded by Yash's "INSERT ... ON CONFLICT DO NOTHING").
--
-- Mohit's Option A formula:
--   CCS = 0.30 * volunteering_rate_percentile
--       + 0.25 * (100 - lone_household_percentile)
--       + 0.20 * norm_community_poi_count
--       + 0.15 * norm_library_count
--       + 0.10 * norm_community_centre_count
--
-- Reference: SettleWell_Community_Connectedness_Score_Methodology.pdf, p.2
--
-- PostgreSQL note: ROUND(value, precision) requires the NUMERIC type.
-- PERCENT_RANK() returns double precision, so cast to ::numeric before ROUND.
-- ============================================================

-- Step 1: volunteering_rate_percentile
-- Source: sa2_profile.volunteering_rate (raw rate, not yet ranked).
-- PERCENT_RANK gives 0-1, we scale to 0-100.
UPDATE community_scores cs
SET volunteering_rate_percentile = sub.pct_rank
FROM (
  SELECT
    sa2_code,
    ROUND(
      (100.0 * PERCENT_RANK() OVER (ORDER BY volunteering_rate NULLS FIRST))::numeric,
      2
    ) AS pct_rank
  FROM sa2_profile
) sub
WHERE cs.sa2_code = sub.sa2_code;

-- Step 2: lone_household_percentile
-- Source: sa2_profile.lone_person_household_pct.
-- Higher lone% = worse connectivity, so we rank ascending (more lone = higher percentile).
-- The formula inverts it with (100 - percentile) when computing the score.
UPDATE community_scores cs
SET lone_household_percentile = sub.pct_rank
FROM (
  SELECT
    sa2_code,
    ROUND(
      (100.0 * PERCENT_RANK() OVER (ORDER BY lone_person_household_pct NULLS FIRST))::numeric,
      2
    ) AS pct_rank
  FROM sa2_profile
) sub
WHERE cs.sa2_code = sub.sa2_code;

-- Step 3: compute and store the final community_connectedness_score.
-- Raw counts are min-max normalised to 0-100 per the methodology (section 5).
-- Divide-by-zero is handled: if max = min, the normalised value is set to 50.
UPDATE community_scores cs
SET community_connectedness_score = ROUND(
  (
    0.30 * COALESCE(cs.volunteering_rate_percentile, 50)
    + 0.25 * (100 - COALESCE(cs.lone_household_percentile, 50))
    + 0.20 * CASE
        WHEN ranges.max_poi = ranges.min_poi THEN 50
        ELSE 100.0 * (cs.community_poi_count - ranges.min_poi)
                 / (ranges.max_poi - ranges.min_poi)
      END
    + 0.15 * CASE
        WHEN ranges.max_lib = ranges.min_lib THEN 50
        ELSE 100.0 * (cs.library_count - ranges.min_lib)
                 / (ranges.max_lib - ranges.min_lib)
      END
    + 0.10 * CASE
        WHEN ranges.max_cc = ranges.min_cc THEN 50
        ELSE 100.0 * (cs.community_centre_count - ranges.min_cc)
                 / (ranges.max_cc - ranges.min_cc)
      END
  )::numeric,
  2
)
FROM (
  SELECT
    MIN(community_poi_count)    AS min_poi, MAX(community_poi_count)    AS max_poi,
    MIN(library_count)          AS min_lib, MAX(library_count)          AS max_lib,
    MIN(community_centre_count) AS min_cc,  MAX(community_centre_count) AS max_cc
  FROM community_scores
) ranges;

-- Quick QA check - run after migration to verify results
-- SELECT
--   COUNT(*) AS total_rows,
--   COUNT(volunteering_rate_percentile) AS has_vol_pct,
--   COUNT(lone_household_percentile)    AS has_lone_pct,
--   COUNT(community_connectedness_score) AS has_ccs,
--   ROUND(AVG(community_connectedness_score)::numeric, 1) AS avg_ccs,
--   ROUND(MIN(community_connectedness_score)::numeric, 1) AS min_ccs,
--   ROUND(MAX(community_connectedness_score)::numeric, 1) AS max_ccs
-- FROM community_scores;
