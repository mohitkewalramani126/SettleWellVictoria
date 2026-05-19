<!--
  Map layer selector grouped by topic.
  Four categories keep the choice manageable for older users:
  Money · Health · Community · Safety.
  Each group has a small label above its buttons.
  Keyboard: arrow keys and Enter/Space work inside the radiogroup.
-->
<template>
  <div class="layer-toggle" role="radiogroup" aria-label="Map layer">
    <div
      v-for="(group, gi) in groups"
      :key="group.label"
      class="layer-group"
      :class="{ 'group-divider': gi > 0 }"
    >
      <span class="group-label" aria-hidden="true">{{ group.label }}</span>
      <div class="group-btns">
        <button
          v-for="opt in group.options"
          :key="opt.key"
          type="button"
          role="radio"
          :aria-checked="modelValue === opt.key"
          :class="{ active: modelValue === opt.key }"
          :title="opt.hint"
          @click="$emit('update:modelValue', opt.key)"
          @keydown.right.prevent="focusNext($event)"
          @keydown.left.prevent="focusPrev($event)"
        >{{ opt.label }}</button>
      </div>
    </div>
  </div>
</template>

<script setup>
defineProps({
  modelValue: { type: String, default: 'isolation' },
});
defineEmits(['update:modelValue']);

const groups = [
  {
    label: 'Money',
    options: [
      { key: 'affordability', label: 'Affordability', hint: 'Median weekly rent as a share of the Age Pension' },
      { key: 'seifa',         label: 'SEIFA',         hint: 'Relative socio-economic disadvantage by area (ABS)' },
    ],
  },
  {
    label: 'Health',
    options: [
      { key: 'health-gap',        label: 'Healthcare',          hint: 'GP, hospital, pharmacy and aged-care access' },
      { key: 'aged-care',         label: 'Aged care',           hint: 'Residential aged-care places per 1,000 over-65s' },
      { key: 'forecast-pressure', label: 'Future Health Needs', hint: 'Forecast demand on health services by 2026' },
    ],
  },
  {
    label: 'Community',
    options: [
      { key: 'isolation', label: 'Connectedness', hint: 'Community Connectedness Score — volunteers, venues, transport' },
      { key: 'clusters',  label: 'Area types',    hint: 'Areas grouped by overall wellbeing and community profile' },
    ],
  },
  {
    label: 'Safety',
    options: [
      { key: 'safety', label: 'Safety', hint: 'Recorded offence rates compared with the Melbourne average' },
    ],
  },
];

// Flat list of all buttons so arrow-key navigation crosses group
// boundaries and matches standard radiogroup behaviour.
function allButtons(el) {
  return Array.from(
    el.closest('[role="radiogroup"]').querySelectorAll('button[role="radio"]')
  );
}

function focusNext(e) {
  const btns = allButtons(e.currentTarget);
  const i = btns.indexOf(e.currentTarget);
  if (i < btns.length - 1) btns[i + 1].focus();
}

function focusPrev(e) {
  const btns = allButtons(e.currentTarget);
  const i = btns.indexOf(e.currentTarget);
  if (i > 0) btns[i - 1].focus();
}
</script>

<style scoped>
.layer-toggle {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  background: #FFFFFF;
  border: 1px solid #181410;
  border-radius: 6px;
  overflow: hidden;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}

/* Each topic group */
.layer-group {
  display: flex;
  flex-direction: column;
  gap: 0;
}

/* Divider between groups */
.group-divider {
  border-left: 2px solid #181410;
}

/* Topic label row (Money / Health / Community / Safety) */
.group-label {
  display: block;
  font-size: 0.68rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: #706B67;
  padding: 5px 12px 2px;
  line-height: 1;
  background: #F5F1EC;
  border-bottom: 1px solid #E0DAD4;
}

/* Row of buttons within a group */
.group-btns {
  display: flex;
  flex-direction: row;
}

button {
  background: transparent;
  border: 0;
  border-right: 1px solid #E0DAD4;
  padding: 8px 14px;
  font-size: 0.9rem;
  font-weight: 600;
  color: #181410;
  cursor: pointer;
  min-height: 40px;
  white-space: nowrap;
  transition: background 0.12s, color 0.12s;
}

button:last-child { border-right: 0; }

button:hover:not(.active) {
  background: #F2EDE7;
  color: #BE3B1C;
}

button.active {
  background: #181410;
  color: #FFFFFF;
}

button:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: -3px;
  position: relative;
  z-index: 1;
}

/* Tablet: wrap groups to two rows */
@media (max-width: 860px) {
  .layer-toggle {
    flex-wrap: wrap;
  }
  .layer-group {
    flex: 1 1 auto;
    min-width: 0;
  }
  .group-divider {
    border-left: 0;
    border-top: 2px solid #181410;
  }
}

/* Mobile: full-width groups, buttons fill the row */
@media (max-width: 540px) {
  .layer-toggle { border-radius: 4px; }
  .group-label { padding: 4px 10px 2px; }
  button {
    padding: 7px 10px;
    font-size: 0.83rem;
    flex: 1;
  }
}
</style>
