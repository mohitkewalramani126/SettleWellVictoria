<template>

  <!-- Loading skeleton -->
  <div v-if="store.loading" class="page">
    <nav class="navbar">
      <div class="skel skel-back"></div>
      <div class="skel skel-title"></div>
      <div class="skel skel-btn"></div>
    </nav>
    <main id="main-content" class="dashboard">
      <div class="skel skel-insight"></div>
      <div class="metrics-row">
        <div class="metric-card skel-card" v-for="i in 3" :key="i">
          <div class="skel skel-label"></div>
          <div class="skel skel-number"></div>
          <div class="skel skel-bar"></div>
          <div class="skel skel-sub"></div>
        </div>
      </div>
      <div class="skel skel-section-head"></div>
      <div class="services-row">
        <div class="service-card skel-card" v-for="i in 3" :key="i">
          <div class="skel skel-label"></div>
          <div class="skel skel-number-sm"></div>
          <div class="skel skel-bar"></div>
          <div class="skel skel-sub"></div>
        </div>
      </div>
    </main>
  </div>

  <!-- API error state -->
  <div v-else-if="store.error" class="page">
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
    <main class="dashboard centered-state">
      <p class="state-heading">We couldn't load this area</p>
      <p class="state-detail">
        The data server didn't respond. Refresh in a moment, or pick
        a different way in.
      </p>
      <p class="state-tech" v-if="store.error">{{ store.error }}</p>
      <div class="state-actions">
        <button class="retry-btn" @click="store.fetchArea(route.params.sa2_code)">Try again</button>
        <RouterLink :to="{ name: 'home' }" class="retry-btn secondary">Back to search</RouterLink>
        <RouterLink :to="{ name: 'map' }" class="retry-btn secondary">Open the map</RouterLink>
      </div>
    </main>
  </div>

  <!-- Main dashboard -->
  <div v-else-if="area" class="page">

    <AppNavbar
      aria-label="Page navigation"
      :features="features"
    >
      <template #left>
        <div class="nav-divider" aria-hidden="true"></div>
        <button
          type="button"
          class="back-btn"
          @click="goBack"
          aria-label="Back to previous page"
        >← Back</button>
        <div class="nav-divider nav-divider-title" aria-hidden="true"></div>
        <div class="nav-title">
          <span class="nav-area">{{ area.sa2_name }}</span>
          <span class="nav-lga">{{ area.lga_name }}</span>
        </div>
      </template>
    </AppNavbar>

    <!-- Area hero header -->
    <div class="area-hero anim-0">
      <div class="area-hero-inner">
        <div class="area-hero-left">
          <p class="area-breadcrumb">
            <span>Victoria</span>
            <span class="breadcrumb-sep" aria-hidden="true">/</span>
            <span>{{ area.lga_name }}</span>
          </p>
          <h1 class="area-name">{{ area.sa2_name }}</h1>
          <div class="area-tags" aria-label="Area details">
            <span class="area-tag">SA2 {{ area.sa2_code }}</span>
            <span class="area-tag" v-if="area.lga_name">{{ area.lga_name }}</span>
            <span class="area-tag region-tag">Victoria</span>
          </div>
        </div>
        <div class="area-hero-right">
          <ShortlistButton
            :sa2-code="area.sa2_code"
            :sa2-name="area.sa2_name"
          />
        </div>
      </div>
    </div>

    <!-- Sticky in-page quick-nav. Sits just below the global navbar
         once the user scrolls past the area hero. Four jumps cover
         the suburb dashboard's main concerns; the metrics row at the
         top of the dashboard doesn't get a tab because it's already
         the first thing the user sees. -->
    <nav class="dashboard-quicknav" aria-label="Jump to a section">
      <div class="quicknav-inner">
        <button type="button" class="quicknav-btn" @click="scrollToSection('healthcare')">Healthcare</button>
        <button type="button" class="quicknav-btn" @click="scrollToSection('safety')">Safety</button>
        <button type="button" class="quicknav-btn" @click="scrollToSection('rent')">Rent</button>
        <button type="button" class="quicknav-btn" @click="scrollToSection('compare')">Compare</button>
      </div>
    </nav>

    <main id="main-content" class="dashboard">

      <!-- Quick insight -->
      <div class="insight-panel anim-1" role="note" aria-label="Quick insight for this area">
        <span class="insight-quote" aria-hidden="true">"</span>
        <p class="insight-text">{{ area.quick_insight }}</p>
      </div>

      <!-- Three headline metrics -->
      <div class="metrics-row anim-2" role="list" aria-label="Key statistics">

        <MetricCard
          label="Residents aged 65+"
          :value="area.population_65_plus"
          sublabel="people in this area"
          color-class="plain"
          :show-bar="false"
          :show-denom="false"
          icon="👥"
        />

        <MetricCard
          label="Rent affordability"
          :value="area.rent_affordability_score"
          :sublabel="area.rent_affordability_label || 'Data not yet available'"
          :color-class="ratingClass(area.rent_affordability_label)"
          :show-bar="true"
          :show-denom="true"
          icon="🏠"
          info-text="How we score rent affordability: We take the median weekly rent in this area and divide it by the current single Age Pension rate (sourced from Services Australia). A score of 100 means rent is 25% or less of the pension, which is very manageable. A score of 0 means rent takes 85% or more, which is serious financial pressure. The Rent &amp; Budget tool on this site lets you adjust the income to match your own situation."
        />

        <MetricCard
          label="Community connections"
          :value="area.community_score"
          :sublabel="area.community_score_label || 'Data not yet available'"
          :color-class="ratingClass(area.community_score_label)"
          :show-bar="true"
          :show-denom="true"
          icon="🤝"
          info-text="How we score community connections: This score (0 to 100) combines four things: how many locals volunteer (25%), the share of people living alone (20%), how many community venues like libraries and sports clubs are nearby (35%), and access to public transport (20%). A score of 70 means this area ranks higher than 70 out of 100 Victorian areas for community life. Open the Community Life tab to see the full breakdown."
        />

      </div>

      <!-- Healthcare services -->
      <section id="healthcare" class="content-section anim-3" aria-labelledby="healthcare-heading">
        <div class="section-head">
          <span class="section-icon" aria-hidden="true">🏥</span>
          <div>
            <h2 id="healthcare-heading">Healthcare</h2>
            <p class="section-sub">Medical facilities within or close to this area</p>
          </div>
        </div>

        <div class="services-row" role="list">

          <ServiceCard
            name="GP clinics"
            :count="area.gp_count"
            unit="clinics nearby"
            :status-label="gpStatusLabel(area.gp_count)"
            :color-class="ratingClass(gpStatusLabel(area.gp_count))"
            :max="15"
            icon="👨‍⚕️"
          />

          <ServiceCard
            name="Hospitals"
            :count="area.hospital_count"
            unit="within reach"
            :status-label="hospitalStatusLabel(area.hospital_count)"
            :color-class="ratingClass(hospitalStatusLabel(area.hospital_count))"
            :max="5"
            icon="🏨"
          />

          <ServiceCard
            name="Pharmacies"
            :count="area.pharmacy_count"
            unit="locations"
            :status-label="pharmacyStatusLabel(area.pharmacy_count)"
            :color-class="ratingClass(pharmacyStatusLabel(area.pharmacy_count))"
            :max="12"
            icon="💊"
          />

        </div>
      </section>

      <!-- Safety section - Iter 3 Epic 3.2. Sits between Healthcare and
           the wider Stats strip; pulls LGA-grain crime stats + safety score
           from /api/safety with neutral language only (no traffic-light red,
           no "high crime" phrasing - AC3.2.5). -->
      <div id="safety">
        <SafetySection
          class="anim-3"
          :sa2-code="area.sa2_code"
          :police-count="area.facilities?.police_station ?? null"
        />
      </div>

      <!-- Stats strip -->
      <div id="rent" class="about-strip anim-4" role="complementary" aria-label="Area statistics">
        <div class="about-stat">
          <span class="about-icon" aria-hidden="true">💵</span>
          <span class="about-label">Median weekly rent</span>
          <span class="about-value">
            {{ area.median_weekly_rent != null ? '$' + area.median_weekly_rent + ' / week' : 'Not yet available' }}
          </span>
        </div>
        <div class="about-divider" aria-hidden="true"></div>
        <div class="about-stat">
          <span class="about-icon" aria-hidden="true">⚕️</span>
          <span class="about-label">Healthcare rating</span>
          <span class="about-value" :class="ratingClass(area.healthcare_rating)">
            {{ area.healthcare_rating || 'Not yet available' }}
          </span>
        </div>
        <div class="about-divider" aria-hidden="true"></div>
        <div class="about-stat">
          <span class="about-icon" aria-hidden="true">📍</span>
          <span class="about-label">Local government area</span>
          <span class="about-value">{{ area.lga_name || 'Not listed' }}</span>
        </div>
      </div>

      <!-- Compare CTA - links through to the isolation page where the
           side-by-side comparison tool lives. -->
      <RouterLink
        id="compare"
        :to="{ name: 'isolation', params: { sa2_code: area.sa2_code } }"
        class="compare-cta anim-4"
        aria-label="Compare this area with others"
      >
        <div class="compare-cta-text">
          <span class="compare-cta-label">Compare with another area</span>
          <span class="compare-cta-hint">
            See how {{ area.sa2_name }} stacks up on community connectedness,
            volunteering rates and transport against any other Victorian area.
          </span>
        </div>
        <span class="compare-cta-arrow" aria-hidden="true">→</span>
      </RouterLink>

      <!-- Context note - tells the user what the scores actually mean -->
      <div class="context-box anim-4">
        <p class="context-heading">How to read these scores</p>
        <p class="context-body">
          Scores run from 0 to 100 and compare this area against all other Victorian
          <GlossaryTerm term-key="sa2">SA2</GlossaryTerm> regions.
          A score of 70 means this area sits in the top 30% statewide for that measure.
          All figures come from
          <GlossaryTerm term-key="abs_census">ABS Census 2021</GlossaryTerm>,
          <GlossaryTerm term-key="aihw">AIHW 2024</GlossaryTerm>,
          <GlossaryTerm term-key="dffh">DFFH 2025</GlossaryTerm> and the
          <GlossaryTerm term-key="nhsd">National Health Services Directory</GlossaryTerm>.
        </p>
      </div>

      <p class="source-note">
        ABS Census 2021 · AIHW 2024 · GEN Aged Care · DFFH Sep 2025 · National Health Services Directory
      </p>

      <NextStepsRow
        :links="[
          { label: 'Compare this area', body: 'Add another suburb and see them side by side', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
          { label: 'Community life here', body: 'Connectedness, volunteering and places to gather', icon: '◇', accent: 'brown', to: { name: 'isolation', params: { sa2_code: area.sa2_code } } },
          { label: 'Healthcare access here', body: 'GP, hospital, pharmacy and aged care nearby', icon: '+', accent: 'green', to: { name: 'health-gap', params: { sa2_code: area.sa2_code } } },
        ]"
      />

    </main>
  </div>

  <!-- Area not found -->
  <div v-else class="page">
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
    <main class="dashboard centered-state">
      <p class="state-heading">We don't have data for that area</p>
      <p class="state-detail">
        That SA2 code didn't match anything in the dataset. It might be
        outside Victoria, or the link you followed might be out of date.
      </p>
      <div class="state-actions">
        <RouterLink :to="{ name: 'home' }" class="retry-btn">Search a suburb</RouterLink>
        <RouterLink :to="{ name: 'map' }" class="retry-btn secondary">Open the map</RouterLink>
      </div>
    </main>
  </div>

