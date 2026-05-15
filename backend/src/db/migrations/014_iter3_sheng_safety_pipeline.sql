-- =====================================================================
-- 014_iter3_sheng_safety_pipeline.sql
-- Iteration 3 — Sheng (MDS), Poplytics TP-22
--
-- Epic 3.2: Crime data refresh and safety scoring pipeline.
--
-- Changes:
--   1. Adds safety_score column to safety_metrics table
--   2. Refreshes all rate columns with Year ending December 2025
--      CSA Victoria LGA-level data (Table 02, Recorded Offences)
--   3. Computes safety_score using weighted percentile formula
--   4. Adds Greater Melbourne baseline to metro_baseline_metrics
--
-- Safety score formula:
--   safety_score = 100 - (
--       0.50 * PERCENT_RANK(total_offences_per_100k)
--     + 0.20 * PERCENT_RANK(violent_crime_rate)
--     + 0.20 * PERCENT_RANK(family_violence_rate)
--     + 0.10 * PERCENT_RANK(property_crime_rate)
--   )
--   Higher score = safer. Consistent with CCS and WAS scoring direction.
--   Decision: safety_score stored in safety_metrics (LGA-level metric).
--   Whether safety_score is also required in community_scores is pending
--   confirmation from the clustering pipeline (migration 012).
--
-- LGA name mapping applied (CSA Victoria -> lga_dimension):
--   Bayside       -> Bayside (Vic.)
--   Kingston      -> Kingston (Vic.)
--   Latrobe       -> Latrobe (Vic.)
--   Merri-bek     -> Moreland
--   Colac-Otway   -> Colac Otway
--
-- Source: Crime Statistics Agency Victoria
--   https://www.crimestatistics.vic.gov.au/crime-statistics/latest-crime-data-by-area
--   File: Data_Tables_LGA_Recorded_Offences_Year_Ending_December_2025.xlsx
--   Table 02: Offences recorded and rate per 100,000 population
--   Period: Year ending December 2025
--
-- IDEMPOTENT: Yes — INSERT uses ON CONFLICT DO UPDATE; score UPDATE overwrites.
-- =====================================================================

BEGIN;

-- ── Step 1: Add safety_score column if not exists ─────────────────────────────
ALTER TABLE safety_metrics
ADD COLUMN IF NOT EXISTS safety_score NUMERIC(5,2);

