<template>

  <!-- ─────────────────────────────────────────────────────
       Loading skeleton - mirrors the real layout so the
       page doesn't jump when data arrives.
       ───────────────────────────────────────────────────── -->
  <div v-if="store.loading" class="page">
    <nav class="navbar">
      <div class="skel skel-back"></div>
      <div class="skel skel-title"></div>
      <div class="skel skel-btn"></div>
    </nav>
    <main class="dashboard">
      <div class="skel skel-insight"></div>
      <div class="metrics-row">
        <div class="metric-card" v-for="i in 3" :key="i">
          <div class="skel skel-label"></div>
          <div class="skel skel-number"></div>
          <div class="skel skel-bar"></div>
          <div class="skel skel-sub"></div>
        </div>
      </div>
      <div class="skel skel-section-head"></div>
      <div class="services-row">
        <div class="service-card" v-for="i in 3" :key="i">
          <div class="skel skel-label"></div>
          <div class="skel skel-number-sm"></div>
          <div class="skel skel-bar"></div>
          <div class="skel skel-sub"></div>
        </div>
      </div>
    </main>
  </div>

  <!-- ─────────────────────────────────────────────────────
       API error state - show what went wrong and let the
       user try again without refreshing the whole page.
       ───────────────────────────────────────────────────── -->
  <div v-else-if="store.error" class="page">
    <nav class="navbar" aria-label="Page navigation">
      <!-- RouterLink is correct here - this is navigation, not an action -->
      <RouterLink to="/" class="back-btn" aria-label="Back to search">
        Back to search
      </RouterLink>
    </nav>
    <main class="dashboard centered-state">
      <p class="state-heading">Something went wrong</p>
      <p class="state-detail">{{ store.error }}</p>
      <button class="retry-btn" @click="store.fetchArea(route.params.sa2_code)">
        Try again
      </button>
    </main>
  </div>

  <!-- ─────────────────────────────────────────────────────
       Main dashboard - only shown when area data is loaded.
       Each section has a staggered fade-up animation.
       ───────────────────────────────────────────────────── -->
  <div v-else-if="area" class="page">

    <nav class="navbar" aria-label="Page navigation">
      <div class="nav-left">
        <!-- Logo links home - correct for both branding and navigation -->
        <RouterLink to="/" class="nav-logo-link" aria-label="SettleWell Victoria - back to home">
          <img
            src="/logo.jpeg"
            alt="SettleWell Victoria"
            width="120"
            height="36"
            fetchpriority="high"
            class="nav-logo-img"
          />
        </RouterLink>
        <div class="nav-divider" aria-hidden="true"></div>
        <!-- RouterLink for back navigation - correct semantics for a link -->
        <RouterLink to="/" class="back-btn" aria-label="Back to search">
          Back to search
        </RouterLink>
        <div class="nav-divider" aria-hidden="true"></div>
        <div class="nav-title">
          <span class="nav-area">{{ area.sa2_name }}</span>
          <span class="nav-lga">{{ area.lga_name }}</span>
        </div>
      </div>
      <!-- Compare is coming in iteration 2 - disabled with a tooltip so
           users understand it's on the way, not broken. -->
      <button
        class="compare-btn"
        disabled
        aria-disabled="true"
        title="Comparing areas is coming in the next update"
      >
        Compare areas
      </button>
    </nav>

    <main class="dashboard">

      <!-- Quick insight panel - one plain sentence from the API -->
      <div class="insight-panel anim-1" role="note" aria-label="Quick insight for this area">
        <p class="insight-text">{{ area.quick_insight }}</p>
      </div>

      <!-- Three headline metrics -->
      <div class="metrics-row anim-2" role="list" aria-label="Key statistics">

        <!-- Population 65+ -->
        <div class="metric-card" role="listitem">
          <p class="metric-label">Residents aged 65 and over</p>
          <p class="metric-number plain">
            <span v-if="area.population_65_plus != null">
              {{ displayedPop.toLocaleString() }}
            </span>
            <span v-else class="na-value">Not yet available</span>
          </p>
          <p class="metric-sub" v-if="area.population_65_plus != null">
            people in this area
          </p>
        </div>

        <!-- Rent affordability score -->
        <div class="metric-card" role="listitem">
          <p class="metric-label">Rent affordability</p>
          <p class="metric-number" :class="ratingClass(area.rent_affordability_label)">
            <span v-if="area.rent_affordability_score != null">
              {{ displayedRent }}<span class="metric-denom">/100</span>
            </span>
            <span v-else class="na-value">Not yet available</span>
          </p>
          <div
            v-if="area.rent_affordability_score != null"
            class="score-bar-wrap"
            aria-hidden="true"
          >
            <div class="score-bar-bg">
              <div
                class="score-bar-fill"
                :class="ratingClass(area.rent_affordability_label)"
                :style="{ '--fill-pct': area.rent_affordability_score + '%' }"
              ></div>
            </div>
          </div>
          <p class="metric-sub" :class="ratingClass(area.rent_affordability_label)">
            {{ area.rent_affordability_label || 'Data loading' }}
          </p>
        </div>

        <!-- Community connections score -->
        <div class="metric-card" role="listitem">
          <p class="metric-label">Community connections</p>
          <p class="metric-number" :class="ratingClass(area.community_score_label)">
            <span v-if="area.community_score != null">
              {{ displayedCommunity }}<span class="metric-denom">/100</span>
            </span>
            <span v-else class="na-value">Not yet available</span>
          </p>
          <div
            v-if="area.community_score != null"
            class="score-bar-wrap"
            aria-hidden="true"
          >
            <div class="score-bar-bg">
              <div
                class="score-bar-fill"
                :class="ratingClass(area.community_score_label)"
                :style="{ '--fill-pct': area.community_score + '%' }"
              ></div>
            </div>
          </div>
          <p class="metric-sub" :class="ratingClass(area.community_score_label)">
            {{ area.community_score_label || 'Data loading' }}
          </p>
        </div>

      </div>

      <!-- Healthcare services section -->
      <section class="content-section anim-3" aria-labelledby="healthcare-heading">
        <div class="section-head">
          <h2 id="healthcare-heading">Healthcare services</h2>
          <p class="section-sub">Access to medical care in this area</p>
        </div>

        <div class="services-row" role="list">

          <!-- GP clinics -->
          <div class="service-card" role="listitem">
            <p class="service-name">GP clinics</p>
            <p class="service-count">
              <span v-if="area.gp_count != null">{{ area.gp_count }}</span>
              <span v-else class="na-value">-</span>
            </p>
            <p class="service-unit">
              <span v-if="area.gp_count != null">clinics nearby</span>
              <span v-else class="na-text">Data loading</span>
            </p>
            <div class="service-bar-wrap" aria-hidden="true">
              <div class="service-bar-bg">
                <div
                  class="service-bar-fill"
                  :class="gpBarClass(area.gp_count)"
                  :style="gpBarStyle(area.gp_count)"
                ></div>
              </div>
            </div>
            <p class="service-status" :class="ratingClass(gpStatusLabel(area.gp_count))">
              <span class="status-dot" :class="ratingClass(gpStatusLabel(area.gp_count))"></span>
              {{ gpStatusLabel(area.gp_count) || 'Not yet available' }}
            </p>
          </div>

          <!-- Hospitals -->
          <div class="service-card" role="listitem">
            <p class="service-name">Hospitals</p>
            <p class="service-count">
              <span v-if="area.hospital_count != null">{{ area.hospital_count }}</span>
              <span v-else class="na-value">-</span>
            </p>
            <p class="service-unit">
              <span v-if="area.hospital_count != null">within reach</span>
              <span v-else class="na-text">Data loading</span>
            </p>
            <div class="service-bar-wrap" aria-hidden="true">
              <div class="service-bar-bg">
                <div
                  class="service-bar-fill"
                  :class="hospitalBarClass(area.hospital_count)"
                  :style="hospitalBarStyle(area.hospital_count)"
                ></div>
              </div>
            </div>
            <p class="service-status" :class="ratingClass(hospitalStatusLabel(area.hospital_count))">
              <span class="status-dot" :class="ratingClass(hospitalStatusLabel(area.hospital_count))"></span>
              {{ hospitalStatusLabel(area.hospital_count) || 'Not yet available' }}
            </p>
          </div>

          <!-- Pharmacies -->
          <div class="service-card" role="listitem">
            <p class="service-name">Pharmacies</p>
            <p class="service-count">
              <span v-if="area.pharmacy_count != null">{{ area.pharmacy_count }}</span>
              <span v-else class="na-value">-</span>
            </p>
            <p class="service-unit">
              <span v-if="area.pharmacy_count != null">locations</span>
              <span v-else class="na-text">Data loading</span>
            </p>
            <div class="service-bar-wrap" aria-hidden="true">
              <div class="service-bar-bg">
                <div
                  class="service-bar-fill"
                  :class="pharmacyBarClass(area.pharmacy_count)"
                  :style="pharmacyBarStyle(area.pharmacy_count)"
                ></div>
              </div>
            </div>
            <p class="service-status" :class="ratingClass(pharmacyStatusLabel(area.pharmacy_count))">
              <span class="status-dot" :class="ratingClass(pharmacyStatusLabel(area.pharmacy_count))"></span>
              {{ pharmacyStatusLabel(area.pharmacy_count) || 'Not yet available' }}
            </p>
          </div>

        </div>
      </section>

      <!-- Summary strip: rent + healthcare rating side by side -->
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

  <!-- ─────────────────────────────────────────────────────
       Area not found - cleaner than a blank screen.
       ───────────────────────────────────────────────────── -->
  <div v-else class="page">
    <nav class="navbar" aria-label="Page navigation">
      <RouterLink to="/" class="back-btn" aria-label="Back to search">
        Back to search
      </RouterLink>
    </nav>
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
import { computed, ref, onMounted, watch } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';

