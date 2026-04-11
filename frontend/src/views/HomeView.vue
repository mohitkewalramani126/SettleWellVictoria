<template>
  <div class="page">

    <!-- ─────────────────────────────────────────────────────────────────
         Navbar - logo is a RouterLink so clicking it from any page
         always returns to home. The anchor links scroll to sections
         below the fold for users who want more context before searching.
         ───────────────────────────────────────────────────────────────── -->
    <nav class="navbar" aria-label="Site navigation">
      <RouterLink to="/" class="nav-logo-link" aria-label="SettleWell Victoria - back to home">
        <img
          src="/logo.jpeg"
          alt="SettleWell Victoria"
          class="nav-logo-img"
          width="180"
          height="54"
          fetchpriority="high"
        />
      </RouterLink>
      <div class="nav-links">
        <a href="#how-it-works" class="nav-link">How it works</a>
        <a href="#about-data" class="nav-link">About the data</a>
      </div>
    </nav>

    <main role="main">

      <!-- ─────────────────────────────────────────────────────────────────
           Hero - two column split.
           Left: headline, subtext, search, quick towns.
           Right: sample data card that shows what the tool actually does.
           The asymmetry breaks the "AI homepage template" pattern.
           ───────────────────────────────────────────────────────────────── -->
      <section class="hero" aria-label="Find a Victorian area">

        <div class="hero-left">

          <!-- Kicker label -->
          <div class="hero-kicker anim-1">
            <span class="kicker-dot" aria-hidden="true"></span>
            Victorian regional area explorer
          </div>

          <!-- Main headline - large, serif, direct.
               "Moving?" is the question this tool answers. -->
          <h1 class="hero-h1 anim-2">
            Moving to regional<br />Victoria?
          </h1>

          <p class="hero-sub anim-3">
            Look up any Victorian town before you commit. Healthcare access,
            weekly rent, and how connected the community is - all in one place.
          </p>

          <!-- Search box -->
          <div
            class="search-wrap anim-4"
            role="search"
            aria-label="Search for a Victorian area"
          >
            <div class="search-field" :class="{ focused: inputFocused }">
              <label for="location-input" class="sr-only">
                Enter a suburb name or postcode
              </label>
              <input
                id="location-input"
                v-model="query"
                type="search"
                name="location"
                placeholder="Suburb or postcode…"
                autocomplete="off"
                autocorrect="off"
                autocapitalize="off"
                spellcheck="false"
                inputmode="text"
                aria-label="Enter a suburb name or postcode"
                aria-controls="search-results"
                :aria-expanded="store.searchResults.length > 0 ? 'true' : 'false'"
                style="touch-action: manipulation;"
                @focus="inputFocused = true"
                @blur="inputFocused = false"
                @keyup.enter="handleSearch"
                @keydown.arrow-down.prevent="focusResult(0)"
              />
              <button
                class="search-btn"
                :disabled="store.loading"
                aria-label="Search for this location"
                style="touch-action: manipulation;"
                @click="handleSearch"
              >
                <span v-if="!store.loading">Search</span>
                <span
                  v-else
                  class="dot-loader"
                  aria-live="polite"
                  aria-label="Searching"
                >
                  <span></span><span></span><span></span>
                </span>
              </button>
            </div>

            <p class="search-tip">
              Try "Ballarat", "Geelong North", or a 4-digit postcode
            </p>

            <!-- Results dropdown -->
            <ul
              v-if="store.searchResults.length > 0"
              id="search-results"
              class="results-list"
              role="listbox"
              aria-label="Matching areas"
            >
              <li
                v-for="(area, i) in store.searchResults"
                :key="area.sa2_code"
                :id="'result-' + i"
                class="result-item"
                role="option"
                tabindex="0"
                :aria-selected="false"
                style="touch-action: manipulation;"
                @click="goToArea(area.sa2_code)"
                @keyup.enter="goToArea(area.sa2_code)"
                @keydown.arrow-down.prevent="focusResult(i + 1)"
                @keydown.arrow-up.prevent="focusResult(i - 1)"
              >
                <div class="result-left">
                  <span class="result-name">{{ area.sa2_name }}</span>
                  <span class="result-lga" v-if="area.lga_name">{{ area.lga_name }}</span>
                </div>
                <span class="result-postcode" v-if="area.postcode">
                  {{ area.postcode }}
                </span>
              </li>
            </ul>

            <!-- Error / empty state -->
            <p v-if="store.error" class="search-msg error" role="alert">
              Could not reach the server. Check your connection and try again.
            </p>
            <p
              v-else-if="searched && !store.loading && store.searchResults.length === 0"
              class="search-msg empty"
              role="status"
            >
              No areas matched. Try a different suburb or postcode.
            </p>
          </div>

          <!-- Quick-start featured towns.
               Lets users who don't know exact names still get started fast. -->
          <div class="quick-start anim-5" aria-label="Browse popular regional areas">
            <span class="quick-label">Popular areas</span>
            <div class="towns-row">
              <button
                v-for="town in featuredTowns"
                :key="town.name"
                class="town-chip"
                :aria-label="'Explore ' + town.name"
                style="touch-action: manipulation;"
                @click="quickSearch(town.name)"
              >
                {{ town.name }}
                <span class="town-region">{{ town.region }}</span>
              </button>
            </div>
          </div>

        </div>

        <!-- Right column: preview card.
             Showing a sample result answers the question "what will I see?"
             before a user decides whether to search. -->
        <aside class="hero-right anim-2" aria-label="Example area data preview">
          <div class="preview-card">

            <div class="preview-header">
              <span class="preview-badge">Example result</span>
              <h2 class="preview-name">Ballarat Central</h2>
              <p class="preview-lga">City of Ballarat</p>
            </div>

            <div class="preview-body">

              <!-- Rent affordability -->
              <div class="preview-metric">
                <div class="pm-top">
                  <span class="pm-label">Rent affordability</span>
                  <span class="pm-value green">72 / 100</span>
                </div>
                <div class="pm-bar-bg" aria-hidden="true">
                  <div class="pm-bar-fill green" style="--w: 72%"></div>
                </div>
                <span class="pm-verdict green-text">Good affordability</span>
              </div>

              <!-- Community score -->
              <div class="preview-metric">
                <div class="pm-top">
                  <span class="pm-label">Community connections</span>
                  <span class="pm-value amber">58 / 100</span>
                </div>
                <div class="pm-bar-bg" aria-hidden="true">
                  <div class="pm-bar-fill amber" style="--w: 58%"></div>
                </div>
                <span class="pm-verdict amber-text">Some support</span>
              </div>

              <!-- Healthcare row -->
              <div class="preview-services">
                <div class="ps-item">
                  <span class="ps-count">8</span>
                  <span class="ps-label">GP clinics</span>
                </div>
                <div class="ps-item">
                  <span class="ps-count">2</span>
                  <span class="ps-label">Hospitals</span>
                </div>
                <div class="ps-item">
                  <span class="ps-count">$320</span>
                  <span class="ps-label">Weekly rent</span>
                </div>
              </div>

              <!-- Insight line -->
              <p class="preview-insight">
                "Rent is affordable on the pension and GP access is strong."
              </p>
            </div>

            <p class="preview-cta">Search any Victorian town to see its real data</p>
          </div>
        </aside>

      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           Stats strip - gives the scope of the dataset at a glance.
           Appears between hero and "how it works" section.
           ───────────────────────────────────────────────────────────────── -->
      <div class="stats-strip" aria-label="Dataset coverage">
        <div class="stat-item" v-for="stat in coverageStats" :key="stat.number">
          <span class="stat-number">{{ stat.number }}</span>
          <span class="stat-desc">{{ stat.desc }}</span>
        </div>
      </div>

      <!-- ─────────────────────────────────────────────────────────────────
           How it works - three numbered steps.
           Anchored from the navbar so users can jump here directly.
           ───────────────────────────────────────────────────────────────── -->
      <section id="how-it-works" class="steps-section" aria-labelledby="steps-h2">
        <div class="section-inner">
          <h2 id="steps-h2" class="section-h2">How it works</h2>
          <p class="section-sub">Three steps. No account needed.</p>
          <div class="steps-grid">
            <div class="step" v-for="step in steps" :key="step.num">
              <span class="step-num" aria-hidden="true">{{ step.num }}</span>
              <h3>{{ step.title }}</h3>
              <p>{{ step.body }}</p>
            </div>
          </div>
        </div>
      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           What you can check - a more visual breakdown of the four
           data categories. Each one is left-aligned with a large label.
           ───────────────────────────────────────────────────────────────── -->
      <section class="categories-section" aria-labelledby="cat-h2">
        <div class="section-inner">
          <h2 id="cat-h2" class="section-h2">What you can check</h2>
          <p class="section-sub">Real data. Practical questions.</p>
          <div class="cat-grid">
            <div class="cat-card" v-for="cat in categories" :key="cat.title">
              <p class="cat-title">{{ cat.title }}</p>
              <p class="cat-body">{{ cat.body }}</p>
              <ul class="cat-list" aria-label="Examples">
                <li v-for="item in cat.items" :key="item">{{ item }}</li>
              </ul>
            </div>
          </div>
        </div>
      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           About the data - where the numbers come from.
           Trust is especially important for an older audience making
           a major housing decision.
           ───────────────────────────────────────────────────────────────── -->
      <section id="about-data" class="about-section" aria-labelledby="about-h2">
        <div class="section-inner">
          <h2 id="about-h2" class="section-h2">About the data</h2>
          <p class="section-sub">All figures come from publicly available government datasets.</p>
          <div class="sources-grid">
            <div class="source-card" v-for="src in dataSources" :key="src.name">
              <p class="src-name">{{ src.name }}</p>
              <p class="src-desc">{{ src.desc }}</p>
            </div>
          </div>
        </div>
      </section>

    </main>

    <!-- Footer with logo and attribution -->
    <footer class="footer" role="contentinfo">
      <div class="footer-inner">
        <RouterLink to="/" class="footer-logo-link" aria-label="SettleWell Victoria - back to top">
          <img
            src="/logo.jpeg"
            alt="SettleWell Victoria"
            class="footer-logo-img"
            width="160"
            height="48"
            loading="lazy"
          />
        </RouterLink>
        <p class="footer-copy">
          Built for Victorians planning their next move.
          Data from ABS 2021, AIHW 2024, Crime Statistics Agency Victoria, and OpenStreetMap.
        </p>
      </div>
    </footer>

  </div>
