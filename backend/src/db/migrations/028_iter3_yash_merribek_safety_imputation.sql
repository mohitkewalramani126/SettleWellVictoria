-- Step 1: Add Merri-bek to lga_dimension
INSERT INTO lga_dimension (lga_code, lga_name)
SELECT '24700', 'Merri-bek'
WHERE NOT EXISTS (SELECT 1 FROM lga_dimension WHERE lga_code = '24700');

-- Step 2: Copy Moreland safety data to Merri-bek in safety_metrics
INSERT INTO safety_metrics (lga_code, total_offences_per_100k, property_crime_rate, violent_crime_rate, family_violence_rate, safety_score, crime_data_period)
SELECT '24700', total_offences_per_100k, property_crime_rate, violent_crime_rate, family_violence_rate, safety_score, crime_data_period
FROM safety_metrics
WHERE lga_code = '25250'
ON CONFLICT (lga_code) DO NOTHING;

-- Step 4: Add safety_data_imputed flag column to community_scores
ALTER TABLE community_scores
ADD COLUMN IF NOT EXISTS safety_data_imputed BOOLEAN DEFAULT FALSE;

-- Step 5: Flag French Island (the one genuinely missing SA2)
UPDATE community_scores
SET safety_data_imputed = TRUE
WHERE sa2_code = '205031088';

-- Verify Merri-bek safety fix and imputed flag

-- 1. Confirm Merri-bek exists in lga_dimension
SELECT lga_code, lga_name
FROM lga_dimension
WHERE lga_code = '24700';

-- 2. Confirm Merri-bek has safety data in safety_metrics
SELECT lga_code, safety_score, total_offences_per_100k, crime_data_period
FROM safety_metrics
WHERE lga_code IN ('24700', '25250')
ORDER BY lga_code;

-- 3. Confirm the 15 Merri-bek SA2s now resolve to real safety data via the join
SELECT cs.sa2_code, sp.sa2_name, sm.safety_score, sm.total_offences_per_100k
FROM community_scores cs
JOIN sa2_profile sp ON sp.sa2_code = cs.sa2_code
JOIN sa2_lga_map slm ON slm.sa2_code = cs.sa2_code
JOIN safety_metrics sm ON sm.lga_code = slm.lga_code
WHERE slm.lga_code = '24700'
ORDER BY sp.sa2_name;

-- 4. Confirm safety_data_imputed column exists and French Island is flagged
SELECT cs.sa2_code, sp.sa2_name, cs.safety_data_imputed
FROM community_scores cs
JOIN sa2_profile sp ON sp.sa2_code = cs.sa2_code
WHERE cs.safety_data_imputed = TRUE;

-- 5. Confirm no other SA2s are unexpectedly flagged
SELECT COUNT(*) AS total_flagged
FROM community_scores
WHERE safety_data_imputed = TRUE;

UPDATE community_scores
SET safety_data_imputed = TRUE
WHERE sa2_code IN ('205031088', '297979799', '299999499');