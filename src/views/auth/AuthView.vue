<script setup>
import { ref } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRoute, useRouter } from 'vue-router'
import { useUserStore } from '@/stores/user'

const { t } = useI18n()
const router = useRouter()
const route = useRoute()
const userStore = useUserStore()

const mode = ref('google') // 'google' | 'phone'
const phone = ref('')
const loading = ref(false)
const error = ref('')
const notice = ref('')

async function handleGoogle() {
  loading.value = true
  error.value = ''
  notice.value = ''
  try {
    const result = await userStore.login({ provider: 'google' })
    if (!result?.redirected) {
      router.push(route.query.redirect || '/dashboard')
    }
    // OAuth redirects the browser; keep loading state until navigation.
  } catch (err) {
    console.error('Google sign in error:', err)
    error.value = t('auth.error')
    loading.value = false
  }
}

async function handlePhone() {
  error.value = ''
  notice.value = ''
  if (!phone.value.trim()) {
    error.value = t('auth.phoneRequired')
    return
  }
  loading.value = true
  try {
    // Phone OTP requires an SMS provider configuration; keep existing placeholder behavior.
    notice.value = t('auth.otpHint')
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="auth-page">
    <div class="container-shell auth-shell">
      <div class="auth-card surface-card">
        <p class="section-label auth-eyebrow">{{ t('brand.name') }}</p>
        <h1 class="auth-title">{{ t('auth.title') }}</h1>
        <p class="auth-subtitle">{{ t('auth.subtitle') }}</p>

        <div class="auth-methods" role="radiogroup" :aria-label="t('auth.signIn')">
          <button
            type="button"
            class="method-btn"
            :class="{ active: mode === 'google' }"
            :aria-pressed="mode === 'google'"
            @click="mode = 'google'"
          >
            <span class="method-icon" aria-hidden="true">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none">
                <path d="M21.8 12.2c0-.7-.1-1.4-.2-2H12v3.8h5.5c-.2 1.3-1 2.4-2.1 3.1v2.6h3.4c2-1.8 3-4.5 3-7.5Z" fill="#4285F4"/>
                <path d="M12 22c2.7 0 5-.9 6.6-2.4l-3.4-2.6c-.9.6-2.1 1-3.2 1-2.5 0-4.6-1.7-5.4-4H3.1v2.7C4.8 20 8.1 22 12 22Z" fill="#34A853"/>
                <path d="M6.6 14c-.2-.6-.3-1.3-.3-2s.1-1.4.3-2V7.3H3.1A10 10 0 0 0 2 12c0 1.6.4 3.1 1.1 4.7L6.6 14Z" fill="#FBBC05"/>
                <path d="M12 6c1.5 0 2.8.5 3.9 1.5l2.9-2.9C17 2.9 14.7 2 12 2 8.1 2 4.8 4 3.1 7.3L6.6 10c.8-2.3 2.9-4 5.4-4Z" fill="#EA4335"/>
              </svg>
            </span>
            <span>{{ t('auth.google') }}</span>
          </button>

          <button
            type="button"
            class="method-btn"
            :class="{ active: mode === 'phone' }"
            :aria-pressed="mode === 'phone'"
            @click="mode = 'phone'"
          >
            <span class="method-icon" aria-hidden="true">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none">
                <path d="M8 3H16C17.1046 3 18 3.89543 18 5V19C18 20.1046 17.1046 21 16 21H8C6.89543 21 6 20.1046 6 19V5C6 3.89543 6.89543 3 8 3Z" stroke="currentColor" stroke-width="1.6"/>
                <path d="M10 17H14" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>
              </svg>
            </span>
            <span>{{ t('auth.phone') }}</span>
          </button>
        </div>

        <div class="auth-divider" aria-hidden="true">
          <span class="auth-divider-line"></span>
          <span class="auth-divider-text">{{ t('auth.divider') }}</span>
          <span class="auth-divider-line"></span>
        </div>

        <form v-if="mode === 'phone'" class="auth-form" @submit.prevent="handlePhone" novalidate>
          <label class="field-label" for="phone">{{ t('auth.phoneLabel') }}</label>
          <input
            id="phone"
            v-model="phone"
            class="input-field"
            type="tel"
            name="phone"
            autocomplete="tel"
            inputmode="tel"
            :placeholder="t('auth.phonePlaceholder')"
            :aria-invalid="error && !phone.trim() ? 'true' : 'false'"
            :aria-describedby="error && !phone.trim() ? 'phone-error' : 'phone-hint'"
          />
          <p id="phone-hint" class="field-hint">{{ t('auth.otpHint') }}</p>
          <p v-if="error" id="phone-error" class="field-error" role="alert">{{ error }}</p>
          <p v-if="notice" class="auth-notice" role="status">{{ notice }}</p>

          <button type="submit" class="btn-primary auth-submit" :disabled="loading">
            {{ loading ? t('auth.sending') : t('auth.sendCode') }}
          </button>
        </form>

        <div v-else class="auth-form">
          <p class="auth-google-note">{{ t('auth.note') }}</p>
          <p v-if="error" class="field-error" role="alert">{{ error }}</p>
          <button type="button" class="btn-primary auth-submit" :disabled="loading" @click="handleGoogle">
            {{ loading ? t('auth.signingIn') : t('auth.signIn') }}
          </button>
        </div>

        <p class="auth-back">
          <RouterLink class="auth-back-link" to="/">{{ t('common.backHome') }}</RouterLink>
        </p>
      </div>
    </div>
  </div>
</template>

<style scoped>
.auth-page {
  padding: 2rem 0 3rem;
  min-height: calc(100svh - 72px);
  display: flex;
  align-items: flex-start;
  background:
    radial-gradient(ellipse 50% 40% at 50% 0%, rgba(248, 230, 238, 0.7) 0%, rgba(251, 249, 255, 0) 100%),
    var(--color-paper);
}
.auth-shell {
  display: flex;
  justify-content: center;
}
.auth-card {
  width: min(100%, 520px);
  padding: 1.75rem;
  margin-top: 1rem;
}
.auth-eyebrow {
  margin: 0 0 0.9rem;
}
.auth-title {
  margin: 0;
  font-size: clamp(1.8rem, 5vw, 2.4rem);
  line-height: 1.2;
  color: var(--color-ink);
}
.auth-subtitle {
  margin: 0.75rem 0 0;
  font-size: 1rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
}

.auth-methods {
  display: grid;
  grid-template-columns: 1fr;
  gap: 0.75rem;
  margin-top: 1.5rem;
}
.method-btn {
  display: inline-flex;
  align-items: center;
  gap: 0.85rem;
  width: 100%;
  min-height: 52px;
  padding: 0.85rem 1rem;
  border-radius: 14px;
  border: 1px solid var(--color-border-strong);
  background: #fff;
  color: var(--color-ink);
  font-size: 0.96rem;
  font-weight: 600;
  text-align: left;
  transition: background-color 180ms ease, border-color 180ms ease, box-shadow 180ms ease;
}
.method-btn:hover {
  background: var(--color-paper-warm);
  border-color: #BBAEC7;
}
.method-btn.active {
  border-color: var(--color-berry);
  background: #FFF9FB;
  box-shadow: 0 0 0 4px rgba(200, 53, 107, 0.08);
}
.method-icon {
  width: 24px;
  height: 24px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: var(--color-ink-muted);
  flex-shrink: 0;
}
.method-btn.active .method-icon {
  color: var(--color-berry);
}

.auth-divider {
  display: flex;
  align-items: center;
  gap: 0.85rem;
  margin: 1.25rem 0;
}
.auth-divider-line {
  flex: 1;
  height: 1px;
  background: var(--color-border);
}
.auth-divider-text {
  font-size: 0.85rem;
  color: var(--color-ink-muted);
  font-weight: 500;
}

.auth-form {
  display: flex;
  flex-direction: column;
}
.auth-google-note {
  margin: 0 0 1rem;
  font-size: 0.95rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
}
.auth-submit {
  width: 100%;
  margin-top: 1.25rem;
}
.auth-submit:disabled {
  opacity: 0.72;
  cursor: not-allowed;
  transform: none;
  box-shadow: none;
}
.auth-notice {
  margin: 0.75rem 0 0;
  padding: 0.8rem 0.9rem;
  border-radius: 12px;
  background: #F4F8F6;
  border: 1px solid #D7E8E1;
  color: #2F5F52;
  font-size: 0.92rem;
  line-height: 1.65;
}

.auth-back {
  margin: 1.25rem 0 0;
  text-align: center;
}
.auth-back-link {
  font-size: 0.92rem;
  color: var(--color-ink-muted);
  text-decoration: underline;
  text-underline-offset: 3px;
}
.auth-back-link:hover {
  color: var(--color-berry);
}

@media (min-width: 640px) {
  .auth-card {
    padding: 2rem;
  }
  .auth-methods {
    grid-template-columns: 1fr 1fr;
  }
}
</style>
