<!--
  Epic 2.1 / 2.3 - Compare Panel
  Side-by-side comparison of 2-3 SA2s. Highlights the best value in each
  metric row. Used by the isolation dashboard; the health gap finder will
  use it later.
-->
<template>
  <section class="compare" v-if="areas?.length" aria-label="Compare areas">
    <header class="compare-head">
      <div>
        <h2>Compare areas</h2>
        <p class="muted">Best value in each row is highlighted.</p>
      </div>
      <button
        v-if="$attrs.onRemoveAll"
        class="text-btn"
        type="button"
        @click="$emit('remove-all')"
      >Clear comparison</button>
    </header>

    <div
      class="grid-scroll"
      role="region"
      aria-label="Comparison table, scroll right to see all areas"
      tabindex="0"
    >
    <div class="grid" :style="{ '--col-count': areas.length }">
      <!-- Header row with SA2 names + remove buttons -->
      <div class="row row-head">
        <div class="cell cell-key">Metric</div>
        <div
          v-for="area in areas"
          :key="area.sa2_code"
          class="cell cell-area-head"
        >
          <span class="area-name">{{ area.sa2_name || 'Unknown area' }}</span>
          <span class="area-code">SA2 {{ area.sa2_code }}</span>
          <button
            v-if="$attrs.onRemove"
            class="remove-btn"
            type="button"
            :aria-label="`Remove ${area.sa2_name || area.sa2_code} from comparison`"
            @click="$emit('remove', area.sa2_code)"
          >×</button>
        </div>
      </div>

      <!-- Headline score row -->
      <div class="row">
        <div class="cell cell-key">Connectedness Score</div>
        <div
          v-for="(area, i) in areas"
          :key="area.sa2_code"
          class="cell"
          :class="{ best: isBest(area.score, scoreValues, 'high') }"
        >
          <span class="score-num" :class="bandClass(area.score)">
            {{ area.score ?? '--' }}<span class="denom" v-if="area.score != null">/100</span>
          </span>
          <span class="score-label" v-if="area.label">{{ area.label }}</span>
          <span
            v-if="i > 0 && deltaTone(area.score, areas[0].score, 'high')"
            class="delta"
            :class="deltaTone(area.score, areas[0].score, 'high')"
            :aria-label="deltaAria(area.score, areas[0].score, 'high', 'connectedness')"
          >
            <span class="arrow" aria-hidden="true">{{ deltaArrow(area.score, areas[0].score, 'high') }}</span>
            {{ deltaWord(area.score, areas[0].score, 'high') }}
          </span>
        </div>
      </div>

      <!-- Subscore rows -->
      <div class="row" v-for="row in metricRows" :key="row.key">
        <div class="cell cell-key">
          {{ row.label }}
          <span class="key-note" v-if="row.note">{{ row.note }}</span>
        </div>
        <div
          v-for="(area, i) in areas"
          :key="area.sa2_code"
          class="cell"
          :class="{ best: isBest(row.read(area), valuesFor(row.key), row.direction) }"
        >
          <span class="metric-value">{{ row.format(row.read(area)) }}</span>
          <span
            v-if="i > 0 && deltaTone(row.read(area), row.read(areas[0]), row.direction)"
            class="delta"
            :class="deltaTone(row.read(area), row.read(areas[0]), row.direction)"
            :aria-label="deltaAria(row.read(area), row.read(areas[0]), row.direction, row.label)"
          >
            <span class="arrow" aria-hidden="true">{{ deltaArrow(row.read(area), row.read(areas[0]), row.direction) }}</span>
            {{ deltaWord(row.read(area), row.read(areas[0]), row.direction) }}
          </span>
        </div>
      </div>

    </div>
    </div>

    <p
      v-if="areas.length > 1"
      class="legend-note"
    >
      <strong>{{ areas[0].sa2_name || 'First area' }}</strong>
      is the reference area. Arrows on the other columns show whether
      each metric improves or weakens compared to it.
    </p>
  </section>
</template>

<script setup>
import { computed } from 'vue';

const props = defineProps({
  areas: { type: Array, default: () => [] },
});

defineEmits(['remove', 'remove-all']);

// Each row pulls a value from the area, formats it, and tells us
// whether higher or lower is "better" for highlighting.
const metricRows = [
  {
    key: 'volunteering',
    label: 'Volunteering rate',
    note: 'state percentile',
    direction: 'high',
    read: (a) => a.subscores?.volunteering_rate_percentile,
    format: (v) => v == null ? '--' : `${Math.round(v)}`,
  },
  {
    key: 'lone',
    label: 'Lone-person households',
    note: 'state percentile (lower = less isolated)',
    direction: 'low',
    read: (a) => a.subscores?.lone_household_percentile,
    format: (v) => v == null ? '--' : `${Math.round(v)}`,
  },
  {
    key: 'transport',
    label: 'Public transport',
    note: 'frequency score',
    direction: 'high',
    read: (a) => a.subscores?.transport_frequency_score,
    format: (v) => v == null ? '--' : `${Math.round(v)}`,
  },
  {
    key: 'libraries',
    label: 'Libraries',
    direction: 'high',
    read: (a) => a.counts?.libraries,
    format: (v) => v == null ? '--' : `${v}`,
  },
  {
    key: 'community_centres',
    label: 'Community centres',
    direction: 'high',
    read: (a) => a.counts?.community_centres,
    format: (v) => v == null ? '--' : `${v}`,
  },
];

const scoreValues = computed(() => props.areas.map(a => a.score));

function valuesFor(key) {
  const row = metricRows.find(r => r.key === key);
  return props.areas.map(row.read);
}

