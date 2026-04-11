<template>
  <div class="page">

    <!-- Navigation bar - intentionally minimal, the search is the whole point -->
    <nav class="navbar" aria-label="Site navigation">
      <span class="nav-logo" aria-label="SettleWell Victoria home">SettleWell Victoria</span>
    </nav>

    <main class="hero" role="main">

      <!-- Main headline - large, serif, reassuring -->
      <div class="hero-text anim-1">
        <h1>Find the right place<br><em>to settle</em></h1>
        <p class="tagline">
          Search Victorian towns by healthcare access, rent, and how connected
          the community is.
        </p>
      </div>

      <!-- ───────────────────────────────────────────────────────────────
           Search section.
           The input and button sit on one row. Results drop in below
           with a smooth slide-down. Errors and empty states are handled
           separately so the user always knows what happened.
           ─────────────────────────────────────────────────────────────── -->
      <div class="search-wrap anim-2" role="search" aria-label="Search for a location">
        <div class="search-row">
          <label for="search-input" class="sr-only">Enter a suburb or postcode</label>
          <input
            id="search-input"
            v-model="query"
            type="search"
            placeholder="Suburb or postcode"
            autocomplete="off"
            spellcheck="false"
            aria-label="Enter a suburb or postcode"
            aria-controls="search-results"
            :aria-expanded="store.searchResults.length > 0"
            @keyup.enter="handleSearch"
            @keydown.arrow-down.prevent="focusFirstResult"
          />
          <button
            class="search-btn"
            @click="handleSearch"
            :disabled="store.loading"
            aria-label="Search"
          >
            <span v-if="!store.loading">Search</span>
            <span v-else class="loading-dots" aria-live="polite" aria-label="Searching">
              <span></span><span></span><span></span>
            </span>
          </button>
        </div>

        <p class="search-hint" aria-label="Example searches">
          Try Ballarat, Bendigo, or a postcode
        </p>

        <!-- Search results list -->
        <ul
          v-if="store.searchResults.length > 0"
          id="search-results"
          class="results-list"
          role="listbox"
          aria-label="Search results"
        >
          <li
            v-for="(area, index) in store.searchResults"
            :key="area.sa2_code"
            :id="'result-' + index"
            class="result-item"
            role="option"
            tabindex="0"
            :aria-selected="false"
            @click="goToArea(area.sa2_code)"
            @keyup.enter="goToArea(area.sa2_code)"
            @keydown.arrow-down.prevent="focusResult(index + 1)"
            @keydown.arrow-up.prevent="focusResult(index - 1)"
          >
            <span class="result-name">{{ area.sa2_name }}</span>
            <span class="result-lga">{{ area.lga_name }}</span>
          </li>
        </ul>

        <!-- API error -->
        <p
          v-if="store.error"
          class="search-feedback error"
          role="alert"
        >
          {{ store.error }}
        </p>

        <!-- No results - only shown after a search has been attempted -->
        <p
          v-else-if="searched && !store.loading && store.searchResults.length === 0"
          class="search-feedback empty"
          role="status"
        >
          No areas matched that search. Try a different suburb or postcode.
        </p>
      </div>

      <!-- ───────────────────────────────────────────────────────────────
           Three info cards: what the tool covers.
           Numbered typographically instead of emoji - cleaner on a
           60+ audience and easier to read at any size.
           ─────────────────────────────────────────────────────────────── -->
      <div class="info-grid" role="list" aria-label="What you can check">

        <div class="info-card anim-3" role="listitem">
          <span class="card-num" aria-hidden="true">01</span>
          <h3>Healthcare</h3>
          <p>
            See how many GPs, hospitals, and pharmacies are within reach -
            and how that compares to the state average.
          </p>
        </div>

        <div class="info-card anim-4" role="listitem">
          <span class="card-num" aria-hidden="true">02</span>
          <h3>Affordability</h3>
          <p>
            Find out how far your pension or savings stretch in each town.
            Rent and living costs shown alongside real figures.
          </p>
        </div>

        <div class="info-card anim-5" role="listitem">
          <span class="card-num" aria-hidden="true">03</span>
          <h3>Community</h3>
          <p>
            Get a picture of how active and tight-knit the local community is -
            volunteering rates, local groups, and transport access.
          </p>
        </div>

      </div>

    </main>

    <footer class="footer" role="contentinfo">
      <p>Built for Victorians planning their next move.</p>
      <p class="footer-sub">Data sourced from ABS Census 2021, AIHW, and Victoria's Crime Statistics Agency.</p>
    </footer>

  </div>
