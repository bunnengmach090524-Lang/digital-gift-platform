<script setup>
import { onMounted } from 'vue'
import { useUserStore } from './stores/user'
import { useI18n } from 'vue-i18n'

const userStore = useUserStore()
const { locale } = useI18n()

onMounted(() => {
  // Check session persistence, token refresh, etc.
  // The user store is initialized from Supabase auth state
})
</script>

<template>
  <div class="min-h-screen bg-cream text-text-color">
    <nav class="bg-beige border-b border-gray-200">
      <div class="max-w-7xl mx-auto px-4">
        <div class="flex items-center justify-between h-16">
          <h1 class="text-2xl font-bold text-text-color">Every Memory</h1>
          
          <div class="flex items-center gap-4">
            <button @click="$router.push('/')" class="px-4 py-2 text-sm font-medium text-beige bg-pink-accent rounded hover:bg-e85a5a transition">
              {{ $t('navigation.home') }}
            </button>
            
            <button v-if="userStore.isLoggedIn" @click="$router.push('/dashboard')" class="px-4 py-2 text-sm font-medium text-beige bg-beige rounded hover:bg-cream transition">
              {{ $t('navigation.dashboard') }}
            </button>
            
            <button v-if="!userStore.isLoggedIn" @click="$router.push('/login')" class="px-4 py-2 text-sm font-medium text-beige bg-beige rounded hover:bg-cream transition">
              {{ $t('navigation.login') }}
            </button>
            
            <button v-if="userStore.isLoggedIn" @click="userStore.logout" class="px-4 py-2 text-sm font-medium text-beige bg-beige rounded hover:bg-cream transition">
              {{ $t('navigation.logout') }}
            </button>
            
            <select v-model="locale.locale" @change="$i18n.locale = $event.target.value" class="px-3 py-1 text-sm rounded border bg-white">
              <option value="en">{{ $t('navigation.home') }}</option>
              <option value="km">ភាសាខ្មែរ</option>
              <option value="zh">中文</option>
              <option value="fr">Français</option>
            </select>
          </div>
        </div>
      </div>
    </nav>

    <main class="max-w-7xl mx-auto px-4 py-8">
      <router-view />
    </main>
  </div>
</template>