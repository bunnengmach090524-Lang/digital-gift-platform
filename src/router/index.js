import { createRouter, createWebHistory } from 'vue-router'
import LandingView from '@/views/public/LandingView.vue'
import AuthView from '@/views/auth/AuthView.vue'
import AuthCallbackView from '@/views/auth/AuthCallbackView.vue'
import CreatorView from '@/views/creator/CreatorView.vue'
import DashboardView from '@/views/creator/DashboardView.vue'
import SharedGiftView from '@/views/public/SharedGiftView.vue'
import { useUserStore } from '@/stores/user'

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
    path: '/auth/callback',
    name: 'auth-callback',
    component: AuthCallbackView,
    meta: { requiresAuth: false }
  },
  {
    path: '/creator',
    name: 'creator',
    component: CreatorView,
    meta: { requiresAuth: true }
  },
  {
    path: '/creator/:id',
    name: 'creator-edit',
    component: CreatorView,
    meta: { requiresAuth: true }
  },
  {
    path: '/dashboard',
    name: 'dashboard',
    component: DashboardView,
    meta: { requiresAuth: true }
  },
  {
    path: '/g/:slug',
    name: 'shared-gift',
    component: SharedGiftView,
    meta: { requiresAuth: false }
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

router.beforeEach(async (to) => {
  const userStore = useUserStore()
  if (!userStore.ready) {
    await userStore.init()
  }
  if (to.meta.requiresAuth && !userStore.isLoggedIn) {
    return { name: 'login', query: { redirect: to.fullPath } }
  }
  if (to.name === 'login' && userStore.isLoggedIn) {
    return { name: 'dashboard' }
  }
  return true
})

export default router
