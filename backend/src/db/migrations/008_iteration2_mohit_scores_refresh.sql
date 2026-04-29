-- 1. Make sure every SA2 has a community_scores row.
INSERT INTO community_scores (sa2_code)
SELECT sa2_code FROM sa2_profile
ON CONFLICT (sa2_code) DO NOTHING;

-- 2. Refresh the percentile columns from sa2_profile.
UPDATE community_scores cs
SET volunteering_rate_percentile = sub.pct
FROM (
    SELECT sa2_code,
           ROUND((100 * PERCENT_RANK() OVER (
               ORDER BY volunteering_rate NULLS FIRST))::numeric, 2) AS pct
    FROM sa2_profile
) sub
WHERE cs.sa2_code = sub.sa2_code;

UPDATE community_scores cs
SET lone_household_percentile = sub.pct
FROM (
    SELECT sa2_code,
           ROUND((100 * PERCENT_RANK() OVER (
               ORDER BY lone_person_household_pct NULLS FIRST))::numeric, 2) AS pct
    FROM sa2_profile
) sub
WHERE cs.sa2_code = sub.sa2_code;

-- 3. Refresh CCS using the Iter 2 weights.
--    CCS = 0.25 * volunteering_rate_percentile
--        + 0.20 * (100 - lone_household_percentile)
--        + 0.15 * norm(community_poi_count)
--        + 0.10 * norm(library_count)
--        + 0.10 * norm(community_centre_count)
--        + 0.20 * transport_frequency_score
WITH ranges AS (
    SELECT
        MIN(community_poi_count)    AS min_poi, MAX(community_poi_count)    AS max_poi,
        MIN(library_count)          AS min_lib, MAX(library_count)          AS max_lib,
        MIN(community_centre_count) AS min_cc,  MAX(community_centre_count) AS max_cc
    FROM community_scores
)
UPDATE community_scores cs
SET community_connectedness_score = ROUND((
        0.25 * COALESCE(cs.volunteering_rate_percentile, 50)
      + 0.20 * (100 - COALESCE(cs.lone_household_percentile, 50))
      + 0.15 * CASE WHEN r.max_poi = r.min_poi THEN 50
                    ELSE 100.0 * (cs.community_poi_count - r.min_poi)
                                 / (r.max_poi - r.min_poi) END
      + 0.10 * CASE WHEN r.max_lib = r.min_lib THEN 50
                    ELSE 100.0 * (cs.library_count - r.min_lib)
                                 / (r.max_lib - r.min_lib) END
      + 0.10 * CASE WHEN r.max_cc = r.min_cc THEN 50
                    ELSE 100.0 * (cs.community_centre_count - r.min_cc)
                                 / (r.max_cc - r.min_cc) END
      + 0.20 * COALESCE(cs.transport_frequency_score, 50)
    )::numeric, 2)
FROM ranges r;

-- 4. Compute Wellbeing Access Score.
--    WAS = 0.30 * norm(gp_per_1000_over_65)
--        + 0.15 * norm(pharmacy_per_1000_over_65)
--        + 0.10 * norm(library_count)
--        + 0.10 * norm(community_centre_count)
--        + 0.15 * norm(aged_care_places_per_1000)
--        + 0.20 * transport_frequency_score
WITH gp_counts AS (
    SELECT sa2_code, COUNT(*) AS cnt
    FROM facility_locations
    WHERE facility_type = 'gp'
    GROUP BY sa2_code
),
pharm_counts AS (
    SELECT sa2_code, COUNT(*) AS cnt
    FROM facility_locations
    WHERE facility_type = 'pharmacy'
    GROUP BY sa2_code
),
metrics AS (
    SELECT
        p.sa2_code,
        CASE WHEN p.population_65_plus > 0
             THEN COALESCE(g.cnt, 0)::numeric * 1000 / p.population_65_plus
             ELSE 0 END AS gp_per_1000,
        CASE WHEN p.population_65_plus > 0
             THEN COALESCE(ph.cnt, 0)::numeric * 1000 / p.population_65_plus
             ELSE 0 END AS pharm_per_1000,
        COALESCE(ac.aged_care_places_per_1000, 0) AS aged_care_per_1000
    FROM sa2_profile p
    LEFT JOIN gp_counts    g  ON g.sa2_code  = p.sa2_code
    LEFT JOIN pharm_counts ph ON ph.sa2_code = p.sa2_code
    LEFT JOIN aged_care_metrics ac ON ac.sa2_code = p.sa2_code
),
ranges AS (
    SELECT
        MIN(gp_per_1000)        AS min_gp,    MAX(gp_per_1000)        AS max_gp,
        MIN(pharm_per_1000)     AS min_ph,    MAX(pharm_per_1000)     AS max_ph,
        MIN(aged_care_per_1000) AS min_ac,    MAX(aged_care_per_1000) AS max_ac
    FROM metrics
),
poi_ranges AS (
    SELECT
        MIN(library_count)          AS min_lib, MAX(library_count)          AS max_lib,
        MIN(community_centre_count) AS min_cc,  MAX(community_centre_count) AS max_cc
    FROM community_scores
)
UPDATE community_scores cs
SET wellbeing_access_score = ROUND((
        0.30 * CASE WHEN r.max_gp = r.min_gp THEN 50
                    ELSE 100.0 * (m.gp_per_1000 - r.min_gp) / (r.max_gp - r.min_gp) END
      + 0.15 * CASE WHEN r.max_ph = r.min_ph THEN 50
                    ELSE 100.0 * (m.pharm_per_1000 - r.min_ph) / (r.max_ph - r.min_ph) END
      + 0.10 * CASE WHEN pr.max_lib = pr.min_lib THEN 50
                    ELSE 100.0 * (cs.library_count - pr.min_lib)
                                 / (pr.max_lib - pr.min_lib) END
      + 0.10 * CASE WHEN pr.max_cc = pr.min_cc THEN 50
                    ELSE 100.0 * (cs.community_centre_count - pr.min_cc)
                                 / (pr.max_cc - pr.min_cc) END
      + 0.15 * CASE WHEN r.max_ac = r.min_ac THEN 50
                    ELSE 100.0 * (m.aged_care_per_1000 - r.min_ac)
                                 / (r.max_ac - r.min_ac) END
      + 0.20 * COALESCE(cs.transport_frequency_score, 50)
    )::numeric, 2)
FROM metrics m, ranges r, poi_ranges pr
WHERE cs.sa2_code = m.sa2_code;

COMMIT;