<template>
  <div class="page">

    <AppNavbar aria-label="Site navigation" />

    <main id="main-content" class="content" role="main">

      <div class="not-found-inner">

        <!-- Left: the explanation -->
        <div class="nf-left">
          <p class="nf-eyebrow" aria-hidden="true">404</p>
          <h1>That page doesn't exist</h1>
          <p class="nf-detail">
            The link may be broken, or the area you searched for
            isn't in our dataset yet. Victoria has 525+ SA2 regions -
            try searching by suburb name or postcode from the home page.
          </p>
          <RouterLink to="/" class="home-link">Back to search</RouterLink>
        </div>

        <!-- Right: shortcut to popular areas via search -->
        <aside class="nf-right" aria-label="Popular areas to search">
          <p class="nf-towns-label">Popular areas to search</p>
          <ul class="nf-towns" role="list">
            <li v-for="town in popularAreas" :key="town.name">
              <RouterLink
                :to="{ path: '/', query: { q: town.name } }"
                class="nf-town-link"
                :aria-label="'Search for ' + town.name + ' in ' + town.region"
              >
                <span class="nf-town-name">{{ town.name }}</span>
                <span class="nf-town-region">{{ town.region }}</span>
                <span class="nf-arrow" aria-hidden="true">→</span>
              </RouterLink>
            </li>
          </ul>
        </aside>

      </div>

    </main>

    <footer class="footer" role="contentinfo">
      <p>Built for Victorians planning their next move.</p>
    </footer>

  </div>
</template>

<script setup>
import { RouterLink } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';

// A handful of well-known regional areas so the 404 page stays useful
const popularAreas = [
  { name: 'Ballarat',    region: 'Central Highlands' },
  { name: 'Bendigo',     region: 'Loddon Campaspe' },
  { name: 'Geelong',     region: 'Barwon' },
  { name: 'Shepparton',  region: 'Hume' },
  { name: 'Warrnambool', region: 'South West' },
];
</script>

<style scoped>
/* ── Design tokens ────────────────────────────────────────────────────────── */
.page {
  --bg:      #FAFAF8;
  --black:   #181410;
  --rust:    #BE3B1C;
  --rust-dk: #98300F;
  --border:  #E0DAD4;
  --surface: #F2EDE7;
  --white:   #FFFFFF;
  --muted:   #706B67;

  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: var(--bg);
  font-family: var(--font-body);
  font-size: 19px;
  color: var(--black);
}

/* ── Main content ─────────────────────────────────────────────────────────── */
.content {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 72px 48px;
}

.not-found-inner {
  max-width: 960px;
  width: 100%;
  display: grid;
  grid-template-columns: 1fr 320px;
  gap: 72px;
  align-items: start;
}

/* ── Left column ──────────────────────────────────────────────────────────── */
@keyframes slideUp {
  from { opacity: 0; transform: translateY(20px); }
  to   { opacity: 1; transform: translateY(0); }
}

@media (prefers-reduced-motion: reduce) {
  .nf-eyebrow, h1, .nf-detail, .home-link { animation: none !important; opacity: 1 !important; }
}

/* The 404 sits as a decorative label above the heading, not the heading itself */
.nf-eyebrow {
  font-family: var(--font-display);
  font-size: 0.72rem;
  font-weight: 700;
  color: var(--rust);
  text-transform: uppercase;
  letter-spacing: 0.15em;
  margin: 0 0 20px;
  display: flex;
  align-items: center;
  gap: 10px;
  animation: slideUp 0.4s ease forwards;
  opacity: 0;
}

.nf-eyebrow::before {
  content: '';
  display: inline-block;
  width: 32px;
  height: 2px;
  background: var(--rust);
}

h1 {
  font-family: var(--font-display);
  font-size: clamp(2rem, 4.5vw, 3.2rem);
  font-weight: 900;
  color: var(--black);
  margin: 0 0 24px;
  letter-spacing: -0.025em;
  line-height: 1.1;
  animation: slideUp 0.45s ease 0.07s forwards;
  opacity: 0;
}

.nf-detail {
  font-size: 1rem;
  color: var(--muted);
  max-width: 420px;
  line-height: 1.75;
  margin: 0 0 40px;
  font-weight: 300;
  animation: slideUp 0.45s ease 0.14s forwards;
  opacity: 0;
}

.home-link {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  background: var(--black);
  color: #fff;
  text-decoration: none;
  border-radius: 4px;
  padding: 14px 28px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  letter-spacing: 0.02em;
  min-height: 44px;
  transition: background 0.18s;
  animation: slideUp 0.45s ease 0.22s forwards;
  opacity: 0;
}

.home-link::after {
  content: '→';
  font-size: 1rem;
}

.home-link:hover      { background: var(--rust); }
.home-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
}

/* ── Right column - quick-jump towns ─────────────────────────────────────── */
.nf-right {
  background: var(--white);
  border: 2px solid var(--black);
  border-radius: 6px;
  box-shadow: 4px 4px 0 var(--black);
  overflow: hidden;
  animation: slideUp 0.5s ease 0.1s forwards;
  opacity: 0;
}

.nf-towns-label {
  font-size: 0.78rem;
  font-weight: 700;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.1em;
  margin: 0;
  padding: 16px 20px 12px;
  border-bottom: 1px solid var(--border);
  background: var(--surface);
}

.nf-towns {
  list-style: none;
  padding: 0;
  margin: 0;
}

.nf-town-link {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 14px 20px;
  text-decoration: none;
  border-bottom: 1px solid var(--border);
  transition: background 0.12s;
  min-height: 56px;
}

.nf-towns li:last-child .nf-town-link {
  border-bottom: none;
}

.nf-town-link:hover {
  background: var(--surface);
}

.nf-town-link:hover .nf-arrow {
  transform: translateX(3px);
  color: var(--rust);
}

.nf-town-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: -2px;
}

.nf-town-name {
  font-family: var(--font-display);
  font-size: 0.95rem;
  font-weight: 700;
  color: var(--black);
  flex: 1;
}

.nf-town-region {
  font-size: 0.78rem;
  color: var(--muted);
  font-weight: 300;
}

.nf-arrow {
  font-size: 0.95rem;
  color: var(--muted);
  transition: transform 0.15s, color 0.15s;
  flex-shrink: 0;
}

/* ── Footer ───────────────────────────────────────────────────────────────── */
.footer {
  text-align: center;
  padding: 28px 24px;
  border-top: 1px solid var(--border);
}

.footer p {
  font-size: 0.82rem;
  color: var(--muted);
  font-weight: 300;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 720px) {
  .content          { padding: 48px 20px; }
  .not-found-inner  { grid-template-columns: 1fr; gap: 40px; }
}

@media (max-width: 480px) {
  .content { padding: 40px 16px; }
}
</style>
