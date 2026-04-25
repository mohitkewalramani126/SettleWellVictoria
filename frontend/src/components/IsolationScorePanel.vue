<!--
  Epic 2.1 - Isolation Score Panel
  Renders the CCS headline plus subscores (volunteering, lone household,
  POI density, transport frequency) for one SA2.
  Owner: Leticia (UI), Mohit (formula).
  Scaffold only - replace inner block with the real layout.
-->
<template>
  <section class="panel" :aria-label="'Isolation score for ' + (sa2Name || 'this area')">
    <header class="panel-head">
      <h2>{{ sa2Name || 'Isolation Score' }}</h2>
      <p class="muted">Community Connectedness Score breakdown</p>
    </header>

    <div class="placeholder">
      <p>Subscore bars and methodology link will render here.</p>
      <p class="hint">Props received: sa2Code = {{ sa2Code || '-' }}</p>
    </div>
  </section>
</template>

<script setup>
defineProps({
  sa2Code: { type: String, default: '' },
  sa2Name: { type: String, default: '' },
  // Will be filled from /api/isolation/:sa2_code
  scoreData: { type: Object, default: () => null },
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
