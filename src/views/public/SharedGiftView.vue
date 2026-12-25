<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRoute } from 'vue-router'
import { supabase } from '@/lib/supabase'

const { t, locale } = useI18n()
const route = useRoute()

const loading = ref(true)
const gift = ref(null)
const notFound = ref(false)

// Story steps: 0 = intro, 1 = envelope, 2 = letter, 3 = ending
const step = ref(0)
const envelopeOpen = ref(false)

const languages = [
  { code: 'en', label: 'English' },
  { code: 'km', label: 'ខ្មែរ' },
  { code: 'zh', label: '中文' },
  { code: 'fr', label: 'Français' },
]

// Floating hearts and sparkles for the background
const floaters = [
  { kind: 'heart', left: '4%', top: '16%', size: '1.3rem', delay: '0s', dur: '15s', drift: '26px' },
  { kind: 'spark', left: '12%', top: '58%', size: '0.8rem', delay: '-3s', dur: '11s', drift: '-16px' },
  { kind: 'heart', left: '20%', top: '78%', size: '0.9rem', delay: '-6s', dur: '13s', drift: '-20px' },
  { kind: 'spark', left: '28%', top: '12%', size: '0.7rem', delay: '-1s', dur: '9s', drift: '14px' },
  { kind: 'heart', left: '36%', top: '62%', size: '1rem', delay: '-8s', dur: '14s', drift: '22px' },
  { kind: 'spark', left: '45%', top: '20%', size: '0.9rem', delay: '-4s', dur: '10s', drift: '-12px' },
  { kind: 'heart', left: '54%', top: '72%', size: '1.1rem', delay: '-9s', dur: '16s', drift: '30px' },
  { kind: 'spark', left: '63%', top: '14%', size: '0.75rem', delay: '-2s', dur: '12s', drift: '-18px' },
  { kind: 'heart', left: '74%', top: '66%', size: '0.95rem', delay: '-5s', dur: '15s', drift: '18px' },
  { kind: 'spark', left: '82%', top: '18%', size: '0.85rem', delay: '-7s', dur: '11s', drift: '24px' },
  { kind: 'heart', left: '90%', top: '70%', size: '0.85rem', delay: '-10s', dur: '13s', drift: '-24px' },
  { kind: 'spark', left: '30%', top: '88%', size: '0.7rem', delay: '-12s', dur: '10s', drift: '-14px' }
]

const recipientName = computed(() => gift.value?.recipient_name || '')
const messageContent = computed(() => gift.value?.message_content || '')
const senderName = computed(() => gift.value?.sender_name || '')

function onLocaleChange(event) {
  locale.value = event.target.value
  if (typeof window !== 'undefined') {
    window.localStorage.setItem('gm_locale', locale.value)
  }
  document.documentElement.lang = locale.value
}

function openIntro() {
  step.value = 1
}

function openEnvelope() {
  envelopeOpen.value = true
  step.value = 2
}

function goToEnding() {
  step.value = 3
}

function restartStory() {
  step.value = 0
  envelopeOpen.value = false
}

function onEnvelopeClick() {
  if (!envelopeOpen.value) {
    openEnvelope()
  }
}

