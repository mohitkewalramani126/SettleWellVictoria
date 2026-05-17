<!--
  Epic 2.1 - Isolation Score Panel
  Renders the Community Connectedness Score for one SA2: headline number,
  plain-language label, and the subscores that drive it.
-->
<template>
  <section
    class="panel"
    :aria-label="`Community Connectedness score for ${data.sa2_name || 'this area'}`"
  >
    <header class="panel-head">
      <div>
        <h2>{{ data.sa2_name || 'Isolation Score' }}</h2>
        <p class="muted">Community Connectedness Score</p>
      </div>

      <!-- Gauge ring: score 0-100 visualised as a circular sweep.
           Stroke-dasharray trick draws the arc; stroke colour matches
           the band class. Decorative aria-hidden; the score and label
           below carry the meaning for assistive tech. -->
      <div class="gauge" v-if="data.score != null" :class="bandClass(data.score)">
        <svg
          viewBox="0 0 120 120"
          class="gauge-ring"
          aria-hidden="true"
        >
          <circle
            cx="60" cy="60" r="50"
            fill="none"
            stroke="#E0DAD4"
            stroke-width="10"
          />
          <circle
            cx="60" cy="60" r="50"
            fill="none"
            stroke="currentColor"
            stroke-width="10"
            stroke-linecap="round"
            :stroke-dasharray="circumference"
            :stroke-dashoffset="dashOffset"
            transform="rotate(-90 60 60)"
            class="gauge-arc"
          />
        </svg>
        <div class="gauge-text">
          <span class="gauge-text-inner">
            <span class="gauge-num">{{ data.score }}</span>
            <span class="gauge-denom">/100</span>
          </span>
        </div>
        <span class="gauge-label">{{ data.label }}</span>
      </div>

      <div class="gauge missing" v-else aria-live="polite">
        <svg viewBox="0 0 120 120" class="gauge-ring" aria-hidden="true">
          <circle cx="60" cy="60" r="50" fill="none" stroke="#E0DAD4" stroke-width="10"/>
        </svg>
        <div class="gauge-text">
          <span class="gauge-text-inner">
            <span class="gauge-num muted-num">--</span>
          </span>
        </div>
        <span class="gauge-label muted">Score not yet available</span>
      </div>
    </header>

    <!-- Plain-language warning when CCS sits in the lowest band.
         Older users skim - this puts the recommendation in front of
         them rather than expecting them to interpret a number. -->
    <div
      v-if="showLowAdvisory"
      class="advisory"
      role="note"
      aria-label="Community connectedness advisory"
    >
      <span class="advisory-icon" aria-hidden="true">!</span>
      <p class="advisory-text">
        This area scores below average on community connectedness. If
        you are considering a move, visit first and check that local
        clubs, community groups and transport will work for you.
      </p>
    </div>

    <div class="subscores">
      <h3 class="sub-h3">What drives this score</h3>
      <p class="sub-primer">
        Each number is this area's rank against every other Victorian
        <GlossaryTerm term-key="sa2">SA2</GlossaryTerm>.
        Each number shows where this area sits compared to all Victorian areas —
        <strong>100</strong> is among the best in the state, <strong>0</strong> is among the lowest.
      </p>
      <ul class="sub-list" role="list">
        <li class="sub-row">
          <div class="sub-row-head">
            <span class="sub-label">How many locals volunteer</span>
            <span class="sub-value">{{ formatPct(data.subscores?.volunteering_rate_percentile) }}</span>
          </div>
          <p
            v-if="volunteeringSentence"
            class="sub-interpretation"
          >{{ volunteeringSentence }}</p>
        </li>
        <li class="sub-row">
          <div class="sub-row-head">
            <span class="sub-label">Share of people living alone</span>
            <span class="sub-value">{{ formatPct(data.subscores?.lone_household_percentile) }}</span>
          </div>
          <p
            v-if="loneSentence"
            class="sub-interpretation"
          >{{ loneSentence }}</p>
        </li>
        <li class="sub-row">
          <div class="sub-row-head">
            <span class="sub-label">Public transport access</span>
            <span class="sub-value">{{ formatPct(data.subscores?.transport_frequency_score) }}</span>
          </div>
          <p
            class="sub-interpretation"
            v-if="data.subscores?.transport_frequency_score == null"
          >No published transport timetable for this area, so this measure isn't counted.</p>
          <p
            v-else-if="transportSentence"
            class="sub-interpretation"
          >{{ transportSentence }}</p>
        </li>
      </ul>

      <h3 class="sub-h3">Places to gather nearby</h3>
      <ul class="counts-grid" role="list">
        <li class="count-cell">
          <span class="count-num">{{ data.counts?.libraries ?? 0 }}</span>
          <span class="count-label">libraries</span>
        </li>
        <li class="count-cell">
          <span class="count-num">{{ data.counts?.community_centres ?? 0 }}</span>
          <span class="count-label">community centres</span>
        </li>
        <li class="count-cell">
          <span class="count-num">{{ data.counts?.sports_clubs ?? 0 }}</span>
          <span class="count-label">sports clubs</span>
        </li>
        <li class="count-cell">
          <span class="count-num">{{ data.counts?.churches ?? 0 }}</span>
          <span class="count-label">places of worship</span>
        </li>
      </ul>
    </div>
  </section>
