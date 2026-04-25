<!--
  Epic 2.4 - Map Layer Toggle
  Three-way toggle for the choropleth: isolation / affordability /
  health-gap. Emits 'change' with the chosen layer key.
  Owner: Leticia.
  Scaffold only - replace with the styled segmented control.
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
];
</script>

<style scoped>
.layer-toggle {
  display: inline-flex;
  gap: 0;
  border: 1px solid #181410;
  border-radius: 4px;
  padding: 0;
  background: #FFFFFF;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
.layer-toggle button {
  background: transparent;
  border: 0;
  padding: 10px 18px;
  font-size: 0.95rem;
  font-weight: 600;
  color: #181410;
  cursor: pointer;
  min-height: 44px;
  border-right: 1px solid #181410;
}
.layer-toggle button:last-child { border-right: 0; }
.layer-toggle button.active {
  background: #181410;
  color: #FFFFFF;
}
.layer-toggle button:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: -2px;
}
.visually-hidden {
  position: absolute; width: 1px; height: 1px; padding: 0;
  margin: -1px; overflow: hidden; clip: rect(0,0,0,0); border: 0;
}
</style>
