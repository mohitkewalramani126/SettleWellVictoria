<!--
  Epic 3.1 - Comparison View
  Reads the shortlist (or ?codes= in the URL) and renders 2-4 areas
  side by side across every iter 3 indicator, with a Best badge on
  the row winner derived from the backend's `winners` JSONB. Print
  stylesheet at the bottom doubles as the PDF export (AC3.1.5).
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
        <span class="hero-rule" aria-hidden="true"></span>
        <h1>Compare areas</h1>
        <p class="lede">
          Add 2-4 Victorian areas and see them side by side across
          rent, healthcare, community, safety and the 2026 service
          forecast. Best per row is highlighted.
        </p>
      </header>

      <!-- Empty: fewer than 2 codes selected -->
      <section v-if="!enoughCodes" class="empty" role="status">
        <p class="empty-head">Add at least 2 areas to compare.</p>
        <p class="empty-body">
          Search for a Victorian area below and add up to 4.
          You can also open an area's insights page and tap "Add to shortlist" from there.
        </p>

        <!-- Inline area search -->
        <div class="add-search" :class="{ 'add-search-active': searchResults.length > 0 || searchNoResults }">
          <div class="add-search-row">
            <label for="compare-search" class="add-search-label">Search for a Victorian area</label>
            <div class="add-input-wrap">
              <input
                id="compare-search"
                v-model="searchQuery"
                type="search"
                role="combobox"
                placeholder="e.g. Ballarat, Geelong, 3350"
                autocomplete="off"
                :aria-expanded="searchResults.length > 0 ? 'true' : 'false'"
                aria-haspopup="listbox"
                aria-controls="compare-search-results"
                class="add-input"
                @keydown.escape="clearSearch"
                @keydown.arrow-down.prevent="focusSearchResult(0)"
              />
              <span v-if="searchLoading" class="add-spinner" aria-hidden="true"></span>
            </div>
          </div>

          <ul
            v-if="searchResults.length > 0"
            id="compare-search-results"
            class="add-results"
            role="listbox"
            aria-label="Matching areas"
          >
            <li
              v-for="(area, i) in searchResults"
              :key="area.sa2_code"
              :id="`csr-${i}`"
              class="add-result-item"
              :class="{ 'is-added': shortlist.has(area.sa2_code) }"
              role="option"
              :aria-selected="shortlist.has(area.sa2_code)"
              tabindex="0"
              @click="addArea(area.sa2_code, area.sa2_name)"
              @keyup.enter="addArea(area.sa2_code, area.sa2_name)"
              @keydown.arrow-down.prevent="focusSearchResult(i + 1)"
              @keydown.arrow-up.prevent="focusSearchResult(i - 1)"
            >
              <div class="add-result-text">
                <span class="add-result-name">{{ area.sa2_name }}</span>
                <span class="add-result-lga" v-if="area.lga_name">{{ area.lga_name }}</span>
              </div>
              <span v-if="shortlist.has(area.sa2_code)" class="add-result-tag tag-added">Added</span>
              <span v-else-if="shortlist.isFull.value" class="add-result-tag tag-full">List full</span>
              <span v-else class="add-result-tag tag-add">+ Add</span>
            </li>
          </ul>

          <p v-if="searchNoResults" class="add-no-results" role="status">
            No areas matched. Try a 4-digit postcode or a nearby suburb name.
          </p>
        </div>

        <p class="empty-or">or</p>
        <RouterLink class="btn-text" :to="{ name: 'map' }">Browse the map →</RouterLink>
      </section>

      <!-- Loading -->
      <section v-else-if="loading" class="banner" role="status">
        Loading comparison&hellip;
      </section>

      <!-- Error -->
      <section v-else-if="error" class="banner error" role="alert">
        <p class="banner-head">We couldn't load the comparison.</p>
        <p class="banner-body">{{ error }}</p>
        <button type="button" class="btn-secondary" @click="loadComparison">Try again</button>
      </section>

      <!-- Result -->
      <section v-else-if="data" class="result" aria-label="Side by side comparison">
        <div class="toolbar" role="toolbar" aria-label="Comparison toolbar">
          <p class="meta">
            Showing <strong>{{ data.areas.length }}</strong> areas.
            Best per row is the one with the highest cross-Victoria rank
            (lower-is-better metrics are inverted in that ranking).
          </p>
          <div class="toolbar-actions">
            <button type="button" class="btn-secondary" @click="printPage">
              Print or save as PDF
            </button>
            <button type="button" class="btn-text" @click="clearShortlistAndReset">
              Clear shortlist
            </button>
          </div>
        </div>

        <!-- Add another area: shown when the shortlist has room and the
             comparison is driven by the shortlist (not a ?codes= URL). -->
        <div v-if="canAddMore" class="add-band" role="search" aria-label="Add another area">
          <div class="add-band-inner">
            <div class="add-input-wrap">
              <input
                id="compare-search-results-mode"
                v-model="searchQuery"
                type="search"
                role="combobox"
                :placeholder="`Add an area (${shortlist.count.value} of ${shortlist.MAX_CODES})`"
                autocomplete="off"
                :aria-expanded="searchResults.length > 0 ? 'true' : 'false'"
                aria-haspopup="listbox"
                aria-controls="compare-band-results"
                class="add-input add-input-compact"
                @keydown.escape="clearSearch"
                @keydown.arrow-down.prevent="focusSearchResult(0)"
              />
              <span v-if="searchLoading" class="add-spinner" aria-hidden="true"></span>
            </div>

          <ul
            v-if="searchResults.length > 0"
            id="compare-band-results"
            class="add-results add-results-band"
            role="listbox"
            aria-label="Matching areas"
          >
            <li
              v-for="(area, i) in searchResults"
              :key="area.sa2_code"
              :id="`cbr-${i}`"
              class="add-result-item"
              :class="{ 'is-added': shortlist.has(area.sa2_code) }"
              role="option"
              :aria-selected="shortlist.has(area.sa2_code)"
              tabindex="0"
              @click="addArea(area.sa2_code, area.sa2_name)"
              @keyup.enter="addArea(area.sa2_code, area.sa2_name)"
              @keydown.arrow-down.prevent="focusSearchResult(i + 1)"
              @keydown.arrow-up.prevent="focusSearchResult(i - 1)"
            >
              <div class="add-result-text">
                <span class="add-result-name">{{ area.sa2_name }}</span>
                <span class="add-result-lga" v-if="area.lga_name">{{ area.lga_name }}</span>
              </div>
              <span v-if="shortlist.has(area.sa2_code)" class="add-result-tag tag-added">Added</span>
              <span v-else class="add-result-tag tag-add">+ Add</span>
            </li>
          </ul>

          <p v-if="searchNoResults" class="add-no-results" role="status">
            No areas matched. Try a 4-digit postcode or a nearby suburb name.
          </p>
          </div>
        </div>

        <!-- Overall verdict + per-theme breakdown. -->
        <aside v-if="verdictFull" class="verdict" aria-label="Overall comparison summary">

          <!-- Clear winner callout -->
          <div class="verdict-winner" :style="{ borderLeftColor: verdictFull.winner.color }">
            <span class="verdict-winner-label" aria-hidden="true">Overall winner</span>
            <p class="verdict-winner-name" :style="{ color: verdictFull.winner.color }">
              {{ verdictFull.winner.name }}
            </p>
            <p class="verdict-winner-summary">{{ winnerSummary }}</p>
          </div>

          <!-- Win-count bars: one row per area -->
          <p class="verdict-section-label">Score breakdown</p>
          <div class="verdict-bars" role="list" aria-label="Wins per area">
            <div
              v-for="a in verdictFull.areas"
              :key="a.code"
              class="vbar-row"
              role="listitem"
              :aria-label="`${a.name}: ${a.wins} of ${a.total} indicators`"
            >
              <div class="vbar-label">
                <span class="vbar-name">{{ a.name }}</span>
                <span v-if="a.code === verdictFull.winner.code" class="vbar-badge">Winner</span>
              </div>
              <div class="vbar-track" :aria-hidden="true">
                <div
                  class="vbar-fill"
                  :style="{ width: (a.wins / a.total * 100) + '%', background: a.color }"
                ></div>
              </div>
              <span class="vbar-count" :style="{ color: a.color }">
                {{ a.wins }}<span class="vbar-denom">/{{ a.total }}</span>
              </span>
            </div>
          </div>

          <!-- Category breakdown: 2-col grid, description revealed on tap -->
          <p class="verdict-section-label" style="margin-top: 18px;">Who leads each category</p>
          <ul class="verdict-themes" aria-label="Wins by category">
            <li
              v-for="cat in winsByCategory"
              :key="cat.name"
              class="verdict-theme"
              :style="cat.leader ? { borderLeftColor: cat.leader.color } : {}"
            >
              <div class="theme-header">
                <span class="theme-name">{{ cat.name }}</span>
                <button
                  v-if="cat.description"
                  type="button"
                  class="theme-info-btn"
                  :aria-expanded="expandedCategory === cat.name ? 'true' : 'false'"
                  :aria-label="`What does ${cat.name} cover?`"
                  @click="expandedCategory = expandedCategory === cat.name ? null : cat.name"
                >{{ expandedCategory === cat.name ? 'Hide' : 'What\'s this?' }}</button>
              </div>
              <p v-if="expandedCategory === cat.name" class="theme-desc">{{ cat.description }}</p>
              <div class="theme-leader-row">
                <span
                  v-if="cat.leader"
                  class="theme-chip"
                  :style="{ background: cat.leader.light, color: cat.leader.color, borderColor: cat.leader.color }"
                >
                  {{ cat.leader.name }}
                  <span class="theme-chip-count">{{ cat.leader.wins }}/{{ cat.total }}</span>
                </span>
                <em v-else class="theme-tie">No clear winner</em>
              </div>
            </li>
          </ul>
        </aside>

        <div class="grid" :style="{ '--cols': data.areas.length }">

          <!-- Column headers -->
          <div class="header-row">
            <div class="header-label">Indicator</div>
            <div
              v-for="area in data.areas"
              :key="area.sa2_code"
              class="header-area"
            >
              <p class="area-name">{{ area.sa2_name }}</p>
              <p class="area-lga">{{ area.lga_name || '' }}</p>
              <RouterLink
                class="area-link"
                :to="{ name: 'area', params: { sa2_code: area.sa2_code } }"
                aria-label="More insights on this area"
              >More insights →</RouterLink>
            </div>
          </div>

          <!-- Metric rows -->
          <ComparisonRow
            v-for="metric in METRICS"
            :key="metric.key"
            :metric="metric"
            :areas="data.areas"
            :winner-code="data.winners[metric.key] || ''"
          />

          <!-- Cluster row -->
          <div class="cluster-row">
            <div class="cluster-label">
              <span class="metric-name">Community cluster</span>
              <span class="metric-hint">
                k-means grouping of similar areas across Victoria
              </span>
            </div>
            <div
              v-for="area in data.areas"
              :key="`cluster-${area.sa2_code}`"
              class="cluster-cell"
            >
              <p class="cluster-name">
                {{ area.cluster_label || 'Unassigned' }}
              </p>
            </div>
          </div>
        </div>
      </section>

      <NextStepsRow
        v-if="enoughCodes && data"
        :links="[
          { label: 'See programs for older renters', body: 'Rent assistance, bond loans, tenancy support', icon: '$', accent: 'green', to: { name: 'renter-support' } },
          { label: 'Open the map', body: 'Browse every Victorian area visually', icon: '◎', accent: 'blue', to: { name: 'map' } },
          { label: 'Search another area', body: 'Add more areas to your shortlist', icon: '🔍', accent: 'rust', to: { name: 'home' } },
        ]"
      />
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useRoute, useRouter, RouterLink } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import ComparisonRow from '../components/ComparisonRow.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import { useShortlist } from '../composables/useShortlist';
import api from '../services/api';

