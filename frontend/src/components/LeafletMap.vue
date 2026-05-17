<!--
  Epic 2.4 - Leaflet Map (LGA grain)
  Custom CartoDB Voyager basemap, SettleWell teal-to-terracotta
  choropleth, custom SVG facility markers and hand-rolled zoom
  controls.
-->
<template>
  <div class="map-host" :aria-label="`Victoria LGA map showing ${activeLayer}`">
    <div ref="mapEl" class="map" tabindex="0"></div>

    <!-- Custom zoom controls (Leaflet's defaults are hidden via CSS) -->
    <div class="zoom-controls" aria-hidden="false">
      <button
        type="button"
        class="zoom-btn"
        aria-label="Zoom in"
        @click="zoomBy(1)"
      >+</button>
      <button
        type="button"
        class="zoom-btn"
        aria-label="Zoom out"
        @click="zoomBy(-1)"
      >−</button>
      <button
        type="button"
        class="zoom-btn reset"
        aria-label="Reset to all of Victoria"
        @click="resetView"
        title="Reset view"
      >⌂</button>
    </div>

    <!-- Legend - branches between the sequential ramp and the
         categorical chips used by the clusters layer. -->
    <div class="legend" v-if="layerData" aria-label="Choropleth legend">
      <p class="legend-title">{{ layerData.label }}</p>
      <p class="legend-unit" v-if="layerData.unit && !isCategorical">{{ layerData.unit }}</p>

      <template v-if="!isCategorical">
        <div class="legend-ramp">
          <span
            v-for="(c, i) in legendColors"
            :key="i"
            class="legend-swatch"
            :style="{ background: c }"
          ></span>
        </div>
        <div class="legend-ends">
          <span class="legend-end">
            <strong>{{ legendEnds.worst }}</strong>
            <span v-if="legendExtremes.worst" class="legend-end-num">{{ legendExtremes.worst }}</span>
          </span>
          <span class="legend-end legend-end-right">
            <strong>{{ legendEnds.best }}</strong>
            <span v-if="legendExtremes.best" class="legend-end-num">{{ legendExtremes.best }}</span>
          </span>
        </div>
      </template>

      <ul v-else class="legend-cats">
        <li
          v-for="cat in (layerData.categories || [])"
          :key="cat.cluster_id ?? cat.category"
          class="legend-cat"
        >
          <span
            class="legend-chip"
            :style="{ background: categoryColor(cat) }"
            aria-hidden="true"
          ></span>
          <span class="legend-cat-label">
            {{ categoryLabel(cat) }}
          </span>
        </li>
      </ul>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';

const props = defineProps({
  boundaries:    { type: Object, default: null },   // GeoJSON FeatureCollection
  layerData:     { type: Object, default: null },   // { layer, direction, min, max, values: [...] }
  facilities:    { type: Array,  default: () => [] },
  activeLayer:   { type: String, default: 'isolation' },
  // Set of LGA codes that DO NOT meet the active filter. Those
  // polygons render with a desaturated style so qualifying areas
  // stand out. AC2.4.6.
  dimmedCodes:   { type: Set, default: () => new Set() },
  // When true, pins are grouped by a pixel grid at the current zoom
  // and rendered as count bubbles. Click a bubble to fly in to its
  // bounds. When false, every pin renders individually.
  groupMarkers:  { type: Boolean, default: true },
});

const emit = defineEmits(['select-lga', 'select-sa2', 'viewport-change']);

// Categorical layers (clusters, later forecast-pressure) carry one
// row per SA2 and a `categories` block describing the bands. The rest
// of the rendering path branches off this flag.
const isCategorical = computed(() => props.layerData?.direction === 'categorical');
const isSa2Grain    = computed(() => props.layerData?.grain === 'sa2');

function featureCode(feature) {
  return feature.properties.sa2_code || feature.properties.lga_code || '';
}
function featureName(feature) {
  return feature.properties.sa2_name || feature.properties.lga_name || '';
}

const mapEl = ref(null);
let map = null;
let geoLayer = null;
let facilityLayer = null;

// Victoria-wide bounds. Used for the initial fit, the reset button,
// AND as a hard pan boundary so users can't drift across the rest of
// Australia. The southern edge sits below Wilsons Promontory; the
// northern edge clears the Murray; west covers the SA border; east
// covers the NSW border just past Mallacoota.
const VIC_BOUNDS = [[-39.2, 140.9], [-33.9, 150.0]];
// Slight pad so polygons near the edge don't get clipped on pan.
const VIC_MAX_BOUNDS = [[-39.6, 140.5], [-33.5, 150.4]];

// SettleWell ramp - 5 stops, brick to teal. Amber midpoint (#C49010)
// is clearly distinct from the map background (#E8E4DF) and from both
// the warm and cool ends. Luminance ladder: dark-medium-medium-medium-dark
// so the gradient reads in greyscale and under deuteranopia/protanopia.
const PALETTE = ['#8E1C14', '#CC5025', '#C49010', '#2D9280', '#1A5748'];
// Safety uses a no-red ramp (amber to teal). AC3.2.5 rules out
// stigmatising red on the crime map.
const SAFETY_PALETTE = ['#C49010', '#A89A4D', '#7AA88A', '#3F9985', '#1A5748'];
// k=5 categorical clusters (Epic 3.4). Distinct, on-brand hues - no
// red. Indexed by (cluster_id - 1).
const CLUSTER_PALETTE = ['#2D4B8E', '#2B5420', '#A05010', '#7A2C1E', '#5C4030'];
// Future Demand (2026 health service pressure forecast). Ordered from
// worst (Very High) to best (Minimal). Mirrors the main brand PALETTE
// brick-to-teal sweep. Keys MUST match the priority_category strings
// Mohit's pipeline writes to the DB ('Very High' / 'High' / 'Medium' /
// 'Low' / 'Minimal') — case-sensitive lookup or the polygons fall
// back to the no-data fill and the layer renders colour-less.
const PRESSURE_COLORS = {
  'Very High': '#8E1C14',
  High:        '#CC5025',
  Medium:      '#C49010',
  Low:         '#5BA68A',
  Minimal:     '#1A5748',
};
const NO_DATA_FILL = '#E0DAD4';

function paletteForLayer(layer) {
  return layer === 'safety' ? SAFETY_PALETTE : PALETTE;
}

function clusterColor(clusterId) {
  if (clusterId == null) return NO_DATA_FILL;
  const i = parseInt(clusterId, 10);
  if (!Number.isFinite(i) || i < 1) return NO_DATA_FILL;
  return CLUSTER_PALETTE[(i - 1) % CLUSTER_PALETTE.length];
}

// Resolves the fill colour for a categorical entry regardless of the
// layer's shape (clusters carry cluster_id, forecast-pressure carries
// priority_category). Used by styleFor and the legend chips.
function categoryColor(meta) {
  if (!meta) return NO_DATA_FILL;
  if (meta.priority_category) return PRESSURE_COLORS[meta.priority_category] || NO_DATA_FILL;
  if (meta.category)          return PRESSURE_COLORS[meta.category]          || NO_DATA_FILL;
  if (meta.cluster_id != null) return clusterColor(meta.cluster_id);
  return NO_DATA_FILL;
}

function categoryLabel(meta) {
  if (!meta) return '';
  if (meta.cluster_label)     return meta.cluster_label;
  if (meta.priority_category) return PRESSURE_LABELS[meta.priority_category] || meta.priority_category;
  if (meta.category)          return PRESSURE_LABELS[meta.category]          || meta.category;
  return '';
}

const PRESSURE_LABELS = {
  'Very High': 'Very high pressure',
  High:        'High pressure',
  Medium:      'Medium pressure',
  Low:         'Low pressure',
  Minimal:     'Minimal pressure',
};

// Facility marker palette. Soft, on-brand, and visually distinct
// without resorting to rainbow primaries.
const FACILITY_COLORS = {
  gp:               { color: '#BE3B1C', glyph: 'G' },
  pharmacy:         { color: '#2D4B8E', glyph: 'P' },
  hospital:         { color: '#7A2C1E', glyph: 'H' },
  aged_care:        { color: '#A05010', glyph: 'A' },
  community_health: { color: '#256840', glyph: 'C' },
  library:          { color: '#8B6914', glyph: 'L' },
  community_centre: { color: '#256840', glyph: 'CC' },
  sports_club:      { color: '#2D4B8E', glyph: 'S' },
  // Iter 3 - FOI + SRV + NHSD pipeline added these types.
  place_of_worship: { color: '#5C4030', glyph: 'PW' },
  cultural_venue:   { color: '#7A2C1E', glyph: 'V' },
  swimming_pool:    { color: '#2D4B8E', glyph: 'W' },
  police_station:   { color: '#1A5748', glyph: 'P' },
  // Legacy alias - retained so any cached layer state from iter 2
  // still resolves without throwing.
  church:           { color: '#5C4030', glyph: 'PW' },
};

const legendColors = computed(() => paletteForLayer(props.activeLayer));

// Per-layer plain-English labels for the worst and best ends of the
// ramp. Without these the legend showed raw min/max numbers (or the
// generic "Best" / "Costliest" pair only on the affordability layer),
// which left users guessing what the colours meant. Worst is always
// the left swatch on the rendered ramp; best is always the right.
const LAYER_LEGEND_ENDS = {
  isolation:     { worst: 'Less connected',       best: 'Most connected' },
  affordability: { worst: 'Most expensive',       best: 'Most affordable' },
  'health-gap':  { worst: 'Fewer GPs',            best: 'More GPs' },
  'aged-care':   { worst: 'Fewer aged-care places', best: 'More aged-care places' },
  seifa:         { worst: 'More disadvantage',    best: 'Less disadvantage' },
  safety:        { worst: 'More recorded crime',  best: 'Less recorded crime' },
};

const legendEnds = computed(() =>
  LAYER_LEGEND_ENDS[props.activeLayer] || { worst: 'Lower', best: 'Higher' }
);

// Numeric extremes shown alongside the labels. For high-is-better
// layers the worst value is the min and best is the max; for low-is-
// better (affordability) the worst is the max value and best is the
// min. Both shown as the supplemental small text under the end labels.
const legendExtremes = computed(() => {
  if (!props.layerData) return { worst: '', best: '' };
  const min = props.layerData.min;
  const max = props.layerData.max;
  if (props.layerData.direction === 'low') {
    return { worst: formatRange(max), best: formatRange(min) };
  }
  return { worst: formatRange(min), best: formatRange(max) };
});

// ── Lifecycle ─────────────────────────────────────────────────────────────
onMounted(() => {
  // No external tile layer - the LGA GeoJSON polygons draw Victoria
  // directly on a plain warm background. This keeps the map inside
  // Victoria only (no NSW, SA or ocean visible) and avoids external
  // network dependency at render time.
  map = L.map(mapEl.value, {
    zoomControl: false,
    attributionControl: true,
    minZoom: 6,
    maxZoom: 14,
    preferCanvas: true,
    maxBounds: VIC_MAX_BOUNDS,
    maxBoundsViscosity: 1.0,
  });

  // Register moveend BEFORE fitBounds so the initial positioning
  // fires the event and triggers the parent's facility load.
  map.on('moveend', emitViewport);
  // Cluster cells are computed in container pixels, so the buckets
  // shift on every zoom level - re-render when zoom settles.
  // Re-cluster on every zoom so stale bubble pins don't linger after
  // zooming in past a cluster's natural break-apart threshold.
  map.on('zoomend', renderFacilities);
  map.fitBounds(VIC_BOUNDS);

  // First-paint sizing fix.
  requestAnimationFrame(() => {
    map?.invalidateSize();
    // Emit the initial viewport so MapView can load facilities
    // without waiting for the user to pan.
    emitViewport();
  });
  setTimeout(() => map?.invalidateSize(), 250);

  // If props arrived before the map mounted, render them now.
  if (props.boundaries) renderGeo();
  if (props.facilities) renderFacilities();
});

onUnmounted(() => {
  if (map) {
    map.off();
    map.remove();
    map = null;
  }
});

watch(() => props.boundaries, renderGeo);
// Full re-render on layer change so any hover-highlighted polygons
// reset cleanly when the user switches between layer tabs.
watch(() => props.layerData, renderGeo);
watch(() => props.facilities, renderFacilities);
watch(() => props.groupMarkers, renderFacilities);
watch(() => props.dimmedCodes, () => geoLayer && restyleGeo(), { deep: true });

// ── Choropleth ────────────────────────────────────────────────────────────
function quintileBreaks(values) {
  const clean = values.filter(v => v != null && Number.isFinite(v))
                      .sort((a, b) => a - b);
  if (clean.length === 0) return [];
  const at = (q) => clean[Math.min(clean.length - 1, Math.floor(q * clean.length))];
  return [at(0.2), at(0.4), at(0.6), at(0.8)];
}

function colorFor(value, breaks, direction, palette) {
  if (value == null || !Number.isFinite(value)) return NO_DATA_FILL;
  let bucket = 0;
  for (let i = 0; i < breaks.length; i++) {
    if (value > breaks[i]) bucket = i + 1;
  }
  if (direction === 'low') bucket = (palette.length - 1) - bucket;
  return palette[bucket];
}

function getValueMap() {
  const values = props.layerData?.values;
  if (!values?.length) return new Map();
  return new Map(values.map(v => {
    const code = v.sa2_code || v.lga_code;
    // For categorical layers the rest of the row (cluster_id,
    // cluster_label) is the payload; for sequential it's the numeric
    // value. Tooltips read from the same map.
    return [code, v];
  }));
}

function styleFor(feature, valueMap, breaks) {
  const code   = featureCode(feature);
  const entry  = valueMap.get(code);
  const dimmed = props.dimmedCodes?.has?.(code);

  if (isCategorical.value) {
    // Categorical SA2 polygons - colour by category (cluster_id or
    // priority_category depending on the layer). No quintile breaks.
    const fill   = categoryColor(entry);
    const hasCat = entry?.cluster_id != null
      || !!entry?.priority_category;
    return {
      fillColor:   fill,
      weight:      0.6,
      // SA2 polygons get a hairline edge - 525 features would look
      // like a brick wall with a 1px white border on every edge.
      color:       '#FFFFFF',
      opacity:     0.7,
      fillOpacity: hasCat ? 0.78 : 0.4,
    };
  }

  const palette = paletteForLayer(props.activeLayer);
  const value   = entry?.value;
  const noData = !dimmed && value == null;

  // Ineligible (filter-failed) polygons get a darker, heavier outline so
  // they are still findable as polygons against the cream backdrop. The
  // older pale-grey border washed out completely on no-data + dimmed
  // areas, which made the map look like Victoria was missing chunks.
  // No-data polygons (the layer just doesn't have a value for them) get
  // a dashed mid-grey border so they read as "unknown" rather than
  // "filter failed".
  let strokeColor   = '#FFFFFF';
  let strokeWeight  = 1;
  let strokeOpacity = 1;
  let dashArray     = null;
  if (dimmed) {
    strokeColor  = '#7A746F';
    strokeWeight = 1.4;
    strokeOpacity = 0.9;
  } else if (noData) {
    strokeColor  = '#A8A29C';
    strokeWeight = 1.2;
    dashArray    = '4,4';
  }

  return {
    fillColor:   dimmed ? '#D8D2CC' : colorFor(value, breaks, props.layerData?.direction || 'high', palette),
    weight:      strokeWeight,
    color:       strokeColor,
    opacity:     strokeOpacity,
    ...(dashArray ? { dashArray } : {}),
    fillOpacity: dimmed ? 0.22 : (noData ? 0.4 : 0.88),
  };
}

function renderGeo() {
  if (!map || !props.boundaries) return;
  if (geoLayer) {
    geoLayer.remove();
    geoLayer = null;
  }

  const valueMap = getValueMap();
  const breaks   = isCategorical.value
    ? []
    : quintileBreaks([...valueMap.values()].map(v => v?.value));

  geoLayer = L.geoJSON(props.boundaries, {
    style: (f) => styleFor(f, valueMap, breaks),
    onEachFeature: (feature, layer) => {
      const name  = featureName(feature);
      const code  = featureCode(feature);
      const entry = valueMap.get(code);

      layer.bindTooltip(buildTooltip(name, entry, code), {
        sticky:    true,
        direction: 'top',
        className: 'sw-tooltip',
        offset:    [0, -8],
      });

      layer.on({
        mouseover: (e) => {
          e.target.setStyle({ weight: 3, color: '#181410', fillOpacity: 0.9 });
          e.target.bringToFront();
        },
        mouseout: (e) => {
          geoLayer.resetStyle(e.target);
        },
        click: () => {
          if (isSa2Grain.value) {
            emit('select-sa2', { sa2_code: code, ...entry });
          } else {
            emit('select-lga', {
              lga_code: feature.properties.lga_code,
              lga_name: feature.properties.lga_name,
              value: entry?.value,
            });
          }
        },
      });
    },
  }).addTo(map);
}

function restyleGeo() {
  if (!geoLayer) return renderGeo();
  const valueMap = getValueMap();
  const breaks   = isCategorical.value
    ? []
    : quintileBreaks([...valueMap.values()].map(v => v?.value));
  geoLayer.eachLayer(layer => {
    const code  = featureCode(layer.feature);
    const entry = valueMap.get(code);
    layer.setStyle(styleFor(layer.feature, valueMap, breaks));
    layer.setTooltipContent(buildTooltip(featureName(layer.feature), entry, code));
  });
}

function buildTooltip(name, entry, code) {
  if (isCategorical.value) {
    const label   = categoryLabel(entry) || 'Not assigned';
    const heading = name || (code ? `SA2 ${code}` : 'Area');
    let extra = '';
    if (entry?.primary_pressure_reason) {
      extra = `<p class="t-unit">${escapeHtml(entry.primary_pressure_reason)}</p>`;
    } else {
      extra = '<p class="t-unit">Click to open the area dashboard</p>';
    }
    return `
      <div class="sw-tip">
        <p class="t-name">${escapeHtml(heading)}</p>
        <p class="t-value">${escapeHtml(label)}</p>
        ${extra}
      </div>
    `;
  }
  const unit  = props.layerData?.unit || '';
  const value = entry?.value;
  const valueStr = value == null
    ? '<em>no data</em>'
    : `<strong>${formatValue(value)}</strong> <span class="t-unit">${unit}</span>`;
  return `
    <div class="sw-tip">
      <p class="t-name">${escapeHtml(name)}</p>
      <p class="t-value">${valueStr}</p>
    </div>
  `;
}

function formatValue(v) {
  if (v == null) return '--';
  const n = parseFloat(v);
  if (Number.isNaN(n)) return '--';
  if (props.activeLayer === 'affordability') return `$${Math.round(n)}`;
  return n.toFixed(1);
}

function formatRange(v) {
  if (v == null) return '--';
  return formatValue(v);
}

function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, c => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[c]));
}

