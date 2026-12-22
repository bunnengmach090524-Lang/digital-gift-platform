<script setup>
import { ref, onMounted, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRoute } from 'vue-router'
import { supabase } from '@/lib/supabase'

const { t, locale } = useI18n()
const route = useRoute()

const loading = ref(true)
const gift = ref(null)
const notFound = ref(false)
const isOpen = ref(false)

const languages = [
  { code: 'en', label: 'English' },
  { code: 'km', label: 'ខ្មែរ' },
  { code: 'zh', label: '中文' },
  { code: 'fr', label: 'Français' },
]

function onLocaleChange(event) {
  locale.value = event.target.value
  if (typeof window !== 'undefined') {
    window.localStorage.setItem('gm_locale', locale.value)
  }
  document.documentElement.lang = locale.value
}

function openEnvelope() {
  isOpen.value = true
}

function closeEnvelope() {
  isOpen.value = false
}

function toggleEnvelope() {
  isOpen.value = !isOpen.value
}

function onEnvelopeKeydown(event) {
  if (event.key === 'Enter' || event.key === ' ') {
    event.preventDefault()
    toggleEnvelope()
  }
}

async function loadGift() {
  loading.value = true
  notFound.value = false
  gift.value = null
  isOpen.value = false

  const slug = String(route.params.slug || '').trim()
  if (!slug) {
    loading.value = false
    notFound.value = true
    return
  }

  try {
    const { data, error } = await supabase.rpc('get_shared_gift', { p_slug: slug })
    if (error) {
      console.error('Error loading shared gift:', error)
      notFound.value = true
      return
    }

    const row = Array.isArray(data) ? data[0] : data
    if (!row) {
      notFound.value = true
      return
    }

    gift.value = row
  } catch (err) {
    console.error('Error loading shared gift:', err)
    notFound.value = true
  } finally {
    loading.value = false
  }
}

onMounted(loadGift)

watch(() => route.params.slug, () => {
  loadGift()
})
</script>