</template>

<script setup>
import { computed, onMounted, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';
import AppNavbar       from '../components/AppNavbar.vue';
import MetricCard      from '../components/MetricCard.vue';
import ServiceCard     from '../components/ServiceCard.vue';
import ShortlistButton from '../components/ShortlistButton.vue';
import SafetySection   from '../components/SafetySection.vue';
import NextStepsRow    from '../components/NextStepsRow.vue';
import GlossaryTerm    from '../components/GlossaryTerm.vue';
import { useFeatures } from '../composables/useFeatures';

const store  = useAreaStore();
const route  = useRoute();
const router = useRouter();

const area = computed(() => store.currentArea);

// Feature links keep the SA2 in their URL so a user clicking
// "Isolation" or "Health gap" lands pre-populated for this area.
const features = computed(() => useFeatures(route.params.sa2_code));

function goBack() {
  // Browser-back when there's history to return to; otherwise home.
  if (window.history.length > 1) router.back();
  else router.push('/');
}

// Quick-nav jump. Honours prefers-reduced-motion. Offsets the scroll
// by a few pixels so the section heading isn't tucked right under the
// sticky quick-nav bar after the jump lands.
const QUICKNAV_SCROLL_OFFSET = 132;
function scrollToSection(id) {
  const el = document.getElementById(id);
  if (!el) return;
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const top = el.getBoundingClientRect().top + window.scrollY - QUICKNAV_SCROLL_OFFSET;
  window.scrollTo({ top, behavior: reduceMotion ? 'auto' : 'smooth' });
}

onMounted(() => store.fetchArea(route.params.sa2_code));

watch(() => route.params.sa2_code, (newCode) => {
  if (newCode) store.fetchArea(newCode);
});

// Maps a rating label to a CSS color class.
function ratingClass(label) {
  if (!label) return 'muted';
  const l = label.toLowerCase();
  if (l.includes('good'))                                       return 'green';
  if (l.includes('moderate') || l.includes('some') || l.includes('fair')) return 'amber';
  if (l.includes('limited')  || l.includes('poor'))            return 'red';
  return 'muted';
}

function gpStatusLabel(count) {
  const n = count ?? 0;
  if (n >= 8) return 'Good access';
  if (n >= 4) return 'Limited access';
  return 'Poor access';
}

function hospitalStatusLabel(count) {
  const n = count ?? 0;
  if (n >= 2) return 'Good access';
  if (n >= 1) return 'Fair access';
  return 'Limited access';
}

function pharmacyStatusLabel(count) {
  const n = count ?? 0;
  if (n >= 6) return 'Good coverage';
  if (n >= 3) return 'Some coverage';
  return 'Limited coverage';
}
</script>

<style scoped>
/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .anim-0, .anim-1, .anim-2, .anim-3, .anim-4 { animation: none; opacity: 1; }
  .metric-card, .service-card { transition: none; }
}