const store  = useAreaStore();
const route  = useRoute();
const router = useRouter();

// The area data - null until the API responds successfully.
const area = computed(() => store.currentArea);

// Displayed values for the count-up animation on the three metric cards.
// Separate from the raw store values so the animation doesn't block rendering.
const displayedPop       = ref(0);
const displayedRent      = ref(0);
const displayedCommunity = ref(0);

// Animates a ref from 0 to `target` over `duration` milliseconds.
// Uses an ease-out cubic curve so the number decelerates near the end,
// which feels more satisfying than a linear count.
function animateCount(targetRef, target, duration = 900) {
  if (target == null) {
    targetRef.value = 0;
    return;
  }
  const startTime = performance.now();

  function step(now) {
    const elapsed  = now - startTime;
    const progress = Math.min(elapsed / duration, 1);
    const eased    = 1 - Math.pow(1 - progress, 3);
    targetRef.value = Math.round(eased * target);
    if (progress < 1) requestAnimationFrame(step);
  }

  requestAnimationFrame(step);
}

// Start the count-up animations once data arrives.
// The 120ms delay lets the CSS fade-ins begin first.
watch(area, (newArea) => {
  if (!newArea) return;
  setTimeout(() => {
    animateCount(displayedPop,       newArea.population_65_plus,        1100);
    animateCount(displayedRent,      newArea.rent_affordability_score,   850);
    animateCount(displayedCommunity, newArea.community_score,            850);
  }, 120);
}, { immediate: true });

