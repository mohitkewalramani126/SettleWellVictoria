<!--
  Epic 2.1 - Isolation Dashboard
  /isolation/:sa2_code  shows the score panel for that SA2.
  ?compare=A,B          adds 1-2 more SA2s for side-by-side comparison.

  An inline picker lets users add areas to the comparison without typing
  9-digit SA2 codes. Picker hits the existing /api/search endpoint.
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
        <h1 class="anim-h1">Community Connectedness</h1>
        <p class="lede anim-lede">
          The Community Connectedness Score reflects how supported people
          are in a Victorian SA2: volunteering, household composition,
          places to gather, and access to public transport.
        </p>
      </header>

      <!-- No primary area chosen yet -->
      <section v-if="!sa2Code" class="empty" aria-label="Pick an area to start">
        <p class="empty-head">Choose an area to begin</p>
        <p class="empty-body">
          Search for any Victorian suburb name or postcode to get started.
        </p>
        <RouterLink to="/" class="primary-link">Search an area</RouterLink>
      </section>

      <!-- Loading - skeleton matches the IsolationScorePanel layout
           so the page does not jump when the score arrives. -->
      <section
        v-else-if="loading"
        class="panel-skeleton"
        aria-live="polite"
        aria-busy="true"
      >
        <span class="sr-only">Loading scores</span>
        <div class="skel-head">
          <div class="skel-titles">
            <AppSkeleton width="220px" height="22px" />
            <AppSkeleton width="180px" height="14px" rounded="3px" />
          </div>
          <AppSkeleton width="132px" height="132px" :circle="true" />
        </div>
        <AppSkeleton width="180px" height="18px" />
        <div class="skel-rows">
          <div v-for="n in 3" :key="n" class="skel-row">
            <AppSkeleton width="60%" height="14px" />
            <AppSkeleton width="60px" height="20px" />
          </div>
        </div>
        <AppSkeleton width="180px" height="18px" />
        <div class="skel-counts">
          <AppSkeleton v-for="n in 4" :key="n" height="60px" rounded="4px" />
        </div>
      </section>

      <!-- Error -->
      <section v-else-if="error" class="error" role="alert">
        <p class="empty-head">We couldn't load community scores</p>
        <p class="empty-body">
          The data server didn't respond. Refresh in a moment, or pick
          a different area.
        </p>
        <p class="empty-tech">{{ error }}</p>
        <div class="empty-actions">
          <button class="primary-link" type="button" @click="loadAll">Try again</button>
          <RouterLink :to="{ name: 'home' }" class="primary-link secondary">Search another area</RouterLink>
        </div>
      </section>

      <!-- Main content -->
      <template v-else-if="primary">

        <!-- Area switcher: change the primary area without going back to home. -->
        <div class="area-switch scroll-reveal">
          <div class="as-row">
            <div class="as-current">
              <span class="as-viewing">Viewing</span>
              <strong class="as-name">{{ primary.sa2_name }}</strong>
            </div>
            <div class="as-field-wrap">
              <label for="area-switch-input" class="sr-only">Search for a different area</label>
              <input
                id="area-switch-input"
                v-model="switchQuery"
                type="search"
                class="as-input"
                placeholder="Switch to another area…"
                autocomplete="off"
              />
            </div>
          </div>
          <ul
            v-if="switchResults.length > 0"
            class="as-results"
            role="listbox"
            aria-label="Matching areas"
          >
            <li
              v-for="r in switchResults"
              :key="r.sa2_code"
              class="as-result"
              role="option"
              tabindex="0"
              @click="selectPrimaryArea(r.sa2_code)"
              @keyup.enter="selectPrimaryArea(r.sa2_code)"
            >
              <span class="as-result-name">{{ r.sa2_name }}</span>
              <span v-if="r.lga_name" class="as-result-lga">{{ r.lga_name }}</span>
            </li>
          </ul>
        </div>

        <div class="scroll-reveal">
          <IsolationScorePanel :data="primary" />
        </div>

        <!-- Methodology section: visible by default. Older users were
             missing the explanation when it sat behind a toggle, so
             it now sits inline as a regular dashboard section. -->
        <section class="methodology scroll-reveal" aria-labelledby="method-h">
          <h2 id="method-h" class="method-h2">How this score is built</h2>
          <div id="method-body" class="method-body">
            <p>
              The
              <GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm>
              is a 0 to 100 reading of how supported people are likely
              to feel in an area. It combines four things:
            </p>
            <ul class="method-list">
              <li>
                <strong>Volunteering rate</strong> from the 2021
                <GlossaryTerm term-key="abs_census">ABS Census</GlossaryTerm>,
                ranked against every Victorian
                <GlossaryTerm term-key="sa2">SA2</GlossaryTerm>
                (25% of the score).
              </li>
              <li>
                <strong>Lone-person households</strong> as a share of
                all households in the area, also ranked statewide. A
                higher share lowers the score (20%).
              </li>
              <li>
                <strong>Community POIs</strong> within the SA2:
                libraries, community centres, sports clubs and places
                of worship, sourced from Victorian Government open data (35% combined).
              </li>
              <li>
                <strong>Public transport frequency</strong> from PTV
                schedules. Areas without published timetable data are
                treated as neutral on this measure (20% of the score).
              </li>
            </ul>
            <p class="method-note">
              The score is a useful starting point, not a guarantee.
              Active community life depends on people, not just
              numbers, so visiting a town and talking to locals before
              committing remains the best test.
            </p>
          </div>
        </section>

        <section class="picker-wrap scroll-reveal" aria-label="Add an area to compare">
          <h2 class="picker-h2">Compare with another area</h2>
          <p class="picker-help" v-if="compareAreas.length === 0">
            Add up to two more areas to see them side by side.
          </p>
          <p class="picker-help" v-else-if="compareAreas.length === 1">
            Add one more area or run with two.
          </p>
          <p class="picker-help" v-else>
            Comparison panel uses the maximum of two extra areas.
          </p>

          <div class="picker" v-if="compareAreas.length < 2">
            <label for="compare-input" class="sr-only">Add area to comparison</label>
            <input
              id="compare-input"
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
              aria-label="Matching areas"
            >
              <li
                v-for="r in pickerResults"
                :key="r.sa2_code"
                class="picker-item"
                role="option"
                tabindex="0"
                @click="addCompare(r.sa2_code)"
                @keyup.enter="addCompare(r.sa2_code)"
              >
                <div class="pi-left">
                  <span class="pi-name">{{ r.sa2_name }}</span>
                  <span class="pi-lga" v-if="r.lga_name">{{ r.lga_name }}</span>
                </div>
                <span class="pi-pc" v-if="postcodeChip(r)">{{ postcodeChip(r) }}</span>
              </li>
            </ul>
            <p
              v-if="pickerSearched && !pickerLoading && pickerResults.length === 0"
              class="picker-empty"
            >
              No areas matched. Try a different suburb or postcode.
            </p>
          </div>
        </section>

        <ComparePanel
          v-if="compareAreas.length > 0"
          :areas="allAreas"
          @remove="removeCompare"
          @remove-all="clearCompare"
          class="scroll-reveal"
        />
      </template>

      <NextStepsRow
        v-if="sa2Code"
        :links="[
          { label: 'See healthcare access here', body: 'GP, hospital, pharmacy and aged care nearby', icon: '+', accent: 'green', to: { name: 'health-gap', params: { sa2_code: sa2Code } } },
          { label: 'Check rent affordability', body: 'How far the Age Pension stretches in each area', icon: '$', accent: 'amber', to: { name: 'affordability' } },
          { label: 'Compare areas side by side', body: 'Put up to four areas next to each other', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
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
import IsolationScorePanel from '../components/IsolationScorePanel.vue';
import ComparePanel from '../components/ComparePanel.vue';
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

// Falls back to the last SA2 the user viewed (from /area or another
// dashboard) so navigating into Isolation without a URL param keeps
// context instead of forcing a fresh search.
const sa2Code = computed(() => route.params.sa2_code || store.lastViewedSa2 || '');
const features = computed(() => useFeatures(sa2Code.value));

function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}
const compareCodes = computed(() => {
  const raw = route.query.compare;
  if (!raw) return [];
  return String(raw).split(',').map(s => s.trim()).filter(Boolean).slice(0, 2);
});

