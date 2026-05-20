<!--
  Epic 2.4 - Interactive Victoria Map
  Wires LeafletMap to the five layer endpoints, the facility points
  endpoint, a layer toggle, and a wellbeing filter (min CCS + max
  rent ratio). Filter values persist within the session, qualifying
  count is shown live, and clicking a polygon surfaces the SA2s
  inside that LGA so the user can drop into a familiar area dashboard.
-->
<template>
  <div class="page">
    <AppNavbar aria-label="Page navigation">
      <template #left>
        <button
          type="button"
          class="back-btn"
          @click="goBack"
          aria-label="Back to previous page"
        >← Back</button>
      </template>
    </AppNavbar>

    <main id="main-content" class="content" role="main">

      <header class="hero">
        <span class="hero-rule anim-rule" aria-hidden="true"></span>
        <h1 class="anim-h1">Explore Victoria</h1>
        <p class="lede anim-lede">
          Pick a topic below to colour the map, then click any area to
          see what's on the ground.
        </p>
      </header>

      <div class="controls" role="toolbar" aria-label="Map controls">
        <p class="layer-hint">Pick a topic to colour the map.</p>

        <!-- Geography note: constant across all tabs so it sits above the toggle. -->
        <p class="geo-inline-note">
          <GlossaryTerm term-key="lga"><strong>LGA</strong></GlossaryTerm>
          = Local Government Area (Victoria's 79 councils, like Ballarat or Yarra Ranges).
          <GlossaryTerm term-key="sa2"><strong>SA2</strong></GlossaryTerm>
          = Statistical Area Level 2 (smaller suburb-sized areas inside each LGA).
          Communities and Future Health Needs use SA2. All other layers use LGA.
        </p>

        <div class="controls-row controls-row-primary">
          <MapLayerToggle v-model="activeLayer" />
        </div>

        <div
          v-if="facilityOptions.length || activeLayer === 'forecast-pressure'"
          class="controls-row controls-row-secondary"
        >
          <fieldset v-if="facilityOptions.length" class="facility-toggle">
            <legend>Show facilities</legend>
            <label v-for="opt in facilityOptions" :key="opt.key">
              <input
                type="checkbox"
                :value="opt.key"
                v-model="selectedFacilityTypes"
              />
              <span>{{ opt.label }}</span>
            </label>
          </fieldset>

          <fieldset v-if="facilityOptions.length" class="cluster-toggle" role="radiogroup" aria-label="How to show places on the map">
            <legend>Show places as</legend>
            <label class="cluster-opt" :class="{ active: groupMarkers }">
              <input type="radio" :value="true"  v-model="groupMarkers" />
              <span>Grouped by area</span>
            </label>
            <label class="cluster-opt" :class="{ active: !groupMarkers }">
              <input type="radio" :value="false" v-model="groupMarkers" />
              <span>Individual locations</span>
            </label>
          </fieldset>

          <a
            v-if="activeLayer === 'forecast-pressure'"
            class="csv-btn"
            :href="forecastCsvUrl"
            download
            aria-label="Download the 2026 Future Health Needs forecast as CSV"
          >
            <span class="csv-icon" aria-hidden="true">↓</span>
            Export forecast CSV
          </a>
        </div>
      </div>

      <!-- Per-layer description: plain-English guide to what the colours mean. -->
      <div
        v-if="layerDescription"
        class="geo-hint layer-desc-hint"
        role="note"
        :aria-label="`What the ${activeLayer} layer shows`"
        :key="activeLayer"
      >
        <span class="geo-hint-icon" aria-hidden="true">i</span>
        <p class="geo-hint-text" v-html="layerDescription"></p>
      </div>


      <div class="map-wrap" :class="{ loading: loading }">
        <p v-if="loadError" class="banner error" role="alert">
          {{ loadError }}
        </p>
        <p v-else-if="!boundaries && loading" class="banner" role="status">
          Loading the map…
        </p>

        <LeafletMap
          ref="leafletRef"
          :boundaries="boundaries"
          :layer-data="layerData"
          :facilities="facilities"
          :active-layer="activeLayer"
          :group-markers="groupMarkers"
          @select-lga="onSelectLga"
          @select-sa2="onSelectSa2"
          @viewport-change="onViewportChange"
        />
      </div>

      <aside v-if="selectedLga" class="selected-card" aria-live="polite" ref="selectedCardEl">
        <header class="sel-head">
          <div>
            <p class="sel-key">Selected LGA</p>
            <p class="sel-name">{{ selectedLga.lga_name }}</p>
          </div>
          <div>
            <p class="sel-key">{{ activeLayerLabel }}</p>
            <p class="sel-value">{{ formatSelectedValue(selectedLga.value) }}</p>
          </div>
          <button
            type="button"
            class="text-btn close-btn"
            @click="clearSelection"
            aria-label="Close selected area"
          >Close</button>
        </header>

        <div class="sel-body">
          <p class="sel-key">Open an area dashboard inside this LGA</p>
          <p v-if="sa2Loading" class="muted small">Loading areas&hellip;</p>
          <p v-else-if="sa2Error" class="muted small">{{ sa2Error }}</p>
          <p v-else-if="sa2List.length === 0" class="muted small">
            No matching SA2 areas. Try the search from the home page.
          </p>
          <ul v-else class="sa2-list" role="list">
            <li v-for="s in sa2List" :key="s.sa2_code">
              <RouterLink
                :to="{ name: 'area', params: { sa2_code: s.sa2_code } }"
                class="sa2-link"
              >
                <span class="sa2-name">{{ s.sa2_name }}</span>
                <span v-if="postcodeChip(s)" class="sa2-pc">{{ postcodeChip(s) }}</span>
                <span class="sa2-arrow" aria-hidden="true">→</span>
              </RouterLink>
            </li>
          </ul>
        </div>
      </aside>

      <NextStepsRow
        :links="[
          { label: 'Search a Victorian area', body: 'Type a suburb name or 4-digit postcode', icon: '🔍', accent: 'rust', to: { name: 'home' } },
          { label: 'Compare areas side by side', body: 'Pick a handful and weigh up the trade-offs', icon: '⇆', accent: 'blue', to: { name: 'compare' } },
          { label: 'Find rent help', body: 'Programs for older Victorian renters', icon: '$', accent: 'green', to: { name: 'renter-support' } },
        ]"
      />
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, nextTick, onMounted, ref, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import LeafletMap from '../components/LeafletMap.vue';
import GlossaryTerm from '../components/GlossaryTerm.vue';
import MapLayerToggle from '../components/MapLayerToggle.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import api from '../services/api';