</template>

<script setup>
import { ref } from 'vue';
import { RouterLink, useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';

const store       = useAreaStore();
const router      = useRouter();
const query       = ref('');
const searched    = ref(false);
const inputFocused = ref(false);

// Featured towns with their region label shown in the chip.
// The region gives older users geographic context without needing a map.
const featuredTowns = [
  { name: 'Ballarat',    region: 'Central' },
  { name: 'Bendigo',     region: 'Central' },
  { name: 'Geelong',     region: 'South West' },
  { name: 'Shepparton', region: 'Hume' },
  { name: 'Wangaratta', region: 'Hume' },
  { name: 'Warrnambool', region: 'South West' },
  { name: 'Mildura',    region: 'Loddon Mallee' },
  { name: 'Wodonga',    region: 'Hume' },
];

// Stats strip - scope of the dataset
const coverageStats = [
  { number: '525+',  desc: 'Victorian SA2 regions covered' },
  { number: '6',     desc: 'data categories per area' },
  { number: '2021',  desc: 'ABS Census - most recent' },
  { number: 'Free',  desc: 'no account or sign-up' },
];

const steps = [
  {
    num: '01',
    title: 'Search for a town',
    body: 'Type a Victorian suburb name or 4-digit postcode. Results show immediately.',
  },
  {
    num: '02',
    title: 'Select your area',
    body: 'Pick the closest match. Each result maps to a Statistical Area Level 2 (SA2) region.',
  },
  {
    num: '03',
    title: 'Read the data',
    body: 'Healthcare access, rent affordability, community activity, and safety - all in one view.',
  },
];

const categories = [
  {
    title: 'Healthcare',
    body: 'How many GPs, hospitals, and pharmacies are nearby.',
    items: ['GP clinics within the SA2', 'Hospital count', 'Pharmacy access', 'Aged care availability'],
  },
  {
    title: 'Affordability',
    body: 'How far the Age Pension stretches in each town.',
    items: ['Median weekly rent', 'Rent-to-pension ratio', 'Rental stress rate', 'Vacancy rate'],
  },
  {
    title: 'Community',
    body: 'Signals of an active, connected local community.',
    items: ['Volunteering rate', 'Lone-person households', 'Libraries and community centres', 'Transport frequency'],
  },
  {
    title: 'Safety',
    body: 'Recorded crime rates compared to the Melbourne average.',
    items: ['Total offences per 100,000', 'Family violence rate', 'Top offence categories', 'Melbourne comparison'],
  },
];

const dataSources = [
  { name: 'ABS Census 2021',        desc: 'Population, income, household composition, and health condition data at SA2 level.' },
  { name: 'SEIFA 2021',             desc: 'Socio-economic advantage and disadvantage scores by area.' },
  { name: 'AIHW 2024',             desc: 'Aged care places, home care packages, and health service data.' },
  { name: 'GEN Aged Care',          desc: 'Residential care places and home care packages at LGA level.' },
  { name: 'Crime Statistics Agency', desc: 'Recorded offence rates and family violence data for Victorian LGAs.' },
  { name: 'OpenStreetMap',          desc: 'GP clinics, hospitals, pharmacies, and community facilities.' },
];

// Search handler. Navigates directly if only one result comes back.
async function handleSearch() {
  const q = query.value.trim();
  if (q.length < 2) return;
  searched.value = true;
  await store.search(q);
  if (store.searchResults.length === 1) {
    goToArea(store.searchResults[0].sa2_code);
  }
}

// Quick-start chip - pre-fills and runs the search in one click.
function quickSearch(townName) {
  query.value = townName;
  handleSearch();
}

function goToArea(sa2Code) {
  router.push(`/area/${sa2Code}`);
}

// Arrow-key navigation through the dropdown results list.
function focusResult(index) {
  const items = document.querySelectorAll('#search-results .result-item');
  if (items[index]) items[index].focus();
}
</script>

<style scoped>
/* ── Design tokens ────────────────────────────────────────────────────────── */
.page {
  --cream:        #F6F1E9;
  --cream-mid:    #EEE8DC;
  --cream-dark:   #E5DDD1;
  --forest:       #1B3C30;
  --forest-mid:   #27564A;
  --forest-light: #EAF2EE;
  --forest-faint: rgba(27,60,48,0.07);
  --gold:         #C4973A;
  --gold-bg:      #FDF6E8;
  --text-hd:      #111810;
  --text-body:    #3D3A35;
  --text-muted:   #8A8580;
  --white:        #FFFFFF;
  --border:       #DDD6CB;
  --green:        #2A7348;
  --green-bg:     #E8F4EE;
  --amber:        #B5601A;
  --amber-bg:     #FBF0E4;
  --card-shadow:  0 2px 16px rgba(27,60,48,0.08);

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  font-family: 'DM Sans', sans-serif;
  font-size: 18px;
  color: var(--text-body);

  /*
    Fine dot grid over cream - gives the page depth and a cartographic/
    data feel without any image files. Very subtle at 0.15 opacity.
  */
  background-color: var(--cream);
  background-image: radial-gradient(
    circle at 1px 1px,
    rgba(27,60,48,0.15) 1px,
    transparent 0
  );
  background-size: 24px 24px;
}

/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .anim-1, .anim-2, .anim-3, .anim-4, .anim-5 { animation: none !important; opacity: 1 !important; }
  .pm-bar-fill   { animation: none !important; width: var(--w, 0%) !important; }
  .dot-loader span { animation: none !important; opacity: 1 !important; }
}