async function loadGift() {
  loading.value = true
  notFound.value = false
  gift.value = null
  step.value = 0
  envelopeOpen.value = false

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
  <div class="share-page" :class="{ 'is-km': locale === 'km' }">
    <div class="bg-layer" aria-hidden="true">
      <span
        v-for="(f, i) in floaters"
        :key="i"
        class="float-layer"
        :class="'float-' + f.kind"
        :style="{
          left: f.left,
          top: f.top,
          '--f-size': f.size,
          '--f-drift': f.drift,
          animationDelay: f.delay,
          animationDuration: f.dur
        }"
      ></span>
    </div>

    <div class="topbar">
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

      <section v-else class="gift-scene" aria-label="Gift story">
        <!-- Step dots -->
        <ol class="step-dots" :aria-label="t('story.step', { current: step + 1, total: 4 })">
          <li v-for="i in [0, 1, 2, 3]" :key="i" class="step-dot" :class="{ 'is-active': i === step }">
            <span class="step-dot-ball" aria-hidden="true"></span>
          </li>
        </ol>

        <p class="sr-only">Step {{ step + 1 }} of 4</p>

        <!-- Intro -->
        <div v-if="step === 0" class="story-step step-intro">
          <div class="hero-heart" aria-hidden="true">
            <span class="hero-heart-main">♥</span>
            <span class="hero-spark hero-spark-1">✦</span>
            <span class="hero-spark hero-spark-2">✧</span>
            <span class="hero-spark hero-spark-3">★</span>
          </div>
          <p class="eyebrow">{{ t('story.eyebrow') }}</p>
          <h1 class="intro-name">{{ recipientName || t('home.envelope.toName') }}</h1>
          <p class="intro-line">{{ t('story.introLine') }}</p>
          <button type="button" class="pill" @click="openIntro">{{ t('story.openGift') }}</button>
        </div>

        <!-- Envelope stage -->
        <div v-else-if="step === 1" class="story-step stage">
          <div class="stage" :class="{ 'is-open': envelopeOpen }">
            <!-- Envelope (tap to open); hidden once the letter shows -->
            <button
              v-if="!envelopeOpen"
              type="button"
              class="envelope-btn"
              :aria-expanded="envelopeOpen ? 'true' : 'false'"
              :aria-label="envelopeOpen ? t('home.envelope.close') : t('story.envelopeHint')"
              @click="onEnvelopeClick"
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
                    <span class="env-to-name">{{ recipientName || t('home.envelope.toName') }}</span>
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

            <!-- Letter, revealed after opening the envelope -->
            <div v-if="envelopeOpen" class="letter-wrap">
              <article class="letter">
                <div class="letter-inner">
                  <p class="letter-to">
                    <span class="letter-label">{{ t('home.envelope.to') }}</span>
                    <span class="letter-name">{{ recipientName || t('home.envelope.toName') }}</span>
                  </p>
                  <p class="letter-message">{{ messageContent }}</p>
                  <p class="letter-from">
                    <span class="letter-label">{{ t('home.envelope.from') }}</span>
                    <span class="letter-name">{{ senderName || t('home.envelope.fromName') }}</span>
                  </p>
                </div>
              </article>
            </div>
          </div>

          <p v-if="step === 1" class="stage-hint">{{ t('story.envelopeHint') }}</p>
        </div>

        <!-- Letter stage: shows the letter with a Continue button -->
        <div v-else-if="step === 2" class="story-step step-letter">
          <div v-if="envelopeOpen" class="letter-wrap">
            <article class="letter">
              <div class="letter-inner">
                <p class="letter-to">
                  <span class="letter-label">{{ t('home.envelope.to') }}</span>
                  <span class="letter-name">{{ recipientName || t('home.envelope.toName') }}</span>
                </p>
                <p class="letter-message">{{ messageContent }}</p>
                <p class="letter-from">
                  <span class="letter-label">{{ t('home.envelope.from') }}</span>
                  <span class="letter-name">{{ senderName || t('home.envelope.fromName') }}</span>
                </p>
              </div>
            </article>
          </div>
          <button type="button" class="pill" @click="goToEnding">{{ t('story.continue') }}</button>
        </div>

        <!-- Ending -->
        <div v-else class="story-step step-ending">
          <p class="eyebrow">{{ t('story.endingEyebrow') }}</p>
          <h2 class="ending-wish">{{ t('story.endingWish') }}</h2>
          <button type="button" class="pill" @click="restartStory">{{ t('story.readAgain') }}</button>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.share-page {
  --ink: #43263A;
  --ink-soft: #8A6475;
  --paper: #FFF9FB;
  --blush: #F9CBD9;
  --blush-2: #F5AED0;
  --lavender: #D9CCFF;
  --line: #F0D9E4;
  --font-serif: "Playfair Display", "Noto Serif Khmer", Georgia, "Times New Roman", serif;
  --font-sans: "Kantumruy Pro", "Noto Sans SC", system-ui, -apple-system, sans-serif;

  min-height: 100svh;
  position: relative;
  overflow-x: hidden;
  background:
    radial-gradient(ellipse 60% 45% at 12% -5%, rgba(255, 199, 220, 0.65), rgba(255, 199, 220, 0) 60%),
    radial-gradient(ellipse 55% 45% at 88% 0%, rgba(217, 204, 255, 0.6), rgba(217, 204, 255, 0) 60%),
    linear-gradient(180deg, #FFF5F8 0%, #FBF3FF 55%, #F1EAFF 100%);
  color: var(--ink);
  font-family: var(--font-sans);
  padding: 0 0 2rem;
}

.share-page.is-km {
  --font-serif: "Noto Serif Khmer", "Playfair Display", Georgia, "Times New Roman", serif;
  --font-sans: "Noto Sans Khmer", "Kantumruy Pro", "Noto Sans SC", system-ui, -apple-system, sans-serif;
}

/* Floating hearts and sparkles */
.bg-layer {
  position: absolute;
  inset: 0;
  pointer-events: none;
  overflow: hidden;
  z-index: 0;
}

.float-layer {
  position: absolute;
  color: #E86A8A;
  font-size: var(--f-size, 1rem);
  line-height: 1;
  animation-name: float-up;
  animation-timing-function: linear;
  animation-iteration-count: infinite;
  will-change: transform;
}

.float-heart {
  color: #F06A8C;
}

.float-spark {
  color: #9B8CFF;
}

@keyframes float-up {
  0% {
    transform: translate3d(0, -8vh, 0) rotate(0deg);
  }
  100% {
    transform: translate3d(var(--f-drift, 20px), 108vh, 0) rotate(28deg);
  }
}

/* Topbar */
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
  background: linear-gradient(135deg, #F8A5C2, #B79CFF);
  display: inline-flex;
  align-items: center;
  justify-content: center;
  color: #fff;
  font-size: 0.9rem;
  flex-shrink: 0;
}

.brand-mini-name {
  font-size: 0.98rem;
  font-weight: 700;
  color: var(--ink);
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
  border: 1px solid var(--line);
  background-color: rgba(255, 255, 255, 0.75);
  color: var(--ink);
  font-size: 0.88rem;
  line-height: 1.4;
  appearance: none;
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%2343263A' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpolyline points='6 9 12 15 18 9'/%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: right 0.65rem center;
  cursor: pointer;
}

.lang-select option {
  color: var(--ink);
  background: #fff;
}

.lang-select:focus {
  outline: 2px solid rgba(199, 122, 255, 0.6);
  outline-offset: 2px;
}

/* Content */
.content {
  position: relative;
  z-index: 1;
  max-width: 860px;
  margin: 0 auto;
  padding: 0.5rem 1rem 1.5rem;
  min-height: calc(100svh - 72px);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: flex-start;
}

.status-message {
  margin: 3rem auto;
  padding: 0.9rem 1rem;
  border-radius: 12px;
  background: rgba(255, 255, 255, 0.7);
  border: 1px solid var(--line);
  color: var(--ink);
}

.not-found {
  width: min(100%, 560px);
  margin: 2rem auto 0;
  padding: 1.5rem;
  background: rgba(255, 255, 255, 0.75);
  border: 1px solid var(--line);
  border-radius: 24px;
}

.home-link {
  display: inline-flex;
  margin-top: 1.25rem;
  color: #C14B7E;
  text-decoration: underline;
  text-underline-offset: 3px;
}

.gift-scene {
  width: 100%;
  max-width: 560px;
  margin: 0 auto;
  text-align: center;
}

.eyebrow {
  margin: 0 0 0.65rem;
  font-size: 0.78rem;
  font-weight: 700;
  letter-spacing: 0.14em;
  text-transform: uppercase;
  color: #C14B7E;
}

.title {
  margin: 0;
  font-size: clamp(1.8rem, 6vw, 3rem);
  line-height: 1.18;
  letter-spacing: -0.02em;
  color: var(--ink);
  text-wrap: balance;
}

.subtitle {
  margin: 0.8rem auto 0;
  max-width: 30rem;
  font-size: 1rem;
  line-height: 1.75;
  color: var(--ink-soft);
}

/* Step dots */
.step-dots {
  display: flex;
  justify-content: center;
  gap: 1.5rem;
  list-style: none;
  padding: 0;
  margin: 0 0 1.5rem;
}

.step-dot {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.35rem;
  color: var(--ink-soft);
  font-size: 0.72rem;
  font-weight: 600;
}

.step-dot-ball {
  width: 12px;
  height: 12px;
  border-radius: 999px;
  background: #E7D3E0;
  border: 1px solid #D9C2D8;
  transition: transform 300ms ease, background-color 300ms ease, box-shadow 300ms ease;
}

.step-dot.is-active {
  color: var(--ink);
}

.step-dot.is-active .step-dot-ball {
  background: linear-gradient(135deg, #F8A5C2, #B79CFF);
  border-color: transparent;
  transform: scale(1.3);
  box-shadow: 0 0 0 4px rgba(247, 165, 194, 0.25);
}

/* Step transition */
.story-step {
  animation: step-in 600ms cubic-bezier(0.2, 0.8, 0.2, 1) both;
}

@keyframes step-in {
  from {
    opacity: 0;
    transform: translateY(26px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

/* Intro */
.hero-heart {
  position: relative;
  width: min(72vw, 270px);
  height: min(72vw, 270px);
  margin: 0 auto 1.25rem;
}

.hero-heart-main {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 100%;
  height: 100%;
  font-size: clamp(5.5rem, 20vw, 7.5rem);
  color: #F06A8C;
  animation: heartbeat 2.8s ease-in-out infinite;
  text-shadow: 0 10px 30px rgba(240, 106, 140, 0.25);
}

.hero-spark {
  position: absolute;
  color: #B79CFF;
  animation: twinkle 2.4s ease-in-out infinite;
}

.hero-spark-1 {
  top: -4%;
  left: 8%;
  font-size: 1.2rem;
}

.hero-spark-2 {
  bottom: 6%;
  right: 4%;
  font-size: 1rem;
  animation-delay: -0.8s;
}

.hero-spark-3 {
  top: 12%;
  right: -2%;
  font-size: 0.9rem;
  animation-delay: -1.6s;
}

@keyframes heartbeat {
  0%,
  100% {
    transform: scale(1);
  }
  12% {
    transform: scale(1.06);
  }
  24% {
    transform: scale(1);
  }
  36% {
    transform: scale(1.05);
  }
  48% {
    transform: scale(1);
  }
}

@keyframes twinkle {
  0%,
  100% {
    opacity: 0.4;
    transform: scale(0.85);
  }
  50% {
    opacity: 1;
    transform: scale(1.15);
  }
}

.intro-name {
  margin: 0;
  font-family: var(--font-serif);
  font-size: clamp(2.4rem, 9vw, 3.6rem);
  font-weight: 600;
  line-height: 1.15;
  color: var(--ink);
  overflow-wrap: anywhere;
  text-wrap: balance;
}

.intro-line {
  max-width: 26rem;
  margin: 0.9rem auto 0;
  color: var(--ink-soft);
  font-size: 1rem;
  line-height: 1.7;
}

.step-intro .pill,
.step-letter .pill {
  margin-top: 24px;
}

/* Pill buttons */
.pill {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 0.5rem;
  min-height: 48px;
  padding: 0.85rem 1.75rem;
  border: 0;
  border-radius: 999px;
  background: linear-gradient(135deg, #F8A5C2, #B79CFF);
  color: #fff;
  font-size: 1rem;
  font-weight: 600;
  line-height: 1.4;
  box-shadow: 0 10px 24px rgba(199, 122, 255, 0.28);
  cursor: pointer;
  transition: transform 220ms ease, box-shadow 220ms ease, filter 220ms ease;
}

.pill:hover {
  transform: translateY(-2px);
  box-shadow: 0 14px 30px rgba(199, 122, 255, 0.35);
  filter: brightness(1.03);
}

.pill:active {
  transform: translateY(0) scale(0.98);
}

.pill:focus-visible {
  outline: 3px solid rgba(199, 122, 255, 0.6);
  outline-offset: 3px;
}

/* Stage + envelope */
.stage {
  position: relative;
  width: min(100%, 420px);
  margin: 1.5rem auto 0;
  padding: 0 0.25rem;
}

.envelope-btn {
  position: relative;
  z-index: 3;
  display: block;
  width: min(100%, 420px);
  margin: 0 auto;
  padding: 0;
  border: 0;
  background: transparent;
  cursor: pointer;
}

.envelope-btn:focus-visible {
  outline: 3px solid rgba(199, 122, 255, 0.6);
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
  background: linear-gradient(180deg, #F8B4C8 0%, #F0A0BF 100%);
  border: 1px solid #E78BB0;
  border-radius: 14px;
  box-shadow: 0 18px 40px rgba(190, 80, 120, 0.18);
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
  left: 0;
  top: 0;
  width: 55%;
  height: 100%;
  background: #F9C6D4;
  clip-path: polygon(0 0, 100% 50%, 0 100%);
}

.env-pocket-right {
  position: absolute;
  right: 0;
  top: 0;
  width: 55%;
  height: 100%;
  background: #F6AECB;
  clip-path: polygon(100% 0, 0 50%, 100% 100%);
}

.env-pocket-bottom {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  height: 62%;
  background: linear-gradient(180deg, #FBD0DE, #F7B6CB);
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
  background: linear-gradient(180deg, rgba(255, 255, 255, 0.55), rgba(255, 255, 255, 0.4));
  border-radius: 12px;
  padding: 0.5rem 0;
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
  color: #A14B63;
  margin-bottom: 0.2rem;
}

.env-to-name {
  display: block;
  font-size: clamp(1rem, 4vw, 1.35rem);
  font-weight: 700;
  color: #5A2438;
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
  background: var(--lavender);
  border: 3px solid #FBCFE8;
  box-shadow: 0 6px 14px rgba(150, 100, 180, 0.25);
}

.env-seal-heart {
  color: #E85D8F;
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
  z-index: 2;
  transform-style: preserve-3d;
}

.stage.is-open .env-flap {
  transform: rotateX(170deg);
  z-index: 0;
}

.env-flap-inner {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, #F2A0BF, #E78BB0);
  clip-path: polygon(0 0, 100% 0, 50% 100%);
  border-top-left-radius: 14px;
  border-top-right-radius: 14px;
}

/* Letter */
.letter-wrap {
  position: relative;
  z-index: 2;
  width: min(92%, 420px);
  margin: 1.5rem auto 0;
  pointer-events: auto;
}

.letter {
  background: #FFFDFE;
  color: var(--ink);
  border: 1px solid #F3D3E0;
  border-radius: 18px;
  box-shadow: 0 18px 40px rgba(190, 80, 120, 0.15);
}

.letter-inner {
  padding: 1.1rem 1rem 1rem;
}

.letter-to {
  margin: 0 0 0.75rem;
  text-align: left;
}

.letter-label {
  display: block;
  font-size: 0.7rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: #C14B7E;
  margin-bottom: 0.2rem;
}

.letter-name {
  display: block;
  font-size: 1.05rem;
  font-weight: 700;
  color: var(--ink);
  line-height: 1.4;
  overflow-wrap: anywhere;
  word-break: break-word;
}

.letter-message {
  margin: 0;
  font-size: 1rem;
  line-height: 1.9;
  color: #5A3A48;
  white-space: pre-wrap;
  overflow-wrap: anywhere;
  word-break: break-word;
  text-align: left;
}

.letter-from {
  margin: 1.25rem 0 0;
  text-align: right;
}

/* Stage hint + step actions */
.stage-hint {
  max-width: 26rem;
  margin: 1rem auto 0;
  color: var(--ink-soft);
  font-size: 0.92rem;
}

.step-actions {
  display: flex;
  justify-content: center;
  margin-top: 1.25rem;
}

/* Ending */
.step-ending {
  margin-top: 2rem;
}

.ending-wish {
  margin: 0;
  font-family: var(--font-serif);
  font-size: clamp(1.5rem, 4vw, 2.25rem);
  line-height: 1.3;
  color: var(--ink);
  overflow-wrap: anywhere;
  text-wrap: balance;
}

.step-ending .pill {
  margin-top: 2rem;
}

/* Utilities */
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
  }
  .stage {
    width: min(100%, 460px);
  }
  .envelope {
    height: 260px;
  }
  .letter-inner {
    padding: 1.4rem 1.4rem 1.2rem;
  }
}

@media (min-width: 400px) {
  .brand-mini-name {
    font-size: 1rem;
  }
}

@media (prefers-reduced-motion: reduce) {
  .float-layer,
  .hero-heart-main,
  .hero-spark,
  .story-step,
  .letter-wrap,
  .env-flap,
  .env-front,
  .pill,
  .step-dot-ball {
    animation: none !important;
    transition: none !important;
  }
}
</style>
