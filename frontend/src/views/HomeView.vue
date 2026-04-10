<template>
  <div class="page">
    <!-- Navbar -->
    <nav class="navbar">
      <span class="nav-logo">SettleWell Victoria</span>
    </nav>

    <!-- Hero -->
    <main class="hero">
      <h1>Find the Right Community for You</h1>
      <p class="tagline">Compare regional areas based on healthcare, affordability, and community support.</p>

   
      <div class="search-box">
        <div class="search-input-row">
          <span class="search-icon">🔍</span>
          <input
            id="search-input"
            v-model="query"
            type="text"
            placeholder="Enter suburb or postcode"
            aria-label="Search for a town or postcode"
            @keyup.enter="handleSearch"
          />
        </div>
        <button @click="handleSearch" :disabled="store.loading">
          {{ store.loading ? 'Searching...' : 'Search' }}
        </button>
        <p class="search-hint">Example: "Melbourne 3000"</p>

       
        <ul v-if="store.searchResults.length > 0" class="results-list" role="listbox">
          <li
            v-for="area in store.searchResults"
            :key="area.sa2_code"
            @click="goToArea(area.sa2_code)"
            class="result-item"
            role="option"
            tabindex="0"
            @keyup.enter="goToArea(area.sa2_code)"
          >
            <span class="result-name">{{ area.sa2_name }}</span>
            <span class="result-lga">{{ area.lga_name }}</span>
          </li>
        </ul>

        <p v-if="store.error" class="error-msg">{{ store.error }}</p>
        <p v-else-if="searched && !store.loading && store.searchResults.length === 0" class="no-results">
          No areas found. Try a different suburb or postcode.
        </p>
      </div>

    
      <div class="info-cards">
        <div class="info-card">
          <div class="info-icon-wrap pink">
            <span>❤️</span>
          </div>
          <h3>Healthcare Access</h3>
          <p>Check GP availability, hospital access, and nearby health services.</p>
        </div>
        <div class="info-card">
          <div class="info-icon-wrap green">
            <span>💲</span>
          </div>
          <h3>Affordability</h3>
          <p>Compare rent prices and cost of living for retirees.</p>
        </div>
        <div class="info-card">
          <div class="info-icon-wrap blue">
            <span>👥</span>
          </div>
          <h3>Community</h3>
          <p>Explore social connections, volunteering, and local support services.</p>
        </div>
      </div>
    </main>

    <!-- Footer -->
    <footer class="footer">
      <p>Designed to help you make informed decisions about where to live</p>
    </footer>
  </div>
</template>

<script setup>
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { useAreaStore } from '../stores/area';

const query = ref('');
const searched = ref(false);
const store = useAreaStore();
const router = useRouter();

async function handleSearch() {
  if (query.value.trim().length < 2) return;
  searched.value = true;
  await store.search(query.value.trim());
}

function goToArea(sa2Code) {
  router.push(`/area/${sa2Code}`);
}
</script>

<style scoped>
.page {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: #f0f4f8;
  font-size: 16px;
}

/* Navbar */
.navbar {
  background: white;
  padding: 16px 32px;
  border-bottom: 1px solid #e5e7eb;
}

.nav-logo {
  font-size: 1.1rem;
  font-weight: 700;
  color: #1e3a5f;
}

/* Hero */
.hero {
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  padding: 64px 16px 48px;
  text-align: center;
}

.hero h1 {
  font-size: 3.6rem;
  font-weight: 800;
  color: #1e3a5f;
  margin: 0 0 16px;
  max-width: 1000px;
  line-height: 1.2;
}

.tagline {
  font-size: 1.1rem;
  color: #4b5563;
  margin: 0 0 40px;
  max-width: 500px;
  line-height: 1.6;
}

.search-box {
  width: 100%;
  max-width: 560px;
  display: flex;
  flex-direction: column;
  align-items: center;
  margin-bottom: 56px;
}

.search-input-row {
  display: flex;
  align-items: center;
  width: 100%;
  background: white;
  border: 1.5px solid #e5e7eb;
  border-radius: 999px;
  padding: 14px 20px;
  gap: 10px;
  box-shadow: 0 2px 8px rgba(0,0,0,0.06);
}

.search-icon {
  font-size: 1rem;
  color: #9ca3af;
}

.search-input-row input {
  flex: 1;
  border: none;
  outline: none;
  font-size: 1rem;
  color: #111827;
  background: transparent;
  min-height: 24px;
}

.search-box button {
  margin-top: 16px;
  padding: 14px 48px;
  font-size: 1rem;
  font-weight: 600;
  background: #16a34a;
  color: white;
  border: none;
  border-radius: 999px;
  cursor: pointer;
  min-height: 44px;
  transition: background 0.2s;
}

.search-box button:hover:not(:disabled) {
  background: #15803d;
}

.search-box button:disabled {
  background: #86efac;
  cursor: not-allowed;
}

.search-hint {
  font-size: 0.85rem;
  color: #9ca3af;
  margin: 10px 0 0;
}


.results-list {
  list-style: none;
  margin: 12px 0 0;
  padding: 0;
  width: 100%;
  border: 1px solid #e5e7eb;
  border-radius: 12px;
  overflow: hidden;
  background: white;
  text-align: left;
}

.result-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 14px 16px;
  cursor: pointer;
  border-bottom: 1px solid #f3f4f6;
  transition: background 0.15s;
  min-height: 44px;
}

.result-item:last-child { border-bottom: none; }
.result-item:hover { background: #f0fdf4; }

.result-name {
  font-size: 1rem;
  font-weight: 600;
  color: #111827;
}

.result-lga {
  font-size: 0.85rem;
  color: #6b7280;
}

.error-msg {
  color: #dc2626;
  font-size: 0.9rem;
  margin-top: 10px;
}

.no-results {
  color: #6b7280;
  font-size: 0.9rem;
  margin-top: 10px;
}


.info-cards {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 20px;
  max-width: 900px;
  width: 100%;
}

.info-card {
  background: white;
  border-radius: 16px;
  padding: 32px 24px;
  text-align: center;
  box-shadow: 0 2px 8px rgba(0,0,0,0.05);
}

.info-icon-wrap {
  width: 64px;
  height: 64px;
  border-radius: 16px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.6rem;
  margin: 0 auto 16px;
}

.info-icon-wrap.pink { background: #fce7f3; }
.info-icon-wrap.green { background: #dcfce7; }
.info-icon-wrap.blue { background: #dbeafe; }

.info-card h3 {
  font-size: 1.1rem;
  font-weight: 700;
  color: #111827;
  margin: 0 0 10px;
}

.info-card p {
  font-size: 0.9rem;
  color: #6b7280;
  line-height: 1.6;
  margin: 0;
}

/* Footer */
.footer {
  text-align: center;
  padding: 24px 16px;
  background: #f0f4f8;
  font-size: 0.85rem;
  color: #9ca3af;
}

@media (max-width: 768px) {
  .hero h1 { font-size: 1.8rem; }
  .info-cards { grid-template-columns: 1fr; }
}
</style>