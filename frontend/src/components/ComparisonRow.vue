<!--
  One row in the Compare table. Pure presentation: the parent passes
  the metric descriptor, the areas array, and the winner sa2_code, and
  this component lays out the values.
-->
<template>
  <div class="row" :class="{ 'row-narrow': areas.length >= 3 }">
    <div class="row-label">
      <span class="metric-name">{{ metric.label }}</span>
      <span class="metric-hint" v-if="metric.hint">{{ metric.hint }}</span>
    </div>

    <div
      v-for="area in areas"
      :key="area.sa2_code"
      class="cell"
      :class="{ 'cell-best': isWinner(area.sa2_code) }"
    >
      <span class="cell-value">{{ formatValue(area[metric.key], metric.format) }}</span>
      <span
        v-if="isWinner(area.sa2_code)"
        class="best-pill"
        aria-label="Best in this comparison"
      >
        <span class="best-icon" aria-hidden="true">★</span>
        Best
      </span>
    </div>
  </div>
</template>

<script setup>
const props = defineProps({
  metric: { type: Object, required: true },  // { key, label, format, hint? }
  areas: { type: Array, required: true },
  winnerCode: { type: String, default: '' },
});

function isWinner(code) {
  return !!props.winnerCode && code === props.winnerCode;
}

function formatValue(v, format) {
  if (v == null) return 'n/a';
  const n = parseFloat(v);
  if (!Number.isFinite(n)) return String(v);
  if (format === 'money')     return `$${Math.round(n)}`;
  if (format === 'percent')   return `${n.toFixed(1)}%`;
  if (format === 'int')       return Math.round(n).toLocaleString();
  if (format === 'one')       return n.toFixed(1);
  if (format === 'km')        return `${n.toFixed(1)} km`;
  if (format === 'score100')  return Math.round(n).toString();
  return String(v);
}
</script>

<style scoped>
.row {
  display: grid;
  grid-template-columns: 220px repeat(var(--cols, 2), 1fr);
  gap: 0;
  border-bottom: 1px solid #E0DAD4;
  align-items: stretch;
}
.row:last-child { border-bottom: none; }

.row-narrow { --cols: 3; }
.row-label {
  padding: 18px 18px 18px 0;
  display: flex;
  flex-direction: column;
  gap: 2px;
  background: #FAFAF8;
  padding-left: 18px;
  border-right: 1px solid #E0DAD4;
}
.metric-name {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  font-size: 0.95rem;
  color: #181410;
  line-height: 1.3;
}
.metric-hint {
  font-size: 0.78rem;
  color: #706B67;
  font-weight: 300;
}

.cell {
  padding: 18px 18px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  border-right: 1px solid #E0DAD4;
  background: #FFFFFF;
  transition: background 0.15s;
}
.cell:last-child { border-right: none; }
.cell-value {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.15rem;
  color: #181410;
  font-variant-numeric: tabular-nums;
}
.cell-best {
  background: #EEF5EA;
  border-left: 4px solid #2B5420;
  padding-left: 14px;
}

.best-pill {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  background: #2B5420;
  color: #FFFFFF;
  font-size: 0.7rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  padding: 4px 8px;
  border-radius: 3px;
  white-space: nowrap;
}
.best-icon { font-size: 0.7rem; line-height: 1; }

@media (max-width: 720px) {
  .row,
  .row-narrow {
    grid-template-columns: 1fr;
  }
  .row-label {
    border-right: none;
    border-bottom: 1px solid #E0DAD4;
    padding: 12px 14px;
  }
  .cell {
    border-right: none;
    border-bottom: 1px solid #F0EDE9;
    padding: 12px 14px;
  }
  .cell-best {
    border-left: 4px solid #2B5420;
  }
}
</style>
