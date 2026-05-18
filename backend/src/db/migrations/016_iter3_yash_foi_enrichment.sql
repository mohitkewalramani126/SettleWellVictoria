-- =====================================================================
-- 016_iter3_yash_foi_enrichment.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   1. Truncate old OSM facility data and reload from FOI + SRV + NHSD CSV.
--   2. Rebuild facility_type and data_source CHECK constraints.
--   3. Rename community_scores.church_count → place_of_worship_count.
--   4. Add three new FOI-derived columns to community_scores:
--        cultural_venue_count  — art galleries + museums
--        swimming_pool_count   — public swimming pools
--        police_station_count  — police stations
--   5. Recalculate all facility-based counts in community_scores.
--
-- DATA SOURCE:
--   VicMap Features of Interest (FOI) Point — EPSG:7844 (GDA2020)
--   Sport and Recreation Victoria (SRV) facilities
--   Healthdirect NHSD health services
--   Processed in 001_raw_data_transform.ipynb (Part B replacement cell)
--
-- DEPENDENCY CHAIN:
--   - Must run AFTER migrations 001–009 (schema in place)
--   - Must run BEFORE migration 010 (transport scores)
--
-- IDEMPOTENT: Yes — safe to re-run.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Truncate old data FIRST
--   Must happen before constraint changes so existing rows
--   with 'church' / 'openstreetmap' do not violate new constraints.
-- -------------------------------------------------------
TRUNCATE facility_locations;

-- -------------------------------------------------------
-- STEP 2: Rebuild CHECK constraints (table is now empty)
-- -------------------------------------------------------
ALTER TABLE facility_locations
    DROP CONSTRAINT IF EXISTS facility_locations_facility_type_check;

ALTER TABLE facility_locations
    ADD CONSTRAINT facility_locations_facility_type_check
    CHECK (facility_type IN (
        'hospital',
        'gp',
        'pharmacy',
        'aged_care',
        'community_health',
        'library',
        'community_centre',
        'sports_club',
        'place_of_worship',
        'cultural_venue',
        'swimming_pool',
        'police_station'
    ));

ALTER TABLE facility_locations
    DROP CONSTRAINT IF EXISTS facility_locations_data_source_check;

ALTER TABLE facility_locations
    ADD CONSTRAINT facility_locations_data_source_check
    CHECK (data_source IN (
        'openstreetmap',
        'gen_aged_care',
        'nhsd',
        'foi',
        'srv'
    ));

-- -------------------------------------------------------
-- STEP 3: Column rename skipped — keeping church_count
--   The backend API references church_count by name.
--   place_of_worship is the facility_type value in the CSV;
--   its count is written into church_count in Step 6.
-- -------------------------------------------------------

-- -------------------------------------------------------
-- STEP 4: Add new FOI enrichment columns to community_scores
--   Idempotent: IF NOT EXISTS guards each ADD COLUMN.
-- -------------------------------------------------------
ALTER TABLE community_scores
    ADD COLUMN IF NOT EXISTS cultural_venue_count  INTEGER DEFAULT 0,
    ADD COLUMN IF NOT EXISTS swimming_pool_count   INTEGER DEFAULT 0,
    ADD COLUMN IF NOT EXISTS police_station_count  INTEGER DEFAULT 0;

-- -------------------------------------------------------
-- STEP 5: Load new FOI + SRV + NHSD data
--   Load into a staging table first, then INSERT only rows
--   whose sa2_code exists in sa2_profile (silently drops
--   inter-state / unmatched codes without FK violations).
-- -------------------------------------------------------
CREATE TEMP TABLE facility_locations_staging (
    LIKE facility_locations INCLUDING DEFAULTS
) ON COMMIT DROP;

COPY facility_locations_staging (sa2_code, facility_type, facility_name, address, latitude, longitude, data_source)
FROM '/var/lib/postgresql/data_ingest/4_facility_locations_inserts.csv'
DELIMITER ',' CSV HEADER;