const route  = useRoute();
const router = useRouter();
function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}

// Validate layer key so a crafted URL can't set an unknown value.
const VALID_LAYERS = new Set([
  'isolation', 'affordability', 'health-gap', 'aged-care',
  'seifa', 'safety', 'clusters', 'forecast-pressure',
]);

// Read the active layer from the URL on first mount so the browser
// back button restores the exact layer the user was viewing.
const queryLayer = route.query.layer;
const activeLayer = ref(
  typeof queryLayer === 'string' && VALID_LAYERS.has(queryLayer)
    ? queryLayer
    : 'isolation'
);
const lgaBoundaries  = ref(null);
const sa2Boundaries  = ref(null);
const layerData      = ref(null);
// Boundaries follow the active layer's grain, but only while layerData
// is populated. When we're mid-switch (layerData reset to null) we drop
// the boundaries too so renderGeo clears the rendered polygons instead
// of leaving the previous layer's shapes on screen until the new fetch
// lands. Without this, switching Safety → Communities used to flash
// "every polygon is no-data" because the SA2 values were being keyed
// against the still-mounted LGA polygons.
const boundaries     = computed(() => {
  if (!layerData.value) return null;
  return layerData.value.grain === 'sa2' ? sa2Boundaries.value : lgaBoundaries.value;
});
// Facilities are cached by id so pins seen on earlier pans are not dropped
// when the user moves to a new viewport. The /api/map/facilities endpoint
// returns at most 200 points per call, so without this merge a single pan
// would wipe everything outside the new bbox.
const facilityCache = ref(new Map());
const selectedLga = ref(null);
const sa2List     = ref([]);
const sa2Loading  = ref(false);
const sa2Error    = ref(null);
const loading     = ref(false);
const loadError   = ref(null);

