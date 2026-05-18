"""
020_prepare_population_data.py
Prepares the historical population staging CSV for migration 020.

Processes:
  - 2011 Census B04B (SA2, VIC) -> 65+ age bands
  - 2016 Census G04B (SA2, VIC) -> 65+ age bands
  - 2021 Census G04B (SA2, VIC) -> 65+ age bands
  - 2021 Census G02  (SA2, VIC) -> median age
  - RA_2021_AUST.xlsx + SA1_2021_AUST.xlsx -> SA2 remoteness area
  - SEIFA 2021 xlsx (Table 2 + Table 3) -> IRSD/IRSAD deciles

Output: population_historical_staging.csv

Run from IE_Cowork directory:
  python 020_prepare_population_data.py
"""

import pandas as pd
import openpyxl
import os

BASE = os.path.dirname(os.path.abspath(__file__))

FILES = {
    "b04b_2011": os.path.join(BASE, "2011Census_B04B_VIC_SA2_short.csv"),
    "g04b_2016": os.path.join(BASE, "2016Census_G04B_VIC_SA2.csv"),
    "g04b_2021": os.path.join(BASE, "2021Census_G04B_VIC_SA2.csv"),
    "g02_2021":  os.path.join(BASE, "2021Census_G02_VIC_SA2.csv"),
    "ra_alloc":  os.path.join(BASE, "RA_2021_AUST.xlsx"),
    "sa1_alloc": os.path.join(BASE, "SA1_2021_AUST.xlsx"),
    "seifa":     os.path.join(BASE, "Statistical Area Level 2, Indexes, SEIFA 2021.xlsx"),
}

OUTPUT = os.path.join(BASE, "population_historical_staging.csv")


def extract_age_bands(df, sa2_col):
    """
    From a G04B-style dataframe extract 65+ age bands using _P (persons) totals.
    Returns: sa2_code, pop_65_74, pop_75_84, pop_85plus, pop_65plus
    """
    d = pd.DataFrame()
    d["sa2_code"]  = df[sa2_col].astype(str).str.strip()
    d["pop_65_74"]  = df["Age_yr_65_69_P"] + df["Age_yr_70_74_P"]
    d["pop_75_84"]  = df["Age_yr_75_79_P"] + df["Age_yr_80_84_P"]
    d["pop_85plus"] = (
        df["Age_yr_85_89_P"]
        + df["Age_yr_90_94_P"]
        + df["Age_yr_95_99_P"]
        + df["Age_yr_100_yr_over_P"]
    )
    d["pop_65plus"] = d["pop_65_74"] + d["pop_75_84"] + d["pop_85plus"]
    return d.reset_index(drop=True)


# --- 1. 2011 age bands ---
print("Processing 2011 census age bands...")
b04b = pd.read_csv(FILES["b04b_2011"], dtype={"region_id": str})
pop_2011 = extract_age_bands(b04b, "region_id")
pop_2011 = pop_2011.rename(columns={
    "pop_65_74":  "pop_65_74_2011",
    "pop_75_84":  "pop_75_84_2011",
    "pop_85plus": "pop_85plus_2011",
    "pop_65plus": "pop_65plus_2011",
})
print("  2011 rows: {}".format(len(pop_2011)))


# --- 2. 2016 age bands ---
print("Processing 2016 census age bands...")
g04b_2016 = pd.read_csv(FILES["g04b_2016"], dtype={"SA2_MAINCODE_2016": str})
pop_2016 = extract_age_bands(g04b_2016, "SA2_MAINCODE_2016")
pop_2016 = pop_2016.rename(columns={
    "pop_65_74":  "pop_65_74_2016",
    "pop_75_84":  "pop_75_84_2016",
    "pop_85plus": "pop_85plus_2016",
    "pop_65plus": "pop_65plus_2016",
})
print("  2016 rows: {}".format(len(pop_2016)))


# --- 3. 2021 age bands ---
print("Processing 2021 census age bands...")
g04b_2021 = pd.read_csv(FILES["g04b_2021"], dtype={"SA2_CODE_2021": str})
pop_2021 = extract_age_bands(g04b_2021, "SA2_CODE_2021")
pop_2021 = pop_2021.rename(columns={
    "pop_65_74":  "pop_65_74_2021",
    "pop_75_84":  "pop_75_84_2021",
    "pop_85plus": "pop_85plus_2021",
    "pop_65plus": "pop_65plus_2021_check",
})
print("  2021 rows: {}".format(len(pop_2021)))


# --- 4. G02 median age ---
print("Processing G02 median age...")
g02 = pd.read_csv(FILES["g02_2021"], dtype={"SA2_CODE_2021": str})
g02 = g02[["SA2_CODE_2021", "Median_age_persons"]].copy()
g02 = g02.rename(columns={
    "SA2_CODE_2021":      "sa2_code",
    "Median_age_persons": "median_age_2021",
})
g02["sa2_code"] = g02["sa2_code"].astype(str).str.strip()
print("  G02 rows: {}".format(len(g02)))