-- ── Step 2: Refresh safety_metrics with December 2025 CSA data ───────────────
INSERT INTO safety_metrics (
    lga_code,
    total_offences_per_100k,
    violent_crime_rate,
    property_crime_rate,
    family_violence_rate,
    crime_data_period
)
VALUES
    ('20110', 4196.87, 967.93, 1784.62, 657.89, 'Year ending December 2025'),
    ('20260', 13390.77, 3061.23, 5694.92, 1795.70, 'Year ending December 2025'),
    ('20570', 11694.36, 1770.31, 6532.85, 1128.25, 'Year ending December 2025'),
    ('20660', 8646.52, 1362.98, 4697.48, 646.14, 'Year ending December 2025'),
    ('20740', 8620.16, 1714.56, 3681.79, 1202.45, 'Year ending December 2025'),
    ('20830', 8230.24, 1586.15, 3905.96, 1068.00, 'Year ending December 2025'),
    ('20910', 5194.50, 615.41, 3551.22, 417.13, 'Year ending December 2025'),
    ('21010', 10557.26, 1465.53, 4301.61, 1092.36, 'Year ending December 2025'),
    ('21110', 5549.27, 618.19, 4190.35, 419.37, 'Year ending December 2025'),
    ('21180', 9437.79, 1281.77, 5588.97, 891.16, 'Year ending December 2025'),
    ('21270', 4877.32, 662.77, 2855.02, 543.81, 'Year ending December 2025'),
    ('21370', 10244.46, 1821.70, 4970.42, 1188.29, 'Year ending December 2025'),
    ('21450', 7195.88, 1241.00, 4141.39, 862.08, 'Year ending December 2025'),
    ('21610', 7425.91, 1451.32, 4194.02, 1011.93, 'Year ending December 2025'),
    ('21670', 10449.93, 2168.31, 4032.03, 1501.13, 'Year ending December 2025'),
    ('21750', 8661.29, 1459.21, 3822.60, 1020.55, 'Year ending December 2025'),
    ('21830', 6278.40, 1374.79, 2679.88, 817.27, 'Year ending December 2025'),
    ('21890', 10706.18, 1100.78, 7515.09, 750.33, 'Year ending December 2025'),
    ('22110', 13055.14, 2875.47, 4507.11, 1987.31, 'Year ending December 2025'),
    ('22170', 11894.88, 1722.95, 6051.99, 1196.09, 'Year ending December 2025'),
    ('22250', 8284.29, 1703.04, 2848.03, 971.79, 'Year ending December 2025'),
    ('22310', 4737.23, 718.41, 3260.49, 484.47, 'Year ending December 2025'),
    ('22410', 12431.34, 2382.38, 5329.14, 1628.21, 'Year ending December 2025'),
    ('22490', 2988.00, 546.99, 1812.15, 349.78, 'Year ending December 2025'),
    ('22620', 9633.82, 1898.21, 4227.05, 1145.99, 'Year ending December 2025'),
    ('22670', 13138.97, 2054.59, 7428.87, 1384.14, 'Year ending December 2025'),
    ('22750', 8641.13, 1312.02, 4524.99, 871.41, 'Year ending December 2025'),
    ('22830', 14953.35, 2276.96, 6371.51, 1570.90, 'Year ending December 2025'),
    ('22910', 4750.19, 713.12, 3312.17, 394.87, 'Year ending December 2025'),
    ('22980', 6724.39, 1557.42, 2436.90, 604.65, 'Year ending December 2025'),
    ('23110', 8123.37, 978.52, 5310.64, 629.64, 'Year ending December 2025'),
    ('23190', 12946.82, 3116.83, 4433.04, 2025.69, 'Year ending December 2025'),
    ('23270', 8364.68, 1466.61, 4805.56, 1042.33, 'Year ending December 2025'),
    ('23350', 3341.09, 597.82, 1787.87, 340.81, 'Year ending December 2025'),
    ('23430', 7320.50, 954.85, 4521.52, 675.90, 'Year ending December 2025'),
    ('23670', 6423.90, 868.14, 3955.42, 557.83, 'Year ending December 2025'),
    ('23810', 17839.89, 3099.20, 8498.24, 2074.52, 'Year ending December 2025'),
    ('23940', 6652.32, 1170.91, 3615.67, 707.69, 'Year ending December 2025'),
    ('24130', 4801.25, 760.50, 2571.05, 557.09, 'Year ending December 2025'),
    ('24210', 3806.91, 491.97, 2725.03, 337.52, 'Year ending December 2025'),
    ('24250', 3673.48, 756.57, 1777.49, 510.46, 'Year ending December 2025'),
    ('24330', 13077.02, 1500.21, 9131.36, 1007.14, 'Year ending December 2025'),
    ('24410', 7515.75, 1185.52, 3986.66, 793.67, 'Year ending December 2025'),
    ('24600', 23997.77, 3593.88, 15205.01, 2205.26, 'Year ending December 2025'),
    ('24650', 7219.40, 1216.30, 4131.31, 828.57, 'Year ending December 2025'),
    ('25250', 7770.66, 1045.02, 5216.63, 734.64, 'Year ending December 2025'),
    ('24780', 14115.89, 2446.98, 6472.95, 1687.69, 'Year ending December 2025'),
    ('24850', 9406.06, 1820.31, 4125.14, 1194.47, 'Year ending December 2025'),
    ('24900', 8887.17, 1689.56, 3414.66, 1182.37, 'Year ending December 2025'),
    ('24970', 7127.24, 761.27, 5170.22, 499.17, 'Year ending December 2025'),
    ('25060', 7876.17, 911.22, 5275.18, 607.74, 'Year ending December 2025'),
    ('25150', 8612.69, 1642.85, 4289.13, 1143.60, 'Year ending December 2025'),
    ('25340', 7088.90, 1012.70, 4021.73, 694.12, 'Year ending December 2025'),
    ('25430', 6929.79, 1730.07, 3046.64, 660.66, 'Year ending December 2025'),
    ('25490', 4075.44, 927.51, 1686.39, 629.59, 'Year ending December 2025'),
    ('25620', 5638.57, 1019.40, 2484.79, 700.84, 'Year ending December 2025'),
    ('25710', 3681.48, 535.09, 2307.77, 369.24, 'Year ending December 2025'),
    ('25810', 13475.10, 2994.47, 5878.34, 1990.64, 'Year ending December 2025'),
    ('25900', 13836.14, 1803.50, 9553.59, 1258.70, 'Year ending December 2025'),
    ('25990', 6588.51, 1120.92, 3748.85, 809.55, 'Year ending December 2025'),
    ('26080', 2114.21, 169.14, 1268.52, 84.57, 'Year ending December 2025'),
    ('26170', 8420.51, 1906.05, 3936.82, 905.05, 'Year ending December 2025'),
    ('26260', 7661.92, 1838.38, 2975.27, 1173.18, 'Year ending December 2025'),
    ('26350', 12011.38, 1326.88, 8617.37, 916.41, 'Year ending December 2025'),
    ('26430', 5673.71, 817.76, 2841.07, 531.12, 'Year ending December 2025'),
    ('26490', 3149.36, 614.09, 1807.74, 438.99, 'Year ending December 2025'),
    ('26610', 11053.71, 2223.12, 4479.56, 1666.15, 'Year ending December 2025'),
    ('26670', 3358.85, 847.71, 1439.51, 511.82, 'Year ending December 2025'),
    ('26700', 9519.48, 1654.70, 3830.21, 1048.20, 'Year ending December 2025'),
    ('26730', 10059.13, 1999.74, 3947.29, 1241.60, 'Year ending December 2025'),
    ('26810', 12111.14, 2558.69, 5147.23, 1658.89, 'Year ending December 2025'),
    ('26890', 4681.20, 780.20, 2340.60, 520.13, 'Year ending December 2025'),
    ('26980', 6384.16, 774.03, 4572.51, 542.79, 'Year ending December 2025'),
    ('27070', 7048.42, 1032.07, 4371.42, 743.66, 'Year ending December 2025'),
    ('27170', 9336.27, 1546.92, 4702.10, 1049.54, 'Year ending December 2025'),
    ('27260', 7001.15, 1050.03, 4577.52, 687.80, 'Year ending December 2025'),
    ('27350', 15435.61, 1887.96, 10705.93, 1285.73, 'Year ending December 2025'),
    ('27450', 5163.58, 1013.82, 2700.83, 692.46, 'Year ending December 2025'),
    ('27630', 8068.64, 2005.22, 2864.61, 1257.24, 'Year ending December 2025')