const leafletRef      = ref(null);
const selectedCardEl  = ref(null);

// Facility types are scoped to the active choropleth - mixing every type
// across every layer was the iter2 confusion (GP pins on the SEIFA map
// for instance). Each layer declares the types that make sense alongside
// it, plus a default selection so the map isn't empty on layer change.
const FACILITY_LABELS = {
  gp:               'GPs',
  pharmacy:         'Pharmacies',
  hospital:         'Hospitals',
  aged_care:        'Aged care',
  community_health: 'Community health',
  library:          'Libraries',
  community_centre: 'Community centres',
  sports_club:      'Sports clubs',
  place_of_worship: 'Places of worship',
  cultural_venue:   'Cultural venues',
  swimming_pool:    'Swimming pools',
  police_station:   'Police stations',
};
const FACILITY_BY_LAYER = {
  isolation:     { options: ['library', 'community_centre', 'sports_club', 'place_of_worship', 'cultural_venue'],
                   defaults: ['library', 'community_centre'] },
  affordability: { options: [], defaults: [] },
  'health-gap':  { options: ['gp', 'pharmacy', 'hospital', 'aged_care', 'community_health'],
                   defaults: ['gp', 'pharmacy'] },
  'aged-care':   { options: ['aged_care', 'community_health'], defaults: ['aged_care'] },
  seifa:         { options: [], defaults: [] },
  safety:        { options: ['police_station'], defaults: ['police_station'] },
  clusters:      { options: [], defaults: [] },
  'forecast-pressure': { options: ['gp', 'aged_care', 'hospital'], defaults: [] },
};

function facilityCfg(layer) {
  return FACILITY_BY_LAYER[layer] || { options: [], defaults: [] };
}

const facilityOptions = computed(() =>
  facilityCfg(activeLayer.value).options.map(key => ({ key, label: FACILITY_LABELS[key] || key }))
);

const selectedFacilityTypes = ref([...facilityCfg(activeLayer.value).defaults]);
// Track the prior selection so we can diff and drop cached pins for
// types the user just deselected, without refetching everything.
let prevSelectedTypes = [...selectedFacilityTypes.value];
// Group nearby pins by default. Older users on a Melbourne-wide view
// were getting a wall of overlapping markers; the cluster bubbles keep
// counts legible and let them click to drill in. The toggle lets power
// users flip back to raw pins.
const groupMarkers = ref(true);
let viewportBbox = null;

const activeLayerLabel = computed(() => layerData.value?.label || activeLayer.value);

// Plain-English guide to what each layer's colours mean. Shown just above
// the map so users know how to read what they're looking at. Uses v-html
// so bold phrases can be embedded without extra components.
const LAYER_DESCRIPTIONS = {
  isolation:
    'Areas coloured <strong>green have stronger community ties</strong> - more volunteering, more places to gather, and better transport links. <strong>Red areas have fewer</strong> of these connections. Score runs 0-100.',
  affordability:
    'Shows how far <strong>weekly rent stretches on the Age Pension</strong>. <strong>Green areas</strong> take roughly 30% or less of pension income on rent; <strong>red areas</strong> take 45% or more.',
  'health-gap':
    'Shows the number of <strong>GP clinics within reach</strong> of each area. <strong>Red areas have fewer doctors</strong> per resident. <strong>Green areas have better access</strong> to primary care.',
  'aged-care':
    '<strong>Residential aged-care places per 1,000 residents aged 65+</strong>. <strong>Green areas</strong> have more places available nearby; <strong>red areas</strong> have fewer.',
  seifa:
    '<strong>SEIFA</strong> is the ABS socio-economic index from the 2021 Census. The score here is the <strong>IRSD</strong> (Index of Relative Socio-economic Disadvantage). A <strong>lower score (red) means more disadvantage</strong> - lower incomes, less education, higher unemployment. A higher score means the area is relatively better off. It reflects the area overall, not individual people.',
  safety:
    'Total <strong>recorded offences per 100,000 residents</strong>. <strong>Green areas have lower crime rates</strong>; <strong>red areas have more recorded offences</strong>. Crime data comes from the Crime Statistics Agency Victoria.',
  clusters:
    'Areas are <strong>grouped by how similar they are</strong> across all scores. Areas in the <strong>same colour share a similar community profile</strong> - useful for finding places comparable to somewhere you already know.',
  'forecast-pressure':
    'Projected <strong>demand for health services in 2026</strong>, based on population ageing and current access levels. <strong>Very High or High pressure</strong> areas are likely to face service shortages if nothing changes.',
};

