-- =====================================================================
-- 001_create_schema.sql
-- Iteration 1 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   Creates all core tables, loads initial data from CSV files, runs
--   post-ingestion calculations (rent-to-pension ratio), configures
--   spatial indexes, and creates view_sa2_master_dashboard.
--
-- DATA SOURCES:
--   CSV files under /var/lib/postgresql/data_ingest/:
--     0_sa2_profile_base.csv, 0_health_indicators_base.csv,
--     0_affordability_metrics_base.csv, 1_sa2_profile_seifa_updates.csv,
--     2_sa2_lga_map.csv, 2_sa2_representative_postcode.csv,
--     3_health_indicators_aged_care_updates.csv,
--     4_facility_locations_inserts.csv, 5_community_scores_updates.csv,
--     6_lga_dimension_list.csv, 7_correspondence_sa2_lga.csv,
--     8_safety_metrics.csv
--
-- IDEMPOTENT: Partial — drops and recreates all tables. All data is
--   reloaded on re-run. Do not run against a live database.
-- =====================================================================

-- =====================================================================
-- PHASE 1: DROP EXISTING TABLES TO PREVENT CONFLICTS
-- =====================================================================

-- Drop staging tables
DROP TABLE IF EXISTS staging_profile_base;
DROP TABLE IF EXISTS staging_health_base;
DROP TABLE IF EXISTS staging_afford_base;
DROP TABLE IF EXISTS staging_seifa;
DROP TABLE IF EXISTS staging_community;

-- Drop permanent tables
DROP TABLE IF EXISTS sa2_profile CASCADE;
DROP TABLE IF EXISTS health_indicators CASCADE;
DROP TABLE IF EXISTS aged_care_metrics CASCADE;
DROP TABLE IF EXISTS safety_metrics CASCADE;
DROP TABLE IF EXISTS lga_dimension CASCADE;
DROP TABLE IF EXISTS correspondence_sa2_lga CASCADE;
DROP TABLE IF EXISTS community_scores CASCADE;
DROP TABLE IF EXISTS affordability_metrics CASCADE;
DROP TABLE IF EXISTS facility_locations CASCADE;
DROP TABLE IF EXISTS sa2_representative_postcode CASCADE;
DROP TABLE IF EXISTS sa2_postcode_map CASCADE;
DROP TABLE IF EXISTS sa2_lga_map CASCADE;

-- =====================================================================
-- PHASE 2: CREATE SCHEMA
-- =====================================================================

-- 1. SA2 Profile
CREATE TABLE sa2_profile (
    sa2_code                  CHAR(9) PRIMARY KEY,
    sa2_name                  VARCHAR(100),
    sa3_code                  VARCHAR(9),
--    postcode                  CHAR(4),
    population_total          INTEGER,
    population_65_plus        INTEGER,
    population_80_plus        INTEGER,
    median_household_income   NUMERIC(10,2),
    seifa_irsd                INTEGER,
    seifa_irsad               INTEGER,
    lone_person_household_pct NUMERIC(5,2),
    volunteering_rate         NUMERIC(5,2),
    centroid_lat              NUMERIC(9,6),
    centroid_lng              NUMERIC(9,6)
);

-- 2. LGA Dimension
CREATE TABLE lga_dimension (
    lga_code VARCHAR(6) PRIMARY KEY,
    lga_name VARCHAR(100)
);

-- 3. Correspondence Table
CREATE TABLE correspondence_sa2_lga (
    lga_code         VARCHAR(6) REFERENCES lga_dimension(lga_code),
    sa2_code         CHAR(9) REFERENCES sa2_profile(sa2_code),
    population_ratio NUMERIC(5,4),
    PRIMARY KEY (lga_code, sa2_code)
);

-- 4. Health Indicators
CREATE TABLE health_indicators (
    sa2_code                  CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    arthritis_pct             NUMERIC(5,2),
    asthma_pct                NUMERIC(5,2),
    diabetes_pct              NUMERIC(5,2),
    heart_disease_pct         NUMERIC(5,2),
    mental_health_pct         NUMERIC(5,2),
    stroke_pct                NUMERIC(5,2),
    kidney_disease_pct        NUMERIC(5,2),
    lung_condition_pct        NUMERIC(5,2),
    dementia_pct              NUMERIC(5,2),
    need_assistance_total     INTEGER,
    need_assistance_65_plus   INTEGER
);