/* ── Design tokens ────────────────────────────────────────────────────────── */
.page {
  --bg:      #FAFAF8;
  --surface: #F0EAE3;
  --black:   #181410;
  --rust:    #BE3B1C;
  --border:  #E0DAD4;
  --white:   #FFFFFF;

  --text-primary:   #181410;
  --text-secondary: #3A3330;
  --text-muted:     #4A4240;

  --green:    #256840;
  --green-bg: #E8F4EE;
  --amber:    #A05010;
  --amber-bg: #FBF0E4;
  --red:      #9B2323;
  --red-bg:   #FBEAEA;

  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;

  min-height: 100vh;
  background: var(--bg);
  font-family: var(--font-body);
  font-size: 19px;
  line-height: 1.65;
  color: var(--text-primary);
}

/* ── Navbar passthrough styles ────────────────────────────────────────────── */
.back-btn {
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  color: var(--black);
  background: transparent;
  border: 1px solid var(--text-muted, #706B67);
  border-radius: 4px;
  padding: 8px 14px;
  min-height: 44px;
  display: inline-flex;
  align-items: center;
  gap: 6px;
  white-space: nowrap;
  cursor: pointer;
  transition: border-color 0.15s, color 0.15s, background 0.15s;
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }
.back-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.nav-divider {
  width: 1px;
  height: 28px;
  background: var(--border);
  flex-shrink: 0;
}

.nav-title {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.nav-area {
  font-family: var(--font-display);
  font-size: 1.15rem;
  font-weight: 700;
  color: var(--text-primary);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.nav-lga {
  font-size: 0.85rem;
  font-weight: 500;
  color: var(--text-muted);
  white-space: nowrap;
}

.nav-actions {
  display: flex;
  gap: 6px;
  align-items: center;
  flex-wrap: nowrap;
}

.compare-btn {
  background: var(--black);
  color: #fff;
  border: none;
  border-radius: 4px;
  padding: 9px 16px;
  font-family: var(--font-body);
  font-size: 0.9rem;
  font-weight: 600;
  cursor: pointer;
  text-decoration: none;
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  white-space: nowrap;
  letter-spacing: 0.02em;
  transition: background 0.16s;
}
.compare-btn:hover { background: var(--rust); }
.compare-btn:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
}

.ghost-btn {
  background: transparent;
  color: var(--black);
  border: 1px solid var(--black);
  border-radius: 4px;
  padding: 9px 14px;
  font-family: var(--font-body);
  font-size: 0.9rem;
  font-weight: 600;
  cursor: pointer;
  text-decoration: none;
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  white-space: nowrap;
  letter-spacing: 0.02em;
  transition: background 0.16s, color 0.16s;
}
.ghost-btn:hover { background: var(--black); color: #fff; }
.ghost-btn:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
}

/* ── Area hero header ─────────────────────────────────────────────────────── */
.area-hero {
  background: var(--black);
  border-bottom: 3px solid var(--rust);
  padding: 0;
  overflow: hidden;
  position: relative;
}

.area-hero-inner {
  max-width: 980px;
  margin: 0 auto;
  padding: 36px 24px 32px;
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 24px;
}

.area-breadcrumb {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.78rem;
  font-weight: 600;
  color: rgba(255,255,255,0.4);
  text-transform: uppercase;
  letter-spacing: 0.1em;
  margin: 0 0 12px;
}

.breadcrumb-sep {
  color: rgba(255,255,255,0.2);
}

.area-name {
  font-family: var(--font-display);
  font-size: clamp(2rem, 5vw, 3.2rem);
  font-weight: 900;
  color: #FFFFFF;
  margin: 0 0 16px;
  letter-spacing: -0.025em;
  line-height: 1.08;
}

.area-tags {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.area-tag {
  font-size: 0.75rem;
  font-weight: 600;
  color: rgba(255,255,255,0.6);
  background: rgba(255,255,255,0.08);
  border: 1px solid rgba(255,255,255,0.14);
  border-radius: 3px;
  padding: 4px 10px;
  letter-spacing: 0.04em;
}

.region-tag {
  color: rgba(190,59,28,0.85);
  border-color: rgba(190,59,28,0.3);
  background: rgba(190,59,28,0.1);
}

/* Decorative target glyph - purely visual, no semantic meaning */
.area-hero-right {
  flex-shrink: 0;
}

.area-hero-glyph {
  font-size: clamp(4rem, 8vw, 7rem);
  color: rgba(255,255,255,0.04);
  line-height: 1;
  display: block;
  user-select: none;
  font-family: var(--font-display);
}

/* ── Dashboard quick-nav ──────────────────────────────────────────────────── */
.dashboard-quicknav {
  position: sticky;
  top: 72px;            /* sits under the global navbar */
  z-index: 90;          /* below the global navbar (z-100) */
  background: #FFFFFF;
  border-bottom: 1px solid var(--border);
  box-shadow: 0 4px 12px rgba(24,20,16,0.06);
}
.quicknav-inner {
  max-width: 980px;
  margin: 0 auto;
  padding: 10px 24px;
  display: flex;
  gap: 6px;
  overflow-x: auto;
  scrollbar-width: none;
}
.quicknav-inner::-webkit-scrollbar { display: none; }

.quicknav-btn {
  flex-shrink: 0;
  display: inline-flex;
  align-items: center;
  padding: 8px 16px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.9rem;
  font-weight: 700;
  letter-spacing: 0.02em;
  color: var(--black);
  background: var(--bg);
  border: 1.5px solid var(--border);
  border-radius: 999px;
  cursor: pointer;
  min-height: 36px;
  transition: background 0.14s, border-color 0.14s, color 0.14s;
}
.quicknav-btn:hover {
  background: var(--white);
  border-color: var(--rust);
  color: var(--rust);
}
.quicknav-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

@media (max-width: 640px) {
  .dashboard-quicknav { top: 64px; }     /* mobile navbar is shorter */
  .quicknav-inner     { padding: 8px 16px; gap: 4px; }
  .quicknav-btn       { padding: 7px 14px; font-size: 0.85rem; }
}

@media (prefers-reduced-motion: reduce) {
  .quicknav-btn { transition: none; }
}

/* Ensure deep links and quick-nav scrolls land below the sticky nav. */
:target,
#healthcare,
#safety,
#rent,
#compare {
  scroll-margin-top: 132px;
}

@media (max-width: 640px) {
  :target,
  #healthcare,
  #safety,
  #rent,
  #compare {
    scroll-margin-top: 116px;
  }
}

/* ── Dashboard container ──────────────────────────────────────────────────── */
.dashboard {
  max-width: 980px;
  margin: 0 auto;
  padding: 44px 24px 72px;
}

/* ── Animations ───────────────────────────────────────────────────────────── */
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(14px); }
  to   { opacity: 1; transform: translateY(0); }
}