const route  = useRoute();
const router = useRouter();
const shortlist = useShortlist();

const SA2_CODE_RE = /^\d{9}$/;

// Metrics that drive the side-by-side table. Order matters - this is
// the order the rows appear. Each entry maps to a winners JSONB key.
const METRICS = [
  { key: 'wellbeing_access_score',       label: 'Wellbeing access score',
    format: 'score100', hint: 'Higher means easier access to services' },
  { key: 'community_connectedness_score', label: 'Community connectedness',
    format: 'score100', hint: 'Higher means stronger community ties' },
  { key: 'safety_score',                  label: 'Safety score',
    format: 'score100', hint: 'Higher means lower recorded crime' },
  { key: 'median_weekly_rent',            label: 'Median weekly rent',
    format: 'money',    hint: 'Lower is better' },
  { key: 'rent_to_pension_ratio',         label: 'Rent vs Age Pension',
    format: 'percent',  hint: 'Lower is better' },
  { key: 'gp_count',                      label: 'GP clinics nearby',
    format: 'int',      hint: 'Higher is better' },
  { key: 'aged_care_places_per_1000',     label: 'Aged-care places per 1,000 over-65s',
    format: 'one',      hint: 'Higher is better' },
  { key: 'nearest_hospital_km',           label: 'Distance to nearest hospital',
    format: 'km',       hint: 'Lower is better' },
  { key: 'total_offences_per_100k',       label: 'Recorded offences per 100,000',
    format: 'int',      hint: 'Lower is better' },
  { key: 'transport_frequency_score',     label: 'Transport frequency score',
    format: 'score100', hint: 'Higher is better' },
  { key: 'volunteering_rate',             label: 'Volunteering rate',
    format: 'percent',  hint: 'Higher is better' },
  { key: 'seifa_irsd',                    label: 'SEIFA disadvantage (IRSD)',
    format: 'int',      hint: 'Higher means less disadvantage' },
];