// ── Facility markers ──────────────────────────────────────────────────────
function makeIcon(type) {
  const cfg = FACILITY_COLORS[type] || { color: '#706B67', glyph: '?' };
  // Multi-character glyphs (e.g. "CC", "PW") need a smaller font so
  // they fit inside the 11px radius circle without spilling the edges.
  const fontSize = cfg.glyph.length >= 2 ? 10 : 13;
  const baseline = cfg.glyph.length >= 2 ? 17.5 : 18;
  const html = `
    <svg viewBox="0 0 28 28" width="28" height="28" aria-hidden="true">
      <circle cx="14" cy="14" r="11" fill="${cfg.color}" stroke="#FFFFFF" stroke-width="2.5"/>
      <text x="14" y="${baseline}" text-anchor="middle" fill="#FFFFFF"
            font-family="'Bitter', Georgia, serif" font-size="${fontSize}" font-weight="700">${cfg.glyph}</text>
    </svg>
  `;
  return L.divIcon({
    html,
    className: 'sw-marker',
    iconSize:   [28, 28],
    iconAnchor: [14, 14],
    tooltipAnchor: [0, -14],
  });
}

// Cluster cell shrinks as the user zooms in so individual pins break
// apart naturally instead of staying grouped at high zoom levels.
function clusterCellPx() {
  const z = map?.getZoom() ?? 7;
  if (z >= 12) return 20;
  if (z >= 10) return 40;
  return 70;
}

