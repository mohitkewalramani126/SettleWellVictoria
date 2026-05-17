<!--
  Epic 2.4 - Map Layer Toggle
  Five-way toggle for the choropleth: isolation, affordability, health
  gap, aged-care capacity, SEIFA disadvantage. Wraps when there isn't
  enough horizontal space so it stays usable on tablet widths.
-->
<template>
  <fieldset class="layer-toggle" role="radiogroup" aria-label="Map layer">
    <legend class="visually-hidden">Map layer</legend>
    <button
      v-for="opt in options"
      :key="opt.key"
      type="button"
      role="radio"
      :aria-checked="modelValue === opt.key"
      :class="{ active: modelValue === opt.key }"
      @click="$emit('update:modelValue', opt.key)"
    >{{ opt.label }}</button>
  </fieldset>
</template>

<script setup>
defineProps({
  modelValue: { type: String, default: 'isolation' },
});
defineEmits(['update:modelValue']);

const options = [
  { key: 'isolation',     label: 'Isolation' },
  { key: 'affordability', label: 'Affordability' },
  { key: 'health-gap',    label: 'Health gap' },
  { key: 'aged-care',     label: 'Aged care' },
  { key: 'seifa',         label: 'SEIFA' },
  // Iter 3 (Epic 3.2). Safety uses an amber-to-teal ramp on the map -
  // no red, no traffic-light coding (AC3.2.5).
  { key: 'safety',        label: 'Safety' },
  // Iter 3 (Epic 3.4). Clusters is SA2-grain and categorical (k=5).
  { key: 'clusters',          label: 'Communities' },
  // Iter 3 (Epic 3.4). 2026 health service demand forecast. Button
  // reads "Future Demand" since first-time visitors find that clearer
  // than the technical "pressure" framing in the underlying data.
  { key: 'forecast-pressure', label: 'Future Demand' },
];
</script>

<style scoped>
.layer-toggle {
  display: inline-flex;
  flex-wrap: wrap;
  gap: 0;
  border: 1px solid #181410;
  border-radius: 4px;
  padding: 0;
  background: #FFFFFF;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  overflow: hidden;
}
.layer-toggle button {
  background: transparent;
  border: 0;
  padding: 10px 16px;
  font-size: 0.92rem;
  font-weight: 600;
  color: #181410;
  cursor: pointer;
  min-height: 44px;
  border-right: 1px solid #181410;
  transition: background 0.14s, color 0.14s;
}
.layer-toggle button:last-child { border-right: 0; }
.layer-toggle button:hover:not(.active) {
  background: #F2EDE7;
  color: #BE3B1C;
}
.layer-toggle button.active {
  background: #181410;
  color: #FFFFFF;
}
.layer-toggle button:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: -3px;
  position: relative;
  z-index: 1;
}
.visually-hidden {
  position: absolute; width: 1px; height: 1px; padding: 0;
  margin: -1px; overflow: hidden; clip: rect(0,0,0,0); border: 0;
}

@media (max-width: 540px) {
  .layer-toggle button {
    padding: 9px 12px;
    font-size: 0.85rem;
  }
}
</style>
