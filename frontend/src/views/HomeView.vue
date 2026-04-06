<template>
  <main class="home">
    <h1>SettleWell Victoria</h1>
    <p>Find out if a regional town is right for you before you move.</p>

    <div class="search-wrapper">
      <input
        v-model="query"
        type="text"
        placeholder="Search for a town or postcode"
        aria-label="Search for a town or postcode"
        @keyup.enter="handleSearch"
      />
      <button @click="handleSearch" :disabled="store.loading">
        {{ store.loading ? 'Searching...' : 'Search' }}
      </button>
    </div>

    <p v-if="store.error" class="error">{{ store.error }}</p>
  </main>
</template>

<script setup>
import { ref } from 'vue';
import { useAreaStore } from '../stores/area';

const query = ref('');
const store = useAreaStore();

async function handleSearch() {
  if (query.value.trim().length < 2) return;
  await store.search(query.value.trim());
}
</script>