const layerDescription = computed(() => LAYER_DESCRIPTIONS[activeLayer.value] || null);

// CSV export endpoint for the 2026 forecast layer (AC3.4.8).
// Uses the same base URL the axios client points at so a relative
// proxy in dev and the absolute VM URL in prod both work.
const forecastCsvUrl = computed(() => {
  const base = import.meta.env.VITE_API_URL || '/api';
  return `${base.replace(/\/+$/, '')}/forecast/export.csv`;
});

onMounted(async () => {
  await Promise.all([loadLgaBoundaries(), loadLayer()]);
  // Load facilities for the initial viewport without waiting for a
  // pan/zoom event. The LeafletMap also emits its initial viewport
  // after mount, but calling here guarantees facilities load even if
  // that event fires before MapView's listeners are ready.
  loadFacilities();
});

watch(activeLayer, (next) => {
  // Keep the URL in sync so browser back/forward restores the layer.
  router.replace({ ...route, query: { ...route.query, layer: next } });
  // Layer changes invalidate every cached pin: the new layer's
  // facility cfg likely differs, and the previous layer's pin types
  // may not be in the new option list at all.
  facilityCache.value = new Map();
  selectedFacilityTypes.value = [...facilityCfg(next).defaults];
  prevSelectedTypes = [...selectedFacilityTypes.value];
  loadLayer();
});
// On facility-type selection change, only remove pins for the types
// the user actually deselected. Newly-added types get fetched in
// loadFacilities() and merged. This avoids the iter3 bug where every
// type change wiped the cache and the per-call 200-row cap on the
// combined fetch silently dropped pins for less-numerous types.
watch(selectedFacilityTypes, (next) => {
  const dropped = new Set(prevSelectedTypes.filter(t => !next.includes(t)));
  if (dropped.size) {
    const kept = new Map();
    for (const [id, f] of facilityCache.value.entries()) {
      if (!dropped.has(f.type)) kept.set(id, f);
    }
    facilityCache.value = kept;
  }
  prevSelectedTypes = [...next];
  loadFacilities();
}, { deep: true });

const facilities = computed(() => Array.from(facilityCache.value.values()));

async function loadLgaBoundaries() {
  loading.value = true;
  loadError.value = null;
  try {
    lgaBoundaries.value = await api.getLgaBoundaries();
  } catch (err) {
    loadError.value = err.message?.includes('not loaded')
      ? `${err.message} The map will look empty until then.`
      : `Could not load boundaries: ${err.message}`;
    lgaBoundaries.value = null;
  } finally {
    loading.value = false;
  }
}

// SA2 boundaries are heavier (~525 polygons) than the 79 LGAs, so we
// only fetch them when an SA2-grain layer is activated. Cached after
// the first load.
async function ensureSa2Boundaries() {
  if (sa2Boundaries.value) return;
  try {
    sa2Boundaries.value = await api.getSa2Boundaries();
  } catch (err) {
    loadError.value = `Could not load SA2 boundaries: ${err.message}`;
    sa2Boundaries.value = null;
  }
}

// Monotonic request id so a slow response for a previously-active
// layer can't overwrite the data of the now-active layer. Earlier
// behaviour: click Safety → click Communities quickly → if Safety's
// response landed after Communities', the map went back to Safety
// while activeLayer said Communities.
let layerRequestId = 0;