const primary      = ref(null);
const compareAreas = ref([]);
const loading      = ref(false);
const error        = ref(null);

const allAreas = computed(() => {
  if (!primary.value) return [];
  return [primary.value, ...compareAreas.value];
});

async function loadAll() {
  if (!sa2Code.value) {
    primary.value = null;
    compareAreas.value = [];
    return;
  }
  loading.value = true;
  error.value = null;
  try {
    primary.value = await api.getIsolation(sa2Code.value);
    store.setLastViewedSa2(sa2Code.value);
    if (compareCodes.value.length > 0) {
      const res = await api.compareIsolation(compareCodes.value);
      compareAreas.value = res.areas || [];
    } else {
      compareAreas.value = [];
    }
  } catch (err) {
    error.value = err.message;
    primary.value = null;
    compareAreas.value = [];
  } finally {
    loading.value = false;
  }
}

onMounted(loadAll);
watch([sa2Code, compareCodes], loadAll);

// Inline picker hits the existing /api/search endpoint with debounce.
const pickerQuery    = ref('');
const pickerResults  = ref([]);
const pickerLoading  = ref(false);
const pickerSearched = ref(false);
let pickerTimer = null;

watch(pickerQuery, (val) => {
  clearTimeout(pickerTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2) {
    pickerResults.value = [];
    pickerSearched.value = false;
    return;
  }
  pickerTimer = setTimeout(async () => {
    pickerLoading.value = true;
    try {
      const rows = await api.searchAreas(trimmed);
      // Don't offer the primary or already-compared codes.
      const exclude = new Set([sa2Code.value, ...compareCodes.value]);
      pickerResults.value = rows.filter(r => !exclude.has(r.sa2_code)).slice(0, 5);
      pickerSearched.value = true;
    } catch {
      pickerResults.value = [];
    } finally {
      pickerLoading.value = false;
    }
  }, 300);
});