<template>
  <div class="share-page">
    <div class="sky" aria-hidden="true">
      <span class="flake f1">❄</span>
      <span class="flake f2">❅</span>
      <span class="flake f3">❄</span>
      <span class="flake f4">✦</span>
      <span class="flake f5">❅</span>
      <span class="flake f6">❄</span>
      <span class="flake f7">♥</span>
      <span class="flake f8">❅</span>
      <span class="flake f9">♥</span>
      <span class="flake f10">❄</span>
      <span class="flake f11">✦</span>
      <span class="flake f12">♥</span>
    </div>

    <div class="topbar">
      <div class="brand-mini">
        <span class="brand-dot" aria-hidden="true">♥</span>
        <span class="brand-mini-name">{{ t('brand.name') }}</span>
      </div>
      <label class="lang-picker">
        <span class="sr-only">{{ t('nav.language') }}</span>
        <select class="lang-select" :value="locale" @change="onLocaleChange">
          <option v-for="lang in languages" :key="lang.code" :value="lang.code">
            {{ lang.label }}
          </option>
        </select>
      </label>
    </div>

    <div class="content">
      <p v-if="loading" class="status-message" role="status">{{ t('common.loading') }}</p>

      <section v-else-if="notFound" class="not-found" aria-labelledby="not-found-title">
        <p class="eyebrow">{{ t('share.label') }}</p>
        <h1 id="not-found-title" class="title">{{ t('share.notFoundTitle') }}</h1>
        <p class="subtitle">{{ t('share.notFoundText') }}</p>
        <RouterLink class="home-link" to="/">{{ t('common.backHome') }}</RouterLink>
      </section>

      <section v-else class="gift-scene" aria-labelledby="gift-title">
        <p class="eyebrow">{{ t('share.label') }}</p>
        <h1 id="gift-title" class="title">{{ t('share.title') }}</h1>
        <p class="subtitle">{{ t('share.subtitle') }}</p>

        <div class="stage" :class="{ 'is-open': isOpen }">
          <!-- Letter (slides out) -->
          <div class="letter-wrap" :aria-hidden="!isOpen ? 'true' : 'false'">
            <article class="letter">
              <div class="letter-inner">
                <p class="letter-to">
                  <span class="letter-label">{{ t('home.envelope.to') }}</span>
                  <span class="letter-name">{{ gift.recipient_name || t('home.envelope.toName') }}</span>
                </p>

                <p class="letter-message">{{ gift.message_content || '' }}</p>

                <p class="letter-from">
                  <span class="letter-label">{{ t('home.envelope.from') }}</span>
                  <span class="letter-name">{{ gift.sender_name || t('home.envelope.fromName') }}</span>
                </p>
              </div>
            </article>
          </div>

          <!-- Envelope -->
          <button
            type="button"
            class="envelope-btn"
            :aria-expanded="isOpen ? 'true' : 'false'"
            :aria-label="isOpen ? t('home.envelope.close') : t('share.openGift')"
            @click="toggleEnvelope"
            @keydown="onEnvelopeKeydown"
          >
            <span class="envelope" aria-hidden="true">
              <span class="env-back"></span>
              <span class="env-pocket">
                <span class="env-pocket-left"></span>
                <span class="env-pocket-right"></span>
                <span class="env-pocket-bottom"></span>
              </span>

              <span class="env-front">
                <span class="env-recipient">
                  <span class="env-to-label">{{ t('home.envelope.to') }}</span>
                  <span class="env-to-name">{{ gift.recipient_name || t('home.envelope.toName') }}</span>
                </span>
                <span class="env-seal">
                  <span class="env-seal-heart">♥</span>
                </span>
              </span>

              <span class="env-flap">
                <span class="env-flap-inner"></span>
              </span>
            </span>
          </button>

          <p class="tap-hint">
            <button type="button" class="tap-hint-btn" @click="toggleEnvelope">
              {{ isOpen ? t('home.envelope.close') : t('share.openGift') }}
            </button>
          </p>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.share-page {
  min-height: 100svh;
  position: relative;
  overflow-x: hidden;
  overflow-y: auto;
  background:
    radial-gradient(ellipse 70% 50% at 50% 0%, rgba(255, 235, 220, 0.18) 0%, rgba(255,235,220,0) 60%),
    radial-gradient(ellipse 50% 40% at 20% 80%, rgba(180, 40, 60, 0.18) 0%, rgba(180,40,60,0) 60%),
    linear-gradient(180deg, #2A0E14 0%, #4A1620 28%, #6B1F2B 55%, #4A1620 100%);
  color: #FFF8F4;
  padding: 0 0 2rem;
}

/* falling snow / hearts */
.sky {
  position: absolute;
  inset: 0;
  pointer-events: none;
  overflow: hidden;
  z-index: 0;
}
.flake {
  position: absolute;
  top: -10%;
  color: rgba(255, 245, 245, 0.75);
  font-size: 1rem;
  line-height: 1;
  animation-name: fall;
  animation-timing-function: linear;
  animation-iteration-count: infinite;
  text-shadow: 0 0 6px rgba(255,255,255,0.25);
}
.f1  { left: 6%;  font-size: 1.1rem; animation-duration: 14s; animation-delay: 0s;  opacity: .75; }
.f2  { left: 14%; font-size: .9rem;  animation-duration: 18s; animation-delay: -4s; opacity: .55; }
.f3  { left: 24%; font-size: 1.3rem; animation-duration: 16s; animation-delay: -9s; opacity: .6; }
.f4  { left: 36%; font-size: .8rem;  animation-duration: 20s; animation-delay: -2s; opacity: .45; color: #FFD9A8; }
.f5  { left: 46%; font-size: 1rem;  animation-duration: 15s; animation-delay: -11s; opacity: .6; }
.f6  { left: 58%; font-size: 1.4rem; animation-duration: 17s; animation-delay: -6s; opacity: .5; }
.f7  { left: 66%; font-size: .95rem; animation-duration: 19s; animation-delay: -13s; opacity: .35; color: #F3A7B8; }
.f8  { left: 74%; font-size: .85rem; animation-duration: 21s; animation-delay: -1s; opacity: .55; }
.f9  { left: 82%; font-size: 1rem;  animation-duration: 16s; animation-delay: -8s; opacity: .35; color: #F3A7B8; }
.f10 { left: 90%; font-size: 1.2rem; animation-duration: 14s; animation-delay: -5s; opacity: .6; }
.f11 { left: 30%; font-size: .75rem; animation-duration: 22s; animation-delay: -15s; opacity: .4; color: #FFD9A8; }
.f12 { left: 52%; font-size: .9rem;  animation-duration: 20s; animation-delay: -17s; opacity: .3; color: #F3A7B8; }

@keyframes fall {
  0% {
    transform: translate3d(0, -10vh, 0) rotate(0deg);
  }
  100% {
    transform: translate3d(18px, 110svh, 0) rotate(180deg);
  }
}

.topbar {
  position: relative;
  z-index: 2;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
  padding: 0.9rem 1rem;
  max-width: 980px;
  margin: 0 auto;
}
.brand-mini {
  display: inline-flex;
  align-items: center;
  gap: 0.55rem;
  min-width: 0;
}
.brand-dot {
  width: 32px;
  height: 32px;
  border-radius: 10px;
  background: rgba(255, 248, 244, 0.12);
  border: 1px solid rgba(255, 248, 244, 0.2);
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: #F4C6D2;
  font-size: 0.9rem;
  flex-shrink: 0;
}
.brand-mini-name {
  font-size: 0.98rem;
  font-weight: 700;
  color: #FFF8F4;
  white-space: nowrap;
}
.lang-picker {
  display: inline-flex;
  align-items: center;
}
.lang-select {
  min-height: 40px;
  padding: 0.45rem 2rem 0.45rem 0.75rem;
  border-radius: 10px;
  border: 1px solid rgba(255, 248, 244, 0.28);
  background-color: rgba(255, 248, 244, 0.1);
  color: #FFF8F4;
  font-size: 0.88rem;
  line-height: 1.4;
  appearance: none;
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%23FFF8F4' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpolyline points='6 9 12 15 18 9'/%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: right 0.65rem center;
  cursor: pointer;
}
.lang-select option {
  color: #2B1B3D;
  background: #fff;
}
.lang-select:focus {
  outline: 2px solid rgba(255, 248, 244, 0.7);
  outline-offset: 2px;
}

.content {
  position: relative;
  z-index: 1;
  max-width: 860px;
  margin: 0 auto;
  padding: 0.5rem 1rem 1.5rem;
  min-height: calc(100svh - 72px);
  display: flex;
  align-items: flex-start;
  justify-content: center;
}
.status-message {
  margin: 3rem auto;
  padding: 0.9rem 1rem;
  border-radius: 12px;
  background: rgba(255,248,244,0.1);
  border: 1px solid rgba(255,248,244,0.18);
  color: #FFF8F4;
}
.not-found {
  width: min(100%, 560px);
  margin: 2rem auto 0;
  padding: 1.5rem;
  background: rgba(255, 248, 244, 0.1);
  border: 1px solid rgba(255, 248, 244, 0.18);
  border-radius: 24px;
  backdrop-filter: blur(6px);
}
.home-link {
  display: inline-flex;
  margin-top: 1.25rem;
  color: #FFE0B8;
  text-decoration: underline;
  text-underline-offset: 3px;
}

.gift-scene {
  width: 100%;
  text-align: center;
  padding-top: 0.25rem;
}
.eyebrow {
  margin: 0 0 0.65rem;
  font-size: 0.8rem;
  font-weight: 700;
  letter-spacing: 0.12em;
  text-transform: uppercase;
  color: #F3D4BF;
}
.title {
  margin: 0;
  font-size: clamp(1.8rem, 6vw, 3rem);
  line-height: 1.18;
  letter-spacing: -0.02em;
  color: #FFF8F4;
  text-wrap: balance;
}
.subtitle {
  margin: 0.8rem auto 0;
  max-width: 30rem;
  font-size: 1rem;
  line-height: 1.75;
  color: #F0DDD4;
}

.stage {
  position: relative;
  width: min(100%, 440px);
  margin: 1.25rem auto 0;
  padding: 0 0.25rem;
}

/* Letter */
.letter-wrap {
  position: relative;
  z-index: 2;
  width: min(92%, 380px);
  margin: 0 auto;
  transform: translateY(52%);
  transition: transform 550ms cubic-bezier(0.2, 0.8, 0.2, 1);
  pointer-events: none;
}
.stage.is-open .letter-wrap {
  transform: translateY(-6%);
  z-index: 6;
  pointer-events: auto;
}
.letter {
  background: #FFF9F4;
  color: #3F2A2A;
  border: 1px solid #ECDDD2;
  border-radius: 14px;
  box-shadow: 0 14px 34px rgba(0, 0, 0, 0.22);
  overflow: visible;
}
.letter-inner {
  padding: 1.1rem 1rem 1rem;
}
.letter-label {
  display: block;
  font-size: 0.7rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: #8A5A5A;
  margin-bottom: 0.2rem;
}
.letter-name {
  display: block;
  font-size: 1.05rem;
  font-weight: 700;
  color: #4A1F24;
  line-height: 1.4;
  overflow-wrap: anywhere;
  word-break: break-word;
}
.letter-to {
  margin: 0 0 1rem;
  text-align: left;
}
.letter-message {
  margin: 0;
  font-size: 1rem;
  line-height: 1.9;
  color: #4A3434;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  word-break: break-word;
  text-align: left;
  min-height: 4.5rem;
}
.letter-from {
  margin: 1.25rem 0 0;
  text-align: right;
}

/* Envelope */
.envelope-btn {
  position: relative;
  z-index: 3;
  display: block;
  width: min(100%, 420px);
  margin: -26px auto 0;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
  border-radius: 16px;
}
.envelope-btn:focus-visible {
  outline: 3px solid #FFD9A8;
  outline-offset: 6px;
}
.envelope {
  position: relative;
  display: block;
  width: 100%;
  height: 240px;
}
.env-back {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, #C86A74 0%, #B75460 100%);
  border: 1px solid #A84A56;
  border-radius: 14px;
  box-shadow: 0 18px 40px rgba(0,0,0,0.25);
  z-index: 1;
}
.env-pocket {
  position: absolute;
  inset: 0;
  z-index: 3;
  border-radius: 14px;
  overflow: hidden;
}
.env-pocket-left {
  position: absolute;
  left: 0; top: 0;
  width: 55%; height: 100%;
  background: #D98990;
  clip-path: polygon(0 0, 100% 50%, 0 100%);
}
.env-pocket-right {
  position: absolute;
  right: 0; top: 0;
  width: 55%; height: 100%;
  background: #D27D86;
  clip-path: polygon(100% 0, 0 50%, 100% 100%);
}
.env-pocket-bottom {
  position: absolute;
  left: 0; right: 0; bottom: 0;
  height: 62%;
  background: linear-gradient(180deg, #E7A0A7 0%, #D9858E 100%);
  clip-path: polygon(0 100%, 50% 18%, 100% 100%);
}

.env-front {
  position: absolute;
  left: 10%;
  right: 10%;
  top: 42%;
  z-index: 4;
  text-align: center;
  pointer-events: none;
  transition: opacity 300ms ease, transform 300ms ease;
}
.stage.is-open .env-front {
  opacity: 0;
  transform: translateY(10px);
}
.env-to-label {
  display: block;
  font-size: 0.7rem;
  font-weight: 700;
  letter-spacing: 0.1em;
  text-transform: uppercase;
  color: #6E2A32;
  margin-bottom: 0.2rem;
}
.env-to-name {
  display: block;
  font-size: clamp(1rem, 4vw, 1.35rem);
  font-weight: 700;
  color: #4A1A20;
  line-height: 1.35;
  overflow-wrap: anywhere;
  word-break: break-word;
  padding: 0 0.25rem;
}
.env-seal {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 46px;
  height: 46px;
  margin-top: 0.75rem;
  border-radius: 999px;
  background: #8F2633;
  border: 3px solid #EBC7CB;
  box-shadow: 0 6px 14px rgba(0,0,0,0.18);
}
.env-seal-heart {
  color: #F9E7E9;
  font-size: 1.1rem;
  line-height: 1;
}

.env-flap {
  position: absolute;
  left: 0;
  right: 0;
  top: 0;
  height: 58%;
  transform-origin: top center;
  transform: rotateX(0deg);
  transition: transform 550ms cubic-bezier(0.2, 0.8, 0.2, 1);
  z-index: 5;
  transform-style: preserve-3d;
}
.stage.is-open .env-flap {
  transform: rotateX(170deg);
  z-index: 0;
}
.env-flap-inner {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, #BE5A66 0%, #AF4C58 100%);
  clip-path: polygon(0 0, 100% 0, 50% 100%);
  border-top-left-radius: 14px;
  border-top-right-radius: 14px;
}

.tap-hint {
  margin: 1rem 0 0;
}
.tap-hint-btn {
  min-height: 44px;
  padding: 0.7rem 1.1rem;
  border-radius: 999px;
  border: 1px solid rgba(255, 248, 244, 0.28);
  background: rgba(255, 248, 244, 0.1);
  color: #FFF8F4;
  font-size: 0.94rem;
  font-weight: 600;
  cursor: pointer;
}
.tap-hint-btn:hover {
  background: rgba(255, 248, 244, 0.16);
}
.tap-hint-btn:focus-visible {
  outline: 2px solid #FFD9A8;
  outline-offset: 3px;
}

.sr-only {
  position: absolute !important;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(1px, 1px, 1px, 1px);
  white-space: nowrap;
  border: 0;
}

@media (min-width: 640px) {
  .content {
    padding: 1rem 1.25rem 2rem;
    align-items: center;
  }
  .letter-inner {
    padding: 1.4rem 1.4rem 1.2rem;
  }
  .envelope {
    height: 260px;
  }
  .envelope-btn {
    margin-top: -34px;
  }
}

@media (max-width: 420px) {
  .topbar {
    padding: 0.75rem 0.85rem;
  }
  .brand-mini-name {
    font-size: 0.92rem;
  }
  .lang-select {
    max-width: 132px;
    font-size: 0.84rem;
  }
  .content {
    padding: 0.25rem 0.85rem 1.25rem;
  }
  .subtitle {
    font-size: 0.94rem;
    line-height: 1.7;
  }
  .stage {
    margin-top: 0.9rem;
  }
  .envelope {
    height: 210px;
  }
  .letter-inner {
    padding: 1rem 0.9rem 0.9rem;
  }
  .letter-message {
    font-size: 0.96rem;
    line-height: 1.85;
  }
}

@media (max-width: 360px) {
  .envelope {
    height: 196px;
  }
  .env-seal {
    width: 42px;
    height: 42px;
    margin-top: 0.55rem;
  }
  .letter-name {
    font-size: 1rem;
  }
}

@media (prefers-reduced-motion: reduce) {
  .flake,
  .letter-wrap,
  .env-flap,
  .env-front,
  .tap-hint-btn {
    animation: none !important;
    transition: none !important;
  }
}
</style>
