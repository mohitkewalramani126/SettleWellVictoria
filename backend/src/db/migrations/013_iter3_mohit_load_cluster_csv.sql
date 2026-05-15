-- =====================================================================
-- 013_iter3_mohit_load_cluster_csv.sql
-- Iteration 3 — Mohit (MAI), Poplytics TP-22
--
-- PURPOSE:
--   Loads k-means cluster assignments from the pipeline CSV output into
--   staging_cluster_assignments, applies them to community_scores, and
--   flags French Island as the one SA2 with no resolvable safety data.
--
-- PREREQUISITE:
--   Migration 012 must be applied first.
--
-- INPUT FILE:
--   14_cluster_assignments.csv (from Area_Clustering_Model_Final.ipynb)
--   Columns: sa2_code, cluster_id, cluster_label
--   521 rows — non-geographic SA2 codes already excluded by pipeline.
--
-- IDEMPOTENT: Yes — COPY overwrites staging; UPDATEs overwrite community_scores.
-- =====================================================================

BEGIN;

-- -------------------------------------------------------
-- STEP 1: Load CSV into staging table
-- -------------------------------------------------------
COPY staging_cluster_assignments (sa2_code, cluster_id, cluster_label)
FROM '/var/lib/postgresql/data_ingest/14_cluster_assignments.csv'
DELIMITER ','
CSV HEADER;

-- -------------------------------------------------------
-- STEP 2: Apply assignments to community_scores
-- -------------------------------------------------------
UPDATE community_scores cs
SET cluster_id    = sca.cluster_id,
    cluster_label = sca.cluster_label
FROM staging_cluster_assignments sca
WHERE cs.sa2_code = sca.sa2_code;

-- -------------------------------------------------------
-- STEP 3: Refresh cluster_profiles sa2_count from actuals
-- -------------------------------------------------------
UPDATE cluster_profiles cp
SET sa2_count = sub.cnt
FROM (
    SELECT cluster_id, COUNT(*) AS cnt
    FROM community_scores
    WHERE cluster_id IS NOT NULL
    GROUP BY cluster_id
) sub
WHERE cp.cluster_id = sub.cluster_id;

-- -------------------------------------------------------
-- STEP 4: Flag French Island — only SA2 with no safety data
-- -------------------------------------------------------
UPDATE community_scores
SET safety_data_imputed = TRUE
WHERE sa2_code = '205031088';

-- -------------------------------------------------------
-- STEP 5: Verification
-- -------------------------------------------------------

-- Cluster distribution (should be 129/100/105/146/41)
SELECT
    cp.cluster_id,
    cp.cluster_label,
    cp.sa2_count
FROM cluster_profiles cp
ORDER BY cp.cluster_id;

-- Total assigned (should be 521)
SELECT COUNT(*) AS total_assigned
FROM community_scores
WHERE cluster_id IS NOT NULL;

-- Safety flag check (should be 1 row — French Island only)
SELECT cs.sa2_code, sp.sa2_name, cs.safety_data_imputed
FROM community_scores cs
JOIN sa2_profile sp ON sp.sa2_code = cs.sa2_code
WHERE cs.safety_data_imputed = TRUE;

COMMIT;
