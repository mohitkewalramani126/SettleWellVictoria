// Epic 2.4 - Interactive Victoria Map
//
// GET /api/map/lga-boundaries
//   GeoJSON FeatureCollection of LGA polygons. Reads lga_geometry which
//   is loaded by Yash's migration 005. If the table is missing the
//   endpoint returns 503 with a helpful message rather than crashing.
//
// GET /api/map/layer/:layer
//   Per-LGA value for the chosen choropleth layer. SA2-grain metrics
//   are aggregated to LGA via correspondence_sa2_lga, weighted by
//   population_ratio so larger SA2s pull the LGA average towards them.
//   layer = isolation | affordability | health-gap.
//
// GET /api/map/facilities?bbox=lng1,lat1,lng2,lat2&types=gp,pharmacy
//   Facility points within the supplied bounding box. Defaults to
//   Greater Melbourne if bbox is omitted. Hard caps at 500 points.

const db = require('../db');

const ALLOWED_LAYERS = ['isolation', 'affordability', 'health-gap', 'aged-care', 'seifa'];
const ALLOWED_FACILITY_TYPES = [
  'hospital', 'gp', 'pharmacy', 'aged_care',
  'community_health', 'library', 'community_centre',
  'sports_club', 'church',
];

async function getLgaBoundaries(req, res, next) {
  try {
    const result = await db.query(
      `SELECT lga_code, lga_name,
              ST_AsGeoJSON(geom_simplified)::json AS geometry,
              bbox_min_lng, bbox_min_lat, bbox_max_lng, bbox_max_lat
       FROM lga_geometry
       ORDER BY lga_name`
    );

    const features = result.rows.map(row => ({
      type: 'Feature',
      properties: {
        lga_code: row.lga_code,
        lga_name: row.lga_name,
        bbox: [
          parseFloat(row.bbox_min_lng), parseFloat(row.bbox_min_lat),
          parseFloat(row.bbox_max_lng), parseFloat(row.bbox_max_lat),
        ],
      },
      geometry: row.geometry,
    }));

    res.json({
      type: 'FeatureCollection',
      features,
    });
  } catch (err) {
    if (err.code === '42P01') {   // undefined_table
      return res.status(503).json({
        error: 'LGA boundaries are not loaded yet. Run migration 005.',
      });
    }
    next(err);
  }
}

async function getLayerValues(req, res, next) {
  try {
    const layer = req.params.layer;
    if (!ALLOWED_LAYERS.includes(layer)) {
      return res.status(400).json({
        error: `layer must be one of: ${ALLOWED_LAYERS.join(', ')}`,
      });
    }

    const sql = layerSql(layer);
    const result = await db.query(sql);

    const values = result.rows.map(row => ({
      lga_code: row.lga_code,
      value:    row.value == null ? null : Math.round(parseFloat(row.value) * 100) / 100,
    }));

    const numeric = values
      .map(v => v.value)
      .filter(v => v != null && Number.isFinite(v));

    res.json({
      layer,
      direction:   layerDirection(layer),
      unit:        layerUnit(layer),
      label:       layerLabel(layer),
      min:         numeric.length ? Math.min(...numeric) : null,
      max:         numeric.length ? Math.max(...numeric) : null,
      values,
    });
  } catch (err) {
    next(err);
  }
}

function layerSql(layer) {
  if (layer === 'isolation') {
    return `
      SELECT c.lga_code,
             SUM(cs.community_connectedness_score * c.population_ratio)
             / NULLIF(SUM(c.population_ratio), 0) AS value
      FROM correspondence_sa2_lga c
      JOIN community_scores cs ON cs.sa2_code = c.sa2_code
      WHERE cs.community_connectedness_score IS NOT NULL
      GROUP BY c.lga_code
      ORDER BY c.lga_code
    `;
  }
  if (layer === 'affordability') {
    return `
      SELECT c.lga_code,
             SUM(am.median_weekly_rent * c.population_ratio)
             / NULLIF(SUM(c.population_ratio), 0) AS value
      FROM correspondence_sa2_lga c
      JOIN affordability_metrics am ON am.sa2_code = c.sa2_code
      WHERE am.median_weekly_rent IS NOT NULL
        AND am.median_weekly_rent > 0
      GROUP BY c.lga_code
      ORDER BY c.lga_code
    `;
  }
  if (layer === 'health-gap') {
    return `
      WITH gp_counts AS (
        SELECT sa2_code, COUNT(*) AS cnt
        FROM facility_locations
        WHERE facility_type = 'gp'
        GROUP BY sa2_code
      )
      SELECT c.lga_code,
             SUM(COALESCE(g.cnt, 0)) * 1000.0
             / NULLIF(SUM(p.population_65_plus), 0) AS value
      FROM correspondence_sa2_lga c
      JOIN sa2_profile p ON p.sa2_code = c.sa2_code
      LEFT JOIN gp_counts g ON g.sa2_code = c.sa2_code
      WHERE p.population_65_plus > 0
      GROUP BY c.lga_code
      ORDER BY c.lga_code
    `;
  }
  if (layer === 'aged-care') {
    // Residential aged-care places per 1,000 over-65s, aggregated to
    // LGA via the SA2 correspondence table.
    return `
      SELECT c.lga_code,
             SUM(COALESCE(ac.residential_places, 0)) * 1000.0
             / NULLIF(SUM(p.population_65_plus), 0) AS value
      FROM correspondence_sa2_lga c
      JOIN sa2_profile p ON p.sa2_code = c.sa2_code
      LEFT JOIN aged_care_metrics ac ON ac.sa2_code = c.sa2_code
      WHERE p.population_65_plus > 0
      GROUP BY c.lga_code
      ORDER BY c.lga_code
    `;
  }
  // seifa: population-weighted average IRSD per LGA. Lower IRSD =
  // more disadvantage, so direction is 'low' on the colour ramp.
  return `
    SELECT c.lga_code,
           SUM(p.seifa_irsd * c.population_ratio)
           / NULLIF(SUM(c.population_ratio), 0) AS value
    FROM correspondence_sa2_lga c
    JOIN sa2_profile p ON p.sa2_code = c.sa2_code
    WHERE p.seifa_irsd IS NOT NULL
    GROUP BY c.lga_code
    ORDER BY c.lga_code
  `;
}

