<!--
  Epic 2.4 - Leaflet Map
  Wraps a Leaflet instance with the SA2 choropleth and facility pins.
  Map design rules in CLAUDE.md MUST be followed:
    - Custom tile provider (CartoDB Voyager or Stadia Smooth Dark).
    - SettleWell teal-to-terracotta colour ramp, no rainbow palettes.
    - Custom SVG facility markers, not default Leaflet blue.
    - Custom zoom controls matching the SettleWell UI.
    - Larger tap targets and simplified tooltips on mobile.
  Owner: Leticia.
  Scaffold only - mount the real Leaflet instance in Iteration 2 build.
-->
<template>
  <div class="leaflet-host" :aria-label="'Map of Victoria with ' + activeLayer + ' layer'">
    <div class="placeholder">
      <p>Leaflet map mounts here.</p>
      <p class="hint">activeLayer = {{ activeLayer }}</p>
      <p class="hint">facilityTypes = {{ (facilityTypes || []).join(', ') || '-' }}</p>
    </div>
  </div>
</template>

<script setup>
defineProps({
  // 'isolation' | 'affordability' | 'health-gap'
  activeLayer:   { type: String, default: 'isolation' },
  facilityTypes: { type: Array,  default: () => [] },
  centerSa2:     { type: String, default: '' },
});

defineEmits(['select-area']);
</script>

<style scoped>
.leaflet-host {
  position: relative;
  width: 100%;
  min-height: 480px;
  background: #F2EDE7;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}
.placeholder {
  position: absolute; inset: 0;
  display: flex; flex-direction: column;
  align-items: center; justify-content: center;
  padding: 24px; text-align: center;
  border: 2px dashed #D8D2CC; border-radius: 6px;
  color: #706B67;
}
.hint { font-size: 0.85rem; margin: 4px 0 0; }
</style>