/* ── Animations ───────────────────────────────────────────────────────────── */
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(22px); }
  to   { opacity: 1; transform: translateY(0);    }
}

@keyframes slideDown {
  from { opacity: 0; transform: translateY(-8px); }
  to   { opacity: 1; transform: translateY(0);    }
}

.anim-1 { animation: fadeUp 0.55s ease forwards;        opacity: 0; }
.anim-2 { animation: fadeUp 0.55s ease 0.1s forwards;   opacity: 0; }
.anim-3 { animation: fadeUp 0.55s ease 0.2s forwards;   opacity: 0; }
.anim-4 { animation: fadeUp 0.55s ease 0.3s forwards;   opacity: 0; }
.anim-5 { animation: fadeUp 0.55s ease 0.42s forwards;  opacity: 0; }

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: rgba(255,255,255,0.96);
  backdrop-filter: blur(12px);
  -webkit-backdrop-filter: blur(12px);
  border-bottom: 1px solid var(--border);
  padding: 0 48px;
  height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 200;
}

/* Logo as a link - full clickable area, not just the image */
.nav-logo-link {
  display: flex;
  align-items: center;
  text-decoration: none;
  min-height: 44px;
  min-width: 44px;
}

.nav-logo-link:focus-visible {
  outline: 2px solid var(--forest);
  outline-offset: 4px;
  border-radius: 6px;
}

