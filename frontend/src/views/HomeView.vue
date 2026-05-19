<template>
  <div class="page">

    <AppNavbar
      aria-label="Site navigation"
      :menu-links="[
        { label: 'How it works', href: '#how-it-works' },
        { label: 'About the data', href: '#about-data' },
      ]"
    />

    <main id="main-content" role="main">

      <!-- ─────────────────────────────────────────────────────────────────
           Hero - left column is the pitch, right column is the promise.
           Right side uses topographic lines (CSS only, no images) to
           suggest terrain and place without needing a map asset.
           ───────────────────────────────────────────────────────────────── -->
      <section class="hero" aria-label="Find a Victorian area">

        <div class="hero-left">

          <p class="hero-eyebrow anim-1">For older Victorians planning a regional move</p>

          <h1 class="hero-h1 anim-2">
            Know before<br />you <span class="h1-accent">move.</span>
          </h1>

          <p class="hero-sub anim-3">
            If you're 60 or older and thinking about moving to a new area,
            look it up first. Rent, healthcare, community life and safety -
            all from public data, no account needed.
          </p>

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
                role="combobox"
                name="location"
                placeholder="Suburb or postcode…"
                autocomplete="off"
                autocorrect="off"
                autocapitalize="off"
                spellcheck="false"
                inputmode="text"
                aria-label="Enter a suburb name or postcode"
                aria-haspopup="listbox"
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
              Try &#8220;Ballarat&#8221;, &#8220;Geelong North&#8221;, or a 4-digit postcode
            </p>

            <RouterLink :to="{ name: 'map' }" class="map-cta-link">
              Or browse every Victorian area on the map →
            </RouterLink>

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
                <span class="result-postcode" v-if="postcodeLabel(area)">{{ postcodeLabel(area) }}</span>
              </li>
            </ul>

            <div v-if="store.error" class="search-msg error" role="alert">
              <p class="search-msg-head">We can't reach the data right now.</p>
              <p class="search-msg-body">
                The server might be busy. Refresh in a moment, or browse
                the map instead.
              </p>
              <RouterLink :to="{ name: 'map' }" class="search-msg-btn">Open the map →</RouterLink>
            </div>
            <div
              v-else-if="searched && !store.loading && store.searchResults.length === 0"
              class="search-msg empty"
              role="status"
            >
              <p class="search-msg-head">Couldn't find that one.</p>
              <p class="search-msg-body">
                Try a 4-digit postcode, or a nearby town name like
                Ballarat, Geelong or Shepparton.
              </p>
              <RouterLink :to="{ name: 'map' }" class="search-msg-btn">Browse the map →</RouterLink>
            </div>
          </div>

          <!-- Scroll cue lives directly under the search so it's visible
               without scrolling past the hero. -->
          <div class="scroll-cue-wrap" aria-hidden="false">
            <button
              type="button"
              class="scroll-cue"
              aria-label="More below, scroll to the tools section"
              @click="scrollToTools"
            >
              <span class="scroll-cue-label">More below</span>
              <span class="scroll-cue-arrow" aria-hidden="true">
                <svg viewBox="0 0 18 18" width="18" height="18">
                  <path d="M3 6 L9 12 L15 6"
                        fill="none"
                        stroke="currentColor"
                        stroke-width="2.2"
                        stroke-linecap="round"
                        stroke-linejoin="round"/>
                </svg>
              </span>
            </button>
          </div>

        </div>

        <!-- Right column: 3-card sample carousel showing a good, mid and tight area -->
        <aside class="hero-right anim-2" aria-label="Sample area previews">
          <div
            class="sample-carousel"
            role="region"
            :aria-label="`Sample area: ${sampleAreas[carouselIdx].name}`"
          >
            <!-- Card stack -->
            <div class="carousel-track">
              <div
                v-for="(card, i) in sampleAreas"
                :key="card.name"
                class="what-card"
                :class="{
                  'card-active':  i === carouselIdx,
                  'card-behind':  i === (carouselIdx + 1) % sampleAreas.length,
                  'card-behind2': i === (carouselIdx + 2) % sampleAreas.length,
                }"
                :aria-hidden="i !== carouselIdx ? 'true' : 'false'"
              >
                <!-- Photo header with CSS gradient instead of real images -->
                <div
                  class="what-photo-header"
                  :style="{ background: card.gradient }"
                  aria-hidden="true"
                >
                  <div class="what-photo-overlay">
                    <span class="what-fit-badge" :class="card.fitClass">{{ card.fitLabel }}</span>
                    <span class="what-photo-label">{{ card.name }}</span>
                  </div>
                </div>

                <div class="what-body">
                  <div class="preview-scores">
                    <div class="preview-score">
                      <span class="preview-score-val" :class="card.rentClass">
                        {{ card.rentScore }}<span class="preview-denom">/100</span>
                      </span>
                      <span class="preview-score-label">Rent affordability</span>
                    </div>
                    <div class="preview-score-divider" aria-hidden="true"></div>
                    <div class="preview-score">
                      <span class="preview-score-val" :class="card.ccsClass">
                        {{ card.ccsScore }}<span class="preview-denom">/100</span>
                      </span>
                      <span class="preview-score-label">Community connections</span>
                    </div>
                    <div class="preview-score-divider" aria-hidden="true"></div>
                    <div class="preview-score">
                      <span class="preview-score-val muted">
                        {{ card.gps }}<span class="preview-denom"> GPs</span>
                      </span>
                      <span class="preview-score-label">Clinics nearby</span>
                    </div>
                  </div>
                  <div class="what-facts">
                    <p class="what-fact">
                      <span class="fact-icon" aria-hidden="true">🏠</span>
                      <span><strong>${{ card.rent }}/week</strong> median rent</span>
                    </p>
                    <p class="what-fact">
                      <span class="fact-icon" aria-hidden="true">🏥</span>
                      <span><strong>{{ card.gps }}</strong> GP clinics</span>
                    </p>
                    <p class="what-fact">
                      <span class="fact-icon" aria-hidden="true">👥</span>
                      <span><strong>{{ card.pop65 }}</strong> residents aged 65+</span>
                    </p>
                  </div>
                  <RouterLink
                    :to="{ name: 'area', params: { sa2_code: card.sa2Code } }"
                    class="what-cta"
                    :tabindex="i !== carouselIdx ? -1 : null"
                    :aria-label="`More insights on ${card.name}`"
                  >
                    More insights on {{ card.name }} →
                  </RouterLink>
                </div>
              </div>
            </div>

            <!-- Navigation -->
            <div class="carousel-nav" aria-label="Sample area navigation">
              <button
                type="button"
                class="carousel-arrow carousel-prev"
                aria-label="Previous sample area"
                @click="carouselIdx = (carouselIdx - 1 + sampleAreas.length) % sampleAreas.length"
              >‹</button>
              <div class="carousel-dots" role="tablist" aria-label="Sample areas">
                <button
                  v-for="(card, i) in sampleAreas"
                  :key="card.name"
                  type="button"
                  class="carousel-dot"
                  :class="{ active: i === carouselIdx }"
                  :aria-selected="i === carouselIdx"
                  :aria-label="card.name"
                  role="tab"
                  @click="carouselIdx = i"
                ></button>
              </div>
              <button
                type="button"
                class="carousel-arrow carousel-next"
                aria-label="Next sample area"
                @click="carouselIdx = (carouselIdx + 1) % sampleAreas.length"
              >›</button>
            </div>
          </div>
        </aside>

      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           Scope band - four facts about the dataset, horizontal row.
           Uses a left border on each number instead of a dark background.
           ───────────────────────────────────────────────────────────────── -->
      <div class="scope-band" aria-label="Dataset coverage">
        <div class="scope-item" v-for="stat in coverageStats" :key="stat.number">
          <span class="scope-num">{{ stat.number }}</span>
          <span class="scope-desc">{{ stat.desc }}</span>
        </div>
      </div>

      <!-- Reassurance strip for older users -->
      <div class="reassure-strip" role="complementary" aria-label="About this tool">
        <div class="reassure-inner">
          <div class="reassure-badge">
            <span class="reassure-icon" aria-hidden="true">✓</span>
            <span>Plain language, no jargon</span>
          </div>
          <div class="reassure-badge">
            <span class="reassure-icon" aria-hidden="true">✓</span>
            <span>No account needed</span>
          </div>
          <div class="reassure-badge">
            <span class="reassure-icon" aria-hidden="true">✓</span>
            <span>Government data only</span>
          </div>
        </div>
      </div>

      <!-- ─────────────────────────────────────────────────────────────────
           Explore the tools - five action cards for the iter 2 features.
           Brutalist boxes that match the rest of the page; per-tool
           accent colour drives the icon and CTA arrow on hover.
           ───────────────────────────────────────────────────────────────── -->
      <section id="explore-tools" class="tools-section" aria-labelledby="tools-h2">
        <div class="section-inner">
          <h2 id="tools-h2" class="section-h2 scroll-reveal">What matters most to you?</h2>
          <p class="section-lead scroll-reveal">
            Pick a starting point. Every tool covers all of Victoria, no account needed.
          </p>
          <div class="tools-grid">
            <RouterLink
              v-for="(tool, i) in tools"
              :key="tool.key"
              :to="tool.to"
              class="tool-card scroll-reveal"
              :data-tool="tool.key"
              :style="{ '--reveal-delay': (i * 0.08) + 's' }"
              :aria-label="tool.title + '. ' + tool.body"
            >
              <div class="tool-header">
                <span class="tool-icon" aria-hidden="true" v-html="tool.icon"></span>
                <h3 class="tool-title">{{ tool.title }}</h3>
              </div>
              <div class="tool-body-wrap">
                <p class="tool-body">{{ tool.body }}</p>
                <span class="tool-cta">
                  {{ tool.cta }}
                  <span class="cta-arrow" aria-hidden="true">→</span>
                </span>
              </div>
            </RouterLink>
          </div>

          <!-- Scroll cue to How it works -->
          <div class="steps-cue-wrap">
            <button
              type="button"
              class="scroll-cue steps-cue"
              aria-label="How it works - see how to use the tools"
              @click="scrollToSection('how-it-works')"
            >
              <span class="scroll-cue-label">How it works</span>
              <span class="scroll-cue-arrow" aria-hidden="true">
                <svg viewBox="0 0 18 18" width="18" height="18">
                  <path d="M3 6 L9 12 L15 6" fill="none" stroke="currentColor"
                        stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
                </svg>
              </span>
            </button>
          </div>
        </div>
      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           How it works - numbered table rows with tagged step labels.
           No giant muted background numbers. Each step gets a small
           boxed tag and a clear heading.
           ───────────────────────────────────────────────────────────────── -->
      <section id="how-it-works" class="steps-section" aria-labelledby="steps-h2">
        <div class="section-inner">
          <h2 id="steps-h2" class="section-h2 scroll-reveal">How it works</h2>
          <p class="section-lead scroll-reveal">Seven steps, from first look to final decision. No account, no login, no cost.</p>
          <div class="steps-table">

            <div class="step-row scroll-reveal" style="--reveal-delay:0s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">🗺️</span></div>
                <span class="step-tag" aria-label="Step 01">01</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Start with the map</h3>
                <p class="step-body">Open the map to colour Victoria by rent, community life, healthcare, safety or <GlossaryTerm term-key="seifa">SEIFA</GlossaryTerm> disadvantage. Areas are grouped by <GlossaryTerm term-key="lga">LGA</GlossaryTerm> (Victoria's 79 councils). Click any council to see the smaller <GlossaryTerm term-key="sa2">SA2</GlossaryTerm> neighbourhoods inside it. Useful early on, before you have a shortlist.</p>
                <RouterLink :to="{ name: 'map' }" class="step-link">Open the map <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.11s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">📋</span></div>
                <span class="step-tag" aria-label="Step 02">02</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Go deep on an area</h3>
                <p class="step-body">Type a suburb name or postcode to open its insights page. It shows rent as a share of the <GlossaryTerm term-key="age_pension">Age Pension</GlossaryTerm>, a <GlossaryTerm term-key="was">Wellbeing Access Score</GlossaryTerm>, the <GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm>, aged-care places nearby, hospital distance and recorded crime rates. All on one page, no clicking around.</p>
                <button type="button" class="step-link" @click="scrollToSearch">Search for an area <span class="step-link-arrow" aria-hidden="true">↑</span></button>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.22s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">💰</span></div>
                <span class="step-tag" aria-label="Step 03">03</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Check if rent fits your budget</h3>
                <p class="step-body">The Rent &amp; Budget tool ranks every Victorian area by how far the rent stretches on your income. The <GlossaryTerm term-key="age_pension">Age Pension</GlossaryTerm> is pre-filled as a starting point; enter your own figure if you have other income. Use the <GlossaryTerm term-key="rent_share">rent share</GlossaryTerm> slider to hide areas that exceed your limit. Green means under 30% of income on rent, amber is 30 to 45%, red is over 45%.</p>
                <RouterLink :to="{ name: 'affordability' }" class="step-link">Check rent and budget <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.33s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">🏥</span></div>
                <span class="step-tag" aria-label="Step 04">04</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Check healthcare access</h3>
                <p class="step-body">The Healthcare Access finder shows how many GP clinics, hospitals, pharmacies and aged-care facilities are within range of each area. Filter by minimum GP count, distance or <GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm> to narrow the list. Data comes from the <GlossaryTerm term-key="nhsd">NHSD</GlossaryTerm> and <GlossaryTerm term-key="aihw">AIHW</GlossaryTerm>, the sources health planners use.</p>
                <RouterLink :to="{ name: 'health-gap' }" class="step-link">Find healthcare access <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.44s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">🤝</span></div>
                <span class="step-tag" aria-label="Step 05">05</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">See how connected an area is</h3>
                <p class="step-body">The Community Life page shows the <GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm> for any area. It runs 0 to 100 and draws on volunteering rates from the <GlossaryTerm term-key="abs_census">ABS Census</GlossaryTerm>, the share of people living alone, nearby libraries and community venues, and how often public transport runs. Add a second or third area to compare scores side by side.</p>
                <RouterLink :to="{ name: 'isolation' }" class="step-link">See community life <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.55s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">⇆</span></div>
                <span class="step-tag" aria-label="Step 06">06</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Compare your shortlist</h3>
                <p class="step-body">Tap "Add to shortlist" on any insights page to save up to 4 areas, then open Compare. The table puts <GlossaryTerm term-key="was">Wellbeing Access Score</GlossaryTerm>, <GlossaryTerm term-key="ccs">Community Connectedness Score</GlossaryTerm>, rent, GP count, aged-care places, safety and <GlossaryTerm term-key="seifa">SEIFA</GlossaryTerm> side by side. One overall winner is named at the top, with a breakdown of which area leads on healthcare, affordability, community and safety.</p>
                <RouterLink :to="{ name: 'compare' }" class="step-link">Compare areas <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
              </div>
            </div>

            <div class="step-row scroll-reveal" style="--reveal-delay:0.66s">
              <div class="step-tag-col">
                <div class="step-icon-wrap" aria-hidden="true"><span class="step-icon">🏠</span></div>
                <span class="step-tag" aria-label="Step 07">07</span>
              </div>
              <div class="step-content">
                <h3 class="step-title">Find support and take the next step</h3>
                <p class="step-body">Two tools help with the next step. The <strong>Care Advisor</strong> is a short quiz that matches you to the right service: home care, residential care or respite, with a separate path for carers. The <strong>Renter Support</strong> finder lists programs for older Victorians, including <GlossaryTerm term-key="cra">Commonwealth Rent Assistance</GlossaryTerm>, bond loans and tenancy support, filtered by eligibility.</p>
                <div class="step-links">
                  <RouterLink :to="{ name: 'care-navigator' }" class="step-link">Care Advisor <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
                  <RouterLink :to="{ name: 'renter-support' }" class="step-link">Renter Support <span class="step-link-arrow" aria-hidden="true">→</span></RouterLink>
                </div>
              </div>
            </div>

          </div>
        </div>
      </section>

      <!-- ─────────────────────────────────────────────────────────────────
           About the data - simple ruled rows, not cards.
           Source names as bold inline labels.
           ───────────────────────────────────────────────────────────────── -->
      <section id="about-data" class="sources-section" aria-labelledby="about-h2">
        <div class="section-inner">
          <h2 id="about-h2" class="section-h2 scroll-reveal">About the data</h2>
          <p class="section-lead scroll-reveal">
            All figures come from publicly available government datasets.
          </p>
          <div class="sources-list">
            <div
              class="source-row scroll-reveal"
              v-for="(src, i) in dataSources"
              :key="src.name"
              :style="{ '--reveal-delay': (i * 0.08) + 's' }"
            >
              <p class="src-name">{{ src.name }}</p>
              <p class="src-desc">{{ src.desc }}</p>
            </div>
          </div>
        </div>
      </section>

    </main>

    <!-- Trust strip - warm green, before footer -->
    <div class="trust-strip" role="complementary" aria-label="About SettleWell Victoria">
      <div class="trust-inner">
        <div class="trust-text">
          <p class="trust-head">Built for Victorians planning their next move</p>
          <p class="trust-body">
            We built this so older Australians could look up hard facts about a town
            before committing to a move. No glossy brochures, no real estate spin.
            Just government data, shown plainly.
          </p>
        </div>
        <div class="trust-stats">
          <div class="trust-stat">
            <span class="trust-num">525+</span>
            <span class="trust-desc">Victorian areas covered</span>
          </div>
          <div class="trust-stat">
            <span class="trust-num">6</span>
            <span class="trust-desc">data categories</span>
          </div>
          <div class="trust-stat">
            <span class="trust-num">Open</span>
            <span class="trust-desc">no account needed</span>
          </div>
        </div>
      </div>
    </div>

    <!-- ─────────────────────────────────────────────────────────────────
         Footer - dark background. Logo inside a white container so the
         JPEG background doesn't bleed into the dark surface.
         ───────────────────────────────────────────────────────────────── -->
    <footer class="footer" role="contentinfo">
      <div class="footer-inner">
        <RouterLink to="/" class="footer-logo-link" aria-label="SettleWell Victoria home">
          <div class="footer-logo-wrap">
            <img
              src="/logo.jpeg"
              alt="SettleWell Victoria"
              class="footer-logo-img"
              width="160"
              height="48"
              loading="lazy"
            />
          </div>
        </RouterLink>
        <p class="footer-copy">
          Built for Victorians planning their next move.
          Data from ABS 2021, DFFH 2025, AIHW 2024, the National Health Services Directory and Crime Statistics Agency Victoria.
        </p>
        <p class="footer-legal">
          General information only. Not financial or medical advice.
        </p>
      </div>
    </footer>

  </div>
</template>

<script setup>
import { ref, watch, onMounted } from 'vue';
import { RouterLink, useRouter, useRoute } from 'vue-router';
import { useAreaStore } from '../stores/area';
import AppNavbar    from '../components/AppNavbar.vue';
import GlossaryTerm from '../components/GlossaryTerm.vue';
import api          from '../services/api.js';

const store        = useAreaStore();
const router       = useRouter();
const route        = useRoute();
const query        = ref('');
const searched     = ref(false);
const inputFocused = ref(false);

// Carousel of 3 sample areas: one good fit, one mid, one tight.
// Data is fetched live from the API so scores always match the dashboard.
const carouselIdx = ref(0);

const SAMPLE_CONFIGS = [
  { sa2Code: '201011002', gradient: 'linear-gradient(135deg, #2D6A4F 0%, #1A5748 50%, #40916C 100%)' },
  { sa2Code: '216031416', gradient: 'linear-gradient(135deg, #B5832A 0%, #A05010 50%, #C49010 100%)' },
  { sa2Code: '217041479', gradient: 'linear-gradient(135deg, #8E1C14 0%, #7A2C1E 50%, #CC5025 100%)' },
];

function scoreClass(score) {
  if (score == null) return 'muted';
  if (score >= 65) return 'green';
  if (score >= 40) return 'amber';
  return 'red';
}

function formatPopulation(n) {
  if (!n) return '--';
  return Number(n).toLocaleString();
}

function fitFromRentScore(score) {
  if (score == null) return { label: 'Loading…', cls: '' };
  if (score >= 65) return { label: 'Good fit',     cls: 'fit-good' };
  if (score >= 40) return { label: 'Moderate fit', cls: 'fit-mid' };
  return            { label: 'Tight fit',    cls: 'fit-tight' };
}

const sampleAreas = ref(SAMPLE_CONFIGS.map(c => ({
  sa2Code:  c.sa2Code,
  gradient: c.gradient,
  name:     '…',
  fitLabel: 'Loading',
  fitClass: '',
  rent:     null,
  rentScore: null, rentClass: 'muted',
  ccsScore:  null, ccsClass:  'muted',
  gps:      '--',
  pop65:    '--',
})));

async function loadCarouselArea(index) {
  const cfg = SAMPLE_CONFIGS[index];
  try {
    const data = await api.getArea(cfg.sa2Code);
    const fit  = fitFromRentScore(data.rent_affordability_score);
    sampleAreas.value[index] = {
      sa2Code:   cfg.sa2Code,
      gradient:  cfg.gradient,
      name:      data.sa2_name || cfg.sa2Code,
      fitLabel:  fit.label,
      fitClass:  fit.cls,
      rent:      data.median_weekly_rent,
      rentScore: data.rent_affordability_score,
      rentClass: scoreClass(data.rent_affordability_score),
      ccsScore:  data.community_score,
      ccsClass:  scoreClass(data.community_score),
      gps:       data.gp_count != null ? String(data.gp_count) : '--',
      pop65:     formatPopulation(data.population_65_plus),
    };
  } catch {
    // Keep the placeholder; don't break the page.
  }
}

// Real-time search: fires 350ms after the user stops typing and just
// updates the results list. Auto-navigation only happens when the
// user explicitly picks a row (click / Enter on the result) or hits
// the Search button. Typing "3161" used to land on the dashboard the
// moment one match was found, even though the user might have wanted
// to keep typing or pick a different suburb.
let debounceTimer = null;
watch(query, (val) => {
  clearTimeout(debounceTimer);
  const trimmed = val.trim();
  if (trimmed.length < 2) {
    store.searchResults = [];
    searched.value = false;
    return;
  }
  debounceTimer = setTimeout(() => {
    searched.value = true;
    store.search(trimmed);
  }, 350);
});

const coverageStats = [
  { number: '525+', desc: 'Victorian SA2 regions' },
  { number: '6',    desc: 'data categories per area' },
  { number: '2021', desc: 'ABS Census - most recent' },
  { number: 'Open', desc: 'no account required' },
];


// Inline SVG icons keep the home-page bundle free of image files.
// Each path uses currentColor so the per-tool accent drives both the
// icon and the CTA arrow.
const ICON_MAP = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <rect x="3"  y="3"  width="11" height="11" stroke="currentColor" stroke-width="2"/>
    <rect x="18" y="3"  width="11" height="11" fill="currentColor"/>
    <rect x="3"  y="18" width="11" height="11" stroke="currentColor" stroke-width="2"/>
    <rect x="18" y="18" width="11" height="11" stroke="currentColor" stroke-width="2"/>
  </svg>
`;
const ICON_ISOLATION = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <circle cx="6"  cy="16" r="4" fill="currentColor"/>
    <circle cx="26" cy="8"  r="4" fill="currentColor"/>
    <circle cx="22" cy="25" r="4" fill="currentColor"/>
    <line x1="6" y1="16" x2="26" y2="8"  stroke="currentColor" stroke-width="1.6"/>
    <line x1="6" y1="16" x2="22" y2="25" stroke="currentColor" stroke-width="1.6"/>
  </svg>
`;
const ICON_AFFORD = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <rect x="3" y="3" width="26" height="26" rx="3" stroke="currentColor" stroke-width="2"/>
    <text x="16" y="22" text-anchor="middle"
          font-family="Bitter, Georgia, serif" font-size="18" font-weight="700"
          fill="currentColor">$</text>
  </svg>
`;
const ICON_HEALTH = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <path d="M13 4 L19 4 L19 13 L28 13 L28 19 L19 19 L19 28 L13 28 L13 19 L4 19 L4 13 L13 13 Z"
          fill="currentColor"/>
  </svg>
`;
const ICON_CARE = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <path d="M16 27 L7 18 C5 16 5 13 7 11 C9 9 12 9 14 11 L16 13 L18 11
             C20 9 23 9 25 11 C27 13 27 16 25 18 Z"
          fill="currentColor"/>
  </svg>
`;
const ICON_COMPARE = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <rect x="4"  y="9"  width="10" height="18" fill="currentColor"/>
    <rect x="18" y="4"  width="10" height="23" stroke="currentColor" stroke-width="2"/>
  </svg>
`;
const ICON_SUPPORT = `
  <svg viewBox="0 0 32 32" fill="none" aria-hidden="true">
    <path d="M4 15 L16 5 L28 15 L28 28 L4 28 Z"
          stroke="currentColor" stroke-width="2" fill="none"/>
    <text x="16" y="24" text-anchor="middle"
          font-family="Bitter, Georgia, serif" font-size="13" font-weight="800"
          fill="currentColor">$</text>
  </svg>
`;

const tools = [
  {
    key:   'affordability',
    title: 'Money & rent',
    body:  'See how far the Age Pension stretches in each area. Every Victorian area is ranked by affordability.',
    cta:   'Check affordability',
    to:    { name: 'affordability' },
    icon:  ICON_AFFORD,
  },
  {
    key:   'health-gap',
    title: 'Healthcare access',
    body:  'GP, hospital, pharmacy and aged care, compared against the Greater Melbourne baseline.',
    cta:   'Find good coverage',
    to:    { name: 'health-gap' },
    icon:  ICON_HEALTH,
  },
  {
    key:   'isolation',
    title: 'Community life',
    body:  "See an area's connectedness score, volunteering rate and nearby places to gather.",
    cta:   'See community life',
    to:    { name: 'isolation' },
    icon:  ICON_ISOLATION,
  },
  {
    key:   'compare',
    title: 'Compare areas',
    body:  'Put 2-4 areas side by side and see which one fits best across rent, healthcare, community and safety.',
    cta:   'Start comparing',
    to:    { name: 'compare' },
    icon:  ICON_COMPARE,
  },
  {
    key:   'map',
    title: 'Explore the map',
    body:  'Browse every Victorian area visually. Switch layers between affordability, connectedness, healthcare and more.',
    cta:   'Open the map',
    to:    { name: 'map' },
    icon:  ICON_MAP,
  },
  {
    key:   'care',
    title: 'Care advisor',
    body:  'A short questionnaire that points you to the right care service, with a separate path for carers.',
    cta:   'Start the quiz',
    to:    { name: 'care-navigator' },
    icon:  ICON_CARE,
  },
  {
    key:   'support',
    title: 'Renter support',
    body:  'Rent assistance, bond loans and tenancy programs for older Victorians who are renting.',
    cta:   'See programs',
    to:    { name: 'renter-support' },
    icon:  ICON_SUPPORT,
  },
];

const dataSources = [
  { name: 'ABS Census 2021',                       desc: 'Population, household composition, and community participation data across Victoria.' },
  { name: 'SEIFA 2021',                            desc: 'Socio-economic advantage and disadvantage indexes by area.' },
  { name: 'ABS boundary data 2021',                desc: 'Official geographic boundaries for every suburb and council area in Victoria.' },
  { name: 'National Health Services Directory 2023', desc: 'GP clinics, hospitals, pharmacies, community health centres, and aged care facilities.' },
  { name: 'DFFH Rental Report 2025',               desc: 'Median weekly rent by suburb, from the Victorian Department of Families, Fairness and Housing.' },
  { name: 'Crime Statistics Agency Victoria 2025', desc: 'Recorded offence rates and family violence data by local council area.' },
  { name: 'GEN Aged Care 2026',                    desc: 'Residential aged care places and home care packages at local council level.' },
  { name: 'Victorian Government open data 2026',   desc: 'Libraries, community centres, sports clubs, places of worship, cultural venues, swimming pools, and police stations.' },
  { name: 'PTV GTFS 2026',                         desc: 'Bus, train and tram timetables and stop locations across Victoria.' },
  { name: 'Future health needs forecast 2026',      desc: 'Our in-house forecast of GP, hospital, aged care and pharmacy demand across Victoria by 2026.' },
];

// Scroll-reveal using IntersectionObserver - triggers once per element
// as it enters the viewport. CSS transition handles the visual effect.
onMounted(() => {
  // Fetch real data for the sample area carousel.
  SAMPLE_CONFIGS.forEach((_, i) => loadCarouselArea(i));

  // store.searchResults is global Pinia state, so the dropdown was
  // re-appearing whenever the user came back to home from /area or /map.
  // Clear it on mount; if ?q= is present below, handleSearch refills it.
  store.searchResults = [];
  query.value = '';
  searched.value = false;

  // Pre-fill search if the 404 page linked here with ?q=SomeTown
  if (route.query.q) {
    query.value = String(route.query.q);
    handleSearch();
  }

  const observer = new IntersectionObserver(
    (entries) => {
      entries.forEach(entry => {
        if (entry.isIntersecting) {
          entry.target.classList.add('visible');
          observer.unobserve(entry.target);
        }
      });
    },
    { threshold: 0.1, rootMargin: '0px 0px -40px 0px' }
  );
  document.querySelectorAll('.scroll-reveal').forEach(el => observer.observe(el));
});

// Explicit search (Enter key or Search button): cancel any pending debounce
// and fire immediately so the user isn't waiting an extra 350ms.
async function handleSearch() {
  const q = query.value.trim();
  if (q.length < 2) return;
  clearTimeout(debounceTimer);
  searched.value = true;
  await store.search(q);
  // Single-match auto-navigate was removed: users want to type a few
  // suburbs in a row to compare before committing to a dashboard.
  // The user always has to click a result to open it now, even if
  // there is only one.
}

function goToArea(sa2Code) {
  router.push(`/area/${sa2Code}`);
}

function focusResult(index) {
  const items = document.querySelectorAll('#search-results .result-item');
  if (items[index]) items[index].focus();
}

// Carry-over fix from Iter 1: SA2s often span multiple postcodes
// (Carlton covers 3053 plus 3000, 3054, 3065). Show up to three so
// users see the right one for their suburb instead of just whichever
// row got loaded into sa2_profile.postcode. Falls back to the legacy
// single value if the API hasn't been updated yet.
function postcodeLabel(area) {
  const list = Array.isArray(area.postcodes) ? area.postcodes : [];
  if (list.length === 0) return area.postcode || '';
  if (list.length <= 3) return list.join(', ');
  return `${list.slice(0, 3).join(', ')} +${list.length - 3}`;
}

// Smooth-scroll to the tools section when the user clicks the cue.
// Honours prefers-reduced-motion (jumps instantly instead of animating).
function scrollToSearch() {
  window.scrollTo({ top: 0, behavior: 'smooth' });
  setTimeout(() => document.getElementById('location-input')?.focus(), 600);
}

function scrollToSection(id) {
  const target = document.getElementById(id);
  if (!target) return;
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  target.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
}

function scrollToTools() { scrollToSection('explore-tools'); }
</script>

<style scoped>
/* ── Design tokens ────────────────────────────────────────────────────────── */
.page {
  /* Brand palette - warm rust + dark editorial, distinct from the
     cream/forest-green starter template the project began with */
  --bg:       #FAFAF8;
  --surface:  #F2EDE7;
  --black:    #181410;
  --rust:     #BE3B1C;
  --rust-dk:  #98300F;
  --blue:     #2D4B8E;
  --muted:    #706B67;
  --border:   #E0DAD4;
  --white:    #FFFFFF;
  --green:    #256840;
  --amber:    #A05010;
  --shadow:   0 1px 4px rgba(24,20,16,0.08);

  /* Heading font: Bitter (slab serif) - distinct from Playfair, very readable */
  --font-display: 'Bitter', Georgia, serif;
  /* Body: Source Sans 3 - clean, functional, good at small sizes */
  --font-body: 'Source Sans 3', system-ui, sans-serif;

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  font-family: var(--font-body);
  font-size: 19px;
  color: var(--black);
  background: var(--bg);
}

/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .anim-1, .anim-2, .anim-3, .anim-4, .anim-5 {
    animation: none !important; opacity: 1 !important;
  }
  .dot-loader span  { animation: none !important; opacity: 1 !important; }
  .what-tick        { animation: none !important; }
  .scroll-reveal    { opacity: 1 !important; transform: none !important; transition: none !important; }
}