// Fetch area data when the component mounts.
onMounted(() => {
  store.fetchArea(route.params.sa2_code);
});

// Handle navigation between areas in case a user ever ends up clicking
// from one area to another without going back to home first.
watch(() => route.params.sa2_code, (newCode) => {
  if (newCode) store.fetchArea(newCode);
});

// ─── Status helpers ──────────────────────────────────────────────────────────

// Maps a rating label like "Good affordability" or "Limited support" to a
// CSS color class. The API sets these labels consistently so a keyword
// check is enough - no need to pass raw numbers around.
function ratingClass(label) {
  if (!label) return 'muted';
  const l = label.toLowerCase();
  if (l.includes('good'))                               return 'green';
  if (l.includes('moderate') || l.includes('some') || l.includes('fair')) return 'amber';
  if (l.includes('limited')  || l.includes('poor'))    return 'red';
  return 'muted';
}

// GP thresholds match the healthcareRating logic in the backend controller.
// If the thresholds ever change there, update them here too.
function gpStatusLabel(count) {
  if (count == null) return null;
  if (count >= 8) return 'Good access';
  if (count >= 4) return 'Limited access';
  return 'Poor access';
}

function gpBarClass(count)  { return ratingClass(gpStatusLabel(count)); }
function gpBarStyle(count)  {
  const pct = count != null ? Math.min((count / 15) * 100, 100) : 0;
  return { '--fill-pct': pct + '%' };
}

function hospitalStatusLabel(count) {
  if (count == null) return null;
  if (count >= 2) return 'Good access';
  if (count >= 1) return 'Fair access';
  return 'Limited access';
}