async function loadLayer() {
  const requestId   = ++layerRequestId;
  const target      = activeLayer.value;
  const prevGrain   = layerData.value?.grain;
  // Only wipe the previous layer if the grain is changing (LGA → SA2 or
  // vice versa). Keeping old data during a same-grain switch stops the
  // brief "all polygons turn no-data grey" flicker while the fetch is
  // in flight. When grain changes we must clear because the boundary set
  // also changes and keying SA2 values against LGA polygons produces
  // wrong colours.
  if (prevGrain !== undefined && prevGrain !== (target === 'clusters' || target === 'forecast-pressure' ? 'sa2' : 'lga')) {
    layerData.value = null;
  }
  loading.value = true;
  try {
    const next = await api.getMapLayer(target);
    if (requestId !== layerRequestId) return;
    if (next?.grain === 'sa2') await ensureSa2Boundaries();
    if (requestId !== layerRequestId) return;
    layerData.value = next;
  } catch {
    if (requestId === layerRequestId) layerData.value = null;
  } finally {
    if (requestId === layerRequestId) loading.value = false;
  }
}

async function loadFacilities() {
  if (!selectedFacilityTypes.value.length) {
    facilityCache.value = new Map();
    return;
  }
  // One request per selected type so the API's 200-row cap applies
  // per type instead of being shared across the whole selection.
  // Combined fetches would silently drop pins for the types whose
  // facility_id range the DB happens to scan last.
  const requests = selectedFacilityTypes.value.map(type => {
    const params = { types: type };
    if (viewportBbox) params.bbox = viewportBbox.join(',');
    return api.getMapFacilities(params).catch(() => ({ facilities: [] }));
  });
  const responses = await Promise.all(requests);
  const next = new Map(facilityCache.value);
  for (const res of responses) {
    for (const f of (res.facilities || [])) {
      if (f.id != null) next.set(f.id, f);
    }
  }
  facilityCache.value = next;
}

async function onSelectLga(payload) {
  selectedLga.value = payload;
  sa2List.value = [];
  sa2Error.value = null;
  // Scroll the panel into view so users don't have to hunt for it.
  await nextTick();
  selectedCardEl.value?.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
  if (!payload?.lga_name) return;
  sa2Loading.value = true;
  try {
    const rows = await api.searchAreas(payload.lga_name);
    sa2List.value = rows.slice(0, 12);
  } catch (err) {
    sa2Error.value = `Could not load areas in this LGA: ${err.message}`;
  } finally {
    sa2Loading.value = false;
  }
}

function clearSelection() {
  selectedLga.value = null;
  sa2List.value = [];
}

// SA2-grain layers (clusters, forecast) - clicking a single SA2 polygon
// drops the user straight into that area's dashboard. No side panel
// needed since there's nothing further to drill into.
function onSelectSa2({ sa2_code }) {
  if (!sa2_code) return;
  router.push({ name: 'area', params: { sa2_code } });
}

function onViewportChange({ bbox }) {
  viewportBbox = bbox;
  loadFacilities();
}

function postcodeChip(r) {
  const list = Array.isArray(r.postcodes) ? r.postcodes : [];
  if (list.length === 0) return r.postcode || '';
  if (list.length <= 3) return list.join(', ');
  return `${list.slice(0, 3).join(', ')} +${list.length - 3}`;
}

function formatSelectedValue(v) {
  if (v == null) return 'no data';
  if (activeLayer.value === 'affordability') return `$${Math.round(v)} / week`;
  if (activeLayer.value === 'isolation')     return `${v.toFixed(1)} / 100`;
  if (activeLayer.value === 'seifa')         return `${Math.round(v)} (IRSD)`;
  if (activeLayer.value === 'aged-care')     return `${v.toFixed(2)} per 1,000 over-65s`;
  return `${v.toFixed(2)} per 1,000 over-65s`;
}
</script>

<style scoped>
.page {
  --bg: #FAFAF8; --black: #181410; --rust: #BE3B1C; --muted: #706B67;
  --border: #E0DAD4; --surface: #F2EDE7;
  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;
  min-height: 100vh; background: var(--bg);
  font-family: var(--font-body); color: var(--black);
  display: flex;
  flex-direction: column;
}

@keyframes heroFadeUp {
  from { opacity: 0; transform: translateY(18px); }
  to   { opacity: 1; transform: translateY(0); }
}
@keyframes heroRuleIn {
  from { opacity: 0; transform: scaleX(0); }
  to   { opacity: 1; transform: scaleX(1); }
}
.anim-rule { animation: heroRuleIn 0.45s ease forwards; opacity: 0; transform-origin: left; }
.anim-h1   { animation: heroFadeUp 0.5s ease 0.08s forwards; opacity: 0; }
.anim-lede { animation: heroFadeUp 0.5s ease 0.18s forwards; opacity: 0; }

