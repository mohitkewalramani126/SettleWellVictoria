<template>
  <button
    class="shortlist-btn"
    :class="{ added: isInShortlist(sa2Code) }"
    :disabled="!isInShortlist(sa2Code) && codes.length >= MAX"
    :aria-pressed="isInShortlist(sa2Code)"
    :aria-label="isInShortlist(sa2Code) ? `Remove ${areaName} from comparison` : `Add ${areaName} to comparison`"
    @click="toggle"
  >
    <span aria-hidden="true">{{ isInShortlist(sa2Code) ? '✓' : '+' }}</span>
    {{ isInShortlist(sa2Code) ? 'Added' : 'Compare' }}
  </button>
</template>

<script setup>
import { useShortlist } from '@/composables/useShortlist'

const props = defineProps({
  sa2Code: { type: String, required: true },
  areaName: { type: String, required: true },
})

const { codes, add, remove, isInShortlist, MAX } = useShortlist()

function toggle() {
  if (isInShortlist(props.sa2Code)) {
    remove(props.sa2Code)
  } else {
    add(props.sa2Code, props.areaName)
  }
}
</script>

<style scoped>
.shortlist-btn {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 8px 16px;
  min-height: 44px;
  min-width: 44px;
  border: 2px solid #2d6a4f;
  border-radius: 6px;
  background: white;
  color: #2d6a4f;
  font-size: 0.95rem;
  cursor: pointer;
  transition: background 0.15s, color 0.15s;
}
.shortlist-btn.added {
  background: #2d6a4f;
  color: white;
}
.shortlist-btn:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}
.shortlist-btn:focus-visible {
  outline: 3px solid #2d6a4f;
  outline-offset: 2px;
}
</style>