// Buckets the per-metric wins into themes the user actually thinks
// in. Drives the "Where each area wins" breakdown so a 3- or 4-way
// comparison reads at a glance ("Bendigo on healthcare, Ballarat on
// community") instead of forcing the reader to count pills.
const METRIC_GROUPS = [
  { name: 'Healthcare access', description: 'GPs, hospitals, aged care places and distance to the nearest hospital', keys: ['wellbeing_access_score', 'gp_count', 'aged_care_places_per_1000', 'nearest_hospital_km'] },
  { name: 'Affordability',     description: 'How far weekly rent goes relative to the Age Pension', keys: ['median_weekly_rent', 'rent_to_pension_ratio'] },
  { name: 'Community life',    description: 'Community connectedness, volunteering and public transport links', keys: ['community_connectedness_score', 'volunteering_rate', 'transport_frequency_score'] },
  { name: 'Safety',            description: 'Recorded offences and the overall safety score', keys: ['safety_score', 'total_offences_per_100k'] },
  { name: 'Socioeconomic',     description: 'Overall level of disadvantage based on ABS Census data', keys: ['seifa_irsd'] },
];

const data    = ref(null);
const loading = ref(false);
const error   = ref(null);

// Tracks which category description is expanded in the verdict section.
const expandedCategory = ref(null);

