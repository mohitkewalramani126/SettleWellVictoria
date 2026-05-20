import { createRouter, createWebHistory } from 'vue-router';
import HomeView from '../views/HomeView.vue';

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  // Reset scroll on every navigation. Without this Vue Router keeps
  // the previous page's scroll position, so a user reading the footer
  // and then switching feature would land at the footer of the new
  // page. Browser back/forward still restores the saved position
  // (savedPosition is non-null for popstate navigations).
  // Hash links are honoured so /glossary#term-sa2 still works.
  scrollBehavior(to, from, savedPosition) {
    if (savedPosition) return savedPosition;
    if (to.hash)       return { el: to.hash, top: 96, behavior: 'smooth' };
    // Same route, only query params changed (e.g. map layer switch) - stay put.
    if (from && to.name === from.name && to.path === from.path) return false;
    return { top: 0, left: 0 };
  },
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
