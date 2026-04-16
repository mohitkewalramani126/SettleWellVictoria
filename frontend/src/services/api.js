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
};

export default api;