.anim-0 { animation: fadeUp 0.4s ease forwards;        opacity: 0; }
.anim-1 { animation: fadeUp 0.5s ease 0.1s  forwards;  opacity: 0; }
.anim-2 { animation: fadeUp 0.5s ease 0.2s  forwards;  opacity: 0; }
.anim-3 { animation: fadeUp 0.5s ease 0.3s  forwards;  opacity: 0; }
.anim-4 { animation: fadeUp 0.5s ease 0.4s  forwards;  opacity: 0; }

/* ── Quick insight panel ──────────────────────────────────────────────────── */
.insight-panel {
  border-left: 5px solid var(--rust);
  background: var(--white);
  border-radius: 0 8px 8px 0;
  padding: 26px 32px;
  margin-bottom: 36px;
  box-shadow: 0 2px 8px rgba(24,20,16,0.07);
  position: relative;
  display: flex;
  align-items: flex-start;
  gap: 12px;
}

.insight-quote {
  font-family: var(--font-display);
  font-size: 3.5rem;
  font-weight: 900;
  color: var(--rust);
  line-height: 0.8;
  flex-shrink: 0;
  margin-top: 4px;
  opacity: 0.6;
}

.insight-text {
  font-family: var(--font-display);
  font-style: italic;
  font-size: 1.2rem;
  line-height: 1.7;
  color: var(--text-secondary);
  margin: 0;
}

