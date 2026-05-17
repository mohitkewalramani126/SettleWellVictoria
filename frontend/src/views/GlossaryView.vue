<!--
  Full glossary listing. Every term defined in useGlossary.js renders
  here. The popover component links here with a hash like
  #term-sa2 so the user lands on the right card. Keep this view
  scannable — older readers should be able to skim the bold labels and
  decide whether to read the longer body.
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
        <span class="hero-rule anim-rule" aria-hidden="true"></span>
        <h1 class="anim-h1">Glossary</h1>
        <p class="lede anim-lede">
          Plain-language explainers for the terms used across SettleWell
          Victoria. Built so you can skim as you read; every flagged
          term on the site links back here.
        </p>
      </header>

      <!-- A-Z jump bar. Only renders letters that actually have terms. -->
      <nav v-if="jumpLetters.length" class="jump-bar" aria-label="Jump to letter">
        <a
          v-for="letter in jumpLetters"
          :key="letter"
          :href="`#letter-${letter}`"
          class="jump-link"
        >{{ letter }}</a>
      </nav>

      <section
        v-for="group in grouped"
        :key="group.letter"
        :id="`letter-${group.letter}`"
        class="letter-group"
        :aria-labelledby="`letter-h-${group.letter}`"
      >
        <h2 :id="`letter-h-${group.letter}`" class="letter-h">{{ group.letter }}</h2>

        <article
          v-for="entry in group.entries"
          :key="entry.key"
          :id="`term-${entry.key}`"
          class="term-card"
        >
          <header class="term-head">
            <h3 class="term-label">{{ entry.label }}</h3>
            <p v-if="entry.title && entry.title !== entry.label" class="term-title">
              {{ entry.title }}
            </p>
          </header>
          <p class="term-body">{{ entry.long || entry.short }}</p>
        </article>
      </section>

      <NextStepsRow :links="[
        { label: 'Open the map', body: 'See every Victorian area at a glance', icon: '◎', accent: 'blue', to: { name: 'map' } },
        { label: 'Compare areas', body: 'Put 2-4 suburbs side by side', icon: '⇆', accent: 'rust', to: { name: 'compare' } },
        { label: 'Find rent help', body: 'Programs for older Victorian renters', icon: '$', accent: 'green', to: { name: 'renter-support' } },
      ]" />
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { computed, nextTick, onMounted } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import AppNavbar    from '../components/AppNavbar.vue';
import AppFooter    from '../components/AppFooter.vue';
import NextStepsRow from '../components/NextStepsRow.vue';
import { GLOSSARY_TERMS } from '../composables/useGlossary';

const route  = useRoute();
const router = useRouter();

function goBack() {
  if (window.history.length > 1) router.back();
  else router.push({ name: 'home' });
}

// Sort entries A-Z by their visible label, then group by first letter.
const sortedEntries = computed(() =>
  Object.entries(GLOSSARY_TERMS)
    .map(([key, t]) => ({ key, ...t }))
    .sort((a, b) => a.label.localeCompare(b.label, 'en'))
);

const grouped = computed(() => {
  const map = new Map();
  for (const e of sortedEntries.value) {
    const letter = (e.label[0] || '#').toUpperCase();
    if (!map.has(letter)) map.set(letter, []);
    map.get(letter).push(e);
  }
  return [...map.entries()].map(([letter, entries]) => ({ letter, entries }));
});

const jumpLetters = computed(() => grouped.value.map(g => g.letter));

// Honour the #term-xxx hash. The router does this on load but only
// for ids that exist at mount time, so we re-run after the v-for has
// rendered.
onMounted(async () => {
  await nextTick();
  if (route.hash) {
    const el = document.querySelector(route.hash);
    if (el) {
      const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      el.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'start' });
    }
  }
});
</script>

<style scoped>
.page {
  min-height: 100vh;
  background: #FAFAF8;
  display: flex;
  flex-direction: column;
}

