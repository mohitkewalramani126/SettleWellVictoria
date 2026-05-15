
from pathlib import Path
import os
os.environ['MPLCONFIGDIR'] = str(Path('.matplotlib_cache').resolve())
import warnings
warnings.filterwarnings('ignore')

import numpy as np
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

from sklearn.base import clone
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestRegressor, ExtraTreesRegressor, GradientBoostingRegressor
from sklearn.impute import SimpleImputer
from sklearn.inspection import permutation_importance
from sklearn.linear_model import Ridge
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import KFold
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler
from sklearn.cluster import KMeans

pd.set_option('display.max_columns', 120)
pd.set_option('display.width', 140)

SOURCE_FILE = Path('mohit_data_export-1778698301896.csv')
if not SOURCE_FILE.exists():
    SOURCE_FILE = Path('mohit_data_export-1778680768031.csv')

OUTPUT_DIR = Path('forecast_outputs_v4_1')
PLOT_DIR = OUTPUT_DIR / 'plots'
OUTPUT_DIR.mkdir(exist_ok=True)
PLOT_DIR.mkdir(exist_ok=True)

RANDOM_SEED = 42
LOWER_GROWTH_BOUND = -0.25
UPPER_GROWTH_BOUND = 1.00

PRESSURE_WEIGHTS = {
    'growth_pressure_percentile': 0.22,
    'gp_shortage_percentile': 0.12,
    'gp_distance_percentile': 0.08,
    'aged_care_shortage_percentile': 0.16,
    'aged_care_distance_percentile': 0.04,
    'hospital_shortage_percentile': 0.05,
    'hospital_distance_percentile': 0.04,
    'pharmacy_shortage_percentile': 0.05,
    'pharmacy_distance_percentile': 0.04,
    'assistance_need_percentile': 0.08,
    'transport_gap_percentile': 0.06,
    'disadvantage_percentile': 0.04,
    'connectedness_gap_percentile': 0.02,
}

AGE_DEMAND_WEIGHTS = {'65_74': 1.0, '75_84': 1.8, '85plus': 3.0}

def make_one_hot_encoder():
    try:
        return OneHotEncoder(handle_unknown='ignore', sparse_output=False)
    except TypeError:
        return OneHotEncoder(handle_unknown='ignore', sparse=False)

def calculate_growth(new_value, old_value):
    new_value = pd.to_numeric(new_value, errors='coerce')
    old_value = pd.to_numeric(old_value, errors='coerce')
    return pd.Series(np.where((new_value.notna()) & (old_value.notna()) & (old_value > 0), (new_value - old_value) / old_value, np.nan), index=new_value.index)

def clip_growth(series, lower=LOWER_GROWTH_BOUND, upper=UPPER_GROWTH_BOUND):
    return pd.to_numeric(series, errors='coerce').clip(lower, upper)

def percentile_rank(series, ascending=True):
    series = pd.to_numeric(series, errors='coerce')
    if series.notna().sum() == 0:
        return pd.Series(50.0, index=series.index)
    return series.rank(pct=True, ascending=ascending, method='average') * 100

def rmse(actual, predicted):
    return float(np.sqrt(mean_squared_error(actual, predicted)))

def save_plot(file_name):
    path = PLOT_DIR / file_name
    plt.tight_layout()
    plt.savefig(path, dpi=170, bbox_inches='tight')
    plt.close()
    return path

def evaluate_estimator(name, estimator_pipeline, features, target, cross_validator):
    fold_rows = []
    out_of_fold = pd.Series(index=features.index, dtype=float)
    for fold_number, (train_index, valid_index) in enumerate(cross_validator.split(features, target), start=1):
        estimator = clone(estimator_pipeline)
        estimator.fit(features.iloc[train_index], target.iloc[train_index])
        prediction = np.clip(estimator.predict(features.iloc[valid_index]), LOWER_GROWTH_BOUND, UPPER_GROWTH_BOUND)
        out_of_fold.iloc[valid_index] = prediction
        fold_rows.append({'estimator': name, 'fold': fold_number, 'mae': mean_absolute_error(target.iloc[valid_index], prediction), 'rmse': rmse(target.iloc[valid_index], prediction), 'r2': r2_score(target.iloc[valid_index], prediction)})
    fold_table = pd.DataFrame(fold_rows)
    return {
        'estimator': name,
        'cv_mae_mean': fold_table['mae'].mean(),
        'cv_mae_std': fold_table['mae'].std(),
        'cv_rmse_mean': fold_table['rmse'].mean(),
        'cv_rmse_std': fold_table['rmse'].std(),
        'cv_r2_mean': fold_table['r2'].mean(),
        'cv_r2_std': fold_table['r2'].std(),
    }, out_of_fold

def service_gap_to_benchmark(state_rate, local_rate, projected_population):
    return ((state_rate - local_rate) * projected_population / 1000).clip(lower=0).round(1)

def fit_area_clusters(frame, feature_columns, cluster_count=5, seed=RANDOM_SEED):
    cluster_input = frame[feature_columns].fillna(50)
    cluster_scaled = StandardScaler().fit_transform(cluster_input)
    model = KMeans(n_clusters=cluster_count, random_state=seed, n_init=20)
    return model.fit_predict(cluster_scaled) + 1

# Load and clean
areas = pd.read_csv(SOURCE_FILE, dtype={'sa2_code': str})
areas['sa2_code'] = areas['sa2_code'].astype(str).str.strip().str.zfill(9)
for column in areas.columns:
    if column not in {'sa2_code', 'sa2_name', 'lga_name', 'remoteness_area'}:
        areas[column] = pd.to_numeric(areas[column], errors='coerce')
if areas['sa2_code'].duplicated().any():
    raise ValueError('Each SA2 must appear once only.')
for col in ['km_to_nearest_gp', 'km_to_nearest_hospital', 'km_to_nearest_aged_care', 'km_to_nearest_pharmacy']:
    if col not in areas.columns:
        areas[col] = np.nan

# Historical features
areas['pop_65plus_2021_original'] = areas['pop_65plus_2021']
areas['pop_65plus_2021_band_sum'] = areas[['pop_65_74_2021', 'pop_75_84_2021', 'pop_85plus_2021']].fillna(0).sum(axis=1)
areas['age_band_gap_2021'] = areas['pop_65plus_2021_band_sum'] - areas['pop_65plus_2021']
areas['age_band_gap_abs_2021'] = areas['age_band_gap_2021'].abs()

