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

    <!-- list of searchResults -->
    <ul v-if="store.searchResults.length > 0" class="results-list">
      <li
        v-for="area in store.searchResults"
        :key="area.sa2_code"
        @click="goToArea(area.sa2_code)"
        class="result-item"
      >
        <span class="area-name">{{ area.sa2_name }}</span>
        <span class="lga-name">{{ area.lga_name }}</span>
      </li>
    </ul>
    <p v-else-if="searched && !store.loading" class="no-results">
      No areas found. Try a different suburb or postcode.
    </p>

  </main>
</template>

<script setup>
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';

const query = ref('');
const store = useAreaStore();
const searched = ref(false);
const router = useRouter();

async function handleSearch() {
  if (query.value.trim().length < 2) return;
  await store.search(query.value.trim());
}

function goToArea(sa2Code) {
  router.push(`/area/${sa2Code}`);
}
</script>
