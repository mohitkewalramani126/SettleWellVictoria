<template>
  <main class="dashboard">
    <div v-if="area">
      <button class="back-btn" @click="router.push('/')">← Back to Search</button>

      <div class="area-header">
        <h1>{{ area.sa2_name }}</h1>
        <p class="lga-name">{{ area.lga_name }}, Victoria</p>
      </div>

      <div class="summary-panel">
        <h2>Area Summary</h2>
        <p>{{ area.summary }}</p>
        <div class="summary-highlights">
          <div class="highlight green">
            <span class="label">Strongest</span>
            <span>{{ area.strongest[0] }}</span>
            <span>{{ area.strongest[1] }}</span>
          </div>
          <div class="highlight red">
            <span class="label">Needs Attention</span>
            <span>{{ area.weakest[0] }}</span>
            <span>{{ area.weakest[1] }}</span>
          </div>
        </div>
      </div>

      <section class="indicators">
        <h2>Key Indicators</h2>
        <div class="cards-grid">

         
          <div class="card">
            <h3>Population</h3>
            <div class="stat">{{ area.population_total.toLocaleString() }}</div>
            <p class="stat-label">Total residents</p>
            <div class="stat">{{ area.population_65_plus.toLocaleString() }} <span class="pct">({{ area.population_65_pct }}%)</span></div>
            <p class="stat-label">Aged 65 and over</p>
            <div class="stat">{{ area.population_80_plus.toLocaleString() }}</div>
            <p class="stat-label">Aged 80 and over</p>
          </div>

         
          <div class="card">
            <h3>Socio-Economic Score</h3>
            <div class="stat">{{ area.seifa_irsd }}</div>
            <p class="stat-label">SEIFA disadvantage score</p>
            <span :class="['badge', seifaBadge(area.seifa_irsd)]">
              {{ seifaLabel(area.seifa_irsd) }}
            </span>
            <p class="explanation">{{ seifaExplain(area.seifa_irsd) }}</p>
          </div>

        
          <div class="card">
            <h3>Top Health Conditions</h3>
            <p class="explanation">Most common long-term conditions among residents</p>
            <ol class="conditions-list">
              <li v-for="c in area.top_conditions" :key="c.name">
                <span class="condition-name">{{ c.name }}</span>
                <span class="condition-count">{{ c.count.toLocaleString() }} people</span>
              </li>
            </ol>
          </div>

         
          <div class="card">
            <h3>Health Services Nearby</h3>
            <p class="explanation">Number of services within this area</p>
            <div class="services-list">
              <div class="service-row">
                <span>GP clinics</span>
                <span :class="['badge', area.gp_count >= 5 ? 'green' : area.gp_count >= 2 ? 'amber' : 'red']">{{ area.gp_count }}</span>
              </div>
              <div class="service-row">
                <span>Hospitals</span>
                <span :class="['badge', area.hospital_count >= 1 ? 'green' : 'red']">{{ area.hospital_count }}</span>
              </div>
              <div class="service-row">
                <span>Pharmacies</span>
                <span :class="['badge', area.pharmacy_count >= 3 ? 'green' : area.pharmacy_count >= 1 ? 'amber' : 'red']">{{ area.pharmacy_count }}</span>
              </div>
              <div class="service-row">
                <span>Aged care facilities</span>
                <span :class="['badge', area.aged_care_count >= 2 ? 'green' : area.aged_care_count >= 1 ? 'amber' : 'red']">{{ area.aged_care_count }}</span>
              </div>
            </div>
          </div>

         
          <div class="card">
            <h3>Aged Care Capacity</h3>
            <div class="stat">{{ area.aged_care_places_per_1000 }}</div>
            <p class="stat-label">Places per 1,000 residents aged 65+</p>
            <span :class="['badge', area.aged_care_places_per_1000 >= 60 ? 'green' : area.aged_care_places_per_1000 >= 40 ? 'amber' : 'red']">
              {{ area.aged_care_places_per_1000 >= 60 ? 'Good capacity' : area.aged_care_places_per_1000 >= 40 ? 'Limited capacity' : 'Low capacity' }}
            </span>
          </div>

      
          <div class="card">
            <h3>Community Connectedness</h3>
            <p class="explanation">How socially connected this area is for new residents</p>
            <div class="service-row">
              <span>Volunteering rate</span>
              <span :class="['badge', area.volunteering_rate >= 0.2 ? 'green' : area.volunteering_rate >= 0.12 ? 'amber' : 'red']">
                {{ (area.volunteering_rate * 100).toFixed(0) }}%
              </span>
            </div>
            <div class="service-row">
              <span>Live alone</span>
              <span :class="['badge', area.lone_person_pct <= 0.2 ? 'green' : area.lone_person_pct <= 0.3 ? 'amber' : 'red']">
                {{ (area.lone_person_pct * 100).toFixed(0) }}%
              </span>
            </div>
            <p class="explanation" style="margin-top: 8px;">
              A higher volunteering rate and lower proportion of people living alone suggest a more connected community.
            </p>
          </div>

        </div>
      </section>

     
      <p class="source-note">Source: ABS Census 2021, AIHW 2024, GEN Aged Care Data</p>
    </div>

    <p v-else>Area not found.</p>
  </main>
</template>

<script setup>
import { computed } from 'vue';
import { useRoute, useRouter } from 'vue-router';

const route = useRoute();
const router = useRouter();