function postcodeChip(r) {
  const list = Array.isArray(r.postcodes) ? r.postcodes : [];
  if (list.length === 0) return r.postcode || '';
  if (list.length <= 3) return list.join(', ');
  return `${list.slice(0, 3).join(', ')} +${list.length - 3}`;
}

function addCompare(code) {
  const next = [...compareCodes.value, code].slice(0, 2);
  router.replace({
    name: 'isolation',
    params: { sa2_code: sa2Code.value },
    query: next.length ? { compare: next.join(',') } : {},
  });
  pickerQuery.value = '';
  pickerResults.value = [];
  pickerSearched.value = false;
}

function removeCompare(code) {
  const next = compareCodes.value.filter(c => c !== code);
  router.replace({
    name: 'isolation',
    params: { sa2_code: sa2Code.value },
    query: next.length ? { compare: next.join(',') } : {},
  });
}

function clearCompare() {
  router.replace({
    name: 'isolation',
    params: { sa2_code: sa2Code.value },
    query: {},
  });
}

// Primary area switcher: replaces the whole view with a new area.
const switchQuery   = ref('');
const switchResults = ref([]);
let switchTimer = null;

watch(switchQuery, (val) => {
  clearTimeout(switchTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2) { switchResults.value = []; return; }
  switchTimer = setTimeout(async () => {
    try {
      const rows = await api.searchAreas(trimmed);
      switchResults.value = rows.filter(r => r.sa2_code !== sa2Code.value).slice(0, 6);
    } catch {
      switchResults.value = [];
    }
  }, 280);
});

function selectPrimaryArea(code) {
  switchQuery.value = '';
  switchResults.value = [];
  router.push({ name: 'isolation', params: { sa2_code: code } });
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

/* Hero entry animations - mirrors the home page's anim-* pattern. */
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

/* Scroll-reveal for sections below the fold. */
.scroll-reveal {
  opacity: 0;
  transform: translateY(24px);
  transition: opacity 0.55s ease var(--reveal-delay, 0s),
              transform 0.55s ease var(--reveal-delay, 0s);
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

.content { max-width: 1080px; margin: 0 auto; padding: 56px 24px 80px; }

.hero { margin-bottom: 32px; }
.eyebrow {
  font-family: var(--font-display);
  font-size: 0.78rem; font-weight: 700;
  color: var(--rust); text-transform: uppercase; letter-spacing: 0.15em;
  margin: 0 0 16px;
}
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

.empty, .loading, .error {
  background: #FFFFFF; border: 1px solid var(--border);
  border-radius: 6px; padding: 40px 28px;
  text-align: center;
}

/* Panel skeleton: laid out to mirror the real IsolationScorePanel
   so swapping in real data does not push the page around. */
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
  justify-content: space-between;
  align-items: flex-start;
  gap: 24px;
  border-bottom: 1px solid var(--border);
  padding-bottom: 18px;
}
.skel-titles { display: flex; flex-direction: column; gap: 8px; }
.skel-rows {
  display: flex;
  flex-direction: column;
  gap: 12px;
}
.skel-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 0;
  border-bottom: 1px solid var(--surface);
}
.skel-row:last-child { border-bottom: none; }
.skel-counts {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
}

@media (max-width: 640px) {
  .skel-counts { grid-template-columns: repeat(2, 1fr); }
  .skel-head { flex-direction: column; }
}
.empty-head {
  font-family: var(--font-display);
  font-size: 1.2rem; font-weight: 700;
  margin: 0 0 8px;
}
.empty-body { color: var(--muted); margin: 0 0 16px; }
.primary-link {
  display: inline-block;
  background: var(--black); color: #FFF;
  border: none; border-radius: 4px;
  padding: 12px 20px;
  font-size: 0.95rem; font-weight: 600;
  text-decoration: none;
  cursor: pointer;
  min-height: 44px;
}
.primary-link:hover { background: var(--rust); }
.primary-link:focus-visible { outline: 3px solid var(--rust); outline-offset: 2px; }
.primary-link.secondary {
  background: transparent;
  color: var(--black);
  border: 1.5px solid var(--black);
}
.primary-link.secondary:hover {
  background: var(--surface);
  color: var(--rust);
  border-color: var(--rust);
}

