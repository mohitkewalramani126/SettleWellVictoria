<!--
  Epic 2.2 - Rental Affordability Calculator
  Form on the left, results on the right (stacks on mobile). Submits to
  /api/affordability/calculate and lists SA2s within budget, sorted by
  median weekly rent. Each result links to the area dashboard.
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
        <h1 class="anim-h1">Best fits for your income</h1>
        <p class="lede anim-lede">
          Enter a weekly income or use the
          <GlossaryTerm term-key="age_pension">Age Pension</GlossaryTerm>
          default. Every Victorian area appears in the list, ordered so
          the cheapest
          <GlossaryTerm term-key="rent_share">rent (as a share of your income)</GlossaryTerm>
          lands first. Use the filter under the results to narrow down.
          Age Pension default is sourced from
          <a
            href="https://www.servicesaustralia.gov.au/how-much-age-pension-you-can-get"
            target="_blank"
            rel="noopener noreferrer"
            class="ext-link"
          >Services Australia<span class="ext-icon" aria-hidden="true">↗</span></a>.
        </p>
      </header>

      <div class="layout scroll-reveal">
        <aside class="form-col">
          <AffordabilityForm
            :default-income="defaultIncome"
            :loading="loading"
            @submit="onFormSubmit"
          />

          <div class="meta-card" v-if="lastResult">
            <p class="meta-row">
              <span class="meta-key">Income used</span>
              <span class="meta-val">{{ formatCurrency(lastResult.weekly_income) }} per week</span>
            </p>
            <p class="meta-row">
              <span class="meta-key">Source</span>
              <span class="meta-val">{{ formatSource(lastResult.income_source) }}</span>
            </p>
            <p class="meta-row">
              <span class="meta-key">Max weekly rent</span>
              <span class="meta-val">{{ formatCurrency(lastResult.max_weekly_rent) }}</span>
            </p>
            <p class="meta-row">
              <span class="meta-key">{{ lastResult.include_over_budget === false ? 'Areas under the share cap' : 'Total areas with rent data' }}</span>
              <span class="meta-val">{{ lastResult.total_results ?? lastResult.results.length }}</span>
            </p>
          </div>
        </aside>

        <section class="results-col" aria-label="Affordable areas">
          <div v-if="!lastResult && !loading" class="state">
            <p class="state-head">Pick a budget to start</p>
            <p class="state-body">
              Defaults are loaded - hit "Find areas in budget" to see
              which Victorian SA2s have a median rent inside your share
              of the Age Pension.
            </p>
          </div>

          <div v-else-if="loading" class="results skeleton-results" aria-live="polite" aria-busy="true">
            <span class="sr-only">Calculating</span>
            <div v-for="n in 5" :key="n" class="result skeleton-row">
              <div class="result-main">
                <AppSkeleton width="22px" height="22px" :circle="true" />
                <div class="info">
                  <AppSkeleton width="60%" height="16px" />
                  <AppSkeleton width="40%" height="12px" rounded="3px" />
                </div>
                <div class="rent">
                  <AppSkeleton width="80px" height="18px" />
                  <AppSkeleton width="60px" height="11px" rounded="3px" />
                </div>
                <div class="badge">
                  <AppSkeleton width="92px" height="22px" rounded="3px" />
                </div>
              </div>
              <AppSkeleton height="8px" rounded="4px" />
            </div>
          </div>

          <div v-else-if="error" class="state error" role="alert">
            <p class="state-head">Could not calculate</p>
            <p class="state-body">{{ error }}</p>
          </div>

          <template v-else-if="lastResult">
            <!-- Filter toolbar always visible when filter is active, even
                 on 0-result state, so the slider is reachable. -->
            <div
              v-if="filterByShare"
              class="filter-always-bar"
              aria-label="Rent share filter controls"
            >
              <div class="toolbar-share">
                <label for="share-slider-top" class="toolbar-share-label">
                  Showing areas where rent is under <strong>{{ shareInt }}%</strong> of income
                </label>
                <input
                  id="share-slider-top"
                  v-model.number="shareInt"
                  type="range"
                  min="25"
                  max="60"
                  step="5"
                  @change="onShareChange"
                />
              </div>
              <button type="button" class="text-btn small" @click="showAllAreas">
                Remove cap and show all areas
              </button>
            </div>

            <div v-if="lastResult.results.length === 0" class="state">
              <p class="state-head">No areas match that rent cap.</p>
              <p class="state-body">
                At <strong>{{ shareInt }}%</strong> of your income
                ({{ formatCurrency(lastResult.max_weekly_rent) }}/week), no Victorian area
                has a lower median rent. Try moving the slider above to
                <strong>{{ Math.min(60, shareInt + 5) }}%</strong> or higher, or remove the cap entirely.
              </p>
              <div class="state-actions">
                <button type="button" class="state-btn" @click="shareInt = Math.min(60, shareInt + 5); onShareChange()">
                  Try {{ Math.min(60, shareInt + 5) }}% instead
                </button>
                <button type="button" class="state-btn secondary" @click="showAllAreas">
                  Show every area
                </button>
              </div>
            </div>

          <template v-else>
            <!-- Jump straight to a specific area without scrolling
                 through the list. Closes iter2 issue I.6. -->
            <div class="area-picker" role="search" aria-label="Jump to an area">
              <label for="affordability-area-search" class="picker-label">
                Looking for a specific suburb?
              </label>
              <p class="picker-hint">
                Type to search. The list below stays open so you can
                line up a few suburbs before opening any dashboard.
              </p>
              <div class="picker-field">
                <input
                  id="affordability-area-search"
                  v-model="areaQuery"
                  type="search"
                  placeholder="Suburb or postcode"
                  autocomplete="off"
                  :aria-expanded="areaResults.length > 0 ? 'true' : 'false'"
                  aria-controls="affordability-area-results"
                />
              </div>
              <ul
                v-if="areaResults.length > 0"
                id="affordability-area-results"
                class="picker-list"
                role="listbox"
              >
                <li
                  v-for="r in areaResults"
                  :key="r.sa2_code"
                  class="picker-item"
                  role="option"
                >
                  <div class="picker-text">
                    <span class="picker-name">{{ r.sa2_name }}</span>
                    <span v-if="r.lga_name" class="picker-lga">{{ r.lga_name }}</span>
                  </div>
                  <button
                    type="button"
                    class="picker-open"
                    :aria-label="`Open ${r.sa2_name} dashboard`"
                    @click="goToArea(r.sa2_code)"
                  >
                    Open dashboard
                    <span class="picker-arrow" aria-hidden="true">→</span>
                  </button>
                </li>
              </ul>
            </div>

            <!-- Results toolbar: sort dropdown, in-budget toggle, and
                 a live "showing X to Y of Z" count for context. -->
            <div class="results-toolbar" role="toolbar" aria-label="Sort and filter results">
              <div class="toolbar-cell">
                <label for="sort-select">Sort by</label>
                <select
                  id="sort-select"
                  v-model="sortKey"
                  @change="onSortChange"
                >
                  <option value="score">Best fit (cheapest first)</option>
                  <option value="rent_asc">Rent: low to high</option>
                  <option value="rent_desc">Rent: high to low</option>
                  <option value="name">Area name (A-Z)</option>
                </select>
              </div>

              <label class="toolbar-toggle">
                <input
                  type="checkbox"
                  v-model="filterByShare"
                  @change="onShareFilterToggle"
                />
                <span>Filter by rent vs income</span>
              </label>

              <div v-if="filterByShare" class="toolbar-share">
                <label for="share-slider" class="toolbar-share-label">
                  Max rent: <strong>{{ shareInt }}%</strong> of income
                </label>
                <input
                  id="share-slider"
                  v-model.number="shareInt"
                  type="range"
                  min="25"
                  max="60"
                  step="5"
                  @change="onShareChange"
                />
              </div>

              <p class="toolbar-count" aria-live="polite">
                Showing <strong>{{ resultRange.start }} to {{ resultRange.end }}</strong>
                of <strong>{{ lastResult.total_results }}</strong>
              </p>
            </div>
          <ol class="results">
            <li
              v-for="(r, i) in lastResult.results"
              :key="r.sa2_code"
              class="result"
              :class="bandClass(r.rent_to_income_ratio)"
            >
              <div class="result-main">
                <div class="rank" aria-hidden="true">{{ resultRange.start + i }}</div>
                <div class="info">
                  <RouterLink
                    :to="{ name: 'area', params: { sa2_code: r.sa2_code } }"
                    class="result-name"
                  >{{ r.sa2_name }}</RouterLink>
                  <p class="result-meta">
                    <span v-if="r.lga_name">{{ r.lga_name }}</span>
                    <span v-if="r.postcode" class="dot" aria-hidden="true">•</span>
                    <span v-if="r.postcode">{{ r.postcode }}</span>
                  </p>
                </div>
                <div class="rent">
                  <span class="rent-num">{{ formatCurrency(r.median_weekly_rent) }}</span>
                  <span class="rent-sub">{{ r.rent_to_income_pct }}% of income</span>
                  <span class="rent-vac" v-if="r.vacancy_rate != null">
                    {{ formatVacancy(r.vacancy_rate) }} vacancy
                  </span>
                </div>
                <div class="badge">
                  <span class="badge-label" :class="bandClass(r.rent_to_income_ratio)">{{ r.label }}</span>
                  <span v-if="r.stress_flag" class="stress-flag">over {{ thresholdPct }}%</span>
                </div>
              </div>

              <!-- Budget stripe: 0-60% scale. Filled bar = rent share;
                   dashed marker = the threshold the user submitted. -->
              <div
                class="stripe-track"
                :class="bandClass(r.rent_to_income_ratio)"
                :aria-label="`Rent is ${r.rent_to_income_pct}% of income; budget cap is ${thresholdPct}%.`"
                role="img"
              >
                <div
                  class="stripe-fill"
                  :style="{ width: stripePct(r.rent_to_income_pct) + '%' }"
                ></div>
                <div
                  class="stripe-threshold"
                  aria-hidden="true"
                  :style="{ left: thresholdLeft + '%' }"
                >
                  <span class="threshold-tag">{{ thresholdPct }}%</span>
                </div>
              </div>
            </li>
          </ol>

            <!-- Pagination - prev/next plus page numbers, capped at
                 a visible window so the count stays readable when
                 there are many pages. -->
            <nav
              v-if="lastResult.total_pages > 1"
              class="pagination"
              aria-label="Affordability results pagination"
            >
              <button
                type="button"
                class="page-btn"
                :disabled="page === 1"
                @click="goToPage(page - 1)"
                aria-label="Previous page"
              >← Previous</button>

              <ul class="page-list" role="list">
                <li v-for="p in pageNumbers" :key="p.key">
                  <button
                    v-if="p.value"
                    type="button"
                    class="page-num"
                    :class="{ active: p.value === page }"
                    :aria-current="p.value === page ? 'page' : null"
                    @click="goToPage(p.value)"
                  >{{ p.value }}</button>
                  <span v-else class="page-ellipsis" aria-hidden="true">…</span>
                </li>
              </ul>

              <button
                type="button"
                class="page-btn"
                :disabled="page >= lastResult.total_pages"
                @click="goToPage(page + 1)"
                aria-label="Next page"
              >Next →</button>
            </nav>
          </template>
          </template>

          <p class="disclaimer" v-if="lastResult && lastResult.results.length">
            <strong>A note on the numbers.</strong>
            Median weekly rent comes from the most recent ABS dwelling
            data, which lags real-world listings by months. Treat each
            row as a starting point for areas worth investigating, not
            a guaranteed quote.
          </p>
        </section>
      </div>

      <NextStepsRow
        :links="[
          { label: 'See rent help programs', body: 'Rent assistance, bond loans, tenancy support', icon: '$', accent: 'green', to: { name: 'renter-support' } },
          { label: 'Compare areas side by side', body: 'Pick a handful and compare across every score', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
          { label: 'Open the map', body: 'See affordability by colour across Victoria', icon: '◎', accent: 'blue', to: { name: 'map' } },
        ]"
      />
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, ref, onMounted, watch } from 'vue';
import { RouterLink, useRouter } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import AppSkeleton from '../components/AppSkeleton.vue';
import AffordabilityForm from '../components/AffordabilityForm.vue';
import GlossaryTerm from '../components/GlossaryTerm.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import { useScrollReveal } from '../composables/useScrollReveal';
import api from '../services/api';

