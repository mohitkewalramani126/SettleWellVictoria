<template>
  <div class="score-bar-wrap" aria-hidden="true">
    <div class="score-bar-bg">
      <div
        class="score-bar-fill"
        :class="colorClass"
        :style="{ '--fill-pct': fillPct + '%' }"
      ></div>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue';

const props = defineProps({
  // 0-100 value to fill
  value:     { type: Number, default: 0 },
  // max value that represents 100% width (defaults to 100 for score bars)
  max:       { type: Number, default: 100 },
  // 'green' | 'amber' | 'red' | 'muted'
  colorClass: { type: String, default: 'muted' },
  height:    { type: Number, default: 8 },
});

const fillPct = computed(() => Math.min((props.value / props.max) * 100, 100));
</script>

<style scoped>
.score-bar-wrap { margin: 10px 0 8px; }

.score-bar-bg {
  height: v-bind('props.height + "px"');
  background: #E0DAD4;
  border-radius: 4px;
  overflow: hidden;
}

@keyframes fillBar {
  from { width: 0; }
  to   { width: var(--fill-pct, 0%); }
}

.score-bar-fill {
  height: 100%;
  width: 0;
  border-radius: 4px;
  animation: fillBar 1s ease forwards 0.5s;
}

.score-bar-fill.green { background: #256840; }
.score-bar-fill.amber { background: #A05010; }
.score-bar-fill.red   { background: #9B2323; }
.score-bar-fill.muted { background: #9A948E; }

@media (prefers-reduced-motion: reduce) {
  .score-bar-fill { animation: none; width: var(--fill-pct, 0%); }
}
</style>
