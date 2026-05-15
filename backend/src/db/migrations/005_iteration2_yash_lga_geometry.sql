-- ============================================================
-- 005_iteration2_yash_lga_geometry.sql
-- Iteration 2 — Yash (MDS), Poplytics TP-22
-- Loads Victorian LGA polygon boundaries for the Iteration 2 map.
-- Reads from /var/lib/postgresql/data_ingest/14_vic_lga_wkt.csv
-- Depends on: lga_dimension being populated (from 001).
-- ============================================================

CREATE EXTENSION IF NOT EXISTS postgis;

DROP TABLE IF EXISTS lga_geometry CASCADE;
DROP TABLE IF EXISTS staging_lga_geom CASCADE;

CREATE TABLE lga_geometry (
    lga_code        VARCHAR(6) PRIMARY KEY REFERENCES lga_dimension(lga_code),
    lga_name        VARCHAR(100) NOT NULL,
    geom            GEOMETRY(MultiPolygon, 4326) NOT NULL,
    geom_simplified GEOMETRY(MultiPolygon, 4326),
    bbox_min_lng    NUMERIC(9,6),
    bbox_min_lat    NUMERIC(9,6),
    bbox_max_lng    NUMERIC(9,6),
    bbox_max_lat    NUMERIC(9,6)
);

CREATE TEMP TABLE staging_lga_geom (
    lga_name_raw  TEXT,
    wkt           TEXT
);

COPY staging_lga_geom (lga_name_raw, wkt)
FROM '/var/lib/postgresql/data_ingest/14_vic_lga_wkt.csv'
DELIMITER ',' CSV HEADER;

WITH stripped AS (
    SELECT
        regexp_replace(lga_name_raw, ' (Shire|Rural City|City|Borough)$', '') AS clean_name,
        ST_Multi(ST_MakeValid(ST_SetSRID(ST_GeomFromText(wkt), 4326))) AS geom
    FROM staging_lga_geom
    WHERE lga_name_raw NOT LIKE '%Unincorporated%'
      AND lga_name_raw NOT LIKE '%(Uninc)%'
),
renamed AS (
    SELECT
        CASE clean_name
            WHEN 'Latrobe'   THEN 'Latrobe (Vic.)'
            WHEN 'Kingston'  THEN 'Kingston (Vic.)'
            WHEN 'Bayside'   THEN 'Bayside (Vic.)'
            WHEN 'Merri-Bek' THEN 'Moreland'
            ELSE clean_name
        END AS lga_name,
        geom
    FROM stripped
),
dissolved AS (
    SELECT lga_name, ST_Multi(ST_Union(geom)) AS geom
    FROM renamed
    GROUP BY lga_name
)
INSERT INTO lga_geometry (
    lga_code, lga_name, geom, geom_simplified,
    bbox_min_lng, bbox_min_lat, bbox_max_lng, bbox_max_lat
)
SELECT
    d.lga_code,
    d.lga_name,
    g.geom,
    ST_Multi(ST_SimplifyPreserveTopology(g.geom, 0.001))::geometry(MultiPolygon, 4326),
    ROUND(ST_XMin(g.geom)::numeric, 6),
    ROUND(ST_YMin(g.geom)::numeric, 6),
    ROUND(ST_XMax(g.geom)::numeric, 6),
    ROUND(ST_YMax(g.geom)::numeric, 6)
FROM dissolved g
JOIN lga_dimension d ON d.lga_name = g.lga_name;

CREATE INDEX idx_lga_geom_full       ON lga_geometry USING GIST (geom);
CREATE INDEX idx_lga_geom_simplified ON lga_geometry USING GIST (geom_simplified);

COMMIT;

SELECT COUNT(*) FROM lga_geometry;

SELECT lga_code, lga_name FROM lga_dimension
WHERE lga_code NOT IN (SELECT lga_code FROM lga_geometry)
  AND lga_code NOT IN ('29799','29499')