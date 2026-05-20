<!--
  Toggle button used on Area Dashboard (and anywhere we want to let
  the user add the currently-viewed SA2 to the compare shortlist).
  States: not in list (action: add) / in list (action: remove) / list
  full and not in (disabled with count).

  When this area is in the shortlist, a contextual chip appears below
  the button guiding the user to the next step: compare if count >= 2,
  or a soft hint to add one more if count === 1.
-->
<template>
  <div class="shortlist-wrap">
    <button
      type="button"
      class="shortlist-btn"
      :class="{ 'is-active': inList, 'is-disabled': disabled }"
      :disabled="disabled"
      :aria-pressed="String(inList)"
      :aria-label="ariaLabel"
      @click="onClick"
    >
      <span class="icon" aria-hidden="true">{{ inList ? '✓' : '+' }}</span>
      <span class="label">{{ buttonLabel }}</span>
      <span class="count">({{ shortlist.count.value }}/{{ shortlist.MAX_CODES }})</span>
    </button>

    <transition name="nudge">
      <div v-if="inList" class="next-nudge" aria-live="polite">
        <RouterLink
          v-if="shortlist.canCompare.value"
          :to="{ name: 'compare' }"
          class="nudge-link"
        >
          Compare your saved areas →
        </RouterLink>
        <span v-else class="nudge-hint">
          Add one more area to start comparing.
        </span>
      </div>
    </transition>
  </div>
</template>

<script setup>
import { computed } from 'vue';
import { RouterLink } from 'vue-router';
import { useShortlist } from '../composables/useShortlist';

const props = defineProps({
  sa2Code: { type: String, required: true },
  sa2Name: { type: String, default: '' },
});

const shortlist = useShortlist();

const inList   = computed(() => shortlist.has(props.sa2Code));
const disabled = computed(() => !inList.value && shortlist.isFull.value);

const buttonLabel = computed(() => {
  if (inList.value) return 'Saved to shortlist';
  if (disabled.value) return 'Shortlist full';
  return 'Add to shortlist';
});

const ariaLabel = computed(() => {
  const name = props.sa2Name || 'this area';
  if (inList.value)    return `Remove ${name} from comparison shortlist`;
  if (disabled.value)  return `Shortlist is full. Remove another area before adding ${name}.`;
  return `Add ${name} to comparison shortlist`;
});

function onClick() {
  if (disabled.value) return;
  shortlist.toggle(props.sa2Code, props.sa2Name);
}
</script>

<style scoped>
.shortlist-wrap {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 8px;
}

.shortlist-btn {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.95rem;
  font-weight: 700;
  padding: 12px 18px;
  border-radius: 4px;
  border: 2px solid #181410;
  background: #FFFFFF;
  color: #181410;
  cursor: pointer;
  min-height: 48px;
  box-shadow: 3px 3px 0 #181410;
  transition: transform 0.14s, box-shadow 0.14s, background 0.14s, color 0.14s;
}
.shortlist-btn:hover:not(.is-disabled) {
  background: #BE3B1C;
  color: #FFFFFF;
  border-color: #BE3B1C;
  transform: translate(-1px, -1px);
  box-shadow: 4px 4px 0 #181410;
}
.shortlist-btn:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 3px;
}
.is-active {
  background: #2B5420;
  color: #FFFFFF;
  border-color: #2B5420;
}
.is-active:hover:not(.is-disabled) {
  background: #98300F;
  border-color: #98300F;
}
.is-disabled {
  opacity: 0.55;
  cursor: not-allowed;
  box-shadow: none;
}

.icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 22px;
  height: 22px;
  background: rgba(255,255,255,0.15);
  border-radius: 3px;
  font-weight: 700;
  font-size: 1rem;
  line-height: 1;
}
.shortlist-btn:not(.is-active) .icon {
  background: #F2EDE7;
  color: #181410;
}
.count {
  font-size: 0.78rem;
  font-weight: 600;
  opacity: 0.7;
  font-variant-numeric: tabular-nums;
}

/* Contextual next-step chip */
.next-nudge {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem;
}

.nudge-link {
  display: inline-block;
  color: #2B5420;
  font-weight: 700;
  text-decoration: underline;
  text-underline-offset: 2px;
  padding: 2px 0;
  border-radius: 2px;
}
.nudge-link:hover { color: #BE3B1C; }
.nudge-link:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

.nudge-hint {
  color: #706B67;
  font-style: italic;
}

/* Slide-down transition */
.nudge-enter-active { transition: opacity 0.2s ease, transform 0.2s ease; }
.nudge-leave-active { transition: opacity 0.15s ease; }
.nudge-enter-from   { opacity: 0; transform: translateY(-4px); }
.nudge-leave-to     { opacity: 0; }
</style>
