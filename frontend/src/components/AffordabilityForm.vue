<!--
  Epic 2.2 - Affordability Form
  Income input with the current Age Pension as the default. Emits 'submit'
  with the payload that drives /api/affordability/calculate.
-->
<template>
  <form class="form" @submit.prevent="onSubmit" aria-label="Affordability inputs">
    <fieldset class="source-set">
      <legend>Where does your income come from?</legend>
      <div class="radio-group" role="radiogroup">
        <label
          v-for="opt in sourceOptions"
          :key="opt.key"
          class="radio-option"
          :class="{ active: source === opt.key }"
        >
          <input
            type="radio"
            name="income-source"
            :value="opt.key"
            v-model="source"
          />
          <span class="radio-title">{{ opt.title }}</span>
          <span class="radio-help">{{ opt.help }}</span>
        </label>
      </div>
    </fieldset>

    <fieldset class="amount-set">
      <legend>Weekly amount</legend>

      <!-- Single Age Pension - read-only, sourced from /api -->
      <div v-if="source === 'pension'" class="row">
        <p class="muted small">
          Using the current single Age Pension rate from Services
          Australia. To use a different number, pick "Custom amount"
          above.
        </p>
        <div class="input-row read-only">
          <span class="prefix" aria-hidden="true">$</span>
          <span class="ro-value">{{ formatNumber(defaultIncome) }}</span>
          <span class="suffix">per week</span>
        </div>
      </div>

      <!-- Part pension + super drawdown - two inputs that sum -->
      <div v-else-if="source === 'part'" class="row">
        <p class="muted small">
          Add the part-pension you receive each fortnight to a typical
          super drawdown. We total them for the calculation.
        </p>
        <div class="dual-input">
          <div class="dual-cell">
            <label for="part-pension">Part pension (weekly)</label>
            <div class="input-row">
              <span class="prefix" aria-hidden="true">$</span>
              <input
                id="part-pension"
                v-model.number="partPensionWeekly"
                type="number"
                min="0"
                max="5000"
                step="1"
                inputmode="decimal"
              />
            </div>
          </div>
          <div class="dual-cell">
            <label for="super-drawdown">Super drawdown (weekly)</label>
            <div class="input-row">
              <span class="prefix" aria-hidden="true">$</span>
              <input
                id="super-drawdown"
                v-model.number="superWeekly"
                type="number"
                min="0"
                max="5000"
                step="1"
                inputmode="decimal"
              />
            </div>
          </div>
        </div>
        <p class="part-total">
          Combined weekly income:
          <strong>{{ formatCurrency(combinedIncome) }}</strong>
        </p>
      </div>

      <!-- Custom amount - one input -->
      <div v-else class="row">
        <label for="income">Your weekly income (after tax)</label>
        <div class="input-row" :class="{ 'input-row-empty': customIncome == null }">
          <span class="prefix" aria-hidden="true">$</span>
          <input
            id="income"
            ref="incomeInput"
            v-model.number="customIncome"
            type="number"
            min="100"
            max="5000"
            step="1"
            inputmode="decimal"
            placeholder="e.g. 600"
            required
            :aria-describedby="customIncome == null ? 'income-hint' : undefined"
          />
          <span class="suffix">per week</span>
        </div>
        <p id="income-hint" class="muted small" :class="{ 'hint-prompt': customIncome == null }">
          {{ customIncome == null
            ? 'Type the amount that lands in your bank each week after tax.'
            : 'Decimals are fine.' }}
        </p>
      </div>
    </fieldset>

    <div class="actions">
      <button type="submit" class="primary" :disabled="loading || !resolvedIncome">
        {{ loading ? 'Updating…' : 'Find affordable areas' }}
      </button>
      <p class="muted small actions-hint">
        Every Victorian area is included by default. The list is ordered
        so the cheapest rent (as a share of your income) comes first.
        Use the filter below the results to narrow down.
      </p>
    </div>
  </form>
</template>

<script setup>
import { computed, nextTick, ref, watch } from 'vue';

const props = defineProps({
  defaultIncome: { type: Number, default: 550.15 },
  loading:       { type: Boolean, default: false },
});

const emit = defineEmits(['submit']);

const sourceOptions = [
  {
    key:   'pension',
    title: 'Age Pension only',
    help:  'Single, max basic rate.',
  },
  {
    key:   'part',
    title: 'Part pension + super',
    help:  'Add a part pension to a super drawdown.',
  },
  {
    key:   'custom',
    title: 'Custom amount',
    help:  'Enter your own weekly figure.',
  },
];

const source            = ref('pension');
const customIncome      = ref(null);
const partPensionWeekly = ref(300);
const superWeekly       = ref(200);
const incomeInput       = ref(null);

// Clear the custom field and focus it whenever the user switches to custom
// so they are never left with the pension rate pre-filled in their box.
watch(source, (next, prev) => {
  if (next === 'custom' && prev !== 'custom') {
    customIncome.value = null;
    nextTick(() => incomeInput.value?.focus());
  }
});