# --- 5. SA2 -> Remoteness Area ---
print("Building SA2 -> Remoteness Area mapping...")
sa1_df = pd.read_excel(FILES["sa1_alloc"], dtype=str)
sa1_vic = sa1_df[sa1_df["STATE_CODE_2021"] == "2"][["SA1_CODE_2021", "SA2_CODE_2021"]].copy()

ra_df = pd.read_excel(FILES["ra_alloc"], dtype=str)
ra_vic = ra_df[ra_df["STATE_CODE_2021"] == "2"][["SA1_CODE_2021", "RA_NAME_2021"]].copy()

sa2_ra = sa1_vic.merge(ra_vic, on="SA1_CODE_2021", how="left")
sa2_ra_mode = (
    sa2_ra.groupby("SA2_CODE_2021")["RA_NAME_2021"]
    .agg(lambda x: x.value_counts().index[0])
    .reset_index()
    .rename(columns={"SA2_CODE_2021": "sa2_code", "RA_NAME_2021": "remoteness_area"})
)
non_geo = ["Migratory - Offshore - Shipping (Vic.)", "No usual address (Vic.)"]
sa2_ra_mode = sa2_ra_mode[~sa2_ra_mode["remoteness_area"].isin(non_geo)]
print("  RA mapping rows: {}".format(len(sa2_ra_mode)))


# --- 6. SEIFA deciles ---
print("Extracting SEIFA deciles...")

def read_seifa_table(xlsx_path, sheet_name, index_name):
    wb = openpyxl.load_workbook(xlsx_path, read_only=True, data_only=True)
    ws = wb[sheet_name]
    rows = list(ws.iter_rows(values_only=True))
    data = []
    for row in rows[6:]:
        if row[0] is None:
            continue
        try:
            sa2_code = str(int(row[0])).zfill(9)
        except (ValueError, TypeError):
            continue
        score  = row[3]
        decile = row[6]
        if score is not None and decile is not None:
            data.append({
                "sa2_code":                      sa2_code,
                "seifa_{}_score".format(index_name):  round(float(score), 4),
                "seifa_{}_decile".format(index_name): int(decile),
            })
    wb.close()
    return pd.DataFrame(data)

seifa_irsd  = read_seifa_table(FILES["seifa"], "Table 2", "irsd")
seifa_irsad = read_seifa_table(FILES["seifa"], "Table 3", "irsad")
seifa = seifa_irsd.merge(seifa_irsad, on="sa2_code", how="outer")
print("  SEIFA rows: {}".format(len(seifa)))


# --- 7. Merge all ---
print("Merging datasets...")
df = pop_2021.copy()
df = df.merge(pop_2016,    on="sa2_code", how="left")
df = df.merge(pop_2011,    on="sa2_code", how="left")
df = df.merge(g02,         on="sa2_code", how="left")
df = df.merge(sa2_ra_mode, on="sa2_code", how="left")
df = df.merge(seifa,       on="sa2_code", how="left")


# --- 8. Diagnostics ---
print("\n=== Diagnostics ===")
print("Total rows: {}".format(len(df)))
print("SA2s with no 2016 match (boundary change): {}".format(df["pop_65plus_2016"].isna().sum()))
print("SA2s with no 2011 match (boundary change): {}".format(df["pop_65plus_2011"].isna().sum()))
print("SA2s with no remoteness area: {}".format(df["remoteness_area"].isna().sum()))
print("SA2s with no median age: {}".format(df["median_age_2021"].isna().sum()))
print("SA2s with no SEIFA IRSD decile: {}".format(df["seifa_irsd_decile"].isna().sum()))


# --- 9. Final column order ---
cols = [
    "sa2_code",
    "pop_65plus_2011", "pop_65_74_2011", "pop_75_84_2011", "pop_85plus_2011",
    "pop_65plus_2016", "pop_65_74_2016", "pop_75_84_2016", "pop_85plus_2016",
    "pop_65_74_2021",  "pop_75_84_2021",  "pop_85plus_2021",
    "pop_65plus_2021_check",
    "median_age_2021",
    "remoteness_area",
    "seifa_irsd_score",  "seifa_irsd_decile",
    "seifa_irsad_score", "seifa_irsad_decile",
]
df = df[cols]

# Convert float columns to nullable integers (avoids "867.0" in CSV output)
int_cols = [
    "pop_65plus_2011", "pop_65_74_2011", "pop_75_84_2011", "pop_85plus_2011",
    "pop_65plus_2016", "pop_65_74_2016", "pop_75_84_2016", "pop_85plus_2016",
    "pop_65_74_2021",  "pop_75_84_2021",  "pop_85plus_2021",
    "pop_65plus_2021_check",
    "seifa_irsd_decile", "seifa_irsad_decile",
]
for col in int_cols:
    df[col] = df[col].astype("Int64")  # pandas nullable int, writes as "867" not "867.0"

df.to_csv(OUTPUT, index=False)
print("\nSaved: {}".format(OUTPUT))
print("Rows: {}".format(len(df)))
print("\nSample (first 3 rows):")
print(df.head(3).to_string())
