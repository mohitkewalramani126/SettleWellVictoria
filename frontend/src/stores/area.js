import { defineStore } from 'pinia';
import { ref } from 'vue';
import api from '../services/api';
import { mockSearchResults } from '../mockData.js';

export const useAreaStore = defineStore('area', () => {
  const currentArea = ref(null);
  const searchResults = ref([]);
  const loading = ref(false);
  const error = ref(null);

  async function fetchArea(sa2Code) {
    loading.value = true;
    error.value = null;
    try {
      currentArea.value = await api.getArea(sa2Code);
    } catch (err) {
      error.value = err.message;
    } finally {
      loading.value = false;
    }
  }

  async function search(query) {
    loading.value = true;
    error.value = null;
    try {
      // mock data
      searchResults.value = mockSearchResults;
    } catch (err) {
      error.value = err.message;
    } finally {
      loading.value = false;
    }
  }

  return { currentArea, searchResults, loading, error, fetchArea, search };
});
