<!--
  Epic 2.5 - Care Navigator
  Wizard takes the user through Shunda's branching flow. When they
  reach an outcome, this view fetches the full outcome details from
  /api/care-navigator/match and shows the recommendation panel.
  Carer support resources stay visible alongside.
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
        <h1 class="anim-h1">Care Navigator</h1>
        <p class="lede anim-lede">
          A short set of questions points you to the care services most
          relevant to your situation. There is a separate path if you
          are caring for someone else.
        </p>
      </header>

      <div class="layout scroll-reveal">

        <!-- Wizard / outcome -->
        <section class="primary-col">
          <CareNavigatorWizard
            v-show="!outcome"
            ref="wizardRef"
            @complete="onComplete"
          />

          <article v-if="outcome" class="outcome" aria-live="polite">
            <p class="outcome-meta">
              <span v-if="outcome.carer_pathway">Carer pathway</span>
              <span v-else>Recommendation</span>
            </p>
            <h2 class="outcome-head">{{ outcome.headline }}</h2>
            <p class="outcome-body">{{ outcome.description }}</p>

            <h3 class="outcome-h3" v-if="outcome.next_steps?.length">Next steps</h3>
            <ol class="next-steps" v-if="outcome.next_steps?.length">
              <li v-for="(step, i) in outcome.next_steps" :key="i">{{ step }}</li>
            </ol>

            <h3 class="outcome-h3" v-if="outcome.resource_links?.length">Useful links</h3>
            <ul class="links" v-if="outcome.resource_links?.length">
              <li v-for="link in outcome.resource_links" :key="link.url">
                <a :href="link.url" target="_blank" rel="noopener noreferrer">
                  {{ link.label }}
                  <span class="ext" aria-label="opens in a new tab">↗</span>
                </a>
              </li>
            </ul>

            <div class="outcome-actions">
              <p class="outcome-actions-label">Now that you have a path, here's where to take it:</p>
              <div class="outcome-actions-grid">
                <RouterLink :to="{ name: 'renter-support' }" class="outcome-cta" data-accent="green">
                  <span class="outcome-cta-icon" aria-hidden="true">$</span>
                  <span class="outcome-cta-text">
                    <span class="outcome-cta-label">See programs you qualify for</span>
                    <span class="outcome-cta-body">Rent help, bond loans and other support</span>
                  </span>
                  <span class="outcome-cta-arrow" aria-hidden="true">→</span>
                </RouterLink>
                <RouterLink :to="{ name: 'home' }" class="outcome-cta" data-accent="rust">
                  <span class="outcome-cta-icon" aria-hidden="true">🔍</span>
                  <span class="outcome-cta-text">
                    <span class="outcome-cta-label">Find an area to live</span>
                    <span class="outcome-cta-body">Look up a suburb's rent, healthcare and safety</span>
                  </span>
                  <span class="outcome-cta-arrow" aria-hidden="true">→</span>
                </RouterLink>
                <RouterLink :to="{ name: 'compare' }" class="outcome-cta" data-accent="blue">
                  <span class="outcome-cta-icon" aria-hidden="true">⇆</span>
                  <span class="outcome-cta-text">
                    <span class="outcome-cta-label">Compare areas side by side</span>
                    <span class="outcome-cta-body">Put 2-4 suburbs next to each other</span>
                  </span>
                  <span class="outcome-cta-arrow" aria-hidden="true">→</span>
                </RouterLink>
              </div>
              <button type="button" class="restart-link" @click="restart">
                Or retake the questionnaire
              </button>
            </div>
          </article>

          <p v-if="loadingOutcome" class="loading" aria-live="polite">Loading recommendation…</p>
          <p v-else-if="matchError" class="error" role="alert">{{ matchError }}</p>
        </section>

        <!-- Carer support sidebar -->
        <aside class="support-col" aria-labelledby="cs-h2" v-if="carerSupport">
          <div class="support-card">
            <h2 id="cs-h2" class="support-h2">{{ carerSupport.headline }}</h2>
            <p class="support-body">{{ carerSupport.description }}</p>
            <ul class="support-links">
              <li v-for="link in carerSupport.links" :key="link.url">
                <a :href="link.url" target="_blank" rel="noopener noreferrer">
                  {{ link.label }}
                  <span class="ext" aria-label="opens in a new tab">↗</span>
                </a>
              </li>
            </ul>
            <p class="support-foot">
              In an emergency, call <strong>000</strong>.
            </p>
          </div>
        </aside>

      </div>
    </main>

    <AppFooter />
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue';
import { RouterLink, useRouter } from 'vue-router';
import AppNavbar from '../components/AppNavbar.vue';
import AppFooter from '../components/AppFooter.vue';
import CareNavigatorWizard from '../components/CareNavigatorWizard.vue';
import { useScrollReveal } from '../composables/useScrollReveal';
import api from '../services/api';

useScrollReveal();

