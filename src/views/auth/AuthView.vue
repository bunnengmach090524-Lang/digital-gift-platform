<script setup>
import { useI18n } from 'vue-i18n'
import { useRouter } from 'vue-router'
import { useUserStore } from '@/stores/user'

const router = useRouter()
const i18n = useI18n()
const userStore = useUserStore()

const loginType = ref('google')

const switchType = (type) => {
  loginType.value = type
}

const handleSignIn = async () => {
  if (loginType.value === 'google') {
    try {
      await userStore.login({ provider: 'google' })
      router.push('/dashboard')
    } catch (err) {
      console.error('Google sign in error:', err)
    }
  } else if (loginType.value === 'phone') {
    // Phone OTP flow - initiate
    const phone = prompt(i18n.t('auth.phoneNumber'))
    if (phone) {
      // TODO: Send OTP via SMS provider
      alert(i18n.t('auth.sendOTP') + ' to ' + phone + ' (SMS provider needed)')
    }
  }
}
</script>

<template>
  <div class="min-h-screen bg-cream flex items-center justify-center p-4">
    <div class="bg-white rounded-xl shadow p-8 max-w-md w-full">
      <h2 class="text-2xl font-bold text-text-color mb-6 text-center">{{ $t('auth.signIn') }}</h2>
      
      <div class="mb-4">
        <label class="block text-sm font-medium text-text-color mb-2">{{ $t('auth.googleSignIn') }}</label>
        <button 
          @click="switchType('google')"
          class="w-full px-4 py-2 text-sm font-medium text-beige bg-beige rounded hover:bg-cream transition"
        >
          {{ $t('auth.googleSignIn') }}
        </button>
      </div>
      
      <div class="mb-4">
        <label class="block text-sm font-medium text-text-color mb-2">{{ $t('auth.phoneSignIn') }}</label>
        <button 
          @click="switchType('phone')"
          class="w-full px-4 py-2 text-sm font-medium text-beige bg-beige rounded hover:bg-cream transition"
        >
          {{ $t('auth.phoneSignIn') }}
        </button>
        <p class="text-xs text-text-color/6 mt-1">{{ $t('auth.otpDescription') }}</p>
      </div>
      
      <div class="mb-6">
        <label class="block text-sm font-medium text-text-color mb-2">{{ $t('auth.phoneNumber') }}</label>
        <input 
          type="tel"
          v-if="loginType === 'phone'"
          placeholder="+1 555 123 4567"
          class="w-full px-3 py-2 text-sm rounded border focus:outline-none focus:ring-2 focus:ring-pink-accent"
        />
      </div>
      
      <button 
        @click="handleSignIn"
        class="w-full px-4 py-3 text-sm font-medium text-white bg-pink-accent rounded hover:bg-e85a5a transition focus:outline-none focus:ring-2 focus:ring-beige"
      >
        {{ $t('auth.signIn') }}
      </button>
      
      <p class="text-center text-xs text-text-color/6 mt-4">
        {{ $t('auth.signUp') }} {{ $t('navigation.createGift') }}?
      </p>
    </div>
  </div>
</template>

<script>
export default {
  setup() {
    const loginType = ref('google')
    return { loginType, switchType, handleSignIn }
  }
}
</script>