-- 5. Aged Care Metrics
CREATE TABLE aged_care_metrics (
    sa2_code                  CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    residential_places        INTEGER,
    home_care_packages        INTEGER,
    occupancy_rate_pct        NUMERIC(5,2),
    aged_care_places_per_1000 NUMERIC(7,2)
);

-- 6. Safety Metrics
CREATE TABLE safety_metrics (
    lga_code                  VARCHAR(6) PRIMARY KEY REFERENCES lga_dimension(lga_code),
    total_offences_per_100k   NUMERIC(8,2),
    property_crime_rate       NUMERIC(8,2),
    violent_crime_rate        NUMERIC(8,2),
    family_violence_rate      NUMERIC(8,2),
    crime_data_period         VARCHAR(50)
);

-- 7. Community Scores
CREATE TABLE community_scores (
    sa2_code                      CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    wellbeing_access_score        NUMERIC(5,2),
    community_connectedness_score NUMERIC(5,2),
    volunteering_rate_percentile  NUMERIC(5,2),
    lone_household_percentile     NUMERIC(5,2),
    community_poi_count           INTEGER DEFAULT 0,
    library_count                 INTEGER DEFAULT 0,
    community_centre_count        INTEGER DEFAULT 0,
    sports_club_count             INTEGER DEFAULT 0,
    place_of_worship_count        INTEGER DEFAULT 0,
    cultural_venue_count          INTEGER DEFAULT 0,  -- art galleries + museums (FOI)
    swimming_pool_count           INTEGER DEFAULT 0,  -- public swimming pools (FOI)
    police_station_count          INTEGER DEFAULT 0,  -- police stations (FOI)
    transport_frequency_score     NUMERIC(5,2),
    data_year                     SMALLINT DEFAULT 2021,
    created_at                    TIMESTAMPTZ DEFAULT NOW()
);

-- 8. Affordability Metrics
CREATE TABLE affordability_metrics (
    sa2_code              CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    median_weekly_rent    NUMERIC(8,2),
    rental_stress_pct     NUMERIC(5,2),
    vacancy_rate          NUMERIC(5,2),
    rent_to_pension_ratio NUMERIC(5,2),
    age_pension_weekly    NUMERIC(8,2),
    data_year             SMALLINT DEFAULT 2021,
    created_at            TIMESTAMPTZ DEFAULT NOW()
);

-- 9. Facility Locations
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE facility_locations (
    facility_id   SERIAL         PRIMARY KEY,
    sa2_code      CHAR(9)        REFERENCES sa2_profile(sa2_code),
    facility_type VARCHAR(30)    NOT NULL CHECK (facility_type IN (
                      'hospital', 'gp', 'pharmacy', 'aged_care',
                      'community_health', 'library', 'community_centre',
                      'sports_club', 'church'
                  )),
    facility_name VARCHAR(200),
    address       VARCHAR(300),
    latitude      DECIMAL(9,6)   NOT NULL,
    longitude     DECIMAL(9,6)   NOT NULL,
    geom          GEOMETRY(Point, 4326),
    osm_id        BIGINT,
    data_source   VARCHAR(50)    CHECK (data_source IN ('openstreetmap', 'gen_aged_care', 'nhsd')),
    created_at    TIMESTAMPTZ    DEFAULT NOW()
);

-- 10. SA2 Postcode Map
CREATE TABLE sa2_postcode_map (
    sa2_code      CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    postcode      CHAR(4) NOT NULL
);

-- 11. SA2 LGA Map (Strict 1-to-1 Mathematical Boundary)
CREATE TABLE sa2_lga_map (
    sa2_code      CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    lga_code      VARCHAR(10) NOT NULL,
    lga_name      VARCHAR(255) NOT NULL
);

-- =====================================================================
-- PHASE 3: DATA INGESTION
-- =====================================================================

-- Step A: Load base demographic data
CREATE TEMP TABLE staging_profile_base (LIKE sa2_profile INCLUDING ALL);

