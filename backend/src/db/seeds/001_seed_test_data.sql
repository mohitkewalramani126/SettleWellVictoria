-- Seed 001: Test data for three Victorian SA2 regions
-- Ballarat - Central, Shepparton, Bendigo - Central
--
-- Figures are approximate values derived from ABS Census 2021 and
-- publicly available Victorian regional data. They will be replaced
-- by Sheng and Yash's full pipeline data before Iteration 1 submission.
--
-- Run order matters: sa2_profile first, then all dependent tables.


-- ============================================================
-- sa2_profile
-- ============================================================
INSERT INTO sa2_profile (
    sa2_code, sa2_name, lga_code, lga_name, postcode,
    population_total, population_65_plus, population_80_plus,
    median_household_income, seifa_irsd, seifa_irsad,
    lone_person_household_pct, volunteering_rate, data_year
) VALUES
    ('206011001', 'Ballarat - Central',    '20660', 'City of Ballarat',          '3350',  8420,  1690,  520, 1348.00, 6, 6, 32.5, 18.2, 2021),
    ('214031001', 'Shepparton',            '21430', 'Greater Shepparton City',   '3630', 11840,  2370,  710, 1092.00, 4, 4, 27.8, 14.9, 2021),
    ('207011001', 'Bendigo - Central',     '20750', 'City of Greater Bendigo',   '3550',  9180,  1840,  600, 1241.00, 6, 6, 31.8, 19.5, 2021)
ON CONFLICT (sa2_code) DO NOTHING;


-- ============================================================
-- sa2_postcode_map
-- ============================================================
INSERT INTO sa2_postcode_map (postcode, sa2_code) VALUES
    ('3350', '206011001'),
    ('3630', '214031001'),
    ('3550', '207011001')
ON CONFLICT DO NOTHING;


-- ============================================================
-- health_indicators
-- Percentages from G20, counts from G18, aged care from GEN (LGA-mapped)
-- ============================================================
INSERT INTO health_indicators (
    sa2_code,
    arthritis_pct, asthma_pct, diabetes_pct, heart_disease_pct,
    mental_health_pct, stroke_pct, kidney_disease_pct,
    lung_condition_pct, dementia_pct,
    need_assistance_total, need_assistance_65_plus,
    residential_care_places, home_care_packages,
    aged_care_occupancy_pct, aged_care_places_per_1000,
    data_year
) VALUES
    ('206011001', 14.2, 10.8, 8.4, 7.6, 13.1, 2.8, 2.1, 4.9, 2.3,  480,  310, 380, 145, 91.2, 224.9, 2021),
    ('214031001', 16.8, 11.4, 9.9, 8.9, 14.7, 3.4, 2.8, 5.6, 2.9,  710,  490, 420, 160, 94.5, 177.2, 2021),
    ('207011001', 13.9, 10.5, 8.1, 7.3, 12.8, 2.6, 2.0, 4.7, 2.1,  510,  340, 410, 155, 89.8, 222.8, 2021)
ON CONFLICT (sa2_code) DO NOTHING;


-- ============================================================
-- community_scores
-- POI counts are illustrative until Yash's OSM pipeline runs.
-- community_connectedness_score is NULL until Mohit's formula is applied.
-- ============================================================
INSERT INTO community_scores (
    sa2_code,
    community_connectedness_score,
    volunteering_rate_percentile, lone_household_percentile,
    community_poi_count, library_count, community_centre_count,
    sports_club_count, church_count,
    transport_frequency_score,
    data_year
) VALUES
    ('206011001', NULL, 62.0, 58.0, 18, 2, 3, 8, 5, NULL, 2021),
    ('214031001', NULL, 38.0, 42.0, 11, 1, 2, 4, 4, NULL, 2021),
    ('207011001', NULL, 68.0, 55.0, 21, 2, 4, 9, 6, NULL, 2021)
ON CONFLICT (sa2_code) DO NOTHING;