has_2011 = areas['pop_65plus_2011'].notna()
has_2016 = areas['pop_65plus_2016'].notna()
has_2021 = areas['pop_65plus_2021'].notna()
areas['historical_coverage'] = np.select(
    [has_2011 & has_2016 & has_2021, (~has_2011) & has_2016 & has_2021, (~has_2011) & (~has_2016) & has_2021],
    ['complete_2011_2016_2021', 'partial_2016_2021', 'current_year_only_2021'],
    default='insufficient_history'
)
complete_history = areas['historical_coverage'].eq('complete_2011_2016_2021')
partial_history = areas['historical_coverage'].eq('partial_2016_2021')
current_only = areas['historical_coverage'].eq('current_year_only_2021')
for band in ['65plus', '65_74', '75_84', '85plus']:
    areas[f'growth_{band}_2011_2016'] = clip_growth(calculate_growth(areas[f'pop_{band}_2016'], areas[f'pop_{band}_2011']))
    areas[f'growth_{band}_2016_2021'] = clip_growth(calculate_growth(areas[f'pop_{band}_2021'], areas[f'pop_{band}_2016']))
coverage_summary = areas['historical_coverage'].value_counts().rename_axis('historical_coverage').reset_index(name='sa2_count')

CONTEXTUAL_FEATURES = [
    'seifa_irsd_score', 'seifa_irsad_score', 'population_density_2021',
    'transport_access_score', 'wellbeing_access_score', 'community_connectedness_score',
    'lone_person_household_pct', 'need_assistance_65plus_rate', 'median_age_2021',
    'gp_count', 'aged_care_places', 'health_service_count', 'hospital_count', 'pharmacy_count',
    'community_health_service_count', 'km_to_nearest_gp', 'km_to_nearest_hospital',
    'km_to_nearest_aged_care', 'km_to_nearest_pharmacy'
]

def build_training_features(data):
    rows = data.loc[complete_history].copy()
    features = pd.DataFrame(index=rows.index)
    features['previous_population_65plus'] = rows['pop_65plus_2011']
    features['current_population_65plus'] = rows['pop_65plus_2016']
    features['log_previous_population_65plus'] = np.log1p(rows['pop_65plus_2011'])
    features['log_current_population_65plus'] = np.log1p(rows['pop_65plus_2016'])
    features['previous_growth_65plus'] = rows['growth_65plus_2011_2016']
    current_total = rows['pop_65plus_2016'].replace(0, np.nan)
    features['share_65_74'] = rows['pop_65_74_2016'] / current_total
    features['share_75_84'] = rows['pop_75_84_2016'] / current_total
    features['share_85plus'] = rows['pop_85plus_2016'] / current_total
    features['previous_growth_65_74'] = rows['growth_65_74_2011_2016']
    features['previous_growth_75_84'] = rows['growth_75_84_2011_2016']
    features['previous_growth_85plus'] = rows['growth_85plus_2011_2016']
    features['ageing_intensity'] = features['share_75_84'] * AGE_DEMAND_WEIGHTS['75_84'] + features['share_85plus'] * AGE_DEMAND_WEIGHTS['85plus']
    for column in CONTEXTUAL_FEATURES:
        if column in rows.columns:
            features[column] = rows[column]
    features['remoteness_area'] = rows['remoteness_area'].fillna('Unknown')
    target = rows['growth_65plus_2016_2021']
    valid = target.notna()
    return features.loc[valid], target.loc[valid]

def build_forecast_features(data):
    features = pd.DataFrame(index=data.index)
    features['previous_population_65plus'] = data['pop_65plus_2016']
    features['current_population_65plus'] = data['pop_65plus_2021']
    features['log_previous_population_65plus'] = np.log1p(data['pop_65plus_2016'])
    features['log_current_population_65plus'] = np.log1p(data['pop_65plus_2021'])
    features['previous_growth_65plus'] = data['growth_65plus_2016_2021']
    current_total = data['pop_65plus_2021'].replace(0, np.nan)
    features['share_65_74'] = data['pop_65_74_2021'] / current_total
    features['share_75_84'] = data['pop_75_84_2021'] / current_total
    features['share_85plus'] = data['pop_85plus_2021'] / current_total
    features['previous_growth_65_74'] = data['growth_65_74_2016_2021']
    features['previous_growth_75_84'] = data['growth_75_84_2016_2021']
    features['previous_growth_85plus'] = data['growth_85plus_2016_2021']
    features['ageing_intensity'] = features['share_75_84'] * AGE_DEMAND_WEIGHTS['75_84'] + features['share_85plus'] * AGE_DEMAND_WEIGHTS['85plus']
    for column in CONTEXTUAL_FEATURES:
        if column in data.columns:
            features[column] = data[column]
    features['remoteness_area'] = data['remoteness_area'].fillna('Unknown')
    return features

training_features, target_growth = build_training_features(areas)
forecast_features = build_forecast_features(areas)
numeric_features = [c for c in training_features.columns if c != 'remoteness_area']
preprocessor = ColumnTransformer([
    ('numeric', Pipeline([('imputer', SimpleImputer(strategy='median')), ('scaler', StandardScaler())]), numeric_features),
    ('categorical', Pipeline([('imputer', SimpleImputer(strategy='most_frequent')), ('encoder', make_one_hot_encoder())]), ['remoteness_area'])
])

candidate_estimators = {
    'ridge_regression': Ridge(alpha=2.0),
    'random_forest': RandomForestRegressor(n_estimators=60, min_samples_leaf=4, max_features='sqrt', random_state=RANDOM_SEED, n_jobs=-1),
    'extra_trees': ExtraTreesRegressor(n_estimators=60, min_samples_leaf=3, max_features='sqrt', random_state=RANDOM_SEED, n_jobs=-1),
    'gradient_boosting': GradientBoostingRegressor(n_estimators=70, learning_rate=0.05, max_depth=2, min_samples_leaf=5, random_state=RANDOM_SEED)
}
estimator_pipelines = {name: Pipeline([('preprocess', preprocessor), ('estimator', estimator)]) for name, estimator in candidate_estimators.items()}
cv = KFold(n_splits=5, shuffle=True, random_state=RANDOM_SEED)

