// Epic 2.4 - Interactive Map (Leaflet)
//
// Endpoints planned:
//   GET /api/map/sa2-boundaries?bbox=...
//     Returns simplified SA2 polygons as GeoJSON. Bounding box is optional;
//     default is regional + Greater Melbourne. Geometry should be served
//     pre-simplified (Yash's pipeline) to keep the payload small enough
//     for older devices on regional internet.
//
//   GET /api/map/layer/:layer
//     :layer is one of: isolation, affordability, health-gap.
//     Returns one value per SA2 keyed by sa2_code so the choropleth can
//     join client-side. Keeps the boundary payload reusable.
//
//   GET /api/map/facilities?bbox=...&type=gp,library,...
//     Facility points within the viewport. Used for the pin overlay.
//
// Acceptance criteria (Master Plan Epic 2.4):
//   - Choropleth toggles between isolation, affordability and health-gap.
//   - Facility pins render with custom SVG markers (no default Leaflet blue).
//   - Tooltips show area name + the active layer's headline number.
//   - Initial paint under 2s on a typical regional connection.
//
// Owner: Anmol (API + tile/GeoJSON serving), Yash (boundary simplification,
//        facility data), Leticia (Leaflet UI, custom controls and pins).

async function getSa2Boundaries(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.4',
    bbox: req.query.bbox || null,
  });
}

async function getLayerValues(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.4',
    layer: req.params.layer,
  });
}

async function getFacilities(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.4',
    filters: req.query,
  });
}

module.exports = { getSa2Boundaries, getLayerValues, getFacilities };
