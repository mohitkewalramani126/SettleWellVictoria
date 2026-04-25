<!--
  Epic 2.1 / 2.3 - Compare Panel
  Shared side-by-side comparison block for up to 3 SA2s. Used by the
  isolation dashboard and (later) the health gap finder.
  Owner: Leticia.
  Scaffold only - replace with the real grid + metric rows.
-->
<template>
  <section class="compare" aria-label="Compare areas">
    <header class="compare-head">
      <h2>Compare areas</h2>
      <p class="muted">Up to three SA2s side by side.</p>
    </header>

    <div class="placeholder">
      <p>Comparison grid will render here, one column per SA2 supplied
        in <code>codes</code>.</p>
      <p class="hint">codes received: {{ (codes || []).join(', ') || '-' }}</p>
    </div>
  </section>
</template>

<script setup>
defineProps({
  // Array of SA2 codes (max 3). Sent to /api/isolation/compare or the
  // equivalent compare endpoint depending on the parent view.
  codes:  { type: Array, default: () => [] },
  metric: { type: String, default: 'isolation' },  // isolation | health-gap
});
</script>

<style scoped>
.compare {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
.compare-head h2 {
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
code {
  font-family: ui-monospace, monospace;
  background: #F2EDE7; padding: 1px 6px; border-radius: 3px;
}
</style>
