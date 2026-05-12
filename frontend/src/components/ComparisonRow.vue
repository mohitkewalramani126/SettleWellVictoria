<template>
  <tr class="comparison-row">
    <th scope="row" class="indicator-label">{{ label }}</th>
    <td
      v-for="(area, i) in areas"
      :key="i"
      class="indicator-cell"
      :class="{ winner: winners[indicatorKey] === area.sa2_code }"
    >
      <span class="value">{{ formatValue(area[indicatorKey]) }}</span>
      <span
        v-if="winners[indicatorKey] === area.sa2_code"
        class="best-pill"
        aria-label="Best in comparison"
      >Best</span>
    </td>
  </tr>
</template>

<script setup>
const props = defineProps({
  label: { type: String, required: true },
  indicatorKey: { type: String, required: true },
  areas: { type: Array, required: true },
  winners: { type: Object, required: true },
  unit: { type: String, default: '' },
})

function formatValue(val) {
  if (val == null) return '—'
  if (props.unit === '%') return `${val}%`
  if (props.unit === '$') return `$${val.toLocaleString()}`
  return val
}
</script>

<style scoped>
.indicator-label {
  text-align: left;
  padding: 12px 16px;
  font-weight: 500;
  color: #374151;
  background: #f9fafb;
  white-space: nowrap;
}
.indicator-cell {
  text-align: center;
  padding: 12px 16px;
  vertical-align: middle;
  position: relative;
}
.indicator-cell.winner {
  border-left: 3px solid #2d6a4f;
  background: #f0fdf4;
}
.value {
  display: block;
  font-size: 1rem;
}
.best-pill {
  display: inline-block;
  margin-top: 4px;
  padding: 2px 8px;
  background: #2d6a4f;
  color: white;
  border-radius: 99px;
  font-size: 0.75rem;
  font-weight: 600;
}
</style>