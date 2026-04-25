# Yash - Iteration 2 pipeline

## What this folder produces

1. Greater Melbourne service baseline. One row per metric (GP per 1k
   over-65s, hospital count, pharmacy count, aged-care places per 1k
   over-65s) with the metro average, used by Epic 2.3 to compare each
   SA2 to a baseline.
2. Simplified SA2 polygon GeoJSON for the interactive map. Geometry is
   pre-simplified so the choropleth payload stays light enough for
   older devices on regional internet.

## Sources

- ABS ASGS SA2 boundary shapefile (already in `data/raw/abs/`).
- Existing `facility_locations` and `aged_care_metrics` from Iter 1 for
  the metro baseline calculation.

## Outputs

| Path | Loads into |
|---|---|
| `data/processed/11_metro_baseline_metrics.csv` | `metro_baseline_metrics` |
| `data/processed/12_sa2_geometry.geojson` | `sa2_geometry` (via ogr2ogr or psycopg + ST_GeomFromGeoJSON) |

## Notes for the map pipeline

- Simplify with a tolerance that keeps regional SA2s readable but cuts
  vertex count to under ~40 per polygon for the average area. Tune
  per-zoom if needed.
- Project to EPSG:4326 (Leaflet expects WGS84).
- Keep the original geometry too. The simplified version is for the
  client; the full version stays server-side for any spatial query.

## Run

```
python data/iter2/yash/melbourne_baseline.py
python data/iter2/yash/sa2_geometry.py
```