COPY staging_profile_base(
    sa2_code, sa2_name, population_total, population_65_plus, population_80_plus, 
    median_household_income, lone_person_household_pct, volunteering_rate, 
    sa3_code, centroid_lat, centroid_lng
    -- postcode removed from here
) 
-- Load from the processed CSV that includes centroid coordinates and SA3 codes.
FROM '/var/lib/postgresql/data_ingest/0_sa2_profile_base.csv' DELIMITER ',' CSV HEADER;

INSERT INTO sa2_profile(
    sa2_code, sa2_name, population_total, population_65_plus, population_80_plus, 
    median_household_income, lone_person_household_pct, volunteering_rate, 
    sa3_code, centroid_lat, centroid_lng
    -- postcode removed from here
)
SELECT 
    sa2_code, sa2_name, population_total, population_65_plus, population_80_plus, 
    median_household_income, lone_person_household_pct, volunteering_rate, 
    sa3_code, centroid_lat, centroid_lng
FROM staging_profile_base;

-- Step B: Load health and affordability base data
CREATE TEMP TABLE staging_health_base (LIKE health_indicators INCLUDING ALL);
COPY staging_health_base(sa2_code, arthritis_pct, asthma_pct, diabetes_pct, heart_disease_pct, mental_health_pct, stroke_pct, kidney_disease_pct, lung_condition_pct, dementia_pct, need_assistance_total, need_assistance_65_plus) 
FROM '/var/lib/postgresql/data_ingest/0_health_indicators_base.csv' DELIMITER ',' CSV HEADER;
INSERT INTO health_indicators SELECT * FROM staging_health_base;

CREATE TEMP TABLE staging_afford_base (sa2_code CHAR(9), median_weekly_rent NUMERIC(8,2));
COPY staging_afford_base FROM '/var/lib/postgresql/data_ingest/0_affordability_metrics_base.csv' DELIMITER ',' CSV HEADER;
INSERT INTO affordability_metrics(sa2_code, median_weekly_rent) SELECT * FROM staging_afford_base;


-- =====================================================================
-- STEP C: LOAD PIPELINE DELIVERABLES
-- =====================================================================

-- 1. Dimensions (Load first for foreign key constraints)
-- ---------------------------------------------------------------------

-- Deliverable 2b: LGA Map (Strict 1-to-1)
COPY sa2_lga_map (sa2_code, lga_code, lga_name)
FROM '/var/lib/postgresql/data_ingest/2_sa2_lga_map.csv' DELIMITER ',' CSV HEADER;

-- Deliverable 6: LGA Dimension List
COPY lga_dimension(lga_code, lga_name)
FROM '/var/lib/postgresql/data_ingest/6_lga_dimension_list.csv' DELIMITER ',' CSV HEADER;

-- Deliverable 2: Postcode Map
COPY sa2_postcode_map (sa2_code, postcode)
FROM '/var/lib/postgresql/data_ingest/2_sa2_representative_postcode.csv' DELIMITER ',' CSV HEADER;


-- 2. Update Core Profiles
-- ---------------------------------------------------------------------

-- Deliverable 1: SEIFA Updates
CREATE TEMP TABLE staging_seifa (sa2_code CHAR(9), seifa_irsd NUMERIC, seifa_irsad NUMERIC);
COPY staging_seifa FROM '/var/lib/postgresql/data_ingest/1_sa2_profile_seifa_updates.csv' DELIMITER ',' CSV HEADER;

UPDATE sa2_profile p 
SET seifa_irsd = s.seifa_irsd::INT, 
    seifa_irsad = s.seifa_irsad::INT 
FROM staging_seifa s 
WHERE p.sa2_code = s.sa2_code;


-- 3. Load Metrics and Correspondences
-- ---------------------------------------------------------------------

-- Deliverable 3: Aged Care
COPY aged_care_metrics(sa2_code, residential_places, home_care_packages, occupancy_rate_pct, aged_care_places_per_1000)
FROM '/var/lib/postgresql/data_ingest/3_health_indicators_aged_care_updates.csv' DELIMITER ',' CSV HEADER;