/* Logo image - tall enough to read, not so big it crowds the navbar */
.nav-logo-img {
  height: 52px;
  width: auto;
  display: block;
  object-fit: contain;
}

.nav-links {
  display: flex;
  gap: 36px;
  align-items: center;
}

.nav-link {
  font-size: 0.92rem;
  font-weight: 400;
  color: var(--text-body);
  text-decoration: none;
  min-height: 44px;
  display: flex;
  align-items: center;
  position: relative;
  transition: color 0.15s;
}

.nav-link::after {
  content: '';
  position: absolute;
  bottom: 12px;
  left: 0;
  width: 0;
  height: 1.5px;
  background: var(--forest);
  transition: width 0.2s ease;
}

.nav-link:hover        { color: var(--forest); }
.nav-link:hover::after { width: 100%; }

.nav-link:focus-visible {
  outline: 2px solid var(--forest);
  outline-offset: 4px;
  border-radius: 3px;
}

/* ── Hero ─────────────────────────────────────────────────────────────────── */
.hero {
  display: grid;
  grid-template-columns: 1fr 400px;
  gap: 56px;
  align-items: start;
  max-width: 1200px;
  margin: 0 auto;
  padding: 80px 48px 88px;
  width: 100%;
}

/* Kicker: small label above the headline */
.hero-kicker {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--forest);
  text-transform: uppercase;
  letter-spacing: 0.1em;
  background: var(--forest-light);
  border: 1px solid rgba(27,60,48,0.18);
  padding: 6px 14px 6px 10px;
  border-radius: 100px;
  margin-bottom: 24px;
}

