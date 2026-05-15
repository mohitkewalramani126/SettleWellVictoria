-- =====================================================================
-- 026_iter3_mohit_forecast_results.sql
-- Iteration 3 — Mohit (MAI), Poplytics TP-22
--
-- PURPOSE:
--   Creates and populates health_service_forecast table with the
--   v4.1 forecast results. This is the data source for:
--     AC3.4.1 — Predictive model: future health service demand per SA2
--     AC3.4.3 — Forecast pressure layer on map (via Anmol's API)
--     AC3.4.8 — Exportable CSV of predicted demand
--
-- LOAD METHOD:
--   Move the CSV to the server first, then run this file:
--     sudo mv forecast_results_sa2_v4_1.csv /var/lib/postgresql/data_ingest/
--     sudo chown postgres:postgres /var/lib/postgresql/data_ingest/forecast_results_sa2_v4_1.csv
--   Then execute this migration in DBeaver — COPY runs server-side.
--
-- IDEMPOTENT: Yes — DROP IF EXISTS before CREATE.
-- =====================================================================

BEGIN;

DROP TABLE IF EXISTS health_service_forecast CASCADE;

CREATE TABLE health_service_forecast (

    -- Identity
    sa2_code                            CHAR(9)         PRIMARY KEY,
    sa2_name                            VARCHAR(100),
    lga_name                            VARCHAR(100),
    remoteness_area                     VARCHAR(60),

    -- Historical population (age bands)
    pop_65plus_2011                     NUMERIC(10,1),
    pop_65plus_2016                     NUMERIC(10,1),
    pop_65plus_2021                     INTEGER,
    pop_65_74_2011                      NUMERIC(10,1),
    pop_65_74_2016                      NUMERIC(10,1),
    pop_65_74_2021                      INTEGER,
    pop_75_84_2011                      NUMERIC(10,1),
    pop_75_84_2016                      NUMERIC(10,1),
    pop_75_84_2021                      INTEGER,
    pop_85plus_2011                     NUMERIC(10,1),
    pop_85plus_2016                     NUMERIC(10,1),
    pop_85plus_2021                     INTEGER,

    -- Service snapshot (at time of forecast)
    gp_count                            INTEGER,
    gp_clinic_count                     INTEGER,
    health_service_count                INTEGER,
    aged_care_places                    INTEGER,
    aged_care_facility_count            INTEGER,
    hospital_count                      INTEGER,
    pharmacy_count                      INTEGER,
    community_health_service_count      INTEGER,
    km_to_nearest_gp                    NUMERIC(8,2),
    km_to_nearest_hospital              NUMERIC(8,2),
    km_to_nearest_aged_care             NUMERIC(8,2),
    km_to_nearest_pharmacy              NUMERIC(8,2),
    gp_data_year                        SMALLINT,
    aged_care_data_year                 SMALLINT,
    health_service_data_year            SMALLINT,

    -- Demographics at forecast time
    need_assistance_65plus_count        INTEGER,
    need_assistance_65plus_rate         NUMERIC(6,2),
    lone_person_household_pct           NUMERIC(6,2),
    seifa_irsd_score                    NUMERIC(8,2),
    seifa_irsd_decile                   SMALLINT,
    seifa_irsad_score                   NUMERIC(8,2),
    seifa_irsad_decile                  SMALLINT,
    transport_access_score              NUMERIC(6,2),
    wellbeing_access_score              NUMERIC(6,2),
    community_connectedness_score       NUMERIC(6,2),
    median_age_2021                     NUMERIC(5,1),
    population_density_2021             NUMERIC(12,4),
    pop_65plus_2021_band_sum            INTEGER,
    age_band_gap_2021                   INTEGER,

    -- Forecast model metadata
    historical_coverage                 VARCHAR(40),
    forecast_method                     VARCHAR(60),
    forecast_confidence                 VARCHAR(10),
    selected_estimator_ensemble         VARCHAR(80),
    best_estimator_cv_mae               NUMERIC(10,6),
    best_estimator_cv_rmse              NUMERIC(10,6),
    best_estimator_cv_r2                NUMERIC(10,6),
    model_growth_prediction             NUMERIC(10,6),
    trend_growth_estimate               NUMERIC(10,6),
    forecast_growth_2021_2026           NUMERIC(10,6),
    model_disagreement                  NUMERIC(10,6),
    forecast_uncertainty                NUMERIC(10,6),
    forecast_growth_low                 NUMERIC(10,6),
    forecast_growth_high                NUMERIC(10,6),

    -- Forecast population outputs
    forecast_pop_65plus_2026_low        INTEGER,
    forecast_pop_65plus_2026_expected   INTEGER,
    forecast_pop_65plus_2026_high       INTEGER,
    forecast_pop_65plus_2026            INTEGER,

    -- Age-weighted demand
    age_weighted_demand_2021            NUMERIC(12,2),
    forecast_age_weighted_demand_2026   NUMERIC(12,2),

    -- Service ratios (current vs forecast)
    current_gp_per_1000_65plus          NUMERIC(8,3),
    forecast_gp_per_1000_65plus         NUMERIC(8,3),
    current_aged_care_per_1000_65plus   NUMERIC(8,3),
    forecast_aged_care_per_1000_65plus  NUMERIC(8,3),
    current_hospital_per_1000_65plus    NUMERIC(8,3),
    forecast_hospital_per_1000_65plus   NUMERIC(8,3),
    current_pharmacy_per_1000_65plus    NUMERIC(8,3),
    forecast_pharmacy_per_1000_65plus   NUMERIC(8,3),
    current_community_health_per_1000_65plus   NUMERIC(8,3),
    forecast_community_health_per_1000_65plus  NUMERIC(8,3),

    -- Gap to state benchmarks
    gp_gap_to_state_benchmark           NUMERIC(8,2),
    aged_care_gap_to_state_benchmark    NUMERIC(8,2),
    hospital_gap_to_state_benchmark     NUMERIC(8,2),
    pharmacy_gap_to_state_benchmark     NUMERIC(8,2),
    below_state_gp_rate                 BOOLEAN,
    below_state_aged_care_rate          BOOLEAN,
    gp_desert                           BOOLEAN,

    -- Pressure percentiles
    growth_pressure_percentile          NUMERIC(8,4),
    gp_shortage_percentile              NUMERIC(8,4),
    gp_distance_percentile              NUMERIC(8,4),
    aged_care_shortage_percentile       NUMERIC(8,4),
    aged_care_distance_percentile       NUMERIC(8,4),
    hospital_shortage_percentile        NUMERIC(8,4),
    hospital_distance_percentile        NUMERIC(8,4),
    pharmacy_shortage_percentile        NUMERIC(8,4),
    pharmacy_distance_percentile        NUMERIC(8,4),
    assistance_need_percentile          NUMERIC(8,4),
    transport_gap_percentile            NUMERIC(8,4),
    disadvantage_percentile             NUMERIC(8,4),
    connectedness_gap_percentile        NUMERIC(8,4),

    -- Priority scores and ranking
    service_pressure_score              NUMERIC(6,2),
    pressure_intensity_percentile       NUMERIC(6,2),
    pressure_intensity_rank             INTEGER,
    pop_at_risk_score                   NUMERIC(10,2),
    pop_at_risk_rank                    INTEGER,
    priority_percentile                 NUMERIC(6,2),
    priority_category                   VARCHAR(20),
    primary_pressure_reason             VARCHAR(80),
    secondary_pressure_reason           VARCHAR(80),

    -- Cluster
    cluster_id                          SMALLINT,
    cluster_label                       VARCHAR(80),

    -- Data quality flags
    small_population_caution            BOOLEAN,
    zero_gp_500plus_elderly             BOOLEAN,
    zero_aged_care_500plus_elderly      BOOLEAN,
    aged_care_distance_category         VARCHAR(60),
    aged_care_nearby_boundary_artifact_likely  BOOLEAN,
    aged_care_distance_confirmed_gap    BOOLEAN,
    data_quality_flag                   TEXT,
    experimental_forecast_flag          BOOLEAN,
    forecast_notes                      TEXT,

    -- FK
    CONSTRAINT fk_forecast_sa2 FOREIGN KEY (sa2_code)
        REFERENCES sa2_profile (sa2_code) ON DELETE CASCADE
);

-- Indexes for Anmol's common query patterns
CREATE INDEX IF NOT EXISTS idx_forecast_priority_category
    ON health_service_forecast (priority_category);

CREATE INDEX IF NOT EXISTS idx_forecast_pop_at_risk_rank
    ON health_service_forecast (pop_at_risk_rank);

CREATE INDEX IF NOT EXISTS idx_forecast_cluster_id
    ON health_service_forecast (cluster_id);

CREATE INDEX IF NOT EXISTS idx_forecast_gp_desert
    ON health_service_forecast (gp_desert);

CREATE INDEX IF NOT EXISTS idx_forecast_confidence
    ON health_service_forecast (forecast_confidence);

GRANT SELECT ON health_service_forecast TO PUBLIC;

-- -------------------------------------------------------
-- LOAD DATA
-- CSV must be on the server at /var/lib/postgresql/
-- -------------------------------------------------------
COPY health_service_forecast (
    sa2_code, sa2_name, lga_name, remoteness_area,
    pop_65plus_2011, pop_65plus_2016, pop_65plus_2021,
    pop_65_74_2011, pop_65_74_2016, pop_65_74_2021,
    pop_75_84_2011, pop_75_84_2016, pop_75_84_2021,
    pop_85plus_2011, pop_85plus_2016, pop_85plus_2021,
    gp_count, gp_clinic_count, health_service_count,
    aged_care_places, aged_care_facility_count, hospital_count,
    pharmacy_count, community_health_service_count,
    km_to_nearest_gp, km_to_nearest_hospital,
    km_to_nearest_aged_care, km_to_nearest_pharmacy,
    gp_data_year, aged_care_data_year, health_service_data_year,
    need_assistance_65plus_count, need_assistance_65plus_rate,
    lone_person_household_pct,
    seifa_irsd_score, seifa_irsd_decile,
    seifa_irsad_score, seifa_irsad_decile,
    transport_access_score, wellbeing_access_score, community_connectedness_score,
    median_age_2021, population_density_2021,
    pop_65plus_2021_band_sum, age_band_gap_2021,
    historical_coverage, forecast_method, forecast_confidence,
    selected_estimator_ensemble,
    best_estimator_cv_mae, best_estimator_cv_rmse, best_estimator_cv_r2,
    model_growth_prediction, trend_growth_estimate,
    forecast_growth_2021_2026, model_disagreement, forecast_uncertainty,
    forecast_growth_low, forecast_growth_high,
    forecast_pop_65plus_2026_low, forecast_pop_65plus_2026_expected,
    forecast_pop_65plus_2026_high, forecast_pop_65plus_2026,
    age_weighted_demand_2021, forecast_age_weighted_demand_2026,
    current_gp_per_1000_65plus, forecast_gp_per_1000_65plus,
    current_aged_care_per_1000_65plus, forecast_aged_care_per_1000_65plus,
    current_hospital_per_1000_65plus, forecast_hospital_per_1000_65plus,
    current_pharmacy_per_1000_65plus, forecast_pharmacy_per_1000_65plus,
    current_community_health_per_1000_65plus, forecast_community_health_per_1000_65plus,
    gp_gap_to_state_benchmark, aged_care_gap_to_state_benchmark,
    hospital_gap_to_state_benchmark, pharmacy_gap_to_state_benchmark,
    below_state_gp_rate, below_state_aged_care_rate, gp_desert,
    growth_pressure_percentile, gp_shortage_percentile, gp_distance_percentile,
    aged_care_shortage_percentile, aged_care_distance_percentile,
    hospital_shortage_percentile, hospital_distance_percentile,
    pharmacy_shortage_percentile, pharmacy_distance_percentile,
    assistance_need_percentile, transport_gap_percentile,
    disadvantage_percentile, connectedness_gap_percentile,
    service_pressure_score, pressure_intensity_percentile, pressure_intensity_rank,
    pop_at_risk_score, pop_at_risk_rank,
    priority_percentile, priority_category,
    primary_pressure_reason, secondary_pressure_reason,
    cluster_id, cluster_label,
    small_population_caution, zero_gp_500plus_elderly, zero_aged_care_500plus_elderly,
    aged_care_distance_category,
    aged_care_nearby_boundary_artifact_likely,
    aged_care_distance_confirmed_gap,
    data_quality_flag, experimental_forecast_flag, forecast_notes
)
FROM '/var/lib/postgresql/data_ingest/forecast_results_sa2_v4_1.csv'
WITH (FORMAT CSV, HEADER TRUE, NULL '');

COMMIT;

-- -------------------------------------------------------
-- SANITY CHECK (run after migration to verify load)
-- -------------------------------------------------------
-- SELECT
--     COUNT(*)                                               AS total_rows,
--     COUNT(*) FILTER (WHERE forecast_confidence = 'High')  AS high_confidence,
--     COUNT(*) FILTER (WHERE forecast_confidence = 'Medium')AS medium_confidence,
--     COUNT(*) FILTER (WHERE priority_category = 'Very High') AS very_high_priority,
--     COUNT(*) FILTER (WHERE gp_desert = TRUE)              AS gp_deserts,
--     COUNT(*) FILTER (WHERE experimental_forecast_flag = TRUE) AS experimental,
--     ROUND(AVG(forecast_growth_2021_2026)::numeric, 3)     AS avg_forecast_growth,
--     MIN(pop_at_risk_rank)                                  AS best_rank,
--     MAX(pop_at_risk_rank)                                  AS worst_rank
-- FROM health_service_forecast;
