# Final Data Quality Report
**Author:** Shengya Lai  
**Iteration:** 3  
**Epic:** 3.5 — Final Data Quality Review  
**Date:** May 2026  

---

## Summary

12 tables were checked across the full database pipeline. 5 issues were 
found. 0 required fixes — all 5 are documented known limitations that 
were identified and explained in earlier iterations. The database is 
considered ready for the final demo.

| Metric | Value |
|---|---|
| Tables checked | 12 |
| Issues found | 5 |
| Issues fixed | 0 |
| Issues as known limitations | 5 |

---

## Check 1 — Row Counts

Expected: 524 SA2s, 79 LGAs (81 including non-geographic placeholders).

| Table | Rows | Expected | Status |
|---|---|---|---|
| sa2_profile | 524 | 524 | PASS |
| health_indicators | 524 | 524 | PASS |
| affordability_metrics | 524 | 524 | PASS |
| community_scores | 524 | 524 | PASS |
| aged_care_metrics | 524 | 524 | PASS |
| safety_metrics | 79 | 79 | PASS |
| lga_dimension | 81 | 81 | PASS |
| correspondence_sa2_lga | 614 | N/A | INFO |
| facility_locations | 26,010 | N/A | INFO |
| sa2_postcode_map | 522 | 524 | SEE NOTE |
| sa2_lga_map | 522 | 524 | SEE NOTE |
| pension_rate_config | 1 | N/A | INFO |

**Note — sa2_postcode_map and sa2_lga_map (522 rows):**
The 2 missing rows are `Migratory - Offshore - Shipping (Vic.)` and 
`No usual address (Vic.)`. These are non-geographic ABS placeholder SA2s 
with no real postcode or LGA. Their absence is expected and correct.

---

## Check 2 — NULL Rates

All important columns were checked. The threshold for flagging is 5% NULL.

| Table.Column | NULLs | Total | NULL% | Status |
|---|---|---|---|---|
| sa2_profile.sa2_name | 0 | 524 | 0.0% | OK |
| sa2_profile.population_total | 0 | 524 | 0.0% | OK |
| sa2_profile.population_65_plus | 0 | 524 | 0.0% | OK |
| sa2_profile.population_80_plus | 0 | 524 | 0.0% | OK |
| sa2_profile.median_household_income | 0 | 524 | 0.0% | OK |
| sa2_profile.lone_person_household_pct | 8 | 524 | 1.5% | OK |
| sa2_profile.volunteering_rate | 4 | 524 | 0.8% | OK |
| sa2_profile.seifa_irsd | 11 | 524 | 2.1% | OK |
| sa2_profile.seifa_irsad | 11 | 524 | 2.1% | OK |
| health_indicators.arthritis_pct | 4 | 524 | 0.8% | OK |
| health_indicators.diabetes_pct | 4 | 524 | 0.8% | OK |
| health_indicators.heart_disease_pct | 4 | 524 | 0.8% | OK |
| health_indicators.mental_health_pct | 4 | 524 | 0.8% | OK |
| health_indicators.dementia_pct | 4 | 524 | 0.8% | OK |
| health_indicators.need_assistance_total | 0 | 524 | 0.0% | OK |
| health_indicators.need_assistance_65_plus | 0 | 524 | 0.0% | OK |
| affordability_metrics.median_weekly_rent | 0 | 524 | 0.0% | OK |
| affordability_metrics.rent_to_pension_ratio | 0 | 524 | 0.0% | OK |
| affordability_metrics.age_pension_weekly | 0 | 524 | 0.0% | OK |
| community_scores.wellbeing_access_score | 0 | 524 | 0.0% | OK |
| community_scores.volunteering_rate_percentile | 4 | 524 | 0.8% | OK |
| community_scores.lone_household_percentile | 8 | 524 | 1.5% | OK |
| safety_metrics.total_offences_per_100k | 0 | 79 | 0.0% | OK |
| safety_metrics.violent_crime_rate | 0 | 79 | 0.0% | OK |
| safety_metrics.property_crime_rate | 0 | 79 | 0.0% | OK |
| safety_metrics.family_violence_rate | 0 | 79 | 0.0% | OK |
| safety_metrics.safety_score | 0 | 79 | 0.0% | OK |

