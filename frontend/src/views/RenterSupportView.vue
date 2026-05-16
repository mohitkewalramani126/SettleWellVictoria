<!--
  Epic 3.3 - Older Renter Support Finder
  Two modes:
    * Default (?pro=0): user fills four fields, sees programs they
      might qualify for plus a CRA estimate.
    * Professional view (?pro=1): every program for Victoria + a
      type filter, for community workers.
  Disclaimer sits at the top of the result list, never inside the
  API payload (AC3.3.5). Print stylesheet covers AC3.3.4.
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
        <h1>Find rent help</h1>
        <p class="lede">
          Government rent supplements, bond loans and tenancy support
          for older Victorians. Tell us about your situation and we'll
          surface the programs you might qualify for.
        </p>
      </header>

      <!-- Mode switch -->
      <fieldset class="mode-toggle" role="radiogroup" aria-label="View mode">
        <legend class="sr-only">View mode</legend>
        <button
          type="button"
          role="radio"
          :aria-checked="!proMode"
          :class="{ active: !proMode }"
          @click="setProMode(false)"
        >I'm checking for myself</button>
        <button
          type="button"
          role="radio"
          :aria-checked="proMode"
          :class="{ active: proMode }"
          @click="setProMode(true)"
        >I'm a community worker (see all programs)</button>
      </fieldset>

      <!-- ─────────────────────────────────────────────────────── -->
      <!-- Personal mode: form + filtered results                   -->
      <!-- ─────────────────────────────────────────────────────── -->
      <section v-if="!proMode" aria-labelledby="form-heading">
        <form class="form" @submit.prevent="submit">
          <h2 id="form-heading" class="sr-only">Your situation</h2>

          <!-- Income source -->
          <fieldset class="field-group">
            <legend>What's your main weekly income?</legend>
            <div class="radio-row">
              <label class="radio-tile">
                <input
                  type="radio"
                  v-model="incomeSource"
                  value="age_pension"
                />
                <span class="radio-title">Age Pension (single)</span>
                <span class="radio-sub">Defaults to ${{ PENSION_SINGLE_WEEKLY }} / week</span>
              </label>
              <label class="radio-tile">
                <input
                  type="radio"
                  v-model="incomeSource"
                  value="part_pension_super"
                />
                <span class="radio-title">Part pension + super</span>
                <span class="radio-sub">Enter your weekly amount below</span>
              </label>
              <label class="radio-tile">
                <input
                  type="radio"
                  v-model="incomeSource"
                  value="custom"
                />
                <span class="radio-title">Other</span>
                <span class="radio-sub">Enter your weekly amount below</span>
              </label>
            </div>
          </fieldset>

          <!-- Weekly income (when not Age Pension default) -->
          <div v-if="incomeSource !== 'age_pension'" class="field">
            <label for="rs-income">Weekly income (after tax)</label>
            <div class="input-wrap">
              <span class="input-prefix" aria-hidden="true">$</span>
              <input
                id="rs-income"
                v-model.number="weeklyIncome"
                type="number"
                min="0"
                max="5000"
                step="1"
                inputmode="decimal"
                required
              />
            </div>
          </div>

          <!-- Weekly rent -->
          <div class="field">
            <label for="rs-rent">Weekly rent you pay</label>
            <div class="input-wrap">
              <span class="input-prefix" aria-hidden="true">$</span>
              <input
                id="rs-rent"
                v-model.number="weeklyRent"
                type="number"
                min="0"
                max="2000"
                step="1"
                inputmode="decimal"
                required
              />
            </div>
          </div>

          <!-- Tenancy type -->
          <div class="field">
            <label for="rs-tenancy">Where do you live?</label>
            <select id="rs-tenancy" v-model="tenancyType" required>
              <option value="private_rental">Privately rented home or unit</option>
              <option value="community_housing">Community housing</option>
              <option value="rooming_house">Rooming house</option>
              <option value="other">Other / not sure</option>
            </select>
          </div>

          <!-- Area picker -->
          <div class="field">
            <label for="rs-area">Which town or suburb?</label>
            <input
              id="rs-area"
              v-model="areaQuery"
              type="search"
              placeholder="e.g. Ballarat, 3350"
              autocomplete="off"
              :aria-expanded="areaResults.length > 0 ? 'true' : 'false'"
              aria-controls="rs-area-results"
            />
            <p v-if="selectedAreaName" class="field-hint">
              Selected: <strong>{{ selectedAreaName }}</strong> (SA2 {{ sa2Code }})
              <button type="button" class="link-btn" @click="clearArea">Change</button>
            </p>
            <ul
              v-if="areaResults.length > 0 && !selectedAreaName"
              id="rs-area-results"
              class="picker-list"
              role="listbox"
            >
              <li
                v-for="r in areaResults"
                :key="r.sa2_code"
                class="picker-item"
                role="option"
                tabindex="0"
                @click="selectArea(r)"
                @keyup.enter="selectArea(r)"
              >
                <span>{{ r.sa2_name }}</span>
                <span v-if="r.lga_name" class="picker-lga">{{ r.lga_name }}</span>
              </li>
            </ul>
          </div>

          <!-- Optional extras -->
          <details class="extras">
            <summary>Optional: a couple more details for a closer match</summary>
            <div class="extras-grid">
              <div class="field">
                <label for="rs-age">Your age</label>
                <input
                  id="rs-age"
                  v-model.number="userAge"
                  type="number"
                  min="0"
                  max="130"
                  step="1"
                  inputmode="numeric"
                />
              </div>
              <div class="field">
                <label for="rs-household">Household</label>
                <select id="rs-household" v-model="householdType">
                  <option value="single">Single</option>
                  <option value="couple">Couple</option>
                </select>
              </div>
              <label class="checkbox">
                <input type="checkbox" v-model="isAboriginal" />
                <span>I identify as Aboriginal or Torres Strait Islander</span>
              </label>
            </div>
          </details>

          <button
            type="submit"
            class="btn-primary"
            :disabled="!canSubmit || loading"
          >{{ loading ? 'Checking…' : 'Find programs' }}</button>
        </form>

        <!-- Result -->
        <section v-if="result" class="result" aria-live="polite">
          <p class="disclaimer">
            <strong>Important:</strong> these are programs you may be
            eligible for. You'll need to confirm with each provider
            before applying. SettleWell doesn't process applications.
          </p>

          <div v-if="result.rent_to_income_pct != null" class="meta-strip">
            <p>
              Rent takes
              <strong>{{ result.rent_to_income_pct.toFixed(1) }}%</strong>
              of your weekly income.
              <span v-if="result.rental_stress_flag" class="stress-flag">
                That's above the 30% rental-stress threshold.
              </span>
            </p>
          </div>

          <div v-if="result.programs.length > 0" class="cards">
            <ProgramCard
              v-for="p in result.programs"
              :key="p.program_id"
              :program="p"
            />
          </div>

          <div v-else class="empty-result">
            <p class="empty-head">
              No programs matched the rules we have for your situation.
            </p>
            <p class="empty-body">
              The Housing for the Aged Action Group (HAAG) can help work
              through other options. They're free, independent, and
              specialise in older renters.
            </p>
            <div class="empty-actions">
              <a class="btn-primary" href="tel:1300765178">
                Call HAAG: 1300 765 178
              </a>
              <button
                type="button"
                class="btn-secondary"
                @click="setProMode(true)"
              >See every Victorian program</button>
            </div>
          </div>
        </section>

        <p v-if="error" class="error" role="alert">{{ error }}</p>
      </section>

      <!-- ─────────────────────────────────────────────────────── -->
      <!-- Professional mode: full program list                     -->
      <!-- ─────────────────────────────────────────────────────── -->
      <section v-else aria-labelledby="pro-heading">
        <h2 id="pro-heading" class="pro-heading">
          Every renter-support program we know about
        </h2>
        <p class="pro-sub">
          Filter by type. All Victorian and national programs are
          included; eligibility rules aren't applied here.
        </p>

        <fieldset class="chip-row" role="group" aria-label="Program type filter">
          <legend class="sr-only">Program type filter</legend>
          <button
            type="button"
            class="chip"
            :class="{ active: !typeFilter }"
            @click="typeFilter = ''"
          >All</button>
          <button
            v-for="t in PROGRAM_TYPES"
            :key="t.key"
            type="button"
            class="chip"
            :class="{ active: typeFilter === t.key }"
            @click="typeFilter = t.key"
          >{{ t.label }}</button>
        </fieldset>

        <p v-if="proLoading" class="muted">Loading programs…</p>
        <div v-else class="cards">
          <ProgramCard
            v-for="p in filteredPro"
            :key="p.program_id"
            :program="p"
          />
        </div>
      </section>

      <NextStepsRow
        :links="[
          { label: 'Compare areas by affordability', body: 'Find towns where the rent share is lowest', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
          { label: 'Open the budget calculator', body: 'See every Victorian area ranked by best fit', icon: '$', accent: 'amber', to: { name: 'affordability' } },
          { label: 'Search a specific town', body: 'Look up rent, healthcare and safety for an area', icon: '🔍', accent: 'blue', to: { name: 'home' } },
        ]"
      />
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import AppNavbar   from '../components/AppNavbar.vue';
import AppFooter   from '../components/AppFooter.vue';
import ProgramCard from '../components/ProgramCard.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import { useAreaStore } from '../stores/area';
import api from '../services/api';