function hospitalBarClass(count) { return ratingClass(hospitalStatusLabel(count)); }
function hospitalBarStyle(count) {
  const pct = count != null ? Math.min((count / 5) * 100, 100) : 0;
  return { '--fill-pct': pct + '%' };
}

function pharmacyStatusLabel(count) {
  if (count == null) return null;
  if (count >= 6) return 'Good coverage';
  if (count >= 3) return 'Some coverage';
  return 'Limited coverage';
}

function pharmacyBarClass(count) { return ratingClass(pharmacyStatusLabel(count)); }
function pharmacyBarStyle(count) {
  const pct = count != null ? Math.min((count / 12) * 100, 100) : 0;
  return { '--fill-pct': pct + '%' };
}
</script>

<style scoped>
/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .anim-1, .anim-2, .anim-3, .anim-4 { animation: none; opacity: 1; }
  .score-bar-fill, .service-bar-fill  { animation: none; width: var(--fill-pct, 0%); }
  .metric-card, .service-card { transition: none; }
}

/* ── Design tokens - matches HomeView aesthetic ───────────────────────────── */
.page {
  --bg:      #FAFAF8;
  --surface: #F2EDE7;
  --black:   #181410;
  --rust:    #BE3B1C;
  --rust-dk: #98300F;
  --border:  #E0DAD4;
  --white:   #FFFFFF;

  /* Keep forest/forest-mid as aliases to black so any remaining references
     don't break - they'll just render in the new color */
  --forest:     #181410;
  --forest-mid: #BE3B1C;
  --card-bg:    #FFFFFF;

  /* Text scale */
  --text-primary:   #181410;
  --text-secondary: #4A4542;
  --text-muted:     #706B67;

  /* Traffic-light palette - stays the same, these are semantic */
  --green:    #256840;
  --green-bg: #E8F4EE;
  --amber:    #A05010;
  --amber-bg: #FBF0E4;
  --red:      #9B2323;
  --red-bg:   #FBEAEA;
  --muted:    #706B67;

  /* Font stack - matches home page */
  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;

  min-height: 100vh;
  background: var(--bg);
  font-family: var(--font-body);
  font-size: 18px;
  line-height: 1.6;
  color: var(--text-primary);
}

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: var(--white);
  border-bottom: 2px solid var(--black);
  padding: 0 32px;
  height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 10;
}

.nav-left {
  display: flex;
  align-items: center;
  gap: 20px;
  min-width: 0; /* prevents overflow on small screens */
}

/* Back link - works as <RouterLink> which renders as <a>.
   We use a link (not a button) because this is navigation,
   which means right-click "open in new tab" works correctly. */
.back-btn {
  background: none;
  border: none;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 500;
  color: var(--forest);
  cursor: pointer;
  padding: 0;
  min-height: 44px;
  display: inline-flex;
  align-items: center;
  white-space: nowrap;
  text-decoration: underline;
  text-underline-offset: 3px;
  text-decoration-color: transparent;
  /* Only animate specific properties, not `all` */
  transition: text-decoration-color 0.15s;
}

.back-btn:hover {
  text-decoration-color: var(--forest);
}

.back-btn:focus-visible {
  outline: 2px solid var(--forest);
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
  font-size: 0.8rem;
  color: var(--text-muted);
  white-space: nowrap;
}

/* Logo link in the navbar */
.nav-logo-link {
  display: flex;
  align-items: center;
  text-decoration: none;
  min-height: 44px;
  flex-shrink: 0;
}

.nav-logo-link:focus-visible {
  outline: 2px solid var(--forest);
  outline-offset: 3px;
  border-radius: 4px;
}

.nav-logo-img {
  height: 36px;
  width: auto;
  display: block;
  object-fit: contain;
}

/* Disabled until iteration 2 */
.compare-btn {
  background: var(--black);
  color: #fff;
  border: none;
  border-radius: 4px;
  padding: 10px 20px;
  font-family: var(--font-body);
  font-size: 0.9rem;
  font-weight: 600;
  cursor: not-allowed;
  opacity: 0.35;
  min-height: 44px;
  white-space: nowrap;
  letter-spacing: 0.02em;
}

/* ── Dashboard container ──────────────────────────────────────────────────── */
.dashboard {
  max-width: 960px;
  margin: 0 auto;
  padding: 40px 24px 64px;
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
  border-left: 4px solid var(--rust);
  background: var(--card-bg);
  border-radius: 0 6px 6px 0;
  padding: 22px 28px;
  margin-bottom: 32px;
  box-shadow: 0 1px 4px rgba(24,20,16,0.06);
}

