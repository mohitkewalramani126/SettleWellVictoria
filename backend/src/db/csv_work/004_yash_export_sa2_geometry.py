#!/usr/bin/env python3
# =====================================================================
# 026_export_sa2_geometry.py
#
# Runs LOCALLY. Reads SA2 polygon geometry for Victoria from the ASGS
# 2021 GeoPackage and writes sa2_geometry_staging.csv — ready to be
# uploaded to /var/lib/postgresql/data_ingest/ and loaded by
# 026_load_sa2_geometry.sql.
#
# SOURCE:
#   ../asgs_2021_boundaries/ASGS_2021_Main_Structure_GDA2020.gpkg
#   Layer: SA2_2021_AUST_GDA2020  |  CRS: EPSG:7844 (GDA2020)
#
# OUTPUT:
#   sa2_geometry_staging.csv  (same directory as this script)
#   Columns: sa2_code, geom_wkb, geom_simplified_wkb,
#            bbox_min_lng, bbox_min_lat, bbox_max_lng, bbox_max_lat,
#            centroid_lat, centroid_lng
#
# PREREQUISITES:
#   pip install fiona shapely pyproj
# =====================================================================

import os
import sys
import csv
import fiona
import pyproj
from shapely.geometry import shape, MultiPolygon
from shapely.ops import transform
from shapely.wkb import dumps as wkb_dumps

# ── Configuration ─────────────────────────────────────────────────────
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
GPKG = os.path.join(SCRIPT_DIR, "..", "asgs_2021_boundaries",
                    "ASGS_2021_Main_Structure_GDA2020.gpkg")
LAYER  = "SA2_2021_AUST_GDA2020"
STATE  = "Victoria"
OUTPUT = os.path.join(SCRIPT_DIR, "..", "sa2_geometry_staging.csv")

# Simplification tolerance in degrees (~100 m at Victorian latitudes)
SIMPLIFY_TOLERANCE = 0.001

# ── Coordinate transformer: GDA2020 (EPSG:7844) -> WGS84 (EPSG:4326) ──
transformer = pyproj.Transformer.from_crs("EPSG:7844", "EPSG:4326", always_xy=True)

def to_wgs84(geom):
    return transform(transformer.transform, geom)

def ensure_multipolygon(geom):
    if geom.geom_type == "Polygon":
        return MultiPolygon([geom])
    return geom

# ── Main ──────────────────────────────────────────────────────────────
def main():
    if not os.path.exists(GPKG):
        print(f"ERROR: GeoPackage not found:\n  {GPKG}", file=sys.stderr)
        sys.exit(1)

    written = skipped = 0

    with open(OUTPUT, "w", newline="", encoding="utf-8") as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow([
            "sa2_code",
            "geom_wkb",
            "geom_simplified_wkb",
            "bbox_min_lng", "bbox_min_lat",
            "bbox_max_lng", "bbox_max_lat",
            "centroid_lat", "centroid_lng",
        ])

        with fiona.open(GPKG, layer=LAYER) as src:
            total = len(src)
            print(f"Reading {total} features from '{LAYER}'…")

            for i, feat in enumerate(src, 1):
                props = feat["properties"]

                if props.get("STATE_NAME_2021") != STATE:
                    continue

                sa2_code = props["SA2_CODE_2021"]

                if feat["geometry"] is None:
                    print(f"  SKIP {sa2_code}: null geometry")
                    skipped += 1
                    continue

                # Reproject and normalise to MultiPolygon
                geom_wgs84  = ensure_multipolygon(to_wgs84(shape(feat["geometry"])))
                geom_simple = ensure_multipolygon(
                    geom_wgs84.simplify(SIMPLIFY_TOLERANCE, preserve_topology=True)
                )

                # Bounding box (minx=min_lng, miny=min_lat, maxx=max_lng, maxy=max_lat)
                minx, miny, maxx, maxy = geom_wgs84.bounds
                centroid = geom_wgs84.centroid

                # WKB hex — no special characters, safe in CSV without quoting
                geom_wkb   = wkb_dumps(geom_wgs84,  hex=True, include_srid=False)
                simple_wkb = wkb_dumps(geom_simple, hex=True, include_srid=False)

                writer.writerow([
                    sa2_code,
                    geom_wkb,
                    simple_wkb,
                    round(minx, 6), round(miny, 6),
                    round(maxx, 6), round(maxy, 6),
                    round(centroid.y, 6),
                    round(centroid.x, 6),
                ])
                written += 1

                if written % 100 == 0:
                    print(f"  {written} SA2s written…")

    print()
    print("=" * 50)
    print(f"  Written : {written} SA2s")
    print(f"  Skipped : {skipped}")
    print(f"  Output  : {os.path.abspath(OUTPUT)}")
    print("=" * 50)
    print()
    print("Next steps:")
    print("  1. Copy sa2_geometry_staging.csv to the server:")
    print("       /var/lib/postgresql/data_ingest/sa2_geometry_staging.csv")
    print("  2. Run 026_load_sa2_geometry.sql in DBeaver.")

if __name__ == "__main__":
    main()