</template>

<script setup>
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';

const query   = ref('');
const searched = ref(false);
const store   = useAreaStore();
const router  = useRouter();

// Runs the search. We need at least 2 characters to avoid hitting the API
// with single-letter inputs that would return hundreds of results.
async function handleSearch() {
  if (query.value.trim().length < 2) return;
  searched.value = true;
  await store.search(query.value.trim());
}

// Navigate to the area dashboard for this SA2 code.
function goToArea(sa2Code) {
  router.push(`/area/${sa2Code}`);
}

// Keyboard navigation through search results.
// Puts focus on the result at `index` so arrow keys work naturally.
function focusResult(index) {
  const items = document.querySelectorAll('#search-results .result-item');
  if (items[index]) items[index].focus();
}

// Called from the input's keydown handler - jumps to the first result
// so the user can arrow-key down without reaching for the mouse.
function focusFirstResult() {
  focusResult(0);
}
</script>

<style scoped>
@import url('https://fonts.googleapis.com/css2?family=Playfair+Display:ital,wght@0,700;0,800;1,600&family=DM+Sans:opsz,wght@9..40,300;9..40,400;9..40,500&display=swap');

/* ── Design tokens - kept identical to AreaDashboardView ─────────────────── */
.page {
  --cream:          #F5F0E8;
  --cream-dark:     #EDE7DA;
  --forest:         #1E4035;
  --forest-mid:     #2B5A47;
  --forest-light:   #EBF2EE;
  --text-primary:   #1A1A1A;
  --text-secondary: #5C5650;
  --text-muted:     #9A948E;
  --card-bg:        #FFFFFF;
  --border:         #E2DBD0;
  --search-shadow:  0 4px 24px rgba(30, 64, 53, 0.12);

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background-color: var(--cream);

  /*
    Topographic contour lines: layered radial gradients that suggest
    landscape without any image files or icon fonts. Very subtle -
    you notice it without thinking about it.
  */
  background-image:
    radial-gradient(ellipse at 20% 60%, rgba(43,90,71,0.04) 0%, transparent 60%),
    radial-gradient(ellipse at 80% 20%, rgba(43,90,71,0.04) 0%, transparent 55%),
    radial-gradient(ellipse at 50% 100%, rgba(43,90,71,0.03) 0%, transparent 50%);

  font-family: 'DM Sans', sans-serif;
  font-size: 18px;
  color: var(--text-primary);
}

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: rgba(255,255,255,0.85);
  backdrop-filter: blur(8px);
  -webkit-backdrop-filter: blur(8px);
  border-bottom: 1px solid var(--border);
  padding: 0 40px;
  height: 64px;
  display: flex;
  align-items: center;
  position: sticky;
  top: 0;
  z-index: 10;
}

.nav-logo {
  font-family: 'Playfair Display', serif;
  font-size: 1.1rem;
  font-weight: 700;
  color: var(--forest);
  letter-spacing: -0.01em;
}

/* ── Animations ───────────────────────────────────────────────────────────── */
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(18px); }
  to   { opacity: 1; transform: translateY(0); }
}

@keyframes slideDown {
  from { opacity: 0; transform: translateY(-8px); }
  to   { opacity: 1; transform: translateY(0); }
}

