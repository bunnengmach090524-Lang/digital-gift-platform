import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useUserStore = defineStore('user', () => {
  const isLoggedIn = ref(false)
  const userProfile = ref(null)
  const selectedGift = ref(null)
  const selectedLanguage = ref('en')

  const login = (profile) => {
    isLoggedIn.value = true
    userProfile.value = profile
  }

  const logout = () => {
    isLoggedIn.value = false
    userProfile.value = null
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

  return { isLoggedIn, userProfile, selectedGift, selectedLanguage, login, logout, setSelectedGift, setLanguage, getSelectedLanguage }
})