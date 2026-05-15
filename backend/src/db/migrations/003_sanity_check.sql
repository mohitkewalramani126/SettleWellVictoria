-- =====================================================================
-- 003_sanity_check.sql
-- Iteration 1 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   System-wide verification queries to run after migration 001.
--   Checks row counts, view completeness, data integrity, relational
--   consistency, scoring logic, and a spot-check on known suburbs.
--
-- NOTE: All statements are read-only SELECT queries. No data is written.
-- =====================================================================

-- =====================================================================
-- MASTER SYSTEM-WIDE SANITY CHECK
-- =====================================================================

-- 1. THE TOTAL INVENTORY: Exact Row Counts for ALL Tables
-- Verified for the new normalized architecture.
SELECT 'sa2_profile' AS table_name, COUNT(*) AS row_count FROM sa2_profile
UNION ALL SELECT 'sa2_postcode_map', COUNT(*) FROM sa2_postcode_map
UNION ALL SELECT 'sa2_lga_map', COUNT(*) FROM sa2_lga_map
UNION ALL SELECT 'lga_dimension', COUNT(*) FROM lga_dimension
UNION ALL SELECT 'health_indicators', COUNT(*) FROM health_indicators
UNION ALL SELECT 'aged_care_metrics', COUNT(*) FROM aged_care_metrics
UNION ALL SELECT 'safety_metrics', COUNT(*) FROM safety_metrics
UNION ALL SELECT 'community_scores', COUNT(*) FROM community_scores
UNION ALL SELECT 'affordability_metrics', COUNT(*) FROM affordability_metrics
UNION ALL SELECT 'facility_locations', COUNT(*) FROM facility_locations
UNION ALL SELECT 'correspondence_sa2_lga', COUNT(*) FROM correspondence_sa2_lga
UNION ALL SELECT 'lga_geometry', COUNT(*) FROM lga_geometry
ORDER BY row_count DESC;

-- 2. VIEW VALIDATION: Search Engine Readiness
-- Tests view_sa2_master_dashboard completeness. Result must match sa2_profile count.
SELECT 
    COUNT(*) AS total_dashboard_rows,
    COUNT(postcode) AS rows_with_joined_postcode,
    COUNT(lga_name) AS rows_with_joined_lga,
    (SELECT COUNT(*) FROM sa2_profile) - COUNT(*) AS missing_rows_in_view
FROM view_sa2_master_dashboard;

-- 3. DATA PADDING & PRECISION: String length and Coordinates
-- Ensures sa2_code is 9 chars and postcodes are 4 chars (checks for truncation).
SELECT 
    (SELECT COUNT(*) FROM sa2_postcode_map WHERE LENGTH(postcode) != 4) AS invalid_postcode_length,
    (SELECT COUNT(*) FROM sa2_profile WHERE LENGTH(sa2_code) != 9) AS invalid_sa2_code_length,
    -- Verify coordinates are within Victorian bounds
    (SELECT COUNT(*) FROM facility_locations 
     WHERE latitude > -34.0 OR latitude < -39.2 OR longitude < 140.9 OR longitude > 150.0) AS facilities_outside_vic
FROM sa2_profile LIMIT 1;

-- 4. DEEP SCRUB: NULL, NaN, and String Cleanup
-- Checks for NaN/null strings and missing facility names or addresses.
SELECT 
    COUNT(*) AS total_facilities,
    COUNT(*) - COUNT(facility_name) AS null_names,
    COUNT(*) - COUNT(address) AS null_addresses,
    (SELECT COUNT(*) FROM facility_locations 
     WHERE facility_name ILIKE '%null%' OR facility_name ILIKE '%nan%'
        OR address ILIKE '%null%' OR address ILIKE '%nan%') AS dirty_string_matches
FROM facility_locations;

-- 5. RELATIONAL INTEGRITY: Correspondence & Safety Orphans
-- Checks if all SA2s and LGAs in metrics/mapping tables exist in dimensions.
SELECT 
    (SELECT COUNT(*) FROM safety_metrics WHERE lga_code NOT IN (SELECT lga_code FROM lga_dimension)) AS orphan_safety_records,
    (SELECT COUNT(*) FROM correspondence_sa2_lga WHERE sa2_code NOT IN (SELECT sa2_code FROM sa2_profile)) AS orphan_correspondences,
    -- Verify population ratio logic (should sum to ~1.0 per SA2)
    (SELECT COUNT(*) FROM (
        SELECT sa2_code FROM correspondence_sa2_lga 
        GROUP BY sa2_code HAVING SUM(population_ratio) > 1.01 OR SUM(population_ratio) < 0.99
    ) sub) AS failed_ratio_sums;

-- 6. SCORING INTEGRITY: Iteration 2 Percentiles & Baseline
-- Ensures NULL inputs stay NULL (the Script 008 fix) and baseline metrics exist.
SELECT 
    (SELECT COUNT(*) FROM community_scores cs JOIN sa2_profile p ON cs.sa2_code = p.sa2_code 
     WHERE p.volunteering_rate IS NULL AND cs.volunteering_rate_percentile IS NOT NULL) AS percentile_null_logic_errors,
    (SELECT COUNT(*) FROM metro_baseline_metrics) AS metro_baseline_metric_count;

-- 7. THE "Clayton/Carlton" STRESS TEST
-- Verifies specific regional data joins for the frontend dashboard.
SELECT 
    v.sa2_name, v.postcode, v.lga_name, v.wellbeing_access_score,
    a.aged_care_places_per_1000, h.dementia_pct
FROM view_sa2_master_dashboard v
LEFT JOIN health_indicators h ON v.sa2_code = h.sa2_code
LEFT JOIN aged_care_metrics a ON v.sa2_code = a.sa2_code
WHERE v.sa2_name ILIKE '%Clayton%' OR v.sa2_name ILIKE '%Carlton%'
LIMIT 10;

SELECT 
    sa2_name, 
    postcode, 
    lga_name, 
    population_total, 
    wellbeing_access_score
    --community_connectedness_score
FROM view_sa2_master_dashboard
WHERE sa2_name ILIKE '%Clayton%' 
   OR postcode = '3053';