/* ── Metric cards ─────────────────────────────────────────────────────────── */
.metrics-row {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 18px;
  margin-bottom: 44px;
}

/* ── Content section ──────────────────────────────────────────────────────── */
.content-section { margin-bottom: 44px; }

.section-head {
  display: flex;
  align-items: center;
  gap: 16px;
  margin-bottom: 20px;
  padding-bottom: 12px;
  border-bottom: 2px solid var(--black);
}

.section-icon {
  font-size: 1.6rem;
  line-height: 1;
  flex-shrink: 0;
}

.section-head h2 {
  font-family: var(--font-display);
  font-size: 1.5rem;
  font-weight: 900;
  color: var(--text-primary);
  margin: 0 0 2px;
}

.section-sub {
  font-size: 0.88rem;
  font-weight: 400;
  color: var(--text-muted);
  margin: 0;
  line-height: 1.4;
}

/* ── Service cards ────────────────────────────────────────────────────────── */
.services-row {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 18px;
}

/* ── Stats strip ──────────────────────────────────────────────────────────── */
.about-strip {
  background: var(--black);
  border-radius: 6px;
  padding: 28px 32px;
  display: flex;
  align-items: center;
  gap: 0;
  margin-bottom: 24px;
}

.about-stat {
  flex: 1;
  display: flex;
  flex-direction: column;
  gap: 4px;
  padding: 0 24px;
}

