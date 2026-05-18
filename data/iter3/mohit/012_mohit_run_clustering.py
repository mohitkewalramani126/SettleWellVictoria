"""
SettleWell Victoria — Area Clustering Pipeline
Iteration 3 | Mohit Kewalramani (MAI) | Poplytics TP-22
Epic 3.4 AC3.4.2

Converted from mohit_clustering_pipeline.ipynb to a standalone script.
Run on the VM with: python3 run_clustering.py

Requirements: pip3 install scikit-learn sqlalchemy psycopg2-binary matplotlib pandas numpy
"""

import pandas as pd
import numpy as np
import matplotlib
matplotlib.use('Agg')  # non-interactive backend (no display needed on VM)
import matplotlib.pyplot as plt
import matplotlib.cm as cm
import json
import warnings
import os
warnings.filterwarnings('ignore')

from sklearn.preprocessing import StandardScaler
from sklearn.cluster import KMeans
from sklearn.decomposition import PCA
from sklearn.metrics import silhouette_score, adjusted_rand_score
from sklearn.cluster import AgglomerativeClustering
from sqlalchemy import create_engine, text

# -------------------------------------------------------
# CONFIG
# -------------------------------------------------------
DB_URL   = 'postgresql:///settlewell' # peer auth on VM (no credentials needed)
OUT_DIR  = os.path.dirname(os.path.abspath(__file__))  # save outputs next to this script
K_FINAL  = 6

engine = create_engine(DB_URL)

def query(sql):
    with engine.connect() as conn:
        return pd.read_sql(text(sql), conn)

print('=' * 60)
print('SettleWell — Area Clustering Pipeline')
print('=' * 60)

# -------------------------------------------------------
# STEP 1: Load features from DB
# -------------------------------------------------------
print('\n[1/7] Loading features from database...')
df_raw = query("""
    SELECT
        p.sa2_code,
        p.sa2_name,
        p.centroid_lat,
        p.centroid_lng,
        cs.community_connectedness_score       AS ccs,
        cs.wellbeing_access_score              AS was,
        COALESCE(cs.transport_frequency_score, 50) AS transport_score,
        p.seifa_irsd,
        am.median_weekly_rent,
        am.rent_to_pension_ratio,
        CASE WHEN p.population_65_plus > 0
             THEN COALESCE(fc.gp_count, 0)::numeric * 1000 / p.population_65_plus
             ELSE 0 END                        AS gp_per_1000,
        COALESCE(acm.aged_care_places_per_1000, 0) AS aged_care_per_1000,
        COALESCE(sm.total_offences_per_100k, 0) AS total_offences_per_100k,
        p.volunteering_rate,
        p.lone_person_household_pct
    FROM sa2_profile p
    JOIN community_scores cs ON cs.sa2_code = p.sa2_code
    LEFT JOIN affordability_metrics am ON am.sa2_code = p.sa2_code
    LEFT JOIN aged_care_metrics acm ON acm.sa2_code = p.sa2_code
    LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
    LEFT JOIN safety_metrics sm ON sm.lga_code = slm.lga_code
    LEFT JOIN (
        SELECT sa2_code,
               COUNT(*) FILTER (WHERE facility_type = 'gp') AS gp_count
        FROM facility_locations GROUP BY sa2_code
    ) fc ON fc.sa2_code = p.sa2_code
    WHERE cs.community_connectedness_score IS NOT NULL
      AND cs.wellbeing_access_score IS NOT NULL
""")
print(f' Loaded {len(df_raw)} SA2s')
print(df_raw[['ccs','was','seifa_irsd','median_weekly_rent','gp_per_1000']].describe().round(2).to_string())

# -------------------------------------------------------
# STEP 2: Feature selection and scaling
# -------------------------------------------------------
print('\n[2/7] Scaling features...')
FEATURE_COLS = [
    'ccs', 'was', 'transport_score', 'seifa_irsd',
    'median_weekly_rent', 'rent_to_pension_ratio',
    'gp_per_1000', 'aged_care_per_1000', 'total_offences_per_100k',
    'volunteering_rate', 'lone_person_household_pct'
]