// Default single-pensioner weekly rate (Services Australia, March 2025
// indexation). Used when income_source is 'age_pension' so the user
// doesn't have to type it in.
const PENSION_SINGLE_WEEKLY = 572.20;

const PROGRAM_TYPES = [
  { key: 'financial', label: 'Financial' },
  { key: 'housing',   label: 'Housing' },
  { key: 'social',    label: 'Support' },
  { key: 'legal',     label: 'Legal' },
];

const route  = useRoute();
const router = useRouter();
const store  = useAreaStore();

const proMode = computed(() => route.query.pro === '1');
function setProMode(on) {
  router.replace({ name: 'renter-support', query: on ? { pro: '1' } : {} });
}

function goBack() {
  if (window.history.length > 1) router.back();
  else router.push({ name: 'home' });
}

// ── Personal mode state ───────────────────────────────────────────────
const incomeSource  = ref('age_pension');
const weeklyIncome  = ref(null);   // only used when incomeSource !== age_pension
const weeklyRent    = ref(null);
const tenancyType   = ref('private_rental');
const sa2Code       = ref(store.lastViewedSa2 || '');
const selectedAreaName = ref('');
const userAge       = ref(null);
const isAboriginal  = ref(false);
const householdType = ref('single');

const result   = ref(null);
const loading  = ref(false);
const error    = ref(null);

