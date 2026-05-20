<!--
  Epic 2.3 - Health Service Gap Finder
  Top: pick an SA2 and see its services vs the metro Melbourne baseline.
  Bottom: filter form to find SA2s meeting per-1,000-over-65 thresholds.
-->
<template>
  <div class="page">
    <AppNavbar
      aria-label="Page navigation"
      :features="features"
    >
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
        <h1 class="anim-h1">Health Service Gap Finder</h1>
        <p class="lede anim-lede">
          Compare an area's GP, hospital, pharmacy and aged-care
          coverage against the Greater Melbourne baseline. Then filter
          across services to find areas that hit a minimum on each.
          Counts come from the
          <GlossaryTerm term-key="nhsd">National Health Services Directory</GlossaryTerm>;
          aged-care places from
          <GlossaryTerm term-key="aihw">AIHW</GlossaryTerm>.
        </p>
      </header>

      <!-- Section 1: single-area comparison -->
      <section class="picker-wrap scroll-reveal" aria-label="Pick an area to compare">
        <h2 class="sec-h2">Compare one area to metro Melbourne</h2>
        <div class="picker">
          <label for="hg-input" class="sr-only">Search by suburb or postcode</label>
          <input
            id="hg-input"
            v-model="pickerQuery"
            type="search"
            class="picker-input"
            placeholder="Search by suburb or postcode"
            autocomplete="off"
            spellcheck="false"
          />
          <ul
            v-if="pickerResults.length > 0"
            class="picker-results"
            role="listbox"
          >
            <li
              v-for="r in pickerResults"
              :key="r.sa2_code"
              class="picker-item"
              role="option"
              tabindex="0"
              @click="selectArea(r.sa2_code)"
              @keyup.enter="selectArea(r.sa2_code)"
            >
              <div class="pi-left">
                <span class="pi-name">{{ r.sa2_name }}</span>
                <span class="pi-lga" v-if="r.lga_name">{{ r.lga_name }}</span>
              </div>
              <span class="pi-pc" v-if="postcodeChip(r)">{{ postcodeChip(r) }}</span>
            </li>
          </ul>
        </div>
      </section>

      <section
        v-if="loading"
        class="panel-skeleton"
        aria-live="polite"
        aria-busy="true"
      >
        <span class="sr-only">Loading service counts</span>
        <div class="skel-head">
          <AppSkeleton width="200px" height="22px" />
          <AppSkeleton width="120px" height="16px" rounded="3px" />
        </div>
        <div v-for="n in 4" :key="n" class="skel-metric">
          <div class="skel-metric-head">
            <AppSkeleton width="140px" height="16px" />
            <AppSkeleton width="80px" height="18px" rounded="3px" />
          </div>
          <AppSkeleton height="12px" rounded="6px" />
          <div class="skel-metric-body">
            <AppSkeleton width="60px" height="20px" />
            <AppSkeleton width="60px" height="20px" />
            <AppSkeleton width="60px" height="20px" />
            <AppSkeleton width="60px" height="20px" />
          </div>
        </div>
      </section>

      <section v-else-if="error" class="state error" role="alert">
        <p class="state-head">We couldn't load healthcare data</p>
        <p class="state-body">
          The data server didn't respond. Refresh in a moment, or pick
          a different area.
        </p>
        <div class="state-actions">
          <button class="state-btn" type="button" @click="loadGap">Try again</button>
          <RouterLink :to="{ name: 'home' }" class="state-btn secondary">Search another area</RouterLink>
        </div>
      </section>

      <section
        v-else-if="!sa2Code"
        class="state empty"
        aria-label="Pick an area to see a comparison"
      >
        <p class="state-head">Start with a Victorian area</p>
        <p class="state-body">
          Type a suburb name or 4-digit postcode below and we'll show GP,
          hospital, pharmacy and aged-care coverage compared against
          the Greater Melbourne baseline.
        </p>
      </section>

      <HealthGapPanel v-else-if="gapData" :data="gapData" class="scroll-reveal" />

      <!-- Section 2: filter -->
      <section class="filter-wrap scroll-reveal" aria-label="Filter areas by service thresholds">
        <h2 class="sec-h2">Find areas that meet your minimums</h2>
        <p class="muted small">
          Fill in one column or several. Results match every limit
          you set, so adding more columns narrows the list. Leave any
          field blank to ignore it.
          Health thresholds use a per-1,000 over-65s rate, so areas
          with very different populations sit on the same scale.
          For reference, Greater Melbourne averages around 7 GPs and
          4 pharmacies per 1,000 over-65s.
        </p>

        <form @submit.prevent="runFilter">
          <fieldset class="filter-fieldset">
            <legend>Health services</legend>
            <div class="filter-grid">
              <div class="filter-row">
                <label for="t-gp">GP clinics <span class="unit-hint">per 1,000 over-65s</span></label>
                <input id="t-gp" v-model.number="filters.gp" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 5">
              </div>
              <div class="filter-row">
                <label for="t-pharmacy">Pharmacies <span class="unit-hint">per 1,000 over-65s</span></label>
                <input id="t-pharmacy" v-model.number="filters.pharmacy" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 3">
              </div>
              <div class="filter-row">
                <label for="t-hospital">Hospitals <span class="unit-hint">per 1,000 over-65s</span></label>
                <input id="t-hospital" v-model.number="filters.hospital" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 1">
              </div>
              <div class="filter-row">
                <label for="t-aged">Aged-care places <span class="unit-hint">per 1,000 over-65s</span></label>
                <input id="t-aged" v-model.number="filters.aged_care" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 50">
              </div>
            </div>
          </fieldset>

          <fieldset class="filter-fieldset">
            <legend>How close services need to be (km)</legend>
            <p class="muted small">
              Distance is from the <GlossaryTerm term-key="sa2">SA2</GlossaryTerm> centre to the nearest facility.
              Leave blank to ignore that limit.
            </p>
            <div class="filter-grid">
              <div class="filter-row">
                <label for="t-km-gp">Nearest GP <span class="unit-hint">within km</span></label>
                <input id="t-km-gp" v-model.number="filters.km_to_gp" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 5">
              </div>
              <div class="filter-row">
                <label for="t-km-hospital">Nearest hospital <span class="unit-hint">within km</span></label>
                <input id="t-km-hospital" v-model.number="filters.km_to_hospital" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 20">
              </div>
              <div class="filter-row">
                <label for="t-km-aged">Nearest aged care <span class="unit-hint">within km</span></label>
                <input id="t-km-aged" v-model.number="filters.km_to_aged_care" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 15">
              </div>
              <div class="filter-row">
                <label for="t-km-pharm">Nearest pharmacy <span class="unit-hint">within km</span></label>
                <input id="t-km-pharm" v-model.number="filters.km_to_pharmacy" type="number" min="0" step="1" inputmode="decimal" placeholder="e.g. 5">
              </div>
            </div>
          </fieldset>

          <fieldset class="filter-fieldset">
            <legend>Wellbeing and budget</legend>
            <div class="filter-grid">
              <div class="filter-row">
                <label for="t-ccs"><GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm> (min)</label>
                <input id="t-ccs" v-model.number="filters.min_ccs" type="number" min="0" max="100" step="1" inputmode="numeric" placeholder="e.g. 50">
              </div>
              <div class="filter-row">
                <label for="t-rent">Rent vs <GlossaryTerm term-key="age_pension">Age Pension</GlossaryTerm> % (max)</label>
                <input id="t-rent" v-model.number="filters.max_rent_ratio" type="number" min="10" max="200" step="1" inputmode="numeric" placeholder="e.g. 60">
              </div>
            </div>
          </fieldset>

          <div class="filter-actions">
            <button type="submit" class="primary" :disabled="filterLoading">
              {{ filterLoading ? 'Filtering…' : 'Run filter' }}
            </button>
            <button type="button" class="text-btn" @click="resetFilters">Clear all</button>
          </div>
        </form>

        <div v-if="filterError" class="state error" role="alert">
          <p class="state-body">{{ filterError }}</p>
        </div>

        <div v-else-if="filterResult" class="filter-result">
          <!-- Active-filters strip: shows which limits the user actually
               sent on the last run, joined by "and" so the AND semantics
               read on screen. -->
          <div
            v-if="activeFilterChips.length"
            class="applied-filters"
            aria-label="Filters applied to these results"
          >
            <span class="applied-label">Filters applied:</span>
            <span
              v-for="(chip, i) in activeFilterChips"
              :key="chip.key"
              class="applied-chip"
            >
              {{ chip.label }}<span
                v-if="i < activeFilterChips.length - 1"
                class="applied-and"
                aria-hidden="true"
              > and </span>
            </span>
          </div>
          <p class="muted small">
            {{ filterResult.total_returned }} area{{ filterResult.total_returned === 1 ? '' : 's' }} match.
            Health columns show services per 1,000 residents aged 65+;
            higher means better access. Rent % is rent as a share of
            the single Age Pension.
          </p>
          <div v-if="filterResult.areas.length === 0" class="state empty filter-empty">
            <p class="state-head">No areas hit every threshold.</p>
            <p class="state-body">
              The combination is strict. Try loosening one of the
              minimums (or relaxing a distance cap), or compare a few
              hand-picked areas instead.
            </p>
            <div class="state-actions">
              <button type="button" class="state-btn" @click="resetFilters">Clear filters</button>
              <RouterLink :to="{ name: 'compare' }" class="state-btn secondary">Compare areas</RouterLink>
            </div>
          </div>

          <div v-else class="result-table" role="table" aria-label="Health access results, click column header to sort">
            <div class="row row-head" role="row">
              <button class="col-sort-btn" role="columnheader" @click="toggleSort('name')" :aria-sort="sortCol==='name' ? (sortDir==='desc'?'descending':'ascending') : 'none'">
                Area<span class="sort-arrow" aria-hidden="true">{{ sortCol==='name' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('gp')" :aria-sort="sortCol==='gp' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="GPs per 1,000 over-65s. Click to sort.">
                GP<span class="sort-arrow" aria-hidden="true">{{ sortCol==='gp' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('pharm')" :aria-sort="sortCol==='pharm' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="Pharmacies per 1,000 over-65s">
                Pharm.<span class="sort-arrow" aria-hidden="true">{{ sortCol==='pharm' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('hosp')" :aria-sort="sortCol==='hosp' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="Hospitals per 1,000 over-65s">
                Hosp.<span class="sort-arrow" aria-hidden="true">{{ sortCol==='hosp' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('aged')" :aria-sort="sortCol==='aged' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="Aged-care places per 1,000 over-65s">
                Aged<span class="sort-arrow" aria-hidden="true">{{ sortCol==='aged' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('ccs')" :aria-sort="sortCol==='ccs' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="Community Connectedness Score 0-100">
                CCS<span class="sort-arrow" aria-hidden="true">{{ sortCol==='ccs' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
              <button class="col-sort-btn cell-num" role="columnheader" @click="toggleSort('rent')" :aria-sort="sortCol==='rent' ? (sortDir==='desc'?'descending':'ascending') : 'none'" title="Rent as % of Age Pension. Lower means cheaper.">
                Rent %<span class="sort-arrow" aria-hidden="true">{{ sortCol==='rent' ? (sortDir==='desc'?'↓':'↑') : '↕' }}</span>
              </button>
            </div>
            <RouterLink
              v-for="a in sortedAreas"
              :key="a.sa2_code"
              :to="{ name: 'area', params: { sa2_code: a.sa2_code } }"
              class="row row-data"
              role="row"
            >
              <span class="cell-name" role="cell">
                <span class="row-area">{{ a.sa2_name }}</span>
                <span class="row-pop">{{ a.population_65_plus.toLocaleString() }} over-65s</span>
              </span>
              <span class="cell-num" role="cell">{{ a.gp.per_1000?.toFixed(1) }}</span>
              <span class="cell-num" role="cell">{{ a.pharmacy.per_1000?.toFixed(1) }}</span>
              <span class="cell-num" role="cell">{{ a.hospital.per_1000?.toFixed(1) }}</span>
              <span class="cell-num" role="cell">{{ a.aged_care.per_1000?.toFixed(1) }}</span>
              <span class="cell-num" role="cell">{{ a.ccs ?? '--' }}</span>
              <span class="cell-num" role="cell">{{ formatRatio(a.rent_to_pension_ratio) }}</span>
            </RouterLink>
          </div>
        </div>
      </section>

      <NextStepsRow
        v-if="sa2Code"
        :links="[
          { label: 'Community life here', body: 'Connectedness, volunteering and isolation risk', icon: '◇', accent: 'brown', to: { name: 'isolation', params: { sa2_code: sa2Code } } },
          { label: 'Future health needs on the map', body: 'See which areas will face more demand by 2026', icon: '⏱', accent: 'teal', to: { name: 'map' } },
          { label: 'Compare areas side by side', body: 'Add this area to a shortlist and compare', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
        ]"
      />

    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, ref, watch, onMounted } from 'vue';
import { useRoute, useRouter, RouterLink } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import AppSkeleton from '../components/AppSkeleton.vue';
import HealthGapPanel from '../components/HealthGapPanel.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import GlossaryTerm from '../components/GlossaryTerm.vue';
import { useScrollReveal } from '../composables/useScrollReveal';
import { useFeatures } from '../composables/useFeatures';
import api from '../services/api';
import { useAreaStore } from '../stores/area';

useScrollReveal();

const route   = useRoute();
const router  = useRouter();
const store   = useAreaStore();

// Falls back to the last SA2 the user viewed so jumping into Health Gap
// from the nav (no URL param) keeps context instead of forcing a search.
const sa2Code = computed(() => route.params.sa2_code || store.lastViewedSa2 || '');
const features = computed(() => useFeatures(sa2Code.value));

function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}

const gapData = ref(null);
const loading = ref(false);
const error   = ref(null);

// Monotonic request id so a slow response for the previously-viewed
// SA2 cannot overwrite the now-active one. Earlier behaviour: open
// Health Gap with Clayton (via lastViewedSa2) → pick Clarinda in the
// picker → if Clayton's onMount fetch returned after Clarinda's, the
// panel kept showing "Clayton" even though the URL and sa2Code were
// Clarinda.
let gapRequestId = 0;

async function loadGap() {
  if (!sa2Code.value) {
    gapData.value = null;
    return;
  }
  const requestId = ++gapRequestId;
  const target    = sa2Code.value;
  loading.value = true;
  error.value = null;
  try {
    const data = await api.getHealthGap(target);
    if (requestId !== gapRequestId) return;
    gapData.value = data;
    store.setLastViewedSa2(target);
  } catch (err) {
    if (requestId !== gapRequestId) return;
    error.value = err.message;
    gapData.value = null;
  } finally {
    if (requestId === gapRequestId) loading.value = false;
  }
}

onMounted(loadGap);
watch(sa2Code, loadGap);

// Inline picker
const pickerQuery   = ref('');
const pickerResults = ref([]);
let pickerTimer = null;

watch(pickerQuery, (val) => {
  clearTimeout(pickerTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2) {
    pickerResults.value = [];
    return;
  }
  pickerTimer = setTimeout(async () => {
    try {
      const rows = await api.searchAreas(trimmed);
      pickerResults.value = rows.slice(0, 5);
    } catch {
      pickerResults.value = [];
    }
  }, 300);
});

function selectArea(code) {
  pickerQuery.value = '';
  pickerResults.value = [];
  router.replace({ name: 'health-gap', params: { sa2_code: code } });
}

function postcodeChip(r) {
  const list = Array.isArray(r.postcodes) ? r.postcodes : [];
  if (list.length === 0) return r.postcode || '';
  if (list.length <= 3) return list.join(', ');
  return `${list.slice(0, 3).join(', ')} +${list.length - 3}`;
}

// Filter - includes the wellbeing dimensions (CCS + rent ratio) so a
// carer can ask "show me areas with at least N GPs AND a CCS over X
// AND rent below Y% of pension" in one go.
const filters = ref({
  gp: null, pharmacy: null, hospital: null, aged_care: null,
  km_to_gp: null, km_to_hospital: null, km_to_aged_care: null, km_to_pharmacy: null,
  min_ccs: null, max_rent_ratio: null,
});
const filterResult  = ref(null);
const filterLoading = ref(false);
const filterError   = ref(null);

// Column sort for the results table
const sortCol = ref('gp');
const sortDir = ref('desc');

function toggleSort(col) {
  if (sortCol.value === col) {
    sortDir.value = sortDir.value === 'desc' ? 'asc' : 'desc';
  } else {
    sortCol.value = col;
    sortDir.value = 'desc';
  }
}

const sortedAreas = computed(() => {
  if (!filterResult.value?.areas?.length) return [];
  const arr = [...filterResult.value.areas];
  const dir = sortDir.value === 'desc' ? -1 : 1;
  arr.sort((a, b) => {
    let va, vb;
    if (sortCol.value === 'name')     { va = a.sa2_name; vb = b.sa2_name; return dir * va.localeCompare(vb); }
    if (sortCol.value === 'gp')       { va = a.gp?.per_1000 ?? -1; vb = b.gp?.per_1000 ?? -1; }
    else if (sortCol.value === 'pharm') { va = a.pharmacy?.per_1000 ?? -1; vb = b.pharmacy?.per_1000 ?? -1; }
    else if (sortCol.value === 'hosp')  { va = a.hospital?.per_1000 ?? -1; vb = b.hospital?.per_1000 ?? -1; }
    else if (sortCol.value === 'aged')  { va = a.aged_care?.per_1000 ?? -1; vb = b.aged_care?.per_1000 ?? -1; }
    else if (sortCol.value === 'ccs')   { va = a.ccs ?? -1; vb = b.ccs ?? -1; }
    else if (sortCol.value === 'rent')  { va = a.rent_to_pension_ratio ?? 999; vb = b.rent_to_pension_ratio ?? 999; }
    else { va = 0; vb = 0; }
    return dir * (va - vb);
  });
  return arr;
});
// Snapshot of the params that were actually sent with the last
// successful run. Drives the "Filters applied" chip strip so it
// reflects what's in the result, not what the user has typed since.
const appliedFilters = ref(null);

// Human-readable chips mapped from the applied params. Order matches
// the form so the chips read top-to-bottom in the same order the user
// filled them in.
const FILTER_CHIP_LABELS = {
  min_gp_per_1000:        v => `GPs ≥ ${v} per 1,000`,
  min_pharmacy_per_1000:  v => `Pharmacies ≥ ${v} per 1,000`,
  min_hospital_per_1000:  v => `Hospitals ≥ ${v} per 1,000`,
  min_aged_care_per_1000: v => `Aged-care places ≥ ${v} per 1,000`,
  max_km_to_gp:           v => `GP within ${v} km`,
  max_km_to_hospital:     v => `Hospital within ${v} km`,
  max_km_to_aged_care:    v => `Aged care within ${v} km`,
  max_km_to_pharmacy:     v => `Pharmacy within ${v} km`,
  min_ccs:                v => `Community Connectedness ≥ ${v}`,
  max_rent_ratio:         v => `Rent ≤ ${v}% of pension`,
};

const activeFilterChips = computed(() => {
  if (!appliedFilters.value) return [];
  const chips = [];
  for (const [key, fmt] of Object.entries(FILTER_CHIP_LABELS)) {
    const v = appliedFilters.value[key];
    if (v != null) chips.push({ key, label: fmt(v) });
  }
  return chips;
});

async function runFilter() {
  filterError.value = null;
  const params = {};
  if (filters.value.gp              > 0) params.min_gp_per_1000        = filters.value.gp;
  if (filters.value.pharmacy        > 0) params.min_pharmacy_per_1000  = filters.value.pharmacy;
  if (filters.value.hospital        > 0) params.min_hospital_per_1000  = filters.value.hospital;
  if (filters.value.aged_care       > 0) params.min_aged_care_per_1000 = filters.value.aged_care;
  if (filters.value.km_to_gp        > 0) params.max_km_to_gp           = filters.value.km_to_gp;
  if (filters.value.km_to_hospital  > 0) params.max_km_to_hospital     = filters.value.km_to_hospital;
  if (filters.value.km_to_aged_care > 0) params.max_km_to_aged_care    = filters.value.km_to_aged_care;
  if (filters.value.km_to_pharmacy  > 0) params.max_km_to_pharmacy     = filters.value.km_to_pharmacy;
  if (filters.value.min_ccs         > 0) params.min_ccs                = filters.value.min_ccs;
  if (filters.value.max_rent_ratio  > 0) params.max_rent_ratio         = filters.value.max_rent_ratio;

  if (Object.keys(params).length === 0) {
    filterError.value = 'Set at least one threshold above zero.';
    filterResult.value = null;
    appliedFilters.value = null;
    return;
  }
  filterLoading.value = true;
  try {
    filterResult.value = await api.filterHealthGap(params);
    appliedFilters.value = { ...params };
  } catch (err) {
    filterError.value = err.message;
    filterResult.value = null;
    appliedFilters.value = null;
  } finally {
    filterLoading.value = false;
  }
}

function resetFilters() {
  filters.value = {
    gp: null, pharmacy: null, hospital: null, aged_care: null,
    km_to_gp: null, km_to_hospital: null, km_to_aged_care: null, km_to_pharmacy: null,
    min_ccs: null, max_rent_ratio: null,
  };
  filterResult.value = null;
  filterError.value = null;
  appliedFilters.value = null;
}

function formatRatio(v) {
  if (v == null) return '--';
  const n = parseFloat(v);
  if (Number.isNaN(n)) return '--';
  return `${Math.round(n)}%`;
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

.scroll-reveal {
  opacity: 0;
  transform: translateY(24px);
  transition: opacity 0.55s ease, transform 0.55s ease;
}
.scroll-reveal.visible {
  opacity: 1;
  transform: translateY(0);
}

@media (prefers-reduced-motion: reduce) {
  .anim-rule, .anim-h1, .anim-lede,
  .scroll-reveal {
    animation: none !important;
    transition: none !important;
    opacity: 1 !important;
    transform: none !important;
  }
}

.back-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  text-decoration: none;
  color: var(--black);
  font-size: 0.95rem;
  font-weight: 600;
  padding: 8px 14px;
  border: 1px solid var(--muted);
  border-radius: 4px;
  min-height: 44px;
  background: transparent;
  cursor: pointer;
  font-family: var(--font-body);
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }
.back-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.content { max-width: 1080px; margin: 0 auto; padding: 56px 24px 80px; display: flex; flex-direction: column; gap: 28px; }

.hero { margin-bottom: 4px; }
h1 {
  font-family: var(--font-display);
  font-size: clamp(2rem, 4vw, 2.8rem);
  font-weight: 900; margin: 0 0 12px; letter-spacing: -0.02em;
  text-wrap: balance;
}
.lede {
  font-size: 1.05rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6;
  margin: 0;
}

.sec-h2 {
  font-family: var(--font-display);
  font-size: 1.2rem; font-weight: 700;
  margin: 0 0 12px;
  letter-spacing: -0.01em;
}
.muted { color: var(--muted); }
.small { font-size: 0.85rem; }

.picker-wrap, .filter-wrap {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 24px 28px;
}

.picker { position: relative; }
.picker-input {
  width: 100%; padding: 12px 16px;
  font-size: 1rem; font-family: var(--font-body);
  border: 2px solid var(--border); border-radius: 6px;
  background: #FFFFFF;
  min-height: 46px;
  outline: none;
}
.picker-input:focus { border-color: var(--rust); }

.picker-results {
  list-style: none; padding: 4px;
  margin: 8px 0 0;
  background: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 6px;
  box-shadow: 4px 4px 0 var(--black);
  position: relative; z-index: 5;
}
.picker-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  padding: 12px 14px;
  border-radius: 3px;
  cursor: pointer;
  min-height: 48px;
  position: relative;
  transition: background 0.14s ease, padding-left 0.14s ease;
}
.picker-item::before {
  content: '';
  position: absolute;
  left: 0; top: 8px; bottom: 8px;
  width: 0;
  background: var(--rust);
  border-radius: 2px;
  transition: width 0.14s ease;
}
.picker-item:hover {
  background: var(--surface);
  padding-left: 18px;
}
.picker-item:focus-visible {
  background: var(--surface);
  outline: 2px solid var(--rust);
  outline-offset: -2px;
  padding-left: 18px;
}
.picker-item:hover::before,
.picker-item:focus-visible::before { width: 3px; }
.pi-left { display: flex; flex-direction: column; min-width: 0; }
.pi-name { font-weight: 600; }
.pi-lga  { font-size: 0.82rem; color: var(--muted); }
.pi-pc {
  font-size: 0.78rem; font-weight: 600;
  color: var(--muted);
  background: var(--surface);
  padding: 3px 8px; border-radius: 3px;
  font-variant-numeric: tabular-nums;
  flex-shrink: 0; max-width: 180px;
  overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
}

.state {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 28px; text-align: center;
}
.state.error { border-color: #E2A6A0; background: #FBEAEA; }
.state-head {
  font-family: var(--font-display);
  font-size: 1.1rem; font-weight: 700;
  margin: 0 0 6px;
}
.state-body { color: var(--muted); margin: 0 0 14px; }

.state-actions {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
  justify-content: center;
}
.state-btn {
  display: inline-flex;
  align-items: center;
  background: var(--black);
  color: #FFF;
  border: 1.5px solid var(--black);
  border-radius: 4px;
  padding: 11px 18px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
  text-decoration: none;
}
.state-btn:hover { background: var(--rust); border-color: var(--rust); }
.state-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.state-btn.secondary {
  background: transparent;
  color: var(--black);
}
.state-btn.secondary:hover {
  background: var(--surface);
  color: var(--rust);
  border-color: var(--rust);
}

.filter-fieldset {
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 14px 18px 16px;
  margin: 16px 0 0;
  background: #FAFAF8;
}
.filter-fieldset legend {
  font-family: var(--font-display);
  font-size: 0.92rem;
  font-weight: 700;
  padding: 0 6px;
  color: var(--black);
}
.unit-hint {
  display: block;
  font-size: 0.72rem;
  font-weight: 500;
  color: var(--muted);
  margin-top: 2px;
  text-transform: none;
  letter-spacing: normal;
}
.filter-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
  align-items: end;
  margin-top: 8px;
}
.filter-actions {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 16px;
}
.text-btn {
  background: none;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 10px 14px;
  font-size: 0.88rem;
  font-weight: 600;
  color: var(--black);
  cursor: pointer;
  min-height: 42px;
}
.text-btn:hover { border-color: var(--rust); color: var(--rust); }
.text-btn:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 2px;
}
.filter-row {
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.filter-row label {
  font-size: 0.85rem;
  font-weight: 600;
}
.filter-row input {
  border: 2px solid var(--border);
  border-radius: 6px;
  padding: 10px 12px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  background: #FFFFFF;
  min-height: 44px;
  font-variant-numeric: tabular-nums;
  outline: none;
}
.filter-row input:focus { border-color: var(--rust); }

.primary {
  background: var(--black);
  color: #FFFFFF;
  border: 0;
  border-radius: 4px;
  padding: 12px 22px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 46px;
  letter-spacing: 0.02em;
  transition: background 0.16s;
}
.primary:hover:not(:disabled) { background: var(--rust); }
.primary:disabled { opacity: 0.6; cursor: not-allowed; }

.filter-result { margin-top: 18px; }

/* Applied-filters strip: cream pill list above the result count.
   Reinforces that filters combine (AND) by joining chips with "and". */
.applied-filters {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
  margin: 0 0 14px;
  padding: 12px 14px;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-left: 4px solid #BE3B1C;
  border-radius: 4px;
  font-size: 0.88rem;
  color: #181410;
  line-height: 1.5;
}
.applied-label {
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  font-size: 0.72rem;
  letter-spacing: 0.1em;
  margin-right: 4px;
}
.applied-chip {
  display: inline-flex;
  align-items: baseline;
}
.applied-and {
  color: #706B67;
  font-weight: 400;
  margin: 0 4px;
}

.result-table {
  border: 1px solid var(--border);
  border-radius: 4px;
  overflow: hidden;
  margin-top: 8px;
}
.row {
  display: grid;
  grid-template-columns: 2.2fr repeat(6, 1fr);
  gap: 8px;
  padding: 10px 14px;
  border-bottom: 1px solid var(--surface);
  text-decoration: none;
  color: inherit;
  align-items: center;
  transition: background 0.14s ease, padding-left 0.14s ease;
  font-size: 0.92rem;
}
.row:last-child { border-bottom: none; }
.row-head {
  background: var(--surface);
}
.col-sort-btn {
  display: flex;
  align-items: center;
  gap: 4px;
  background: transparent;
  border: none;
  font-family: inherit;
  font-weight: 700;
  font-size: 0.85rem;
  text-transform: uppercase;
  letter-spacing: 0.04em;
  color: var(--muted);
  cursor: pointer;
  padding: 12px 8px;
  min-height: auto;
  min-width: auto;
  text-align: left;
  width: 100%;
  transition: color 0.12s;
}
.col-sort-btn:hover { color: var(--rust); }
.col-sort-btn:focus-visible { outline: 2px solid var(--rust); outline-offset: -2px; }
.col-sort-btn.cell-num { justify-content: flex-end; }
.sort-arrow {
  font-size: 0.72rem;
  color: var(--border);
  flex-shrink: 0;
}
.row-data:hover         { background: #FAFAF8; padding-left: 18px; }
.row-data:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: -2px;
  background: #FAFAF8;
}

/* Panel skeleton mirrors the real HealthGapPanel layout so the page
   doesn't shift when results land. */
.panel-skeleton {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 28px;
  display: flex;
  flex-direction: column;
  gap: 18px;
}
.skel-head {
  display: flex;
  flex-direction: column;
  gap: 8px;
  border-bottom: 1px solid var(--border);
  padding-bottom: 14px;
}
.skel-metric {
  background: #FAFAF8;
  border: 1px solid var(--border);
  border-left: 3px solid var(--border);
  border-radius: 4px;
  padding: 16px 18px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.skel-metric-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.skel-metric-body {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
}
.cell-name { display: flex; flex-direction: column; min-width: 0; }
.row-area  { font-weight: 600; }
.row-pop {
  font-size: 0.75rem;
  color: var(--muted);
  font-variant-numeric: tabular-nums;
}
.cell-num {
  font-family: var(--font-display);
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  text-align: right;
}

.sr-only {
  position: absolute; width: 1px; height: 1px;
  padding: 0; margin: -1px; overflow: hidden;
  clip: rect(0,0,0,0); border: 0;
}

@media (max-width: 720px) {
  .filter-grid { grid-template-columns: repeat(2, 1fr); }
  .row {
    grid-template-columns: 1.6fr repeat(4, 1fr);
    font-size: 0.84rem;
    gap: 6px;
  }
  /* Hide CCS + Rent% columns under 720px so the row stays legible. */
  .row > :nth-child(7),
  .row > :nth-child(8) { display: none; }
}

@media (max-width: 480px) {
  .content { padding: 32px 16px 48px; }
  .picker-wrap, .filter-wrap { padding: 18px 18px; }
  .row {
    grid-template-columns: 1.2fr 1fr 1fr;
    gap: 6px;
  }
  /* Mobile: Area + GP + Pharmacy only. */
  .row > :nth-child(n+4) { display: none; }
  .filter-actions { flex-direction: column; align-items: stretch; }
  .text-btn { width: 100%; }
}
</style>