function buildClusters(facilities) {
  const cellPx = clusterCellPx();
  const cells = new Map();
  for (const f of facilities) {
    if (f.lat == null || f.lng == null) continue;
    const p = map.latLngToContainerPoint([f.lat, f.lng]);
    const key = `${Math.floor(p.x / cellPx)}:${Math.floor(p.y / cellPx)}`;
    let bucket = cells.get(key);
    if (!bucket) {
      bucket = [];
      cells.set(key, bucket);
    }
    bucket.push(f);
  }
  const clusters = [];
  const singles  = [];
  for (const bucket of cells.values()) {
    if (bucket.length === 1) {
      singles.push(bucket[0]);
    } else {
      let lat = 0, lng = 0;
      for (const f of bucket) { lat += f.lat; lng += f.lng; }
      clusters.push({
        lat: lat / bucket.length,
        lng: lng / bucket.length,
        items: bucket,
      });
    }
  }
  return { clusters, singles };
}

function makeClusterIcon(count) {
  const size     = count < 10 ? 34 : count < 100 ? 40 : 48;
  const fontSize = count < 10 ? 13 : count < 100 ? 14 : 15;
  const html = `
    <div class="sw-cluster" style="width:${size}px;height:${size}px">
      <span class="sw-cluster-count" style="font-size:${fontSize}px">${count}</span>
    </div>
  `;
  return L.divIcon({
    html,
    className: 'sw-cluster-icon',
    iconSize:   [size, size],
    iconAnchor: [size / 2, size / 2],
  });
}