function isBest(value, values, direction) {
  if (value == null) return false;
  const valid = values.filter(v => v != null);
  if (valid.length < 2) return false;
  const target = direction === 'low' ? Math.min(...valid) : Math.max(...valid);
  return value === target;
}

function bandClass(score) {
  if (score == null) return '';
  if (score >= 65) return 'good';
  if (score >= 40) return 'mid';
  return 'low';
}

// Delta helpers - compare a value against the first (reference) area
// in the comparison and return tone, arrow, and a one-word label so
// the user reads the direction at a glance. AC2.1.7.
function deltaSign(value, ref, direction) {
  if (value == null || ref == null) return 0;
  const v = parseFloat(value), r = parseFloat(ref);
  if (!Number.isFinite(v) || !Number.isFinite(r)) return 0;
  if (Math.abs(v - r) < 0.5) return 0;          // treat near-equal as flat
  const better = direction === 'low' ? v < r : v > r;
  return better ? 1 : -1;
}

function deltaTone(value, ref, direction) {
  const s = deltaSign(value, ref, direction);
  if (s > 0) return 'better';
  if (s < 0) return 'worse';
  return null;
}

function deltaArrow(value, ref, direction) {
  const s = deltaSign(value, ref, direction);
  if (s > 0) return '▲';
  if (s < 0) return '▼';
  return '';
}

function deltaWord(value, ref, direction) {
  const s = deltaSign(value, ref, direction);
  if (s > 0) return 'better';
  if (s < 0) return 'weaker';
  return '';
}

function deltaAria(value, ref, direction, label) {
  const s = deltaSign(value, ref, direction);
  if (s > 0) return `${label}: better than the reference area.`;
  if (s < 0) return `${label}: weaker than the reference area.`;
  return `${label}: about the same as the reference area.`;
}
</script>

<style scoped>
.compare {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 28px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  color: #181410;
}
.compare-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 16px;
  margin-bottom: 20px;
  flex-wrap: wrap;
}
.compare-head h2 {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.4rem;
  font-weight: 800;
  margin: 0 0 4px;
  letter-spacing: -0.01em;
}
.muted { color: #706B67; font-size: 0.92rem; margin: 0; }

/* Horizontal scroll wrapper - on narrow phones a 3-area comparison
   table cannot fit; users can scroll right to see all columns. */
.grid-scroll {
  overflow-x: auto;
  -webkit-overflow-scrolling: touch;
  margin: 0 -4px;
  padding: 0 4px;
}
.grid-scroll:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

.text-btn {
  background: none;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  padding: 8px 14px;
  font-size: 0.85rem;
  font-weight: 600;
  color: #181410;
  cursor: pointer;
  min-height: 44px;
}
.text-btn:hover { border-color: #BE3B1C; color: #BE3B1C; }

.grid {
  display: grid;
  grid-template-columns: minmax(160px, 240px) repeat(var(--col-count), minmax(140px, 1fr));
  gap: 0;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  overflow: hidden;
}
.row {
  display: contents;
}
.cell {
  padding: 14px 16px;
  border-bottom: 1px solid #F2EDE7;
  background: #FFFFFF;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.row-head .cell { border-bottom: 2px solid #181410; background: #FAFAF8; }
.row:last-of-type .cell { border-bottom: none; }

.cell-key {
  background: #F2EDE7;
  font-weight: 600;
  color: #181410;
  font-size: 0.92rem;
}
.key-note {
  font-size: 0.78rem;
  color: #706B67;
  font-weight: 400;
  font-style: italic;
}

.cell-area-head { position: relative; }
.area-name {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  font-size: 1rem;
  color: #181410;
}
.area-code {
  font-size: 0.75rem;
  color: #706B67;
  font-variant-numeric: tabular-nums;
}
.remove-btn {
  position: absolute;
  top: 6px;
  right: 6px;
  width: 28px;
  height: 28px;
  background: none;
  border: 1px solid #E0DAD4;
  border-radius: 4px;
  font-size: 1rem;
  line-height: 1;
  color: #706B67;
  cursor: pointer;
}
.remove-btn:hover { color: #BE3B1C; border-color: #BE3B1C; }

.score-num {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.6rem;
  font-weight: 900;
  font-variant-numeric: tabular-nums;
  line-height: 1;
}
.denom {
  font-family: 'Source Sans 3', sans-serif;
  font-size: 0.82rem;
  font-weight: 400;
  color: #706B67;
  margin-left: 2px;
}
.score-label {
  font-size: 0.82rem;
  font-weight: 600;
}
.metric-value {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.15rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.good { color: #256840; }
.mid  { color: #A05010; }
.low  { color: #BE3B1C; }

.cell.best {
  background: #EEF5EA;
  position: relative;
}
.cell.best::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  bottom: 0;
  width: 3px;
  background: #256840;
}

/* Delta vs reference area - small tag with arrow + word. AC2.1.7. */
.delta {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  margin-top: 4px;
  font-size: 0.72rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  padding: 2px 6px;
  border-radius: 3px;
  align-self: flex-start;
  font-variant-numeric: tabular-nums;
}
.delta.better { background: #E2EFDA; color: #256840; }
.delta.worse  { background: #F8DAD2; color: #BE3B1C; }
.delta .arrow { font-size: 0.78rem; line-height: 1; }

.legend-note {
  margin: 16px 0 0;
  padding: 12px 14px;
  background: #F2EDE7;
  border-radius: 4px;
  font-size: 0.85rem;
  color: #5A5450;
  line-height: 1.5;
}
.legend-note strong {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  color: #181410;
}

@media (max-width: 720px) {
  .grid {
    grid-template-columns: minmax(140px, 1fr) repeat(var(--col-count), minmax(110px, 1fr));
  }
  .cell { padding: 10px 12px; }
}
</style>
