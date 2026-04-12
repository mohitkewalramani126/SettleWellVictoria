-- =====================================================================
-- DATABASE SANITY CHECK SCRIPT
-- =====================================================================

-- 1. THE BIRD'S EYE VIEW: Exact Row Counts for All Tables
-- Are all 10 tables populated? Do the metrics tables match the profile table?
SELECT 'sa2_profile' AS table_name, COUNT(*) AS exact_row_count FROM sa2_profile
UNION ALL SELECT 'health_indicators', COUNT(*) FROM health_indicators
UNION ALL SELECT 'aged_care_metrics', COUNT(*) FROM aged_care_metrics
UNION ALL SELECT 'safety_metrics', COUNT(*) FROM safety_metrics
UNION ALL SELECT 'lga_dimension', COUNT(*) FROM lga_dimension
UNION ALL SELECT 'correspondence_sa2_lga', COUNT(*) FROM correspondence_sa2_lga
UNION ALL SELECT 'community_scores', COUNT(*) FROM community_scores
UNION ALL SELECT 'affordability_metrics', COUNT(*) FROM affordability_metrics
UNION ALL SELECT 'facility_locations', COUNT(*) FROM facility_locations
UNION ALL SELECT 'sa2_postcode_map', COUNT(*) FROM sa2_postcode_map
ORDER BY exact_row_count DESC;


-- 2. DELIVERABLE 1 QA: SEIFA Scores
-- Did the UPDATE command actually attach the scores to the profiles?
SELECT 
    COUNT(*) AS total_sa2s,
    COUNT(seifa_irsd) AS sa2s_with_irsd,
    COUNT(seifa_irsad) AS sa2s_with_irsad,
    COUNT(*) - COUNT(seifa_irsd) AS missing_seifa_data
FROM sa2_profile;


-- 3. DELIVERABLE 3 QA: Aged Care Totals
-- Did the Gen Aged Care merge drop any numbers? (This should show large sums)
SELECT 
    SUM(residential_places) AS total_vic_residential_places,
    SUM(home_care_packages) AS total_vic_home_care_packages,
    AVG(aged_care_places_per_1000) AS avg_places_per_1000_seniors
FROM aged_care_metrics;


-- 4. DELIVERABLE 4 QA: Facility Locations & Spatial Geometries
-- Is PostGIS working, and did your custom OSM logic categorize everything?
SELECT 
    facility_type, 
    COUNT(*) AS total_facilities,
    COUNT(geom) AS mapped_with_postgis,
    COUNT(facility_name) AS named_facilities,
    COUNT(*) - COUNT(facility_name) AS unnamed_facilities
FROM facility_locations
GROUP BY facility_type
ORDER BY total_facilities DESC;


-- 5. DELIVERABLE 5 QA: Community Scores POI Count
-- Did the pivot table math in Python translate correctly to the database?
SELECT 
    SUM(library_count) AS sum_libraries,
    SUM(community_centre_count) AS sum_community_centres,
    SUM(sports_club_count) AS sum_sports_clubs,
    SUM(church_count) AS sum_churches,
    SUM(community_poi_count) AS total_calculated_pois
FROM community_scores;


-- 6. DATA BOUNDARY QA: Percentages & Ratios
-- Are percentages actually out of 100, and not decimals like 0.85?
SELECT 
    MAX(arthritis_pct) AS max_arthritis,
    MAX(lone_person_household_pct) AS max_lone_person,
    MAX(volunteering_rate) AS max_volunteering,
    MIN(arthritis_pct) AS min_arthritis
FROM sa2_profile p
JOIN health_indicators h ON p.sa2_code = h.sa2_code;


-- 7. THE "JOINABILITY" CHECK
-- Can Leticia query the master dashboard successfully across 4 different tables?
SELECT 
    p.sa2_name,
    p.population_65_plus,
    a.aged_care_places_per_1000,
    h.dementia_pct,
    c.community_poi_count
FROM sa2_profile p
LEFT JOIN aged_care_metrics a ON p.sa2_code = a.sa2_code
LEFT JOIN health_indicators h ON p.sa2_code = h.sa2_code
LEFT JOIN community_scores c ON p.sa2_code = c.sa2_code
WHERE p.population_65_plus > 1000
ORDER BY c.community_poi_count DESC
LIMIT 10;

select * from community_scores;

SELECT COUNT(*) FROM sa2_profile;

SELECT facility_name, latitude, longitude 
FROM facility_locations 
WHERE latitude > -34.0 OR latitude < -39.2 
   OR longitude < 140.9 OR longitude > 150.0;

-- Check counts for the new dimension and metric tables
SELECT 
    (SELECT COUNT(*) FROM lga_dimension) AS total_lgas,
    (SELECT COUNT(*) FROM correspondence_sa2_lga) AS total_correspondences,
    (SELECT COUNT(*) FROM safety_metrics) AS total_safety_records,
    (SELECT COUNT(*) FROM facility_locations) AS total_facilities;

-- Check for any remaining NULL values in safety metrics
SELECT 
    COUNT(*) - COUNT(lga_code) AS null_lga_codes,
    COUNT(*) - COUNT(total_offences_per_100k) AS null_total_offences,
    COUNT(*) - COUNT(property_crime_rate) AS null_property_rates,
    COUNT(*) - COUNT(violent_crime_rate) AS null_violent_rates,
    COUNT(*) - COUNT(family_violence_rate) AS null_fv_rates
FROM safety_metrics;

-- Verify facility addresses and coordinates are populated
SELECT 
    COUNT(*) AS total_facilities,
    COUNT(address) AS populated_addresses,
    COUNT(geom) AS populated_geometries
FROM facility_locations;

-- Check for 'Orphan' safety records (LGAs in metrics that don't exist in the dimension table)
SELECT lga_code 
FROM safety_metrics 
WHERE lga_code NOT IN (SELECT lga_code FROM lga_dimension);

-- Check for SA2s in the correspondence table that are missing from the main profile
SELECT DISTINCT sa2_code 
FROM correspondence_sa2_lga 
WHERE sa2_code NOT IN (SELECT sa2_code FROM sa2_profile);

-- Verify the population ratio logic (ratios should ideally sum to ~1.0 per SA2)
SELECT sa2_code, SUM(population_ratio) as total_ratio
FROM correspondence_sa2_lga
GROUP BY sa2_code
HAVING SUM(population_ratio) > 1.01 OR SUM(population_ratio) < 0.99
LIMIT 10;

-- Sample of facilities with their new proxy addresses
SELECT facility_name, facility_type, address, latitude, longitude 
FROM facility_locations 
LIMIT 10;

-- Sample of safety metrics joined with LGA names
SELECT dim.lga_name, met.*
FROM safety_metrics met
JOIN lga_dimension dim ON met.lga_code = dim.lga_code
ORDER BY met.total_offences_per_100k DESC
LIMIT 10;

SELECT 
    COUNT(*) AS total_facilities,
    COUNT(*) - COUNT(facility_name) AS actual_null_names,
    COUNT(*) - COUNT(address) AS actual_null_addresses,
    COUNT(*) - COUNT(geom) AS missing_map_coordinates,
    COUNT(*) - COUNT(sa2_code) AS missing_suburb_links
FROM facility_locations;

SELECT facility_id, facility_type, facility_name, address
FROM facility_locations
WHERE facility_name ILIKE '%null%' 
   OR facility_name ILIKE '%nan%'
   OR address ILIKE '%null%'
   OR address ILIKE '%nan%';