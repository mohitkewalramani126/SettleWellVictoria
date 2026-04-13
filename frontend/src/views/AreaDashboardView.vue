<template>

  <!-- Loading skeleton -->
  <div v-if="store.loading" class="page">
    <nav class="navbar">
      <div class="skel skel-back"></div>
      <div class="skel skel-title"></div>
      <div class="skel skel-btn"></div>
    </nav>
    <main class="dashboard">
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
        <RouterLink to="/" class="back-btn" aria-label="Back to search">Back to search</RouterLink>
      </template>
    </AppNavbar>
    <main class="dashboard centered-state">
      <p class="state-heading">Something went wrong</p>
      <p class="state-detail">{{ store.error }}</p>
      <button class="retry-btn" @click="store.fetchArea(route.params.sa2_code)">Try again</button>
    </main>
  </div>

  <!-- Main dashboard -->
  <div v-else-if="area" class="page">

    <AppNavbar aria-label="Page navigation">
      <template #left>
        <div class="nav-divider" aria-hidden="true"></div>
        <RouterLink to="/" class="back-btn" aria-label="Back to search">Back to search</RouterLink>
        <div class="nav-divider" aria-hidden="true"></div>
        <div class="nav-title">
          <span class="nav-area">{{ area.sa2_name }}</span>
          <span class="nav-lga">{{ area.lga_name }}</span>
        </div>
      </template>
      <template #right>
        <button
          class="compare-btn"
          disabled
          aria-disabled="true"
          title="Comparing areas is coming in the next update"
        >
          Compare areas
        </button>
      </template>
    </AppNavbar>

    <main class="dashboard">

      <!-- Quick insight -->
      <div class="insight-panel anim-1" role="note" aria-label="Quick insight for this area">
        <span class="insight-quote" aria-hidden="true">"</span>
        <p class="insight-text">{{ area.quick_insight }}</p>
      </div>

      <!-- Three headline metrics -->
      <div class="metrics-row anim-2" role="list" aria-label="Key statistics">

        <MetricCard
          label="Residents aged 65 and over"
          :value="area.population_65_plus"
          sublabel="people in this area"
          color-class="plain"
          :show-bar="false"
          :show-denom="false"
        />

        <MetricCard
          label="Rent affordability"
          :value="area.rent_affordability_score"
          :sublabel="area.rent_affordability_label || 'Data loading'"
          :color-class="ratingClass(area.rent_affordability_label)"
          :show-bar="true"
          :show-denom="true"
        />

        <MetricCard
          label="Community connections"
          :value="area.community_score"
          :sublabel="area.community_score_label || 'Data loading'"
          :color-class="ratingClass(area.community_score_label)"
          :show-bar="true"
          :show-denom="true"
        />

      </div>

      <!-- Healthcare services -->
      <section class="content-section anim-3" aria-labelledby="healthcare-heading">
        <div class="section-head">
          <h2 id="healthcare-heading">Healthcare services</h2>
          <p class="section-sub">Access to medical care in this area</p>
        </div>

        <div class="services-row" role="list">

          <ServiceCard
            name="GP clinics"
            :count="area.gp_count"
            unit="clinics nearby"
            :status-label="gpStatusLabel(area.gp_count)"
            :color-class="ratingClass(gpStatusLabel(area.gp_count))"
            :max="15"
          />

          <ServiceCard
            name="Hospitals"
            :count="area.hospital_count"
            unit="within reach"
            :status-label="hospitalStatusLabel(area.hospital_count)"
            :color-class="ratingClass(hospitalStatusLabel(area.hospital_count))"
            :max="5"
          />

          <ServiceCard
            name="Pharmacies"
            :count="area.pharmacy_count"
            unit="locations"
            :status-label="pharmacyStatusLabel(area.pharmacy_count)"
            :color-class="ratingClass(pharmacyStatusLabel(area.pharmacy_count))"
            :max="12"
          />

        </div>
      </section>

      <!-- Summary strip -->
      <div class="about-strip anim-4" role="complementary" aria-label="Area summary">
        <div class="about-stat">
          <span class="about-label">Median weekly rent</span>
          <span class="about-value">
            {{ area.median_weekly_rent != null ? '$' + area.median_weekly_rent : 'Not yet available' }}
          </span>
        </div>
        <div class="about-divider" aria-hidden="true"></div>
        <div class="about-stat">
          <span class="about-label">Healthcare rating</span>
          <span class="about-value" :class="ratingClass(area.healthcare_rating)">
            {{ area.healthcare_rating || 'Not yet available' }}
          </span>
        </div>
      </div>

      <p class="source-note">
        Source: ABS Census 2021, AIHW 2024, GEN Aged Care Data, OpenStreetMap contributors
      </p>

    </main>
  </div>

  <!-- Area not found -->
  <div v-else class="page">
    <AppNavbar aria-label="Page navigation">
      <template #left>
        <RouterLink to="/" class="back-btn" aria-label="Back to search">Back to search</RouterLink>
      </template>
    </AppNavbar>
    <main class="dashboard centered-state">
      <p class="state-heading">Area not found</p>
      <p class="state-detail">
        We could not find data for this location. Try searching for a different suburb or postcode.
      </p>
      <button class="retry-btn" @click="router.push('/')">Search again</button>
    </main>
  </div>