validation_rows = []
oof = {}
baseline_prediction = clip_growth(training_features['previous_growth_65plus'])
validation_rows.append({'estimator': 'baseline_repeat_previous_growth', 'cv_mae_mean': mean_absolute_error(target_growth, baseline_prediction), 'cv_mae_std': np.nan, 'cv_rmse_mean': rmse(target_growth, baseline_prediction), 'cv_rmse_std': np.nan, 'cv_r2_mean': r2_score(target_growth, baseline_prediction), 'cv_r2_std': np.nan, 'selected_for_ensemble': False})
oof['baseline_repeat_previous_growth'] = baseline_prediction
for name, pipe in estimator_pipelines.items():
    summary, pred = evaluate_estimator(name, pipe, training_features, target_growth, cv)
    summary['selected_for_ensemble'] = False
    validation_rows.append(summary)
    oof[name] = pred
validation_summary = pd.DataFrame(validation_rows).sort_values('cv_mae_mean').reset_index(drop=True)
selected_estimators = validation_summary.loc[validation_summary['estimator'] != 'baseline_repeat_previous_growth'].sort_values('cv_mae_mean').head(3)['estimator'].tolist()
validation_summary.loc[validation_summary['estimator'].isin(selected_estimators), 'selected_for_ensemble'] = True

# Temporal back-test from out-of-fold predictions
selected_oof = pd.concat([oof[name] for name in selected_estimators], axis=1).mean(axis=1)
backtest = areas.loc[training_features.index, ['sa2_code', 'sa2_name', 'remoteness_area', 'pop_65plus_2016', 'pop_65plus_2021', 'growth_65plus_2011_2016', 'growth_65plus_2016_2021']].copy()
backtest['predicted_growth_2016_2021'] = selected_oof
backtest['predicted_pop_65plus_2021'] = (backtest['pop_65plus_2016'] * (1 + backtest['predicted_growth_2016_2021'])).round()
backtest['absolute_error_people'] = (backtest['pop_65plus_2021'] - backtest['predicted_pop_65plus_2021']).abs()
backtest['absolute_growth_error'] = (backtest['growth_65plus_2016_2021'] - backtest['predicted_growth_2016_2021']).abs()
backtest_mae_people = mean_absolute_error(backtest['pop_65plus_2021'], backtest['predicted_pop_65plus_2021'])
backtest_rmse_people = rmse(backtest['pop_65plus_2021'], backtest['predicted_pop_65plus_2021'])
remoteness_validation = backtest.groupby('remoteness_area').agg(sa2_count=('sa2_code', 'count'), mae_people=('absolute_error_people', 'mean'), median_error_people=('absolute_error_people', 'median'), mae_growth_rate=('absolute_growth_error', 'mean')).round(4).reset_index()

# Fit and forecast
fitted_estimators = {}
forecast_list = []
for name in selected_estimators:
    fitted = clone(estimator_pipelines[name])
    fitted.fit(training_features, target_growth)
    fitted_estimators[name] = fitted
    forecast_list.append(np.clip(fitted.predict(forecast_features), LOWER_GROWTH_BOUND, UPPER_GROWTH_BOUND))
forecast_array = np.vstack(forecast_list)
best_estimator = selected_estimators[0]
best_row = validation_summary.loc[validation_summary['estimator'] == best_estimator].iloc[0]
best_mae = float(best_row['cv_mae_mean'])
best_rmse = float(best_row['cv_rmse_mean'])
best_r2 = float(best_row['cv_r2_mean'])
areas['selected_estimator_ensemble'] = ' + '.join(selected_estimators)
areas['best_estimator_cv_mae'] = best_mae
areas['best_estimator_cv_rmse'] = best_rmse
areas['best_estimator_cv_r2'] = best_r2
areas['model_growth_prediction'] = forecast_array.mean(axis=0)
areas['model_disagreement'] = forecast_array.std(axis=0)
state_median_recent_growth = areas['growth_65plus_2016_2021'].median(skipna=True)
areas['fallback_growth_by_remoteness'] = areas.groupby('remoteness_area')['growth_65plus_2016_2021'].transform('median').fillna(state_median_recent_growth)
areas['trend_growth_estimate'] = np.nan
areas.loc[complete_history, 'trend_growth_estimate'] = 0.4 * areas.loc[complete_history, 'growth_65plus_2011_2016'] + 0.6 * areas.loc[complete_history, 'growth_65plus_2016_2021']
areas.loc[partial_history, 'trend_growth_estimate'] = areas.loc[partial_history, 'growth_65plus_2016_2021']
areas.loc[current_only, 'trend_growth_estimate'] = areas.loc[current_only, 'fallback_growth_by_remoteness']
areas['trend_growth_estimate'] = clip_growth(areas['trend_growth_estimate'], lower=-0.20, upper=0.80)
areas['model_weight'] = np.select([complete_history, partial_history, current_only], [0.80, 0.70, 0.50], default=0.50)
areas['forecast_growth_2021_2026'] = clip_growth(areas['model_weight'] * areas['model_growth_prediction'] + (1 - areas['model_weight']) * areas['trend_growth_estimate'], lower=-0.20, upper=0.90)
areas['historical_growth_volatility'] = (areas['growth_65plus_2016_2021'] - areas['growth_65plus_2011_2016']).abs()
fallback_vol = areas.loc[complete_history].groupby('remoteness_area')['historical_growth_volatility'].median()
areas['historical_growth_volatility'] = areas['historical_growth_volatility'].fillna(areas['remoteness_area'].map(fallback_vol)).fillna(areas['historical_growth_volatility'].median(skipna=True)).fillna(0.10).clip(0.03, 0.35)
areas['forecast_uncertainty'] = (areas['model_disagreement'].fillna(0) + 0.5 * best_mae + 0.5 * areas['historical_growth_volatility']).clip(0.04, 0.40)
areas['forecast_growth_low'] = clip_growth(areas['forecast_growth_2021_2026'] - areas['forecast_uncertainty'], lower=-0.25, upper=0.80)
areas['forecast_growth_high'] = clip_growth(areas['forecast_growth_2021_2026'] + areas['forecast_uncertainty'], lower=-0.10, upper=1.20)
for scenario, col in [('low', 'forecast_growth_low'), ('expected', 'forecast_growth_2021_2026'), ('high', 'forecast_growth_high')]:
    areas[f'forecast_pop_65plus_2026_{scenario}'] = (areas['pop_65plus_2021'] * (1 + areas[col])).round().astype('Int64')