.empty-actions {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
  justify-content: center;
}
.empty-tech {
  font-size: 0.78rem;
  color: var(--muted);
  background: var(--surface);
  padding: 4px 10px;
  border-radius: 3px;
  margin: 0 0 14px;
  font-family: monospace, 'Source Sans 3';
  display: inline-block;
}

/* Methodology accordion - collapsed by default, opens on click.
   Patterned button + region for screen readers. */
.methodology {
  margin-top: 18px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  overflow: hidden;
}
.method-h2 {
  margin: 0;
  padding: 16px 24px 12px;
  font-family: var(--font-display);
  font-size: 1.15rem;
  font-weight: 800;
  letter-spacing: -0.01em;
  color: var(--black);
}

.method-body {
  padding: 4px 24px 22px;
  border-top: 1px solid var(--border);
  font-size: 0.95rem;
  line-height: 1.6;
  color: var(--black);
}
.method-body p { margin: 14px 0; }
.method-list {
  margin: 12px 0;
  padding-left: 22px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.method-list li::marker { color: var(--rust); font-weight: 700; }
.method-note {
  margin-top: 16px;
  padding-top: 14px;
  border-top: 1px solid var(--surface);
  color: var(--muted);
  font-size: 0.9rem;
}

@media (prefers-reduced-motion: reduce) {
  .method-chevron { transition: none; }
}

.picker-wrap {
  margin: 24px 0;
  padding: 24px 28px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
}
.picker-h2 {
  font-family: var(--font-display);
  font-size: 1.1rem; font-weight: 700;
  margin: 0 0 6px;
}
.picker-help { color: var(--muted); margin: 0 0 16px; font-size: 0.92rem; }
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
  position: relative;
  z-index: 5;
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
.pi-lga { font-size: 0.82rem; color: var(--muted); }
.pi-pc {
  font-size: 0.78rem; font-weight: 600;
  color: var(--muted);
  background: var(--surface);
  padding: 3px 8px; border-radius: 3px;
  font-variant-numeric: tabular-nums;
  flex-shrink: 0;
  max-width: 180px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.picker-empty {
  margin: 12px 4px 0;
  font-size: 0.88rem;
  color: var(--muted);
}

.sr-only {
  position: absolute; width: 1px; height: 1px;
  padding: 0; margin: -1px; overflow: hidden;
  clip: rect(0,0,0,0); border: 0;
}

/* Area switcher strip */
.area-switch {
  margin-bottom: 16px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 14px 18px;
}
.as-row {
  display: flex;
  align-items: center;
  gap: 14px;
  flex-wrap: wrap;
}
.as-current {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
}
.as-viewing {
  font-size: 0.78rem;
  font-weight: 700;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.07em;
}
.as-name {
  font-family: var(--font-display);
  font-size: 1rem;
  font-weight: 800;
}
.as-field-wrap { flex: 1; min-width: 180px; }
.as-input {
  width: 100%;
  padding: 10px 14px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  border: 1.5px solid var(--border);
  border-radius: 5px;
  background: #FAFAF8;
  outline: none;
  min-height: 44px;
  box-sizing: border-box;
}
.as-input:focus { border-color: var(--rust); background: #FFFFFF; }
.as-results {
  list-style: none;
  margin: 6px 0 0;
  padding: 4px;
  background: #FFFFFF;
  border: 2px solid var(--black);
  border-radius: 5px;
  box-shadow: 3px 3px 0 var(--black);
  position: relative;
  z-index: 5;
}
.as-result {
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 11px 12px;
  border-radius: 3px;
  cursor: pointer;
  min-height: 48px;
  transition: background 0.12s;
}
.as-result + .as-result { border-top: 1px solid var(--surface); }
.as-result:hover,
.as-result:focus { background: var(--surface); outline: none; }
.as-result:focus-visible { outline: 2px solid var(--rust); outline-offset: -2px; }
.as-result-name { font-weight: 600; font-size: 0.95rem; }
.as-result-lga { font-size: 0.8rem; color: var(--muted); }

@media (max-width: 640px) {
  .content { padding: 32px 16px 48px; }
  .picker-wrap { padding: 18px 18px; }
  .as-row { gap: 10px; }
  .as-current { width: 100%; }
  .as-field-wrap { width: 100%; }
}
</style>