.insight-text {
  font-family: var(--font-display);
  font-style: italic;
  font-size: 1.1rem;
  line-height: 1.7;
  color: var(--text-secondary);
  margin: 0;
}

/* ── Metric cards (3-column row) ─────────────────────────────────────────── */
.metrics-row {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 16px;
  margin-bottom: 40px;
}

.metric-card {
  background: var(--card-bg);
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 28px 24px 24px;
  box-shadow: 0 1px 4px rgba(24,20,16,0.05);
  border-top: 3px solid transparent;
  transition: border-top-color 0.2s, box-shadow 0.2s;
}

.metric-card:hover {
  border-top-color: var(--rust);
  box-shadow: 0 4px 14px rgba(24,20,16,0.09);
}

.metric-label {
  font-size: 0.82rem;
  font-weight: 500;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.06em;
  margin: 0 0 12px;
}

.metric-number {
  font-family: var(--font-display);
  font-size: 2.6rem;
  font-weight: 700;
  line-height: 1;
  margin: 0 0 10px;
}

.metric-number.plain  { color: var(--black); }
.metric-number.green  { color: var(--green); }
.metric-number.amber  { color: var(--amber); }
.metric-number.red    { color: var(--red); }
.metric-number.muted  { color: var(--text-muted); }

/* The "/100" denominator in a smaller, lighter weight */
.metric-denom {
  font-size: 1.1rem;
  font-weight: 400;
  color: var(--text-muted);
  margin-left: 2px;
}

/* Score bar - fills from 0 to the score over 1 second */
.score-bar-wrap {
  margin: 10px 0 8px;
}

.score-bar-bg {
  height: 6px;
  background: var(--border);
  border-radius: 3px;
  overflow: hidden;
}

@keyframes fillBar {
  from { width: 0; }
  to   { width: var(--fill-pct, 0%); }
}

.score-bar-fill {
  height: 100%;
  width: 0;
  border-radius: 3px;
  animation: fillBar 1s ease forwards 0.5s;
}

.score-bar-fill.green { background: var(--green); }
.score-bar-fill.amber { background: var(--amber); }
.score-bar-fill.red   { background: var(--red); }
.score-bar-fill.muted { background: var(--text-muted); }

.metric-sub {
  font-size: 0.85rem;
  font-weight: 500;
  margin: 0;
}

.metric-sub.green { color: var(--green); }
.metric-sub.amber { color: var(--amber); }
.metric-sub.red   { color: var(--red); }
.metric-sub.muted { color: var(--text-muted); }

/* ── Content section (healthcare) ────────────────────────────────────────── */
.content-section {
  margin-bottom: 40px;
}

.section-head {
  margin-bottom: 20px;
}

.section-head h2 {
  font-family: var(--font-display);
  font-size: 1.4rem;
  font-weight: 700;
  color: var(--text-primary);
  margin: 0 0 4px;
}

.section-sub {
  font-size: 0.9rem;
  color: var(--text-muted);
  margin: 0;
}

/* ── Service cards (GP / Hospital / Pharmacy) ────────────────────────────── */
.services-row {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 16px;
}

.service-card {
  background: var(--card-bg);
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 24px;
  box-shadow: 0 1px 4px rgba(0,0,0,0.05);
  transition: box-shadow 0.2s;
}

.service-card:hover {
  box-shadow: 0 4px 14px rgba(0,0,0,0.09);
}

.service-name {
  font-size: 0.82rem;
  font-weight: 500;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.06em;
  margin: 0 0 10px;
}

.service-count {
  font-family: var(--font-display);
  font-size: 2.2rem;
  font-weight: 700;
  color: var(--black);
  margin: 0 0 2px;
  line-height: 1;
}

.service-unit {
  font-size: 0.85rem;
  color: var(--text-muted);
  margin: 0 0 14px;
}

/* Service bar - same fill animation as metric bar */
.service-bar-wrap { margin-bottom: 14px; }

.service-bar-bg {
  height: 5px;
  background: var(--border);
  border-radius: 3px;
  overflow: hidden;
}

.service-bar-fill {
  height: 100%;
  width: 0;
  border-radius: 3px;
  animation: fillBar 1s ease forwards 0.6s;
}

.service-bar-fill.green { background: var(--green); }
.service-bar-fill.amber { background: var(--amber); }
.service-bar-fill.red   { background: var(--red); }
.service-bar-fill.muted { background: var(--text-muted); }

