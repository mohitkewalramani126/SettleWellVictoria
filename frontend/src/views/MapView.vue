<!--
  Epic 2.4 - Interactive Map
  Owner: Leticia (Leaflet UI, custom controls), Yash (boundaries +
  facility data), Anmol (API).
  Acceptance: choropleth toggles between isolation, affordability and
  health-gap; custom SVG facility pins; readable tooltips; under 2s
  initial paint on a regional connection.
  Map design rules live in CLAUDE.md - read them before styling.
  This file is a scaffold. Replace with the real Leaflet map.
-->
<template>
  <div class="page">
    <AppNavbar aria-label="Site navigation" />

    <main id="main-content" class="content" role="main">
      <header class="hero">
        <p class="eyebrow">Iteration 2 - Epic 2.4</p>
        <h1>Interactive Victoria Map</h1>
        <p class="lede">
          SA2 choropleth with isolation, affordability and health-gap
          layers. Facility pins for GPs, libraries and community
          centres.
        </p>
      </header>

      <section class="placeholder" aria-label="Coming soon">
        <p>Leaflet map with custom tile provider, layer toggle and
          facility overlay will mount here.</p>
      </section>
    </main>
  </div>
</template>

<script setup>
import AppNavbar from '../components/AppNavbar.vue';
</script>

<style scoped>
.page {
  --bg: #FAFAF8; --black: #181410; --rust: #BE3B1C; --muted: #706B67;
  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;
  min-height: 100vh; background: var(--bg);
  font-family: var(--font-body); color: var(--black);
}
.content { max-width: 1100px; margin: 0 auto; padding: 64px 24px; }
.eyebrow {
  font-family: var(--font-display); font-size: 0.78rem; font-weight: 700;
  color: var(--rust); text-transform: uppercase; letter-spacing: 0.15em;
  margin: 0 0 16px;
}
h1 {
  font-family: var(--font-display); font-size: clamp(2rem, 4vw, 2.8rem);
  font-weight: 900; margin: 0 0 16px; letter-spacing: -0.02em;
}
.lede { font-size: 1.05rem; color: var(--muted); max-width: 56ch; line-height: 1.6; }
.placeholder {
  margin-top: 48px; padding: 32px; border: 2px dashed #D8D2CC;
  border-radius: 6px; color: var(--muted);
}
</style>