df_feat = df_raw[['sa2_code', 'sa2_name', 'centroid_lat', 'centroid_lng'] + FEATURE_COLS].copy()
df_feat[FEATURE_COLS] = df_feat[FEATURE_COLS].fillna(df_feat[FEATURE_COLS].median())

X = df_feat[FEATURE_COLS].values
scaler = StandardScaler()
X_scaled = scaler.fit_transform(X)
print(f' Feature matrix: {X_scaled.shape}')

# PCA for visualisation
pca = PCA()
pca.fit(X_scaled)
cumvar = np.cumsum(pca.explained_variance_ratio_)
n80 = int(np.argmax(cumvar >= 0.80)) + 1
print(f' Components for 80% variance: {n80}')
print(f' Clustering in original feature space (not PCA space)')

pca2 = PCA(n_components=2)
X_pca2 = pca2.fit_transform(X_scaled)
df_feat['pca1'] = X_pca2[:, 0]
df_feat['pca2'] = X_pca2[:, 1]

fig, axes = plt.subplots(1, 2, figsize=(14, 5))
axes[0].bar(range(1, len(pca.explained_variance_ratio_)+1), pca.explained_variance_ratio_, color='steelblue')
axes[0].set_xlabel('Principal Component'); axes[0].set_ylabel('Explained Variance Ratio')
axes[0].set_title('PCA — Individual Variance per Component')
axes[1].plot(range(1, len(cumvar)+1), cumvar, 'o-', color='seagreen')
axes[1].axhline(0.80, color='red', linestyle='--', label='80% threshold')
axes[1].set_xlabel('Number of Components'); axes[1].set_ylabel('Cumulative Explained Variance')
axes[1].set_title('PCA — Cumulative Variance'); axes[1].legend()
plt.tight_layout()
plt.savefig(os.path.join(OUT_DIR, 'pca_explained_variance.png'), dpi=150)
plt.close()
print(' Saved: pca_explained_variance.png')

# -------------------------------------------------------
# STEP 3: Elbow + Silhouette analysis
# -------------------------------------------------------
print('\n[3/7] Elbow + Silhouette analysis (k=3 to k=10)...')
K_RANGE = range(3, 11)
inertias, sil_scores = [], []
for k in K_RANGE:
    km = KMeans(n_clusters=k, random_state=42, n_init=20)
    labels = km.fit_predict(X_scaled)
    inertias.append(km.inertia_)
    sil = silhouette_score(X_scaled, labels)
    sil_scores.append(sil)
    print(f' k={k}: inertia={km.inertia_:.1f}, silhouette={sil:.4f}')

best_k_sil = list(K_RANGE)[int(np.argmax(sil_scores))]
print(f' Best silhouette at k={best_k_sil} (score={max(sil_scores):.4f})')
print(f' Using k={K_FINAL} (Master Plan spec: 5–8 clusters)')

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(14, 5))
ax1.plot(list(K_RANGE), inertias, 'o-', color='steelblue')
ax1.axvline(K_FINAL, color='red', linestyle='--', label=f'k={K_FINAL} selected')
ax1.set_xlabel('k'); ax1.set_ylabel('Inertia'); ax1.set_title('Elbow Method'); ax1.legend()
ax2.plot(list(K_RANGE), sil_scores, 'o-', color='seagreen')
ax2.axvline(K_FINAL, color='red', linestyle='--', label=f'k={K_FINAL} selected')
ax2.set_xlabel('k'); ax2.set_ylabel('Mean Silhouette'); ax2.set_title('Silhouette Analysis'); ax2.legend()
plt.tight_layout()
plt.savefig(os.path.join(OUT_DIR, 'elbow_silhouette.png'), dpi=150)
plt.close()
print(' Saved: elbow_silhouette.png')

# -------------------------------------------------------
# STEP 4: Fit final k-means model
# -------------------------------------------------------
print(f'\n[4/7] Fitting k-means (k={K_FINAL}, n_init=20, random_state=42)...')
km_final = KMeans(n_clusters=K_FINAL, random_state=42, n_init=20)
raw_labels = km_final.fit_predict(X_scaled)  # 0-indexed

