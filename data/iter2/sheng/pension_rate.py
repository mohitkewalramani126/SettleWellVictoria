"""Write the current Age Pension rate to a seed CSV for the API.

Output: data/processed/10_pension_rate_config.csv with columns:
    effective_from, household_type, weekly_amount, source_url

The rate is reviewed by Services Australia every March and September.
Update the constants below when the rate changes and re-run.

Owner: Sheng.
"""

from pathlib import Path
import csv
from datetime import date

OUT_PATH = Path("data/processed/10_pension_rate_config.csv")
SOURCE_URL = "https://www.servicesaustralia.gov.au/how-much-age-pension-you-can-get"

# TODO: confirm the current rate before each iteration build.
# The values below are placeholders and MUST be checked against the
# Services Australia page above.
ROWS = [
    {
        "effective_from": date(2026, 3, 20).isoformat(),
        "household_type": "single",
        "weekly_amount":  0.00,
        "source_url":     SOURCE_URL,
    },
    {
        "effective_from": date(2026, 3, 20).isoformat(),
        "household_type": "couple_each",
        "weekly_amount":  0.00,
        "source_url":     SOURCE_URL,
    },
]


def main():
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUT_PATH.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(ROWS[0].keys()))
        writer.writeheader()
        writer.writerows(ROWS)
    print(f"wrote {OUT_PATH} with {len(ROWS)} rows")


if __name__ == "__main__":
    main()
