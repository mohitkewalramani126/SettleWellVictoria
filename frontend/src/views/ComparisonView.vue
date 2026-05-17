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
          Open a suburb's dashboard and tap "Add to shortlist", or browse
          the map and pick a couple of LGAs to drop into. You can compare
          up to 4 areas at a time.
        </p>
        <div class="empty-cta">
          <RouterLink class="btn-primary" :to="{ name: 'home' }">Search for a suburb</RouterLink>
          <RouterLink class="btn-secondary" :to="{ name: 'map' }">Open the map</RouterLink>
        </div>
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

        <div class="grid" :style="{ '--cols': data.areas.length }">

          <!-- Column headers -->
          <div class="header-row" :class="{ 'header-narrow': data.areas.length >= 3 }">
            <div class="header-label">Indicator</div>
            <div
              v-for="area in data.areas"
              :key="area.sa2_code"
              class="header-area"
            >
              <p class="area-name">{{ area.sa2_name }}</p>
              <p class="area-lga">{{ area.lga_name || '—' }}</p>
              <RouterLink
                class="area-link"
                :to="{ name: 'area', params: { sa2_code: area.sa2_code } }"
                aria-label="Open this area's dashboard"
              >Open dashboard →</RouterLink>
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
          { label: 'Search another suburb', body: 'Add more areas to your shortlist', icon: '🔍', accent: 'rust', to: { name: 'home' } },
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

const data    = ref(null);
const loading = ref(false);
const error   = ref(null);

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
.header-narrow { --cols: 3; }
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
  .header-narrow,
  .cluster-row {
    grid-template-columns: 1fr;
  }
  .header-label, .header-area, .cluster-label, .cluster-cell {
    border-right: none;
    border-bottom: 1px solid var(--border);
  }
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
