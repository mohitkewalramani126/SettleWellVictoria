<template>
  <div class="metric-card" :class="colorClass" role="listitem">
    <div class="metric-top">
      <p class="metric-label">{{ label }}</p>
      <div class="metric-top-right">
        <!-- Info button - only shown when infoText is provided -->
        <div v-if="infoText" class="info-wrap">
          <button
            class="info-btn"
            :aria-expanded="infoOpen ? 'true' : 'false'"
            :aria-controls="tooltipId"
            :aria-label="'How ' + label + ' is calculated'"
            @click.stop="toggleInfo"
            @keydown.escape="closeInfo"
          >i</button>
          <div
            v-if="infoOpen"
            :id="tooltipId"
            class="info-tooltip"
            role="tooltip"
          >
            <p class="tooltip-text">{{ infoText }}</p>
          </div>
        </div>
        <span v-if="icon" class="metric-icon" aria-hidden="true">{{ icon }}</span>
      </div>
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
import { ref, watch, onMounted, onUnmounted } from 'vue';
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
  infoText: { type: String, default: '' },
});

// Unique ID for aria-controls linkage
const tooltipId = `metric-tip-${Math.random().toString(36).slice(2, 8)}`;
const infoOpen  = ref(false);

function toggleInfo() { infoOpen.value = !infoOpen.value; }
function closeInfo()  { infoOpen.value = false; }

function handleOutsideClick(e) {
  if (infoOpen.value && !e.target.closest('.info-wrap')) {
    infoOpen.value = false;
  }
}

onMounted(()   => document.addEventListener('click', handleOutsideClick));
onUnmounted(() => document.removeEventListener('click', handleOutsideClick));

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

.metric-top-right {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-shrink: 0;
}

/* ── Info button ──────────────────────────────────────────────────────────── */
.info-wrap {
  position: relative;
}

.info-btn {
  width: 20px;
  height: 20px;
  border-radius: 50%;
  border: 1.5px solid #C0B9B3;
  background: transparent;
  color: #706B67;
  font-size: 1.25rem;
  font-weight: 700;
  font-style: italic;
  line-height: 1;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 0;
  padding-bottom: 1px;
  transition: border-color 0.15s, color 0.15s, background 0.15s;
  font-family: Georgia, serif;
}

.info-btn:hover {
  border-color: #BE3B1C;
  color: #BE3B1C;
  background: rgba(190,59,28,0.06);
}
.info-btn:focus-visible {
  border-color: #BE3B1C;
  color: #BE3B1C;
  background: rgba(190,59,28,0.06);
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

.info-btn[aria-expanded="true"] {
  border-color: #BE3B1C;
  color: #BE3B1C;
  background: rgba(190,59,28,0.06);
}

/* ── Tooltip ──────────────────────────────────────────────────────────────── */
.info-tooltip {
  position: absolute;
  top: calc(100% + 8px);
  right: 0;
  width: 240px;
  background: #181410;
  color: #F5F0EB;
  border-radius: 8px;
  padding: 12px 14px;
  z-index: 200;
  box-shadow: 0 8px 24px rgba(0,0,0,0.25);
}

/* Upward arrow pointing to the button */
.info-tooltip::before {
  content: '';
  position: absolute;
  top: -6px;
  right: 6px;
  width: 12px;
  height: 12px;
  background: #181410;
  transform: rotate(45deg);
  border-radius: 2px;
}

.tooltip-text {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.82rem;
  line-height: 1.55;
  margin: 0;
  position: relative;
  z-index: 1;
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
