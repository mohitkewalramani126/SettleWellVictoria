import { defineStore } from 'pinia';
import { ref } from 'vue';
import api from '../services/api';

// This store is the single source of truth for area data across the app.
// Both the search results list (HomeView) and the area dashboard (AreaDashboardView)
// read from here. Components never call the API directly.
export const useAreaStore = defineStore('area', () => {
  const currentArea = ref(null);
  const searchResults = ref([]);
  const loading = ref(false);
  const error = ref(null);

  // Fetches the full profile for one SA2 area by its 9-digit code.
  // Called when the user navigates to /area/:sa2_code.
  // The API returns both flat fields (for the current dashboard cards)
  // and a nested structure (for future detailed sections).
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

  // Searches for areas matching a suburb name or postcode.
  // The backend handles both cases - 4-digit input is treated as a postcode,
  // anything else does a name search across sa2_name and lga_name.
  async function search(query) {
    loading.value = true;
    error.value = null;
    try {
      searchResults.value = await api.searchAreas(query);
    } catch (err) {
      error.value = err.message;
    } finally {
      loading.value = false;
    }
  }

  return { currentArea, searchResults, loading, error, fetchArea, search };
});