areas['forecast_pop_65plus_2026'] = areas['forecast_pop_65plus_2026_expected']
areas['forecast_method'] = np.select([complete_history, partial_history, current_only], ['regression_ensemble_complete_history', 'regression_ensemble_partial_history', 'regression_assisted_boundary_fallback'], default='insufficient_history')
areas['forecast_confidence'] = np.select([complete_history & (areas['historical_growth_volatility'] <= 0.08), complete_history & (areas['historical_growth_volatility'] > 0.08), partial_history, current_only], ['High', 'Medium', 'Medium', 'Low'], default='Low')

# Pressure metrics
areas['age_weighted_demand_2021'] = AGE_DEMAND_WEIGHTS['65_74'] * areas['pop_65_74_2021'] + AGE_DEMAND_WEIGHTS['75_84'] * areas['pop_75_84_2021'] + AGE_DEMAND_WEIGHTS['85plus'] * areas['pop_85plus_2021']
for band in ['65_74', '75_84', '85plus']:
    adj = (areas[f'growth_{band}_2016_2021'] - areas['growth_65plus_2016_2021']).fillna(0).clip(-0.20, 0.35)
    band_growth = clip_growth(areas['forecast_growth_2021_2026'] + 0.35 * adj, lower=-0.25, upper=1.20)
    areas[f'forecast_pop_{band}_2026'] = (areas[f'pop_{band}_2021'] * (1 + band_growth)).round().astype('Int64')
areas['forecast_age_weighted_demand_2026'] = AGE_DEMAND_WEIGHTS['65_74'] * areas['forecast_pop_65_74_2026'].astype(float) + AGE_DEMAND_WEIGHTS['75_84'] * areas['forecast_pop_75_84_2026'].astype(float) + AGE_DEMAND_WEIGHTS['85plus'] * areas['forecast_pop_85plus_2026'].astype(float)
areas['forecast_age_weighted_demand_2026'] = areas['forecast_age_weighted_demand_2026'].round(2)

service_columns = {'gp': 'gp_count', 'aged_care': 'aged_care_places', 'hospital': 'hospital_count', 'pharmacy': 'pharmacy_count', 'community_health': 'community_health_service_count'}
for label, count_col in service_columns.items():
    areas[f'current_{label}_per_1000_65plus'] = (areas[count_col] / areas['pop_65plus_2021'].replace(0, np.nan) * 1000).round(3)
    areas[f'forecast_{label}_per_1000_65plus'] = (areas[count_col] / areas['forecast_pop_65plus_2026'].astype(float).replace(0, np.nan) * 1000).round(3)
state_rates = {label: areas[count_col].sum() / areas['pop_65plus_2021'].sum() * 1000 for label, count_col in service_columns.items()}
areas['below_state_gp_rate'] = areas['forecast_gp_per_1000_65plus'] < state_rates['gp']
areas['below_state_aged_care_rate'] = areas['forecast_aged_care_per_1000_65plus'] < state_rates['aged_care']
areas['gp_gap_to_state_benchmark'] = service_gap_to_benchmark(state_rates['gp'], areas['forecast_gp_per_1000_65plus'], areas['forecast_pop_65plus_2026'].astype(float))
areas['aged_care_gap_to_state_benchmark'] = service_gap_to_benchmark(state_rates['aged_care'], areas['forecast_aged_care_per_1000_65plus'], areas['forecast_pop_65plus_2026'].astype(float))
areas['hospital_gap_to_state_benchmark'] = service_gap_to_benchmark(state_rates['hospital'], areas['forecast_hospital_per_1000_65plus'], areas['forecast_pop_65plus_2026'].astype(float))
areas['pharmacy_gap_to_state_benchmark'] = service_gap_to_benchmark(state_rates['pharmacy'], areas['forecast_pharmacy_per_1000_65plus'], areas['forecast_pop_65plus_2026'].astype(float))
areas['small_population_caution'] = areas['pop_65plus_2021'] < 50
areas['gp_desert'] = (areas['gp_count'] == 0) & (areas['km_to_nearest_gp'] > 10)
areas['zero_gp_500plus_elderly'] = (areas['pop_65plus_2021'] >= 500) & areas['gp_desert']
areas['zero_aged_care_500plus_elderly'] = (areas['pop_65plus_2021'] >= 500) & (areas['aged_care_places'].fillna(0) == 0)

def classify_aged_care_distance(km):
    if pd.isna(km):
        return 'unknown_distance'
    if km < 3:
        return 'nearby_under_3km_likely_boundary_or_neighbouring_sa2_access'
    if km <= 10:
        return 'moderate_3_to_10km_nearby_access_pressure'
    return 'distant_over_10km_likely_real_gap'

aged_care_zero_mask = (
    (areas['aged_care_places'].fillna(0) == 0)
    & (areas['pop_65plus_2021'] >= 500)
)

areas['aged_care_distance_category'] = np.where(
    aged_care_zero_mask,
    areas['km_to_nearest_aged_care'].apply(classify_aged_care_distance),
    'not_zero_aged_care_500plus_case'
)

areas['aged_care_nearby_boundary_artifact_likely'] = (
    aged_care_zero_mask & (areas['km_to_nearest_aged_care'] < 3)
)

areas['aged_care_distance_confirmed_gap'] = (
    aged_care_zero_mask & (areas['km_to_nearest_aged_care'] > 10)
)

