-- =====================================================================
-- 024_iter3_yash_add_indexes.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Adds indexes across all core tables for query performance.
--   Covers the main join and filter patterns used by:
--     - API endpoints (/api/area/:sa2_code, /api/clusters)
--     - Map/choropleth queries (cluster, remoteness filters)
--     - Forecasting export query (multi-table aggregation)
--     - The comparison view (view_sa2_comparison)
--
-- IDEMPOTENT: All statements use CREATE INDEX IF NOT EXISTS.
--   Primary key columns are already indexed by PostgreSQL and are
--   not repeated here.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- facility_locations
--   Largest table; heavily used for GP/hospital/pharmacy
--   counts aggregated to SA2 level. The composite index
--   covers GROUP BY sa2_code WHERE service_type = '...'
--   in a single index scan.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_facility_locations_sa2_code
    ON facility_locations (sa2_code);

CREATE INDEX IF NOT EXISTS idx_facility_locations_facility_type
    ON facility_locations (facility_type);

CREATE INDEX IF NOT EXISTS idx_facility_locations_sa2_facility_type
    ON facility_locations (sa2_code, facility_type);

-- -------------------------------------------------------
-- health_indicators
--   Joined to sa2_profile on sa2_code for need_assistance,
--   chronic health burden, and aged care fields.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_health_indicators_sa2_code
    ON health_indicators (sa2_code);

-- -------------------------------------------------------
-- affordability_metrics
--   Joined to sa2_profile on sa2_code.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_affordability_metrics_sa2_code
    ON affordability_metrics (sa2_code);

-- -------------------------------------------------------
-- aged_care_metrics
--   Joined to sa2_profile on sa2_code for residential
--   places and facility counts.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_aged_care_metrics_sa2_code
    ON aged_care_metrics (sa2_code);

-- -------------------------------------------------------
-- community_scores
--   Joined to sa2_profile on sa2_code.
--   cluster_id index supports Leticia's choropleth filter
--   and Anmol's cluster detail endpoint.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_community_scores_sa2_code
    ON community_scores (sa2_code);

CREATE INDEX IF NOT EXISTS idx_community_scores_cluster_id
    ON community_scores (cluster_id);

-- -------------------------------------------------------
-- sa2_lga_map
--   Used to resolve SA2 -> LGA for every safety join.
--   Both directions indexed: sa2 lookup and lga lookup.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_sa2_lga_map_sa2_code
    ON sa2_lga_map (sa2_code);

CREATE INDEX IF NOT EXISTS idx_sa2_lga_map_lga_code
    ON sa2_lga_map (lga_code);

-- -------------------------------------------------------
-- safety_metrics
--   Joined from sa2_lga_map on lga_code.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_safety_metrics_lga_code
    ON safety_metrics (lga_code);

-- -------------------------------------------------------
-- sa2_postcode_map
--   Used by Anmol's postcode search endpoint.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_sa2_postcode_map_sa2_code
    ON sa2_postcode_map (sa2_code);

CREATE INDEX IF NOT EXISTS idx_sa2_postcode_map_postcode
    ON sa2_postcode_map (postcode);

-- -------------------------------------------------------
-- sa2_geometry
--   Joined on sa2_code for spatial queries and map rendering.
--   ST_Area calculations in Mohit's density derivation also
--   benefit from this.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_sa2_geometry_sa2_code
    ON sa2_geometry (sa2_code);

-- -------------------------------------------------------
-- sa2_profile — secondary filter columns
--   sa2_code is already the PK (auto-indexed).
--   These cover common WHERE/ORDER BY filter patterns.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_sa2_profile_remoteness_area
    ON sa2_profile (remoteness_area);

CREATE INDEX IF NOT EXISTS idx_sa2_profile_cluster_id
    ON sa2_profile (cluster_id)
    WHERE cluster_id IS NOT NULL;

-- -------------------------------------------------------
-- staging_population_historical
--   Used in the UPDATE in migration 018. Dropped at end
--   of session but index helps if migration 018 is re-run.
-- -------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_staging_pop_hist_sa2_code
    ON staging_population_historical (sa2_code);

-- -------------------------------------------------------
-- Verification — list all newly created indexes
-- -------------------------------------------------------
SELECT
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname LIKE 'idx_%'
ORDER BY tablename, indexname;

COMMIT;