useScrollReveal();

const router = useRouter();
function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}

const defaultIncome = ref(550.15);   // overwritten by the first call
const lastResult    = ref(null);
const loading       = ref(false);
const error         = ref(null);

// State that drives the API request. formInputs holds the income
// from the form; sort, the optional rent-share filter and page change
// independently via the toolbar / pagination without re-submitting
// the form. The default landing leaves the share filter OFF so every
// SA2 with rent data shows up sorted by best fit - new DFFH rents are
// high enough that a 30% cap would filter out almost everything.
const formInputs    = ref({});
const sortKey       = ref('score');
const filterByShare = ref(false);
const shareInt      = ref(40);    // 25-60% in 5% steps
const page          = ref(1);
const pageSize      = 25;

onMounted(async () => {
  // Run a default calculation so the page is useful on first load.
  await runQuery();
});

// Inline area picker so the user can jump directly to an SA2 from the
// affordability results without having to remember the home page. Same
// pattern as IsolationDashboardView and HealthGapView. Closes iter2
// issue I.6.
const areaQuery   = ref('');
const areaResults = ref([]);
let areaTimer = null;

watch(areaQuery, (val) => {
  clearTimeout(areaTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2) {
    areaResults.value = [];
    return;
  }
  areaTimer = setTimeout(async () => {
    try {
      const rows = await api.searchAreas(trimmed);
      areaResults.value = rows.slice(0, 6);
    } catch {
      areaResults.value = [];
    }
  }, 300);
});