# Percentiles and scores
areas['growth_pressure_percentile'] = percentile_rank(areas['forecast_growth_2021_2026'], ascending=True)
areas['gp_shortage_percentile'] = percentile_rank(areas['forecast_gp_per_1000_65plus'], ascending=False)
areas['gp_distance_percentile'] = percentile_rank(areas['km_to_nearest_gp'], ascending=True)
areas['aged_care_shortage_percentile'] = percentile_rank(areas['forecast_aged_care_per_1000_65plus'], ascending=False)
areas['aged_care_distance_percentile'] = percentile_rank(areas['km_to_nearest_aged_care'], ascending=True)
areas['hospital_shortage_percentile'] = percentile_rank(areas['forecast_hospital_per_1000_65plus'], ascending=False)
areas['hospital_distance_percentile'] = percentile_rank(areas['km_to_nearest_hospital'], ascending=True)
areas['pharmacy_shortage_percentile'] = percentile_rank(areas['forecast_pharmacy_per_1000_65plus'], ascending=False)
areas['pharmacy_distance_percentile'] = percentile_rank(areas['km_to_nearest_pharmacy'], ascending=True)
areas['assistance_need_percentile'] = percentile_rank(areas['need_assistance_65plus_rate'], ascending=True)
areas['transport_gap_percentile'] = percentile_rank(areas['transport_access_score'], ascending=False)
areas['disadvantage_percentile'] = percentile_rank(areas['seifa_irsd_score'], ascending=False)
areas['connectedness_gap_percentile'] = percentile_rank(areas['community_connectedness_score'], ascending=False)
areas['wellbeing_gap_percentile'] = percentile_rank(areas['wellbeing_access_score'], ascending=False)
for column in PRESSURE_WEIGHTS:
    areas[column] = areas[column].fillna(50)
areas['service_pressure_score'] = sum(areas[col] * w for col, w in PRESSURE_WEIGHTS.items()).round(2)
areas['pressure_intensity_percentile'] = percentile_rank(areas['service_pressure_score'], ascending=True).round(2)
areas['pressure_intensity_rank'] = areas['service_pressure_score'].rank(method='dense', ascending=False).astype('Int64')
areas['pop_at_risk_score'] = (areas['service_pressure_score'] * np.log1p(areas['forecast_pop_65plus_2026'].astype(float))).round(2)
areas['pop_at_risk_rank'] = areas['pop_at_risk_score'].rank(method='dense', ascending=False).astype('Int64')
areas['priority_percentile'] = percentile_rank(areas['pop_at_risk_score'], ascending=True).round(2)
areas['priority_category'] = pd.cut(areas['priority_percentile'], bins=[-np.inf, 25, 65, 90, np.inf], labels=['Low', 'Moderate', 'High', 'Very High'], include_lowest=True).astype(str)

reason_labels = {
    'growth_pressure_percentile': 'Fast forecast ageing growth',
    'gp_shortage_percentile': 'Low projected GP access',
    'gp_distance_percentile': 'Long distance to nearest GP',
    'aged_care_shortage_percentile': 'Low projected aged-care capacity',
    'aged_care_distance_percentile': 'Long distance to nearest aged-care service',
    'hospital_shortage_percentile': 'Low projected hospital access',
    'hospital_distance_percentile': 'Long distance to nearest hospital',
    'pharmacy_shortage_percentile': 'Low projected pharmacy access',
    'pharmacy_distance_percentile': 'Long distance to nearest pharmacy',
    'assistance_need_percentile': 'High older-resident assistance need',
    'transport_gap_percentile': 'Limited public transport access',
    'disadvantage_percentile': 'Higher socio-economic disadvantage',
    'connectedness_gap_percentile': 'Lower community connectedness',
}
contribution_columns = []
reason_lookup = {}
for col, w in PRESSURE_WEIGHTS.items():
    c = 'contribution_' + col.replace('_percentile', '')
    areas[c] = (areas[col] * w).round(2)
    contribution_columns.append(c)
    reason_lookup[c] = reason_labels[col]

def pressure_reasons(row):
    ranked = sorted([(c, row[c]) for c in contribution_columns if pd.notna(row[c])], key=lambda item: item[1], reverse=True)
    reasons = [reason_lookup[c] for c, _ in ranked[:2]]
    return pd.Series((reasons + [''])[:2])
areas[['primary_pressure_reason', 'secondary_pressure_reason']] = areas.apply(pressure_reasons, axis=1)

# Clusters
cluster_features = ['growth_pressure_percentile', 'gp_shortage_percentile', 'gp_distance_percentile', 'aged_care_shortage_percentile', 'hospital_distance_percentile', 'pharmacy_distance_percentile', 'assistance_need_percentile', 'transport_gap_percentile', 'disadvantage_percentile', 'connectedness_gap_percentile']
areas['cluster_id'] = fit_area_clusters(areas, cluster_features, cluster_count=5, seed=RANDOM_SEED)
cluster_profiles = areas.groupby('cluster_id')[cluster_features + ['service_pressure_score', 'pop_at_risk_score', 'pop_65plus_2021']].mean().round(2).reset_index()
cluster_profiles['sa2_count'] = areas.groupby('cluster_id')['sa2_code'].count().values

def label_cluster(row):
    growth, gp, gp_dist = row['growth_pressure_percentile'], row['gp_shortage_percentile'], row['gp_distance_percentile']
    aged_care = row['aged_care_shortage_percentile']
    hospital_dist = row['hospital_distance_percentile']
    pharmacy_dist = row['pharmacy_distance_percentile']
    transport = row['transport_gap_percentile']
    assistance, disadvantage, connectedness = row['assistance_need_percentile'], row['disadvantage_percentile'], row['connectedness_gap_percentile']
    if growth >= 65 and (gp >= 55 or gp_dist >= 55 or transport >= 55):
        return 'Fast-ageing service pressure areas'
    if gp >= 75 or gp_dist >= 75:
        return 'Primary-care access shortage areas'
    if aged_care >= 75 and growth < 65:
        return 'Aged-care capacity pressure areas'
    if hospital_dist >= 75 or pharmacy_dist >= 75:
        return 'Acute and pharmacy access pressure areas'
    if transport >= 75:
        return 'Transport-limited access areas'
    if assistance >= 65 or disadvantage >= 65 or connectedness >= 65:
        return 'High-support vulnerable communities'
    return 'Mixed service pressure areas'
cluster_profiles['cluster_label'] = cluster_profiles.apply(label_cluster, axis=1)
dup = cluster_profiles['cluster_label'].duplicated(keep=False)
if dup.any():
    cluster_profiles.loc[dup, 'cluster_label'] = cluster_profiles.loc[dup, 'cluster_label'] + ' - profile ' + cluster_profiles.loc[dup, 'cluster_id'].astype(str)
areas = areas.merge(cluster_profiles[['cluster_id', 'cluster_label']], on='cluster_id', how='left')