.hero-rule {
  display: block;
  width: 48px;
  height: 3px;
  background: var(--rust);
  margin-bottom: 18px;
  border-radius: 2px;
}

@media (prefers-reduced-motion: reduce) {
  .anim-rule, .anim-h1, .anim-lede {
    animation: none !important;
    opacity: 1 !important;
    transform: none !important;
  }
}

.back-btn {
  display: inline-flex; align-items: center;
  gap: 6px;
  text-decoration: none; color: var(--black);
  font-size: 0.95rem; font-weight: 600;
  padding: 8px 14px;
  border: 1px solid var(--muted); border-radius: 4px;
  min-height: 44px; background: transparent;
  cursor: pointer;
  font-family: var(--font-body);
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }
.back-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.content { max-width: 1280px; margin: 0 auto; padding: 40px 24px 64px; width: 100%; box-sizing: border-box; }

.hero { margin-bottom: 24px; }
h1 {
  font-family: var(--font-display);
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 900; margin: 0 0 10px; letter-spacing: -0.02em;
  text-wrap: balance;
}
.lede {
  font-size: 1.02rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6;
  margin: 0;
}

.controls {
  display: flex;
  flex-direction: column;
  gap: 12px;
  margin-bottom: 14px;
}
.controls-row {
  display: flex;
  gap: 18px;
  flex-wrap: wrap;
  align-items: flex-start;
}

.csv-btn {
  display: inline-flex;
  align-items: center;
  align-self: center;
  gap: 8px;
  text-decoration: none;
  background: #1A5748;
  color: #FFFFFF;
  border: 2px solid #1A5748;
  font-family: var(--font-body);
  font-size: 0.92rem;
  font-weight: 700;
  padding: 10px 16px;
  border-radius: 4px;
  min-height: 44px;
  letter-spacing: 0.02em;
}
.csv-btn:hover { background: #143F35; border-color: #143F35; }
.csv-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.csv-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 22px;
  height: 22px;
  background: rgba(255,255,255,0.18);
  border-radius: 3px;
  font-weight: 700;
}

.layer-hint {
  font-size: 0.88rem;
  color: var(--muted);
  margin: 0 0 8px;
}
.geo-inline-note {
  font-size: 0.84rem;
  color: var(--muted);
  line-height: 1.5;
  margin: 0 0 12px;
  padding: 8px 12px;
  background: var(--surface);
  border-radius: 4px;
  border-left: 3px solid var(--border);
}

.facility-toggle {
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 10px 16px;
  background: #FFFFFF;
  display: flex;
  flex-wrap: wrap;
  gap: 6px 18px;
  align-items: center;
}
.facility-toggle legend {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.08em;
  padding: 0 6px;
}
.facility-toggle label {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.95rem;
  cursor: pointer;
  user-select: none;
  min-height: 44px;
  padding: 0 4px;
}
.facility-toggle input {
  accent-color: var(--rust);
  cursor: pointer;
  width: 18px;
  height: 18px;
}
.facility-toggle input:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

/* Cluster toggle - sits next to the facility-type checkboxes. Reads
   as a segmented control rather than checkboxes so it's obvious only
   one mode is active at a time. */