.kicker-dot {
  width: 7px;
  height: 7px;
  background: var(--forest);
  border-radius: 50%;
  flex-shrink: 0;
}

/* Large headline - this is what the user will remember */
.hero-h1 {
  font-family: 'Playfair Display', serif;
  font-size: clamp(3rem, 6vw, 5rem);
  font-weight: 800;
  line-height: 1.08;
  color: var(--forest);
  margin: 0 0 24px;
  letter-spacing: -0.03em;
  text-wrap: balance;
}

.hero-sub {
  font-size: 1.1rem;
  font-weight: 300;
  color: var(--text-body);
  line-height: 1.75;
  margin: 0 0 40px;
  max-width: 480px;
}

/* ── Search ───────────────────────────────────────────────────────────────── */
.search-wrap {
  margin-bottom: 32px;
  position: relative;
}

/* Single-row input + button on a white pill */
.search-field {
  display: flex;
  align-items: center;
  background: var(--white);
  border: 2px solid var(--border);
  border-radius: 16px;
  padding: 7px 7px 7px 22px;
  box-shadow: var(--card-shadow);
  gap: 8px;
  /* Only animate specific props - never transition: all */
  transition: border-color 0.2s, box-shadow 0.2s;
}

.search-field.focused,
.search-field:focus-within {
  border-color: var(--forest);
  box-shadow: 0 4px 24px rgba(27,60,48,0.14);
}

.search-field input {
  flex: 1;
  min-width: 0; /* prevents flex child overflow */
  border: none;
  outline: none;
  font-family: 'DM Sans', sans-serif;
  font-size: 1.05rem;
  font-weight: 400;
  color: var(--text-hd);
  background: transparent;
  min-height: 48px;
}

.search-field input::placeholder { color: var(--text-muted); }
.search-field input:focus         { outline: none; } /* parent shows focus ring */

.search-btn {
  background: var(--forest);
  color: var(--white);
  border: none;
  border-radius: 12px;
  padding: 14px 32px;
  font-family: 'DM Sans', sans-serif;
  font-size: 1rem;
  font-weight: 500;
  cursor: pointer;
  min-height: 48px;
  min-width: 112px;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
  transition: background 0.18s, opacity 0.18s;
}

.search-btn:hover:not(:disabled) { background: var(--forest-mid); }
.search-btn:disabled              { opacity: 0.55; cursor: not-allowed; }

.search-btn:focus-visible {
  outline: 2px solid var(--forest);
  outline-offset: 3px;
}

/* Animated loading dots inside the button */
.dot-loader {
  display: flex;
  align-items: center;
  gap: 4px;
}

.dot-loader span {
  width: 5px;
  height: 5px;
  background: white;
  border-radius: 50%;
  animation: dotPulse 1.1s ease-in-out infinite;
}

.dot-loader span:nth-child(2) { animation-delay: 0.18s; }
.dot-loader span:nth-child(3) { animation-delay: 0.36s; }

@keyframes dotPulse {
  0%, 80%, 100% { opacity: 0.3; transform: scale(0.8); }
  40%           { opacity: 1;   transform: scale(1);   }
}

.search-tip {
  font-size: 0.82rem;
  color: var(--text-muted);
  margin: 10px 0 0;
  font-weight: 300;
}

