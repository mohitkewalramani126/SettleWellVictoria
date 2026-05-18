import axios from 'axios';

const client = axios.create({
  baseURL: import.meta.env.VITE_API_URL || '/api',
  timeout: 10000,
});

client.interceptors.response.use(
  (response) => response.data,
  (error) => {
    const message = error.response?.data?.error || 'Request failed';
    return Promise.reject(new Error(message));
  }
);

const api = {
  getArea: (sa2Code) => client.get(`/area/${sa2Code}`),
  searchAreas: (query) => client.get('/search', { params: { q: query } }),

  // Epic 2.1 - Isolation Risk Dashboard
  getIsolation: (sa2Code) => client.get(`/isolation/${sa2Code}`),
  compareIsolation: (codes) =>
    client.get('/isolation/compare', { params: { codes: codes.join(',') } }),

  // Epic 2.2 - Affordability Calculator
  calculateAffordability: (payload) => client.post('/affordability/calculate', payload),
  listAffordableAreas: (params) => client.get('/affordability/areas', { params }),

  // Epic 2.3 - Health Service Gap Finder
  getHealthGap: (sa2Code) => client.get(`/health-gap/${sa2Code}`),
  filterHealthGap: (params) => client.get('/health-gap/filter', { params }),

  // Epic 2.4 - Interactive Map
  getLgaBoundaries: () => client.get('/map/lga-boundaries'),
  getSa2Boundaries: () => client.get('/map/sa2-boundaries'),
  getMapLayer: (layer) => client.get(`/map/layer/${layer}`),
  getMapFacilities: (params) => client.get('/map/facilities', { params }),

  // Epic 2.5 - Care Navigator
  getCareQuestions: () => client.get('/care-navigator/questions'),
  matchCareServices: (payload) => client.post('/care-navigator/match', payload),
  getCarerSupport: () => client.get('/care-navigator/carer-support'),

  // Epic 3.1 - Comparison tool
  getComparison: (codes) =>
    client.get('/comparison', { params: { codes: codes.join(',') } }),

  // Epic 3.2 - Safety
  getSafety: (sa2Code) => client.get(`/safety/${sa2Code}`),

  // Epic 3.3 - Older Renter Support Finder
  postRenterEligibility: (payload) =>
    client.post('/renter-support/eligibility', payload),
  listRenterPrograms: (params = {}) =>
    client.get('/renter-support/programs', { params }),
};

export default api;