function goToArea(code) {
  areaQuery.value = '';
  areaResults.value = [];
  router.push({ name: 'area', params: { sa2_code: code } });
}

async function onFormSubmit(payload) {
  // Form submit resets to page 1 with the new income/share.
  formInputs.value = payload || {};
  page.value = 1;
  await runQuery();
}

function onSortChange()        { page.value = 1; runQuery(); }
function onShareFilterToggle() { page.value = 1; runQuery(); }
function onShareChange()       { page.value = 1; runQuery(); }
function showAllAreas() {
  filterByShare.value = false;
  page.value = 1;
  runQuery();
}
function goToPage(n) {
  if (!lastResult.value) return;
  const max = lastResult.value.total_pages || 1;
  page.value = Math.min(Math.max(1, n), max);
  runQuery().then(() => {
    // Keep the user oriented after a page change.
    document.querySelector('.results-toolbar')?.scrollIntoView({
      behavior: 'smooth',
      block: 'start',
    });
  });
}

async function runQuery() {
  loading.value = true;
  error.value = null;
  const payload = {
    ...formInputs.value,
    sort: sortKey.value,
    include_over_budget: !filterByShare.value,
    page: page.value,
    page_size: pageSize,
  };
  if (filterByShare.value) {
    payload.max_rent_share = shareInt.value / 100;
  }
  try {
    const res = await api.calculateAffordability(payload);
    lastResult.value = res;
    if (formInputs.value.weekly_income == null && res.weekly_income) {
      defaultIncome.value = res.weekly_income;
    }
  } catch (err) {
    error.value = err.message;
  } finally {
    loading.value = false;
  }
}

