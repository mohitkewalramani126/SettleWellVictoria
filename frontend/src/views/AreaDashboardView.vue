<template>
  <!-- Loading -->
  <div v-if="loading" class="loading-screen">
    <div class="spinner"></div>
    <p>Loading area data...</p>
  </div>

  <!-- Dashboard -->
  <div class="page" v-else-if="area && !loading">
   
    <nav class="navbar">
      <div class="nav-left">
        <button class="back-btn" @click="router.push('/')">←</button>
        <div class="nav-title">
          <span class="nav-label">Location Insights</span>
          <span class="nav-area">{{ area.sa2_name.toLowerCase() }}</span>
        </div>
      </div>
      <button class="compare-btn">Compare Locations</button>
    </nav>

    <main class="dashboard">
      <!-- Quick Insight -->
      <div class="quick-insight">
        <div class="insight-icon">ℹ️</div>
        <div>
          <p class="insight-title">Quick Insight</p>
          <p class="insight-text">{{ display(area.quick_insight) }}</p>
        </div>
      </div>

      <div class="score-cards">
        <div class="score-card">
          <div class="score-icon-wrap purple">👥</div>
          <p class="score-label">Population 65+</p>
          <p class="score-value plain">
            {{ area.population_65_plus ? area.population_65_plus.toLocaleString() : 'Data not available' }}
          </p>
          <p class="score-sub">residents</p>
        </div>
        <div class="score-card pink-bg">
          <div class="score-icon-wrap green">💲</div>
          <p class="score-label">Rent Affordability</p>
          <p class="score-value red">
            {{ area.rent_affordability_score ? `${area.rent_affordability_score}/100` : 'Data not available' }}
          </p>
          <p class="score-sub">{{ display(area.rent_affordability_label) }}</p>
        </div>
        <div class="score-card yellow-bg">
          <div class="score-icon-wrap blue">📈</div>
          <p class="score-label">Community Score</p>
          <p class="score-value orange">
            {{ area.community_score ? `${area.community_score}/100` : 'Data not available' }}
          </p>
          <p class="score-sub">{{ display(area.community_score_label) }}</p>
        </div>
      </div>

      <!-- Healthcare Services -->
      <div class="section-header">
        <div>
          <h2>Healthcare Services</h2>
          <p class="section-sub">Access to medical facilities and services</p>
        </div>
        <button class="detail-btn">View Detailed Analysis</button>
      </div>

      <div class="service-cards">
        <div class="service-card">
          <div class="service-top">
            <div class="service-icon-wrap red">❤️</div>
            <span class="service-name">GP Clinics</span>
          </div>
          <div class="service-stat">
            <span class="service-num">{{ display(area.gp_count) }}</span>
            <span class="service-unit" v-if="area.gp_count">clinics</span>
          </div>
          <p :class="['service-status', area.gp_count ? gpStatus(area.gp_count).color : '']">
            {{ area.gp_count ? gpStatus(area.gp_count).label : 'Data not available' }}
          </p>
        </div>

        <div class="service-card">
          <div class="service-top">
            <div class="service-icon-wrap blue">🏥</div>
            <span class="service-name">Hospital</span>
          </div>
          <div class="service-stat">
            <span class="service-num">{{ display(area.hospital_count) }}</span>
            <span class="service-unit" v-if="area.hospital_count">km away</span>
          </div>
          <p :class="['service-status', area.hospital_count ? hospitalStatus(area.hospital_count).color : '']">
            {{ area.hospital_count ? hospitalStatus(area.hospital_count).label : 'Data not available' }}
          </p>
        </div>

        <div class="service-card">
          <div class="service-top">
            <div class="service-icon-wrap green">💊</div>
            <span class="service-name">Pharmacies</span>
          </div>
          <div class="service-stat">
            <span class="service-num">{{ display(area.pharmacy_count) }}</span>
            <span class="service-unit" v-if="area.pharmacy_count">locations</span>
          </div>
          <p :class="['service-status', area.pharmacy_count ? pharmacyStatus(area.pharmacy_count).color : '']">
            {{ area.pharmacy_count ? pharmacyStatus(area.pharmacy_count).label : 'Data not available' }}
          </p>
        </div>
      </div>

      <!-- About This Area -->
      <div class="about-bar">
        <div class="about-icon-wrap">📍</div>
        <div class="about-content">
          <span class="about-title">About This Area</span>
          <div class="about-stats">
            <span>Median Weekly Rent
              <strong>{{ area.median_weekly_rent ? `$${area.median_weekly_rent}` : 'Data not available' }}</strong>
            </span>
            <span>Healthcare Rating
              <strong>{{ display(area.healthcare_rating) }}</strong>
            </span>
          </div>
        </div>
      </div>

      <p class="source-note">Source: ABS Census 2021, AIHW 2024, GEN Aged Care Data</p>
    </main>
  </div>

  <!-- Not found -->
  <p v-else class="not-found">Area not found.</p>