const router = useRouter();
function goBack() {
  if (window.history.length > 1) router.back();
  else router.push('/');
}

const wizardRef     = ref(null);
const outcome       = ref(null);
const loadingOutcome = ref(false);
const matchError    = ref(null);
const carerSupport  = ref(null);

onMounted(async () => {
  try {
    carerSupport.value = await api.getCarerSupport();
  } catch {
    // Sidebar is supplementary - if it fails to load, hide it.
    carerSupport.value = null;
  }
});

async function onComplete({ outcome_tag, answers }) {
  loadingOutcome.value = true;
  matchError.value = null;
  try {
    const res = await api.matchCareServices({ answers });
    outcome.value = res.outcome;
  } catch (err) {
    matchError.value = err.message;
    outcome.value = null;
  } finally {
    loadingOutcome.value = false;
  }
}

function restart() {
  outcome.value = null;
  matchError.value = null;
  wizardRef.value?.reset();
}
</script>

<style scoped>
.page {
  --bg: #FAFAF8; --black: #181410; --rust: #BE3B1C; --muted: #706B67;
  --border: #E0DAD4; --surface: #F2EDE7;
  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;
  min-height: 100vh; background: var(--bg);
  font-family: var(--font-body); color: var(--black);
  display: flex;
  flex-direction: column;
}

@keyframes heroFadeUp {
  from { opacity: 0; transform: translateY(18px); }
  to   { opacity: 1; transform: translateY(0); }
}
@keyframes heroRuleIn {
  from { opacity: 0; transform: scaleX(0); }
  to   { opacity: 1; transform: scaleX(1); }
}
.anim-rule { animation: heroRuleIn 0.45s ease forwards; opacity: 0; transform-origin: left; }
.anim-h1   { animation: heroFadeUp 0.5s ease 0.08s forwards; opacity: 0; }
.anim-lede { animation: heroFadeUp 0.5s ease 0.18s forwards; opacity: 0; }

.hero-rule {
  display: block;
  width: 48px;
  height: 3px;
  background: var(--rust);
  margin-bottom: 18px;
  border-radius: 2px;
}

.scroll-reveal {
  opacity: 0;
  transform: translateY(24px);
  transition: opacity 0.55s ease, transform 0.55s ease;
}
.scroll-reveal.visible {
  opacity: 1;
  transform: translateY(0);
}

@media (prefers-reduced-motion: reduce) {
  .anim-rule, .anim-h1, .anim-lede,
  .scroll-reveal {
    animation: none !important;
    transition: none !important;
    opacity: 1 !important;
    transform: none !important;
  }
}
.back-btn {
  display: inline-flex; align-items: center;
  gap: 6px;
  text-decoration: none; color: var(--black);
  font-size: 0.95rem; font-weight: 600;
  padding: 8px 14px;
  border: 1px solid var(--muted); border-radius: 4px;
  min-height: 44px; background: transparent;
  cursor: pointer;
  font-family: var(--font-body);
}
.back-btn:hover { border-color: var(--rust); color: var(--rust); }
.back-btn:focus-visible {
  outline: 3px solid var(--rust);
  outline-offset: 2px;
}

.content { max-width: 1080px; margin: 0 auto; padding: 56px 24px 80px; }

.hero { margin-bottom: 32px; }
h1 {
  font-family: var(--font-display);
  font-size: clamp(2rem, 4vw, 2.8rem);
  font-weight: 900; margin: 0 0 12px; letter-spacing: -0.02em;
  text-wrap: balance;
}
.lede {
  font-size: 1.05rem; color: var(--muted);
  max-width: 60ch; line-height: 1.6;
  margin: 0;
}

.layout {
  display: grid;
  grid-template-columns: 1fr 320px;
  gap: 32px;
  align-items: start;
}

/* ── Outcome card ─────────────────────────────────────────────────────────── */
.outcome {
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-left: 4px solid var(--rust);
  border-radius: 6px;
  padding: 32px;
}
.outcome-meta {
  font-size: 0.78rem;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: var(--rust);
  font-weight: 700;
  margin: 0 0 8px;
}
.outcome-head {
  font-family: var(--font-display);
  font-size: clamp(1.5rem, 3.5vw, 2rem);
  font-weight: 900;
  margin: 0 0 14px;
  letter-spacing: -0.01em;
}
.outcome-body {
  font-size: 1.05rem;
  color: var(--black);
  line-height: 1.65;
  margin: 0 0 24px;
}
.outcome-h3 {
  font-family: var(--font-display);
  font-size: 1.05rem;
  font-weight: 700;
  margin: 24px 0 10px;
}
.next-steps {
  margin: 0;
  padding-left: 22px;
  display: flex;
  flex-direction: column;
  gap: 8px;
  color: var(--black);
  line-height: 1.6;
}
.next-steps li::marker { color: var(--rust); font-weight: 700; }