-- ============================================================
-- affordability_metrics
-- Age Pension single rate (2021): ~$952.70/fortnight = $476.35/week
-- rent_to_pension_ratio = (median_weekly_rent / 476.35) * 100
-- 30% threshold = $142.91/week - regional rents exceed this for pensioners
-- ============================================================
INSERT INTO affordability_metrics (
    sa2_code,
    median_weekly_rent, rental_stress_pct, vacancy_rate,
    rent_to_pension_ratio, age_pension_weekly,
    data_year
) VALUES
    ('206011001', 295.00, 38.4, 1.8, 61.9, 476.35, 2021),
    ('214031001', 245.00, 44.2, 2.1, 51.4, 476.35, 2021),
    ('207011001', 280.00, 40.1, 1.6, 58.8, 476.35, 2021)
ON CONFLICT (sa2_code) DO NOTHING;


-- ============================================================
-- safety_metrics
-- Crime Statistics Agency Victoria - LGA level mapped to SA2
-- Rates per 100,000 population, approximate 2021-2022 figures
-- Melbourne metro average included for comparison label generation
-- ============================================================
INSERT INTO safety_metrics (
    sa2_code, lga_code,
    total_crime_rate_per_100k, family_violence_rate,
    top_offence_1, top_offence_2, top_offence_3,
    melbourne_avg_crime_rate,
    data_year
) VALUES
    ('206011001', '20660', 5840.0, 820.0,  'Theft',            'Criminal damage',  'Assault',          9240.0, 2022),
    ('214031001', '21430', 8120.0, 1140.0, 'Assault',          'Theft',            'Criminal damage',  9240.0, 2022),
    ('207011001', '20750', 6290.0, 890.0,  'Theft',            'Assault',          'Drug offences',    9240.0, 2022)
ON CONFLICT (sa2_code) DO NOTHING;


-- ============================================================
-- facility_locations
-- Sample facilities for each seeded SA2.
-- Real facility data comes from Yash's OSM + GEN pipeline.
-- ============================================================
INSERT INTO facility_locations (
    sa2_code, facility_type, facility_name, address, latitude, longitude, data_source
) VALUES
    -- Ballarat
    ('206011001', 'hospital',          'Ballarat Base Hospital',           '1 Drummond St North, Ballarat', -37.5592, 143.8584, 'openstreetmap'),
    ('206011001', 'gp',                'Ballarat Central Medical Centre',  '18 Sturt St, Ballarat',         -37.5622, 143.8602, 'openstreetmap'),
    ('206011001', 'library',           'Ballarat Library',                 '178 Doveton St North, Ballarat',-37.5635, 143.8593, 'openstreetmap'),
    ('206011001', 'community_centre',  'Ballarat Neighbourhood Centre',    '20 Doveton St, Ballarat',       -37.5640, 143.8580, 'openstreetmap'),
    ('206011001', 'aged_care',         'Nazareth House Ballarat',          'Ascot St, Ballarat',            -37.5678, 143.8520, 'gen_aged_care'),

    -- Shepparton
    ('214031001', 'hospital',          'Goulburn Valley Health',           'Graham St, Shepparton',         -36.3800, 145.3950, 'openstreetmap'),
    ('214031001', 'gp',                'Shepparton Medical Clinic',        '186 High St, Shepparton',       -36.3820, 145.3980, 'openstreetmap'),
    ('214031001', 'library',           'Shepparton Library',               'Welsford St, Shepparton',       -36.3810, 145.3960, 'openstreetmap'),
    ('214031001', 'pharmacy',          'Chemist Warehouse Shepparton',     '242 High St, Shepparton',       -36.3835, 145.3990, 'openstreetmap'),
    ('214031001', 'aged_care',         'Shepparton Villages',              'Poplar Ave, Shepparton',        -36.3750, 145.4010, 'gen_aged_care'),

    -- Bendigo
    ('207011001', 'hospital',          'Bendigo Health',                   'Lucan St, Bendigo',             -36.7570, 144.2820, 'openstreetmap'),
    ('207011001', 'gp',                'Bendigo Medical Group',            '54 Mitchell St, Bendigo',       -36.7600, 144.2790, 'openstreetmap'),
    ('207011001', 'library',           'Bendigo Library',                  '251 Hargreaves St, Bendigo',    -36.7615, 144.2795, 'openstreetmap'),
    ('207011001', 'community_centre',  'Bendigo Community Hub',            'Bull St, Bendigo',              -36.7590, 144.2810, 'openstreetmap'),
    ('207011001', 'aged_care',         'Benetas St Laurance',              'Myers St, Bendigo',             -36.7555, 144.2840, 'gen_aged_care')

ON CONFLICT DO NOTHING;