.about-stat:first-child { padding-left: 0; }
.about-stat:last-child  { padding-right: 0; }

.about-icon {
  font-size: 1.1rem;
  line-height: 1;
  margin-bottom: 2px;
  display: block;
}

.about-label {
  font-size: 0.75rem;
  font-weight: 600;
  color: rgba(255,255,255,0.38);
  text-transform: uppercase;
  letter-spacing: 0.09em;
}

.about-value {
  font-family: var(--font-display);
  font-size: 1.1rem;
  font-weight: 700;
  color: rgba(255,255,255,0.88);
}

.about-value.green { color: #6FCF8D; }
.about-value.amber { color: #F4B86A; }
.about-value.red   { color: #F08080; }

.about-divider {
  width: 1px;
  height: 52px;
  background: rgba(255,255,255,0.1);
  flex-shrink: 0;
}

/* ── Compare CTA ──────────────────────────────────────────────────────────── */
.compare-cta {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  background: var(--white);
  border: 1px solid var(--border);
  border-left: 4px solid var(--black);
  border-radius: 0 6px 6px 0;
  padding: 18px 22px;
  margin-bottom: 18px;
  text-decoration: none;
  color: inherit;
  transition: border-left-color 0.15s, background 0.15s;
}
.compare-cta:hover {
  border-left-color: var(--rust);
  background: #FAFAF8;
}
.compare-cta:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}
.compare-cta-text {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
}
.compare-cta-label {
  font-family: var(--font-display);
  font-size: 1rem;
  font-weight: 700;
  color: var(--text-primary);
}
.compare-cta-hint {
  font-size: 0.88rem;
  color: var(--text-muted);
  line-height: 1.45;
}
.compare-cta-arrow {
  font-size: 1.3rem;
  color: var(--text-muted);
  flex-shrink: 0;
  transition: transform 0.15s, color 0.15s;
}
.compare-cta:hover .compare-cta-arrow {
  color: var(--rust);
  transform: translateX(4px);
}

/* ── Context explanation box ──────────────────────────────────────────────── */
.context-box {
  background: #EEF5EA;
  border: 1px solid #C8DCC0;
  border-left: 4px solid #256840;
  border-radius: 0 6px 6px 0;
  padding: 18px 24px;
  margin-bottom: 24px;
}

.context-heading {
  font-size: 0.82rem;
  font-weight: 700;
  color: #1E4A29;
  text-transform: uppercase;
  letter-spacing: 0.07em;
  margin: 0 0 6px;
}

.context-body {
  font-size: 0.88rem;
  color: #2B5420;
  line-height: 1.7;
  margin: 0;
  font-weight: 400;
}

/* ── Source note ──────────────────────────────────────────────────────────── */
.source-note {
  font-size: 0.78rem;
  color: var(--text-muted);
  text-align: center;
  margin: 0;
  letter-spacing: 0.02em;
}

/* ── Loading skeleton ─────────────────────────────────────────────────────── */
@keyframes shimmer {
  from { background-position: -200% 0; }
  to   { background-position: 200% 0; }
}

.skel {
  background: linear-gradient(90deg, #E8E4E0 25%, #F0EDEA 50%, #E8E4E0 75%);
  background-size: 200% 100%;
  animation: shimmer 1.6s ease-in-out infinite;
  border-radius: 6px;
}

.skel-back        { width: 120px;  height: 22px; }
.skel-title       { width: 200px;  height: 32px; }
.skel-btn         { width: 120px;  height: 40px; border-radius: 8px; }
.skel-insight     { height: 80px;  margin-bottom: 36px; border-radius: 10px; }
.skel-label       { width: 60%;    height: 16px; margin-bottom: 14px; }
.skel-number      { width: 50%;    height: 52px; margin-bottom: 10px; }
.skel-number-sm   { width: 40%;    height: 44px; margin-bottom: 8px; }
.skel-bar         { height: 8px;   margin-bottom: 10px; border-radius: 4px; }
.skel-sub         { width: 70%;    height: 16px; }
.skel-section-head { width: 220px; height: 30px; margin-bottom: 20px; }
.skel-card        { padding: 24px; background: #fff; border: 1px solid #E0DAD4; border-radius: 6px; }

/* ── Error / not-found states ─────────────────────────────────────────────── */
.centered-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  min-height: 50vh;
  text-align: center;
}

.state-heading {
  font-family: var(--font-display);
  font-size: 1.7rem;
  font-weight: 900;
  color: var(--text-primary);
  margin: 0 0 14px;
}

.state-detail {
  font-size: 1.05rem;
  color: var(--text-secondary);
  max-width: 440px;
  margin: 0 0 32px;
  line-height: 1.65;
}

.retry-btn {
  background: var(--black);
  color: #fff;
  border: none;
  border-radius: 4px;
  padding: 14px 36px;
  font-family: var(--font-body);
  font-size: 1rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
  letter-spacing: 0.02em;
  transition: background 0.18s;
}

.retry-btn:hover { background: var(--rust); }
.retry-btn:focus-visible { outline: 3px solid var(--rust); outline-offset: 2px; }

/* Plain text-link variant for secondary actions in the same row. */
.retry-btn.secondary {
  background: transparent;
  color: var(--black);
  border: 1.5px solid var(--black);
  text-decoration: none;
  display: inline-flex;
  align-items: center;
  justify-content: center;
}
.retry-btn.secondary:hover {
  background: var(--surface);
  color: var(--rust);
  border-color: var(--rust);
}

.state-actions {
  display: flex;
  gap: 10px;
  flex-wrap: wrap;
  justify-content: center;
}

.state-tech {
  font-size: 0.78rem;
  color: var(--text-secondary);
  background: var(--surface);
  padding: 4px 10px;
  border-radius: 3px;
  margin: 0 0 16px;
  font-variant-numeric: tabular-nums;
  font-family: monospace, 'Source Sans 3';
  max-width: 440px;
}

/* ── Reduced motion extras ────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .anim-0 { animation: none; opacity: 1; }
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 960px) {
  /* Five action buttons get crowded under ~960px - hide nav title */
  .nav-title         { display: none; }
  .nav-divider-title { display: none; }
}

@media (max-width: 720px) {
  /* On mobile-ish widths, drop the action row entirely - back link only */
  .nav-actions       { display: none; }

  .area-hero-inner  { padding: 28px 16px 24px; }
  .area-hero-right  { display: none; }
  .area-name        { font-size: 2rem; }

  .dashboard { padding: 24px 16px 52px; }
  .metrics-row, .services-row { grid-template-columns: 1fr; }

  .about-strip { flex-direction: column; align-items: flex-start; gap: 0; padding: 20px; }
  .about-stat  { padding: 12px 0; border-bottom: 1px solid rgba(255,255,255,0.08); width: 100%; }
  .about-stat:last-child { border-bottom: none; }
  .about-divider { display: none; }

  .section-head { align-items: flex-start; }
  .section-icon { font-size: 1.3rem; }
  .insight-quote { display: none; }
}
</style>
