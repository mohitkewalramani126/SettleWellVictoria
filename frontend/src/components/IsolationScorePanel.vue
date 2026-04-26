<!--
  Epic 2.1 - Isolation Score Panel
  Renders the Community Connectedness Score for one SA2: headline number,
  plain-language label, and the subscores that drive it.
-->
<template>
  <section
    class="panel"
    :aria-label="`Isolation score for ${data.sa2_name || 'this area'}`"
  >
    <header class="panel-head">
      <div>
        <h2>{{ data.sa2_name || 'Isolation Score' }}</h2>
        <p class="muted">Community Connectedness Score</p>
      </div>
      <div class="headline" v-if="data.score != null">
        <span class="headline-num" :class="bandClass(data.score)">
          {{ data.score }}<span class="denom">/100</span>
        </span>
        <span class="headline-label" :class="bandClass(data.score)">
          {{ data.label }}
        </span>
      </div>
      <div class="headline missing" v-else aria-live="polite">
        <span class="headline-num muted-num">--</span>
        <span class="headline-label muted">Score not yet available</span>
      </div>
    </header>

    <div class="subscores">
      <h3 class="sub-h3">What drives this score</h3>
      <ul class="sub-list" role="list">
        <li class="sub-row">
          <span class="sub-label">Volunteering rate (state percentile)</span>
          <span class="sub-value">{{ formatPct(data.subscores?.volunteering_rate_percentile) }}</span>
        </li>
        <li class="sub-row">
          <span class="sub-label">Lone-person households (state percentile)</span>
          <span class="sub-value">{{ formatPct(data.subscores?.lone_household_percentile) }}</span>
          <span class="sub-note">higher = more isolated</span>
        </li>
        <li class="sub-row">
          <span class="sub-label">Public transport frequency</span>
          <span class="sub-value">{{ formatPct(data.subscores?.transport_frequency_score) }}</span>
          <span class="sub-note" v-if="data.subscores?.transport_frequency_score == null">
            data lands in iteration 3
          </span>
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
          <span class="count-label">churches</span>
        </li>
      </ul>
    </div>
  </section>
</template>

<script setup>
defineProps({
  data: { type: Object, required: true },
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

.headline {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 4px;
}
.headline-num {
  font-family: 'Bitter', Georgia, serif;
  font-size: 2.6rem;
  font-weight: 900;
  line-height: 1;
  letter-spacing: -0.02em;
  font-variant-numeric: tabular-nums;
}
.muted-num { color: #B0AAA4; }
.denom {
  font-family: 'Source Sans 3', sans-serif;
  font-size: 1rem;
  font-weight: 400;
  color: #706B67;
  margin-left: 2px;
}
.headline-label {
  font-size: 0.88rem;
  font-weight: 600;
  letter-spacing: 0.02em;
}
.good       { color: #256840; }
.mid        { color: #A05010; }
.low        { color: #BE3B1C; }

.sub-h3 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1rem;
  font-weight: 700;
  margin: 0 0 12px;
  color: #181410;
}
.sub-list, .counts-grid {
  list-style: none;
  padding: 0;
  margin: 0 0 24px;
}
.sub-row {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 12px;
  align-items: baseline;
  padding: 12px 0;
  border-bottom: 1px solid #F2EDE7;
}
.sub-row:last-child { border-bottom: none; }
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
.sub-note {
  grid-column: 1 / -1;
  font-size: 0.78rem;
  color: #706B67;
  font-style: italic;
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
