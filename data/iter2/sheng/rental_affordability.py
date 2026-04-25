"""Refresh affordability_metrics from the latest DFFH rental report.

Output: data/processed/9_affordability_metrics_iter2.csv with columns
matching the affordability_metrics table:
    sa2_code, median_weekly_rent, rent_to_pension_ratio,
    rental_stress_pct, vacancy_rate, age_pension_weekly

Owner: Sheng. This is a scaffold - fill in the read/transform once the
DFFH file is downloaded into data/raw/dffh/.
"""

from pathlib import Path

RAW_DIR = Path("data/raw/dffh")
OUT_PATH = Path("data/processed/9_affordability_metrics_iter2.csv")


def load_rental_report():
    # TODO: read the latest quarterly DFFH rental report (xlsx).
    # Suburbs map to SA2 via data/processed/2_sa2_postcode_map_inserts.csv.
    raise NotImplementedError("Sheng to implement")


def compute_metrics(rental_df, pension_weekly):
    # TODO: produce one row per SA2 with rent_to_pension_ratio computed
    # against the supplied pension rate (read from pension_rate_config).
    raise NotImplementedError("Sheng to implement")


def main():
    rental = load_rental_report()
    pension_weekly = 0.0  # TODO: read from data/processed/10_pension_rate_config.csv
    metrics = compute_metrics(rental, pension_weekly)
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    metrics.to_csv(OUT_PATH, index=False)
    print(f"wrote {OUT_PATH} with {len(metrics)} rows")


if __name__ == "__main__":
    main()