// "Showing X to Y of Z" helper for the toolbar.
const resultRange = computed(() => {
  if (!lastResult.value) return { start: 0, end: 0 };
  const start = (page.value - 1) * pageSize + 1;
  const end   = Math.min(start + lastResult.value.results.length - 1, lastResult.value.total_results || 0);
  return { start, end };
});

// Pagination number list with a sliding window so the row stays
// readable when total_pages is large (e.g. 1, 2, 3, …, 12, 13, 14).
const pageNumbers = computed(() => {
  if (!lastResult.value) return [];
  const total = lastResult.value.total_pages || 1;
  const cur   = page.value;
  if (total <= 7) {
    return Array.from({ length: total }, (_, i) => ({ key: `p${i + 1}`, value: i + 1 }));
  }
  const out = [{ key: 'p1', value: 1 }];
  if (cur > 4) out.push({ key: 'gap-l', value: null });
  const start = Math.max(2, cur - 1);
  const end   = Math.min(total - 1, cur + 1);
  for (let p = start; p <= end; p++) out.push({ key: `p${p}`, value: p });
  if (cur < total - 3) out.push({ key: 'gap-r', value: null });
  out.push({ key: `p${total}`, value: total });
  return out;
});

function formatCurrency(v) {
  if (v == null) return '--';
  return `$${(Math.round(v * 100) / 100).toFixed(2)}`;
}

function formatSource(s) {
  if (s === 'age_pension_single') return 'Single Age Pension rate';
  if (s === 'user_provided')      return 'Your input';
  if (s === 'fallback')           return 'Fallback rate (config not yet loaded)';
  return s || '--';
}