</template>

<script setup>
import { computed, onMounted, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';
import AppNavbar    from '../components/AppNavbar.vue';
import MetricCard   from '../components/MetricCard.vue';
import ServiceCard  from '../components/ServiceCard.vue';

const store  = useAreaStore();
const route  = useRoute();
const router = useRouter();

const area = computed(() => store.currentArea);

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
  .anim-1, .anim-2, .anim-3, .anim-4 { animation: none; opacity: 1; }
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
  font-size: 1rem;
  font-weight: 600;
  color: var(--black);
  text-decoration: underline;
  text-underline-offset: 3px;
  text-decoration-color: transparent;
  transition: text-decoration-color 0.15s;
  min-height: 44px;
  display: inline-flex;
  align-items: center;
  white-space: nowrap;
}

.back-btn:hover { text-decoration-color: var(--black); }
.back-btn:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
  border-radius: 3px;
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

.compare-btn {
  background: var(--black);
  color: #fff;
  border: none;
  border-radius: 4px;
  padding: 10px 20px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  cursor: not-allowed;
  opacity: 0.35;
  min-height: 44px;
  white-space: nowrap;
  letter-spacing: 0.02em;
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

.anim-1 { animation: fadeUp 0.5s ease forwards;        opacity: 0; }
.anim-2 { animation: fadeUp 0.5s ease 0.12s forwards;  opacity: 0; }
.anim-3 { animation: fadeUp 0.5s ease 0.24s forwards;  opacity: 0; }
.anim-4 { animation: fadeUp 0.5s ease 0.36s forwards;  opacity: 0; }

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
  align-items: baseline;
  gap: 16px;
  margin-bottom: 20px;
  padding-bottom: 12px;
  border-bottom: 2px solid var(--black);
}

.section-head h2 {
  font-family: var(--font-display);
  font-size: 1.5rem;
  font-weight: 900;
  color: var(--text-primary);
  margin: 0;
}

.section-sub {
  font-size: 0.95rem;
  font-weight: 400;
  color: var(--text-muted);
  margin: 0;
}

/* ── Service cards ────────────────────────────────────────────────────────── */
.services-row {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 18px;
}

/* ── Summary strip ────────────────────────────────────────────────────────── */
.about-strip {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 8px;
  padding: 24px 32px;
  display: flex;
  align-items: center;
  gap: 32px;
  margin-bottom: 28px;
}

.about-stat {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.about-label {
  font-size: 0.85rem;
  font-weight: 600;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.07em;
}

.about-value {
  font-size: 1.2rem;
  font-weight: 700;
  color: var(--text-primary);
}

.about-value.green { color: var(--green); }
.about-value.amber { color: var(--amber); }
.about-value.red   { color: var(--red); }

.about-divider {
  width: 1px;
  height: 44px;
  background: var(--border);
  flex-shrink: 0;
}

/* ── Source note ──────────────────────────────────────────────────────────── */
.source-note {
  font-size: 0.82rem;
  color: var(--text-muted);
  text-align: center;
  margin: 0;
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

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 720px) {
  .dashboard { padding: 28px 16px 52px; }
  .metrics-row, .services-row { grid-template-columns: 1fr; }
  .about-strip { flex-direction: column; align-items: flex-start; gap: 16px; }
  .about-divider { display: none; }
  .section-head { flex-direction: column; gap: 4px; }
  .insight-quote { display: none; }
}
</style>