# Diagnostics
best_pipeline = fitted_estimators[best_estimator]
perm = permutation_importance(best_pipeline, training_features, target_growth, scoring='neg_mean_absolute_error', n_repeats=2, random_state=RANDOM_SEED)
permutation_importance_table = pd.DataFrame({'feature': training_features.columns, 'importance_mean_mae_reduction': perm.importances_mean, 'importance_std': perm.importances_std, 'estimator': best_estimator}).sort_values('importance_mean_mae_reduction', ascending=False).reset_index(drop=True)
correlation_rows = []
for col in training_features.columns:
    if col == 'remoteness_area':
        continue
    vals = pd.to_numeric(training_features[col], errors='coerce')
    if vals.notna().sum() > 5 and vals.std(skipna=True) > 0:
        corr = np.corrcoef(vals.fillna(vals.median()), target_growth)[0, 1]
        correlation_rows.append({'feature': col, 'absolute_correlation_with_target': abs(corr), 'correlation_with_target': corr, 'target': 'growth_65plus_2016_2021'})
correlation_diagnostics = pd.DataFrame(correlation_rows).sort_values('absolute_correlation_with_target', ascending=False)

# Plots
plt.figure(figsize=(9,5)); validation_summary.sort_values('cv_mae_mean').plot(x='estimator', y='cv_mae_mean', kind='bar', legend=False, ax=plt.gca()); plt.ylabel('Cross-validated MAE'); plt.xlabel('Estimator'); plt.title('Model validation: 5-fold MAE'); plt.xticks(rotation=35, ha='right'); save_plot('model_validation_mae.png')
plt.figure(figsize=(6,6)); plt.scatter(backtest['pop_65plus_2021'], backtest['predicted_pop_65plus_2021'], alpha=.65); amin=min(backtest['pop_65plus_2021'].min(), backtest['predicted_pop_65plus_2021'].min()); amax=max(backtest['pop_65plus_2021'].max(), backtest['predicted_pop_65plus_2021'].max()); plt.plot([amin,amax],[amin,amax]); plt.xlabel('Actual 2021 65+ population'); plt.ylabel('Predicted 2021 65+ population'); plt.title('Temporal back-test: actual vs predicted 2021'); save_plot('temporal_backtest_actual_vs_predicted.png')
plt.figure(figsize=(9,5)); coverage_summary.set_index('historical_coverage')['sa2_count'].plot(kind='bar'); plt.ylabel('Number of SA2s'); plt.xlabel('Historical coverage'); plt.title('Historical coverage tiers'); plt.xticks(rotation=30, ha='right'); save_plot('historical_coverage.png')
plt.figure(figsize=(8,5)); areas['forecast_growth_2021_2026'].dropna().hist(bins=30); plt.xlabel('Forecast 2021-2026 65+ growth'); plt.ylabel('Number of SA2s'); plt.title('Distribution of forecast 65+ growth'); save_plot('forecast_growth_distribution.png')
plt.figure(figsize=(8,5)); areas['priority_category'].value_counts().reindex(['Low','Moderate','High','Very High']).plot(kind='bar'); plt.ylabel('Number of SA2s'); plt.xlabel('Priority category'); plt.title('Population-adjusted priority categories'); plt.xticks(rotation=0); save_plot('priority_category_distribution.png')
top_15=areas.sort_values('pop_at_risk_score', ascending=False).head(15); plt.figure(figsize=(9,7)); plt.barh(top_15['sa2_name'], top_15['pop_at_risk_score']); plt.xlabel('Population-adjusted priority score'); plt.ylabel('SA2'); plt.title('Top 15 priority areas'); plt.gca().invert_yaxis(); save_plot('top_15_priority_areas.png')
plt.figure(figsize=(8,5)); plt.scatter(areas['pop_65plus_2021'], areas['service_pressure_score'], alpha=.65); plt.xlabel('2021 population aged 65+'); plt.ylabel('Pressure intensity score'); plt.title('Pressure intensity versus older-population size'); save_plot('population_size_vs_pressure.png')
plt.figure(figsize=(9,5)); cluster_profiles.sort_values('cluster_id').plot(x='cluster_label', y='sa2_count', kind='bar', legend=False, figsize=(9,5)); plt.ylabel('Number of SA2s'); plt.xlabel('Cluster profile'); plt.title('Cluster profile sizes'); plt.xticks(rotation=35, ha='right'); save_plot('cluster_profile_sizes.png')
plt.figure(figsize=(9,5)); permutation_importance_table.head(12).sort_values('importance_mean_mae_reduction').plot(x='feature', y='importance_mean_mae_reduction', kind='barh', legend=False, figsize=(9,5)); plt.xlabel('Permutation importance, MAE reduction'); plt.ylabel('Feature'); plt.title('Permutation importance for selected estimator'); save_plot('permutation_importance.png')

# Notes and outputs
def make_quality_flag(row):
    flags = [row['historical_coverage']]
    if row['historical_coverage'] == 'current_year_only_2021': flags.append('new_or_changed_2021_boundary')
    if row.get('age_band_gap_abs_2021', 0) > 0: flags.append('age_band_gap_abs_perturbation')
    if row.get('small_population_caution', False): flags.append('small_population_under_50')
    if row.get('gp_desert', False): flags.append('distance_confirmed_gp_desert')
    if row.get('zero_aged_care_500plus_elderly', False): flags.append('zero_aged_care_500plus_elderly')
    flags.append('lone_person_household_proxy')
    return '|'.join(flags)
areas['data_quality_flag'] = areas.apply(make_quality_flag, axis=1)
areas['experimental_forecast_flag'] = True
base_notes = pd.Series(
    np.select(
        [
            areas['historical_coverage'].eq('complete_2011_2016_2021'),
            areas['historical_coverage'].eq('partial_2016_2021'),
            areas['historical_coverage'].eq('current_year_only_2021'),
        ],
        [
            'Regression ensemble forecast using complete 2011, 2016 and 2021 population history.',
            'Regression ensemble forecast using 2016 and 2021 population history; confidence reduced because 2011 is unavailable.',
            'New or changed 2021 SA2 boundary. Forecast uses regression-assisted fallback and should be interpreted with lower confidence.',
        ],
        default='Insufficient historical population data.',
    ),
    index=areas.index,
    dtype='object',
)

areas['forecast_notes'] = base_notes.astype(str) + ' GP access flag uses nearest-GP distance rather than raw GP count to reduce SA2 boundary artefacts.'

areas.loc[areas['small_population_caution'], 'forecast_notes'] = (
    areas.loc[areas['small_population_caution'], 'forecast_notes'].astype(str)
    + ' Small population (<50 older residents); pressure intensity may be driven by zero-service ratios rather than absolute demand.'
)