// 'high' = higher value is better (rendered teal-green at the top end).
// 'low'  = lower value is better (rendered teal at the low end).
function layerDirection(layer) {
  if (layer === 'affordability') return 'low';
  return 'high';
}

function layerUnit(layer) {
  if (layer === 'isolation')     return 'score (0-100)';
  if (layer === 'affordability') return '$/week';
  if (layer === 'health-gap')    return 'GPs per 1,000 over-65s';
  if (layer === 'aged-care')     return 'aged-care places per 1,000 over-65s';
  return 'SEIFA IRSD score';
}

function layerLabel(layer) {
  if (layer === 'isolation')     return 'Community Connectedness Score';
  if (layer === 'affordability') return 'Median weekly rent';
  if (layer === 'health-gap')    return 'GP access (per 1,000 over-65s)';
  if (layer === 'aged-care')     return 'Aged-care capacity';
  return 'Socio-economic disadvantage (IRSD)';
}

// Greater Melbourne default bbox - good first paint for users who
// don't pass their own.
const DEFAULT_BBOX = [144.4, -38.4, 145.6, -37.4];

function parseBbox(raw) {
  if (!raw) return DEFAULT_BBOX;
  const parts = String(raw).split(',').map(s => parseFloat(s.trim()));
  if (parts.length !== 4 || parts.some(n => !Number.isFinite(n))) return null;
  const [minLng, minLat, maxLng, maxLat] = parts;
  if (minLng >= maxLng || minLat >= maxLat) return null;
  return parts;
}

async function getFacilities(req, res, next) {
  try {
    const bbox = parseBbox(req.query.bbox);
    if (bbox === null) {
      return res.status(400).json({
        error: 'bbox must be "minLng,minLat,maxLng,maxLat" with min < max',
      });
    }

    let types = ALLOWED_FACILITY_TYPES;
    if (req.query.types) {
      const requested = String(req.query.types).split(',').map(s => s.trim()).filter(Boolean);
      types = requested.filter(t => ALLOWED_FACILITY_TYPES.includes(t));
      if (types.length === 0) {
        return res.status(400).json({
          error: `types must be a subset of: ${ALLOWED_FACILITY_TYPES.join(', ')}`,
        });
      }
    }

    let limit = parseInt(req.query.limit, 10);
    if (!Number.isFinite(limit) || limit <= 0) limit = 200;
    limit = Math.min(500, limit);

    const [minLng, minLat, maxLng, maxLat] = bbox;
    const result = await db.query(
      `SELECT facility_id, facility_type, facility_name,
              latitude, longitude, sa2_code
       FROM facility_locations
       WHERE longitude BETWEEN $1 AND $2
         AND latitude  BETWEEN $3 AND $4
         AND facility_type = ANY($5)
       LIMIT $6`,
      [minLng, maxLng, minLat, maxLat, types, limit]
    );

    res.json({
      bbox,
      types,
      total_returned: result.rows.length,
      truncated: result.rows.length === limit,
      facilities: result.rows.map(r => ({
        id:    r.facility_id,
        type:  r.facility_type,
        name:  r.facility_name,
        lat:   parseFloat(r.latitude),
        lng:   parseFloat(r.longitude),
        sa2_code: r.sa2_code,
      })),
    });
  } catch (err) {
    next(err);
  }
}

module.exports = { getLgaBoundaries, getLayerValues, getFacilities };