/* ── Page-load animations ─────────────────────────────────────────────────── */
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(20px); }
  to   { opacity: 1; transform: translateY(0); }
}

@keyframes slideIn {
  from { opacity: 0; transform: translateX(-16px); }
  to   { opacity: 1; transform: translateX(0); }
}

.anim-1 { animation: fadeUp 0.5s ease forwards;        opacity: 0; }
.anim-2 { animation: fadeUp 0.5s ease 0.08s forwards;  opacity: 0; }
.anim-3 { animation: fadeUp 0.5s ease 0.18s forwards;  opacity: 0; }
.anim-4 { animation: fadeUp 0.5s ease 0.28s forwards;  opacity: 0; }
.anim-5 { animation: fadeUp 0.5s ease 0.4s forwards;   opacity: 0; }

/* ── Scroll-reveal ────────────────────────────────────────────────────────── */
.scroll-reveal {
  opacity: 0;
  transform: translateY(24px);
  transition:
    opacity  0.55s ease var(--reveal-delay, 0s),
    transform 0.55s ease var(--reveal-delay, 0s);
}

.scroll-reveal.visible {
  opacity: 1;
  transform: translateY(0);
}

/* ── Navbar links (slotted into AppNavbar) ────────────────────────────────── */
.nav-links {
  display: flex;
  gap: 32px;
  align-items: center;
}