-- Deliverable 7: SA2 to LGA Correspondence Mapping
COPY correspondence_sa2_lga(lga_code, sa2_code, population_ratio)
FROM '/var/lib/postgresql/data_ingest/7_correspondence_sa2_lga.csv' DELIMITER ',' CSV HEADER;

-- Deliverable 8: Safety Metrics
COPY safety_metrics(lga_code, total_offences_per_100k, property_crime_rate, violent_crime_rate, family_violence_rate, crime_data_period)
FROM '/var/lib/postgresql/data_ingest/8_safety_metrics.csv' DELIMITER ',' CSV HEADER;


-- 4. Facilities & Spatial Data
-- ---------------------------------------------------------------------

-- Deliverable 4: Facility Locations
COPY facility_locations(sa2_code, facility_type, facility_name, address, latitude, longitude, osm_id, data_source)
FROM '/var/lib/postgresql/data_ingest/4_facility_locations_inserts.csv' DELIMITER ',' CSV HEADER;

-- Generate PostGIS geometries for spatial mapping
UPDATE facility_locations 
SET geom = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326) 
WHERE geom IS NULL;


-- 5. Community Scores
-- ---------------------------------------------------------------------

-- Initialize rows for all Victorian SA2s
INSERT INTO community_scores (sa2_code) 
SELECT sa2_code FROM sa2_profile ON CONFLICT DO NOTHING;

-- Update with calculated POI counts
CREATE TEMP TABLE staging_community (
    sa2_code               CHAR(9),
    community_poi_count    INT,
    library_count          INT,
    community_centre_count INT,
    sports_club_count      INT,
    place_of_worship_count INT,
    cultural_venue_count   INT,
    swimming_pool_count    INT,
    police_station_count   INT
);
COPY staging_community FROM '/var/lib/postgresql/data_ingest/5_community_scores_updates.csv' DELIMITER ',' CSV HEADER;

UPDATE community_scores c
SET community_poi_count    = s.community_poi_count,
    library_count          = s.library_count,
    community_centre_count = s.community_centre_count,
    sports_club_count      = s.sports_club_count,
    place_of_worship_count = s.place_of_worship_count,
    cultural_venue_count   = s.cultural_venue_count,
    swimming_pool_count    = s.swimming_pool_count,
    police_station_count   = s.police_station_count
FROM staging_community s
WHERE c.sa2_code = s.sa2_code;

COMMIT;


-- =====================================================================
-- STEP D: POST-INGESTION CALCULATED COLUMNS
-- =====================================================================

-- Compute Rent-to-Pension Ratio
-- Note: Based on the 2021 Single Age Pension Rate ($483.75 per week)

-- Set the standard weekly age pension rate
UPDATE affordability_metrics
SET age_pension_weekly = 483.75;

-- Update Alps - West median rent from 20 to 0
UPDATE affordability_metrics
SET 
    median_weekly_rent = 0,
    rent_to_pension_ratio = 0
WHERE sa2_code = '205051099';

-- Calculate the ratio as a percentage
UPDATE affordability_metrics
SET rent_to_pension_ratio = ROUND((median_weekly_rent / 483.75) * 100, 2)
WHERE median_weekly_rent IS NOT NULL AND median_weekly_rent > 0;

-- Set ratio to 0 for areas without rent data
UPDATE affordability_metrics
SET rent_to_pension_ratio = 0.0
WHERE rent_to_pension_ratio IS NULL;

COMMIT;


-- =====================================================================
-- PHASE 4: SPATIAL CONFIGURATION AND INDEXING
-- =====================================================================

-- Convert coordinate floats to spatial geometry points
UPDATE facility_locations 
SET geom = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326) 
WHERE latitude IS NOT NULL AND longitude IS NOT NULL;

-- 1. CORE DIMENSION SEARCH (Suburbs & LGAs)
-- Supports standard search and fast case-insensitive ILIKE queries.
CREATE INDEX IF NOT EXISTS idx_sa2_name ON sa2_profile (sa2_name);
CREATE INDEX IF NOT EXISTS idx_sa2_name_lower ON sa2_profile (LOWER(sa2_name));
CREATE INDEX IF NOT EXISTS idx_sa2_sa3_group ON sa2_profile (sa3_code);
CREATE INDEX IF NOT EXISTS idx_lga_name ON lga_dimension (lga_name);
CREATE INDEX IF NOT EXISTS idx_lga_name_lower ON lga_dimension (LOWER(lga_name));

