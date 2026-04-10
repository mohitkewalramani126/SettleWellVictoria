-- Migration 001: Initial schema
-- SettleWell Victoria - PostgreSQL 14
--
-- Data sources per table:
--   sa2_profile         ABS Census G01, SEIFA 2021
--   sa2_postcode_map    ABS ASGS correspondence files
--   health_indicators   ABS Census G20, G18, GEN Aged Care (LGA-mapped)
--   community_scores    ABS Census VOLWP, HHCD, OpenStreetMap POI counts
--   affordability_metrics  ABS Census rental data, Anglicare snapshot
--   safety_metrics      Crime Statistics Agency Victoria (LGA-mapped)
--   facility_locations  OpenStreetMap Victoria extract, GEN Aged Care
--
-- PostGIS note: geometry column on facility_locations is not created here.
-- Once PostGIS is installed on the VM, run:
--   ALTER TABLE facility_locations ADD COLUMN geom GEOMETRY(Point, 4326);
--   UPDATE facility_locations SET geom = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326);
--   CREATE INDEX idx_facility_geom ON facility_locations USING GIST (geom);


-- ============================================================
-- sa2_profile
-- One row per Victorian SA2 region.
-- Core identity and demographic data. Every other table joins to this.
-- Sources: ABS Census G01, SEIFA 2021
-- ============================================================
CREATE TABLE IF NOT EXISTS sa2_profile (
    sa2_code                  CHAR(9)        PRIMARY KEY,   -- ABS 9-digit SA2 code
    sa2_name                  VARCHAR(100)   NOT NULL,
    lga_code                  VARCHAR(6)     NOT NULL,      -- ABS LGA code (links crime/aged care)
    lga_name                  VARCHAR(100)   NOT NULL,
    postcode                  CHAR(4),                      -- primary postcode for this SA2
    population_total          INTEGER,
    population_65_plus        INTEGER,
    population_80_plus        INTEGER,
    median_household_income   NUMERIC(10,2), -- weekly, AUD
    seifa_irsd                INTEGER,       -- 1-10 decile, 1 = most disadvantaged
    seifa_irsad               INTEGER,       -- 1-10 decile
    lone_person_household_pct NUMERIC(5,2),  -- % of households that are lone-person
    volunteering_rate         NUMERIC(5,2),  -- % of population that volunteers (VOLWP)
    data_year                 SMALLINT       DEFAULT 2021,
    created_at                TIMESTAMPTZ    DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sa2_name     ON sa2_profile (sa2_name);
CREATE INDEX IF NOT EXISTS idx_sa2_lga_name ON sa2_profile (lga_name);
CREATE INDEX IF NOT EXISTS idx_sa2_lga_code ON sa2_profile (lga_code);
CREATE INDEX IF NOT EXISTS idx_sa2_postcode ON sa2_profile (postcode);


-- ============================================================
-- sa2_postcode_map
-- Many-to-many between postcodes and SA2s.
-- One postcode can span multiple SA2s; one SA2 can have multiple postcodes.
-- Required for postcode-based search (GET /api/search?q=3220).
-- Source: ABS ASGS correspondence files (Yash's pipeline)
-- ============================================================
CREATE TABLE IF NOT EXISTS sa2_postcode_map (
    postcode  CHAR(4)   NOT NULL,
    sa2_code  CHAR(9)   NOT NULL REFERENCES sa2_profile(sa2_code),
    PRIMARY KEY (postcode, sa2_code)
);

CREATE INDEX IF NOT EXISTS idx_postcode_map_postcode ON sa2_postcode_map (postcode);


-- ============================================================
-- health_indicators
-- Chronic disease burden and care demand per SA2.
-- Percentages are of total SA2 population unless noted.
-- Sources: ABS Census G20 (chronic conditions), G18 (need for assistance),
--          GEN Aged Care (LGA-level, mapped to SA2 via lga_code in sa2_profile)
-- ============================================================
CREATE TABLE IF NOT EXISTS health_indicators (
    sa2_code                  CHAR(9)     PRIMARY KEY REFERENCES sa2_profile(sa2_code),

    -- Chronic conditions from G20
    arthritis_pct             NUMERIC(5,2),
    asthma_pct                NUMERIC(5,2),
    diabetes_pct              NUMERIC(5,2),
    heart_disease_pct         NUMERIC(5,2),
    mental_health_pct         NUMERIC(5,2),
    stroke_pct                NUMERIC(5,2),
    kidney_disease_pct        NUMERIC(5,2),
    lung_condition_pct        NUMERIC(5,2),
    dementia_pct              NUMERIC(5,2),

    -- Core activity need for assistance from G18
    need_assistance_total     INTEGER,    -- all ages
    need_assistance_65_plus   INTEGER,    -- 65 and over only

    -- Aged care capacity from GEN Aged Care (LGA-level, assigned to SA2 via lga_code)
    residential_care_places   INTEGER,
    home_care_packages        INTEGER,
    aged_care_occupancy_pct   NUMERIC(5,2),
    aged_care_places_per_1000 NUMERIC(7,2),  -- per 1,000 residents aged 65+

    data_year                 SMALLINT    DEFAULT 2021,
    created_at                TIMESTAMPTZ DEFAULT NOW()
);


-- ============================================================
-- community_scores
-- Social infrastructure and isolation risk per SA2.
-- community_connectedness_score is NULL until Mohit's scoring pipeline runs.
-- POI counts populated by Yash's OpenStreetMap pipeline.
-- Percentile columns populated after all SA2 rows are loaded (requires full dataset).
-- Sources: ABS VOLWP, HHCD, OpenStreetMap
-- ============================================================
CREATE TABLE IF NOT EXISTS community_scores (
    sa2_code                      CHAR(9)     PRIMARY KEY REFERENCES sa2_profile(sa2_code),

    -- Composite score 0-100, weights defined in Mohit's methodology doc
    community_connectedness_score NUMERIC(5,2),

    -- Percentile rank against all Victorian SA2s (0 = lowest, 100 = highest)
    volunteering_rate_percentile  NUMERIC(5,2),
    lone_household_percentile     NUMERIC(5,2),

    -- Individual POI counts from OpenStreetMap (Yash)
    community_poi_count           INTEGER     DEFAULT 0,  -- sum of all community POIs
    library_count                 INTEGER     DEFAULT 0,
    community_centre_count        INTEGER     DEFAULT 0,
    sports_club_count             INTEGER     DEFAULT 0,
    church_count                  INTEGER     DEFAULT 0,

    -- PTV GTFS transport score - reserved for Iteration 2, leave NULL for now
    transport_frequency_score     NUMERIC(5,2),

    data_year                     SMALLINT    DEFAULT 2021,
    created_at                    TIMESTAMPTZ DEFAULT NOW()
);


-- ============================================================
-- affordability_metrics
-- Rental affordability per SA2 relative to pension income.
-- rent_to_pension_ratio = (median_weekly_rent / age_pension_weekly) * 100
-- Threshold: 30% of income on rent = rental stress
-- Source: ABS Census rental data
-- ============================================================
CREATE TABLE IF NOT EXISTS affordability_metrics (
    sa2_code              CHAR(9)     PRIMARY KEY REFERENCES sa2_profile(sa2_code),

    median_weekly_rent    NUMERIC(8,2),   -- AUD per week
    rental_stress_pct     NUMERIC(5,2),   -- % of renters paying 30%+ of income on rent
    vacancy_rate          NUMERIC(5,2),   -- rental vacancy rate %
    rent_to_pension_ratio NUMERIC(5,2),   -- median rent as % of Age Pension weekly rate
    age_pension_weekly    NUMERIC(8,2),   -- single rate used for ratio, document the figure

    data_year             SMALLINT    DEFAULT 2021,
    created_at            TIMESTAMPTZ DEFAULT NOW()
);


-- ============================================================
-- safety_metrics
-- Crime statistics per SA2.
-- Crime Statistics Agency data is at LGA level. Each SA2 inherits
-- its parent LGA's crime figures (join via sa2_profile.lga_code).
-- Source: Crime Statistics Agency Victoria
-- ============================================================
CREATE TABLE IF NOT EXISTS safety_metrics (
    sa2_code                  CHAR(9)     PRIMARY KEY REFERENCES sa2_profile(sa2_code),
    lga_code                  VARCHAR(6),

    -- Rates per 100,000 population
    total_crime_rate_per_100k NUMERIC(8,2),
    family_violence_rate      NUMERIC(8,2),

    -- Top 3 offence categories for display (plain text, e.g. "Theft")
    top_offence_1             VARCHAR(100),
    top_offence_2             VARCHAR(100),
    top_offence_3             VARCHAR(100),

    -- Stored for comparison label: "X% lower than Melbourne average"
    melbourne_avg_crime_rate  NUMERIC(8,2),

    data_year                 SMALLINT    DEFAULT 2023,
    created_at                TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_safety_lga ON safety_metrics (lga_code);


-- ============================================================
-- facility_locations
-- One row per physical facility (health, aged care, community).
-- Populated from OpenStreetMap POI extract and GEN Aged Care data (Yash).
-- lat/lng stored as DECIMAL until PostGIS is installed on the VM.
-- osm_id stored for deduplication when re-importing OSM data.
-- ============================================================
CREATE TABLE IF NOT EXISTS facility_locations (
    facility_id   SERIAL         PRIMARY KEY,
    sa2_code      CHAR(9)        REFERENCES sa2_profile(sa2_code),
    facility_type VARCHAR(30)    NOT NULL CHECK (facility_type IN (
                      'hospital',
                      'gp',
                      'pharmacy',
                      'aged_care',
                      'community_health',
                      'library',
                      'community_centre',
                      'sports_club',
                      'church'
                  )),
    facility_name VARCHAR(200),
    address       VARCHAR(300),
    phone         VARCHAR(20),
    latitude      DECIMAL(9,6)   NOT NULL,
    longitude     DECIMAL(9,6)   NOT NULL,
    osm_id        BIGINT,        -- OSM node/way ID, NULL for GEN Aged Care records
    data_source   VARCHAR(50)    CHECK (data_source IN ('openstreetmap', 'gen_aged_care')),
    created_at    TIMESTAMPTZ    DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_facility_sa2       ON facility_locations (sa2_code);
CREATE INDEX IF NOT EXISTS idx_facility_type      ON facility_locations (facility_type);
CREATE INDEX IF NOT EXISTS idx_facility_sa2_type  ON facility_locations (sa2_code, facility_type);
CREATE INDEX IF NOT EXISTS idx_facility_osm_id    ON facility_locations (osm_id) WHERE osm_id IS NOT NULL;