// Per-area accent colors for the verdict bars and category chips.
const AREA_COLORS = ['#BE3B1C', '#2D9280', '#8B6914', '#5C3D2E'];
const AREA_LIGHTS = ['#FAEAE5', '#E4F0EE', '#FAF3DC', '#EDE5DF'];

// Category weight for tie-breaking: healthcare matters most for older users.
const CATEGORY_WEIGHTS = {
  'Healthcare access': 4,
  'Affordability':     3,
  'Community life':    2,
  'Safety':            2,
  'Socioeconomic':     1,
};

// Builds a plain-language summary sentence for the winner.
// e.g. "leads on healthcare and community life"
function buildWinnerSummary(winnerCode, categories) {
  const leading = categories
    .filter(c => c.leader?.code === winnerCode)
    .map(c => c.name.toLowerCase());
  if (!leading.length) return 'leads overall on the most measures';
  if (leading.length === 1) return `leads on ${leading[0]}`;
  const last = leading.pop();
  return `leads on ${leading.join(', ')} and ${last}`;
}

// Full verdict: win-count bars per area sorted by wins.
// Tiebreaker: weighted score across METRIC_GROUPs so there is always
// exactly one overall winner even when raw wins are equal.
const verdictFull = computed(() => {
  if (!data.value?.winners || !data.value?.areas?.length) return null;
  const wins = {};
  for (const m of METRICS) {
    const sa2 = data.value.winners[m.key];
    if (sa2) wins[sa2] = (wins[sa2] || 0) + 1;
  }

  // Compute weighted score per area across all METRIC_GROUPs.
  const weightedScore = {};
  const nameByCode = new Map(data.value.areas.map(a => [a.sa2_code, a.sa2_name]));
  for (const group of METRIC_GROUPS) {
    const tally = {};
    for (const key of group.keys) {
      const sa2 = data.value.winners[key];
      if (sa2) tally[sa2] = (tally[sa2] || 0) + 1;
    }
    const ranked = Object.entries(tally).sort((a, b) => b[1] - a[1]);
    if (ranked.length > 0) {
      const [topCode] = ranked[0];
      const weight = CATEGORY_WEIGHTS[group.name] || 1;
      weightedScore[topCode] = (weightedScore[topCode] || 0) + weight;
    }
  }

  const ranked = data.value.areas
    .map((a, i) => ({
      code:    a.sa2_code,
      name:    a.sa2_name,
      wins:    wins[a.sa2_code] || 0,
      wScore:  weightedScore[a.sa2_code] || 0,
      total:   METRICS.length,
      color:   AREA_COLORS[i % AREA_COLORS.length],
      light:   AREA_LIGHTS[i % AREA_LIGHTS.length],
    }))
    .sort((a, b) => b.wins - a.wins || b.wScore - a.wScore || a.name.localeCompare(b.name));

  if (!ranked.length || ranked[0].wins === 0) return null;

  return { areas: ranked, total: METRICS.length, winner: ranked[0] };
});