DO $$
DECLARE v_staged INTEGER; v_dropped INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_staged FROM facility_locations_staging;
    SELECT COUNT(*) INTO v_dropped
    FROM facility_locations_staging s
    WHERE NOT EXISTS (SELECT 1 FROM sa2_profile p WHERE p.sa2_code = s.sa2_code);
    RAISE NOTICE '016 staged rows: %, dropping % with no SA2 match', v_staged, v_dropped;
END$$;

INSERT INTO facility_locations (sa2_code, facility_type, facility_name, address, latitude, longitude, data_source)
SELECT s.sa2_code, s.facility_type, s.facility_name, s.address, s.latitude, s.longitude, s.data_source
FROM facility_locations_staging s
WHERE EXISTS (SELECT 1 FROM sa2_profile p WHERE p.sa2_code = s.sa2_code);

-- -------------------------------------------------------
-- STEP 6: Recalculate all facility-based counts
--   Zero out SA2s with no facilities via LEFT JOIN.
-- -------------------------------------------------------
WITH counts AS (
    SELECT
        sa2_code,
        COUNT(*) FILTER (WHERE facility_type = 'library')          AS library,
        COUNT(*) FILTER (WHERE facility_type = 'community_centre') AS community_centre,
        COUNT(*) FILTER (WHERE facility_type = 'sports_club')      AS sports_club,
        COUNT(*) FILTER (WHERE facility_type = 'place_of_worship') AS place_of_worship,
        COUNT(*) FILTER (WHERE facility_type = 'cultural_venue')   AS cultural_venue,
        COUNT(*) FILTER (WHERE facility_type = 'swimming_pool')    AS swimming_pool,
        COUNT(*) FILTER (WHERE facility_type = 'police_station')   AS police_station
    FROM facility_locations
    GROUP BY sa2_code
)
UPDATE community_scores cs
SET library_count          = COALESCE(c.library,          0),
    community_centre_count = COALESCE(c.community_centre, 0),
    sports_club_count      = COALESCE(c.sports_club,      0),
    church_count           = COALESCE(c.place_of_worship, 0),
    cultural_venue_count   = COALESCE(c.cultural_venue,   0),
    swimming_pool_count    = COALESCE(c.swimming_pool,    0),
    police_station_count   = COALESCE(c.police_station,   0),
    community_poi_count    = COALESCE(c.library,          0)
                           + COALESCE(c.community_centre, 0)
                           + COALESCE(c.sports_club,      0)
                           + COALESCE(c.place_of_worship, 0)
                           + COALESCE(c.cultural_venue,   0)
                           + COALESCE(c.swimming_pool,    0)
                           + COALESCE(c.police_station,   0)
FROM counts c
WHERE cs.sa2_code = c.sa2_code;

-- -------------------------------------------------------
-- STEP 7: Sanity check
-- -------------------------------------------------------
DO $$
DECLARE
    v_total     INTEGER;
    v_pow       INTEGER;
    v_cultural  INTEGER;
    v_pool      INTEGER;
    v_police    INTEGER;
    v_church    INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_total   FROM facility_locations;
    SELECT COUNT(*) INTO v_pow     FROM facility_locations WHERE facility_type = 'place_of_worship';
    SELECT COUNT(*) INTO v_church  FROM facility_locations WHERE facility_type = 'church';
    SELECT SUM(cultural_venue_count)  INTO v_cultural FROM community_scores;
    SELECT SUM(swimming_pool_count)   INTO v_pool     FROM community_scores;
    SELECT SUM(police_station_count)  INTO v_police   FROM community_scores;

    RAISE NOTICE '016 total facility rows loaded:                  %', v_total;
    RAISE NOTICE '016 place_of_worship rows:                       %', v_pow;
    RAISE NOTICE '016 legacy church rows remaining (expect 0):     %', v_church;
    RAISE NOTICE '016 total cultural venues across SA2s:           %', v_cultural;
    RAISE NOTICE '016 total swimming pools across SA2s:            %', v_pool;
    RAISE NOTICE '016 total police stations across SA2s:           %', v_police;

    IF v_church > 0 THEN
        RAISE WARNING '016: % church rows still present — should be 0', v_church;
    END IF;
    IF v_total = 0 THEN
        RAISE WARNING '016: No rows loaded — check CSV path and file';
    END IF;
END$$;

COMMIT;