</template>

<script setup>
import { computed } from 'vue';
import GlossaryTerm from './GlossaryTerm.vue';

const props = defineProps({
  data: { type: Object, required: true },
});

// Ring geometry. r=50 → circumference ≈ 314.16. Pre-computed so we
// don't recompute on every render.
const circumference = 2 * Math.PI * 50;

const dashOffset = computed(() => {
  const score = Math.max(0, Math.min(100, props.data?.score ?? 0));
  return circumference * (1 - score / 100);
});

function bandClass(score) {
  if (score == null) return '';
  if (score >= 65) return 'good';
  if (score >= 40) return 'mid';
  return 'low';
}

function formatPct(v) {
  if (v == null) return '--';
  return `${Math.round(parseFloat(v))}`;
}

// Plain-language interpretations. Older users skim - a sentence next
// to a percentile number lands much faster than the number alone.
// The bands map directly to quintiles of the state distribution.
function ratingFromPercentile(p) {
  if (p == null) return null;
  if (p >= 80) return 'top';
  if (p >= 60) return 'above';
  if (p >= 40) return 'around';
  if (p >= 20) return 'below';
  return 'bottom';
}

const volunteeringSentence = computed(() => {
  const tag = ratingFromPercentile(props.data?.subscores?.volunteering_rate_percentile);
  if (!tag) return null;
  return ({
    top:    'In the top 20% of Victorian regions for community participation.',
    above:  'Above the Victorian average for community participation.',
    around: 'Around the Victorian average for community participation.',
    below:  'Below the Victorian average for community participation.',
    bottom: 'In the bottom 20% of Victorian regions for community participation.',
  })[tag];
});

const loneSentence = computed(() => {
  // Higher percentile = MORE lone-person households = MORE isolation risk.
  const tag = ratingFromPercentile(props.data?.subscores?.lone_household_percentile);
  if (!tag) return null;
  return ({
    top:    'A high share of people live alone, which can mean fewer everyday social contacts.',
    above:  'An above-average share of people live alone.',
    around: 'About the state average for people living alone.',
    below:  'A below-average share of people live alone.',
    bottom: 'A low share of people live alone, often a sign of strong family or shared households.',
  })[tag];
});

const transportSentence = computed(() => {
  const tag = ratingFromPercentile(props.data?.subscores?.transport_frequency_score);
  if (!tag) return null;
  return ({
    top:    'Strong public transport, useful if driving stops being an option later.',
    above:  'Better-than-average public transport for the area.',
    around: 'Average public transport coverage.',
    below:  'Limited public transport, plan for driving or lifts.',
    bottom: 'Very limited public transport, expect to drive or arrange rides.',
  })[tag];
});

// Show the low-CCS advisory only when the headline score sits in
// the bottom band (matches the AC2.1.4 "bottom 25%" intent).
const showLowAdvisory = computed(() => {
  const s = props.data?.score;
  return s != null && s < 35;
});
</script>