function addSingleMarker(f) {
  const m = L.marker([f.lat, f.lng], {
    icon:    makeIcon(f.type),
    keyboard: true,
    title:   f.name || f.type,
  });
  m.bindTooltip(
    `<strong>${escapeHtml(f.name || labelType(f.type))}</strong><br>${labelType(f.type)}`,
    { className: 'sw-tooltip', direction: 'top' }
  );
  m.addTo(facilityLayer);
}

function addClusterMarker(c) {
  const m = L.marker([c.lat, c.lng], {
    icon:    makeClusterIcon(c.items.length),
    keyboard: true,
    title:   `${c.items.length} facilities. Click to zoom in.`,
  });
  m.on('click', () => {
    const bounds = L.latLngBounds(c.items.map(i => [i.lat, i.lng])).pad(0.25);
    map.fitBounds(bounds, { maxZoom: 14, animate: true });
  });
  m.addTo(facilityLayer);
}

function renderFacilities() {
  if (!map) return;
  if (facilityLayer) {
    facilityLayer.remove();
    facilityLayer = null;
  }
  if (!props.facilities?.length) return;

  facilityLayer = L.layerGroup();

  if (!props.groupMarkers) {
    for (const f of props.facilities) {
      if (f.lat == null || f.lng == null) continue;
      addSingleMarker(f);
    }
    facilityLayer.addTo(map);
    return;
  }

  const { clusters, singles } = buildClusters(props.facilities);
  for (const f of singles)  addSingleMarker(f);
  for (const c of clusters) addClusterMarker(c);
  facilityLayer.addTo(map);
}

