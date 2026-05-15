-- ============================================================
-- 006_iteration2_yash_metro_baseline.sql
-- Iteration 2 — Yash (MDS), Poplytics TP-22
-- Greater Melbourne baseline metrics for Epic 2.3 Health Gap Finder.
-- Greater Melbourne SA4 codes are 201 to 209 (ASGS 2021).
-- Re-runs are safe - the table is truncated before insert.
-- ============================================================

CREATE TABLE IF NOT EXISTS metro_baseline_metrics (
    metric_key       VARCHAR(40) PRIMARY KEY,
    metric_label     VARCHAR(100) NOT NULL,
    metro_avg_value  NUMERIC(10,4) NOT NULL,
    unit             VARCHAR(40),
    calculated_at    TIMESTAMPTZ DEFAULT NOW()
);

TRUNCATE metro_baseline_metrics;

WITH metro_pop AS (
    SELECT COALESCE(SUM(population_65_plus), 0)::numeric AS pop65
    FROM sa2_profile
    WHERE LEFT(sa2_code, 3) IN ('201','202','203','204','205','206','207','208','209')
),
metro_facilities AS (
    SELECT f.facility_type, COUNT(*)::numeric AS cnt
    FROM facility_locations f
    JOIN sa2_profile p ON p.sa2_code = f.sa2_code
    WHERE LEFT(p.sa2_code, 3) IN ('201','202','203','204','205','206','207','208','209')
    GROUP BY f.facility_type
),
metro_aged_care AS (
    SELECT COALESCE(SUM(residential_places), 0)::numeric AS total_places
    FROM aged_care_metrics ac
    JOIN sa2_profile p ON p.sa2_code = ac.sa2_code
    WHERE LEFT(p.sa2_code, 3) IN ('201','202','203','204','205','206','207','208','209')
)
INSERT INTO metro_baseline_metrics (metric_key, metric_label, metro_avg_value, unit)
SELECT 'gp_per_1000_over_65',
       'GPs per 1,000 over-65s in Greater Melbourne',
       ROUND(COALESCE((SELECT cnt FROM metro_facilities WHERE facility_type='gp'),0)
             * 1000 / NULLIF((SELECT pop65 FROM metro_pop), 0), 4),
       'per_1000_pop_65'
UNION ALL
SELECT 'pharmacy_per_1000_over_65',
       'Pharmacies per 1,000 over-65s in Greater Melbourne',
       ROUND(COALESCE((SELECT cnt FROM metro_facilities WHERE facility_type='pharmacy'),0)
             * 1000 / NULLIF((SELECT pop65 FROM metro_pop), 0), 4),
       'per_1000_pop_65'
UNION ALL
SELECT 'hospital_per_1000_over_65',
       'Hospitals per 1,000 over-65s in Greater Melbourne',
       ROUND(COALESCE((SELECT cnt FROM metro_facilities WHERE facility_type='hospital'),0)
             * 1000 / NULLIF((SELECT pop65 FROM metro_pop), 0), 4),
       'per_1000_pop_65'
UNION ALL
SELECT 'aged_care_places_per_1000_over_65',
       'Residential aged care places per 1,000 over-65s in Greater Melbourne',
       ROUND(COALESCE((SELECT total_places FROM metro_aged_care),0)
             * 1000 / NULLIF((SELECT pop65 FROM metro_pop), 0), 4),
       'per_1000_pop_65';

COMMIT;

SELECT * FROM metro_baseline_metrics ORDER BY metric_key;