// Per-theme breakdown with color data, description, and all-area leaders.
const winsByCategory = computed(() => {
  if (!data.value?.winners || !data.value?.areas?.length) return [];
  const colorByCode = new Map(data.value.areas.map((a, i) => [a.sa2_code, AREA_COLORS[i % AREA_COLORS.length]]));
  const lightByCode = new Map(data.value.areas.map((a, i) => [a.sa2_code, AREA_LIGHTS[i % AREA_LIGHTS.length]]));
  const nameByCode  = new Map(data.value.areas.map(a => [a.sa2_code, a.sa2_name]));
  return METRIC_GROUPS.map(group => {
    const tally = {};
    for (const key of group.keys) {
      const sa2 = data.value.winners[key];
      if (sa2) tally[sa2] = (tally[sa2] || 0) + 1;
    }
    const ranked = Object.entries(tally)
      .map(([sa2, w]) => ({
        name:  nameByCode.get(sa2) || sa2,
        code:  sa2,
        wins:  w,
        color: colorByCode.get(sa2) || '#706B67',
        light: lightByCode.get(sa2) || '#F2EDE7',
      }))
      .sort((a, b) => b.wins - a.wins);
    return {
      name:        group.name,
      description: group.description,
      total:       group.keys.length,
      leader:      ranked[0] || null,
    };
  });
});

// Plain-language winner sentence, computed after winsByCategory is ready.
const winnerSummary = computed(() => {
  if (!verdictFull.value) return '';
  return buildWinnerSummary(verdictFull.value.winner.code, winsByCategory.value);
});

// Code resolution priority: URL ?codes= wins so a shared link reproduces
// the exact comparison; otherwise use the user's localStorage shortlist.
const codes = computed(() => {
  const raw = route.query.codes;
  if (typeof raw === 'string' && raw.trim()) {
    return raw.split(',').map(s => s.trim()).filter(c => SA2_CODE_RE.test(c)).slice(0, 4);
  }
  return [...shortlist.codes.value].slice(0, 4);
});

const enoughCodes = computed(() => codes.value.length >= 2);

function goBack() {
  if (window.history.length > 1) router.back();
  else router.push({ name: 'home' });
}

async function loadComparison() {
  if (!enoughCodes.value) {
    data.value = null;
    return;
  }
  loading.value = true;
  error.value = null;
  try {
    data.value = await api.getComparison(codes.value);
  } catch (err) {
    error.value = err.message;
    data.value = null;
  } finally {
    loading.value = false;
  }
}

function printPage() {
  window.print();
}

function clearShortlistAndReset() {
  shortlist.clear();
  data.value = null;
  // Drop ?codes= from the URL so reload doesn't repopulate.
  router.replace({ name: 'compare' });
}

onMounted(loadComparison);
watch(codes, loadComparison);

// ── Area search ───────────────────────────────────────────────────────────
// Shared between the empty-state picker and the add-band in the results
// state. Uses the same /api/search endpoint as the home page.

const searchQuery    = ref('');
const searchResults  = ref([]);
const searchLoading  = ref(false);
const searchNoResults = ref(false);
let searchTimer = null;

// URL-codes mode means the page is showing a shared comparison link.
// We can't add to a URL-codes list via the shortlist, so hide the
// add UI when that mode is active.
const isUrlMode = computed(() => {
  const raw = route.query.codes;
  return typeof raw === 'string' && raw.trim().length > 0;
});

const canAddMore = computed(() => !shortlist.isFull.value && !isUrlMode.value);

watch(searchQuery, (val) => {
  clearTimeout(searchTimer);
  searchNoResults.value = false;
  const trimmed = val.trim();
  if (trimmed.length < 2) {
    searchResults.value = [];
    searchLoading.value = false;
    return;
  }
  searchLoading.value = true;
  searchTimer = setTimeout(async () => {
    try {
      const rows = await api.searchAreas(trimmed);
      searchResults.value = (rows || []).slice(0, 8);
      searchNoResults.value = rows.length === 0;
    } catch {
      searchResults.value = [];
    } finally {
      searchLoading.value = false;
    }
  }, 280);
});

function addArea(code, name) {
  if (shortlist.isFull.value && !shortlist.has(code)) return;
  shortlist.add(code, name);
  // Leave results visible so users can add a second area without re-typing.
}

function clearSearch() {
  searchQuery.value = '';
  searchResults.value = [];
  searchNoResults.value = false;
}

function focusSearchResult(i) {
  // Covers both the empty-state list and the band list.
  const items = document.querySelectorAll('.add-result-item');
  if (!items.length) return;
  const idx = Math.max(0, Math.min(i, items.length - 1));
  items[idx]?.focus();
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
  display: flex; flex-direction: column;
}

