<template>
  <div class="metric-card" :class="colorClass" role="listitem">
    <div class="metric-top">
      <p class="metric-label">{{ label }}</p>
      <span v-if="icon" class="metric-icon" aria-hidden="true">{{ icon }}</span>
    </div>
    <p class="metric-number" :class="colorClass">
      <span v-if="value != null">
        {{ displayedValue.toLocaleString() }}<span v-if="showDenom" class="metric-denom">/100</span>
      </span>
      <span v-else class="na-value">Not yet available</span>
    </p>
    <ScoreBar
      v-if="value != null && showBar"
      :value="value"
      :color-class="colorClass"
    />
    <p v-if="value != null && sublabel" class="metric-sub" :class="colorClass">
      {{ sublabel }}
    </p>
    <p v-else-if="value == null && sublabel" class="metric-sub muted">
      {{ sublabel }}
    </p>
  </div>
</template>

<script setup>
import { ref, watch } from 'vue';
import ScoreBar from './ScoreBar.vue';

const props = defineProps({
  label:    { type: String,  required: true },
  value:    { type: Number,  default: null },
  sublabel: { type: String,  default: '' },
  // 'green' | 'amber' | 'red' | 'muted' | 'plain'
  colorClass: { type: String, default: 'plain' },
  showBar:  { type: Boolean, default: true },
  showDenom: { type: Boolean, default: false },
  icon:     { type: String, default: '' },
});

const displayedValue = ref(0);

function animateCount(target, duration = 900) {
  if (target == null) { displayedValue.value = 0; return; }
  const startTime = performance.now();
  function step(now) {
    const elapsed  = now - startTime;
    const progress = Math.min(elapsed / duration, 1);
    const eased    = 1 - Math.pow(1 - progress, 3);
    displayedValue.value = Math.round(eased * target);
    if (progress < 1) requestAnimationFrame(step);
  }
  requestAnimationFrame(step);
}

watch(() => props.value, (val) => {
  setTimeout(() => animateCount(val), 120);
}, { immediate: true });
</script>

<style scoped>
.metric-card {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 28px 24px 24px;
  box-shadow: 0 1px 4px rgba(24,20,16,0.05);
  border-top: 4px solid #E0DAD4;
  transition: border-top-color 0.2s, box-shadow 0.2s;
  position: relative;
}

.metric-card:hover {
  box-shadow: 0 6px 18px rgba(24,20,16,0.1);
}

/* Color accent on top border when rating is known */
.metric-card.green { border-top-color: #256840; }
.metric-card.amber { border-top-color: #A05010; }
.metric-card.red   { border-top-color: #9B2323; }
.metric-card.plain { border-top-color: #BE3B1C; }

.metric-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 8px;
  margin: 0 0 14px;
}

.metric-label {
  font-size: 0.88rem;
  font-weight: 600;
  color: #4A4240;
  text-transform: uppercase;
  letter-spacing: 0.07em;
  margin: 0;
  flex: 1;
}

.metric-icon {
  font-size: 1.3rem;
  line-height: 1;
  flex-shrink: 0;
  margin-top: -1px;
}

.metric-number {
  font-family: 'Bitter', Georgia, serif;
  font-size: 2.8rem;
  font-weight: 900;
  line-height: 1;
  margin: 0 0 10px;
  font-variant-numeric: tabular-nums;
}

.metric-number.plain { color: #181410; }
.metric-number.green { color: #256840; }
.metric-number.amber { color: #A05010; }
.metric-number.red   { color: #9B2323; }
.metric-number.muted { color: #706B67; }

.metric-denom {
  font-size: 1.1rem;
  font-weight: 400;
  color: #9A948E;
  margin-left: 2px;
}

.metric-sub {
  font-size: 0.95rem;
  font-weight: 600;
  margin: 4px 0 0;
}

.metric-sub.green { color: #256840; }
.metric-sub.amber { color: #A05010; }
.metric-sub.red   { color: #9B2323; }
.metric-sub.muted { color: #706B67; }

.na-value {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  font-weight: 400;
  color: #706B67;
}

@media (prefers-reduced-motion: reduce) {
  .metric-card { transition: none; }
}
</style>
