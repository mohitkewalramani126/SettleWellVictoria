-- =====================================================================
-- 012_iter3_mohit_cluster_assignments.sql
-- Iteration 3 — Mohit (MAI), Poplytics TP-22
--
-- PURPOSE:
--   Persist k-means cluster assignments (k=5) from the Python
--   clustering pipeline to the database. Creates:
--     1. cluster_profiles table — mean feature values per cluster
--        (used by Anmol's API for the cluster detail endpoint)
--     2. cluster_id and cluster_label columns on community_scores
--        (read by Yash's view_sa2_comparison via migration 015)
--     3. staging_cluster_assignments table for CSV load (012b)
--
-- CLUSTER LABELS (k=5, final from Area_Clustering_Model_Final.ipynb):
--   Cluster 1: "Regional towns with lower rents and higher support needs"
--   Cluster 2: "Outer and peri-urban areas with limited service access"
--   Cluster 3: "Disadvantaged service hubs with higher safety concerns"
--   Cluster 4: "Higher-amenity areas with strong community and housing pressure"
--   Cluster 5: "Inner-city access zones with severe rent and safety pressure"
--
-- DEPENDENCY CHAIN:
--   - Requires migration 011 (recalibrated CCS/WAS as clustering features)
--   - Must run BEFORE 012b (which loads the CSV assignments)
--   - Must run BEFORE migration 015 (comparison view reads cluster cols)
--   - Anmol's /api/area/:sa2_code reads cluster_id, cluster_label
--   - Leticia's cluster map layer reads cluster_id for choropleth
--
-- IDEMPOTENT: Uses DROP IF EXISTS + CREATE for tables.
--             community_scores columns use ADD IF NOT EXISTS.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Drop and recreate staging and profile tables
--   Dropping staging first avoids FK violation on cluster_profiles.
--   CASCADE on cluster_profiles drops any dependent objects.
-- -------------------------------------------------------
DROP TABLE IF EXISTS staging_cluster_assignments;
DROP TABLE IF EXISTS cluster_profiles CASCADE;

-- -------------------------------------------------------
-- STEP 2: Create cluster_profiles reference table
-- -------------------------------------------------------
CREATE TABLE cluster_profiles (
    cluster_id              INTEGER      PRIMARY KEY,
    cluster_label           VARCHAR(100) NOT NULL,
    cluster_description     TEXT         NOT NULL,
    mean_ccs                NUMERIC(5,2),
    mean_was                NUMERIC(5,2),
    mean_transport_score    NUMERIC(5,2),
    mean_seifa_irsd         NUMERIC(7,2),
    mean_median_weekly_rent NUMERIC(8,2),
    mean_rent_to_pension    NUMERIC(5,2),
    mean_aged_care_per_1000 NUMERIC(7,2),
    mean_total_offences     NUMERIC(8,2),
    mean_volunteering_rate  NUMERIC(5,2),
    mean_lone_household_pct NUMERIC(5,2),
    mean_safety_score       NUMERIC(5,2),
    sa2_count               INTEGER,
    created_at              TIMESTAMPTZ  DEFAULT NOW()
);

-- -------------------------------------------------------
-- STEP 3: Seed cluster profiles
--   Exact values from Area_Clustering_Model_Final.ipynb
--   cluster_profiles_summary.csv (521 SA2s, non-geographic excluded).
-- -------------------------------------------------------
INSERT INTO cluster_profiles (
    cluster_id, cluster_label, cluster_description,
    mean_ccs, mean_was, mean_transport_score,
    mean_seifa_irsd, mean_median_weekly_rent, mean_rent_to_pension,
    mean_aged_care_per_1000, mean_total_offences,
    mean_volunteering_rate, mean_lone_household_pct, mean_safety_score,
    sa2_count
)
VALUES
    (1,
     'Regional towns with lower rents and higher support needs',
     'These areas are mainly regional towns and surrounding communities with comparatively lower rents and lower transport access. They may have higher support needs, so access to health, aged-care services, and transport should be considered carefully.',
     46.91, 13.75, 4.18,
     859.04, 445.07, 80.90,
     43.30, 9901.86,
     15.98, 30.15, 36.22,
     129),

    (2,
     'Outer and peri-urban areas with limited service access',
     'These areas are often outer suburban, peri-urban, or semi-rural communities with limited service and transport access. They may suit people seeking quieter areas, but daily access to services can be more difficult.',
     30.54, 7.67, 9.42,
     1335.60, 525.34, 95.49,
     9.82, 7745.17,
     7.33, 16.57, 52.15,
     100),

    (3,
     'Disadvantaged service hubs with higher safety concerns',
     'These areas include established regional and suburban service hubs, but they show higher socioeconomic disadvantage and weaker safety outcomes compared with other clusters. They may still offer some local infrastructure and transport access, but older residents should consider affordability, safety, and service reliability together.',
     33.20, 17.82, 27.85,
     713.88, 518.20, 94.19,
     77.57, 9044.62,
     7.48, 24.83, 43.36,
     105),

    (4,
     'Higher-amenity areas with strong community and housing pressure',
     'These areas generally show stronger community conditions, higher incomes, and better amenity access. They include connected suburbs and lifestyle towns, but housing costs and rental pressure can be relatively high.',
     46.52, 16.69, 34.98,
     1817.97, 606.12, 110.17,
     52.34, 6213.30,
     13.13, 23.53, 71.29,
     146),

    (5,
     'Inner-city access zones with severe rent and safety pressure',
     'These are inner-city areas with excellent public transport and strong service access. However, they also show severe rental pressure and the weakest safety profile in the clustering output, including the highest recorded offence rates. These areas may suit residents who prioritise access and convenience, but affordability and safety should be reviewed carefully.',
     48.38, 30.48, 86.16,
     1667.46, 644.02, 117.06,
     46.62, 18013.02,
     13.75, 40.53, 9.93,
     41);

-- -------------------------------------------------------
-- STEP 4: Add cluster columns to community_scores
--   Uses IF NOT EXISTS so safe to run if columns already exist.
--   Resets existing values to NULL so 012b loads clean.
-- -------------------------------------------------------
ALTER TABLE community_scores
    ADD COLUMN IF NOT EXISTS cluster_id    INTEGER REFERENCES cluster_profiles(cluster_id),
    ADD COLUMN IF NOT EXISTS cluster_label VARCHAR(100),
    ADD COLUMN IF NOT EXISTS safety_data_imputed BOOLEAN DEFAULT FALSE;

-- Reset cluster columns so 012b applies fresh from the CSV
UPDATE community_scores SET cluster_id = NULL, cluster_label = NULL;

-- -------------------------------------------------------
-- STEP 5: Create staging table for CSV load (used by 012b)
-- -------------------------------------------------------
CREATE TABLE staging_cluster_assignments (
    sa2_code        CHAR(9)      PRIMARY KEY,
    cluster_id      INTEGER      NOT NULL REFERENCES cluster_profiles(cluster_id),
    cluster_label   VARCHAR(100) NOT NULL,
    pipeline_run_at TIMESTAMPTZ  DEFAULT NOW()
);

-- -------------------------------------------------------
-- STEP 6: Sanity check — cluster_profiles seeded correctly
-- -------------------------------------------------------
SELECT cluster_id, cluster_label, sa2_count
FROM cluster_profiles
ORDER BY cluster_id;

COMMIT;
