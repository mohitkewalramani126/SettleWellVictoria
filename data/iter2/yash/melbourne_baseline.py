"""Compute Greater Melbourne service baselines for the health gap finder.

Output: data/processed/11_metro_baseline_metrics.csv with columns:
    metric_key, metric_label, metro_avg_value, unit

Baselines:
    gp_per_1000_over_65        - GP count per 1,000 over-65s
    hospital_count_per_sa2     - hospitals per SA2 in Greater Melbourne
    pharmacy_count_per_sa2     - pharmacies per SA2
    aged_care_places_per_1000  - residential places per 1,000 over-65s

Greater Melbourne is identified by SA4 codes 201-214 (ASGS 2021).

Owner: Yash. This is a scaffold - fill in the read/aggregate once the
SA4 lookup is confirmed.
"""

from pathlib import Path

OUT_PATH = Path("data/processed/11_metro_baseline_metrics.csv")
GREATER_MELB_SA4_CODES = [str(c) for c in range(201, 215)]


def load_facility_counts():
    # TODO: read 4_facility_locations_inserts.csv, group by sa2_code
    raise NotImplementedError("Yash to implement")


def load_population():
    # TODO: read 0_sa2_profile_base.csv, keep sa2_code + population_65_plus
    raise NotImplementedError("Yash to implement")


def filter_metro(df_with_sa2):
    # TODO: join through correspondence to keep only SA2s in
    # Greater Melbourne SA4s. Falls back to SA3 prefix if SA4 not present.
    raise NotImplementedError("Yash to implement")


def main():
    facilities = filter_metro(load_facility_counts())
    population = filter_metro(load_population())

    # TODO: compute the four metrics, write CSV.
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    print(f"would write {OUT_PATH}")


if __name__ == "__main__":
    main()