.links {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.links a {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  color: var(--rust);
  text-decoration: none;
  font-weight: 600;
  padding: 4px 0;
  border-bottom: 1px solid transparent;
}
.links a:hover { border-bottom-color: var(--rust); }
.links .ext { font-size: 0.85em; }

.outcome-actions {
  margin-top: 28px;
  padding-top: 20px;
  border-top: 1px solid var(--border);
}
.outcome-actions-label {
  margin: 0 0 14px;
  font-size: 0.85rem;
  font-weight: 700;
  color: var(--muted);
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.outcome-actions-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 10px;
}
.outcome-cta {
  --cta-accent: var(--rust);
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 14px 16px;
  background: #FAFAF8;
  border: 1.5px solid var(--border);
  border-left: 4px solid var(--cta-accent);
  border-radius: 4px;
  text-decoration: none;
  color: var(--black);
  min-height: 68px;
  transition: background 0.14s, border-color 0.14s, transform 0.14s;
}
.outcome-cta[data-accent="green"] { --cta-accent: #2B5420; }
.outcome-cta[data-accent="blue"]  { --cta-accent: #2D4B8E; }
.outcome-cta[data-accent="rust"]  { --cta-accent: #BE3B1C; }
.outcome-cta:hover {
  background: #FFFFFF;
  border-color: var(--cta-accent);
  transform: translateX(2px);
}
.outcome-cta:focus-visible {
  outline: 3px solid var(--cta-accent);
  outline-offset: 2px;
}
.outcome-cta-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 36px;
  height: 36px;
  background: #FFFFFF;
  border: 1px solid var(--cta-accent);
  border-radius: 4px;
  color: var(--cta-accent);
  font-size: 1.05rem;
  flex-shrink: 0;
}
.outcome-cta-text {
  display: flex;
  flex-direction: column;
  gap: 2px;
  flex: 1;
  min-width: 0;
}
.outcome-cta-label {
  font-weight: 700;
  font-size: 0.95rem;
}
.outcome-cta-body {
  font-size: 0.82rem;
  color: var(--muted);
  line-height: 1.4;
}
.outcome-cta-arrow {
  color: var(--cta-accent);
  font-weight: 700;
  font-size: 1rem;
  transition: transform 0.14s ease;
  flex-shrink: 0;
}
.outcome-cta:hover .outcome-cta-arrow { transform: translateX(3px); }

.restart-link {
  display: inline-block;
  margin-top: 14px;
  background: transparent;
  border: none;
  color: var(--muted);
  text-decoration: underline;
  cursor: pointer;
  font-family: var(--font-body);
  font-size: 0.88rem;
  padding: 8px 4px;
}
.restart-link:hover { color: var(--rust); }
.restart-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 2px;
  border-radius: 2px;
}

.primary {
  background: var(--black);
  color: #FFFFFF;
  border: 0;
  border-radius: 4px;
  padding: 12px 22px;
  font-family: var(--font-body);
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 46px;
  transition: background 0.16s;
}
.primary:hover { background: var(--rust); }

.loading, .error {
  margin-top: 16px;
  padding: 16px;
  background: #FFFFFF;
  border: 1px solid var(--border);
  border-radius: 6px;
  text-align: center;
  color: var(--muted);
}
.error { background: #FBEAEA; color: #98300F; border-color: #E2A6A0; }

/* ── Carer support sidebar ────────────────────────────────────────────────── */
.support-col { position: sticky; top: 88px; }
.support-card {
  background: #163324;
  color: #FFFFFF;
  border-radius: 6px;
  padding: 24px;
  border: none;
}
.support-h2 {
  font-family: var(--font-display);
  font-size: 1.15rem;
  font-weight: 700;
  margin: 0 0 8px;
  color: #FFFFFF;
  letter-spacing: -0.01em;
}
.support-body {
  font-size: 0.92rem;
  color: rgba(255,255,255,0.78);
  margin: 0 0 16px;
  line-height: 1.55;
}
.support-links {
  list-style: none;
  padding: 0;
  margin: 0 0 16px;
  display: flex;
  flex-direction: column;
  gap: 10px;
  border-top: 1px solid rgba(255,255,255,0.15);
  padding-top: 14px;
}
.support-links a {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  color: #6FCF8D;
  text-decoration: none;
  font-weight: 600;
  font-size: 0.92rem;
}
.support-links a:hover { color: #FFFFFF; }
.support-foot {
  font-size: 0.82rem;
  color: rgba(255,255,255,0.6);
  margin: 0;
  padding-top: 14px;
  border-top: 1px solid rgba(255,255,255,0.15);
}
.support-foot strong { color: #FFFFFF; }

@media (max-width: 900px) {
  .layout { grid-template-columns: 1fr; }
  .support-col { position: static; }
}

@media (max-width: 640px) {
  .content { padding: 32px 16px 48px; }
  .outcome { padding: 22px 18px; }
}
</style>