/* Results dropdown */
.results-list {
  list-style: none;
  padding: 6px;
  margin: 10px 0 0;
  background: var(--white);
  border: 1.5px solid var(--border);
  border-radius: 16px;
  box-shadow: 0 10px 32px rgba(27,60,48,0.13);
  animation: slideDown 0.18s ease forwards;
  position: relative;
  z-index: 100;
}

.result-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 13px 16px;
  border-radius: 11px;
  cursor: pointer;
  min-height: 56px;
  gap: 12px;
  transition: background 0.12s;
}

.result-item:hover,
.result-item:focus {
  background: var(--forest-light);
}

.result-item:focus           { outline: none; }
.result-item:focus-visible   {
  outline: 2px solid var(--forest);
  outline-offset: -2px;
}

.result-left {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.result-name {
  font-size: 1rem;
  font-weight: 500;
  color: var(--text-hd);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.result-lga {
  font-size: 0.82rem;
  color: var(--text-muted);
  font-weight: 300;
}

.result-postcode {
  font-size: 0.82rem;
  font-weight: 500;
  color: var(--text-muted);
  background: var(--cream-dark);
  padding: 3px 9px;
  border-radius: 6px;
  flex-shrink: 0;
  font-variant-numeric: tabular-nums;
}

/* Search feedback messages */
.search-msg {
  font-size: 0.9rem;
  margin: 10px 0 0;
  padding: 13px 18px;
  border-radius: 12px;
  line-height: 1.5;
}

.search-msg.error { background: #FBEAEA; color: #A82828; }
.search-msg.empty { background: var(--cream-mid); color: var(--text-body); }

/* ── Quick-start chips ────────────────────────────────────────────────────── */
.quick-start {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.quick-label {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.09em;
}

.towns-row {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.town-chip {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  background: var(--white);
  border: 1px solid var(--border);
  border-radius: 12px;
  padding: 10px 16px 8px;
  font-family: 'DM Sans', sans-serif;
  font-size: 0.92rem;
  font-weight: 500;
  color: var(--text-hd);
  cursor: pointer;
  min-height: 44px;
  line-height: 1.2;
  transition: background 0.14s, border-color 0.14s, color 0.14s, box-shadow 0.14s;
}

.town-chip:hover {
  background: var(--forest-light);
  border-color: var(--forest);
  color: var(--forest);
  box-shadow: 0 2px 10px rgba(27,60,48,0.1);
}

.town-chip:focus-visible {
  outline: 2px solid var(--forest);
  outline-offset: 2px;
}

/* Small region label inside the chip */
.town-region {
  font-size: 0.72rem;
  font-weight: 300;
  color: var(--text-muted);
  display: block;
  margin-top: 1px;
}

.town-chip:hover .town-region {
  color: var(--forest-mid);
}

/* ── Preview card (right column) ─────────────────────────────────────────── */
.hero-right {
  position: sticky;
  top: 92px; /* below the 72px navbar */
}

.preview-card {
  background: var(--white);
  border: 1px solid var(--border);
  border-radius: 20px;
  overflow: hidden;
  box-shadow: 0 12px 40px rgba(27,60,48,0.13), 0 2px 8px rgba(27,60,48,0.06);
}

.preview-header {
  background: var(--forest);
  padding: 28px 28px 24px;
}

.preview-badge {
  display: inline-block;
  font-size: 0.7rem;
  font-weight: 600;
  color: rgba(255,255,255,0.55);
  text-transform: uppercase;
  letter-spacing: 0.1em;
  border: 1px solid rgba(255,255,255,0.2);
  padding: 3px 9px;
  border-radius: 5px;
  margin-bottom: 12px;
}

/* h2 inside aria-hidden="true" aside - just for visual styling */
.preview-name {
  font-family: 'Playfair Display', serif;
  font-size: 1.5rem;
  font-weight: 700;
  color: var(--white);
  margin: 0 0 6px;
  text-wrap: balance;
  line-height: 1.2;
}

.preview-lga {
  font-size: 0.85rem;
  color: rgba(255,255,255,0.55);
  margin: 0;
  font-weight: 300;
}

.preview-body {
  padding: 24px 28px 20px;
}

/* Individual metric row inside the preview card */
.preview-metric {
  margin-bottom: 20px;
}

.pm-top {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  margin-bottom: 8px;
}

.pm-label {
  font-size: 0.8rem;
  color: var(--text-muted);
  font-weight: 400;
  text-transform: uppercase;
  letter-spacing: 0.06em;
}

.pm-value {
  font-family: 'Playfair Display', serif;
  font-size: 1.1rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.pm-value.green { color: var(--green); }
.pm-value.amber { color: var(--amber); }

/* Animated score bar */
.pm-bar-bg {
  height: 6px;
  background: var(--border);
  border-radius: 3px;
  overflow: hidden;
  margin-bottom: 6px;
}

@keyframes barGrow {
  from { width: 0; }
  to   { width: var(--w, 0%); }
}

.pm-bar-fill {
  height: 100%;
  border-radius: 3px;
  width: 0;
  animation: barGrow 1.1s ease forwards 0.9s;
}

.pm-bar-fill.green { background: var(--green); }
.pm-bar-fill.amber { background: var(--amber); }

.pm-verdict {
  font-size: 0.8rem;
  font-weight: 500;
}

.pm-verdict.green-text { color: var(--green); }
.pm-verdict.amber-text { color: var(--amber); }

/* Three-column mini service strip */
.preview-services {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 8px;
  margin: 20px 0;
  padding: 16px;
  background: var(--cream);
  border-radius: 12px;
}

.ps-item {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
}

.ps-count {
  font-family: 'Playfair Display', serif;
  font-size: 1.3rem;
  font-weight: 700;
  color: var(--forest);
  line-height: 1;
  font-variant-numeric: tabular-nums;
}

.ps-label {
  font-size: 0.72rem;
  color: var(--text-muted);
  text-align: center;
  line-height: 1.3;
}

.preview-insight {
  font-size: 0.88rem;
  color: var(--text-body);
  font-style: italic;
  line-height: 1.6;
  margin: 0;
  font-weight: 300;
  border-left: 3px solid var(--forest);
  padding-left: 12px;
}

.preview-cta {
  padding: 14px 28px;
  background: var(--cream);
  border-top: 1px solid var(--border);
  font-size: 0.8rem;
  color: var(--text-muted);
  margin: 0;
  text-align: center;
  font-weight: 400;
}

/* ── Stats strip ──────────────────────────────────────────────────────────── */
.stats-strip {
  background: var(--forest);
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  divide-x: 1px solid rgba(255,255,255,0.1);
}

.stat-item {
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 32px 20px;
  border-right: 1px solid rgba(255,255,255,0.1);
  text-align: center;
}

.stat-item:last-child { border-right: none; }

.stat-number {
  font-family: 'Playfair Display', serif;
  font-size: 2.4rem;
  font-weight: 800;
  color: var(--white);
  line-height: 1;
  margin-bottom: 8px;
  letter-spacing: -0.02em;
}

.stat-desc {
  font-size: 0.85rem;
  color: rgba(255,255,255,0.55);
  font-weight: 300;
  line-height: 1.4;
  max-width: 120px;
}

/* ── Section shared styles ────────────────────────────────────────────────── */
.section-inner {
  max-width: 1100px;
  margin: 0 auto;
  padding: 0 48px;
}

.section-h2 {
  font-family: 'Playfair Display', serif;
  font-size: clamp(1.9rem, 3.5vw, 2.8rem);
  font-weight: 700;
  color: var(--text-hd);
  margin: 0 0 10px;
  letter-spacing: -0.02em;
  text-wrap: balance;
}

.section-sub {
  font-size: 1rem;
  color: var(--text-muted);
  margin: 0 0 48px;
  font-weight: 300;
}

/* ── How it works ─────────────────────────────────────────────────────────── */
.steps-section {
  background: var(--white);
  border-top: 1px solid var(--border);
  border-bottom: 1px solid var(--border);
  padding: 88px 0;
}

.steps-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 48px;
}

.step {
  position: relative;
}

.step-num {
  display: block;
  font-family: 'Playfair Display', serif;
  font-size: 4rem;
  font-weight: 800;
  color: var(--border);
  line-height: 1;
  margin-bottom: 12px;
  letter-spacing: -0.04em;
  user-select: none;
  font-variant-numeric: tabular-nums;
}

.step h3 {
  font-family: 'Playfair Display', serif;
  font-size: 1.2rem;
  font-weight: 700;
  color: var(--text-hd);
  margin: 0 0 12px;
}

.step p {
  font-size: 0.95rem;
  color: var(--text-body);
  line-height: 1.7;
  margin: 0;
  font-weight: 300;
}

/* ── What you can check ───────────────────────────────────────────────────── */
.categories-section {
  padding: 88px 0;
}

.cat-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 20px;
}

.cat-card {
  background: var(--white);
  border: 1px solid var(--border);
  border-radius: 16px;
  padding: 28px 24px;
  position: relative;
  overflow: hidden;
  transition: box-shadow 0.2s, transform 0.2s;
}

/* Accent bar on top of each card */
.cat-card::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 3px;
  background: var(--forest);
  transform: scaleX(0);
  transform-origin: left;
  transition: transform 0.25s ease;
}

.cat-card:hover {
  box-shadow: 0 8px 28px rgba(27,60,48,0.1);
  transform: translateY(-3px);
}

.cat-card:hover::before { transform: scaleX(1); }

.cat-title {
  font-family: 'Playfair Display', serif;
  font-size: 1.1rem;
  font-weight: 700;
  color: var(--text-hd);
  margin: 0 0 10px;
}

.cat-body {
  font-size: 0.88rem;
  color: var(--text-body);
  line-height: 1.6;
  margin: 0 0 16px;
  font-weight: 300;
}

.cat-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.cat-list li {
  font-size: 0.82rem;
  color: var(--text-muted);
  padding-left: 14px;
  position: relative;
  line-height: 1.5;
  font-weight: 300;
}

/* Bullet dot using pseudo-element - no icon lib needed */
.cat-list li::before {
  content: '';
  position: absolute;
  left: 0;
  top: 7px;
  width: 5px;
  height: 5px;
  background: var(--forest);
  border-radius: 50%;
  opacity: 0.4;
}

/* ── About data ───────────────────────────────────────────────────────────── */
.about-section {
  background: var(--white);
  border-top: 1px solid var(--border);
  padding: 88px 0;
}

.sources-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 20px;
}

.source-card {
  background: var(--cream);
  border: 1px solid var(--border);
  border-radius: 14px;
  padding: 22px 22px 20px;
}

.src-name {
  font-size: 0.92rem;
  font-weight: 600;
  color: var(--text-hd);
  margin: 0 0 8px;
}

.src-desc {
  font-size: 0.85rem;
  color: var(--text-body);
  line-height: 1.65;
  margin: 0;
  font-weight: 300;
}

/* ── Footer ───────────────────────────────────────────────────────────────── */
.footer {
  background: var(--forest);
  padding: 44px 48px;
}

.footer-inner {
  max-width: 1100px;
  margin: 0 auto;
}

/* Logo in the footer - slightly smaller, lighter for dark background */
.footer-logo-link {
  display: inline-flex;
  align-items: center;
  text-decoration: none;
  margin-bottom: 16px;
  min-height: 44px;
  /* Tint the logo image so it reads on dark background */
  filter: brightness(0) invert(1);
  opacity: 0.85;
}

.footer-logo-link:focus-visible {
  outline: 2px solid rgba(255,255,255,0.7);
  outline-offset: 4px;
  border-radius: 4px;
}

.footer-logo-img {
  height: 44px;
  width: auto;
  display: block;
}

.footer-copy {
  font-size: 0.82rem;
  color: rgba(255,255,255,0.38);
  line-height: 1.75;
  max-width: 520px;
  font-weight: 300;
}

/* ── Screen reader only ───────────────────────────────────────────────────── */
.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  border: 0;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 1024px) {
  .hero { padding: 64px 32px 72px; gap: 40px; }
  .cat-grid { grid-template-columns: repeat(2, 1fr); }
  .section-inner { padding: 0 32px; }
  .footer { padding: 40px 32px; }
}

@media (max-width: 860px) {
  /* Stack hero columns - preview card moves below search */
  .hero { grid-template-columns: 1fr; gap: 44px; }
  .hero-right { position: static; }
  .steps-grid { grid-template-columns: 1fr; gap: 32px; }
  .stats-strip { grid-template-columns: repeat(2, 1fr); }
  .stat-item:nth-child(2) { border-right: none; }
  .sources-grid { grid-template-columns: 1fr 1fr; }
}

@media (max-width: 640px) {
  .navbar { padding: 0 20px; height: 64px; }
  .nav-logo-img { height: 40px; }
  .nav-links { gap: 20px; }

  .hero { padding: 44px 20px 56px; }
  .hero-h1 { font-size: 2.6rem; }
  .hero-sub { font-size: 1rem; }

  .cat-grid { grid-template-columns: 1fr; }
  .sources-grid { grid-template-columns: 1fr; }
  .stats-strip { grid-template-columns: 1fr 1fr; }
  .stat-number { font-size: 2rem; }

  .section-inner { padding: 0 20px; }
  .steps-section, .categories-section, .about-section { padding: 60px 0; }
  .footer { padding: 36px 20px; }

  .search-btn { padding: 12px 20px; min-width: 90px; font-size: 0.95rem; }
}
</style>
