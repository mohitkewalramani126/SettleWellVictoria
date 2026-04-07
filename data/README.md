# ABS Census SA2 Base Table - Iteration 1

## Overview

This component produces the **ABS-only SA2 base table for Victoria** for Iteration 1 of the project.

It covers the Census demand-side foundation only, using the following ABS datasets:

- **G01**
- **G18**
- **G20**
- **VOLWP**
- **HHCD**

The output is a **single analytical table at SA2 level**, designed to support downstream backend, frontend, and scoring work.

---

## Ownership

| Item | Value |
|---|---|
| **Owner** | Sheng (MDS) |
| **Iteration** | Iteration 1 |
| **Primary key** | `sa2_code` |
| **Grain** | One row per Victorian SA2 |
| **Coverage** | Victoria only |
| **Census year** | 2021 |

---

## Purpose

The purpose of this pipeline is to:

- download and clean the assigned ABS Census datasets
- standardise them to a common SA2 structure
- join them into one SA2-level analytical base table
- generate a data quality report
- provide a clean handoff for downstream integration

This table is intended to support:

- backend/database schema work
- frontend dashboard integration
- score methodology design
- later multi-source integration

---

## Scope

### In scope

- ABS Census **G01**
- ABS Census **G18**
- ABS Census **G20**
- ABS Census **VOLWP**
- ABS Census **HHCD**
- Victoria-only filtering
- SA2-level standardisation
- one-row-per-SA2 join
- data quality reporting
- missing/suppressed value flagging

### Out of scope

The following are **not included** in this pipeline:

- SEIFA
- GEN Aged Care
- rental affordability
- crime
- OpenStreetMap POIs
- ABS shapefiles
- spatial joins
- Community Connectedness Score
- Wellbeing Access Score

These are handled elsewhere in the team workflow.

---

## Source Datasets

| Dataset | Purpose |
|---|---|
| **G01** | Population by age, median household income, core demographic structure |
| **G18** | Need-for-assistance counts |
| **G20** | Long-term health condition counts |
| **VOLWP** | Volunteering counts and participation |
| **HHCD** | Household composition, including lone-person households |

---

## Deliverables

The pipeline produces the following files:

| File name | Description |
|---|---|
| `abs_sa2_base.csv` | Main ABS-only SA2 analytical table |
| `abs_sa2_base.parquet` | Parquet version for efficient downstream use |
| `abs_data_dictionary.csv` | Column definitions, source mapping, derivation notes |
| `abs_data_quality_report.md` | Row counts, join checks, completeness, anomalies, suppression summary |

---

## Output Data Contract

### Table grain

- **One row per Victorian SA2**

### Primary key

- `sa2_code`

### Join rule

All source tables are standardised and joined at SA2 level using `sa2_code`.

### Reproducibility rule

Running the same scripts on the same raw source files should produce identical outputs.

### Missing and suppressed values

Missing and suppressed values are **flagged, not silently dropped**.

Where required:

- numeric fields use null for unavailable values
- companion flag fields indicate quality state

Suggested flag values:

- `ok`
- `missing`
- `suppressed`
- `derived_from_partial`

---

## Proposed Output Schema

### Identity and metadata fields

| Column name | Description | Source |
|---|---|---|
| `sa2_code` | SA2 code, unique row key | Join key |
| `sa2_name` | SA2 area name | Reference |
| `state_name` | State name, expected to be Victoria | Derived |
| `asgs_edition` | ASGS edition used | Derived |
| `census_year` | Census year | Derived |

### Population fields

| Column name | Description | Source |
|---|---|---|
| `population_total` | Total population | G01 |
| `population_0_14` | Population aged 0 to 14 | G01 |
| `population_15_24` | Population aged 15 to 24 | G01 |
| `population_25_44` | Population aged 25 to 44 | G01 |
| `population_45_64` | Population aged 45 to 64 | G01 |
| `population_65_79` | Population aged 65 to 79 | G01 |
| `population_80_plus` | Population aged 80 and over | G01 |
| `population_65_plus` | Population aged 65 and over | G01, derived |

### Income fields

| Column name | Description | Source |
|---|---|---|
| `median_household_income` | Median weekly household income | G01 |

### Household composition fields

| Column name | Description | Source |
|---|---|---|
| `household_total` | Total households | HHCD or G01 depending on source layout |
| `lone_person_household_count` | Count of lone-person households | HHCD |
| `lone_person_household_pct` | Lone-person households as a percentage of total households | HHCD, derived |