-- 2. SPATIAL MAPPING & JOINS (Normalization Support)
-- Critical for the view_sa2_master_dashboard to join instantly.
CREATE INDEX IF NOT EXISTS idx_postcode_map_postcode ON sa2_postcode_map (postcode);
CREATE INDEX IF NOT EXISTS idx_postcode_map_sa2 ON sa2_postcode_map (sa2_code);
CREATE INDEX IF NOT EXISTS idx_sa2_lga_map_sa2 ON sa2_lga_map (sa2_code);
CREATE INDEX IF NOT EXISTS idx_sa2_lga_map_lga ON sa2_lga_map (lga_code);

-- 3. DASHBOARD METRIC JOINS
-- Ensures score lookups for the area dashboard are non-blocking.
CREATE INDEX IF NOT EXISTS idx_comm_scores_sa2 ON community_scores (sa2_code);
CREATE INDEX IF NOT EXISTS idx_health_ind_sa2 ON health_indicators (sa2_code);
CREATE INDEX IF NOT EXISTS idx_aged_care_sa2 ON aged_care_metrics (sa2_code);
CREATE INDEX IF NOT EXISTS idx_safety_lga ON safety_metrics (lga_code);
CREATE INDEX IF NOT EXISTS idx_corr_sa2 ON correspondence_sa2_lga (sa2_code);
CREATE INDEX IF NOT EXISTS idx_corr_lga ON correspondence_sa2_lga (lga_code);

-- 4. FACILITY & GEOSPATIAL PERFORMANCE
-- Optimized for proximity searches and choropleth map layers.
CREATE INDEX IF NOT EXISTS idx_facility_sa2 ON facility_locations (sa2_code);
CREATE INDEX IF NOT EXISTS idx_facility_type ON facility_locations (facility_type);
CREATE INDEX IF NOT EXISTS idx_facility_sa2_type ON facility_locations (sa2_code, facility_type);
CREATE INDEX IF NOT EXISTS idx_facility_geom ON facility_locations USING GIST (geom);

-- Simplified Geometry Indexes (For the Iteration 2 choropleth)
CREATE INDEX IF NOT EXISTS idx_sa2_geom_simple ON sa2_geometry USING GIST (geom_simplified);
CREATE INDEX IF NOT EXISTS idx_lga_geom_simple ON lga_geometry USING GIST (geom_simplified);

-- 5. CONFIGURATION PERFORMANCE
CREATE INDEX IF NOT EXISTS idx_pension_effective ON pension_rate_config (effective_from);

COMMIT;

-- -------------------------------------------------------
-- Create Master Dashboard View
-- Stitches the strict 1-to-1 postcode and LGA mappings onto sa2_profile
-- so the API has a single flat join to query.
-- -------------------------------------------------------
CREATE VIEW view_sa2_master_dashboard AS
SELECT 
    p.sa2_code, p.sa2_name, 
    pm.postcode,                            
    lm.lga_name,                            
    p.population_total, p.population_65_plus,
    p.seifa_irsad,
    h.dementia_pct, h.arthritis_pct,
    a.aged_care_places_per_1000, a.residential_places,
    c.community_poi_count, c.wellbeing_access_score,
    m.median_weekly_rent
FROM sa2_profile p
LEFT JOIN sa2_postcode_map pm ON p.sa2_code = pm.sa2_code
LEFT JOIN sa2_lga_map lm ON p.sa2_code = lm.sa2_code
LEFT JOIN health_indicators h ON p.sa2_code = h.sa2_code
LEFT JOIN aged_care_metrics a ON p.sa2_code = a.sa2_code
LEFT JOIN community_scores c ON p.sa2_code = c.sa2_code
LEFT JOIN affordability_metrics m ON p.sa2_code = m.sa2_code;

-- Ensure all geometries are finalized
UPDATE facility_locations 
SET geom = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326) 
WHERE geom IS NULL AND latitude IS NOT NULL;

COMMIT;