aged_care_note = (
    ' Zero aged-care places should be read with nearest-aged-care distance: '
    'under 3km suggests neighbouring-SA2 access or boundary artefact; over 10km suggests a stronger access gap.'
)

areas.loc[aged_care_zero_mask, 'forecast_notes'] = (
    areas.loc[aged_care_zero_mask, 'forecast_notes'].astype(str) + aged_care_note
)

wollert_mask = areas['sa2_name'].astype(str).str.contains('Wollert', case=False, na=False)
wollert_caveat = (
    ' Top-ranked partial-history SA2s with Medium confidence, including Wollert, should be interpreted '
    'as directional growth-corridor indicators rather than precise point forecasts.'
)

areas.loc[wollert_mask, 'forecast_notes'] = (
    areas.loc[wollert_mask, 'forecast_notes'].astype(str) + wollert_caveat
)

top_10_sanity_check = areas.sort_values('pop_at_risk_score', ascending=False).head(10)[['sa2_code','sa2_name','lga_name','historical_coverage','pop_65plus_2021','growth_65plus_2011_2016','growth_65plus_2016_2021','forecast_growth_2021_2026','forecast_pop_65plus_2026','service_pressure_score','pop_at_risk_score','pop_at_risk_rank','km_to_nearest_gp','gp_desert','forecast_confidence','primary_pressure_reason']].copy()

aged_care_zero_spot_check = areas.loc[
    aged_care_zero_mask,
    [
        'sa2_code', 'sa2_name', 'lga_name', 'remoteness_area',
        'pop_65plus_2021', 'forecast_pop_65plus_2026',
        'aged_care_places', 'aged_care_facility_count',
        'km_to_nearest_aged_care',
        'aged_care_distance_category',
        'aged_care_nearby_boundary_artifact_likely',
        'aged_care_distance_confirmed_gap',
        'service_pressure_score', 'pop_at_risk_score', 'pop_at_risk_rank',
        'priority_category', 'forecast_confidence',
    ]
].sort_values('km_to_nearest_aged_care', ascending=False).copy()

aged_care_distance_summary = pd.DataFrame(
    [
        {
            'category': 'under_3km_likely_boundary_or_neighbouring_sa2_access',
            'sa2_count': int((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] < 3).sum()),
        },
        {
            'category': 'between_3_and_10km_moderate_access_pressure',
            'sa2_count': int(((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] >= 3) & (areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] <= 10)).sum()),
        },
        {
            'category': 'over_10km_likely_real_gap',
            'sa2_count': int((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] > 10).sum()),
        },
        {
            'category': 'missing_distance',
            'sa2_count': int(areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'].isna().sum()),
        },
    ]
)

aged_care_distance_summary['share_of_zero_aged_care_500plus_sa2s_percent'] = (
    aged_care_distance_summary['sa2_count'] / max(int(aged_care_zero_mask.sum()), 1) * 100
).round(2)

aged_care_distance_summary.loc[len(aged_care_distance_summary)] = {
    'category': 'total_zero_aged_care_places_500plus_elderly',
    'sa2_count': int(aged_care_zero_mask.sum()),
    'share_of_zero_aged_care_500plus_sa2s_percent': 100.0,
}

output_columns = [
    'sa2_code','sa2_name','lga_name','remoteness_area','pop_65plus_2011','pop_65plus_2016','pop_65plus_2021','pop_65_74_2011','pop_65_74_2016','pop_65_74_2021','pop_75_84_2011','pop_75_84_2016','pop_75_84_2021','pop_85plus_2011','pop_85plus_2016','pop_85plus_2021','gp_count','gp_clinic_count','health_service_count','aged_care_places','aged_care_facility_count','hospital_count','pharmacy_count','community_health_service_count','km_to_nearest_gp','km_to_nearest_hospital','km_to_nearest_aged_care','km_to_nearest_pharmacy','gp_data_year','aged_care_data_year','health_service_data_year','need_assistance_65plus_count','need_assistance_65plus_rate','lone_person_household_pct','seifa_irsd_score','seifa_irsd_decile','seifa_irsad_score','seifa_irsad_decile','transport_access_score','wellbeing_access_score','community_connectedness_score','median_age_2021','population_density_2021','pop_65plus_2021_band_sum','age_band_gap_2021','historical_coverage','forecast_method','forecast_confidence','selected_estimator_ensemble','best_estimator_cv_mae','best_estimator_cv_rmse','best_estimator_cv_r2','model_growth_prediction','trend_growth_estimate','forecast_growth_2021_2026','model_disagreement','forecast_uncertainty','forecast_growth_low','forecast_growth_high','forecast_pop_65plus_2026_low','forecast_pop_65plus_2026_expected','forecast_pop_65plus_2026_high','forecast_pop_65plus_2026','age_weighted_demand_2021','forecast_age_weighted_demand_2026','current_gp_per_1000_65plus','forecast_gp_per_1000_65plus','current_aged_care_per_1000_65plus','forecast_aged_care_per_1000_65plus','current_hospital_per_1000_65plus','forecast_hospital_per_1000_65plus','current_pharmacy_per_1000_65plus','forecast_pharmacy_per_1000_65plus','current_community_health_per_1000_65plus','forecast_community_health_per_1000_65plus','gp_gap_to_state_benchmark','aged_care_gap_to_state_benchmark','hospital_gap_to_state_benchmark','pharmacy_gap_to_state_benchmark','below_state_gp_rate','below_state_aged_care_rate','gp_desert','growth_pressure_percentile','gp_shortage_percentile','gp_distance_percentile','aged_care_shortage_percentile','aged_care_distance_percentile','hospital_shortage_percentile','hospital_distance_percentile','pharmacy_shortage_percentile','pharmacy_distance_percentile','assistance_need_percentile','transport_gap_percentile','disadvantage_percentile','connectedness_gap_percentile','service_pressure_score','pressure_intensity_percentile','pressure_intensity_rank','pop_at_risk_score','pop_at_risk_rank','priority_percentile','priority_category','primary_pressure_reason','secondary_pressure_reason','cluster_id','cluster_label','small_population_caution','zero_gp_500plus_elderly','zero_aged_care_500plus_elderly','aged_care_distance_category','aged_care_nearby_boundary_artifact_likely','aged_care_distance_confirmed_gap','data_quality_flag','experimental_forecast_flag','forecast_notes'
]
output_columns = [c for c in output_columns if c in areas.columns]
forecast_results = areas[output_columns].copy()
priority_areas = forecast_results.sort_values(['pop_at_risk_score','service_pressure_score'], ascending=False).head(50)