ON CONFLICT (lga_code) DO UPDATE SET
    total_offences_per_100k = EXCLUDED.total_offences_per_100k,
    violent_crime_rate      = EXCLUDED.violent_crime_rate,
    property_crime_rate     = EXCLUDED.property_crime_rate,
    family_violence_rate    = EXCLUDED.family_violence_rate,
    crime_data_period       = EXCLUDED.crime_data_period;

-- ── Step 3: Compute safety_score using PERCENT_RANK ───────────────────────────
WITH ranked AS (
    SELECT
        lga_code,
        PERCENT_RANK() OVER (ORDER BY total_offences_per_100k) * 100 AS pct_total,
        PERCENT_RANK() OVER (ORDER BY violent_crime_rate)      * 100 AS pct_violent,
        PERCENT_RANK() OVER (ORDER BY family_violence_rate)    * 100 AS pct_fv,
        PERCENT_RANK() OVER (ORDER BY property_crime_rate)     * 100 AS pct_property
    FROM safety_metrics
    WHERE crime_data_period = 'Year ending December 2025'
)
UPDATE safety_metrics sm
SET safety_score = ROUND(
    CAST(
        100 - (
            0.50 * r.pct_total +
            0.20 * r.pct_violent +
            0.20 * r.pct_fv +
            0.10 * r.pct_property
        ) AS NUMERIC
    ), 2
)
FROM ranked r
WHERE sm.lga_code = r.lga_code;

-- ── Step 4: Greater Melbourne baseline ───────────────────────────────────────
-- 31 LGAs classified as Greater Capital City Statistical Area for Melbourne
-- Population-weighted average total offences per 100k
-- LGA codes sourced from ABS GCCSA definition for Melbourne
INSERT INTO metro_baseline_metrics (
    metric_key,
    metric_label,
    metro_avg_value,
    unit
)
SELECT
    'safety_total_offences',
    'Greater Melbourne average total offences per 100,000',
    ROUND(
        SUM(sm.total_offences_per_100k * c.pop_weight) /
        NULLIF(SUM(c.pop_weight), 0)
    , 2),
    'per_100k_pop'
FROM safety_metrics sm
JOIN (
    SELECT lga_code, SUM(population_ratio) AS pop_weight
    FROM correspondence_sa2_lga
    GROUP BY lga_code
) c ON c.lga_code = sm.lga_code
JOIN lga_dimension ld ON ld.lga_code = sm.lga_code
WHERE ld.lga_name IN (
    'Banyule', 'Bayside (Vic.)', 'Boroondara', 'Brimbank',
    'Cardinia', 'Casey', 'Darebin', 'Frankston',
    'Glen Eira', 'Greater Dandenong', 'Hobsons Bay', 'Hume',
    'Kingston (Vic.)', 'Knox', 'Manningham', 'Maribyrnong',
    'Maroondah', 'Melbourne', 'Melton', 'Monash',
    'Moonee Valley', 'Moreland', 'Mornington Peninsula',
    'Nillumbik', 'Port Phillip', 'Stonnington', 'Whitehorse',
    'Whittlesea', 'Wyndham', 'Yarra', 'Yarra Ranges'
)
ON CONFLICT (metric_key) DO UPDATE SET
    metro_avg_value = EXCLUDED.metro_avg_value,
    calculated_at   = NOW();

-- ── Verify ────────────────────────────────────────────────────────────────────
SELECT MIN(safety_score) AS min_score,
       ROUND(AVG(safety_score)::NUMERIC, 2) AS avg_score,
       MAX(safety_score) AS max_score,
       COUNT(*) AS total_lgas
FROM safety_metrics
WHERE crime_data_period = 'Year ending December 2025';

SELECT * FROM metro_baseline_metrics
WHERE metric_key = 'safety_total_offences';

COMMIT;