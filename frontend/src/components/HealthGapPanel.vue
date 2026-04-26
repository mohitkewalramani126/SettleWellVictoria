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
      </li>
    </ul>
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
</style>