</template>

<script setup>
import { computed, ref } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { mockAreas } from '../mockData.js';

const loading = ref(true);
setTimeout(() => { loading.value = false; }, 800);

const route = useRoute();
const router = useRouter();

const area = computed(() => mockAreas[route.params.sa2_code] || null);

function display(value, unit = '') {
  if (value === null || value === undefined || value === '') return 'Data not available';
  return unit ? `${value}${unit}` : value;
}

function gpStatus(count) {
  if (count >= 8) return { label: 'Good access', color: 'green' };
  if (count >= 4) return { label: 'Limited access', color: 'orange' };
  return { label: 'Poor access', color: 'red' };
}

function hospitalStatus(count) {
  if (count >= 2) return { label: 'Very close', color: 'green' };
  if (count >= 1) return { label: 'Nearby', color: 'orange' };
  return { label: 'Far away', color: 'red' };
}

function pharmacyStatus(count) {
  if (count >= 6) return { label: 'Good coverage', color: 'green' };
  if (count >= 3) return { label: 'Some coverage', color: 'orange' };
  return { label: 'Limited coverage', color: 'red' };
}
</script>

<style scoped>
.page {
  min-height: 100vh;
  background: #f0f4f8;
  font-size: 16px;
}

/* Navbar */
.navbar {
  background: white;
  padding: 16px 32px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  border-bottom: 1px solid #e5e7eb;
}

.nav-left {
  display: flex;
  align-items: center;
  gap: 12px;
}

.back-btn {
  background: none;
  border: none;
  font-size: 1.2rem;
  cursor: pointer;
  color: #6b7280;
  padding: 4px 8px;
  min-height: 44px;
  min-width: 44px;
}

.nav-title {
  display: flex;
  flex-direction: column;
}

.nav-label {
  font-size: 0.8rem;
  color: #9ca3af;
}

.nav-area {
  font-size: 1.3rem;
  font-weight: 700;
  color: #111827;
}

.compare-btn {
  background: #1e3a5f;
  color: white;
  border: none;
  border-radius: 10px;
  padding: 12px 20px;
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  min-height: 44px;
}

.compare-btn:hover {
  background: #2563eb;
}

/* Dashboard */
.dashboard {
  max-width: 1000px;
  margin: 0 auto;
  padding: 32px 16px;
}

/* Quick Insight */
.quick-insight {
  background: #eff6ff;
  border: 1px solid #bfdbfe;
  border-radius: 12px;
  padding: 20px 24px;
  display: flex;
  align-items: flex-start;
  gap: 16px;
  margin-bottom: 24px;
}

.insight-icon {
  font-size: 1.4rem;
  margin-top: 2px;
}

.insight-title {
  font-weight: 700;
  color: #1e3a5f;
  margin: 0 0 4px;
  font-size: 1rem;
}

.insight-text {
  color: #4b5563;
  margin: 0;
  font-size: 0.95rem;
  line-height: 1.5;
}

.loading-screen {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 16px;
  color: #6b7280;
  font-size: 1rem;
}

.spinner {
  width: 48px;
  height: 48px;
  border: 4px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: spin 0.8s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}