function labelType(t) {
  return ({
    gp: 'GP clinic',
    pharmacy: 'Pharmacy',
    hospital: 'Hospital',
    aged_care: 'Aged care',
    community_health: 'Community health',
    library: 'Library',
    community_centre: 'Community centre',
    sports_club: 'Sports club',
    place_of_worship: 'Place of worship',
    cultural_venue: 'Cultural venue',
    swimming_pool: 'Swimming pool',
    police_station: 'Police station',
    church: 'Place of worship',
  })[t] || t;
}

// ── Controls + viewport ───────────────────────────────────────────────────
function zoomBy(delta) {
  if (!map) return;
  map.setZoom(map.getZoom() + delta);
}

function resetView() {
  if (!map) return;
  map.fitBounds(VIC_BOUNDS, { animate: true });
}

function emitViewport() {
  if (!map) return;
  const b = map.getBounds();
  emit('viewport-change', {
    bbox: [b.getWest(), b.getSouth(), b.getEast(), b.getNorth()],
    zoom: map.getZoom(),
  });
}

defineExpose({
  panTo(lat, lng, zoom) {
    if (!map) return;
    map.flyTo([lat, lng], zoom ?? Math.max(map.getZoom(), 11), { duration: 0.6 });
  },
});
</script>

<style scoped>
.map-host {
  position: relative;
  width: 100%;
  height: 100%;
  min-height: 480px;
  background: #E8E4DF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  overflow: hidden;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  /* Isolate Leaflet's internal z-index stack (zoom: 600, panes: 200-400)
     so they never escape above the sticky navbar (z-index: 100). */
  isolation: isolate;
}
.map { position: absolute; inset: 0; }

