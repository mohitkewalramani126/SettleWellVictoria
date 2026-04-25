<!--
  Epic 2.2 - Rental Affordability Calculator
  Owner: Leticia (UI), Sheng (data), Anmol (API).
  Acceptance: income input (Age Pension default), list of affordable
  SA2s, map overlay, 30% rental-stress threshold flag.
  This file is a scaffold. Replace with the real calculator layout.
-->
<template>
  <div class="page">
    <AppNavbar aria-label="Site navigation" />

    <main id="main-content" class="content" role="main">
      <header class="hero">
        <p class="eyebrow">Iteration 2 - Epic 2.2</p>
        <h1>Rental Affordability Calculator</h1>
        <p class="lede">
          Enter a weekly income or accept the Age Pension default to see
          which SA2s have a median rent that fits the budget.
        </p>
      </header>

      <section class="placeholder" aria-label="Coming soon">
        <p>Calculator form, results list and map overlay will sit here.</p>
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
.content { max-width: 960px; margin: 0 auto; padding: 64px 24px; }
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