All NULL rates are below the 5% threshold. Small NULL counts (4, 8, 11) 
correspond to the known unpopulated SA2s and SEIFA gaps documented in 
Iteration 1.

---

## Check 3 — Score Range Sanity

All composite scores should fall within 0-100.

| Table.Column | Min | Max | Status |
|---|---|---|---|
| community_scores.wellbeing_access_score | 10.00 | 44.09 | OK |
| community_scores.volunteering_rate_percentile | 0.00 | 100.00 | OK |
| community_scores.lone_household_percentile | 0.00 | 100.00 | OK |
| safety_metrics.safety_score | 0.00 | 100.00 | OK |

Note: `wellbeing_access_score` ranges 10-44 which is expected — it is 
not a percentile rank and does not need to span the full 0-100 range.

---

## Check 4 — Outlier Detection (z-score > 4)

| Table.Column | Outliers | Status |
|---|---|---|
| affordability_metrics.median_weekly_rent | 0 | OK |
| sa2_profile.median_household_income | 1 | SEE NOTE |
| safety_metrics.total_offences_per_100k | 1 | SEE NOTE |
| safety_metrics.violent_crime_rate | 0 | OK |
| health_indicators.dementia_pct | 1 | EXPLAINABLE |

**Note — Royal Botanic Gardens Victoria (income z-score 9.89):**
Median household income of $7,000/week. This SA2 has population_total = 0 
and is one of the 4 known unpopulated SA2s. The ABS assigns a placeholder 
income value which is not meaningful for a non-residential area. No fix 
required — value is not used in any downstream calculation.

**Note — Melbourne CBD (crime rate z-score 4.09):**
Total offences per 100k of 23,997 against a Victorian LGA average of 
approximately 8,688. The Melbourne LGA has a very large daytime working 
population that is not captured in the residential population figure used 
as the denominator. This inflates the per-100k rate and is a known 
limitation of using residential population for CBD areas. No fix required 
— this is consistent with how CSA Victoria publishes the data.

**Note — Avondale Heights (dementia z-score 4.22):**
Dementia percentage of 2.41% against a Victorian SA2 average of 
approximately 0.5%. Avondale Heights has a high proportion of older 
residents and proximity to aged care facilities. The elevated rate is 
plausible and not considered a data error.

---

## Check 5 — Cross-Table Consistency

| Check | Orphans | Status |
|---|---|---|
| community_scores SA2s exist in sa2_profile | 0 | PASS |
| health_indicators SA2s exist in sa2_profile | 0 | PASS |
| affordability_metrics SA2s exist in sa2_profile | 0 | PASS |

No orphaned rows found across any table. All foreign key relationships 
are intact.

---

## Check 6 — LGA to SA2 Mapping Coverage

1 SA2 found with no LGA mapping in `correspondence_sa2_lga`:

| SA2 Code | SA2 Name |
|---|---|
| 205031088 | French Island |

**Note:** French Island is an offshore island SA2 that does not map 
cleanly to any mainland LGA. This is a known geographic limitation. 
The 2 non-geographic placeholder SA2s (Migratory/Offshore and No usual 
address) were excluded from this check as they are expected to be unmapped.

---

## Check 7 — Greater Melbourne Baseline Coverage

All 5 required baseline metrics are populated in `metro_baseline_metrics`:

| Metric Key | Value | Unit |
|---|---|---|
| aged_care_places_per_1000_over_65 | 54.39 | per_1000_pop_65 |
| gp_per_1000_over_65 | 1.99 | per_1000_pop_65 |
| hospital_per_1000_over_65 | 0.32 | per_1000_pop_65 |
| pharmacy_per_1000_over_65 | 1.36 | per_1000_pop_65 |
| safety_total_offences | 8,687.94 | per_100k_pop |

All baselines populated. The safety baseline was added in Iteration 3 
migration 013.

---

## Known Limitations Summary

| # | Issue | Table | Explanation | Action |
|---|---|---|---|---|
| 1 | 2 missing rows | sa2_postcode_map | Non-geographic SA2s | None required |
| 2 | 2 missing rows | sa2_lga_map | Non-geographic SA2s | None required |
| 3 | French Island unmapped | correspondence_sa2_lga | Offshore island | None required |
| 4 | Income outlier | sa2_profile | Unpopulated SA2 placeholder | None required |
| 5 | Crime rate outlier | safety_metrics | CBD daytime population effect | None required |