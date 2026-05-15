-- =====================================================================
-- 027_iter3_yash_cleanup_staging_tables.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Drop staging/superseded tables that are no longer needed:
--
--   STAGING TABLES (data already moved to production tables):
--     staging_transport_scores      — loaded by migration 010, data is in community_scores
--     staging_cluster_assignments   — loaded by migration 013, data is in community_scores/cluster_profiles
--     staging_population_historical — loaded by migration 018, data is in sa2_profile
--     staging_sa2_area              — loaded by migration 019, data is in sa2_profile
--     staging_sa2_geometry          — loaded by migration 020, data is in sa2_geometry/lga_geometry
--
--   SUPERSEDED AUDIT TABLE:
--     iter2_score_snapshot          — replaced by iter3_score_recalibration_baseline
--                                     (Mohit's migration 011 v3)
--
-- SAFE TO RE-RUN: Yes — all DROPs use IF EXISTS.
-- NO CASCADE NEEDED: None of these tables are FK targets.
-- =====================================================================

BEGIN;

-- Staging tables
DROP TABLE IF EXISTS staging_transport_scores;
DROP TABLE IF EXISTS staging_cluster_assignments;
DROP TABLE IF EXISTS staging_population_historical;
DROP TABLE IF EXISTS staging_sa2_area;
DROP TABLE IF EXISTS staging_sa2_geometry;

-- Superseded audit table
DROP TABLE IF EXISTS iter2_score_snapshot;

COMMIT;
