-- =====================================================================
-- 009_data_snapshot.sql
-- Iteration 2 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Verification queries for inspecting table structure and sampling
--   data across all core tables. Run after migrations 001-008 to
--   confirm schema and data are as expected.
--
-- NOTE: All statements are read-only SELECT queries. No data is written.
-- =====================================================================

-- Get all columns and types for all tables at once
SELECT 
    table_name, 
    column_name, 
    data_type, character_maximum_length AS max_length,
    is_nullable
FROM 
    information_schema.columns
WHERE 
    table_schema = 'public'
    AND table_name NOT LIKE 'staging_%'
ORDER BY 
    table_name, ordinal_position;

-- Transposed Snapshot (1 Column per Row, 5 Samples as Columns)
-- ============================================================
-- THE MASTER TRANSPOSED SNAPSHOT (All Tables)
-- ============================================================
WITH all_snapshots AS (
    -- 1. sa2_profile
    (SELECT 'sa2_profile' AS "Table", key, array_agg(value ORDER BY r_id) as v FROM (
        SELECT row_number() OVER () as r_id, t.* FROM sa2_profile t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 2. lga_dimension
    (SELECT 'lga_dimension', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM lga_dimension t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 3. correspondence_sa2_lga
    (SELECT 'correspondence_sa2_lga', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM correspondence_sa2_lga t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 4. health_indicators
    (SELECT 'health_indicators', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM health_indicators t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 5. aged_care_metrics
    (SELECT 'aged_care_metrics', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM aged_care_metrics t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 6. safety_metrics
    (SELECT 'safety_metrics', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM safety_metrics t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 7. community_scores
    (SELECT 'community_scores', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM community_scores t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 8. affordability_metrics
    (SELECT 'affordability_metrics', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM affordability_metrics t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 9. facility_locations
    (SELECT 'facility_locations', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM facility_locations t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 10. sa2_postcode_map
    (SELECT 'sa2_postcode_map', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM sa2_postcode_map t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
    UNION ALL
    -- 11. sa2_lga_map
    (SELECT 'sa2_lga_map', key, array_agg(value ORDER BY r_id) FROM (
        SELECT row_number() OVER () as r_id, t.* FROM sa2_lga_map t LIMIT 5) s 
     CROSS JOIN LATERAL jsonb_each_text(to_jsonb(s) - 'r_id') GROUP BY key)
)
SELECT 
    "Table",
    key AS "Column Name",
    v[1] AS "Sample 1",
    v[2] AS "Sample 2",
    v[3] AS "Sample 3",
    v[4] AS "Sample 4",
    v[5] AS "Sample 5"
FROM all_snapshots
ORDER BY "Table", "Column Name";