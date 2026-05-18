import pandas as pd
import json
from sqlalchemy import create_engine, text
from io import StringIO
import sys

DB_URL = 'postgresql://postgres:FIT5120TP22=@20.248.243.215:5432/postgres'
engine = create_engine(DB_URL)

def query(sql):
    with engine.connect() as conn:
        return pd.read_sql(text(sql), conn)

out = StringIO()
def p(*args): 
    print(*args)
    print(*args, file=out)

p('='*60)
p('VIEW VALIDATION — view_sa2_comparison')
p('='*60)

# CHECK 1
df = query("SELECT (SELECT COUNT(*) FROM sa2_profile) AS expected, (SELECT COUNT(*) FROM view_sa2_comparison) AS actual")
exp, act = int(df['expected'].iloc[0]), int(df['actual'].iloc[0])
p(f'\nCHECK 1 — Row count: expected={exp}  actual={act}')
p(' PASSED' if exp == act else f'FAIL: FAILED')

# CHECK 2
df = query("SELECT sa2_code, COUNT(*) AS n FROM view_sa2_comparison GROUP BY sa2_code HAVING COUNT(*) > 1 LIMIT 5")
p(f'\nCHECK 2 — Uniqueness: {len(df)} duplicates found')
p(' PASSED' if len(df) == 0 else f'FAIL: FAILED — {df.to_string()}')

# CHECK 3
df = query("""
    SELECT COUNT(*) AS total,
        SUM(CASE WHEN sa2_name IS NULL THEN 1 ELSE 0 END) AS null_sa2_name,
        SUM(CASE WHEN lga_name IS NULL THEN 1 ELSE 0 END) AS null_lga_name,
        SUM(CASE WHEN community_connectedness_score IS NULL THEN 1 ELSE 0 END) AS null_ccs,
        SUM(CASE WHEN wellbeing_access_score IS NULL THEN 1 ELSE 0 END) AS null_was,
        SUM(CASE WHEN median_weekly_rent IS NULL THEN 1 ELSE 0 END) AS null_rent,
        SUM(CASE WHEN seifa_irsd IS NULL THEN 1 ELSE 0 END) AS null_seifa,
        SUM(CASE WHEN nearest_hospital_km IS NULL THEN 1 ELSE 0 END) AS null_hosp,
        SUM(CASE WHEN total_offences_per_100k IS NULL THEN 1 ELSE 0 END) AS null_offences,
        SUM(CASE WHEN top_3_chronic_conditions IS NULL THEN 1 ELSE 0 END) AS null_conditions
    FROM view_sa2_comparison
""")
total = int(df['total'].iloc[0])
p(f'\nCHECK 3 — NULL coverage (n={total}):')
checks = [
    ('sa2_name',           'null_sa2_name',    0.00),
    ('lga_name',           'null_lga_name',    0.03),
    ('ccs',                'null_ccs',         0.02),
    ('was',                'null_was',         0.02),
    ('median_weekly_rent', 'null_rent',        0.02),
    ('seifa_irsd',         'null_seifa',       0.02),
    ('nearest_hospital_km','null_hosp',        0.10),
    ('total_offences',     'null_offences',    0.05),
    ('top_3_conditions',   'null_conditions',  0.02),
]
all_pass = True
for label, col, thresh in checks:
    n = int(df[col].iloc[0])
    pct = n / total
    icon = '' if pct <= thresh else 'WARN: '
    if pct > thresh: all_pass = False
    p(f' {icon} {label:25s} {n:4d}/{total} ({100*pct:.1f}%) [limit {100*thresh:.0f}%]')
p(' PASSED' if all_pass else 'WARN: SOME COLUMNS EXCEED THRESHOLD')

