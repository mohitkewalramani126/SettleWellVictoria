# Iteration 2 - Data Pipelines

One folder per pipeline owner. Each folder has a brief plus the scripts
that produce the CSVs the backend will load.

| Folder | Owner | Output |
|---|---|---|
| `sheng/` | Sheng (MDS) | Refreshed rental affordability + current Age Pension rate |
| `yash/`  | Yash (MDS)  | Greater Melbourne service baseline + simplified SA2 boundaries |
| `mohit/` | Mohit (MAI) | Refined Community Connectedness Score + Wellbeing Access Score |

## Conventions

- Source files go in `data/raw/<source>/`.
- Intermediate cleaned files go in `data/interim/`.
- Final CSVs that the backend loader picks up go in `data/processed/`,
  numbered to match the load order in
  [backend/scripts](../../backend/scripts).
- Scripts are runnable from the repo root: `python data/iter2/<owner>/<script>.py`.
- Don't commit large raw downloads. Add the URL + retrieval steps to
  the folder README instead.
