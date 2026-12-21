import { createApp } from 'vue'
import App from './App.vue'
import router from './router'
import { createI18n } from 'vue-i18n'
import { useUserStore } from './stores/user'

import './style.css'

// Load locale messages
import en from './locales/en.json'
import km from './locales/km.json'
import zh from './locales/zh.json'
import fr from './locales/fr.json'

const messages = {
  en,
  km,
  zh,
  fr
}

const i18n = createI18n({
  locale: 'en', // set locale
  fallbackLocale: 'en',
  messages
})

const app = createApp(App)

app.use(router)
app.use(i18n)

const userStore = useUserStore()
if (userStore.isLoggedIn) {
  // Session persistence - check token etc.
}

app.mount('#app')