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
        <h1 class="anim-h1">Interactive Victoria Map</h1>
        <p class="lede anim-lede">
          Switch between isolation, affordability, health access,
          aged-care capacity and SEIFA disadvantage across Victoria's
          79 Local Government Areas (LGAs). Toggle facility pins to
          see what is on the ground, and use the filter to grey out
          areas that do not meet your minimums.
        </p>
      </header>

      <div class="controls" role="toolbar" aria-label="Map controls">
        <!-- Row 1: layer toggle always gets its own row so the
             facility + pin-display controls below it sit in a
             consistent place across every layer. Earlier behaviour
             let narrow layers (Safety has one facility type, Aged
             care has two) wrap their toggles up next to the layer
             buttons, which made the controls feel different per
             layer. -->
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

          <fieldset v-if="facilityOptions.length" class="cluster-toggle" role="radiogroup" aria-label="How to display pins">
            <legend>Pin display</legend>
            <label class="cluster-opt" :class="{ active: groupMarkers }">
              <input type="radio" :value="true"  v-model="groupMarkers" />
              <span>Group nearby pins</span>
            </label>
            <label class="cluster-opt" :class="{ active: !groupMarkers }">
              <input type="radio" :value="false" v-model="groupMarkers" />
              <span>Show every pin</span>
            </label>
          </fieldset>

          <a
            v-if="activeLayer === 'forecast-pressure'"
            class="csv-btn"
            :href="forecastCsvUrl"
            download
            aria-label="Download the 2026 health-service pressure forecast as CSV"
          >
            <span class="csv-icon" aria-hidden="true">↓</span>
            Export forecast CSV
          </a>
        </div>
      </div>

      <!-- Filter bar: isolation gets CCS + rent, affordability gets rent only.
           All other tabs (safety, seifa, health-gap, aged-care) and SA2
           layers (communities, forecast-pressure) get no filter bar. -->
      <fieldset
        v-if="activeLayer === 'isolation' || activeLayer === 'affordability'"
        class="filter-bar"
        aria-label="Wellbeing filter"
      >
        <legend>Filter areas</legend>
        <div class="filter-inner">
          <div v-if="activeLayer === 'isolation'" class="filter-cell">
            <label for="map-min-ccs">Min Community Connectedness Score</label>
            <input
              id="map-min-ccs"
              v-model.number="minCcs"
              type="number"
              min="0"
              max="100"
              step="1"
              inputmode="numeric"
              placeholder="any"
            />
          </div>
          <div class="filter-cell">
            <label for="map-max-rent">Max rent vs Age Pension %</label>
            <input
              id="map-max-rent"
              v-model.number="maxRentRatio"
              type="number"
              min="10"
              max="200"
              step="1"
              inputmode="numeric"
              placeholder="any"
            />
          </div>
          <div class="filter-summary" aria-live="polite">
            <strong>{{ qualifyingCount }}</strong>
            of {{ totalLgaCount }} LGAs match
            <span class="filter-hint" v-if="!hasFilter">(enter a value above to filter)</span>
          </div>
          <button
            v-if="hasFilter"
            type="button"
            class="text-btn"
            @click="clearFilter"
          >Clear filter</button>
        </div>
      </fieldset>

      <!-- SEIFA explanation shown only when that layer is active. -->
      <div
        v-if="activeLayer === 'seifa'"
        class="geo-hint seifa-hint"
        role="note"
        aria-label="What SEIFA means"
      >
        <span class="geo-hint-icon" aria-hidden="true">i</span>
        <p class="geo-hint-text">
          <strong>SEIFA</strong> is a set of indexes the ABS publishes after each Census. The score shown here
          is the <strong>IRSD</strong> (Index of Relative Socio-economic Disadvantage),
          published for every suburb in Australia. A <strong>lower score means more
          disadvantage</strong> in that area: lower incomes, less education, higher unemployment.
          A higher score means the area is relatively better off. It measures the area's overall
          character, not individual people.
        </p>
      </div>

      <!-- Geography legend - explains the two grains used on the map -->
      <div class="geo-hint" role="note" aria-label="What LGA and SA2 mean">
        <span class="geo-hint-icon" aria-hidden="true">i</span>
        <p class="geo-hint-text">
          <GlossaryTerm term-key="lga"><strong>LGA</strong></GlossaryTerm>
          = Local Government Area (Victoria's 79 councils, like Ballarat
          or Yarra Ranges).
          <GlossaryTerm term-key="sa2"><strong>SA2</strong></GlossaryTerm>
          = Statistical Area Level 2 (smaller ABS geographies inside each
          LGA, roughly suburb-sized).
          The Communities and
          <GlossaryTerm term-key="future_demand">Future Demand</GlossaryTerm>
          layers use SA2. Everything else is at LGA level.
        </p>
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
          :dimmed-codes="dimmedCodes"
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
          { label: 'Search a specific suburb', body: 'Type a suburb or 4-digit postcode', icon: '🔍', accent: 'rust', to: { name: 'home' } },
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
import { RouterLink, useRouter } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import LeafletMap from '../components/LeafletMap.vue';
import GlossaryTerm from '../components/GlossaryTerm.vue';
import MapLayerToggle from '../components/MapLayerToggle.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import api from '../services/api';

const STORAGE_KEY = 'sw-map-filter';

const router = useRouter();
function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}

const activeLayer    = ref('isolation');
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

// Filter state - rehydrate from sessionStorage so the filter survives
// layer toggles and panning. AC2.4.8.
const minCcs       = ref(null);
const maxRentRatio = ref(null);
try {
  const saved = JSON.parse(sessionStorage.getItem(STORAGE_KEY) || 'null');
  if (saved) {
    if (Number.isFinite(saved.minCcs))       minCcs.value       = saved.minCcs;
    if (Number.isFinite(saved.maxRentRatio)) maxRentRatio.value = saved.maxRentRatio;
  }
} catch { /* ignore corrupt storage */ }

