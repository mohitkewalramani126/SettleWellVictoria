import { createRouter, createWebHistory } from 'vue-router';
import HomeView from '../views/HomeView.vue';

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      name: 'home',
      component: HomeView,
    },
    {
      path: '/area/:sa2_code',
      name: 'area',
      component: () => import('../views/AreaDashboardView.vue'),
    },
    // Iteration 2 scaffolds. Each view is a placeholder until the
    // owning epic is built out.
    {
      path: '/isolation/:sa2_code?',
      name: 'isolation',
      component: () => import('../views/IsolationDashboardView.vue'),
    },
    {
      path: '/affordability',
      name: 'affordability',
      component: () => import('../views/AffordabilityCalculatorView.vue'),
    },
    {
      path: '/health-gap/:sa2_code?',
      name: 'health-gap',
      component: () => import('../views/HealthGapView.vue'),
    },
    {
      path: '/map',
      name: 'map',
      component: () => import('../views/MapView.vue'),
    },
    {
      path: '/care-navigator',
      name: 'care-navigator',
      component: () => import('../views/CareNavigatorView.vue'),
    },
    // Iteration 3 routes.
    {
      path: '/compare',
      name: 'compare',
      component: () => import('../views/ComparisonView.vue'),
    },
    {
      path: '/renter-support',
      name: 'renter-support',
      component: () => import('../views/RenterSupportView.vue'),
    },
    {
      path: '/glossary',
      name: 'glossary',
      component: () => import('../views/GlossaryView.vue'),
    },
    {
      path: '/:pathMatch(.*)*',
      name: 'not-found',
      component: () => import('../views/NotFoundView.vue'),
    },
  ],
});

export default router;
