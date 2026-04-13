<template>
  <div class="service-card" :class="colorClass" role="listitem">
    <div class="service-top">
      <span v-if="icon" class="service-icon" aria-hidden="true">{{ icon }}</span>
      <p class="service-name">{{ name }}</p>
    </div>
    <p class="service-count">{{ count ?? 0 }}</p>
    <p class="service-unit">{{ unit }}</p>
    <ScoreBar
      :value="count ?? 0"
      :max="max"
      :color-class="colorClass"
      :height="6"
    />
    <p class="service-status" :class="colorClass">
      <span class="status-dot" :class="colorClass"></span>
      {{ statusLabel }}
    </p>
  </div>
</template>

<script setup>
import ScoreBar from './ScoreBar.vue';

defineProps({
  name:        { type: String, required: true },
  count:       { type: Number, default: null },
  unit:        { type: String, required: true },
  statusLabel: { type: String, required: true },
  // 'green' | 'amber' | 'red' | 'muted'
  colorClass:  { type: String, default: 'muted' },
  // the count that maps to 100% bar fill
  max:         { type: Number, default: 10 },
  icon:        { type: String, default: '' },
});
</script>

<style scoped>
.service-card {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-top: 3px solid #E0DAD4;
  border-radius: 6px;
  padding: 26px 24px;
  box-shadow: 0 1px 4px rgba(0,0,0,0.05);
  transition: box-shadow 0.2s, border-color 0.2s, border-top-color 0.2s;
}

.service-card.green { border-top-color: #256840; }
.service-card.amber { border-top-color: #A05010; }
.service-card.red   { border-top-color: #9B2323; }

.service-card:hover {
  box-shadow: 0 6px 18px rgba(0,0,0,0.09);
  border-color: #C8C2BC;
}

.service-top {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 0 0 12px;
}

.service-icon {
  font-size: 1.2rem;
  line-height: 1;
  flex-shrink: 0;
}

.service-name {
  font-size: 0.88rem;
  font-weight: 600;
  color: #4A4240;
  text-transform: uppercase;
  letter-spacing: 0.07em;
  margin: 0;
}

.service-count {
  font-family: 'Bitter', Georgia, serif;
  font-size: 2.4rem;
  font-weight: 900;
  color: #181410;
  margin: 0 0 2px;
  line-height: 1;
}

.service-unit {
  font-size: 0.95rem;
  color: #4A4240;
  margin: 0 0 14px;
  font-weight: 400;
}

.service-status {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 0.95rem;
  font-weight: 600;
  margin: 0;
}

.service-status.green { color: #256840; }
.service-status.amber { color: #A05010; }
.service-status.red   { color: #9B2323; }
.service-status.muted { color: #706B67; }

.status-dot {
  width: 9px;
  height: 9px;
  border-radius: 50%;
  flex-shrink: 0;
}

.status-dot.green { background: #256840; }
.status-dot.amber { background: #A05010; }
.status-dot.red   { background: #9B2323; }
.status-dot.muted { background: #9A948E; }

@media (prefers-reduced-motion: reduce) {
  .service-card { transition: none; }
}
</style>
