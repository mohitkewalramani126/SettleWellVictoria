<!--
  Epic 2.3 - Health Gap Panel
  Per-service comparison rows. Each row shows the SA2's count + rate
  per 1,000 over-65s next to the Greater Melbourne baseline, with an
  above / on par / below pill.
-->
<template>
  <section
    class="panel"
    :aria-label="`Health service gap for ${data.sa2_name || 'this area'}`"
  >
    <header class="panel-head">
      <div>
        <h2>{{ data.sa2_name || 'Health Service Gap' }}</h2>
        <p class="muted">
          per 1,000 residents aged 65+
          <span v-if="data.lga_name"> in {{ data.lga_name }}</span>
        </p>
      </div>
      <div class="summary" v-if="data.baseline_available">
        <span class="sum-pill above">{{ data.summary?.above ?? 0 }} above</span>
        <span class="sum-pill par">{{ data.summary?.on_par ?? 0 }} on par</span>
        <span class="sum-pill below">{{ data.summary?.below ?? 0 }} below</span>
      </div>
    </header>

    <p class="legend-key" v-if="data.baseline_available">
      Numbers show how many services exist for every 1,000 residents aged 65 and over.
      <strong>Metro baseline</strong> is the Greater Melbourne average for comparison.
      <strong>Above / on par / below</strong> tells you whether this area is better, similar,
      or worse served than metropolitan Melbourne. Source: National Health Services Directory 2023.
    </p>

    <p class="banner" v-if="!data.baseline_available" role="status">
      Greater Melbourne baseline is not loaded yet. Showing this area's
      counts and rates without the comparison bucket.
    </p>

    <ul class="metrics" role="list">
      <li
        v-for="m in data.metrics"
        :key="m.key"
        class="metric"
        :class="bandClass(m.bucket)"
      >
        <div class="metric-head">
          <span class="metric-label">{{ m.label }}</span>
          <span
            v-if="m.bucket"
            class="metric-pill"
            :class="bandClass(m.bucket)"
          >{{ bucketLabel(m.bucket) }}</span>
          <span v-else-if="data.baseline_available" class="metric-pill missing">no baseline</span>
        </div>

        <!-- Two-row comparison bar: top row = this area, bottom = Melbourne avg.
             Both share the same scale so lengths are directly comparable. -->
        <div
          v-if="barScale(m).max > 0"
          class="compare-bars"
          :class="bandClass(m.bucket)"
          :aria-label="ariaForBar(m)"
          role="img"
        >
          <div class="bar-row">
            <span class="bar-label">This area</span>
            <div class="bar-wrap">
              <div class="bar-fill area" :style="{ width: barScale(m).fillPct + '%' }"></div>
            </div>
            <span class="bar-val">{{ formatRate(m.rate_per_1000) }}</span>
          </div>
          <div class="bar-row" v-if="m.baseline_per_1000 != null">
            <span class="bar-label">Melbourne avg</span>
            <div class="bar-wrap">
              <div class="bar-fill metro" :style="{ width: barScale(m).baselinePct + '%' }"></div>
            </div>
            <span class="bar-val muted">{{ formatRate(m.baseline_per_1000) }}</span>
          </div>
        </div>

        <div class="metric-body">
          <div class="cell">
            <span class="cell-num">{{ m.count }}</span>
            <span class="cell-label">in this area</span>
          </div>
          <div class="cell">
            <span class="cell-num">{{ formatRate(m.rate_per_1000) }}</span>
            <span class="cell-label">per 1,000 over-65s</span>
          </div>
          <div class="cell" v-if="m.baseline_per_1000 != null">
            <span class="cell-num cell-baseline">{{ formatRate(m.baseline_per_1000) }}</span>
            <span class="cell-label">metro baseline</span>
          </div>
          <div class="cell" v-if="m.delta != null">
            <span
              class="cell-num"
              :class="{ pos: m.delta > 0, neg: m.delta < 0 }"
            >{{ m.delta > 0 ? '+' : '' }}{{ formatRate(m.delta) }}</span>
            <span class="cell-label">vs baseline</span>
          </div>
        </div>

        <!-- Plain-language summary - turns the numbers into a sentence
             a 70-year-old can read once. AC2.3.2 + AC2.3.3. -->
        <p
          v-if="metricSentence(m)"
          class="metric-sentence"
        >{{ metricSentence(m) }}</p>
      </li>
    </ul>

    <!-- Source + recency footer. AC2.3.5. -->
    <footer class="data-footer">
      <p class="data-source">
        <strong>Sources.</strong> Facility counts: National Health Services Directory, current snapshot.
        Aged-care places: GEN Aged Care, 2024 release.
        Population aged 65+: ABS Census 2021.
      </p>
      <p class="data-source muted">
        Counts may lag real-world openings or closures. Always confirm
        a service is open and taking patients before you rely on it.
      </p>
    </footer>
  </section>