# Re-index clusters by mean CCS descending so cluster 1 = highest CCS
df_feat['raw_cluster'] = raw_labels
mean_ccs = df_feat.groupby('raw_cluster')['ccs'].mean().sort_values(ascending=False)
rank_map = {raw: rank+1 for rank, raw in enumerate(mean_ccs.index)}
df_feat['cluster_id'] = df_feat['raw_cluster'].map(rank_map)

final_sil = silhouette_score(X_scaled, df_feat['cluster_id'])
print(f' Inertia: {km_final.inertia_:.2f}')
print(f' Silhouette: {final_sil:.4f}')
print(' SA2 counts per cluster:')
print(df_feat['cluster_id'].value_counts().sort_index().to_string())

colors = cm.tab10(np.linspace(0, 0.6, K_FINAL))
fig, ax = plt.subplots(figsize=(10, 7))
for i, cid in enumerate(sorted(df_feat['cluster_id'].unique())):
    mask = df_feat['cluster_id'] == cid
    ax.scatter(df_feat.loc[mask, 'pca1'], df_feat.loc[mask, 'pca2'],
               s=30, alpha=0.6, color=colors[i], label=f'Cluster {cid}')
ax.set_xlabel(f'PC1 ({pca2.explained_variance_ratio_[0]*100:.1f}% variance)')
ax.set_ylabel(f'PC2 ({pca2.explained_variance_ratio_[1]*100:.1f}% variance)')
ax.set_title('k-means Clusters in PCA Space (Victorian SA2s)')
ax.legend(title='Cluster')
plt.tight_layout()
plt.savefig(os.path.join(OUT_DIR, 'cluster_pca_scatter.png'), dpi=150)
plt.close()
print(' Saved: cluster_pca_scatter.png')

# -------------------------------------------------------
# STEP 5: Cluster profiles and labelling
# -------------------------------------------------------
print('\n[5/7] Building cluster profiles and labels...')
df_profiles = df_feat.groupby('cluster_id')[FEATURE_COLS].mean().round(2)
df_profiles['sa2_count'] = df_feat['cluster_id'].value_counts().sort_index()
print(df_profiles.to_string())

# Labels assigned by CCS rank (cluster 1 = highest CCS)
CLUSTER_LABELS = {
    1: ('Urban core, vibrant community, premium rent',
        'Inner Melbourne and major urban SA2s with the highest community activity, excellent health services, and walkable amenities — at a cost. Rent is typically above 90% of the single pension.'),
    2: ('Inner-suburban, good services, moderate cost',
        'Established suburbs within 20 km of the CBD. Strong GP and pharmacy access, active community organisations, and reasonable affordability relative to cluster 1.'),
    3: ('Regional hub, solid access, affordable',
        'Mid-sized regional cities like Ballarat, Bendigo, and Geelong. Reliable health access, good community infrastructure, and rent well within pension range.'),
    4: ('Outer suburban, growing, mixed services',
        'Growth corridor SA2s on the urban fringe. Younger communities with developing infrastructure. GP access improving but still below inner-suburban average. Good value for money.'),
    5: ('Regional town, limited services, low cost',
        'Smaller Victorian towns with basic services but limited specialist health access. Strong volunteering culture. Very affordable rent — typically below 70% of the pension.'),
    6: ('Rural and remote, sparse services, very affordable',
        'Remote and very remote areas with minimal health infrastructure. Strong community connection through volunteering. Rent is very affordable but services require significant travel.')
}

df_feat['cluster_label'] = df_feat['cluster_id'].map({k: v[0] for k, v in CLUSTER_LABELS.items()})

print('\nCluster assignments:')
for cid in sorted(CLUSTER_LABELS.keys()):
    label, _ = CLUSTER_LABELS[cid]
    n = (df_feat['cluster_id'] == cid).sum()
    mean_ccs_val = df_profiles.loc[cid, 'ccs']
    print(f' Cluster {cid} ({n} SA2s, mean CCS={mean_ccs_val:.1f}): {label}')

