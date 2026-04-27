<!--
  Epic 2.4 - Interactive Victoria Map
  Wires LeafletMap to the three layer endpoints, the facility points
  endpoint, and a layer toggle. Facility types can be toggled on/off
  via checkboxes on the right.
-->
<template>
  <div class="page">
    <AppNavbar aria-label="Page navigation">
      <template #left>
        <RouterLink to="/" class="back-btn" aria-label="Back to search">Back to search</RouterLink>
      </template>
    </AppNavbar>

    <main id="main-content" class="content" role="main">

      <header class="hero">
        <span class="hero-rule anim-rule" aria-hidden="true"></span>
        <h1 class="anim-h1">Interactive Victoria Map</h1>
        <p class="lede anim-lede">
          Switch between isolation, affordability and health-access
          layers across Victoria's 79 LGAs. Toggle facility pins to see
          what is actually on the ground.
        </p>
      </header>

      <div class="controls" role="toolbar" aria-label="Map controls">
        <MapLayerToggle v-model="activeLayer" />

        <fieldset class="facility-toggle">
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
      </div>

      <div class="map-wrap" :class="{ loading: loading }">
        <p v-if="loadError" class="banner error" role="alert">
          {{ loadError }}
        </p>
        <p v-else-if="!boundaries && loading" class="banner" role="status">
          Loading boundaries
        </p>

        <LeafletMap
          ref="leafletRef"
          :boundaries="boundaries"
          :layer-data="layerData"
          :facilities="facilities"
          :active-layer="activeLayer"
          @select-lga="onSelectLga"
          @viewport-change="onViewportChange"
        />
      </div>

      <aside v-if="selectedLga" class="selected-card" aria-live="polite">
        <div>
          <p class="sel-key">Selected LGA</p>
          <p class="sel-name">{{ selectedLga.lga_name }}</p>
        </div>
        <div>
          <p class="sel-key">{{ activeLayerLabel }}</p>
          <p class="sel-value">{{ formatSelectedValue(selectedLga.value) }}</p>
        </div>
        <button type="button" class="text-btn" @click="selectedLga = null">Clear</button>
      </aside>
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { RouterLink } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import LeafletMap from '../components/LeafletMap.vue';
import MapLayerToggle from '../components/MapLayerToggle.vue';
import api from '../services/api';

// Toggle key on the v-model maps to backend's layer keys with the
// same name except 'health-gap' (kebab-case in URL too).
const activeLayer = ref('isolation');
const boundaries  = ref(null);
const layerData   = ref(null);
const facilities  = ref([]);
const selectedLga = ref(null);
const loading     = ref(false);
const loadError   = ref(null);

const leafletRef = ref(null);

const facilityOptions = [
  { key: 'gp',               label: 'GPs' },
  { key: 'pharmacy',         label: 'Pharmacies' },
  { key: 'hospital',         label: 'Hospitals' },
  { key: 'aged_care',        label: 'Aged care' },
  { key: 'library',          label: 'Libraries' },
  { key: 'community_centre', label: 'Community centres' },
];

const selectedFacilityTypes = ref(['gp', 'pharmacy']);
let viewportBbox = null;

const activeLayerLabel = computed(() => layerData.value?.label || activeLayer.value);

onMounted(async () => {
  await Promise.all([loadBoundaries(), loadLayer()]);
});

watch(activeLayer, loadLayer);
watch(selectedFacilityTypes, () => loadFacilities(), { deep: true });

async function loadBoundaries() {
  loading.value = true;
  loadError.value = null;
  try {
    boundaries.value = await api.getLgaBoundaries();
  } catch (err) {
    loadError.value = err.message?.includes('not loaded')
      ? `${err.message} The map will look empty until then.`
      : `Could not load boundaries: ${err.message}`;
    boundaries.value = null;
  } finally {
    loading.value = false;
  }
}

async function loadLayer() {
  try {
    layerData.value = await api.getMapLayer(activeLayer.value);
  } catch (err) {
    layerData.value = null;
  }
}

async function loadFacilities() {
  if (!selectedFacilityTypes.value.length) {
    facilities.value = [];
    return;
  }
  try {
    const params = { types: selectedFacilityTypes.value.join(',') };
    if (viewportBbox) params.bbox = viewportBbox.join(',');
    const res = await api.getMapFacilities(params);
    facilities.value = res.facilities || [];
  } catch (err) {
    facilities.value = [];
  }
}

function onSelectLga(payload) {
  selectedLga.value = payload;
}

function onViewportChange({ bbox }) {
  viewportBbox = bbox;
  // Refresh facilities when the user pans/zooms (cheap, 200-point cap).
  loadFacilities();
}

function formatSelectedValue(v) {
  if (v == null) return 'no data';
  if (activeLayer.value === 'affordability') return `$${Math.round(v)} / week`;
  if (activeLayer.value === 'isolation')     return `${v.toFixed(1)} / 100`;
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
  text-decoration: none; color: var(--black);
  font-size: 0.92rem; font-weight: 600;
  padding: 8px 14px;
  border: 1px solid var(--border); border-radius: 4px;
  min-height: 36px; background: var(--bg);
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }

.content { max-width: 1280px; margin: 0 auto; padding: 40px 24px 64px; }

.hero { margin-bottom: 24px; }
h1 {
  font-family: var(--font-display);
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 900; margin: 0 0 10px; letter-spacing: -0.02em;
}
.lede {
  font-size: 1.02rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6;
  margin: 0;
}

.controls {
  display: flex;
  gap: 18px;
  flex-wrap: wrap;
  align-items: flex-start;
  margin-bottom: 16px;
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
  gap: 6px;
  font-size: 0.92rem;
  cursor: pointer;
  user-select: none;
}
.facility-toggle input { accent-color: var(--rust); cursor: pointer; }

.map-wrap {
  position: relative;
  height: clamp(440px, 65vh, 720px);
  border-radius: 6px;
  overflow: hidden;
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
  padding: 16px 22px;
  display: flex;
  gap: 32px;
  align-items: center;
  flex-wrap: wrap;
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
.text-btn {
  margin-left: auto;
  background: none;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 8px 14px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 36px;
}
.text-btn:hover { border-color: var(--rust); color: var(--rust); }

@media (max-width: 720px) {
  .content { padding: 24px 12px 48px; }
  .controls { flex-direction: column; align-items: stretch; }
  .facility-toggle { gap: 4px 14px; }
}
</style>