// Colour band is driven by the absolute rent share (rent / income),
// not the percentile score. 30% is the standard housing-stress
// threshold used by DFFH; 45% is the upper-bound where rent eats
// almost half the budget. The percentile score is still useful for
// sorting (cheapest first surfaces the top of Victoria) but as a
// label it would read as "Good fit" for every page-1 row, which is
// what users were seeing before this fix.
function bandClass(shareRatio) {
  if (shareRatio == null || !Number.isFinite(shareRatio)) return '';
  if (shareRatio <= 0.30) return 'good';
  if (shareRatio <= 0.45) return 'mid';
  return 'low';
}

function formatVacancy(v) {
  if (v == null) return '--';
  const n = parseFloat(v);
  if (Number.isNaN(n)) return '--';
  return `${n.toFixed(1)}%`;
}

// Threshold that drives the visual marker on each result's stripe.
// When the rent-share filter is on, this is the slider value. When
// off, it stays at the rental-stress rule (30%) so the marker is a
// neutral reference, not a budget cap.
const thresholdPct = computed(() => {
  if (filterByShare.value) return shareInt.value;
  return 30;
});

// Position of the threshold marker expressed as a percentage of the
// 0-60 stripe track width, mirroring stripePct's scale.
const thresholdLeft = computed(() => {
  const clamped = Math.max(0, Math.min(60, thresholdPct.value));
  return (clamped / 60) * 100;
});

// The stripe scale runs from 0 to 60% of income. Anything beyond that
// pegs the bar at full width so users see the over-budget extreme.
function stripePct(pct) {
  if (pct == null) return 0;
  const clamped = Math.max(0, Math.min(60, pct));
  return (clamped / 60) * 100;
}
</script>