</template>

<script setup>
defineProps({
  data: { type: Object, required: true },
});

function bandClass(bucket) {
  if (bucket === 'above')  return 'good';
  if (bucket === 'on_par') return 'mid';
  if (bucket === 'below')  return 'low';
  return '';
}

function bucketLabel(bucket) {
  if (bucket === 'above')  return 'Above metro';
  if (bucket === 'on_par') return 'On par';
  if (bucket === 'below')  return 'Below metro';
  return '';
}

function formatRate(v) {
  if (v == null) return '--';
  const n = parseFloat(v);
  if (Number.isNaN(n)) return '--';
  return n.toFixed(2);
}

// Plain-language gap sentence. Examples:
//   "40% fewer GPs per capita than the Greater Melbourne average."
//   "Around the Greater Melbourne average for hospitals."
//   "No GPs recorded in this area."
// AC2.3.2 + AC2.3.3.
function metricSentence(m) {
  const noun = (m.label || 'this service').toLowerCase();
  if (m.count === 0) {
    return `No ${noun} recorded in this area.`;
  }
  if (m.baseline_per_1000 == null || m.rate_per_1000 == null) return null;
  const base = parseFloat(m.baseline_per_1000);
  const rate = parseFloat(m.rate_per_1000);
  if (!Number.isFinite(base) || base <= 0) return null;
  const pctDiff = ((rate - base) / base) * 100;
  const abs = Math.abs(Math.round(pctDiff));
  if (abs < 10) {
    return `Around the Greater Melbourne average for ${noun}.`;
  }
  if (pctDiff > 0) {
    return `${abs}% more ${noun} per capita than the Greater Melbourne average.`;
  }
  return `${abs}% fewer ${noun} per capita than the Greater Melbourne average.`;
}

// Per-metric scale for the visual bar. We pad max to 1.4 * the larger
// of the SA2 rate or baseline so neither sits flush against the right
// edge. Returns the % to fill (SA2 rate) and where the baseline marker
// should sit on the same track.
function barScale(m) {
  const rate = m.rate_per_1000 ?? 0;
  const base = m.baseline_per_1000 ?? 0;
  const max  = Math.max(rate, base) * 1.4;
  if (!Number.isFinite(max) || max <= 0) {
    return { max: 0, fillPct: 0, baselinePct: null };
  }
  return {
    max,
    fillPct:     Math.min(100, (rate / max) * 100),
    baselinePct: m.baseline_per_1000 == null ? null : (base / max) * 100,
  };
}