.nav-link {
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  color: var(--black);
  text-decoration: none;
  min-height: 44px;
  display: flex;
  align-items: center;
  position: relative;
  letter-spacing: 0.01em;
  transition: color 0.15s;
}

.nav-link::after {
  content: '';
  position: absolute;
  bottom: 14px;
  left: 0;
  width: 0;
  height: 2px;
  background: var(--rust);
  transition: width 0.2s ease;
}

.nav-link:hover        { color: var(--rust); }
.nav-link:hover::after { width: 100%; }

.nav-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 4px;
}

/* ── Hero ─────────────────────────────────────────────────────────────────── */
.hero {
  display: grid;
  grid-template-columns: 1fr 380px;
  gap: 64px;
  align-items: start;
  max-width: 1200px;
  margin: 0 auto;
  padding: 72px 48px 80px;
  width: 100%;
}

/* Plain text eyebrow - no pill, no dot, no border-radius */
.hero-eyebrow {
  font-family: var(--font-body);
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--rust);
  text-transform: uppercase;
  letter-spacing: 0.12em;
  margin: 0 0 20px;
}

/* Bitter 900 - very different from Playfair. Punchy, editorial. */
.hero-h1 {
  font-family: var(--font-display);
  font-size: clamp(3rem, 6vw, 5.2rem);
  font-weight: 900;
  line-height: 1.06;
  color: var(--black);
  margin: 0 0 24px;
  letter-spacing: -0.02em;
  text-wrap: balance;
}