.back-btn {
  display: inline-flex; align-items: center; gap: 6px;
  text-decoration: none; color: var(--black);
  font-size: 0.95rem; font-weight: 600;
  padding: 8px 14px;
  border: 1px solid var(--muted); border-radius: 4px;
  min-height: 44px; background: transparent;
  cursor: pointer; font-family: var(--font-body);
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }
.back-btn:focus-visible { outline: 3px solid var(--rust); outline-offset: 2px; }

.content {
  max-width: 1280px; margin: 0 auto;
  padding: 40px 24px 64px; width: 100%; box-sizing: border-box;
}

.hero { margin-bottom: 28px; }
.hero-rule {
  display: block; width: 48px; height: 3px; background: var(--rust);
  margin-bottom: 18px; border-radius: 2px;
}
h1 {
  font-family: var(--font-display);
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 900; margin: 0 0 10px; letter-spacing: -0.02em;
}
.lede {
  font-size: 1.02rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6; margin: 0;
}

/* Empty */
.empty {
  background: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 6px;
  padding: 28px 26px;
  box-shadow: 4px 4px 0 var(--black);
  max-width: 600px;
}
.empty-head {
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.25rem;
  margin: 0 0 8px;
}
.empty-body {
  color: var(--muted);
  line-height: 1.6;
  margin: 0 0 18px;
}
.empty-cta {
  display: flex; gap: 12px; flex-wrap: wrap;
}

