# Safety Score Methodology
**Author:** Shengya Lai  
**Iteration:** 3  
**Epic:** 3.2 — Crime Data Refresh and Safety Scoring Pipeline  
**Date:** May 2026

---

## Overview

This document describes the methodology used to compute the `safety_score` 
column in the `safety_metrics` table. The score provides a standardised, 
comparable measure of relative safety across all 79 Victorian Local Government 
Areas (LGAs).

---

## Data Source

- **Provider:** Crime Statistics Agency (CSA) Victoria  
- **URL:** https://www.crimestatistics.vic.gov.au/crime-statistics/latest-crime-data-by-area  
- **File:** Data_Tables_LGA_Recorded_Offences_Year_Ending_December_2025.xlsx  
- **Table used:** Table 02 — Offences recorded and rate per 100,000 population  
- **Period:** Year ending December 2025  
- **Geographic level:** Local Government Area (LGA)  

---

## Input Columns

The following rate columns from `safety_metrics` are used as inputs:

| Column | Description |
|---|---|
| `total_offences_per_100k` | All offences per 100,000 population across all divisions |
| `violent_crime_rate` | Division A (Crimes against the person) per 100,000 |
| `family_violence_rate` | Offences with FV (Family Violence) flag per 100,000 |
| `property_crime_rate` | Division B (Property and deception offences) per 100,000 |

---

## Formula

```sql
safety_score = 100 - (
    0.50 * PERCENT_RANK(total_offences_per_100k)
  + 0.20 * PERCENT_RANK(violent_crime_rate)
  + 0.20 * PERCENT_RANK(family_violence_rate)
  + 0.10 * PERCENT_RANK(property_crime_rate)
)
```

`PERCENT_RANK()` is computed over all 79 Victorian LGAs using the 
PostgreSQL window function. The result is multiplied by 100 to produce 
a 0-100 scale.

---

## Design Decisions

**Higher score = safer.** The `100 - (...)` inversion ensures that higher 
scores represent safer areas, consistent with the Wellbeing Access Score 
(WAS) and Community Connectedness Score (CCS) used elsewhere in the platform.

**Weighting rationale:**
- `total_offences_per_100k` carries 50% weight as it is the broadest 
  measure of overall crime burden and most directly reflects general safety
- `violent_crime_rate` and `family_violence_rate` each carry 20% as they 
  represent the most serious harm to individuals, particularly relevant for 
  older residents
- `property_crime_rate` carries 10% as it affects quality of life but is 
  less directly harmful to personal safety

**Score location:** `safety_score` is stored in `safety_metrics` rather 
than `community_scores` because it is an LGA-level metric. All other columns 
in `community_scores` are SA2-level. Mohit to confirm if a copy is also 
needed in `community_scores` for the clustering model.

**Exclusions:** The following were excluded from rate calculations per CSA 
methodology:
- Unincorporated Victoria
- Justice institutions and immigration facilities
- Records with unknown geographic location

---

## LGA Name Mapping

CSA Victoria uses slightly different LGA names from the `lga_dimension` 
table. The following mappings were applied during data preparation:

| CSA Name | Database Name |
|---|---|
| Bayside | Bayside (Vic.) |
| Kingston | Kingston (Vic.) |
| Latrobe | Latrobe (Vic.) |
| Merri-bek | Moreland |
| Colac-Otway | Colac Otway |

---

## Results Summary

| Metric | Value |
|---|---|
| Total LGAs | 79 |
| Score range | 0.00 — 100.00 |
| Average score | 50.00 |
| Safest LGA | Queenscliffe (100.00) |
| Least safe LGA | Melbourne (0.00) |

**Top 5 safest LGAs:** Queenscliffe, Golden Plains, Indigo, Surf Coast, Nillumbik  
**Bottom 5 LGAs:** Melbourne, Latrobe (Vic.), Mildura, Northern Grampians, Greater Shepparton

These results are consistent with expectations — inner Melbourne and regional 
areas with known social disadvantage rank lower, while quiet coastal and 
rural LGAs rank higher.

---

## Greater Melbourne Baseline

A population-weighted average total offences per 100,000 was calculated 
across the 31 LGAs classified as the Greater Capital City Statistical Area 
for Melbourne by the ABS. This value is stored in `metro_baseline_metrics` 
under the key `safety_total_offences` and is used by the API to return 
comparison labels such as "32% lower than the Greater Melbourne average".

**Computed baseline:** 8,687.94 offences per 100,000 population

---

## Migration File

`backend/src/db/migrations/010_iteration3_sheng_safety_pipeline.sql`