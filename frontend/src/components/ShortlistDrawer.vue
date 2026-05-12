<template>
  <div v-if="codes.length > 0" class="shortlist-drawer" role="complementary" aria-label="Comparison shortlist">
    <div class="drawer-header">
      <span>Compare ({{ codes.length }}/{{ MAX }})</span>
      <button class="clear-btn" @click="clear" aria-label="Clear shortlist">Clear</button>
    </div>
    <ul class="drawer-list">
      <li v-for="item in items" :key="item.code" class="drawer-item">
        <span>{{ item.name }}</span>
        <button class="remove-btn" @click="remove(item.code)" :aria-label="`Remove ${item.name}`">✕</button>
      </li>
    </ul>
    <router-link
      v-if="codes.length >= 2"
      :to="{ name: 'comparison', query: { codes: codes.join(',') } }"
      class="compare-link"
    >
      Compare now →
    </router-link>
    <p v-else class="hint">Add at least 2 areas to compare</p>
  </div>
</template>

<script setup>
import { useShortlist } from '@/composables/useShortlist'

const { items, codes, remove, clear, MAX } = useShortlist()

</script>

<style scoped>
.shortlist-drawer {
  position: fixed;
  bottom: 24px;
  right: 24px;
  width: 240px;
  background: white;
  border: 1px solid #d1d5db;
  border-radius: 10px;
  box-shadow: 0 4px 16px rgba(0,0,0,0.12);
  padding: 16px;
  z-index: 100;
}
.drawer-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-weight: 600;
  margin-bottom: 10px;
}
.clear-btn {
  background: none;
  border: none;
  color: #6b7280;
  cursor: pointer;
  font-size: 0.85rem;
  min-height: 44px;
  min-width: 44px;
}
.drawer-list {
  list-style: none;
  padding: 0;
  margin: 0 0 12px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.drawer-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-size: 0.9rem;
}
.remove-btn {
  background: none;
  border: none;
  cursor: pointer;
  color: #9ca3af;
  min-height: 44px;
  min-width: 44px;
}
.compare-link {
  display: block;
  text-align: center;
  background: #2d6a4f;
  color: white;
  padding: 10px;
  border-radius: 6px;
  text-decoration: none;
  font-weight: 600;
}
.hint {
  font-size: 0.8rem;
  color: #9ca3af;
  text-align: center;
  margin: 0;
}
</style>