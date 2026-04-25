<!--
  Epic 2.3 - Health Gap Panel
  Per-service comparison row (count vs Greater Melbourne baseline) with
  an above / on par / below pill.
  Owner: Leticia.
  Scaffold only - replace inner block with the real comparison rows.
-->
<template>
  <section class="panel" :aria-label="'Health service gap for ' + (sa2Name || 'this area')">
    <header class="panel-head">
      <h2>{{ sa2Name || 'Health Service Gap' }}</h2>
      <p class="muted">vs Greater Melbourne baseline</p>
    </header>

    <div class="placeholder">
      <p>GP, hospital, pharmacy and aged-care comparison rows will
        render here.</p>
      <p class="hint">Props received: sa2Code = {{ sa2Code || '-' }}</p>
    </div>
  </section>
</template>

<script setup>
defineProps({
  sa2Code: { type: String, default: '' },
  sa2Name: { type: String, default: '' },
  // Will be filled from /api/health-gap/:sa2_code
  gapData: { type: Object, default: () => null },
});
</script>

<style scoped>
.panel {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
.panel-head h2 {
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
.hint { font-size: 0.85rem; margin-top: 8px; }
</style>
