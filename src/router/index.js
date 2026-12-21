import { createRouter, createWebHistory } from 'vue-router'
import LandingView from '@/views/public/LandingView.vue'
import AuthView from '@/views/auth/AuthView.vue'
import CreatorView from '@/views/creator/CreatorView.vue'
import DashboardView from '@/views/creator/DashboardView.vue'

const routes = [
  {
    path: '/',
    name: 'landing',
    component: LandingView,
    meta: { requiresAuth: false }
  },
  {
    path: '/login',
    name: 'login',
    component: AuthView,
    meta: { requiresAuth: false }
  },
  {
    path: '/creator',
    name: 'creator',
    component: CreatorView,
    meta: { requiresAuth: true }
  },
  {
    path: '/dashboard',
    name: 'dashboard',
    component: DashboardView,
    meta: { requiresAuth: true }
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

export default router