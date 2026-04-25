"""Recompute Community Connectedness Score and the new Wellbeing Access Score.

Output: data/processed/13_community_scores_iter2.csv with columns
matching community_scores:
    sa2_code, community_connectedness_score, wellbeing_access_score,
    volunteering_rate_percentile, lone_household_percentile,
    community_poi_count, library_count, community_centre_count,
    sports_club_count, church_count, transport_frequency_score

Methodology:
    docs/iter2/mohit/ccs_methodology.md
    docs/iter2/mohit/was_methodology.md

Owner: Mohit. This is a scaffold - fill in once the input frames are
loaded and the weights are finalised in the methodology docs.
"""

from pathlib import Path

OUT_PATH = Path("data/processed/13_community_scores_iter2.csv")


def percentile_rank(series):
    # TODO: use scipy.stats.rankdata or pandas rank(pct=True) * 100
    raise NotImplementedError("Mohit to implement")


def normalise_count(series, cap_at_pct=95):
    # TODO: clip extreme outliers, scale to 0-100
    raise NotImplementedError("Mohit to implement")


def compute_ccs(df):
    # TODO: weighted sum per docs/iter2/mohit/ccs_methodology.md
    raise NotImplementedError("Mohit to implement")


def compute_was(df):
    # TODO: weighted sum per docs/iter2/mohit/was_methodology.md
    raise NotImplementedError("Mohit to implement")


def main():
    # TODO: load sa2_profile, facility_locations, transport scores
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    print(f"would write {OUT_PATH}")


if __name__ == "__main__":
    main()