<style scoped>
.page {
  --bg: #FAFAF8; --black: #181410; --rust: #BE3B1C; --muted: #706B67;
  --border: #E0DAD4; --surface: #F2EDE7;
  --good: #256840; --mid: #A05010; --low: #BE3B1C;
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

.content { max-width: 1180px; margin: 0 auto; padding: 56px 24px 80px; }

.hero { margin-bottom: 32px; }
h1 {
  font-family: var(--font-display);
  font-size: clamp(2rem, 4vw, 2.8rem);
  font-weight: 900; margin: 0 0 12px; letter-spacing: -0.02em;
  text-wrap: balance;
}
.lede {
  font-size: 1.05rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6;
}

.layout {
  display: grid;
  grid-template-columns: minmax(300px, 380px) 1fr;
  gap: 32px;
  align-items: start;
}

.form-col {
  position: sticky;
  top: 88px;
  /* Cap the sticky column to its own sticky region. Without this, a
     form taller than viewport-88px breaks sticky positioning: the
     whole page has to scroll past the form before the results column
     can move independently. That's the "scroll through all 25 rows
     before the left panel reacts" trap. With max-height + overflow,
     the form becomes its own scrollable strip, so the user can pan
     between inputs and results without first scrolling 25 suburbs. */
  /* vh first as a fallback; dvh tracks the visible viewport on iOS
     Safari so the sticky form column doesn't get cropped when the
     URL bar collapses. */
  max-height: calc(100vh - 88px - 24px);
  max-height: calc(100dvh - 88px - 24px);
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 16px;
  /* Bring the scroll-snap a bit inside so the focus rings on form
     fields aren't clipped by the overflow container. */
  padding-right: 6px;
}
/* Thin scrollbar matching the brand neutrals, only on browsers
   that honour the custom scrollbar pseudo. */
.form-col::-webkit-scrollbar         { width: 8px; }
.form-col::-webkit-scrollbar-thumb   { background: var(--border); border-radius: 4px; }
.form-col::-webkit-scrollbar-thumb:hover { background: var(--muted); }

.meta-card {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 18px 22px;
}
.meta-row {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  margin: 0;
  padding: 8px 0;
  font-size: 0.92rem;
  border-bottom: 1px solid var(--surface);
}
.meta-row:last-child { border-bottom: none; }
.meta-key { color: var(--muted); }
.meta-val { font-weight: 600; font-variant-numeric: tabular-nums; }

.results-col { min-width: 0; }

.state {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 32px 28px;
  text-align: center;
}
.state.error { border-color: #E2A6A0; background: #FBEAEA; }
.state-head {
  font-family: var(--font-display);
  font-size: 1.15rem; font-weight: 700;
  margin: 0 0 8px;
}
.state-body { color: var(--muted); margin: 0; }

.results {
  list-style: none;
  padding: 0;
  margin: 0;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  overflow: hidden;
}

.result {
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding: 18px 20px 22px;
  border-bottom: 1px solid var(--surface);
  position: relative;
  transition: background 0.16s ease;
}
.result:last-child { border-bottom: none; }
.result::before {
  content: '';
  position: absolute;
  left: 0; top: 0; bottom: 0;
  width: 3px;
  background: var(--border);
  transition: width 0.16s ease;
}
.result.good::before { background: var(--good); }
.result.mid::before  { background: var(--mid); }
.result.low::before  { background: var(--low); }

/* Subtle hover - the left accent thickens, the row tints. The link
   inside the row already handles its own focus styling. */
.result:hover           { background: #FAFAF8; }
.result:hover::before   { width: 5px; }
.result:focus-within    { background: #FAFAF8; }
.result:focus-within::before { width: 5px; }

/* Skeleton row: same shape as a real result, neutral border, no
   hover effects. */
.skeleton-row::before { background: var(--border) !important; width: 3px !important; }
.skeleton-row:hover   { background: transparent; }
.skeleton-results .result-main .info {
  display: flex; flex-direction: column; gap: 6px;
}
.skeleton-results .result-main .rent {
  display: flex; flex-direction: column; gap: 4px; align-items: flex-end;
}

.sr-only {
  position: absolute; width: 1px; height: 1px;
  padding: 0; margin: -1px; overflow: hidden;
  clip: rect(0,0,0,0); border: 0;
}

.disclaimer {
  margin: 18px 0 0;
  padding: 14px 18px;
  background: var(--surface);
  border-left: 3px solid var(--muted);
  border-radius: 0 4px 4px 0;
  font-size: 0.88rem;
  line-height: 1.55;
  color: #5A5450;
  max-width: 70ch;
}
.disclaimer strong {
  font-family: var(--font-display);
  font-weight: 700;
  color: var(--black);
}

/* Inline external link in the lede - underlined with a small icon. */
.ext-link {
  color: var(--rust);
  font-weight: 600;
  text-decoration: underline;
  text-decoration-thickness: 1.5px;
  text-underline-offset: 2px;
}
.ext-link:hover { color: var(--black); }
.ext-link:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
  border-radius: 2px;
}
.ext-icon { font-size: 0.85em; margin-left: 2px; }

/* Area picker - jump straight to a specific town from the result list. */
.area-picker {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 12px 16px;
  margin-bottom: 14px;
  display: grid;
  grid-template-columns: auto 1fr;
  gap: 10px 14px;
  align-items: center;
}
.picker-label {
  font-size: 0.85rem;
  font-weight: 600;
  color: var(--muted);
}
.picker-hint {
  grid-column: 1 / -1;
  margin: -4px 0 0;
  font-size: 0.82rem;
  color: var(--muted);
  line-height: 1.45;
}
.picker-field {
  display: flex;
  align-items: center;
}
.picker-field input {
  flex: 1;
  border: 2px solid var(--border);
  border-radius: 4px;
  padding: 9px 12px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  min-height: 44px;
  background: #FAFAF8;
}
.picker-field input:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
  border-color: var(--rust);
  background: #FFFFFF;
}
.picker-list {
  grid-column: 1 / -1;
  list-style: none;
  margin: 4px 0 0;
  padding: 4px;
  border: 2px solid var(--black);
  border-radius: 4px;
  background: #FFFFFF;
  box-shadow: 3px 3px 0 var(--black);
}
.picker-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 8px 8px 12px;
  border-radius: 3px;
  min-height: 48px;
}
.picker-item + .picker-item {
  border-top: 1px solid var(--surface);
}
.picker-text {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}
.picker-name { font-weight: 700; }
.picker-lga {
  color: var(--muted);
  font-size: 0.82rem;
}
.picker-open {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 8px 14px;
  font-family: var(--font-body);
  font-size: 0.84rem;
  font-weight: 700;
  letter-spacing: 0.02em;
  color: #FFFFFF;
  background: var(--black);
  border: 0;
  border-radius: 4px;
  cursor: pointer;
  min-height: 38px;
  white-space: nowrap;
  transition: background 0.14s, transform 0.14s;
}
.picker-open:hover {
  background: var(--rust);
  transform: translateX(1px);
}
.picker-open:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.picker-arrow {
  font-size: 0.95rem;
  transition: transform 0.14s ease;
}
.picker-open:hover .picker-arrow { transform: translateX(2px); }

@media (max-width: 640px) {
  .area-picker { grid-template-columns: 1fr; }
}

/* Results toolbar - sort + in-budget toggle + count. */
.results-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 12px 20px;
  padding: 12px 16px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  margin-bottom: 14px;
}
.toolbar-cell { display: flex; align-items: center; gap: 8px; }
.toolbar-cell label {
  font-size: 0.85rem;
  font-weight: 600;
  color: var(--muted);
}
.toolbar-cell select {
  border: 1.5px solid var(--border);
  border-radius: 4px;
  padding: 9px 12px;
  font-family: var(--font-body);
  font-size: 0.92rem;
  font-weight: 600;
  color: var(--black);
  background: #FAFAF8;
  cursor: pointer;
  min-height: 44px;
}
.toolbar-cell select:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
  border-color: var(--rust);
}
.toolbar-toggle {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 0.92rem;
  cursor: pointer;
  user-select: none;
  min-height: 44px;
}
.toolbar-toggle input {
  width: 18px;
  height: 18px;
  accent-color: var(--rust);
  cursor: pointer;
}
.toolbar-toggle input:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.filter-always-bar {
  display: flex;
  align-items: center;
  gap: 16px;
  flex-wrap: wrap;
  padding: 12px 16px;
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 6px;
  margin-bottom: 16px;
}
.text-btn.small {
  font-size: 0.82rem;
  min-height: auto;
  min-width: auto;
  padding: 4px 0;
  white-space: nowrap;
}
.state-btn.secondary {
  background: transparent;
  color: var(--rust);
  border: 1.5px solid var(--rust);
}
.state-btn.secondary:hover { background: rgba(190,59,28,0.06); }
.toolbar-share {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  min-height: 44px;
}
.toolbar-share-label {
  font-size: 0.88rem;
  color: var(--muted);
}
.toolbar-share-label strong {
  color: var(--black);
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}
.toolbar-share input[type="range"] {
  width: 140px;
  accent-color: var(--rust);
  cursor: pointer;
}
.toolbar-share input[type="range"]:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 4px;
}

