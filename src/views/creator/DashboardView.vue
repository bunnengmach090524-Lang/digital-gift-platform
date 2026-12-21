<script setup>
import { useI18n } from 'vue-i18n'
import { useUserStore } from '@/stores/user'

const i18n = useI18n()
const userStore = useUserStore()
</script>

<template>
  <div class="bg-cream min-h-screen">
    <nav class="bg-beige border-b border-gray-200">
      <div class="max-w-7xl mx-auto px-4">
        <div class="flex items-center justify-between h-16">
          <h1 class="text-2xl font-bold text-text-color">Every Memory</h1>
          
          <div class="flex items-center gap-2">
            <select v-model="$i18n.locale" class="px-3 py-1 text-sm rounded border bg-white">
              <option value="en">English</option>
              <option value="km">ភាសាខ្មែរ</option>
              <option value="zh">中文</option>
              <option value="fr">Français</option>
            </select>
          </div>
        </div>
      </div>
    </nav>

    <main class="max-w-7xl mx-auto px-4 py-8">
      <div class="grid grid-cols-1 gap-4 md:grid-cols-3">
        <div class="bg-white rounded-xl shadow p-6">
          <h3 class="text-xl font-medium text-text-color mb-4">{{ $t('dashboard.newGift') }}</h3>
          <p class="text-text-color/6">
            {{ $t('buttons.createGift') }} to start creating a beautiful digital gift.
          </p>
          <button 
            class="mt-4 w-full px-6 py-2 text-sm font-medium text-beige bg-pink-accent rounded hover:bg-e85a5a transition"
          >
            {{ $t('buttons.createGift') }}
          </button>
        </div>
        
        <div v-if="!userStore.userProfile" class="bg-white rounded-xl shadow p-6 text-center text-text-color/6">
          {{ $t('dashboard.noGifts') }}
        </div>
      </div>
    </main>
  </div>
</template>

<script>
export default {
  setup() {
    const userStore = useUserStore()
    return { i18n }
  }
}
</script>