const mockData = {
  '206041122': {
    sa2_name: 'Ballarat',
    lga_name: 'Ballarat City',
    summary: 'Ballarat has strong health service access and good community connectedness. Aged care capacity is limited and may be a consideration for future planning.',
    strongest: ['Health services', 'Community volunteering'],
    weakest: ['Aged care capacity', 'Specialist access'],
    population_total: 21400,
    population_65_plus: 4200,
    population_65_pct: 19.6,
    population_80_plus: 1100,
    seifa_irsd: 970,
    top_conditions: [
      { name: 'Arthritis', count: 3200 },
      { name: 'Mental health conditions', count: 2800 },
      { name: 'Diabetes', count: 1900 },
    ],
    gp_count: 8,
    hospital_count: 2,
    pharmacy_count: 6,
    aged_care_count: 3,
    aged_care_places_per_1000: 52,
    volunteering_rate: 0.22,
    lone_person_pct: 0.24,
  },
  '206041123': {
    sa2_name: 'Bendigo',
    lga_name: 'Greater Bendigo',
    summary: 'Bendigo has reasonable health services but a higher proportion of residents living alone, suggesting moderate isolation risk for incoming retirees.',
    strongest: ['Hospital access', 'Housing affordability'],
    weakest: ['Community connectedness', 'Aged care places'],
    population_total: 18900,
    population_65_plus: 3800,
    population_65_pct: 20.1,
    population_80_plus: 980,
    seifa_irsd: 945,
    top_conditions: [
      { name: 'Arthritis', count: 2900 },
      { name: 'Diabetes', count: 2100 },
      { name: 'Heart disease', count: 1600 },
    ],
    gp_count: 6,
    hospital_count: 1,
    pharmacy_count: 4,
    aged_care_count: 2,
    aged_care_places_per_1000: 38,
    volunteering_rate: 0.14,
    lone_person_pct: 0.31,
  },
};

const area = computed(() => mockData[route.params.sa2_code] || null);

function seifaLabel(score) {
  if (score >= 1000) return 'Above average';
  if (score >= 950) return 'Near average';
  return 'Below average';
}

function seifaBadge(score) {
  if (score >= 1000) return 'green';
  if (score >= 950) return 'amber';
  return 'red';
}

function seifaExplain(score) {
  if (score >= 1000) return 'This area is less disadvantaged than most Victorian areas.';
  if (score >= 950) return 'This area has average levels of disadvantage for Victoria.';
  return 'This area is more disadvantaged than most Victorian areas. Residents may face more barriers to accessing services.';
}
</script>

<style scoped>
.dashboard {
  max-width: 900px;
  margin: 0 auto;
  padding: 24px 16px;
  font-size: 16px;
}

.back-btn {
  background: none;
  border: none;
  color: #2563eb;
  font-size: 16px;
  cursor: pointer;
  padding: 0;
  margin-bottom: 16px;
}

.area-header {
  margin-bottom: 24px;
}

.area-header h1 {
  font-size: 2rem;
  margin: 0;
}

.lga-name {
  color: #6b7280;
  margin: 4px 0 0;
}

.summary-panel {
  background: #f0f9ff;
  border-left: 4px solid #2563eb;
  padding: 16px 20px;
  border-radius: 8px;
  margin-bottom: 32px;
}

.summary-panel h2 {
  margin: 0 0 8px;
  font-size: 1.1rem;
}

.summary-highlights {
  display: flex;
  gap: 16px;
  margin-top: 12px;
}

.highlight {
  flex: 1;
  padding: 12px;
  border-radius: 8px;
  display: flex;
  flex-direction: column;
  gap: 4px;
  font-size: 0.9rem;
}

.highlight.green { background: #dcfce7; }
.highlight.red { background: #fee2e2; }

.highlight .label {
  font-weight: 700;
  font-size: 0.8rem;
  text-transform: uppercase;
}

.cards-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 16px;
  margin-top: 16px;
}

.card {
  background: white;
  border: 1px solid #e5e7eb;
  border-radius: 12px;
  padding: 20px;
  box-shadow: 0 1px 3px rgba(0,0,0,0.06);
}

.card h3 {
  margin: 0 0 12px;
  font-size: 1rem;
  color: #111827;
}

.stat {
  font-size: 1.8rem;
  font-weight: 700;
  color: #111827;
  line-height: 1.2;
}

.pct {
  font-size: 1rem;
  color: #6b7280;
}

.stat-label {
  font-size: 0.85rem;
  color: #6b7280;
  margin: 2px 0 12px;
}

.explanation {
  font-size: 0.85rem;
  color: #6b7280;
  margin: 8px 0;
}

/* badge */
.badge {
  display: inline-block;
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 0.8rem;
  font-weight: 600;
  margin-top: 6px;
}

.badge.green { background: #dcfce7; color: #166534; }
.badge.amber { background: #fef9c3; color: #854d0e; }
.badge.red   { background: #fee2e2; color: #991b1b; }

.services-list { margin-top: 8px; }

.service-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 6px 0;
  border-bottom: 1px solid #f3f4f6;
  font-size: 0.9rem;
}

.conditions-list {
  margin: 8px 0 0;
  padding-left: 20px;
}

.conditions-list li {
  display: flex;
  justify-content: space-between;
  padding: 4px 0;
  font-size: 0.9rem;
}

.condition-count {
  color: #6b7280;
  font-size: 0.85rem;
}

.source-note {
  margin-top: 32px;
  font-size: 0.8rem;
  color: #9ca3af;
}
</style>