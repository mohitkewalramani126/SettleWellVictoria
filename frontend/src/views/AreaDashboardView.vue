<template>
  <main class="dashboard">
    <p v-if="store.loading">Loading...</p>
    <p v-else-if="store.error" class="error">{{ store.error }}</p>
    <div v-else-if="store.currentArea">
      <h1>{{ store.currentArea.sa2_name }}</h1>
    </div>
  </main>
</template>

<script setup>
import { onMounted } from 'vue';
import { useRoute } from 'vue-router';
import { useAreaStore } from '../stores/area';

const route = useRoute();
const store = useAreaStore();

onMounted(() => {
  store.fetchArea(route.params.sa2_code);
});
</script>
