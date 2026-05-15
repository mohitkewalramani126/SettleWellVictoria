-- =====================================================================
-- 018_iter3_yash_historical_population.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
-- Load historical population age bands, remoteness area, median age,
-- and SEIFA deciles into sa2_profile.
--
-- PURPOSE:
--   Extends sa2_profile with fields required for Mohit's health service
--   demand forecasting model (Task 4). Adds:
--     - 65+ age band breakdowns for 2011, 2016, 2021
--     - Remoteness area classification (2021 ASGS Ed3)
--     - Median age 2021
--     - SEIFA IRSD/IRSAD deciles (2021)
--
-- PREREQUISITE:
--   Run 020_prepare_population_data.py first to generate:
--     population_historical_staging.csv
--
-- SA2 BOUNDARY NOTE:
--   2021 ASGS introduced new SA2s (codes with suffix >=481) that did
--   not exist in 2016 or 2011 boundaries. Coverage breakdown:
--     - 356 SA2s: 2011 + 2016 + 2021 data (full 3-point trend model)
--     -  52 SA2s: 2016 + 2021 data only (2-point trend model)
--     - 114 SA2s: 2021 data only (new boundaries, single-point only)
--   NULLs in historical columns indicate boundary change cases, not
--   missing data errors.
--
-- IDEMPOTENT: Uses ADD COLUMN IF NOT EXISTS; safe to re-run.
-- =====================================================================

-- -------------------------------------------------------
-- PRE-FLIGHT: Kill idle-in-transaction sessions before
-- ALTER TABLE acquires its exclusive lock.
-- -------------------------------------------------------
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE pid <> pg_backend_pid()
  AND state IN ('idle in transaction', 'idle in transaction (aborted)');

SET lock_timeout = '10s';

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Add new columns to sa2_profile
-- -------------------------------------------------------

-- 2021 age band breakdown (65plus already exists as population_65_plus)
ALTER TABLE sa2_profile
    ADD COLUMN IF NOT EXISTS pop_65_74_2021   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_75_84_2021   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_85plus_2021  INTEGER;

-- 2016 historical age bands
ALTER TABLE sa2_profile
    ADD COLUMN IF NOT EXISTS pop_65plus_2016  INTEGER,
    ADD COLUMN IF NOT EXISTS pop_65_74_2016   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_75_84_2016   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_85plus_2016  INTEGER;

-- 2011 historical age bands
ALTER TABLE sa2_profile
    ADD COLUMN IF NOT EXISTS pop_65plus_2011  INTEGER,
    ADD COLUMN IF NOT EXISTS pop_65_74_2011   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_75_84_2011   INTEGER,
    ADD COLUMN IF NOT EXISTS pop_85plus_2011  INTEGER;

-- Other demographic fields
ALTER TABLE sa2_profile
    ADD COLUMN IF NOT EXISTS median_age_2021   NUMERIC(4,1),
    ADD COLUMN IF NOT EXISTS remoteness_area   VARCHAR(60),
    ADD COLUMN IF NOT EXISTS seifa_irsd_decile  SMALLINT,
    ADD COLUMN IF NOT EXISTS seifa_irsad_decile SMALLINT;

-- -------------------------------------------------------
-- STEP 2: Create staging table and load CSV
-- -------------------------------------------------------
DROP TABLE IF EXISTS staging_population_historical;

CREATE TABLE staging_population_historical (
    sa2_code               CHAR(9)      NOT NULL,
    pop_65plus_2011        INTEGER,
    pop_65_74_2011         INTEGER,
    pop_75_84_2011         INTEGER,
    pop_85plus_2011        INTEGER,
    pop_65plus_2016        INTEGER,
    pop_65_74_2016         INTEGER,
    pop_75_84_2016         INTEGER,
    pop_85plus_2016        INTEGER,
    pop_65_74_2021         INTEGER,
    pop_75_84_2021         INTEGER,
    pop_85plus_2021        INTEGER,
    pop_65plus_2021_check  INTEGER,
    median_age_2021        NUMERIC(4,1),
    remoteness_area        VARCHAR(60),
    seifa_irsd_score       NUMERIC(10,4),
    seifa_irsd_decile      SMALLINT,
    seifa_irsad_score      NUMERIC(10,4),
    seifa_irsad_decile     SMALLINT
);

COPY staging_population_historical (
    sa2_code,
    pop_65plus_2011, pop_65_74_2011, pop_75_84_2011, pop_85plus_2011,
    pop_65plus_2016, pop_65_74_2016, pop_75_84_2016, pop_85plus_2016,
    pop_65_74_2021,  pop_75_84_2021,  pop_85plus_2021,
    pop_65plus_2021_check,
    median_age_2021,
    remoteness_area,
    seifa_irsd_score,  seifa_irsd_decile,
    seifa_irsad_score, seifa_irsad_decile
)
FROM '/var/lib/postgresql/data_ingest/population_historical_staging.csv'
DELIMITER ','
CSV HEADER
NULL '';

-- -------------------------------------------------------
-- STEP 3: Apply to sa2_profile
-- -------------------------------------------------------
UPDATE sa2_profile sp
SET
    pop_65_74_2021    = s.pop_65_74_2021,
    pop_75_84_2021    = s.pop_75_84_2021,
    pop_85plus_2021   = s.pop_85plus_2021,
    pop_65plus_2016   = s.pop_65plus_2016,
    pop_65_74_2016    = s.pop_65_74_2016,
    pop_75_84_2016    = s.pop_75_84_2016,
    pop_85plus_2016   = s.pop_85plus_2016,
    pop_65plus_2011   = s.pop_65plus_2011,
    pop_65_74_2011    = s.pop_65_74_2011,
    pop_75_84_2011    = s.pop_75_84_2011,
    pop_85plus_2011   = s.pop_85plus_2011,
    median_age_2021   = s.median_age_2021,
    remoteness_area   = s.remoteness_area,
    seifa_irsd_decile  = s.seifa_irsd_decile,
    seifa_irsad_decile = s.seifa_irsad_decile
FROM staging_population_historical s
WHERE sp.sa2_code = s.sa2_code;

-- Also update seifa_irsad_score in sa2_profile if the column exists
-- (seifa_irsd is already populated from migration 001; this adds irsad score
--  and refreshes irsd score from the same source for consistency)
UPDATE sa2_profile sp
SET seifa_irsad = s.seifa_irsad_score
FROM staging_population_historical s
WHERE sp.sa2_code = s.sa2_code
  AND s.seifa_irsad_score IS NOT NULL;

COMMIT;