.content {
  max-width: 760px;
  margin: 0 auto;
  padding: 36px 24px 56px;
  flex: 1;
  width: 100%;
}

/* ── Back button ──────────────────────────────────────────────────── */
.back-btn {
  background: transparent;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  padding: 8px 14px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.9rem;
  font-weight: 600;
  color: #181410;
  cursor: pointer;
  min-height: 40px;
}
.back-btn:hover         { background: #F2EDE7; color: #BE3B1C; border-color: #BE3B1C; }
.back-btn:focus-visible { outline: 3px solid #BE3B1C; outline-offset: 2px; }

/* ── Hero ─────────────────────────────────────────────────────────── */
.hero {
  position: relative;
  padding: 18px 0 26px;
  margin-bottom: 26px;
  border-bottom: 1px solid #E0DAD4;
}
.hero-rule {
  position: absolute;
  left: 0; top: 0;
  width: 56px; height: 3px;
  background: #BE3B1C;
}
.hero h1 {
  margin: 14px 0 8px;
  font-family: 'Bitter', Georgia, serif;
  font-size: clamp(1.8rem, 4vw, 2.4rem);
  font-weight: 900;
  letter-spacing: -0.02em;
  color: #181410;
}
.lede {
  margin: 0;
  max-width: 62ch;
  font-size: 1rem;
  line-height: 1.6;
  color: #181410;
}

/* ── Jump bar ─────────────────────────────────────────────────────── */
.jump-bar {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  padding: 12px;
  margin-bottom: 22px;
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-left: 4px solid #BE3B1C;
  border-radius: 4px;
}
.jump-link {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 32px;
  height: 32px;
  padding: 0 8px;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 0.9rem;
  color: #181410;
  text-decoration: none;
  transition: background 0.14s, border-color 0.14s, color 0.14s;
}
.jump-link:hover         { background: #FFFFFF; border-color: #BE3B1C; color: #BE3B1C; }
.jump-link:focus-visible { outline: 3px solid #BE3B1C; outline-offset: 2px; }

/* ── Letter group + term cards ────────────────────────────────────── */
.letter-group {
  margin-bottom: 28px;
  scroll-margin-top: 96px;
}
.letter-h {
  margin: 0 0 12px;
  padding-bottom: 6px;
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.3rem;
  font-weight: 900;
  letter-spacing: -0.01em;
  color: #BE3B1C;
  border-bottom: 2px solid #BE3B1C;
}

.term-card {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  padding: 18px 22px;
  margin-bottom: 12px;
  scroll-margin-top: 96px;
}
.term-card:target {
  border-color: #BE3B1C;
  box-shadow: 0 0 0 2px rgba(190, 59, 28, 0.18);
}
.term-head { margin-bottom: 6px; }
.term-label {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.15rem;
  font-weight: 800;
  letter-spacing: -0.01em;
  color: #181410;
}
.term-title {
  margin: 2px 0 0;
  font-size: 0.78rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.term-body {
  margin: 0;
  font-size: 0.96rem;
  line-height: 1.65;
  color: #181410;
}

/* ── Entry animation ──────────────────────────────────────────────── */
.anim-rule { animation: rule-grow 0.4s ease-out both; }
.anim-h1   { animation: fade-up 0.5s ease-out 0.1s both; }
.anim-lede { animation: fade-up 0.5s ease-out 0.2s both; }

@keyframes rule-grow { from { width: 0; }   to { width: 56px; } }
@keyframes fade-up   { from { opacity: 0; transform: translateY(8px); } to { opacity: 1; transform: translateY(0); } }

@media (prefers-reduced-motion: reduce) {
  .anim-rule, .anim-h1, .anim-lede { animation: none; }
}

@media (max-width: 640px) {
  .content    { padding: 28px 16px 44px; }
  .term-card  { padding: 16px 18px; }
  .jump-link  { min-width: 30px; height: 30px; font-size: 0.85rem; }
}
</style>
