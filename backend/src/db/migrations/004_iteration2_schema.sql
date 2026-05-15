-- =====================================================================
-- 004_iteration2_schema.sql
-- Iteration 2 - Poplytics TP-22
--
-- Schema scaffold
-- Every block below is commented out by default. Iteration 1 tables are
-- NOT modified by this file. Uncomment and run a block once the owning
-- team member has the data ready and the API endpoint that needs it is
-- being implemented.
--
-- Order does not matter except for blocks that reference earlier ones
-- (noted inline).
-- =====================================================================

-- =====================================================================
-- Teardown script for Iteration 2 Schema
-- =====================================================================

-- 1. Drop Care Navigator tables (drop child options before parent questions)
DROP TABLE IF EXISTS care_navigator_options CASCADE;
DROP TABLE IF EXISTS care_navigator_questions CASCADE;
DROP TABLE IF EXISTS care_navigator_outcomes CASCADE;

-- 2. Drop Map Layer Cache
DROP TABLE IF EXISTS map_layer_cache CASCADE;

-- 3. Drop SA2 Geometry
DROP TABLE IF EXISTS sa2_geometry CASCADE;

-- 4. Drop Metro Baseline Metrics
DROP TABLE IF EXISTS metro_baseline_metrics CASCADE;

-- 5. Drop Pension Rate Config
DROP TABLE IF EXISTS pension_rate_config CASCADE;

-- 6. Drop SA2 Representative Postcode
DROP TABLE IF EXISTS sa2_representative_postcode CASCADE;

-- =====================================================================
-- BLOCK 1: SA2 representative postcode (carry-over fix from Iteration 1)
-- =====================================================================
-- Iter 1 search returned whichever postcode hit first, so Carlton (real
-- postcode 3053) showed up under 3000. The fix is to compute the
-- dominant postcode per SA2 from sa2_postcode_map and store it as that
-- SA2's primary postcode.
--
-- Owner: Anmol. Run after sa2_postcode_map is fully loaded.
--
-- CREATE TABLE sa2_representative_postcode (
--     sa2_code      CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
--     postcode      CHAR(4) NOT NULL,
--     overlap_count INTEGER
-- );

-- INSERT INTO sa2_representative_postcode (sa2_code, postcode, overlap_count)
-- SELECT sa2_code, postcode, cnt
-- FROM (
--   SELECT sa2_code,
--          postcode,
--          COUNT(*) AS cnt,
--          ROW_NUMBER() OVER (
--            PARTITION BY sa2_code ORDER BY COUNT(*) DESC
--          ) AS rk
--   FROM sa2_postcode_map
--   GROUP BY sa2_code, postcode
-- ) ranked
-- WHERE rk = 1;



-- =====================================================================
-- BLOCK 2: Age Pension rate config (Epic 2.2 default + carry-over update)
-- =====================================================================
-- The affordability calculator uses the current single-person Age
-- Pension rate as the default income. Storing it as a config row keeps
-- the value updateable without touching code. The rate is reviewed by
-- Services Australia twice a year (March and September).
--
-- Owner: Anmol. Source: services.gov.au/age-pension/how-much-you-can-get
--
-- CREATE TABLE pension_rate_config (
--     id              SERIAL PRIMARY KEY,
--     effective_from  DATE NOT NULL,
--     household_type  VARCHAR(20) NOT NULL,  -- single | couple_each | couple_combined
--     weekly_amount   NUMERIC(7,2) NOT NULL,
--     source_url      TEXT,
--     UNIQUE (effective_from, household_type)
-- );


-- =====================================================================
-- BLOCK 3: Greater Melbourne baseline (Epic 2.3 health gap comparison)
-- =====================================================================
-- One row per service-type metric holding the metro Melbourne average.
-- The health-gap finder compares each SA2's per-capita facility count
-- to this baseline and buckets the result as above / on par / below.
--
-- Owner: Yash (compute), Anmol (expose via API).
--
-- CREATE TABLE metro_baseline_metrics (
--     metric_key       VARCHAR(40) PRIMARY KEY,
--     metric_label     VARCHAR(100) NOT NULL,
--     metro_avg_value  NUMERIC(10,4) NOT NULL,
--     unit             VARCHAR(20),  -- per_1000_pop_65 | per_sa2 | minutes
--     calculated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
-- );


-- =====================================================================
-- BLOCK 4: SA2 boundary geometry (Epic 2.4 interactive map)
-- =====================================================================
-- Simplified polygons for the choropleth, served as GeoJSON.
-- Pre-simplified geometry keeps the payload light for older devices on
-- regional internet. Requires the postgis extension.
--
-- Owner: Yash (load + simplify), Anmol (serve via /api/map/sa2-boundaries).
--
 CREATE EXTENSION IF NOT EXISTS postgis;

 CREATE TABLE sa2_geometry (
     sa2_code         CHAR(9) PRIMARY KEY REFERENCES sa2_profile(sa2_code),
     geom             GEOMETRY(MultiPolygon, 4326) NOT NULL,
     geom_simplified  GEOMETRY(MultiPolygon, 4326),
     bbox_min_lng     NUMERIC(9,6),
     bbox_min_lat     NUMERIC(9,6),
     bbox_max_lng     NUMERIC(9,6),
     bbox_max_lat     NUMERIC(9,6)
 );

 CREATE INDEX sa2_geometry_geom_idx
     ON sa2_geometry USING GIST (geom_simplified);


-- =====================================================================
-- BLOCK 5: Map layer cache (Epic 2.4 performance)
-- =====================================================================
-- Pre-computed per-SA2 value for each map layer so /api/map/layer/:layer
-- can return one keyed object without joining at request time. Refresh
-- via a script when the underlying source tables change.
--
-- Owner: Anmol.
--
 CREATE TABLE map_layer_cache (
     sa2_code   CHAR(9) REFERENCES sa2_profile(sa2_code),
     layer      VARCHAR(40),    -- isolation | affordability | health_gap
     value      NUMERIC(10,4),
     bucket     VARCHAR(20),    -- green | amber | red
     updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
     PRIMARY KEY (sa2_code, layer)
 );


-- =====================================================================
-- BLOCK 6: Care Navigator content (Epic 2.5)
-- =====================================================================
-- Questionnaire copy and branching are owned by Shunda. Holding it in
-- tables (rather than a JSON file) lets the wording be edited without
-- redeploying. Each option points to either a follow-up question or a
-- service-category outcome.
--
-- Owner: Shunda (content), Anmol (tables + API).
--
 CREATE TABLE care_navigator_questions (
     question_id  VARCHAR(40) PRIMARY KEY,
     prompt       TEXT NOT NULL,
     order_index  INTEGER,
     active       BOOLEAN DEFAULT TRUE
 );

 CREATE TABLE care_navigator_options (
     option_id        VARCHAR(40) PRIMARY KEY,
     question_id      VARCHAR(40) REFERENCES care_navigator_questions(question_id),
     label            TEXT NOT NULL,
     next_question_id VARCHAR(40),
     outcome_tag      VARCHAR(40)   -- e.g. in_home_support, residential, carer_support
 );

 CREATE TABLE care_navigator_outcomes (
     outcome_tag    VARCHAR(40) PRIMARY KEY,
     headline       TEXT NOT NULL,
     description    TEXT,
     resource_links JSONB
 );