watch([minCcs, maxRentRatio], ([c, r]) => {
  try {
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify({ minCcs: c, maxRentRatio: r }));
  } catch { /* private mode etc. - filter still works in-memory */ }
});

// Cache of supporting layer values so the filter doesn't depend on
// which layer is currently rendered. Loaded once on mount.
const ccsByLga         = ref(new Map());   // lga_code → CCS
const rentRatioByLga   = ref(new Map());   // lga_code → rent-to-pension ratio
const filterDataLoaded = ref(false);

const hasFilter = computed(() =>
  (minCcs.value > 0) || (maxRentRatio.value > 0)
);

// Set of LGA codes that DO NOT meet the filter. Empty when no filter
// is active OR when the supporting data hasn't loaded yet (avoids the
// brief "everything is dimmed" flash on hard refresh while ccsByLga
// is still loading). AC2.4.6. Only meaningful on LGA-grain layers; the
// filter doesn't make sense on the SA2 cluster layer so it's skipped.
const dimmedCodes = computed(() => {
  if (!hasFilter.value || !boundaries.value) return new Set();
  if (!filterDataLoaded.value) return new Set();
  if (layerData.value?.grain === 'sa2') return new Set();
  const out = new Set();
  for (const f of boundaries.value.features) {
    const code  = f.properties.lga_code;
    const ccs   = ccsByLga.value.get(code);
    const rent  = rentRatioByLga.value.get(code);
    let dimmed = false;
    if (minCcs.value > 0       && (ccs == null  || ccs  < minCcs.value))       dimmed = true;
    if (maxRentRatio.value > 0 && (rent == null || rent > maxRentRatio.value)) dimmed = true;
    if (dimmed) out.add(code);
  }
  return out;
});

const totalLgaCount = computed(() =>
  boundaries.value?.features?.length ?? 0
);

const qualifyingCount = computed(() =>
  totalLgaCount.value - dimmedCodes.value.size
);

const activeLayerLabel = computed(() => layerData.value?.label || activeLayer.value);

// CSV export endpoint for the 2026 forecast layer (AC3.4.8).
// Uses the same base URL the axios client points at so a relative
// proxy in dev and the absolute VM URL in prod both work.
const forecastCsvUrl = computed(() => {
  const base = import.meta.env.VITE_API_URL || '/api';
  return `${base.replace(/\/+$/, '')}/forecast/export.csv`;
});

onMounted(async () => {
  await Promise.all([loadLgaBoundaries(), loadLayer(), loadFilterData()]);
  // Load facilities for the initial viewport without waiting for a
  // pan/zoom event. The LeafletMap also emits its initial viewport
  // after mount, but calling here guarantees facilities load even if
  // that event fires before MapView's listeners are ready.
  loadFacilities();
});

watch(activeLayer, (next) => {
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

// Pull the isolation + affordability layers once so the filter has
// data regardless of which layer the user is currently viewing.
async function loadFilterData() {
  try {
    const [iso, aff] = await Promise.all([
      api.getMapLayer('isolation'),
      api.getMapLayer('affordability'),
    ]);
    ccsByLga.value = new Map((iso?.values || []).map(v => [v.lga_code, v.value]));
    // Affordability layer returns median weekly rent. Convert to
    // rent-to-pension ratio (the field the filter expects).
    // Mirrors Sheng's pension_rate_config seed.
    const PENSION_WEEKLY = 550.15;
    rentRatioByLga.value = new Map(
      (aff?.values || []).map(v => [
        v.lga_code,
        v.value == null ? null : (v.value / PENSION_WEEKLY) * 100,
      ])
    );
    filterDataLoaded.value = true;
  } catch {
    /* filter just doesn't activate; map still works */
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

function clearFilter() {
  minCcs.value = null;
  maxRentRatio.value = null;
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

/* Filter bar: sits between the layer/facility toggles and the map. */
.filter-bar {
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 10px 16px 14px;
  background: #FFFFFF;
  margin-bottom: 16px;
}
.filter-bar legend {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.08em;
  padding: 0 6px;
}
.filter-inner {
  display: grid;
  grid-template-columns: 1fr 1fr auto auto;
  gap: 14px;
  align-items: end;
}
.filter-cell { display: flex; flex-direction: column; gap: 6px; }
.filter-cell label {
  font-size: 0.82rem;
  font-weight: 600;
}
.filter-cell input {
  border: 2px solid var(--border);
  border-radius: 4px;
  padding: 8px 10px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-variant-numeric: tabular-nums;
  background: #FFFFFF;
  min-height: 42px;
}
.filter-cell input:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
  border-color: var(--rust);
}
.filter-summary {
  font-size: 0.92rem;
  align-self: center;
  padding: 4px 0;
}
.filter-hint {
  color: var(--muted);
  font-size: 0.82rem;
}
.filter-summary strong {
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.15rem;
  color: var(--rust);
  font-variant-numeric: tabular-nums;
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
  .filter-inner {
    grid-template-columns: 1fr 1fr;
    align-items: stretch;
  }
  .filter-summary { grid-column: 1 / -1; }
  .filter-bar .text-btn { grid-column: 1 / -1; width: 100%; }
}

@media (max-width: 480px) {
  .map-wrap { height: clamp(380px, 70vh, 520px); }
  .sa2-list { grid-template-columns: 1fr; }
}

@media (max-width: 360px) {
  /* Single-column filter on very narrow phones. */
  .filter-inner {
    grid-template-columns: 1fr;
  }
  .filter-summary { grid-column: 1; }
  .filter-bar .text-btn { width: 100%; }
  .controls { gap: 10px; }
}
</style>
