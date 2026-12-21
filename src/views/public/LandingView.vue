<script setup>
import { useI18n } from 'vue-i18n'
import { useRouter } from 'vue-router'
</script>

<template>
  <section id="center" class="relative min-h-screen bg-cream overflow-hidden">
    <div class="absolute inset-0">
      <!-- Decorative background elements -->
      <div class="absolute top-1/4 left-1/4 w-96 h-96 bg-beige rounded-full opacity-20 blur-sm"></div>
      <div class="absolute bottom-1/4 right-1/4 w-80 h-80 bg-gentle-pink rounded-full opacity-10 blur-sm"></div>
    </div>

    <div class="relative flex flex-col items-center justify-center px-4 py-12">
      <div class="text-center w-full max-w-3xl">
        <h1 class="text-5xl md:text-6xl font-bold text-text-color mb-4 leading-tight">
          {{ $t('navigation.home') }}
        </h1>
        <p class="text-lg md:text-xl text-text-color/6 mb-8 max-w-2xl mx-auto">
          {{ $t('navigation.home') }} - {{ $t('navigation.home') }} platform for creating beautiful personalized digital gifts.
        </p>
      </div>

      <div class="grid grid-cols-1 gap-4 md:grid-cols-2 w-full max-w-2xl">
        <div>
          <h3 class="text-xl font-medium text-text-color mb-2">{{ $t('buttons.createGift') }}</h3>
          <p class="text-base text-text-color/6">
            Create personalized gifts for birthdays, weddings, holidays, and special moments.
          </p>
        </div>
        <div>
          <h3 class="text-xl font-medium text-text-color mb-2">{{ $t('navigation.login') }}</h3>
          <p class="text-base text-text-color/6">
            Sign in to create and manage your gifts, or continue as a guest.
          </p>
        </div>
      </div>

      <div class="mt-12 flex flex-col sm:flex-row gap-4">
        <button 
          id="getStartedBtn"
          class="px-6 py-3 text-lg font-medium text-beige bg-pink-accent rounded hover:bg-e85a5a transition focus:outline-none focus:ring-2 focus:ring-beige"
        >
          {{ $t('buttons.createGift') }}
        </button>
        
        <div class="hidden sm:block">
          <select v-model="$i18n.locale" class="px-3 py-1 text-sm rounded border bg-white">
            <option value="en">English</option>
            <option value="km">ភាសាខ្មែរ</option>
            <option value="zh">中文</option>
            <option value="fr">Français</option>
          </select>
        </div>
      </div>
    </div>
  </section>
</template>