# -------------------------------------------------------
# STEP 6: Validation — ARI vs Ward's hierarchical
# -------------------------------------------------------
print('\n[6/7] Validating with hierarchical clustering (Ward\'s linkage)...')
hclust = AgglomerativeClustering(n_clusters=K_FINAL, linkage='ward')
h_labels = hclust.fit_predict(X_scaled)

ari = adjusted_rand_score(df_feat['cluster_id'].values - 1, h_labels)
print(f"  Adjusted Rand Index (k-means vs Ward's): {ari:.4f}")
if ari > 0.50:
    print(f' PASS — ARI > 0.50, cluster structure is real')
elif ari > 0.30:
    print(f' WARN — ARI moderate ({ari:.3f}), some method disagreement')
else:
    print(f' FAIL — ARI low ({ari:.3f}), review k selection')

print('\n  Spot-check known areas:')
spot_check = ['Footscray','Fitzroy','Ballarat','Bendigo','Swan Hill',
              'Traralgon','Geelong','Frankston','Mildura','Melbourne']
for name in spot_check:
    matches = df_feat[df_feat['sa2_name'].str.contains(name, case=False, na=False)]
    for _, row in matches.head(2).iterrows():
        print(f"    {row['sa2_name']}: Cluster {row['cluster_id']} — {row['cluster_label'][:45]}...")

# -------------------------------------------------------
# STEP 7: Export
# -------------------------------------------------------
print('\n[7/7] Exporting results...')

# Export 1: cluster_profiles.json (for Leticia)
cluster_profiles_json = []
for cid in sorted(CLUSTER_LABELS.keys()):
    label, desc = CLUSTER_LABELS[cid]
    mask = df_feat['cluster_id'] == cid
    profile = {col: round(float(df_feat.loc[mask, col].mean()), 2) for col in FEATURE_COLS}
    cluster_profiles_json.append({
        'cluster_id': cid,
        'cluster_label': label,
        'cluster_description': desc,
        'sa2_count': int(mask.sum()),
        'mean_features': profile
    })

json_path = os.path.join(OUT_DIR, 'cluster_profiles.json')
with open(json_path, 'w') as f:
    json.dump(cluster_profiles_json, f, indent=2)
print(f' Saved: cluster_profiles.json')

# Export 2: CSV for manual review
csv_path = os.path.join(OUT_DIR, 'cluster_assignments.csv')
df_feat[['sa2_code','sa2_name','cluster_id','cluster_label','ccs','was']].to_csv(csv_path, index=False)
print(f' Saved: cluster_assignments.csv')

# Export 3: Write to staging_cluster_assignments in DB
print(' Writing to staging_cluster_assignments...')
try:
    with engine.begin() as conn:
        conn.execute(text("""
            INSERT INTO staging_cluster_assignments (sa2_code, cluster_id, cluster_label)
            SELECT
                unnest(:codes::char(9)[]),
                unnest(:ids::int[]),
                unnest(:labels::text[])
            ON CONFLICT (sa2_code) DO UPDATE
              SET cluster_id      = EXCLUDED.cluster_id,
                  cluster_label   = EXCLUDED.cluster_label,
                  pipeline_run_at = NOW()
        """), {
            'codes':  list(df_feat['sa2_code']),
            'ids':    [int(x) for x in df_feat['cluster_id']],
            'labels': list(df_feat['cluster_label'])
        })
    print(f' Written {len(df_feat)} rows to staging_cluster_assignments')
except Exception as e:
    print(f' DB write failed: {e}')
    print(' Check migration 012 is applied, then re-run.')

print('\n' + '=' * 60)
print('PIPELINE COMPLETE')
print(f' k={K_FINAL} clusters | {len(df_feat)} SA2s | ARI={ari:.3f} | Silhouette={final_sil:.4f}')
print(' Next: run migration 012 second pass to push labels to community_scores')
print(' Hand cluster_profiles.json to Leticia')
print('=' * 60)
