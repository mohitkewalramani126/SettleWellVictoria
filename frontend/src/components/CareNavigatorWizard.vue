<!--
  Epic 2.5 - Care Navigator Wizard
  Drives the branching questionnaire from /api/care-navigator/questions
  and posts the answer set to /api/care-navigator/match.
  Question copy is owned by Shunda - never hard-code wording here.
  Owner: Leticia.
  Scaffold only - replace with the real step UI.
-->
<template>
  <section class="wizard" aria-label="Care navigator">
    <header class="wizard-head">
      <h2>Find the right care</h2>
      <p class="muted">A short set of questions to point you in the right direction.</p>
    </header>

    <div class="placeholder">
      <p>Step indicator, current question, options and back/next
        controls will live here.</p>
    </div>
  </section>
</template>

<script setup>
defineProps({
  // Optional - when supplied, results include nearest providers
  // for that SA2 from /api/care-navigator/match.
  sa2Code: { type: String, default: '' },
});

defineEmits(['complete']);
</script>

<style scoped>
.wizard {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
.wizard-head h2 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.4rem; font-weight: 800; margin: 0 0 4px;
  color: #181410;
}
.muted { color: #706B67; font-size: 0.95rem; margin: 0; }
.placeholder {
  margin-top: 20px; padding: 20px;
  border: 2px dashed #D8D2CC; border-radius: 4px;
  color: #706B67;
}
</style>