/* Score cards */
.score-cards {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 16px;
  margin-bottom: 32px;
}

.score-card {
  background: white;
  border-radius: 16px;
  padding: 24px;
  box-shadow: 0 2px 8px rgba(0,0,0,0.05);
}

.score-card.pink-bg { background: #fff1f2; }
.score-card.yellow-bg { background: #fefce8; }

.score-icon-wrap {
  width: 48px;
  height: 48px;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.3rem;
  margin-bottom: 16px;
}

.score-icon-wrap.purple { background: #ede9fe; }
.score-icon-wrap.green { background: #dcfce7; }
.score-icon-wrap.blue { background: #dbeafe; }

.score-label {
  font-size: 0.9rem;
  color: #6b7280;
  margin: 0 0 8px;
}

.score-value {
  font-size: 2.2rem;
  font-weight: 800;
  margin: 0 0 4px;
  line-height: 1;
}

.score-value.plain { color: #111827; }
.score-value.red { color: #dc2626; }
.score-value.orange { color: #d97706; }

.score-sub {
  font-size: 0.85rem;
  color: #9ca3af;
  margin: 0;
}

/* Section header */
.section-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  margin-bottom: 16px;
}

.section-header h2 {
  font-size: 1.2rem;
  font-weight: 700;
  color: #111827;
  margin: 0 0 4px;
}

.section-sub {
  font-size: 0.85rem;
  color: #9ca3af;
  margin: 0;
}

.detail-btn {
  background: white;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 10px 16px;
  font-size: 0.9rem;
  cursor: pointer;
  color: #374151;
  min-height: 44px;
}

/* Service cards */
.service-cards {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 16px;
  margin-bottom: 24px;
}

.service-card {
  background: white;
  border-radius: 16px;
  padding: 24px;
  box-shadow: 0 2px 8px rgba(0,0,0,0.05);
}

.service-top {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 20px;
}

.service-icon-wrap {
  width: 40px;
  height: 40px;
  border-radius: 10px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.1rem;
}

.service-icon-wrap.red { background: #fee2e2; }
.service-icon-wrap.blue { background: #dbeafe; }
.service-icon-wrap.green { background: #dcfce7; }

.service-name {
  font-size: 1rem;
  font-weight: 600;
  color: #111827;
}

.service-stat {
  display: flex;
  align-items: baseline;
  gap: 6px;
  margin-bottom: 8px;
}

.service-num {
  font-size: 2rem;
  font-weight: 800;
  color: #111827;
}

.service-unit {
  font-size: 0.9rem;
  color: #9ca3af;
}

.service-status {
  font-size: 0.85rem;
  font-weight: 500;
  margin: 0;
}

.service-status.green { color: #16a34a; }
.service-status.orange { color: #d97706; }
.service-status.red { color: #dc2626; }

/* About bar */
.about-bar {
  background: white;
  border-radius: 12px;
  padding: 20px 24px;
  display: flex;
  align-items: center;
  gap: 16px;
  margin-bottom: 24px;
  box-shadow: 0 2px 8px rgba(0,0,0,0.05);
}

.about-icon-wrap {
  width: 48px;
  height: 48px;
  background: #f3f4f6;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.3rem;
}

.about-title {
  font-weight: 700;
  color: #111827;
  font-size: 1rem;
  display: block;
  margin-bottom: 6px;
}

.about-stats {
  display: flex;
  gap: 32px;
  font-size: 0.9rem;
  color: #6b7280;
}

.about-stats strong {
  color: #111827;
  margin-left: 4px;
}

/* Source */
.source-note {
  font-size: 0.8rem;
  color: #9ca3af;
  text-align: center;
}

.not-found {
  text-align: center;
  padding: 48px;
  color: #6b7280;
}

@media (max-width: 768px) {
  .score-cards,
  .service-cards {
    grid-template-columns: 1fr;
  }
  .navbar { padding: 12px 16px; }
  .compare-btn { 
    font-size: 0.8rem;
    padding: 8px 12px; }
}
</style>