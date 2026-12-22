import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'
import { createI18n } from 'vue-i18n'
import { useUserStore } from './stores/user'

import './style.css'

import en from './locales/en.json'
import km from './locales/km.json'
import zh from './locales/zh.json'
import fr from './locales/fr.json'

const messages = { en, km, zh, fr }

const savedLocale =
  typeof window !== 'undefined' ? window.localStorage.getItem('gm_locale') : null
const supportedLocales = ['en', 'km', 'zh', 'fr']
const initialLocale = supportedLocales.includes(savedLocale) ? savedLocale : 'en'

const i18n = createI18n({
  legacy: false,
  globalInjection: true,
  locale: initialLocale,
  fallbackLocale: 'en',
  messages,
})

const app = createApp(App)
const pinia = createPinia()

app.use(pinia)
app.use(router)
app.use(i18n)

const userStore = useUserStore(pinia)
userStore.init().finally(() => {
  app.mount('#app')
})