// Pull a friendly name for the prefilled SA2 if the area store knows it.
if (sa2Code.value && store.currentArea?.sa2_code === sa2Code.value) {
  selectedAreaName.value = store.currentArea.sa2_name || '';
}

// Area picker - mirrors the pattern used elsewhere in the app.
const areaQuery   = ref('');
const areaResults = ref([]);
let areaTimer = null;

watch(areaQuery, (val) => {
  clearTimeout(areaTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2 || selectedAreaName.value) {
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

function selectArea(r) {
  sa2Code.value = r.sa2_code;
  selectedAreaName.value = r.sa2_name;
  areaResults.value = [];
  areaQuery.value = '';
}
function clearArea() {
  sa2Code.value = '';
  selectedAreaName.value = '';
}

const effectiveIncome = computed(() =>
  incomeSource.value === 'age_pension'
    ? PENSION_SINGLE_WEEKLY
    : (weeklyIncome.value || 0)
);

const canSubmit = computed(() =>
  effectiveIncome.value > 0
  && weeklyRent.value > 0
  && tenancyType.value
  && sa2Code.value
);

async function submit() {
  if (!canSubmit.value) return;
  loading.value = true;
  error.value = null;
  result.value = null;
  try {
    result.value = await api.postRenterEligibility({
      income_source:  incomeSource.value,
      weekly_income:  effectiveIncome.value,
      weekly_rent:    weeklyRent.value,
      tenancy_type:   tenancyType.value,
      sa2_code:       sa2Code.value,
      user_age:       userAge.value ?? undefined,
      is_aboriginal:  isAboriginal.value || undefined,
      household_type: householdType.value,
    });
  } catch (err) {
    error.value = err.message;
  } finally {
    loading.value = false;
  }
}

// ── Professional mode ─────────────────────────────────────────────────
const proPrograms = ref([]);
const proLoading  = ref(false);
const typeFilter  = ref('');

const filteredPro = computed(() => {
  if (!typeFilter.value) return proPrograms.value;
  return proPrograms.value.filter(p => p.program_type === typeFilter.value);
});

async function loadAllPrograms() {
  proLoading.value = true;
  try {
    const res = await api.listRenterPrograms({ region: 'victoria' });
    proPrograms.value = res.programs || [];
  } catch {
    proPrograms.value = [];
  } finally {
    proLoading.value = false;
  }
}

onMounted(() => {
  if (proMode.value) loadAllPrograms();
});
watch(proMode, (isPro) => {
  if (isPro && proPrograms.value.length === 0) loadAllPrograms();
});
</script>

<style scoped>
.page {
  --bg: #FAFAF8; --black: #181410; --rust: #BE3B1C; --muted: #706B67;
  --border: #E0DAD4; --surface: #F2EDE7;
  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;
  min-height: 100vh;
  background: var(--bg);
  color: var(--black);
  font-family: var(--font-body);
  display: flex;
  flex-direction: column;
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
  max-width: 880px;
  margin: 0 auto;
  padding: 40px 24px 64px;
  width: 100%;
  box-sizing: border-box;
}

.hero { margin-bottom: 24px; }
.hero-rule {
  display: block; width: 48px; height: 3px;
  background: var(--rust);
  margin-bottom: 18px;
  border-radius: 2px;
}
h1 {
  font-family: var(--font-display);
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 900;
  margin: 0 0 10px;
  letter-spacing: -0.02em;
}
.lede {
  font-size: 1.02rem;
  color: var(--muted);
  max-width: 60ch;
  line-height: 1.6;
  margin: 0;
}

/* Mode toggle */
.mode-toggle {
  display: inline-flex;
  border: 1px solid var(--black);
  border-radius: 4px;
  padding: 0;
  margin: 0 0 22px;
  background: #FFFFFF;
  overflow: hidden;
}
.mode-toggle button {
  background: transparent;
  border: none;
  padding: 10px 16px;
  font-family: var(--font-body);
  font-size: 0.92rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
  color: var(--black);
  border-right: 1px solid var(--black);
}
.mode-toggle button:last-child { border-right: none; }
.mode-toggle button.active {
  background: var(--black);
  color: #FFFFFF;
}
.mode-toggle button:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: -3px;
}

/* Form */
.form {
  display: flex;
  flex-direction: column;
  gap: 22px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 24px;
  margin-bottom: 28px;
}

.field-group {
  border: none;
  padding: 0;
  margin: 0;
}
.field-group legend {
  font-weight: 700;
  font-size: 0.98rem;
  margin-bottom: 12px;
  padding: 0;
}

.radio-row {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 10px;
}
.radio-tile {
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding: 14px 14px 12px 42px;
  border: 2px solid var(--border);
  border-radius: 4px;
  cursor: pointer;
  position: relative;
  background: #FFFFFF;
  transition: border-color 0.14s, background 0.14s;
}
.radio-tile input {
  position: absolute;
  left: 14px;
  top: 16px;
  width: 18px;
  height: 18px;
  accent-color: var(--rust);
}
.radio-tile:has(input:checked) {
  border-color: var(--rust);
  background: #FDF3F0;
}
.radio-tile:focus-within {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.radio-title { font-weight: 700; font-size: 0.95rem; }
.radio-sub   { font-size: 0.82rem; color: var(--muted); }

.field {
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.field label {
  font-weight: 700;
  font-size: 0.95rem;
}
.field input,
.field select {
  font-family: var(--font-body);
  font-size: 1rem;
  padding: 11px 14px;
  border: 2px solid var(--border);
  border-radius: 4px;
  min-height: 46px;
  background: #FFFFFF;
  color: var(--black);
}
.field input:focus,
.field select:focus {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
  border-color: var(--rust);
}
.input-wrap {
  position: relative;
  display: flex;
  align-items: center;
}
.input-prefix {
  position: absolute;
  left: 14px;
  color: var(--muted);
  font-weight: 600;
}
.input-wrap input { padding-left: 28px; flex: 1; }
.field-hint {
  margin: 0;
  font-size: 0.85rem;
  color: var(--muted);
}
.link-btn {
  background: none;
  border: none;
  color: var(--rust);
  font-weight: 600;
  cursor: pointer;
  text-decoration: underline;
  padding: 0 4px;
  font-size: 0.85rem;
}

.picker-list {
  list-style: none;
  margin: 6px 0 0;
  padding: 4px;
  border: 2px solid var(--black);
  border-radius: 4px;
  background: #FFFFFF;
  box-shadow: 3px 3px 0 var(--black);
}
.picker-item {
  display: flex;
  justify-content: space-between;
  gap: 10px;
  padding: 10px 12px;
  cursor: pointer;
  border-radius: 3px;
  min-height: 44px;
}
.picker-item:hover,
.picker-item:focus-visible {
  background: var(--surface);
  outline: none;
}
.picker-lga {
  color: var(--muted);
  font-size: 0.85rem;
}

.extras {
  background: var(--surface);
  border-radius: 4px;
  padding: 12px 16px;
}
.extras > summary {
  cursor: pointer;
  font-weight: 600;
  font-size: 0.95rem;
  min-height: 32px;
  padding: 6px 0;
}
.extras-grid {
  margin-top: 10px;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 14px;
}
.checkbox {
  grid-column: 1 / -1;
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.95rem;
  padding: 6px 0;
}
.checkbox input { width: 18px; height: 18px; accent-color: var(--rust); }

.btn-primary,
.btn-secondary {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-family: var(--font-body);
  font-weight: 700;
  font-size: 0.98rem;
  padding: 14px 22px;
  border-radius: 4px;
  min-height: 50px;
  cursor: pointer;
  text-decoration: none;
}
.btn-primary {
  background: var(--rust);
  color: #FFFFFF;
  border: 2px solid var(--rust);
}
.btn-primary:hover:not(:disabled) { background: #98300F; border-color: #98300F; }
.btn-primary:disabled {
  background: var(--border);
  border-color: var(--border);
  color: var(--muted);
  cursor: not-allowed;
}
.btn-secondary {
  background: #FFFFFF;
  color: var(--black);
  border: 2px solid var(--black);
}
.btn-secondary:hover { background: var(--surface); }
.btn-primary:focus-visible,
.btn-secondary:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

/* Result */
.result { display: flex; flex-direction: column; gap: 18px; }
.disclaimer {
  margin: 0;
  padding: 14px 18px;
  background: #FFFAEB;
  border-left: 4px solid #C49010;
  border-radius: 0 4px 4px 0;
  font-size: 0.95rem;
  line-height: 1.55;
}
.meta-strip {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 4px;
  padding: 12px 16px;
  font-size: 0.95rem;
}
.stress-flag {
  display: inline-block;
  margin-left: 6px;
  color: #98300F;
  font-weight: 700;
}
.cards {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.empty-result {
  background: #FFFFFF;
  border: 2px dashed var(--border);
  border-radius: 6px;
  padding: 22px;
  text-align: center;
}
.empty-head {
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.1rem;
  margin: 0 0 8px;
}
.empty-body {
  color: var(--muted);
  margin: 0 0 16px;
  line-height: 1.5;
}
.empty-actions {
  display: flex;
  gap: 10px;
  justify-content: center;
  flex-wrap: wrap;
}

.error {
  background: #FBEAEA;
  color: #98300F;
  padding: 12px 16px;
  border-radius: 4px;
  margin: 10px 0 0;
}

/* Professional mode */
.pro-heading {
  font-family: var(--font-display);
  font-weight: 800;
  font-size: 1.4rem;
  margin: 0 0 6px;
}
.pro-sub {
  color: var(--muted);
  margin: 0 0 18px;
}

.chip-row {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  border: none;
  padding: 0;
  margin: 0 0 20px;
}
.chip {
  background: #FFFFFF;
  border: 1.5px solid var(--border);
  border-radius: 999px;
  padding: 8px 14px;
  font-family: var(--font-body);
  font-size: 0.88rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 36px;
}
.chip:hover { border-color: var(--rust); color: var(--rust); }
.chip.active {
  background: var(--rust);
  color: #FFFFFF;
  border-color: var(--rust);
}
.chip:focus-visible { outline: 3px solid var(--rust); outline-offset: 2px; }

.muted { color: var(--muted); }

.sr-only {
  position: absolute;
  width: 1px; height: 1px;
  padding: 0; margin: -1px;
  overflow: hidden;
  clip: rect(0,0,0,0);
  border: 0;
}

/* Print: keep the result and disclaimer, drop the form chrome */
@media print {
  :deep(.navbar), :deep(.footer),
  .back-btn, .mode-toggle, .form, .error, .extras { display: none !important; }
  .page { background: #FFFFFF; }
  .content { padding: 0; max-width: none; }
  .cards { gap: 8px; }
}

@media (max-width: 540px) {
  .extras-grid { grid-template-columns: 1fr; }
  .mode-toggle { width: 100%; }
  .mode-toggle button { flex: 1; }
}
</style>
