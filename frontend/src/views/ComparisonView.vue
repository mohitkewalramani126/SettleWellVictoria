<template>
  <main class="comparison-page">
    <h1>Compare Areas</h1>

    <!-- Loading / Error -->
    <div v-if="loading" class="status" aria-live="polite">Loading comparison…</div>
    <div v-else-if="error" class="status error" role="alert">{{ error }}</div>

    <!-- Empty state -->
    <div v-else-if="!data" class="status">
      <p>Add at least 2 areas to your shortlist to compare.</p>
      <router-link to="/">Search areas</router-link>
    </div>

    <!-- Comparison table -->
    <template v-else>
      <div class="table-scroll">
        <table class="comparison-table">
          <thead>
            <tr>
              <th scope="col" class="indicator-col">Indicator</th>
              <th
                v-for="area in data.areas"
                :key="area.sa2_code"
                scope="col"
                class="area-col"
              >
                <div class="area-heading">
                  <span class="area-name">{{ area.sa2_name }}</span>
                  <span class="lga-name">{{ area.lga_name }}</span>
                </div>
                <button
                  class="remove-area"
                  @click="removeAndRefresh(area.sa2_code)"
                  :aria-label="`Remove ${area.sa2_name} from comparison`"
                >✕</button>
              </th>
            </tr>
          </thead>
          <tbody>
            <ComparisonRow
              v-for="row in indicators"
              :key="row.key"
              :label="row.label"
              :indicator-key="row.key"
              :areas="data.areas"
              :winners="data.winners"
              :unit="row.unit"
            />
          </tbody>
        </table>
      </div>

      <!-- Cluster block (may be null until Mohit's migration lands) -->
      <div v-if="data.areas.some(a => a.cluster)" class="cluster-section">
        <h2>Area Clusters</h2>
        <p class="cluster-note">Experimental — areas grouped by similar health, isolation, and affordability profiles.</p>
        <div class="cluster-cards">
          <div v-for="area in data.areas" :key="area.sa2_code" class="cluster-card">
            <strong>{{ area.sa2_name }}</strong>
            <span v-if="area.cluster">{{ area.cluster.label }}</span>
            <span v-else class="muted">Cluster data unavailable</span>
          </div>
        </div>
      </div>

      <!-- Print -->
      <div class="actions">
        <button class="print-btn" @click="printComparison">Print / Save as PDF</button>
        <button class="clear-btn" @click="clearAndReset">Clear comparison</button>
      </div>
    </template>
  </main>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import api from '@/services/api'
import { useShortlist } from '@/composables/useShortlist'
import ComparisonRow from '@/components/ComparisonRow.vue'
import { printComparison } from '@/utils/comparisonPdf'


const route = useRoute()
const { codes, remove, clear } = useShortlist()

const data = ref(null)
const loading = ref(false)
const error = ref(null)

const indicators = [
  { key: 'ccs_score',             label: 'Community Connectedness Score', unit: '' },
  { key: 'isolation_risk',        label: 'Isolation Risk',                unit: '' },
  { key: 'median_rent_weekly',    label: 'Median Weekly Rent',            unit: '$' },
  { key: 'rental_stress_pct',     label: 'Rental Stress',                 unit: '%' },
  { key: 'health_services_score', label: 'Health Services Access',        unit: '' },
  { key: 'aged_care_beds',        label: 'Aged Care Beds per 1,000',      unit: '' },
  { key: 'transport_score',       label: 'Transport Access',              unit: '' },
  { key: 'seifa_score',           label: 'SEIFA Disadvantage Score',      unit: '' },
]

async function fetchComparison(codeList) {
  if (!codeList || codeList.length < 2) return
  loading.value = true
  error.value = null
  try {
    data.value = await api.compareAreas(codeList)
  } catch (err) {
    error.value = err.message
  } finally {
    loading.value = false
  }
}

function removeAndRefresh(code) {
  remove(code)
  if (codes.value.length >= 2) {
    fetchComparison(codes.value)
  } else {
    data.value = null
  }
}

function clearAndReset() {
  clear()
  data.value = null
}

onMounted(() => {
  // Accept codes from query param (?codes=A,B) or from shortlist store
  const queryCodes = route.query.codes?.split(',').filter(Boolean)
  const sourceCodes = queryCodes?.length >= 2 ? queryCodes : codes.value
  fetchComparison(sourceCodes)
})
</script>

<style scoped>
.comparison-page {
  max-width: 1100px;
  margin: 0 auto;
  padding: 32px 16px;
}
h1 {
  font-size: 1.8rem;
  margin-bottom: 24px;
  color: #111827;
}
.status {
  text-align: center;
  padding: 48px;
  color: #6b7280;
}
.status.error {
  color: #dc2626;
}
.table-scroll {
  overflow-x: auto;
  -webkit-overflow-scrolling: touch;
}
.comparison-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.95rem;
}
.indicator-col {
  width: 200px;
}
.area-col {
  min-width: 180px;
  text-align: center;
  padding: 16px 12px;
  border-bottom: 2px solid #2d6a4f;
}
.area-heading {
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.area-name {
  font-weight: 700;
  font-size: 1rem;
}
.lga-name {
  font-size: 0.8rem;
  color: #6b7280;
}
.remove-area {
  background: none;
  border: none;
  cursor: pointer;
  color: #9ca3af;
  font-size: 0.85rem;
  min-height: 44px;
  min-width: 44px;
  margin-top: 4px;
}
.remove-area:focus-visible {
  outline: 2px solid #2d6a4f;
}
.cluster-section {
  margin-top: 32px;
}
.cluster-note {
  font-size: 0.85rem;
  color: #6b7280;
  margin-bottom: 12px;
}
.cluster-cards {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}
.cluster-card {
  flex: 1;
  min-width: 160px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 12px;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.muted {
  color: #9ca3af;
  font-size: 0.85rem;
}
.actions {
  margin-top: 32px;
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
}
.print-btn {
  padding: 10px 20px;
  background: #2d6a4f;
  color: white;
  border: none;
  border-radius: 6px;
  cursor: pointer;
  min-height: 44px;
  font-size: 0.95rem;
}
.clear-btn {
  padding: 10px 20px;
  background: white;
  color: #6b7280;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  cursor: pointer;
  min-height: 44px;
  font-size: 0.95rem;
}

/* Mobile: stacked cards */
@media (max-width: 640px) {
  .comparison-table thead { display: none; }
  .comparison-table, .comparison-table tbody,
  .comparison-table tr, .comparison-table td {
    display: block;
    width: 100%;
  }
  .comparison-table tr {
    margin-bottom: 16px;
    border: 1px solid #e5e7eb;
    border-radius: 8px;
    overflow: hidden;
  }
  .comparison-table td::before {
    content: attr(data-label);
    font-weight: 600;
    display: block;
    margin-bottom: 4px;
    color: #374151;
  }
}

@media print {
  .actions { display: none; }
  .remove-area { display: none; }
  .comparison-page { padding: 0; }
}
</style>