.state-actions {
  margin-top: 14px;
  display: flex;
  gap: 10px;
  justify-content: center;
  flex-wrap: wrap;
}
.state-btn {
  background: var(--black);
  color: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 4px;
  padding: 10px 18px;
  font-family: var(--font-body);
  font-size: 0.92rem;
  font-weight: 700;
  cursor: pointer;
  min-height: 44px;
}
.state-btn:hover { background: var(--rust); border-color: var(--rust); }
.state-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.toolbar-count {
  margin: 0 0 0 auto;
  font-size: 0.9rem;
  color: var(--muted);
}
.toolbar-count strong {
  font-weight: 700;
  color: var(--black);
  font-variant-numeric: tabular-nums;
}

/* Pagination - prev/next + page numbers. */
.pagination {
  margin-top: 16px;
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
  padding: 14px 16px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
}
.page-btn {
  background: transparent;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 9px 14px;
  font-family: var(--font-body);
  font-size: 0.88rem;
  font-weight: 600;
  color: var(--black);
  cursor: pointer;
  min-height: 44px;
}
.page-btn:hover:not(:disabled) { border-color: var(--rust); color: var(--rust); }
.page-btn:disabled { opacity: 0.4; cursor: not-allowed; }
.page-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.page-list {
  list-style: none;
  display: flex;
  align-items: center;
  gap: 4px;
  padding: 0;
  margin: 0;
}
.page-num {
  background: transparent;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 0 12px;
  height: 44px;
  min-width: 44px;
  font-family: var(--font-body);
  font-size: 0.92rem;
  font-weight: 600;
  color: var(--black);
  cursor: pointer;
  font-variant-numeric: tabular-nums;
}
.page-num:hover { border-color: var(--rust); color: var(--rust); }
.page-num.active {
  background: var(--black);
  color: #FFFFFF;
  border-color: var(--black);
}
.page-num:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.page-ellipsis {
  padding: 0 6px;
  color: var(--muted);
  font-weight: 700;
}

.result-main {
  display: grid;
  grid-template-columns: 36px 1fr auto auto;
  gap: 18px;
  align-items: center;
}

