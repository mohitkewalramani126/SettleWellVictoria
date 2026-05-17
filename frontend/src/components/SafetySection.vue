<!--
  Epic 3.2 - Safety section on the Area Dashboard.
  Crime data is LGA-grain (Crime Statistics Agency Victoria) so the
  section explicitly cites the LGA + reporting period before showing
  numbers. The wording is deliberately neutral - no traffic-light red,
  no "high crime" phrasing, no judgement words (AC3.2.5). Comparison
  against Greater Melbourne is expressed as a percentage diff only.
-->
<template>
  <section class="safety" aria-labelledby="safety-heading">
    <header class="head">
      <h2 id="safety-heading" class="heading">Safety</h2>
      <p v-if="data" class="caption">
        Recorded offences in {{ data.lga_name || 'this area' }} for
        {{ data.crime_data_period || 'the most recent reporting period' }}.
      </p>
    </header>

    <p v-if="loading" class="state">Loading safety figures&hellip;</p>
    <p v-else-if="error" class="state error">
      We couldn't load safety figures right now. Try refreshing in a moment.
    </p>

    <div v-else-if="data" class="body">
      <!-- Main number + comparison strip -->
      <div class="primary">
        <p class="primary-label">Recorded offences per 100,000 residents</p>
        <p class="primary-value">{{ formatInt(data.total_offences_per_100k) }}</p>
        <p v-if="data.vs_greater_melbourne" class="primary-compare">
          {{ data.vs_greater_melbourne.label }}.
        </p>
      </div>

      <!-- Safety score -->
      <div class="score-card">
        <p class="score-label">Safety score</p>
        <p class="score-value">
          {{ formatInt(data.safety_score) || 'n/a' }}<span v-if="data.safety_score" class="score-denom">/100</span>
        </p>
        <p class="score-hint">
          A higher number means fewer recorded offences. The score combines
          property crime, violent crime, family violence and total offence
          rates for this council area (LGA). It is ranked against all 79
          Victorian LGAs so 80 means this area has less recorded crime than
          80% of Victoria.
          Source: Crime Statistics Agency Victoria {{ data.crime_data_period ? '(' + data.crime_data_period + ')' : '2025' }}.
        </p>
      </div>

      <!-- Rate breakdown -->
      <ul class="rates" aria-label="Offence rate breakdown">
        <li class="rate">
          <span class="rate-label">Property crime</span>
          <span class="rate-value">{{ formatInt(data.property_crime_rate) }}</span>
          <span class="rate-unit">per 100k</span>
        </li>
        <li class="rate">
          <span class="rate-label">Violent crime</span>
          <span class="rate-value">{{ formatInt(data.violent_crime_rate) }}</span>
          <span class="rate-unit">per 100k</span>
        </li>
        <li class="rate">
          <span class="rate-label">Family violence</span>
          <span class="rate-value">{{ formatInt(data.family_violence_rate) }}</span>
          <span class="rate-unit">per 100k</span>
        </li>
      </ul>

      <!-- Police stations nearby -->
      <p v-if="policeCount != null" class="police">
        <span class="police-icon" aria-hidden="true">⚑</span>
        <span class="police-label">Police stations in this SA2:</span>
        <strong class="police-value">{{ policeCount }}</strong>
      </p>

      <p class="source">
        Source: Crime Statistics Agency Victoria,
        {{ data.crime_data_period || 'latest release' }}. Rates are
        LGA-level and apply to every SA2 inside that LGA.
      </p>
    </div>
  </section>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue';
import api from '../services/api';

const props = defineProps({
  sa2Code:     { type: String, required: true },
  policeCount: { type: Number, default: null },
});

const data    = ref(null);
const loading = ref(false);
const error   = ref(null);

async function load() {
  if (!props.sa2Code) return;
  loading.value = true;
  error.value = null;
  try {
    data.value = await api.getSafety(props.sa2Code);
  } catch (err) {
    error.value = err.message;
    data.value = null;
  } finally {
    loading.value = false;
  }
}

function formatInt(v) {
  if (v == null) return null;
  const n = parseFloat(v);
  if (!Number.isFinite(n)) return null;
  return Math.round(n).toLocaleString();
}

onMounted(load);
watch(() => props.sa2Code, load);
</script>

<style scoped>
.safety {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 28px 26px;
}

.head { margin-bottom: 18px; }
.heading {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.35rem;
  margin: 0 0 6px;
  letter-spacing: -0.01em;
  color: #181410;
}
.caption {
  font-size: 0.92rem;
  color: #706B67;
  margin: 0;
  line-height: 1.5;
}

.state {
  margin: 0;
  padding: 14px 0;
  color: #706B67;
}
.state.error { color: #98300F; }

.body {
  display: grid;
  grid-template-columns: 2fr 1fr;
  gap: 22px 28px;
  align-items: start;
}

.primary { grid-column: 1; }
.primary-label {
  margin: 0 0 4px;
  font-size: 0.78rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.primary-value {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-size: 2.6rem;
  font-weight: 900;
  letter-spacing: -0.02em;
  line-height: 1.05;
  color: #181410;
  font-variant-numeric: tabular-nums;
}
.primary-compare {
  margin: 6px 0 0;
  font-size: 0.95rem;
  color: #2D4B8E;
  font-weight: 600;
}

.score-card {
  grid-column: 2;
  grid-row: 1 / 3;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  padding: 18px 18px 16px;
  align-self: stretch;
}
.score-label {
  margin: 0 0 4px;
  font-size: 0.78rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.score-value {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-size: 2rem;
  font-weight: 900;
  letter-spacing: -0.02em;
  line-height: 1;
  font-variant-numeric: tabular-nums;
  color: #2B5420;
}
.score-denom {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.9rem;
  font-weight: 400;
  color: #706B67;
  margin-left: 2px;
}
.score-hint {
  margin: 8px 0 0;
  font-size: 0.82rem;
  color: #706B67;
  line-height: 1.5;
}

.rates {
  grid-column: 1;
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 12px;
}
.rate {
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.rate-label {
  font-size: 0.78rem;
  font-weight: 600;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.06em;
}
.rate-value {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.3rem;
  font-weight: 800;
  color: #181410;
  font-variant-numeric: tabular-nums;
}
.rate-unit {
  font-size: 0.75rem;
  color: #706B67;
}

.police {
  grid-column: 1 / -1;
  margin: 0;
  padding: 10px 14px;
  background: #F2EDE7;
  border-left: 3px solid #2D4B8E;
  border-radius: 0 4px 4px 0;
  display: inline-flex;
  align-items: center;
  gap: 10px;
  font-size: 0.95rem;
}
.police-icon {
  font-size: 1.1rem;
  color: #2D4B8E;
}
.police-label { color: #181410; }
.police-value {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  color: #181410;
  font-variant-numeric: tabular-nums;
}

.source {
  grid-column: 1 / -1;
  margin: 4px 0 0;
  font-size: 0.78rem;
  color: #706B67;
  font-style: italic;
  line-height: 1.5;
}

@media (max-width: 720px) {
  .body { grid-template-columns: 1fr; }
  .score-card { grid-column: 1; grid-row: auto; }
  .rates { grid-template-columns: 1fr 1fr; }
}
</style>