/* The accent word gets the rust color + a short underline decoration */
.h1-accent {
  color: var(--rust);
  position: relative;
}

.h1-accent::after {
  content: '';
  position: absolute;
  left: 0;
  bottom: -4px;
  width: 100%;
  height: 3px;
  background: var(--rust);
  border-radius: 2px;
}

.hero-sub {
  font-size: 1.1rem;
  font-weight: 300;
  color: var(--muted);
  line-height: 1.75;
  margin: 0 0 36px;
  max-width: 480px;
}

/* ── Search ───────────────────────────────────────────────────────────────── */
.search-wrap {
  margin-bottom: 28px;
  position: relative;
}

/* Sharp input - no 16px border-radius, just 6px */
.search-field {
  display: flex;
  align-items: center;
  background: var(--white);
  border: 2px solid var(--border);
  border-radius: 6px;
  padding: 6px 6px 6px 20px;
  gap: 8px;
  transition: border-color 0.18s, box-shadow 0.18s;
}

.search-field.focused,
.search-field:focus-within {
  border-color: var(--rust);
  box-shadow: 0 0 0 3px rgba(190,59,28,0.1);
}

.search-field input {
  flex: 1;
  min-width: 0;
  border: none;
  outline: none;
  font-family: var(--font-body);
  font-size: 1rem;
  font-weight: 400;
  color: var(--black);
  background: transparent;
  min-height: 46px;
}