/* Budget stripe: 0 → 60% of income. Filled portion is the rent-to-
   income share; dashed marker at 30% is the rental-stress threshold.
   Sits below the row content so the table reads cleanly first, then
   the visualisation reinforces it. */
.stripe-track {
  --stripe-color: #C8C2BC;
  position: relative;
  height: 8px;
  background: #F2EDE7;
  border-radius: 4px;
  margin-left: 54px;   /* line up with content past the rank column */
  margin-right: 4px;
}
.stripe-track.good { --stripe-color: #4E9D6F; }
.stripe-track.mid  { --stripe-color: #C97A2C; }
.stripe-track.low  { --stripe-color: #D85A3C; }

.stripe-fill {
  position: absolute;
  top: 0; left: 0;
  height: 100%;
  background: var(--stripe-color);
  border-radius: 4px;
  transition: width 0.6s cubic-bezier(0.4, 0, 0.2, 1);
}

.stripe-threshold {
  position: absolute;
  top: -4px;
  bottom: -4px;
  /* Default to 30% (= 50% of the 0-60 stripe). Overridden by :style
     binding so it tracks whatever threshold the user submitted. */
  left: 50%;
  width: 0;
  border-left: 2px dashed #181410;
  pointer-events: none;
}
.threshold-tag {
  position: absolute;
  bottom: -16px;
  left: 50%;
  transform: translateX(-50%);
  font-size: 0.62rem;
  font-weight: 700;
  color: #181410;
  letter-spacing: 0.04em;
  white-space: nowrap;
}

@media (prefers-reduced-motion: reduce) {
  .stripe-fill { transition: none; }
}

.rank {
  font-family: var(--font-display);
  font-weight: 800;
  color: var(--muted);
  font-variant-numeric: tabular-nums;
  text-align: center;
}

.info { min-width: 0; }
.result-name {
  font-family: var(--font-display);
  font-size: 1.05rem;
  font-weight: 700;
  color: var(--black);
  text-decoration: none;
  display: inline-block;
}
.result-name:hover { color: var(--rust); }
.result-meta {
  margin: 4px 0 0;
  font-size: 0.85rem;
  color: var(--muted);
  display: flex;
  gap: 6px;
  align-items: center;
  flex-wrap: wrap;
}
.dot { color: var(--border); }

.rent { text-align: right; }
.rent-num {
  display: block;
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.15rem;
  color: var(--black);
  font-variant-numeric: tabular-nums;
}
.rent-sub {
  font-size: 0.78rem;
  color: var(--muted);
}
.rent-vac {
  font-size: 0.72rem;
  font-weight: 600;
  color: var(--muted);
  letter-spacing: 0.04em;
  text-transform: uppercase;
  margin-top: 2px;
}

.badge {
  text-align: right;
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
  min-width: 110px;
}
.badge-label {
  font-size: 0.78rem;
  font-weight: 700;
  padding: 3px 10px;
  border-radius: 3px;
  background: var(--surface);
}
.badge-label.good { background: #E2EFDA; color: var(--good); }
.badge-label.mid  { background: #F6E1CC; color: var(--mid); }
.badge-label.low  { background: #F8DAD2; color: var(--low); }

.stress-flag {
  font-size: 0.7rem;
  font-weight: 600;
  color: var(--low);
  text-transform: uppercase;
  letter-spacing: 0.04em;
}

@media (max-width: 900px) {
  .layout { grid-template-columns: 1fr; }
  .form-col { position: static; }
}

@media (max-width: 640px) {
  .content { padding: 32px 16px 48px; }
  .result-main {
    grid-template-columns: 28px 1fr auto;
    gap: 12px;
  }
  .badge {
    grid-column: 1 / -1;
    flex-direction: row;
    align-items: center;
    justify-content: flex-end;
  }
  .stripe-track { margin-left: 40px; }

  .results-toolbar { flex-direction: column; align-items: stretch; }
  .toolbar-cell, .toolbar-toggle { width: 100%; }
  .toolbar-cell select { flex: 1; }
  .toolbar-count { margin: 0; text-align: center; }

  .pagination { flex-wrap: wrap; justify-content: center; }
  .page-btn { flex: 1; min-width: 100px; }
  .page-list { order: -1; width: 100%; justify-content: center; flex-wrap: wrap; }
}
</style>