### Volunteering fields

| Column name | Description | Source |
|---|---|---|
| `volunteer_count` | Count of people doing voluntary work | VOLWP |
| `volunteering_rate` | Volunteer count as a percentage of relevant population | VOLWP, derived |

### Health condition fields

| Column name | Description | Source |
|---|---|---|
| `arthritis_count` | Count of people with arthritis | G20 |
| `asthma_count` | Count of people with asthma | G20 |
| `diabetes_count` | Count of people with diabetes | G20 |
| `heart_disease_count` | Count of people with heart disease | G20 |
| `mental_health_condition_count` | Count of people with mental health condition | G20 |
| `stroke_count` | Count of people with stroke | G20 |
| `kidney_disease_count` | Count of people with kidney disease | G20 |
| `lung_condition_count` | Count of people with lung condition | G20 |
| `dementia_count` | Count of people with dementia | G20 |

### Need-for-assistance fields

| Column name | Description | Source |
|---|---|---|
| `need_assistance_total` | Total count of people needing assistance | G18 |
| `need_assistance_0_14` | Need-for-assistance count, age 0 to 14 | G18 |
| `need_assistance_15_24` | Need-for-assistance count, age 15 to 24 | G18 |
| `need_assistance_25_44` | Need-for-assistance count, age 25 to 44 | G18 |
| `need_assistance_45_64` | Need-for-assistance count, age 45 to 64 | G18 |
| `need_assistance_65_79` | Need-for-assistance count, age 65 to 79 | G18 |
| `need_assistance_80_plus` | Need-for-assistance count, age 80 and over | G18 |

---

## Data Quality Fields

| Column name | Description |
|---|---|
| `g01_record_found` | Whether a G01 record was found for the SA2 |
| `g18_record_found` | Whether a G18 record was found for the SA2 |
| `g20_record_found` | Whether a G20 record was found for the SA2 |
| `volwp_record_found` | Whether a VOLWP record was found for the SA2 |
| `hhcd_record_found` | Whether an HHCD record was found for the SA2 |
| `row_completeness_pct` | Percentage of required fields available for the SA2 |

---

## Field-Level Quality Flags

These flags should be used for important metrics where missingness or suppression may affect interpretation.

| Column name | Description | Example values |
|---|---|---|
| `median_household_income_flag` | Quality flag for income field | `ok`, `missing`, `suppressed`, `derived_from_partial` |
| `lone_person_household_count_flag` | Quality flag for lone-person household count | `ok`, `missing`, `suppressed`, `derived_from_partial` |
| `volunteer_count_flag` | Quality flag for volunteer count | `ok`, `missing`, `suppressed`, `derived_from_partial` |
| `arthritis_count_flag` | Quality flag for arthritis count | `ok`, `missing`, `suppressed`, `derived_from_partial` |
| `diabetes_count_flag` | Quality flag for diabetes count | `ok`, `missing`, `suppressed`, `derived_from_partial` |
| `need_assistance_total_flag` | Quality flag for need-for-assistance total | `ok`, `missing`, `suppressed`, `derived_from_partial` |

---

## Quality Checks

The data quality report should include at minimum:

- row counts per raw dataset
- row counts after Victoria filtering
- number of unique SA2 codes per dataset
- expected number of Victorian SA2s
- join success rate
- duplicate key checks
- number of SA2s with complete vs partial coverage
- missing value summary
- suppressed value summary
- anomalies encountered during cleaning
- derivation notes for calculated fields

---

## Integration Notes

| Topic | Decision |
|---|---|
| **Join key for downstream integration** | `sa2_code` |
| **Shared table scope** | ABS-only demand-side census indicators |
| **Naming approach** | Use simple, backend-friendly field names where possible |
| **Downstream consumers** | Backend, frontend, scoring, later integration |
| **Overlap prevention** | This pipeline excludes SEIFA, aged care, rental, POIs, shapefiles, and spatial joins |

---

## Project Structure

```text
project/
├── data/
│   ├── raw/
│   │   └── abs/
│   ├── interim/
│   └── processed/
│   └── README.md
├── notebooks/
├── src/
├── outputs/
│   ├── abs_sa2_base.csv
│   ├── abs_sa2_base.parquet
│   ├── abs_data_dictionary.csv
│   └── abs_data_quality_report.md
├── README.md