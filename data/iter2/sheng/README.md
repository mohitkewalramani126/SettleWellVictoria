# Sheng - Iteration 2 pipeline

## What this folder produces

1. Refreshed `affordability_metrics` CSV with the latest median weekly
   rent and rent-to-pension ratio per SA2.
2. A small `pension_rate_config` seed CSV with the current single-person
   Age Pension rate (the calculator uses this as the default income).

Both feed Epic 2.2 - Rental Affordability Calculator.

## Sources

- DFFH Rental Report (quarterly): `data/raw/dffh/rental_report_<quarter>.xlsx`
- Services Australia Age Pension page (rate updates twice a year):
  https://www.servicesaustralia.gov.au/how-much-age-pension-you-can-get

## Outputs

| Path | Loads into |
|---|---|
| `data/processed/9_affordability_metrics_iter2.csv` | `affordability_metrics` (UPSERT by sa2_code) |
| `data/processed/10_pension_rate_config.csv` | `pension_rate_config` |

## Carry-over from Iteration 1

The Age Pension default in Iteration 1 used a stale rate. The first job
of this pipeline is to set the correct current rate before Epic 2.2
goes live.

## Run

```
python data/iter2/sheng/rental_affordability.py
python data/iter2/sheng/pension_rate.py
```
