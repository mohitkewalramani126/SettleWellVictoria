# Mohit - Iteration 2 pipeline

## What this folder produces

1. Refined Community Connectedness Score (CCS) per SA2.
2. New Wellbeing Access Score (WAS) per SA2 - composite of facility
   access, transport frequency and social participation.

Both write back into `community_scores`. The dashboard already reads
that table, so the API change is zero once the values are refreshed.

## Why a refresh

Iteration 1 used a single Option A formula with a sensible-but-crude
weighting. Iteration 2 layers in:

- normalised POI density (community POIs, libraries, community centres)
- transport frequency score (PTV GTFS)
- social participation proxies from G18

The methodology document lives at
[docs/iter2/mohit/ccs_methodology.md](../../../docs/iter2/mohit/ccs_methodology.md)
(scaffold added in Step 6).

## Outputs

| Path | Loads into |
|---|---|
| `data/processed/13_community_scores_iter2.csv` | `community_scores` (UPSERT by sa2_code) |

## Run

```
python data/iter2/mohit/community_scores.py
```
