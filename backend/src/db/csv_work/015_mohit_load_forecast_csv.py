"""
016_load_forecast_csv.py
Iteration 3 — Mohit (MAI)

Loads forecast_results_sa2_v4_1.csv into the health_service_forecast table.
Run AFTER 016_mohit_forecast_results.sql has been applied in DBeaver.

Usage:
    python SQLs/016_load_forecast_csv.py
    (run from the IE_Cowork root, or from anywhere — script resolves paths itself)
"""

import os
import sys
import pandas as pd
import psycopg2
from io import StringIO

# ── Config ──────────────────────────────────────────────────────────────────

DB_URL = "host=20.248.243.215 port=5432 dbname=postgres user=postgres password=FIT5120TP22="

SCRIPT_DIR  = os.path.dirname(os.path.abspath(__file__))
CSV_PATH    = os.path.join(
    SCRIPT_DIR, "..",
    "Health_Service_Forecast_Final_v4_1",
    "forecast_outputs_v4_1",
    "forecast_results_sa2_v4_1.csv"
)

TABLE = "health_service_forecast"

# Columns that arrive as True/False strings (or 1/0) in the CSV
BOOL_COLS = [
    "below_state_gp_rate",
    "below_state_aged_care_rate",
    "gp_desert",
    "small_population_caution",
    "zero_gp_500plus_elderly",
    "zero_aged_care_500plus_elderly",
    "aged_care_nearby_boundary_artifact_likely",
    "aged_care_distance_confirmed_gap",
    "experimental_forecast_flag",
]

# ── Load CSV ─────────────────────────────────────────────────────────────────

print(f"Reading CSV: {os.path.normpath(CSV_PATH)}")
if not os.path.exists(CSV_PATH):
    print(f"ERROR: CSV not found at {CSV_PATH}")
    sys.exit(1)

df = pd.read_csv(CSV_PATH, dtype=str)  # read everything as str first
print(f"  {len(df)} rows, {len(df.columns)} columns")

# ── Type coercions ────────────────────────────────────────────────────────────

# Boolean columns: pandas reads 'True'/'False' strings; map to actual booleans
for col in BOOL_COLS:
    if col in df.columns:
        df[col] = df[col].map(
            lambda v: True  if str(v).strip().lower() in ("true", "1", "yes")
                      else (False if str(v).strip().lower() in ("false", "0", "no")
                            else None)
        )

# Replace empty strings with None so they arrive as NULL in Postgres
df = df.where(df.notna() & (df != ""), other=None)

# ── Build COPY payload ────────────────────────────────────────────────────────
# Use COPY FROM STDIN (psycopg2 copy_expert) — fastest path, avoids row-by-row inserts

def pg_value(v):
    """Escape a value for PostgreSQL CSV COPY format."""
    if v is None:
        return "\\N"          # PostgreSQL NULL marker
    if isinstance(v, bool):
        return "TRUE" if v else "FALSE"
    s = str(v)
    # Wrap in quotes if it contains comma, quote, or newline
    if any(c in s for c in (',', '"', '\n', '\r')):
        s = '"' + s.replace('"', '""') + '"'
    return s

print("Building COPY buffer ...")
buf = StringIO()
cols = list(df.columns)
buf.write(",".join(cols) + "\n")
for _, row in df.iterrows():
    buf.write(",".join(pg_value(row[c]) for c in cols) + "\n")
buf.seek(0)

# ── Insert into Postgres ──────────────────────────────────────────────────────

print(f"Connecting to database ...")
try:
    conn = psycopg2.connect(DB_URL)
    conn.autocommit = False
    cur  = conn.cursor()

    copy_sql = f"COPY {TABLE} ({', '.join(cols)}) FROM STDIN WITH (FORMAT CSV, HEADER FALSE, NULL '\\N')"
    print(f"Running COPY into {TABLE} ...")
    cur.copy_expert(copy_sql, buf)

    conn.commit()
    print("  COPY committed.")

    # ── Sanity check ─────────────────────────────────────────────────────────
    cur.execute(f"""
        SELECT
            COUNT(*)                                                         AS total_rows,
            COUNT(*) FILTER (WHERE forecast_confidence = 'High')            AS high_confidence,
            COUNT(*) FILTER (WHERE forecast_confidence = 'Medium')          AS medium_confidence,
            COUNT(*) FILTER (WHERE priority_category   = 'Very High')       AS very_high_priority,
            COUNT(*) FILTER (WHERE gp_desert = TRUE)                        AS gp_deserts,
            COUNT(*) FILTER (WHERE experimental_forecast_flag = TRUE)       AS experimental,
            ROUND(AVG(forecast_growth_2021_2026)::numeric, 3)               AS avg_forecast_growth,
            MIN(pop_at_risk_rank)                                            AS best_rank,
            MAX(pop_at_risk_rank)                                            AS worst_rank
        FROM {TABLE}
    """)
    row = cur.fetchone()
    labels = [
        "total_rows", "high_confidence", "medium_confidence",
        "very_high_priority", "gp_deserts", "experimental",
        "avg_forecast_growth", "best_rank", "worst_rank"
    ]
    print("\n── Sanity check ──────────────────────────────")
    for label, val in zip(labels, row):
        print(f"  {label:<30} {val}")
    print("─────────────────────────────────────────────")

    cur.close()
    conn.close()
    print("\nDone. health_service_forecast is populated.")

except Exception as e:
    print(f"\nERROR: {e}")
    try:
        conn.rollback()
        conn.close()
    except Exception:
        pass
    sys.exit(1)