/* Custom zoom controls - top-right, on-brand */
.zoom-controls {
  position: absolute;
  top: 16px;
  right: 16px;
  z-index: 600;
  display: flex;
  flex-direction: column;
  gap: 4px;
  background: #FFFFFF;
  border: 2px solid #181410;
  border-radius: 4px;
  padding: 4px;
  box-shadow: 2px 2px 0 #181410;
}
.zoom-btn {
  width: 40px;
  height: 40px;
  border: none;
  background: #FFFFFF;
  color: #181410;
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.4rem;
  font-weight: 700;
  cursor: pointer;
  border-radius: 2px;
  transition: background 0.12s, color 0.12s;
  line-height: 1;
}
.zoom-btn:hover { background: #BE3B1C; color: #FFFFFF; }
.zoom-btn:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}
.zoom-btn.reset { font-size: 1.2rem; }

/* Legend - bottom-left */
.legend {
  position: absolute;
  bottom: 16px;
  left: 16px;
  z-index: 600;
  background: #FFFFFF;
  border: 2px solid #181410;
  border-radius: 4px;
  padding: 12px 14px;
  box-shadow: 2px 2px 0 #181410;
  max-width: 280px;
}
.legend-title {
  font-family: 'Bitter', Georgia, serif;
  font-size: 0.88rem;
  font-weight: 700;
  margin: 0 0 2px;
  color: #181410;
}
.legend-unit {
  font-size: 0.75rem;
  color: #706B67;
  margin: 0 0 8px;
}
.legend-ramp {
  display: flex;
  height: 12px;
  border-radius: 2px;
  overflow: hidden;
  border: 1px solid #E0DAD4;
}
.legend-swatch { flex: 1; display: block; }
.legend-ends {
  display: flex;
  justify-content: space-between;
  margin-top: 6px;
  gap: 12px;
}
.legend-end {
  display: flex;
  flex-direction: column;
  font-size: 0.74rem;
  color: #181410;
  line-height: 1.3;
  max-width: 50%;
}
.legend-end strong {
  font-weight: 700;
}
.legend-end-num {
  color: #706B67;
  font-size: 0.7rem;
  font-variant-numeric: tabular-nums;
  margin-top: 1px;
}
.legend-end-right {
  text-align: right;
  align-items: flex-end;
}