.cluster-toggle {
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 6px 10px;
  background: #FFFFFF;
  display: flex;
  align-items: center;
  gap: 4px;
}
.cluster-toggle legend {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.08em;
  padding: 0 6px;
}
.cluster-opt {
  position: relative;
  display: inline-flex;
  align-items: center;
  padding: 8px 14px;
  font-size: 0.88rem;
  font-weight: 600;
  color: var(--black);
  background: var(--bg);
  border: 1px solid transparent;
  border-radius: 4px;
  cursor: pointer;
  user-select: none;
  min-height: 36px;
  transition: background 0.14s, border-color 0.14s, color 0.14s;
}
.cluster-opt input {
  position: absolute;
  opacity: 0;
  pointer-events: none;
}
.cluster-opt:hover { background: var(--surface); }
.cluster-opt.active {
  background: var(--black);
  color: #FFFFFF;
  border-color: var(--black);
}
.cluster-opt:focus-within {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

/* ── Geography hint (LGA + SA2 explainer) ────────────────────────────────── */
.geo-hint {
  display: flex;
  align-items: flex-start;
  gap: 12px;
  padding: 12px 16px;
  margin: 12px 0;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-left: 4px solid #2D4B8E;
  border-radius: 4px;
}
.geo-hint-icon {
  flex-shrink: 0;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 22px;
  height: 22px;
  margin-top: 1px;
  background: #2D4B8E;
  color: #FFFFFF;
  border-radius: 50%;
  font-family: 'Bitter', Georgia, serif;
  font-style: italic;
  font-weight: 700;
  font-size: 0.82rem;
  line-height: 1;
}
.geo-hint-text {
  margin: 0;
  font-size: 0.88rem;
  line-height: 1.55;
  color: #181410;
}
.geo-hint-text strong {
  color: #2D4B8E;
  font-weight: 800;
}

@media (max-width: 640px) {
  .geo-hint        { padding: 10px 12px; gap: 10px; }
  .geo-hint-text   { font-size: 0.84rem; }
}

.map-wrap {
  position: relative;
  height: clamp(440px, 65vh, 720px);
  border-radius: 6px;
  overflow: hidden;
  /* Scope the banner overlay's z-index within this container so it
     also cannot escape above the sticky navbar. */
  isolation: isolate;
}

.banner {
  position: absolute;
  z-index: 700;
  top: 16px;
  left: 50%;
  transform: translateX(-50%);
  background: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 4px;
  padding: 10px 16px;
  font-size: 0.9rem;
  box-shadow: 2px 2px 0 var(--black);
  margin: 0;
  max-width: 90%;
}
.banner.error { border-color: #BE3B1C; color: #98300F; }

.selected-card {
  margin-top: 18px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 18px 22px;
  display: flex;
  flex-direction: column;
  gap: 16px;
}
.sel-head {
  display: flex;
  gap: 32px;
  align-items: flex-start;
  flex-wrap: wrap;
}
.sel-body {
  border-top: 1px solid var(--surface);
  padding-top: 14px;
}
.sel-key {
  margin: 0 0 2px;
  font-size: 0.72rem;
  text-transform: uppercase;
  letter-spacing: 0.08em;
  color: var(--muted);
  font-weight: 700;
}
.sel-name, .sel-value {
  margin: 0;
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.15rem;
  font-variant-numeric: tabular-nums;
}
.muted { color: var(--muted); }
.small { font-size: 0.88rem; }

.sa2-list {
  list-style: none;
  padding: 0;
  margin: 10px 0 0;
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 8px;
}
.sa2-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  padding: 10px 14px;
  background: #FAFAF8;
  border: 1px solid var(--border);
  border-radius: 4px;
  text-decoration: none;
  color: var(--black);
  min-height: 48px;
  transition: border-color 0.14s, background 0.14s, padding-left 0.14s;
}
.sa2-link:hover {
  background: var(--surface);
  border-color: var(--rust);
  padding-left: 18px;
}
.sa2-link:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.sa2-name { font-weight: 600; font-size: 0.95rem; min-width: 0; }
.sa2-pc {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
  background: var(--surface);
  padding: 2px 6px;
  border-radius: 3px;
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
  margin-left: auto;
}
.sa2-arrow {
  color: var(--muted);
  font-size: 0.95rem;
  transition: transform 0.14s, color 0.14s;
}
.sa2-link:hover .sa2-arrow { color: var(--rust); transform: translateX(3px); }

.text-btn {
  background: none;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 10px 14px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
  color: var(--black);
}
.text-btn:hover { border-color: var(--rust); color: var(--rust); }
.text-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.close-btn { margin-left: auto; }

@media (max-width: 720px) {
  .content { padding: 24px 12px 48px; }
  .controls { flex-direction: column; align-items: stretch; }
  .facility-toggle { gap: 4px 14px; }
}

@media (max-width: 480px) {
  .map-wrap { height: clamp(380px, 70vh, 520px); }
  .sa2-list { grid-template-columns: 1fr; }
}

@media (max-width: 360px) {
  .controls { gap: 10px; }
}
</style>