.btn-primary,
.btn-secondary,
.btn-text {
  display: inline-flex; align-items: center; gap: 6px;
  font-family: var(--font-body);
  font-size: 0.92rem; font-weight: 600;
  padding: 10px 18px;
  border-radius: 4px;
  min-height: 44px;
  cursor: pointer;
  text-decoration: none;
}
.btn-primary {
  background: var(--rust); color: #FFFFFF;
  border: 2px solid var(--rust);
}
.btn-primary:hover { background: #98300F; border-color: #98300F; }
.btn-secondary {
  background: #FFFFFF; color: var(--black);
  border: 2px solid var(--black);
}
.btn-secondary:hover { background: var(--surface); }
.btn-text {
  background: none;
  border: 1px solid var(--border);
  color: var(--muted);
}
.btn-text:hover { color: var(--rust); border-color: var(--rust); }

.btn-primary:focus-visible,
.btn-secondary:focus-visible,
.btn-text:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

/* Banner (loading + error) */
.banner {
  background: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 4px;
  padding: 16px 20px;
  box-shadow: 2px 2px 0 var(--black);
  max-width: 600px;
}
.banner.error { border-color: var(--rust); }
.banner-head { font-weight: 700; margin: 0 0 4px; }
.banner-body { color: var(--muted); margin: 0 0 12px; }

/* Result */
.result { display: flex; flex-direction: column; gap: 16px; }
.toolbar {
  display: flex; align-items: center;
  justify-content: space-between; gap: 16px;
  flex-wrap: wrap;
}
.meta {
  margin: 0; color: var(--muted); font-size: 0.92rem;
  max-width: 60ch;
}
.toolbar-actions { display: flex; gap: 10px; flex-wrap: wrap; }

/* ── Verdict scorecard ────────────────────────────────────────────────────── */
.verdict {
  margin: 20px 0 18px;
  padding: 20px 24px 18px;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
}

/* Overall winner callout */
.verdict-winner {
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding: 16px 20px;
  margin-bottom: 20px;
  background: #FFFFFF;
  border: 1.5px solid #E0DAD4;
  border-left: 4px solid; /* color set via inline style */
  border-radius: 6px;
}
.verdict-winner-label {
  font-size: 0.72rem;
  font-weight: 800;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: #706B67;
}
.verdict-winner-name {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.45rem;
  font-weight: 900;
  letter-spacing: -0.02em;
  line-height: 1.2;
}
.verdict-winner-summary {
  margin: 0;
  font-size: 0.97rem;
  color: #706B67;
  line-height: 1.5;
}

.verdict-section-label {
  margin: 0 0 10px;
  font-size: 0.72rem;
  font-weight: 800;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: #706B67;
}

/* Win-count bars */
.verdict-bars {
  display: flex;
  flex-direction: column;
  gap: 10px;
  margin-bottom: 18px;
}
.vbar-row {
  display: grid;
  grid-template-columns: 1fr auto auto;
  align-items: center;
  gap: 10px;
}
.vbar-label {
  display: flex;
  align-items: center;
  gap: 8px;
  min-width: 0;
}
.vbar-name {
  font-size: 0.88rem;
  font-weight: 700;
  color: #181410;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.vbar-badge {
  font-size: 0.68rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.07em;
  background: #BE3B1C;
  color: #FFFFFF;
  padding: 2px 7px;
  border-radius: 3px;
  white-space: nowrap;
  flex-shrink: 0;
}
.vbar-track {
  width: 140px;
  height: 10px;
  background: #E8E2DC;
  border-radius: 999px;
  overflow: hidden;
}
.vbar-fill {
  height: 100%;
  border-radius: 999px;
  transition: width 0.5s ease;
}
.vbar-count {
  font-family: 'Bitter', Georgia, serif;
  font-size: 0.92rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}
.vbar-denom {
  font-weight: 400;
  font-size: 0.78rem;
  color: #706B67;
}

/* Category chips - 2-column compact grid */
.verdict-themes {
  list-style: none;
  margin: 0;
  padding: 16px 0 0;
  border-top: 1px dashed #E0DAD4;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
}
/* Odd last item spans full width */
.verdict-theme:last-child:nth-child(odd) {
  grid-column: 1 / -1;
}
.verdict-theme {
  display: flex;
  flex-direction: column;
  gap: 7px;
  padding: 11px 13px;
  background: #FFFFFF;
  border: 1.5px solid #E0DAD4;
  border-left: 3px solid #E0DAD4; /* overridden inline with leader color */
  border-radius: 5px;
}
.theme-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 6px;
}
.theme-name {
  font-size: 0.72rem;
  font-weight: 800;
  color: #181410;
  text-transform: uppercase;
  letter-spacing: 0.08em;
  line-height: 1.3;
}
.theme-info-btn {
  font-size: 0.72rem;
  font-weight: 600;
  color: #706B67;
  background: none;
  border: none;
  padding: 0;
  cursor: pointer;
  text-decoration: underline;
  text-decoration-style: dotted;
  font-family: inherit;
  flex-shrink: 0;
  min-height: 28px;
}
.theme-info-btn:hover { color: #BE3B1C; }
.theme-info-btn:focus-visible { outline: 2px solid #BE3B1C; border-radius: 2px; }
.theme-desc {
  font-size: 0.8rem;
  color: #706B67;
  line-height: 1.4;
  margin: 0;
}
.theme-leader-row {
  display: flex;
  align-items: center;
}
.theme-chip {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-size: 0.82rem;
  font-weight: 700;
  padding: 4px 10px;
  border-radius: 4px;
  border: 1.5px solid;
}
.theme-chip-count {
  font-weight: 400;
  opacity: 0.8;
  font-size: 0.75rem;
}
.theme-tie {
  font-size: 0.82rem;
  color: #9E9A97;
  font-style: italic;
}

@media (max-width: 640px) {
  .verdict              { padding: 14px 16px 12px; }
  .verdict-winner       { padding: 13px 14px; }
  .verdict-winner-name  { font-size: 1.2rem; }
  .vbar-track           { width: 80px; }
  .verdict-themes       { grid-template-columns: 1fr; }
  .verdict-theme:last-child:nth-child(odd) { grid-column: auto; }
}

.grid {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  overflow: hidden;
}

.header-row {
  display: grid;
  grid-template-columns: 220px repeat(var(--cols, 2), 1fr);
  background: var(--black);
  color: #FFFFFF;
}
.header-label {
  font-size: 0.78rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  padding: 14px 18px;
  color: rgba(255,255,255,0.5);
  border-right: 1px solid rgba(255,255,255,0.1);
  display: flex; align-items: center;
}
.header-area {
  padding: 14px 18px;
  border-right: 1px solid rgba(255,255,255,0.1);
  display: flex; flex-direction: column; gap: 2px;
}
.header-area:last-child { border-right: none; }
.area-name {
  font-family: var(--font-display); font-weight: 800;
  font-size: 1.1rem; margin: 0; letter-spacing: -0.01em;
}
.area-lga {
  font-size: 0.82rem; color: rgba(255,255,255,0.6); margin: 0;
}
.area-link {
  font-size: 0.78rem;
  color: rgba(255,255,255,0.85);
  text-decoration: none;
  margin-top: 6px;
  font-weight: 600;
  display: inline-block;
  padding: 4px 0;
  touch-action: manipulation;
  -webkit-tap-highlight-color: transparent;
}
.area-link:hover { color: #FFFFFF; text-decoration: underline; }
.area-link:focus-visible { outline: 2px solid #FFFFFF; outline-offset: 2px; }

.cluster-row {
  display: grid;
  grid-template-columns: 220px repeat(var(--cols, 2), 1fr);
  background: var(--surface);
}
.cluster-label {
  padding: 16px 18px;
  border-right: 1px solid var(--border);
  display: flex; flex-direction: column; gap: 2px;
}
.cluster-label .metric-name {
  font-family: var(--font-display);
  font-weight: 700;
  font-size: 0.95rem;
}
.cluster-label .metric-hint {
  font-size: 0.78rem;
  color: var(--muted);
}
.cluster-cell {
  padding: 16px 18px;
  border-right: 1px solid var(--border);
}
.cluster-cell:last-child { border-right: none; }
.cluster-name {
  margin: 0;
  font-size: 0.92rem;
  font-weight: 600;
  line-height: 1.4;
}

@media (max-width: 720px) {
  .header-row,
  .cluster-row {
    grid-template-columns: 1fr;
  }
  .header-label, .header-area, .cluster-label, .cluster-cell {
    border-right: none;
    border-bottom: 1px solid var(--border);
  }
}

/* ── Area search (empty state + add-band) ────────────────────────────────── */
.add-search {
  margin: 20px 0 0;
}
.add-search-label {
  display: block;
  font-size: 0.82rem;
  font-weight: 700;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.08em;
  margin-bottom: 8px;
}
.add-input-wrap {
  position: relative;
  display: flex;
  align-items: center;
}
.add-input {
  width: 100%;
  padding: 11px 40px 11px 14px;
  font-family: var(--font-body);
  font-size: 1rem;
  border: 2px solid var(--black);
  border-radius: 4px;
  background: #FFFFFF;
  color: var(--black);
  box-sizing: border-box;
  min-height: 48px;
  outline: none;
  transition: border-color 0.14s;
}
.add-input::placeholder { color: #9E9A97; }
.add-input:focus { border-color: var(--rust); }
.add-input-compact {
  font-size: 0.95rem;
  min-height: 44px;
  padding: 9px 40px 9px 14px;
}
.add-spinner {
  position: absolute;
  right: 12px;
  width: 18px;
  height: 18px;
  border: 2px solid var(--border);
  border-top-color: var(--rust);
  border-radius: 50%;
  animation: spin 0.6s linear infinite;
  flex-shrink: 0;
}
@keyframes spin { to { transform: rotate(360deg); } }

.add-results {
  list-style: none;
  margin: 4px 0 0;
  padding: 0;
  border: 2px solid var(--black);
  border-radius: 4px;
  background: #FFFFFF;
  overflow: hidden;
}
.add-result-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 12px 14px;
  cursor: pointer;
  border-bottom: 1px solid var(--border);
  min-height: 52px;
  transition: background 0.12s;
}
.add-result-item:last-child { border-bottom: none; }
.add-result-item:hover,
.add-result-item:focus { background: var(--surface); outline: none; }
.add-result-item:focus-visible { outline: 2px solid var(--rust); outline-offset: -2px; }
.add-result-item.is-added { background: #F0F9F4; }

.add-result-text {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}
.add-result-name {
  font-weight: 600;
  font-size: 0.97rem;
  color: var(--black);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.add-result-lga {
  font-size: 0.8rem;
  color: var(--muted);
}
.add-result-tag {
  font-size: 0.78rem;
  font-weight: 700;
  padding: 3px 8px;
  border-radius: 3px;
  white-space: nowrap;
  flex-shrink: 0;
}
.tag-add    { background: var(--rust); color: #FFFFFF; }
.tag-added  { background: #2B5420; color: #FFFFFF; }
.tag-full   { background: var(--border); color: var(--muted); }

.add-no-results {
  margin: 10px 0 0;
  font-size: 0.88rem;
  color: var(--muted);
}

.empty-or {
  margin: 16px 0 10px;
  font-size: 0.85rem;
  color: var(--muted);
  text-align: left;
}

/* Add-band: compact strip in the results state */
.add-band {
  background: #FFFFFF;
  border: 1.5px solid var(--border);
  border-radius: 6px;
  padding: 14px 18px;
}
.add-band-inner { display: flex; flex-direction: column; gap: 4px; }
.add-results-band { margin-top: 4px; }

@media (max-width: 640px) {
  .add-input { font-size: 0.95rem; }
}

/* Print stylesheet doubles as the PDF export. AC3.1.5. */
@media print {
  /* Hide non-essentials so the comparison fits A4. */
  :deep(.navbar), :deep(.footer), .back-btn, .toolbar, .empty, .banner {
    display: none !important;
  }
  .page { background: #FFFFFF; }
  .content { padding: 0; max-width: none; }
  .header-row, .cluster-row { background: #FFFFFF; color: #000000; }
  .header-row .header-label,
  .header-row .header-area,
  .header-row .area-lga,
  .header-row .area-name { color: #000000 !important; }
  .header-row { border-bottom: 2px solid #000000; }
  .grid { border: 2px solid #000000; }
}
</style>