/* Staggered delays so the page builds in naturally, not all at once */
.anim-1 { animation: fadeUp 0.55s ease forwards;        opacity: 0; }
.anim-2 { animation: fadeUp 0.55s ease 0.15s forwards;  opacity: 0; }
.anim-3 { animation: fadeUp 0.55s ease 0.28s forwards;  opacity: 0; }
.anim-4 { animation: fadeUp 0.55s ease 0.38s forwards;  opacity: 0; }
.anim-5 { animation: fadeUp 0.55s ease 0.48s forwards;  opacity: 0; }

/* ── Hero section ─────────────────────────────────────────────────────────── */
.hero {
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 72px 24px 56px;
  text-align: center;
}

/* Headline: large Playfair, two lines, with italic on the second line */
.hero-text {
  margin-bottom: 48px;
}

.hero-text h1 {
  font-family: 'Playfair Display', serif;
  font-size: clamp(2.8rem, 6vw, 4.4rem);
  font-weight: 800;
  line-height: 1.15;
  color: var(--forest);
  margin: 0 0 20px;
  letter-spacing: -0.02em;
}

/* The italic "to settle" gives the headline warmth without being sentimental */
.hero-text h1 em {
  font-style: italic;
  font-weight: 600;
  color: var(--forest-mid);
}

.tagline {
  font-size: 1.1rem;
  font-weight: 300;
  color: var(--text-secondary);
  margin: 0 auto;
  max-width: 480px;
  line-height: 1.7;
}

/* ── Search section ───────────────────────────────────────────────────────── */
.search-wrap {
  width: 100%;
  max-width: 580px;
  margin-bottom: 64px;
  position: relative;
}

/* Input and button on a single pill-shaped row */
.search-row {
  display: flex;
  align-items: center;
  background: var(--card-bg);
  border: 1.5px solid var(--border);
  border-radius: 14px;
  padding: 6px 6px 6px 22px;
  box-shadow: var(--search-shadow);
  gap: 8px;
  transition: border-color 0.2s, box-shadow 0.2s;
}

.search-row:focus-within {
  border-color: var(--forest);
  box-shadow: 0 4px 24px rgba(30, 64, 53, 0.18);
}

.search-row input {
  flex: 1;
  border: none;
  outline: none;
  font-family: 'DM Sans', sans-serif;
  font-size: 1.05rem;
  font-weight: 400;
  color: var(--text-primary);
  background: transparent;
  min-height: 44px;
  /* Remove the browser's default "x" clear button in search inputs */
  -webkit-appearance: none;
}

.search-row input::placeholder {
  color: var(--text-muted);
}

.search-btn {
  background: var(--forest);
  color: #fff;
  border: none;
  border-radius: 10px;
  padding: 14px 28px;
  font-family: 'DM Sans', sans-serif;
  font-size: 1rem;
  font-weight: 500;
  cursor: pointer;
  min-height: 44px;
  min-width: 100px;
  transition: background 0.2s;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: center;
}

.search-btn:hover:not(:disabled) {
  background: var(--forest-mid);
}

.search-btn:disabled {
  background: var(--forest);
  opacity: 0.6;
  cursor: not-allowed;
}

/* Three animated dots while the API call is in flight */
.loading-dots {
  display: flex;
  gap: 4px;
  align-items: center;
}

.loading-dots span {
  width: 5px;
  height: 5px;
  background: white;
  border-radius: 50%;
  animation: dot-pulse 1.2s ease-in-out infinite;
}

.loading-dots span:nth-child(2) { animation-delay: 0.2s; }
.loading-dots span:nth-child(3) { animation-delay: 0.4s; }

@keyframes dot-pulse {
  0%, 80%, 100% { opacity: 0.3; transform: scale(0.85); }
  40%           { opacity: 1;   transform: scale(1); }
}

.search-hint {
  font-size: 0.85rem;
  color: var(--text-muted);
  margin: 10px 0 0;
  text-align: center;
  font-weight: 300;
}

/* Search results list - slides down when it appears */
.results-list {
  list-style: none;
  padding: 6px;
  margin: 10px 0 0;
  background: var(--card-bg);
  border: 1.5px solid var(--border);
  border-radius: 14px;
  box-shadow: var(--search-shadow);
  text-align: left;
  animation: slideDown 0.2s ease forwards;
  overflow: hidden;
}

