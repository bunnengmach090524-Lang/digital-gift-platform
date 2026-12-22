import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

export const useUserStore = defineStore('user', () => {
  const user = ref(null)
  const ready = ref(false)
  const selectedGift = ref(null)
  const selectedLanguage = ref('en')

  const isLoggedIn = computed(() => !!user.value)
  const userProfile = computed(() => user.value)
  const userId = computed(() => user.value?.id ?? null)

  let authListener = null

  async function init() {
    if (ready.value) return
    const { data, error } = await supabase.auth.getSession()
    if (error) {
      console.error('Error getting session:', error.message)
    }
    user.value = data?.session?.user ?? null
    ready.value = true

    if (!authListener) {
      const { data: listener } = supabase.auth.onAuthStateChange((_event, session) => {
        user.value = session?.user ?? null
        ready.value = true
      })
      authListener = listener?.subscription ?? null
    }
  }

  async function login({ provider } = {}) {
    if (provider === 'google') {
      const { error } = await supabase.auth.signInWithOAuth({
        provider: 'google',
        options: { redirectTo: `${window.location.origin}/dashboard` },
      })
      if (error) throw error
      return { redirected: true }
    }
    throw new Error('Unsupported sign-in method')
  }

  async function logout() {
    const { error } = await supabase.auth.signOut()
    if (error) throw error
    user.value = null
    selectedGift.value = null
  }

  const setSelectedGift = (gift) => {
    selectedGift.value = gift
  }

  const setLanguage = (lang) => {
    selectedLanguage.value = lang
  }

  const getSelectedLanguage = () => {
    return selectedLanguage.value
  }

  return {
    user,
    userId,
    isLoggedIn,
    userProfile,
    ready,
    selectedGift,
    selectedLanguage,
    init,
    login,
    logout,
    setSelectedGift,
    setLanguage,
    getSelectedLanguage,
  }
})
