<!--
  Epic 2.4 - Leaflet Map (LGA grain)
  Custom CartoDB Voyager basemap, SettleWell teal-to-terracotta
  choropleth, custom SVG facility markers and hand-rolled zoom
  controls. Map design rules in CLAUDE.md.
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

    <!-- Legend -->
    <div class="legend" v-if="layerData" aria-label="Choropleth legend">
      <p class="legend-title">{{ layerData.label }}</p>
      <p class="legend-unit">{{ layerData.unit }}</p>
      <div class="legend-ramp">
        <span
          v-for="(c, i) in legendColors"
          :key="i"
          class="legend-swatch"
          :style="{ background: c }"
        ></span>
      </div>
      <div class="legend-ends">
        <span>{{ layerData.direction === 'low' ? 'Best' : formatRange(layerData.min) }}</span>
        <span>{{ layerData.direction === 'low' ? 'Costliest' : formatRange(layerData.max) }}</span>
      </div>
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
});

const emit = defineEmits(['select-lga', 'viewport-change']);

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
const NO_DATA_FILL = '#E0DAD4';

function paletteForLayer(layer) {
  return layer === 'safety' ? SAFETY_PALETTE : PALETTE;
}

// Facility marker palette. Soft, on-brand, and visually distinct
// without resorting to rainbow primaries.
const FACILITY_COLORS = {
  gp:               { color: '#BE3B1C', glyph: 'G' },
  pharmacy:         { color: '#2D4B8E', glyph: 'P' },
  hospital:         { color: '#7A2C1E', glyph: 'H' },
  aged_care:        { color: '#A05010', glyph: 'A' },
  community_health: { color: '#256840', glyph: 'C' },
  library:          { color: '#8B6914', glyph: 'L' },
  community_centre: { color: '#256840', glyph: 'M' },
  sports_club:      { color: '#2D4B8E', glyph: 'S' },
  // Iter 3 - FOI + SRV + NHSD pipeline added these types.
  place_of_worship: { color: '#5C4030', glyph: 'F' },
  cultural_venue:   { color: '#7A2C1E', glyph: 'V' },
  swimming_pool:    { color: '#2D4B8E', glyph: 'W' },
  police_station:   { color: '#1A5748', glyph: 'P' },
  // Legacy alias - retained so any cached layer state from iter 2
  // still resolves without throwing.
  church:           { color: '#5C4030', glyph: 'F' },
};

const legendColors = computed(() => paletteForLayer(props.activeLayer));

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
  if (!props.layerData?.values) return new Map();
  return new Map(props.layerData.values.map(v => [v.lga_code, v.value]));
}

function styleFor(feature, valueMap, breaks) {
  const code  = feature.properties.lga_code;
  const value = valueMap.get(code);
  const dimmed = props.dimmedCodes?.has?.(code);
  const palette = paletteForLayer(props.activeLayer);
  return {
    fillColor:   dimmed ? '#D8D2CC' : colorFor(value, breaks, props.layerData?.direction || 'high', palette),
    weight:      1,
    // White borders give clean LGA separation on a tile-less background.
    color:       dimmed ? '#D0CAC4' : '#FFFFFF',
    opacity:     1,
    fillOpacity: dimmed ? 0.25 : (value == null ? 0.45 : 0.88),
  };
}

function renderGeo() {
  if (!map || !props.boundaries) return;
  if (geoLayer) {
    geoLayer.remove();
    geoLayer = null;
  }

  const valueMap = getValueMap();
  const values   = [...valueMap.values()];
  const breaks   = quintileBreaks(values);

  geoLayer = L.geoJSON(props.boundaries, {
    style: (f) => styleFor(f, valueMap, breaks),
    onEachFeature: (feature, layer) => {
      const lgaName = feature.properties.lga_name;
      const value   = valueMap.get(feature.properties.lga_code);

      layer.bindTooltip(buildTooltip(lgaName, value), {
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
        click: () => emit('select-lga', {
          lga_code: feature.properties.lga_code,
          lga_name: feature.properties.lga_name,
          value,
        }),
      });
    },
  }).addTo(map);
}

function restyleGeo() {
  if (!geoLayer) return renderGeo();
  const valueMap = getValueMap();
  const values   = [...valueMap.values()];
  const breaks   = quintileBreaks(values);
  geoLayer.eachLayer(layer => {
    const value = valueMap.get(layer.feature.properties.lga_code);
    layer.setStyle(styleFor(layer.feature, valueMap, breaks));
    layer.setTooltipContent(buildTooltip(layer.feature.properties.lga_name, value));
  });
}

function buildTooltip(name, value) {
  const unit  = props.layerData?.unit || '';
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
  const html = `
    <svg viewBox="0 0 28 28" width="28" height="28" aria-hidden="true">
      <circle cx="14" cy="14" r="11" fill="${cfg.color}" stroke="#FFFFFF" stroke-width="2.5"/>
      <text x="14" y="18" text-anchor="middle" fill="#FFFFFF"
            font-family="'Bitter', Georgia, serif" font-size="13" font-weight="700">${cfg.glyph}</text>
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

function renderFacilities() {
  if (!map) return;
  if (facilityLayer) {
    facilityLayer.remove();
    facilityLayer = null;
  }
  if (!props.facilities?.length) return;

  facilityLayer = L.layerGroup();
  for (const f of props.facilities) {
    if (f.lat == null || f.lng == null) continue;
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
  max-width: 240px;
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
  margin-top: 4px;
  font-size: 0.72rem;
  color: #706B67;
  font-variant-numeric: tabular-nums;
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
