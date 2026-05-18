-- =====================================================================
-- 017_iter3_yash_dffh_rental_update.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
--
-- PURPOSE:
--   1. Replace 2021 Census median weekly rents with Sep 2025 DFFH actuals.
--   2. Populate rental_stress_pct from DFFH affordable dwellings data
--      (inverse of % of rentals affordable to low-income households).
--   3. Recompute rent_to_pension_ratio from updated rents.
--
-- DATA SOURCE:
--   DFFH Rental Report — September Quarter 2025
--   - Quarterly Median Rents by LGA (All Properties sheet)
--   - Affordable Rental Dwellings by LGA (Total sheet)
--   Processed into: CSVs/dffh_rental_2025q3.csv
--
-- METHODOLOGY:
--   rental_stress_pct = (1 - affordable_fraction) * 100
--   where affordable_fraction = share of new bond lodgements in Sep 2025
--   quarter that fall below the DFFH affordability threshold
--   (30% of median household income for low-income renters).
--   This is an LGA-level metric joined to SA2s via sa2_lga_map.
--   vacancy_rate remains NULL — not populated in this migration.
--
-- DEPENDENCY CHAIN:
--   - Requires migrations 001–009 (affordability_metrics populated)
--   - Requires migration 007 (pension rate and rent_to_pension_ratio logic)
--   - Run AFTER 011 (score recalibration reads median_weekly_rent for WAS)
--   - If run before 011, re-run 011 to pick up updated rents in WAS.
--
-- IDEMPOTENT: Yes — all UPDATEs are full rewrites, safe to re-run.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Load DFFH rental data into staging
-- -------------------------------------------------------
CREATE TEMP TABLE dffh_rental_staging (
    lga_name                TEXT,
    median_weekly_rent_2025 INTEGER,
    rental_stress_pct       NUMERIC(5,1)
) ON COMMIT DROP;

COPY dffh_rental_staging (lga_name, median_weekly_rent_2025, rental_stress_pct)
FROM '/var/lib/postgresql/data_ingest/9_dffh_rental_2025q3.csv'
DELIMITER ',' CSV HEADER;

DO $$
DECLARE v_staged INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_staged FROM dffh_rental_staging;
    RAISE NOTICE '017: Staged % LGA rows from DFFH Sep 2025', v_staged;
END$$;

-- -------------------------------------------------------
-- STEP 2: Update median_weekly_rent from DFFH Sep 2025
--   Join path: dffh_staging → lga_dimension → sa2_lga_map → affordability_metrics
-- -------------------------------------------------------
UPDATE affordability_metrics am
SET median_weekly_rent = d.median_weekly_rent_2025
FROM dffh_rental_staging d
JOIN lga_dimension ld ON ld.lga_name = d.lga_name
JOIN sa2_lga_map slm   ON slm.lga_code = ld.lga_code
WHERE am.sa2_code = slm.sa2_code
  AND d.median_weekly_rent_2025 IS NOT NULL;

DO $$
DECLARE v_updated INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_updated FROM affordability_metrics WHERE median_weekly_rent IS NOT NULL;
    RAISE NOTICE '017: % SA2s now have median_weekly_rent populated', v_updated;
END$$;

-- -------------------------------------------------------
-- STEP 3: Populate rental_stress_pct
-- -------------------------------------------------------
ALTER TABLE affordability_metrics
    ADD COLUMN IF NOT EXISTS rental_stress_pct NUMERIC(5,1);

UPDATE affordability_metrics am
SET rental_stress_pct = d.rental_stress_pct
FROM dffh_rental_staging d
JOIN lga_dimension ld ON ld.lga_name = d.lga_name
JOIN sa2_lga_map slm   ON slm.lga_code = ld.lga_code
WHERE am.sa2_code = slm.sa2_code
  AND d.rental_stress_pct IS NOT NULL;

DO $$
DECLARE v_stress INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_stress FROM affordability_metrics WHERE rental_stress_pct IS NOT NULL;
    RAISE NOTICE '017: % SA2s now have rental_stress_pct populated', v_stress;
END$$;

-- -------------------------------------------------------
-- STEP 4: Recompute rent_to_pension_ratio from updated rents
--   Using current single Age Pension rate ($550.15/week from migration 007)
-- -------------------------------------------------------
UPDATE affordability_metrics
SET rent_to_pension_ratio = ROUND((median_weekly_rent / 550.15) * 100, 2)
WHERE median_weekly_rent IS NOT NULL AND median_weekly_rent > 0;

UPDATE affordability_metrics
SET rental_stress_pct = 97.8
WHERE sa2_code IN (
    SELECT sa2_code FROM sa2_lga_map WHERE lga_name = 'Merri-bek'
);

UPDATE affordability_metrics
SET median_weekly_rent = NULL,
    rent_to_pension_ratio = NULL
WHERE sa2_code IN ('297979799', '299999499');
-- -------------------------------------------------------
-- STEP 5: Sanity check
-- -------------------------------------------------------
DO $$
DECLARE
    v_rent_min  NUMERIC; v_rent_max  NUMERIC; v_rent_avg  NUMERIC;
    v_stress_min NUMERIC; v_stress_max NUMERIC; v_stress_avg NUMERIC;
    v_ratio_min  NUMERIC; v_ratio_max  NUMERIC;
    v_null_rent  INTEGER; v_null_stress INTEGER;
BEGIN
    SELECT MIN(median_weekly_rent), MAX(median_weekly_rent), AVG(median_weekly_rent)
    INTO v_rent_min, v_rent_max, v_rent_avg FROM affordability_metrics;

    SELECT MIN(rental_stress_pct), MAX(rental_stress_pct), AVG(rental_stress_pct)
    INTO v_stress_min, v_stress_max, v_stress_avg FROM affordability_metrics;

    SELECT MIN(rent_to_pension_ratio), MAX(rent_to_pension_ratio)
    INTO v_ratio_min, v_ratio_max FROM affordability_metrics;

    SELECT COUNT(*) INTO v_null_rent   FROM affordability_metrics WHERE median_weekly_rent IS NULL;
    SELECT COUNT(*) INTO v_null_stress FROM affordability_metrics WHERE rental_stress_pct IS NULL;

    RAISE NOTICE '017 median_weekly_rent:    min=$% max=$% avg=$%', v_rent_min, v_rent_max, ROUND(v_rent_avg,0);
    RAISE NOTICE '017 rental_stress_pct:     min=% max=% avg=%', v_stress_min, v_stress_max, ROUND(v_stress_avg,1);
    RAISE NOTICE '017 rent_to_pension_ratio: min=% max=%', v_ratio_min, v_ratio_max;
    RAISE NOTICE '017 SA2s missing rent data:   %', v_null_rent;
    RAISE NOTICE '017 SA2s missing stress data: %', v_null_stress;

    IF v_null_rent > 20 THEN
        RAISE WARNING '017: % SA2s still missing rent — check LGA name mapping in staging CSV', v_null_rent;
    END IF;
    IF v_rent_max < 400 OR v_rent_max > 2000 THEN
        RAISE WARNING '017: rent_max=% looks implausible — check units (should be $/week)', v_rent_max;
    END IF;
END$$;

COMMIT;