.search-field input::placeholder { color: var(--muted); }
/* Focus indicator handled by the parent .search-field:focus-within
   rule above; the input itself stays outline-less to avoid double-rings. */

.search-btn {
  background: var(--rust);
  color: var(--white);
  border: none;
  border-radius: 4px;
  padding: 13px 28px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 46px;
  min-width: 108px;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
  letter-spacing: 0.02em;
  transition: background 0.16s;
}

.search-btn:hover:not(:disabled) { background: var(--rust-dk); }
.search-btn:disabled              { opacity: 0.5; cursor: not-allowed; }
.search-btn:focus-visible         { outline: 2px solid var(--rust); outline-offset: 3px; }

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
  animation: dotBounce 1.1s ease-in-out infinite;
}

.dot-loader span:nth-child(2) { animation-delay: 0.18s; }
.dot-loader span:nth-child(3) { animation-delay: 0.36s; }

@keyframes dotBounce {
  0%, 80%, 100% { opacity: 0.3; transform: scale(0.8); }
  40%           { opacity: 1;   transform: scale(1); }
}

.search-tip {
  font-size: 0.82rem;
  color: var(--muted);
  margin: 8px 0 0;
  font-weight: 300;
}

/* Results dropdown */
@keyframes slideDown {
  from { opacity: 0; transform: translateY(-6px); }
  to   { opacity: 1; transform: translateY(0); }
}

.results-list {
  list-style: none;
  padding: 4px;
  margin: 8px 0 0;
  background: var(--white);
  border: 2px solid var(--black);
  border-radius: 6px;
  box-shadow: 4px 4px 0 var(--black);
  animation: slideDown 0.16s ease forwards;
  position: relative;
  z-index: 100;
}

.result-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 12px 14px;
  border-radius: 3px;
  cursor: pointer;
  min-height: 54px;
  gap: 12px;
  transition: background 0.1s;
}

.result-item:hover         { background: var(--surface); }
.result-item:focus-visible { outline: 2px solid var(--rust); outline-offset: -2px; background: var(--surface); }

