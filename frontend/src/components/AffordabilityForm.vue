<!--
  Epic 2.2 - Affordability Form
  Income input with the current Age Pension as the default. Emits 'submit'
  with the payload that drives /api/affordability/calculate.
-->
<template>
  <form class="form" @submit.prevent="onSubmit" aria-label="Affordability inputs">
    <fieldset>
      <legend>Your weekly budget</legend>

      <div class="row">
        <label for="income">Weekly income (after tax)</label>
        <div class="input-row">
          <span class="prefix" aria-hidden="true">$</span>
          <input
            id="income"
            v-model.number="income"
            type="number"
            min="100"
            max="5000"
            step="1"
            inputmode="decimal"
            required
          />
          <span class="suffix">per week</span>
        </div>
        <button
          v-if="!usingDefault"
          type="button"
          class="reset-link"
          @click="resetToDefault"
        >Use Age Pension default ({{ formatCurrency(defaultIncome) }})</button>
        <p v-else class="muted small">
          Using the current single Age Pension rate.
          <button type="button" class="inline-link" @click="customise">Enter a different amount</button>
        </p>
      </div>

      <div class="row">
        <label for="share">Maximum rent as a share of income</label>
        <div class="slider-row">
          <input
            id="share"
            v-model.number="shareInt"
            type="range"
            min="20"
            max="60"
            step="5"
          />
          <span class="share-value">{{ shareInt }}%</span>
        </div>
        <p class="muted small">
          The widely used 30% rule means rent above this is "rental
          stress". Anything you set here becomes the upper limit for
          areas in your results.
        </p>
      </div>

      <div class="actions">
        <button type="submit" class="primary" :disabled="loading">
          {{ loading ? 'Calculating' : 'Find areas in budget' }}
        </button>
      </div>
    </fieldset>
  </form>
</template>

<script setup>
import { ref, watch } from 'vue';

const props = defineProps({
  defaultIncome: { type: Number, default: 589.35 },
  loading:       { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const income = ref(props.defaultIncome);
const shareInt = ref(30);
const usingDefault = ref(true);

watch(() => props.defaultIncome, (val) => {
  // If the user hasn't customised, refresh to the new default.
  if (usingDefault.value) income.value = val;
});

watch(income, (val) => {
  if (val !== props.defaultIncome) usingDefault.value = false;
});

function resetToDefault() {
  income.value = props.defaultIncome;
  usingDefault.value = true;
}

function customise() {
  // No-op trigger so the input is focusable; the watcher on income
  // will flip usingDefault when the value actually changes.
  const el = document.getElementById('income');
  if (el) el.focus();
}

function onSubmit() {
  emit('submit', {
    weekly_income: income.value,
    max_rent_share: shareInt.value / 100,
  });
}

function formatCurrency(v) {
  return `$${(Math.round(v * 100) / 100).toFixed(2)}`;
}
</script>

<style scoped>
.form { font-family: 'Source Sans 3', system-ui, sans-serif; color: #181410; }
fieldset {
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 24px 28px;
  background: #FFFFFF;
}
legend {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.1rem;
  font-weight: 700;
  padding: 0 8px;
  color: #181410;
}

.row { margin-bottom: 22px; }
.row label {
  display: block;
  font-size: 0.92rem;
  font-weight: 600;
  margin-bottom: 8px;
}

.input-row {
  display: flex;
  align-items: center;
  border: 2px solid #E0DAD4;
  border-radius: 6px;
  background: #FFFFFF;
  padding: 0 14px;
  min-height: 48px;
}
.input-row:focus-within { border-color: #BE3B1C; }
.prefix {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  color: #181410;
  margin-right: 4px;
}
.input-row input {
  flex: 1;
  border: 0;
  outline: 0;
  background: transparent;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 1.05rem;
  font-weight: 600;
  color: #181410;
  padding: 12px 0;
  font-variant-numeric: tabular-nums;
}
.suffix {
  color: #706B67;
  font-size: 0.88rem;
}

.reset-link, .inline-link {
  background: none;
  border: 0;
  padding: 0;
  margin-top: 8px;
  font-size: 0.85rem;
  font-weight: 600;
  color: #BE3B1C;
  cursor: pointer;
  text-decoration: underline;
}
.inline-link { margin-top: 0; }

.muted { color: #706B67; }
.small { font-size: 0.82rem; }

.slider-row {
  display: flex;
  align-items: center;
  gap: 14px;
}
.slider-row input[type="range"] {
  flex: 1;
  accent-color: #BE3B1C;
  height: 24px;
  min-height: 24px;
}
.share-value {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.2rem;
  color: #181410;
  min-width: 56px;
  text-align: right;
  font-variant-numeric: tabular-nums;
}

.actions {
  display: flex;
  justify-content: flex-end;
}
.primary {
  background: #181410;
  color: #FFFFFF;
  border: 0;
  border-radius: 4px;
  padding: 12px 24px;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 46px;
  letter-spacing: 0.02em;
  transition: background 0.16s;
}
.primary:hover:not(:disabled) { background: #BE3B1C; }
.primary:disabled { opacity: 0.6; cursor: not-allowed; }
</style>