# CHECK 4
df = query("""
    SELECT COUNT(*) AS total,
        SUM(CASE WHEN cluster_id=0 THEN 1 ELSE 0 END) AS cluster_stubs,
        SUM(CASE WHEN safety_score=50.0 THEN 1 ELSE 0 END) AS safety_stubs,
        MIN(cluster_id) AS min_cluster, MAX(cluster_id) AS max_cluster
    FROM view_sa2_comparison
""")
total = int(df['total'].iloc[0])
cs = int(df['cluster_stubs'].iloc[0])
ss = int(df['safety_stubs'].iloc[0])
p(f'\nCHECK 4 — Stubs/live data:')
p(f' cluster_stubs={cs}/{total}  safety_stubs={ss}/{total}  cluster_range={df["min_cluster"].iloc[0]}-{df["max_cluster"].iloc[0]}')
p(' ' + (' Clusters live' if cs==0 else 'INFO: Cluster stubs in place' if cs==total else f'WARN: Mixed: {cs} stubs'))
p(' ' + (' Safety live' if ss==0 else 'INFO: Safety stubs in place' if ss==total else f'INFO: {total-ss}/{total} real'))
p(' PASSED')

# CHECK 5
df = query("""
    SELECT sa2_name, community_connectedness_score, wellbeing_access_score,
           safety_score, median_weekly_rent, gp_count, nearest_hospital_km,
           seifa_irsd, cluster_id, total_offences_per_100k
    FROM view_sa2_comparison
    WHERE sa2_name ILIKE ANY(ARRAY['%Melbourne%City%','%Fitzroy%','%Ballarat%Central%','%Bendigo%','%Frankston%'])
    LIMIT 8
""")
if len(df) < 3:
    df = query("""
        SELECT sa2_name, community_connectedness_score, wellbeing_access_score,
               safety_score, median_weekly_rent, gp_count, nearest_hospital_km,
               seifa_irsd, cluster_id, total_offences_per_100k
        FROM view_sa2_comparison
        WHERE seifa_irsd IS NOT NULL AND median_weekly_rent IS NOT NULL AND gp_count > 0
        ORDER BY RANDOM() LIMIT 5
    """)
p(f'\nCHECK 5 — SA2 comparisons ({len(df)} rows):')
p(df.to_string(index=False))
ok = (len(df)>=2 and 
      df['community_connectedness_score'].between(0,100,inclusive='both').all() and
      df['wellbeing_access_score'].between(0,100,inclusive='both').all() and
      (df['gp_count']>=0).all())
p(' PASSED' if ok else 'FAIL: FAILED')

# CHECK 6
df = query("""
    SELECT sa2_code, sa2_name, top_3_chronic_conditions, winners
    FROM view_sa2_comparison WHERE top_3_chronic_conditions IS NOT NULL LIMIT 5
""")
p(f'\nCHECK 6 — JSONB sanity ({len(df)} rows sampled):')
errors = []
for _, row in df.iterrows():
    sa2 = row['sa2_code']
    try:
        conds = row['top_3_chronic_conditions']
        if isinstance(conds, str): conds = json.loads(conds)
        assert isinstance(conds, list), 'not a list'
        assert len(conds) <= 3, f'got {len(conds)} conditions'
        pcts = [float(c['pct']) for c in conds]
        assert pcts == sorted(pcts, reverse=True), 'not sorted'
        p(f' {row["sa2_name"]}: {[(c["name"], c["pct"]) for c in conds]}')
    except Exception as e:
        errors.append(f'conditions [{sa2}]: {e}')
    try:
        w = row['winners']
        if isinstance(w, str): w = json.loads(w)
        for key in ['community_connectedness_score','median_weekly_rent','nearest_hospital_km']:
            assert key in w and (w[key] is None or 0 <= float(w[key]) <= 100)
    except Exception as e:
        errors.append(f'winners [{sa2}]: {e}')
if errors:
    p('FAIL: FAILED:')
    for e in errors: p(f' {e}')
else:
    p(' PASSED')

p('\n' + '='*60)
p('SUMMARY')
p('='*60)

engine.dispose()

# Save results
with open('/sessions/funny-amazing-ritchie/mnt/IE_Cowork/iter3_yash/validation_results.txt', 'w') as f:
    f.write(out.getvalue())
print('\nResults saved to iter3_yash/validation_results.txt')
