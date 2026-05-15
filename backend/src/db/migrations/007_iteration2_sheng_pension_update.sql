-- ============================================================
-- 007_iteration2_sheng_pension_update.sql
-- Iteration 2 — Sheng (MDS), Poplytics TP-22
--
-- Carry-over fix from Iter 1: the affordability_metrics table was
-- seeded with the 2021 single Age Pension rate ($483.75/week). This
-- migration updates it to the current rate and re-derives the
-- rent_to_pension_ratio for every SA2 with rent data.
--
-- Adds a pension_rate_config table so future rate updates can be
-- done by inserting a row instead of editing this file.
--
-- Source: https://www.servicesaustralia.gov.au/how-much-age-pension-you-can-get
-- Confirmed rate: $550.15 per week (single, max basic rate, $1,100.30 fortnightly / 2).
-- Reviewed April 2026. Update both the table row AND the inline number below if the
-- rate has changed since.
-- ============================================================

-- 1. Create the rate config table.
CREATE TABLE IF NOT EXISTS pension_rate_config (
    id              SERIAL PRIMARY KEY,
    effective_from  DATE          NOT NULL,
    household_type  VARCHAR(20)   NOT NULL,
    weekly_amount   NUMERIC(7,2)  NOT NULL,
    source_url      TEXT,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (effective_from, household_type)
);

-- 2. Seed the current single rate (used by Epic 2.2 as the default
--    income). Couple rates can be added later when the calculator
--    grows a household-type selector.
INSERT INTO pension_rate_config (effective_from, household_type, weekly_amount, source_url)
VALUES
    ('2026-04-27', 'single', 550.15,
        'https://www.servicesaustralia.gov.au/how-much-age-pension-you-can-get')
ON CONFLICT (effective_from, household_type)
DO UPDATE SET
    weekly_amount = EXCLUDED.weekly_amount,
    source_url    = EXCLUDED.source_url;

-- 3. Refresh affordability_metrics using the current single rate.
--    Hard-coding the value here keeps the recompute deterministic; the
--    config table is for the API layer to read at request time.
UPDATE affordability_metrics
SET age_pension_weekly = 550.15;

UPDATE affordability_metrics
SET rent_to_pension_ratio = ROUND((median_weekly_rent / 550.15) * 100, 2)
WHERE median_weekly_rent IS NOT NULL AND median_weekly_rent > 0;

UPDATE affordability_metrics
SET rent_to_pension_ratio = 0.0
WHERE median_weekly_rent IS NULL OR median_weekly_rent = 0;

COMMIT;