/* Status row: small filled dot + label text */
.service-status {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 0.85rem;
  font-weight: 500;
  margin: 0;
}

.service-status.green { color: var(--green); }
.service-status.amber { color: var(--amber); }
.service-status.red   { color: var(--red); }
.service-status.muted { color: var(--text-muted); }

/* The colored dot - CSS-only, no icon library needed */
.status-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  flex-shrink: 0;
}

.status-dot.green { background: var(--green); }
.status-dot.amber { background: var(--amber); }
.status-dot.red   { background: var(--red); }
.status-dot.muted { background: var(--text-muted); }

/* ── Summary strip ────────────────────────────────────────────────────────── */
.about-strip {
  background: var(--card-bg);
  border: 1px solid var(--border);
  border-radius: 6px;
  padding: 20px 28px;
  display: flex;
  align-items: center;
  gap: 24px;
  margin-bottom: 24px;
  box-shadow: 0 1px 4px rgba(0,0,0,0.05);
}

.about-stat {
  display: flex;
  flex-direction: column;
  gap: 3px;
}

.about-label {
  font-size: 0.8rem;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.06em;
  font-weight: 500;
}

.about-value {
  font-size: 1.1rem;
  font-weight: 600;
  color: var(--text-primary);
}

.about-value.green { color: var(--green); }
.about-value.amber { color: var(--amber); }
.about-value.red   { color: var(--red); }

.about-divider {
  width: 1px;
  height: 40px;
  background: var(--border);
  flex-shrink: 0;
}

/* ── Source attribution ───────────────────────────────────────────────────── */
.source-note {
  font-size: 0.78rem;
  color: var(--text-muted);
  text-align: center;
  margin: 0;
}

/* ── Null / missing data helpers ─────────────────────────────────────────── */
.na-value {
  font-family: var(--font-body);
  font-size: 1rem;
  font-weight: 400;
  color: var(--text-muted);
}

.na-text {
  color: var(--text-muted);
}

/* ── Loading skeleton ─────────────────────────────────────────────────────── */
@keyframes shimmer {
  from { background-position: -200% 0; }
  to   { background-position: 200% 0; }
}

.skel {
  background: linear-gradient(
    90deg,
    #E8E4E0 25%,
    #F0EDEA 50%,
    #E8E4E0 75%
  );
  background-size: 200% 100%;
  animation: shimmer 1.6s ease-in-out infinite;
  border-radius: 6px;
}

/* Sizes that match the real layout elements */
.skel-back    { width: 120px;  height: 22px; }
.skel-title   { width: 200px;  height: 32px; }
.skel-btn     { width: 120px;  height: 40px; border-radius: 8px; }
.skel-insight { height: 72px;  margin-bottom: 32px; border-radius: 10px; }
.skel-label   { width: 60%;    height: 14px; margin-bottom: 12px; }
.skel-number  { width: 50%;    height: 48px; margin-bottom: 10px; }
.skel-number-sm { width: 40%; height: 40px; margin-bottom: 8px; }
.skel-bar     { height: 6px;   margin-bottom: 10px; border-radius: 3px; }
.skel-sub     { width: 70%;    height: 14px; }
.skel-section-head { width: 200px; height: 28px; margin-bottom: 20px; }
.skel-card    { padding: 24px; }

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
  font-size: 1.6rem;
  font-weight: 700;
  color: var(--text-primary);
  margin: 0 0 12px;
}

.state-detail {
  font-size: 1rem;
  color: var(--text-secondary);
  max-width: 440px;
  margin: 0 0 28px;
  line-height: 1.6;
}

.retry-btn {
  background: var(--black);
  color: #fff;
  border: none;
  border-radius: 4px;
  padding: 14px 32px;
  font-family: var(--font-body);
  font-size: 1rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
  letter-spacing: 0.02em;
  transition: background 0.18s;
}

.retry-btn:hover {
  background: var(--rust);
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 720px) {
  .navbar { padding: 0 16px; }

  .nav-area { font-size: 1rem; }

  .dashboard { padding: 28px 16px 48px; }

  /* Stack metric and service cards on mobile */
  .metrics-row,
  .services-row {
    grid-template-columns: 1fr;
  }

  .about-strip { flex-direction: column; align-items: flex-start; gap: 16px; }
  .about-divider { display: none; }

  .metric-number { font-size: 2rem; }
}
</style>
