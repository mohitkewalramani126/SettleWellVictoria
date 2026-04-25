"""Build a simplified SA2 GeoJSON for the Leaflet map.

Reads the ABS ASGS SA2 boundary shapefile, filters to Victoria,
re-projects to EPSG:4326, and writes a simplified GeoJSON ready for
the choropleth.

Output: data/processed/12_sa2_geometry.geojson
        FeatureCollection with one feature per Victorian SA2 and the
        sa2_code in feature.properties.

Owner: Yash. This is a scaffold - fill in the read/simplify once the
shapefile path is confirmed and a tolerance has been picked.
"""

from pathlib import Path

SHAPEFILE_PATH = Path("data/raw/abs/SA2_2021_AUST_GDA2020.shp")
OUT_PATH = Path("data/processed/12_sa2_geometry.geojson")
SIMPLIFY_TOLERANCE_DEG = 0.0008  # roughly 80m at Victoria's latitude


def main():
    # TODO: load shapefile with geopandas, filter STE_NAME21 == 'Victoria',
    # to_crs(4326), simplify(SIMPLIFY_TOLERANCE_DEG, preserve_topology=True),
    # keep only sa2_code + geometry, write to_file(OUT_PATH, driver='GeoJSON').
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    print(f"would write {OUT_PATH}")


if __name__ == "__main__":
    main()