<style scoped>
.panel {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 28px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  color: #181410;
}
.panel-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 24px;
  flex-wrap: wrap;
  border-bottom: 1px solid #E0DAD4;
  padding-bottom: 20px;
  margin-bottom: 24px;
}
.panel-head h2 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.5rem;
  font-weight: 800;
  margin: 0 0 4px;
  letter-spacing: -0.01em;
}
.muted { color: #706B67; font-size: 0.95rem; margin: 0; }

/* Circular score gauge - replaces a plain number with a polished
   editorial visualisation. The arc colour is driven by the band class
   so it matches the tooltip and other rings used across the site. */
.gauge {
  position: relative;
  width: 132px;
  display: flex;
  flex-direction: column;
  align-items: center;
  flex-shrink: 0;
}
.gauge-ring {
  width: 132px;
  height: 132px;
  display: block;
}
.gauge-arc {
  transition: stroke-dashoffset 0.9s ease;
}
@media (prefers-reduced-motion: reduce) {
  .gauge-arc { transition: none; }
}
.gauge-text {
  position: absolute;
  inset: 0;
  width: 132px;
  height: 132px;
  display: flex;
  align-items: center;
  justify-content: center;
  pointer-events: none;
}
.gauge-text-inner {
  display: inline-flex;
  align-items: baseline;
  gap: 2px;
}
.gauge-num {
  font-family: 'Bitter', Georgia, serif;
  font-size: 2.4rem;
  font-weight: 900;
  line-height: 1;
  letter-spacing: -0.02em;
  font-variant-numeric: tabular-nums;
  color: #181410;
}
.muted-num { color: #B0AAA4; }
.gauge-denom {
  font-family: 'Source Sans 3', sans-serif;
  font-size: 0.92rem;
  font-weight: 400;
  color: #706B67;
  margin-left: 2px;
}
.gauge-label {
  margin-top: 6px;
  font-size: 0.85rem;
  font-weight: 700;
  letter-spacing: 0.02em;
  text-transform: uppercase;
  text-align: center;
}
.good { color: #256840; }
.mid  { color: #A05010; }
.low  { color: #BE3B1C; }

.sub-h3 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1rem;
  font-weight: 700;
  margin: 0 0 8px;
  color: #181410;
}
.sub-primer {
  margin: 0 0 14px;
  font-size: 0.85rem;
  line-height: 1.5;
  color: #706B67;
}
.sub-list, .counts-grid {
  list-style: none;
  padding: 0;
  margin: 0 0 24px;
}
.sub-row {
  padding: 14px 0;
  border-bottom: 1px solid #F2EDE7;
}
.sub-row:last-child { border-bottom: none; }
.sub-row-head {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 12px;
}
.sub-label {
  font-size: 0.95rem;
  color: #181410;
}
.sub-value {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.1rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
  color: #181410;
}
.sub-interpretation {
  font-size: 0.92rem;
  color: #5A5450;
  margin: 6px 0 0;
  line-height: 1.5;
  max-width: 64ch;
}

/* Bottom-band advisory - clear, visible, plain language. */
.advisory {
  display: flex;
  gap: 14px;
  align-items: flex-start;
  background: #FBEAEA;
  border-left: 4px solid #BE3B1C;
  border-radius: 0 4px 4px 0;
  padding: 14px 18px;
  margin: 0 0 22px;
}
.advisory-icon {
  flex-shrink: 0;
  width: 26px;
  height: 26px;
  border-radius: 50%;
  background: #BE3B1C;
  color: #FFFFFF;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1rem;
}
.advisory-text {
  margin: 0;
  font-size: 0.95rem;
  color: #181410;
  line-height: 1.5;
}

.counts-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 12px;
}
.count-cell {
  display: flex;
  flex-direction: column;
  background: #F2EDE7;
  padding: 14px 16px;
  border-radius: 4px;
  gap: 4px;
}
.count-num {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.4rem;
  font-weight: 800;
  color: #181410;
  font-variant-numeric: tabular-nums;
  line-height: 1;
}
.count-label {
  font-size: 0.78rem;
  color: #706B67;
}

@media (max-width: 640px) {
  .panel { padding: 20px; }
  .panel-head { flex-direction: column; gap: 12px; }
  .headline { align-items: flex-start; }
  .counts-grid { grid-template-columns: repeat(2, 1fr); }
}
</style>