const combinedIncome = computed(() => {
  const a = Number.isFinite(partPensionWeekly.value) ? partPensionWeekly.value : 0;
  const b = Number.isFinite(superWeekly.value)        ? superWeekly.value        : 0;
  return Math.round((a + b) * 100) / 100;
});

const resolvedIncome = computed(() => {
  if (source.value === 'pension') return props.defaultIncome;
  if (source.value === 'part')    return combinedIncome.value;
  return Number.isFinite(customIncome.value) ? customIncome.value : 0;
});

function onSubmit() {
  if (!resolvedIncome.value) return;
  // For the pension preset, omit weekly_income so the backend resolves
  // it from pension_rate_config and labels the source correctly. For
  // 'part' and 'custom' we send the value the user supplied. Rent-share
  // is no longer a primary input - the view layer handles that as an
  // optional toolbar filter so the default landing isn't pre-filtered.
  const payload = {};
  if (source.value !== 'pension') {
    payload.weekly_income = resolvedIncome.value;
  }
  emit('submit', payload);
}

function formatNumber(v) {
  if (v == null) return '--';
  const n = parseFloat(v);
  if (Number.isNaN(n)) return '--';
  return n.toFixed(2);
}

function formatCurrency(v) {
  return `$${(Math.round(v * 100) / 100).toFixed(2)}`;
}
</script>

<style scoped>
.form {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  color: #181410;
  display: flex;
  flex-direction: column;
  gap: 14px;
}
fieldset {
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 18px 22px 20px;
  background: #FFFFFF;
}
legend {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1rem;
  font-weight: 700;
  padding: 0 8px;
  color: #181410;
}

/* Income source radio group - stacked options with title + helper. */
.radio-group {
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin-top: 8px;
}
.radio-option {
  display: grid;
  grid-template-columns: 22px 1fr;
  grid-template-rows: auto auto;
  column-gap: 12px;
  padding: 12px 14px;
  border: 1.5px solid #E0DAD4;
  border-radius: 6px;
  background: #FAFAF8;
  cursor: pointer;
  transition: border-color 0.14s, background 0.14s;
  min-height: 56px;
}
.radio-option:hover { border-color: #BE3B1C; background: #FFFFFF; }
.radio-option.active {
  border-color: #181410;
  background: #FFFFFF;
  box-shadow: 0 0 0 2px #181410 inset;
}
.radio-option input[type="radio"] {
  grid-row: 1 / 3;
  align-self: center;
  width: 18px;
  height: 18px;
  accent-color: #BE3B1C;
  cursor: pointer;
  margin: 0;
}
.radio-option input[type="radio"]:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 3px;
}
.radio-title {
  font-weight: 700;
  font-size: 0.98rem;
  color: #181410;
}
.radio-help {
  font-size: 0.85rem;
  color: #706B67;
  line-height: 1.4;
}

.dual-input {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 12px;
  margin-top: 6px;
}
.dual-cell label {
  font-size: 0.82rem;
  font-weight: 600;
  margin-bottom: 6px;
}

.read-only {
  background: #F2EDE7;
  border-color: #E0DAD4;
}
.ro-value {
  flex: 1;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 1.05rem;
  font-weight: 700;
  color: #181410;
  font-variant-numeric: tabular-nums;
  padding: 12px 0;
}

.part-total {
  margin: 12px 0 0;
  font-size: 0.92rem;
  color: #181410;
}
.part-total strong {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.05rem;
  color: #181410;
  font-variant-numeric: tabular-nums;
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

/* When the custom field is freshly cleared, give the input a gentle
   amber border so the user's eye is drawn to it immediately. */
.input-row-empty {
  border-color: #C97A2C;
}
.input-row-empty:focus-within {
  border-color: #BE3B1C;
}

/* Prompt text shown when the field is empty: slightly darker so it
   reads as instruction rather than passive helper copy. */
.hint-prompt {
  color: #5A5450;
  font-weight: 600;
}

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

/* Actions row: stack vertically so the button gets a full-width
   primary surface and the hint sits beneath it as helper copy. The
   earlier flex-row layout squeezed the button against the hint and
   broke the label across four lines in the narrow Budget column. */
.actions {
  display: flex;
  flex-direction: column;
  align-items: stretch;
  gap: 10px;
}
.primary {
  background: #181410;
  color: #FFFFFF;
  border: 0;
  border-radius: 4px;
  padding: 12px 24px;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 0.98rem;
  font-weight: 700;
  cursor: pointer;
  min-height: 48px;
  letter-spacing: 0.02em;
  white-space: nowrap;
  transition: background 0.16s, transform 0.16s;
}
.primary:hover:not(:disabled) {
  background: #BE3B1C;
  transform: translateY(-1px);
}
.primary:active:not(:disabled) { transform: translateY(0); }
.primary:disabled { opacity: 0.5; cursor: not-allowed; }
.primary:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
}
.actions-hint { margin: 0; }
</style>