/* Categorical legend (clusters) - one row per cluster with a swatch
   and the plain-English label. */
.legend-cats {
  list-style: none;
  padding: 0;
  margin: 6px 0 0;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.legend-cat {
  display: flex;
  align-items: center;
  gap: 8px;
}
.legend-chip {
  width: 14px;
  height: 14px;
  border-radius: 2px;
  border: 1px solid rgba(24,20,16,0.18);
  flex-shrink: 0;
}
.legend-cat-label {
  font-size: 0.78rem;
  color: #181410;
  line-height: 1.35;
}

/* Mobile - smaller controls and legend */
@media (max-width: 640px) {
  .zoom-btn { width: 44px; height: 44px; }   /* keep tap target */
  .legend   { max-width: 180px; padding: 10px 12px; }
}
</style>

<style>
/* Unscoped: Leaflet dynamically inserts these into the DOM, so scoped
   styles cannot reach them. */
.sw-marker { background: transparent !important; border: none !important; }
.sw-marker svg { display: block; filter: drop-shadow(0 1px 2px rgba(24,20,16,0.3)); }

/* Cluster bubble - shown when groupMarkers is on and more than one pin
   falls inside a single grid cell at the current zoom. Clicking flies
   the map in to the cluster's bounds. */
.sw-cluster-icon { background: transparent !important; border: none !important; }
.sw-cluster {
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 50%;
  background: rgba(190, 59, 28, 0.92);
  color: #FFFFFF;
  border: 2.5px solid #FFFFFF;
  box-shadow:
    0 0 0 4px rgba(190, 59, 28, 0.18),
    0 4px 10px rgba(24, 20, 16, 0.35);
  cursor: pointer;
  transition: transform 0.15s ease, background 0.15s ease;
}
.sw-cluster:hover {
  background: rgba(155, 40, 17, 0.96);
  transform: scale(1.06);
}
.sw-cluster-count {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
  letter-spacing: 0.01em;
}

@media (prefers-reduced-motion: reduce) {
  .sw-cluster { transition: none; }
}

.leaflet-tooltip.sw-tooltip {
  background: #181410;
  color: #FFFFFF;
  border: none;
  border-radius: 4px;
  padding: 10px 12px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem;
  box-shadow: 0 4px 12px rgba(24,20,16,0.25);
}
.leaflet-tooltip.sw-tooltip::before { border-top-color: #181410; }
.sw-tip { margin: 0; }
.sw-tip .t-name {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  font-size: 0.95rem;
  margin: 0 0 2px;
  color: #FFFFFF;
}
.sw-tip .t-value {
  margin: 0;
  font-size: 0.85rem;
  color: rgba(255,255,255,0.85);
  font-variant-numeric: tabular-nums;
}
.sw-tip .t-unit { color: rgba(255,255,255,0.6); font-size: 0.75rem; }

/* Leaflet container background matches the map-host warm neutral so
   there is no flicker between the container and the background. */
.leaflet-container {
  background: #E8E4DF !important;
}

.leaflet-container .leaflet-control-attribution {
  background: rgba(255,255,255,0.85);
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.7rem;
  padding: 2px 8px;
  border-radius: 3px 0 0 0;
  color: #706B67;
}
.leaflet-container .leaflet-control-attribution a { color: #BE3B1C; }
</style>
