<!--
  Epic 2.2 - Affordability Form
  Income input with Age Pension default. Emits 'submit' with the
  budget payload that drives /api/affordability/calculate.
  Owner: Leticia.
  Scaffold only - wire the real form fields in Iteration 2 build.
-->
<template>
  <form class="form" @submit.prevent="onSubmit" aria-label="Affordability inputs">
    <fieldset>
      <legend>Your weekly budget</legend>

      <div class="placeholder">
        <p>Income field, max-rent slider, region picker and submit
          button will live here.</p>
        <p class="hint">defaultIncome prop = ${{ defaultIncome }}</p>
      </div>
    </fieldset>
  </form>
</template>

<script setup>
const props = defineProps({
  // Age Pension single-person weekly default. Read from API config so
  // the page stays current when the rate changes.
  defaultIncome: { type: Number, default: 0 },
});

const emit = defineEmits(['submit']);

function onSubmit() {
  emit('submit', {
    weekly_income: props.defaultIncome,
    max_rent_share: 0.30,
  });
}
</script>

<style scoped>
.form {
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
fieldset {
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 20px 24px;
  background: #FFFFFF;
}
legend {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700; padding: 0 8px; color: #181410;
}
.placeholder {
  padding: 16px;
  border: 2px dashed #D8D2CC; border-radius: 4px;
  color: #706B67;
}
.hint { font-size: 0.85rem; margin-top: 8px; }
</style>