quality_rows = [
    {'metric':'rows','value':len(areas),'notes':'SA2 rows processed'},
    {'metric':'unique_sa2_codes','value':areas['sa2_code'].nunique(),'notes':'Should match row count'},
    {'metric':'duplicate_sa2_codes','value':int(areas['sa2_code'].duplicated().sum()),'notes':'Should be 0'},
    {'metric':'training_rows','value':len(training_features),'notes':'Rows used for regression training'},
    {'metric':'training_feature_count','value':training_features.shape[1],'notes':'Includes demographic, service, distance, SEIFA, transport and connectedness features'},
    {'metric':'cross_validation_folds','value':5,'notes':'KFold split count'},
    {'metric':'selected_estimator_ensemble','value':' + '.join(selected_estimators),'notes':'Top three estimators by 5-fold CV MAE'},
    {'metric':'best_estimator_cv_mae','value':round(best_mae,5),'notes':'Growth-rate units'},
    {'metric':'best_estimator_cv_rmse','value':round(best_rmse,5),'notes':'Growth-rate units'},
    {'metric':'best_estimator_cv_r2','value':round(best_r2,5),'notes':'Cross-validated R-squared'},
    {'metric':'temporal_backtest_mae_people','value':round(backtest_mae_people,2),'notes':'OOF temporal back-test against actual 2021 65+ population'},
    {'metric':'temporal_backtest_rmse_people','value':round(backtest_rmse_people,2),'notes':'OOF temporal back-test against actual 2021 65+ population'},
    {'metric':'distance_confirmed_gp_deserts','value':int(areas['gp_desert'].sum()),'notes':'gp_count=0 and nearest GP >10km'},
]
for label, rate in state_rates.items():
    quality_rows.append({'metric':f'state_{label}_per_1000_65plus','value':round(rate,4),'notes':'Weighted state benchmark'})
for tier, count in areas['historical_coverage'].value_counts().items():
    quality_rows.append({'metric':f'historical_coverage_{tier}','value':int(count),'notes':'Historical coverage tier'})
for cat, count in areas['priority_category'].value_counts().items():
    quality_rows.append({'metric':f'priority_category_{cat}','value':int(count),'notes':'Population-adjusted priority category'})
quality_rows.extend([
    {'metric':'age_band_gap_rows_2021','value':int((areas['age_band_gap_abs_2021']>0).sum()),'notes':'Expected ABS perturbation issue'},
    {'metric':'small_population_caution_rows','value':int(areas['small_population_caution'].sum()),'notes':'Older population under 50'},
    {'metric':'distance_confirmed_gp_desert_rows','value':int(areas['gp_desert'].sum()),'notes':'GP count zero and nearest GP >10km'},
    {'metric':'zero_aged_care_500plus_elderly_rows','value':int(areas['zero_aged_care_500plus_elderly'].sum()),'notes':'Capacity-gap signal or source limitation'},
    {'metric':'aged_care_zero_places_under_3km_rows','value':int((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] < 3).sum()),'notes':'Likely neighbouring-SA2 access or boundary artefact'},
    {'metric':'aged_care_zero_places_3_to_10km_rows','value':int(((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] >= 3) & (areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] <= 10)).sum()),'notes':'Moderate local aged-care access pressure'},
    {'metric':'aged_care_zero_places_over_10km_rows','value':int((areas.loc[aged_care_zero_mask, 'km_to_nearest_aged_care'] > 10).sum()),'notes':'Stronger candidate for genuine aged-care access gap'},
])
for c in forecast_results.columns:
    n = int(forecast_results[c].isna().sum())
    if n > 0:
        quality_rows.append({'metric':f'nulls_{c}','value':n,'notes':'Null count in final output'})

data_quality_summary = pd.DataFrame(quality_rows)

forecast_results.to_csv(OUTPUT_DIR/'forecast_results_sa2_v4_1.csv', index=False)
priority_areas.to_csv(OUTPUT_DIR/'forecast_priority_areas_top50_v4_1.csv', index=False)
data_quality_summary.to_csv(OUTPUT_DIR/'forecast_data_quality_summary_v4_1.csv', index=False)
validation_summary.to_csv(OUTPUT_DIR/'forecast_model_validation_v4_1.csv', index=False)
permutation_importance_table.to_csv(OUTPUT_DIR/'forecast_permutation_importance_v4_1.csv', index=False)
correlation_diagnostics.to_csv(OUTPUT_DIR/'forecast_correlation_diagnostics_v4_1.csv', index=False)
cluster_profiles.to_csv(OUTPUT_DIR/'forecast_cluster_profiles_v4_1.csv', index=False)
backtest.to_csv(OUTPUT_DIR/'forecast_temporal_backtest_v4_1.csv', index=False)
remoteness_validation.to_csv(OUTPUT_DIR/'forecast_remoteness_validation_v4_1.csv', index=False)
top_10_sanity_check.to_csv(OUTPUT_DIR/'forecast_top10_sanity_check_v4_1.csv', index=False)
aged_care_zero_spot_check.to_csv(OUTPUT_DIR/'aged_care_zero_places_distance_spot_check_v4_1.csv', index=False)
aged_care_distance_summary.to_csv(OUTPUT_DIR/'aged_care_zero_places_distance_summary_v4_1.csv', index=False)

print('v4.1 complete')
print('Source:', SOURCE_FILE)
print('Rows:', len(forecast_results), 'Columns:', len(forecast_results.columns))
print('Selected ensemble:', ' + '.join(selected_estimators))
print('Best CV MAE:', round(best_mae, 5), 'Best CV R2:', round(best_r2, 5))
print('Temporal backtest MAE people:', round(backtest_mae_people, 2))
print('Distance-confirmed GP deserts:', int(areas['gp_desert'].sum()))
print(priority_areas[['sa2_code','sa2_name','pop_65plus_2021','pop_at_risk_score','pop_at_risk_rank','priority_category','km_to_nearest_gp','gp_desert']].head(5).to_string(index=False))