.result-left {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.result-name {
  font-size: 0.95rem;
  font-weight: 600;
  color: var(--black);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.result-lga {
  font-size: 0.8rem;
  color: var(--muted);
  font-weight: 300;
}

.result-postcode {
  font-size: 0.78rem;
  font-weight: 600;
  color: var(--muted);
  background: var(--surface);
  padding: 3px 8px;
  border-radius: 3px;
  flex-shrink: 0;
  font-variant-numeric: tabular-nums;
  max-width: 180px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.search-msg {
  font-size: 0.88rem;
  margin: 8px 0 0;
  padding: 12px 16px;
  border-radius: 4px;
  line-height: 1.5;
  border-left: 3px solid currentColor;
}

.search-msg.error { background: #FBEAEA; color: #9B2323; }
.search-msg.empty { background: var(--surface); color: var(--muted); }
.search-msg-head {
  margin: 0 0 4px;
  font-weight: 700;
  color: inherit;
  font-family: var(--font-display);
}
.search-msg-body {
  margin: 0 0 10px;
  font-size: 0.9rem;
  line-height: 1.5;
  color: inherit;
  font-weight: 400;
}
.search-msg-btn {
  display: inline-flex;
  align-items: center;
  font-weight: 700;
  font-size: 0.88rem;
  color: var(--rust);
  text-decoration: none;
  letter-spacing: 0.02em;
}
.search-msg-btn:hover { text-decoration: underline; }
.search-msg-btn:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
  border-radius: 2px;
}

/* ── Secondary CTA: jump straight to the map ──────────────────────────────── */
.map-cta-link {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  margin-top: 12px;
  font-size: 0.92rem;
  font-weight: 600;
  color: var(--rust);
  text-decoration: none;
  letter-spacing: 0.01em;
}
.map-cta-link:hover { text-decoration: underline; color: var(--rust-dk); }
.map-cta-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
  border-radius: 2px;
}

/* ── What card (hero right) ───────────────────────────────────────────────── */
.hero-right {
  position: sticky;
  top: 88px;
}

/* ── Sample area carousel ─────────────────────────────────────────────────── */
.sample-carousel {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.carousel-track {
  position: relative;
  /* Fixed height so cards don't shift the layout when switching */
  height: 420px;
}

.what-card {
  border: 2px solid var(--black);
  border-radius: 6px;
  overflow: hidden;
  box-shadow: 5px 5px 0 var(--black);
  position: absolute;
  inset: 0;
  transition: opacity 0.28s ease, transform 0.28s ease;
  opacity: 0;
  pointer-events: none;
  transform: translateX(24px) scale(0.97);
  background: var(--white);
}

.what-card.card-active {
  opacity: 1;
  pointer-events: auto;
  transform: none;
  z-index: 3;
}

.what-card.card-behind {
  opacity: 0.1;
  transform: translateX(8px) scale(0.985);
  z-index: 2;
}

.what-card.card-behind2 {
  opacity: 0.05;
  transform: translateX(14px) scale(0.975);
  z-index: 1;
}

.carousel-nav {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 12px;
}

.carousel-arrow {
  width: 40px;
  height: 40px;
  border: 1.5px solid var(--black);
  border-radius: 50%;
  background: var(--white);
  color: var(--black);
  font-size: 1.4rem;
  line-height: 1;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  min-width: 40px;
  min-height: 40px;
  transition: background 0.14s, color 0.14s;
}
.carousel-arrow:hover { background: var(--black); color: var(--white); }
.carousel-arrow:focus-visible { outline: 2px solid var(--rust); outline-offset: 2px; }

.carousel-dots { display: flex; gap: 8px; align-items: center; }

.carousel-dot {
  width: 10px;
  height: 10px;
  min-width: 10px;
  min-height: 10px;
  border-radius: 50%;
  border: 1.5px solid var(--black);
  background: transparent;
  cursor: pointer;
  padding: 0;
  transition: background 0.14s;
}
.carousel-dot.active { background: var(--black); }
.carousel-dot:focus-visible { outline: 2px solid var(--rust); outline-offset: 2px; }

/* Photo header - gradient-based, no image dependency */
.what-photo-header {
  height: 100px;
  position: relative;
  display: flex;
  align-items: flex-end;
}
.what-photo-overlay {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  padding: 12px 16px;
  background: linear-gradient(to top, rgba(0,0,0,0.55), transparent);
}
.what-photo-label {
  font-family: var(--font-display);
  font-size: 0.88rem;
  font-weight: 700;
  color: rgba(255,255,255,0.9);
  letter-spacing: 0.01em;
}
.what-fit-badge {
  font-size: 0.72rem;
  font-weight: 700;
  padding: 3px 8px;
  border-radius: 999px;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}
.fit-good  { background: rgba(37,104,64,0.9);  color: #FFFFFF; }
.fit-mid   { background: rgba(160,80,16,0.9);  color: #FFFFFF; }
.fit-tight { background: rgba(142,28,20,0.9);  color: #FFFFFF; }

/* Score row */
.preview-scores {
  display: flex;
  align-items: center;
  gap: 0;
  padding: 16px 0 12px;
  border-bottom: 1px solid var(--border);
  margin-bottom: 12px;
}
.preview-score {
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 3px;
}
.preview-score-val {
  font-family: var(--font-display);
  font-size: 1.5rem;
  font-weight: 900;
  line-height: 1;
  letter-spacing: -0.02em;
}
.preview-score-val.green { color: #256840; }
.preview-score-val.amber { color: #A05010; }
.preview-score-val.red   { color: #8E1C14; }
.preview-denom {
  font-size: 0.7em;
  font-weight: 600;
}
.preview-score-label {
  font-size: 0.68rem;
  color: var(--muted);
  font-weight: 400;
  text-align: center;
  line-height: 1.3;
}
.preview-score-divider {
  width: 1px;
  height: 36px;
  background: var(--border);
  flex-shrink: 0;
}

/* Fact list */
.what-facts {
  display: flex;
  flex-direction: column;
  gap: 6px;
  margin-bottom: 14px;
}
.what-fact {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.88rem;
  color: var(--black);
  margin: 0;
}
.fact-icon { font-size: 1rem; flex-shrink: 0; }

/* CTA link */
.what-cta {
  display: inline-flex;
  align-items: center;
  font-size: 0.84rem;
  font-weight: 700;
  color: var(--rust);
  text-decoration: none;
  border-bottom: 1.5px solid transparent;
  transition: border-color 0.14s;
}
.what-cta:hover { border-bottom-color: var(--rust); }
.what-cta:focus-visible { outline: 2px solid var(--rust); outline-offset: 2px; }

@media (prefers-reduced-motion: reduce) {
  .what-card { transition: none; }
  .carousel-arrow { transition: none; }
  .carousel-dot { transition: none; }
}

/* Topographic lines - CSS-only terrain pattern, no image files needed.
   Suggests landscape and place without a real map asset. */
.what-topo {
  height: 72px;
  background-color: var(--rust);
  background-image:
    repeating-linear-gradient(
      0deg,
      transparent,
      transparent 10px,
      rgba(255,255,255,0.12) 10px,
      rgba(255,255,255,0.12) 11px
    ),
    repeating-linear-gradient(
      90deg,
      transparent,
      transparent 18px,
      rgba(255,255,255,0.06) 18px,
      rgba(255,255,255,0.06) 19px
    );
}

.what-body {
  padding: 16px 18px 16px;
  background: var(--white);
}

.what-heading {
  font-family: var(--font-display);
  font-size: 1rem;
  font-weight: 700;
  color: var(--black);
  margin: 0 0 18px;
  letter-spacing: -0.01em;
}

.what-list {
  list-style: none;
  padding: 0;
  margin: 0 0 20px;
  display: flex;
  flex-direction: column;
  gap: 0;
}

.what-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 0.92rem;
  font-weight: 400;
  color: var(--black);
  padding: 9px 0;
  border-bottom: 1px solid var(--border);
  line-height: 1.4;
}

.what-item:last-child { border-bottom: none; }

/* Square tick - CSS-only checkmark inside a rust-colored box */
.what-tick {
  width: 20px;
  height: 20px;
  min-width: 20px;
  background: var(--rust);
  border-radius: 3px;
  flex-shrink: 0;
  position: relative;
  align-self: center;
}

/* Classic L-rotated checkmark - right border + bottom border at 45deg */
.what-tick::after {
  content: '';
  position: absolute;
  left: 5px;
  top: 3px;
  width: 6px;
  height: 10px;
  border-right: 2.5px solid white;
  border-bottom: 2.5px solid white;
  transform: rotate(45deg);
}

.what-source {
  font-size: 0.75rem;
  color: var(--muted);
  margin: 0;
  font-weight: 300;
  line-height: 1.5;
  border-top: 1px solid var(--border);
  padding-top: 14px;
}

/* ── Scroll cue (sits inside the hero, right under the search) ───────────── */
.scroll-cue-wrap {
  display: flex;
  justify-content: flex-start;
  padding: 18px 0 0;
  background: transparent;
}

.scroll-cue {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  padding: 10px 18px 10px 20px;
  background: transparent;
  border: 1.5px solid var(--border);
  border-radius: 999px;
  color: var(--muted);
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.84rem;
  font-weight: 700;
  letter-spacing: 0.12em;
  text-transform: uppercase;
  cursor: pointer;
  transition: color 0.18s ease, border-color 0.18s ease, background 0.18s ease, transform 0.18s ease;
}

.scroll-cue:hover {
  color: var(--rust);
  border-color: var(--rust);
  background: var(--white);
  transform: translateY(1px);
}

.scroll-cue:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
}

.scroll-cue-arrow {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: var(--rust);
  animation: scroll-cue-bounce 1.8s ease-in-out infinite;
}

@keyframes scroll-cue-bounce {
  0%, 100% { transform: translateY(0); }
  50%      { transform: translateY(4px); }
}

@media (max-width: 560px) {
  .scroll-cue-wrap { padding: 14px 0 0; justify-content: center; }
  .scroll-cue       { padding: 9px 14px 9px 16px; font-size: 0.78rem; gap: 8px; }
  .carousel-track  { height: 360px; }
  .what-body       { padding: 12px 14px; }
  .preview-score-val { font-size: 1.3rem; }
  .carousel-arrow  { width: 36px; height: 36px; min-width: 36px; min-height: 36px; }
}

@media (prefers-reduced-motion: reduce) {
  .scroll-cue-arrow { animation: none; }
  .scroll-cue       { transition: none; }
}

/* ── Scope band ───────────────────────────────────────────────────────────── */
.scope-band {
  background: var(--black);
  display: grid;
  grid-template-columns: repeat(4, 1fr);
}

.scope-item {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  padding: 32px 36px;
  border-right: 1px solid rgba(255,255,255,0.08);
  gap: 8px;
}

.scope-item:last-child { border-right: none; }

.scope-num {
  font-family: var(--font-display);
  font-size: 2.2rem;
  font-weight: 900;
  color: var(--white);
  line-height: 1;
  letter-spacing: -0.03em;
  font-variant-numeric: tabular-nums;
}

.scope-desc {
  font-size: 0.82rem;
  color: rgba(255,255,255,0.45);
  font-weight: 300;
  line-height: 1.4;
}

/* ── Shared section styles ────────────────────────────────────────────────── */
.section-inner {
  max-width: 1100px;
  margin: 0 auto;
  padding: 0 48px;
}

.section-h2 {
  font-family: var(--font-display);
  font-size: clamp(1.9rem, 3.5vw, 2.6rem);
  font-weight: 900;
  color: var(--black);
  margin: 0 0 8px;
  letter-spacing: -0.025em;
  text-wrap: balance;
}

.section-lead {
  font-size: 0.95rem;
  color: var(--muted);
  margin: 0 0 48px;
  font-weight: 300;
}

/* ── How it works ─────────────────────────────────────────────────────────── */
/* scroll-margin-top accounts for the sticky navbar (72px) plus breathing room */
.steps-section {
  background: var(--white);
  border-top: 2px solid var(--black);
  border-bottom: 2px solid var(--black);
  padding: 88px 0;
  scroll-margin-top: 80px;
}

.steps-table {
  display: flex;
  flex-direction: column;
}

.step-row {
  display: grid;
  grid-template-columns: 120px 1fr;
  gap: 0;
  padding: 36px 0;
  border-bottom: 1px solid var(--border);
  align-items: center;
  transition: background 0.18s;
  border-radius: 4px;
  margin: 0 -16px;
  padding-left: 16px;
  padding-right: 16px;
}

.step-row:last-child { border-bottom: none; }
.step-row:hover      { background: var(--surface); }

/* Step left column - icon circle stacked above the numbered tag */
.step-tag-col {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

.step-tag {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-family: var(--font-body);
  font-size: 0.72rem;
  font-weight: 700;
  color: var(--rust);
  border: 2px solid var(--rust);
  padding: 4px 10px;
  border-radius: 4px;
  letter-spacing: 0.08em;
  min-width: 44px;
  min-height: 32px;
  transition: background 0.15s, color 0.15s;
}

.step-row:hover .step-tag {
  background: var(--rust);
  color: var(--white);
}

.step-content {
  padding-left: 32px;
  border-left: 2px solid var(--border);
  transition: border-color 0.2s;
}

.step-row:hover .step-content { border-left-color: var(--rust); }

.step-title {
  font-family: var(--font-display);
  font-size: 1.25rem;
  font-weight: 700;
  color: var(--black);
  margin: 0 0 8px;
  letter-spacing: -0.01em;
}

.step-body {
  font-size: 0.95rem;
  color: var(--muted);
  line-height: 1.7;
  margin: 0;
  font-weight: 300;
  max-width: 560px;
}

/* Step action link - takes the user to the relevant tool */
.step-link {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  margin-top: 14px;
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--rust);
  text-decoration: none;
  background: none;
  border: none;
  padding: 6px 0;
  cursor: pointer;
  font-family: var(--font-body);
  min-height: 44px;
  letter-spacing: 0.01em;
  transition: color 0.14s;
}
.step-link:hover { color: #98300F; }
.step-link:focus-visible { outline: 2px solid var(--rust); border-radius: 3px; outline-offset: 3px; }
.step-link-arrow {
  display: inline-block;
  transition: transform 0.16s ease;
}
.step-link:hover .step-link-arrow { transform: translateX(3px); }

/* When a step has two links (step 7) */
.step-links {
  display: flex;
  gap: 6px 24px;
  flex-wrap: wrap;
}
.step-links .step-link { margin-top: 14px; }

.steps-cue-wrap {
  display: flex;
  justify-content: flex-start;
  padding: 28px 0 4px;
}
.steps-cue {
  background: var(--black);
  color: var(--white);
  border-color: var(--black);
}
.steps-cue:hover {
  background: var(--rust);
  border-color: var(--rust);
  color: var(--white);
  transform: translateY(1px);
}

/* ── Explore the tools ────────────────────────────────────────────────────── */
.tools-section {
  padding: 88px 0;
  background: var(--white);
  border-top: 2px solid var(--black);
  border-bottom: 2px solid var(--black);
  scroll-margin-top: 80px;
}

/* ── 2 + 3 + 2 bento grid ────────────────────────────────────────────────
   Row 1: 2 wide cards (each span 3 of 6 cols) - the two most-used tools
   Row 2: 3 regular cards (each span 2 of 6 cols) - secondary tools
   Row 3: 2 wide cards (each span 3 of 6 cols) - support + care
   No orphan, intentional hierarchy, varied rhythm without odd sizes. */
.tools-grid {
  display: grid;
  grid-template-columns: repeat(6, 1fr);
  gap: 20px;
  margin-top: 40px;
}
.tool-card:nth-child(1),
.tool-card:nth-child(2) { grid-column: span 3; }

.tool-card:nth-child(3),
.tool-card:nth-child(4),
.tool-card:nth-child(5) { grid-column: span 2; }

.tool-card:nth-child(6),
.tool-card:nth-child(7) { grid-column: span 3; }

/* Wide cards (top/bottom rows) get a larger icon and slightly bigger title
   to use the extra horizontal space and signal visual hierarchy. */
.tool-card:nth-child(1) .tool-icon,
.tool-card:nth-child(2) .tool-icon,
.tool-card:nth-child(6) .tool-icon,
.tool-card:nth-child(7) .tool-icon {
  width: 64px;
  height: 64px;
}
.tool-card:nth-child(1) .tool-icon :deep(svg),
.tool-card:nth-child(2) .tool-icon :deep(svg),
.tool-card:nth-child(6) .tool-icon :deep(svg),
.tool-card:nth-child(7) .tool-icon :deep(svg) {
  width: 34px;
  height: 34px;
}
.tool-card:nth-child(1) .tool-title,
.tool-card:nth-child(2) .tool-title,
.tool-card:nth-child(6) .tool-title,
.tool-card:nth-child(7) .tool-title {
  font-size: 1.25rem;
}

/* Tool card: coloured header strip + white body + button CTA.
   Each card has a distinct accent colour so older users can
   re-find a favourite tool by colour, not just by reading. */
.tool-card {
  --tool-accent: #BE3B1C;
  --tool-light:  #FAEAE5;
  display: flex;
  flex-direction: column;
  background: #FFFFFF;
  border: 1.5px solid #E0DAD4;
  border-radius: 12px;
  text-decoration: none;
  color: var(--black);
  overflow: hidden;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
  box-shadow: 0 2px 10px rgba(24,20,16,0.07);
}
.tool-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 10px 28px rgba(24,20,16,0.13);
}
.tool-card:focus-visible {
  outline: 3px solid var(--tool-accent);
  outline-offset: 3px;
}

/* Per-card accent + light background tint */
.tool-card[data-tool="affordability"] { --tool-accent: #A05010; --tool-light: #FBF0E4; }
.tool-card[data-tool="health-gap"]    { --tool-accent: #256840; --tool-light: #E8F3EE; }
.tool-card[data-tool="isolation"]     { --tool-accent: #2D6A4F; --tool-light: #E6F2EC; }
.tool-card[data-tool="compare"]       { --tool-accent: #BE3B1C; --tool-light: #FAEAE5; }
.tool-card[data-tool="map"]           { --tool-accent: #2D4B8E; --tool-light: #E8EDF7; }
.tool-card[data-tool="care"]          { --tool-accent: #7A2C1E; --tool-light: #F5E8E5; }
.tool-card[data-tool="support"]       { --tool-accent: #5C4030; --tool-light: #F2EBE5; }

/* Header strip: coloured background + icon + title side by side.
   The ::after overlay adds a diagonal highlight that gives the flat
   colour some depth without needing a real gradient. */
.tool-header {
  display: flex;
  align-items: center;
  gap: 16px;
  padding: 22px 22px 18px;
  background: var(--tool-light);
  border-bottom: 2.5px solid var(--tool-accent);
  position: relative;
  overflow: hidden;
}
.tool-header::before {
  content: '';
  position: absolute;
  top: -30px; right: -30px;
  width: 100px; height: 100px;
  border-radius: 50%;
  background: var(--tool-accent);
  opacity: 0.07;
  pointer-events: none;
}
.tool-header::after {
  content: '';
  position: absolute;
  inset: 0;
  background: linear-gradient(135deg, transparent 50%, rgba(255,255,255,0.3) 100%);
  pointer-events: none;
}

.tool-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 52px;
  height: 52px;
  flex-shrink: 0;
  background: #FFFFFF;
  border-radius: 10px;
  color: var(--tool-accent);
  box-shadow: 0 2px 6px rgba(24,20,16,0.10);
}
.tool-icon :deep(svg) {
  width: 28px;
  height: 28px;
  display: block;
}

.tool-title {
  font-family: var(--font-display);
  font-size: 1.15rem;
  font-weight: 800;
  margin: 0;
  letter-spacing: -0.01em;
  line-height: 1.25;
  color: var(--black);
}

/* Body area: description + button */
.tool-body-wrap {
  display: flex;
  flex-direction: column;
  flex: 1;
  padding: 20px 22px 22px;
}

.tool-body {
  font-size: 0.97rem;
  color: #5A5450;
  line-height: 1.6;
  margin: 0 0 20px;
  flex: 1;
}

/* Full-width filled button CTA */
.tool-cta {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  font-family: var(--font-body);
  font-size: 0.97rem;
  font-weight: 700;
  color: #FFFFFF;
  background: var(--tool-accent);
  padding: 12px 18px;
  border-radius: 6px;
  min-height: 48px;
  letter-spacing: 0.01em;
  transition: filter 0.16s ease;
}
.tool-card:hover .tool-cta {
  filter: brightness(1.1);
}

.cta-arrow {
  display: inline-block;
  font-size: 1rem;
  transition: transform 0.18s ease;
}
.tool-card:hover .cta-arrow,
.tool-card:focus-visible .cta-arrow {
  transform: translateX(4px);
}

/* ── About the data ───────────────────────────────────────────────────────── */
.sources-section {
  background: var(--white);
  border-top: 2px solid var(--black);
  padding: 88px 0;
  scroll-margin-top: 80px;
}

.sources-list {
  display: flex;
  flex-direction: column;
}

.source-row {
  display: grid;
  grid-template-columns: 240px 1fr;
  gap: 32px;
  padding: 22px 0;
  border-bottom: 1px solid var(--border);
  align-items: baseline;
  transition: background 0.15s;
  border-radius: 4px;
  margin: 0 -16px;
  padding-left: 16px;
  padding-right: 16px;
}

.source-row:last-child { border-bottom: none; }
.source-row:hover      { background: var(--surface); }

.src-name {
  font-family: var(--font-display);
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--black);
  margin: 0;
}

.src-desc {
  font-size: 0.88rem;
  color: var(--muted);
  line-height: 1.65;
  margin: 0;
  font-weight: 300;
}

/* ── Footer ───────────────────────────────────────────────────────────────── */
.footer {
  background: var(--black);
  padding: 52px 48px 44px;
  margin-top: auto;
  border-top: 3px solid var(--rust);
}

.footer-inner {
  max-width: 1100px;
  margin: 0 auto;
}

.footer-logo-link {
  display: inline-flex;
  text-decoration: none;
  min-height: 44px;
  align-items: center;
  margin-bottom: 20px;
}

.footer-logo-link:focus-visible {
  outline: 2px solid rgba(255,255,255,0.7);
  outline-offset: 4px;
}

/* White container so the JPEG shows cleanly on the dark footer.
   Clean, intentional - many brand guides do this for dark backgrounds. */
.footer-logo-wrap {
  background: var(--white);
  border-radius: 6px;
  padding: 8px 14px;
  display: inline-flex;
  align-items: center;
}

.footer-logo-img {
  height: 44px;
  width: auto;
  display: block;
  object-fit: contain;
}

.footer-copy {
  font-size: 0.82rem;
  color: rgba(255,255,255,0.6);
  line-height: 1.75;
  max-width: 560px;
  font-weight: 300;
  margin: 0 0 8px;
}

.footer-legal {
  font-size: 0.75rem;
  color: rgba(255,255,255,0.6);
  font-weight: 300;
  margin: 0;
  line-height: 1.6;
}

/* ── Hero right - photo header ────────────────────────────────────────────── */
/* Victorian landscape photo (Unsplash, free to use). Overlaid with a
   gradient so the label below is always readable regardless of image. */
.what-photo-header {
  height: 160px;
  background-image: url('https://images.unsplash.com/photo-1506905925346-21bda4d32df4?auto=format&fit=crop&w=800&q=80');
  background-size: cover;
  background-position: center 60%;
  position: relative;
  overflow: hidden;
}

.what-photo-overlay {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    to bottom,
    rgba(24,20,16,0.15) 0%,
    rgba(24,20,16,0.65) 100%
  );
  display: flex;
  align-items: flex-end;
  padding: 12px 18px;
}

.what-photo-label {
  font-size: 0.7rem;
  font-weight: 600;
  color: rgba(255,255,255,0.82);
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

/* ── Reassurance strip ────────────────────────────────────────────────────── */
.reassure-strip {
  background: #EEF5EA;
  border-top: 1px solid #C8DCC0;
  border-bottom: 1px solid #C8DCC0;
  padding: 22px 48px;
}

.reassure-inner {
  max-width: 1100px;
  margin: 0 auto;
  display: flex;
  flex-wrap: wrap;
  gap: 10px 40px;
  align-items: center;
  justify-content: center;
}

.reassure-badge {
  display: flex;
  align-items: center;
  gap: 9px;
  font-size: 0.88rem;
  font-weight: 600;
  color: #2B5420;
}

/* Circle checkmark - CSS only, no image */
.reassure-icon {
  width: 22px;
  height: 22px;
  min-width: 22px;
  background: #2B5420;
  color: white;
  border-radius: 50%;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-size: 0.72rem;
  font-weight: 700;
  flex-shrink: 0;
}

/* ── Step icon circles ────────────────────────────────────────────────────── */
.step-icon-wrap {
  width: 48px;
  height: 48px;
  min-width: 48px;
  background: var(--rust);
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: background 0.15s, transform 0.15s;
}

.step-row:hover .step-icon-wrap {
  background: var(--rust-dk);
  transform: scale(1.08);
}

.step-icon {
  font-size: 1.25rem;
  line-height: 1;
  display: block;
}

/* ── Trust strip (deep green, before footer) ──────────────────────────────── */
.trust-strip {
  background: #163324;
  padding: 60px 48px;
}

.trust-inner {
  max-width: 1100px;
  margin: 0 auto;
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 64px;
  align-items: center;
}

.trust-head {
  font-family: var(--font-display);
  font-size: 1.5rem;
  font-weight: 700;
  color: #FFFFFF;
  margin: 0 0 14px;
  letter-spacing: -0.015em;
  line-height: 1.25;
}

.trust-body {
  font-size: 0.92rem;
  color: rgba(255,255,255,0.58);
  line-height: 1.75;
  margin: 0;
  font-weight: 300;
  max-width: 480px;
}

.trust-stats {
  display: flex;
  gap: 44px;
  flex-shrink: 0;
}

.trust-stat {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 5px;
}

.trust-num {
  font-family: var(--font-display);
  font-size: 2.4rem;
  font-weight: 900;
  color: #6FCF8D;
  line-height: 1;
  letter-spacing: -0.03em;
}

.trust-desc {
  font-size: 0.75rem;
  color: rgba(255,255,255,0.75);
  font-weight: 300;
  text-align: center;
  line-height: 1.35;
  max-width: 80px;
}

/* ── Screen reader utility ────────────────────────────────────────────────── */
.sr-only {
  position: absolute;
  width: 1px; height: 1px;
  padding: 0; margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  border: 0;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 1024px) {
  .hero           { padding: 56px 32px 64px; gap: 48px; }
  .section-inner  { padding: 0 32px; }
  .footer         { padding: 44px 32px 36px; }
  .scope-item     { padding: 28px 24px; }
  .reassure-strip { padding: 20px 32px; }
  .trust-strip    { padding: 48px 32px; }
  .trust-inner    { gap: 40px; }
  .quick-tools    { padding: 32px 32px; }
}

@media (max-width: 860px) {
  /* Collapse to 4-col so the 2+3+2 rhythm holds at tablet:
     wide cards span 2, narrow cards span 2 → 2 per row. */
  .tools-grid                    { grid-template-columns: repeat(4, 1fr); }
  .tool-card:nth-child(1),
  .tool-card:nth-child(2)        { grid-column: span 2; }
  .tool-card:nth-child(3),
  .tool-card:nth-child(4),
  .tool-card:nth-child(5)        { grid-column: span 2; }
  .tool-card:nth-child(6),
  .tool-card:nth-child(7)        { grid-column: span 2; }

  .hero          { grid-template-columns: 1fr; gap: 40px; }
  .hero-right    { position: static; }
  .carousel-track { height: 380px; }
  .scope-band    { grid-template-columns: repeat(2, 1fr); }
  .scope-item:nth-child(2) { border-right: none; }
  .source-row    { grid-template-columns: 1fr; gap: 6px; }
  .trust-inner   { grid-template-columns: 1fr; gap: 32px; }
  .trust-stats   { justify-content: flex-start; gap: 32px; }
}

@media (max-width: 640px) {
  .navbar       { padding: 0 20px; height: 64px; }
  .nav-logo-img { height: 48px; }

  .hero         { padding: 40px 20px 52px; }
  .hero-h1      { font-size: 2.6rem; }
  .hero-sub     { font-size: 1rem; }

  .quick-tools      { padding: 24px 20px; }
  .quick-tools-grid { grid-template-columns: 1fr 1fr; gap: 8px; }
  .quick-tool       { min-height: 80px; padding: 12px 14px 10px; }

  .scope-band   { grid-template-columns: 1fr 1fr; }
  .scope-item   { padding: 24px 18px; }

  .section-inner { padding: 0 20px; }
  .steps-section,
  .tools-section,
  .sources-section { padding: 64px 0; }

  /* Single column on mobile - reset all column spans */
  .tools-grid              { grid-template-columns: 1fr; gap: 12px; margin-top: 28px; }
  .tool-card:nth-child(n)  { grid-column: span 1; }
  /* Reset wide-card icon sizes back to standard on mobile */
  .tool-card:nth-child(1) .tool-icon,
  .tool-card:nth-child(2) .tool-icon,
  .tool-card:nth-child(6) .tool-icon,
  .tool-card:nth-child(7) .tool-icon  { width: 48px; height: 48px; }
  .tool-card:nth-child(1) .tool-icon :deep(svg),
  .tool-card:nth-child(2) .tool-icon :deep(svg),
  .tool-card:nth-child(6) .tool-icon :deep(svg),
  .tool-card:nth-child(7) .tool-icon :deep(svg) { width: 26px; height: 26px; }
  .tool-header    { padding: 18px 18px 14px; gap: 12px; }
  .tool-body-wrap { padding: 16px 18px 18px; }

  .step-row  { grid-template-columns: 80px 1fr; padding: 28px 12px; margin: 0 -12px; }
  .step-content { padding-left: 20px; }
  .step-icon-wrap { width: 40px; height: 40px; }
  .step-icon      { font-size: 1.1rem; }

  .reassure-strip { padding: 18px 20px; }
  .reassure-inner { gap: 8px 24px; }
  .reassure-badge { font-size: 0.82rem; }

  .trust-strip  { padding: 40px 20px; }
  .trust-head   { font-size: 1.2rem; }
  .trust-stats  { gap: 24px; }
  .trust-num    { font-size: 1.9rem; }

  .footer    { padding: 40px 20px 32px; }

  .search-btn { padding: 12px 18px; min-width: 86px; font-size: 0.9rem; }
}
</style>