function ariaForBar(m) {
  const rate = formatRate(m.rate_per_1000);
  const base = m.baseline_per_1000 == null ? 'no baseline' : formatRate(m.baseline_per_1000);
  return `${m.label}: this area ${rate}, metro baseline ${base}, per 1,000 over-65s`;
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
  padding-bottom: 18px;
  margin-bottom: 20px;
}
.panel-head h2 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.4rem; font-weight: 800;
  margin: 0 0 4px;
  letter-spacing: -0.01em;
}
.muted { color: #706B67; font-size: 0.92rem; margin: 0; }

.summary { display: flex; gap: 8px; flex-wrap: wrap; }
.sum-pill {
  font-size: 0.78rem;
  font-weight: 700;
  padding: 4px 10px;
  border-radius: 3px;
  text-transform: uppercase;
  letter-spacing: 0.04em;
}
.sum-pill.above { background: #E2EFDA; color: #256840; }
.sum-pill.par   { background: #F6E1CC; color: #A05010; }
.sum-pill.below { background: #F8DAD2; color: #BE3B1C; }

.legend-key {
  font-size: 0.82rem;
  color: #706B67;
  margin: 0 0 14px;
  line-height: 1.5;
}
.legend-key strong { color: #181410; }

.banner {
  background: #F2EDE7;
  border-left: 3px solid #A05010;
  padding: 12px 16px;
  border-radius: 0 4px 4px 0;
  font-size: 0.9rem;
  color: #5A5450;
  margin: 0 0 18px;
}

.metrics { list-style: none; padding: 0; margin: 0; display: flex; flex-direction: column; gap: 12px; }
.metric {
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-left: 3px solid #C8C2BC;
  border-radius: 4px;
  padding: 16px 18px;
}
.metric.good { border-left-color: #256840; }
.metric.mid  { border-left-color: #A05010; }
.metric.low  { border-left-color: #BE3B1C; }

.metric-head {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 12px;
  margin-bottom: 10px;
}
.metric-label {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.05rem;
  font-weight: 700;
}
.metric-pill {
  font-size: 0.72rem;
  font-weight: 700;
  padding: 3px 8px;
  border-radius: 3px;
  text-transform: uppercase;
  letter-spacing: 0.04em;
  white-space: nowrap;
}
.metric-pill.good    { background: #E2EFDA; color: #256840; }
.metric-pill.mid     { background: #F6E1CC; color: #A05010; }
.metric-pill.low     { background: #F8DAD2; color: #BE3B1C; }
.metric-pill.missing { background: #E0DAD4; color: #706B67; }

/* Two-row comparison bars: this area (top) vs Melbourne avg (bottom).
   Both bars share the same max scale so lengths directly compare. */
.compare-bars {
  --bar-color: #C8C2BC;
  margin: 10px 0 16px;
  display: flex;
  flex-direction: column;
  gap: 7px;
}
.compare-bars.good { --bar-color: #4E9D6F; }
.compare-bars.mid  { --bar-color: #C97A2C; }
.compare-bars.low  { --bar-color: #D85A3C; }

.bar-row {
  display: grid;
  grid-template-columns: 100px 1fr 56px;
  gap: 10px;
  align-items: center;
}
.bar-label {
  font-size: 0.76rem;
  font-weight: 600;
  color: #706B67;
  white-space: nowrap;
}
.bar-wrap {
  background: #F2EDE7;
  border-radius: 4px;
  height: 10px;
  overflow: hidden;
}
.bar-fill {
  height: 100%;
  border-radius: 4px;
  transition: width 0.6s cubic-bezier(0.4, 0, 0.2, 1);
}
.bar-fill.area  { background: var(--bar-color); }
.bar-fill.metro { background: #B8B4B0; }

.bar-val {
  font-family: 'Bitter', Georgia, serif;
  font-size: 0.88rem;
  font-weight: 700;
  text-align: right;
  font-variant-numeric: tabular-nums;
  color: #181410;
}
.bar-val.muted { color: #706B67; }

@media (prefers-reduced-motion: reduce) {
  .bar-fill { transition: none; }
}

.metric-body {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(110px, 1fr));
  gap: 12px;
}
.cell {
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.cell-num {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.25rem;
  font-weight: 800;
  font-variant-numeric: tabular-nums;
  color: #181410;
}
.cell-baseline { color: #706B67; }
.cell-num.pos  { color: #256840; }
.cell-num.neg  { color: #BE3B1C; }
.cell-label {
  font-size: 0.78rem;
  color: #706B67;
}

.metric-sentence {
  margin: 12px 0 0;
  font-size: 0.92rem;
  color: #181410;
  line-height: 1.5;
  padding-top: 12px;
  border-top: 1px solid #E0DAD4;
  max-width: 64ch;
}

.data-footer {
  margin-top: 22px;
  padding-top: 16px;
  border-top: 1px solid #E0DAD4;
}
.data-source {
  margin: 0 0 6px;
  font-size: 0.82rem;
  line-height: 1.55;
  color: #5A5450;
}
.data-source.muted { color: #706B67; }
.data-source strong {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  color: #181410;
}
</style>