.result-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 14px 16px;
  border-radius: 9px;
  cursor: pointer;
  min-height: 52px;
  gap: 12px;
  transition: background 0.12s;
}

.result-item:hover,
.result-item:focus {
  background: var(--forest-light);
  outline: none;
}

.result-name {
  font-size: 1rem;
  font-weight: 500;
  color: var(--text-primary);
}

.result-lga {
  font-size: 0.85rem;
  color: var(--text-muted);
  text-align: right;
  flex-shrink: 0;
}

/* Feedback messages: error and empty-state */
.search-feedback {
  font-size: 0.9rem;
  margin: 12px 4px 0;
  padding: 12px 16px;
  border-radius: 10px;
  text-align: left;
}

.search-feedback.error {
  background: #FBEAEA;
  color: #B03232;
}

.search-feedback.empty {
  background: var(--cream-dark);
  color: var(--text-secondary);
}

/* ── Info cards ───────────────────────────────────────────────────────────── */
.info-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 20px;
  max-width: 860px;
  width: 100%;
}

.info-card {
  background: var(--card-bg);
  border: 1px solid var(--border);
  border-radius: 14px;
  padding: 36px 28px 32px;
  text-align: left;
  box-shadow: 0 1px 4px rgba(0,0,0,0.04);
  transition: box-shadow 0.2s, transform 0.2s;
  position: relative;
  overflow: hidden;
}

/* Subtle left-edge accent that grows on hover */
.info-card::before {
  content: '';
  position: absolute;
  left: 0;
  top: 0;
  bottom: 0;
  width: 3px;
  background: var(--forest);
  transform: scaleY(0);
  transform-origin: bottom;
  transition: transform 0.25s ease;
}

.info-card:hover {
  box-shadow: 0 6px 20px rgba(0,0,0,0.08);
  transform: translateY(-2px);
}

.info-card:hover::before {
  transform: scaleY(1);
}

/* Large typographic number - replaces emoji icon */
.card-num {
  display: block;
  font-family: 'Playfair Display', serif;
  font-size: 2.4rem;
  font-weight: 800;
  color: var(--border);
  line-height: 1;
  margin-bottom: 16px;
  letter-spacing: -0.02em;
  /* Sits in the background of the card, not competing with the text */
  user-select: none;
}

.info-card h3 {
  font-family: 'Playfair Display', serif;
  font-size: 1.15rem;
  font-weight: 700;
  color: var(--text-primary);
  margin: 0 0 12px;
}

.info-card p {
  font-size: 0.95rem;
  color: var(--text-secondary);
  line-height: 1.65;
  margin: 0;
  font-weight: 300;
}

/* ── Footer ───────────────────────────────────────────────────────────────── */
.footer {
  text-align: center;
  padding: 28px 24px;
  border-top: 1px solid var(--border);
}

.footer p {
  font-size: 0.88rem;
  color: var(--text-secondary);
  margin: 0;
  font-weight: 400;
}

.footer-sub {
  font-size: 0.78rem !important;
  color: var(--text-muted) !important;
  margin-top: 6px !important;
  font-weight: 300 !important;
}

/* ── Accessibility helper ─────────────────────────────────────────────────── */
/* Visually hidden but still available to screen readers */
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
@media (max-width: 720px) {
  .navbar { padding: 0 20px; }

  .hero { padding: 48px 20px 40px; }

  .hero-text h1 { font-size: 2.2rem; }

  .info-grid { grid-template-columns: 1fr; gap: 14px; }

  .info-card { padding: 28px 24px; }

  /* Stack search results full-width on phone */
  .search-wrap { max-width: 100%; }
}

@media (max-width: 480px) {
  .search-row { padding: 4px 4px 4px 16px; }
  .search-btn { padding: 12px 18px; min-width: 80px; font-size: 0.95rem; }
}
</style>
