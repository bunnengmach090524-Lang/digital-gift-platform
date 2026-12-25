<script setup>
import { onMounted, ref } from 'vue'
import { useI18n } from 'vue-i18n'
import { supabase } from '@/lib/supabase'

const { t } = useI18n()

const checkingSession = ref(true)
const hasSession = ref(false)
const password = ref('')
const confirmPassword = ref('')
const loading = ref(false)
const error = ref('')
const notice = ref('')
const success = ref(false)

onMounted(async () => {
  // The Supabase client is configured with detectSessionInUrl, so
  // awaiting getSession() processes the recovery tokens in the URL
  // (hash tokens for the implicit flow, ?code= for the PKCE flow)
  // and establishes the recovery session.
  const { data } = await supabase.auth.getSession()
  hasSession.value = !!data.session
  checkingSession.value = false
})

async function handleSubmit() {
  error.value = ''
  notice.value = ''
  if (!password.value) {
    error.value = t('resetPassword.missingPassword')
    return
  }
  if (password.value.length < 6) {
    error.value = t('resetPassword.tooShort')
    return
  }
  if (password.value !== confirmPassword.value) {
    error.value = t('resetPassword.mismatch')
    return
  }
  loading.value = true
  const { error: updateError } = await supabase.auth.updateUser({
    password: password.value,
  })
  if (updateError) {
    error.value = updateError.message || t('resetPassword.updateError')
    loading.value = false
    return
  }
  success.value = true
  notice.value = t('resetPassword.successText')
}
</script>

<template>
  <div class="auth-page">
    <div class="container-shell auth-shell">
      <div class="auth-card surface-card">
        <p v-if="checkingSession" class="section-label auth-eyebrow">{{ t('common.loading') }}</p>
        <template v-else-if="!hasSession">
          <h1 class="auth-title">{{ t('resetPassword.invalidTitle') }}</h1>
          <p class="auth-subtitle">{{ t('resetPassword.invalidText') }}</p>
          <p class="auth-back">
            <RouterLink class="auth-back-link" to="/login">{{ t('nav.login') }}</RouterLink>
          </p>
        </template>
        <template v-else>
          <p class="section-label auth-eyebrow">{{ t('brand.name') }}</p>
          <h1 class="auth-title">{{ t('resetPassword.title') }}</h1>
          <p class="auth-subtitle">{{ t('resetPassword.subtitle') }}</p>

          <form v-if="!success" class="auth-form" @submit.prevent="handleSubmit" novalidate>
            <label class="field-label" for="new-password">{{ t('resetPassword.newPassword') }}</label>
            <input
              id="new-password"
              v-model="password"
              class="input-field"
              type="password"
              name="new-password"
              autocomplete="new-password"
              minlength="6"
            />
            <p class="field-hint">{{ t('resetPassword.passwordHint') }}</p>
            <label class="field-label" for="confirm-password">{{ t('resetPassword.confirmPassword') }}</label>
            <input
              id="confirm-password"
              v-model="confirmPassword"
              class="input-field"
              type="password"
              name="confirm-password"
              autocomplete="new-password"
            />
            <p v-if="error" class="field-error" role="alert">{{ error }}</p>
            <button type="submit" class="btn-primary auth-submit" :disabled="loading">
              {{ loading ? t('resetPassword.submitting') : t('resetPassword.submit') }}
            </button>
          </form>

          <div v-else class="auth-success" role="status">
            <p class="auth-success-title">{{ t('resetPassword.successTitle') }}</p>
            <p class="auth-success-text">{{ notice }}</p>
            <RouterLink class="btn-primary auth-submit" to="/dashboard">{{ t('nav.dashboard') }}</RouterLink>
          </div>
        </template>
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

.auth-form {
  display: flex;
  flex-direction: column;
  margin-top: 1.5rem;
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

.auth-success {
  margin-top: 1.5rem;
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}
.auth-success-title {
  margin: 0;
  font-size: 1.35rem;
  line-height: 1.3;
  color: var(--color-ink);
}
.auth-success-text {
  margin: 0;
  font-size: 0.95rem;
  line-height: 1.7;
  color: var(--color-ink-muted);
}
</style>
