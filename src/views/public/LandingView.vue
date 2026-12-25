<script setup>
import { ref } from 'vue'
import { useI18n } from 'vue-i18n'

const { t } = useI18n()
const envelopeOpen = ref(false)

function toggleEnvelope() {
  envelopeOpen.value = !envelopeOpen.value
}

const steps = [
  { number: '01', titleKey: 'home.how.step1Title', textKey: 'home.how.step1Text' },
  { number: '02', titleKey: 'home.how.step2Title', textKey: 'home.how.step2Text' },
  { number: '03', titleKey: 'home.how.step3Title', textKey: 'home.how.step3Text' },
]

const occasions = [
  { key: 'birthday', icon: 'cake', titleKey: 'home.occasions.birthday', textKey: 'home.occasions.birthdayText' },
  { key: 'anniversary', icon: 'heart', titleKey: 'home.occasions.anniversary', textKey: 'home.occasions.anniversaryText' },
  { key: 'gratitude', icon: 'thanks', titleKey: 'home.occasions.gratitude', textKey: 'home.occasions.gratitudeText' },
  { key: 'justBecause', icon: 'spark', titleKey: 'home.occasions.justBecause', textKey: 'home.occasions.justBecauseText' },
]
</script>

<template>
  <div class="home">
    <!-- HERO -->
    <section class="hero" aria-labelledby="hero-title">
      <div class="hero-ambient" aria-hidden="true">
        <span class="ambient ambient-a"></span>
        <span class="ambient ambient-b"></span>
      </div>

      <div class="container-shell hero-inner">
        <div class="hero-copy">
          <p class="section-label hero-eyebrow">{{ t('home.hero.eyebrow') }}</p>
          <h1 id="hero-title" class="hero-title">{{ t('home.hero.title') }}</h1>
          <p class="hero-description">{{ t('home.hero.description') }}</p>

          <div class="hero-actions">
            <RouterLink class="btn-primary hero-cta" to="/creator">
              {{ t('home.hero.cta') }}
            </RouterLink>
            <a class="btn-secondary hero-secondary" href="#how-it-works">
              {{ t('home.hero.secondary') }}
            </a>
          </div>

          <p class="hero-note">
            <span class="hero-note-dot" aria-hidden="true"></span>
            {{ t('home.hero.note') }}
          </p>
        </div>

        <div class="hero-visual">
          <p class="envelope-caption">{{ t('home.envelope.label') }}</p>

          <button
            type="button"
            class="envelope-scene"
            :class="{ 'is-open': envelopeOpen }"
            :aria-expanded="envelopeOpen ? 'true' : 'false'"
            :aria-label="envelopeOpen ? t('home.envelope.close') : t('home.envelope.open')"
            @click="toggleEnvelope"
          >
            <span class="envelope-stage">
              <!-- Letter -->
              <span class="letter" aria-hidden="true">
                <span class="letter-paper">
                  <span class="letter-top">
                    <span class="letter-to">
                      <span class="letter-label">{{ t('home.envelope.to') }}</span>
                      <span class="letter-name">{{ t('home.envelope.toName') }}</span>
                    </span>
                    <span class="letter-stamp">
                      <svg width="18" height="18" viewBox="0 0 24 24" fill="none">
                        <path
                          d="M12 20.5L10.55 19.18C5.4 14.36 2 11.28 2 7.5C2 4.42 4.42 2 7.5 2C9.24 2 10.91 2.81 12 4.09C13.09 2.81 14.76 2 16.5 2C19.58 2 22 4.42 22 7.5C22 11.28 18.6 14.36 13.45 19.18L12 20.5Z"
                          fill="currentColor"
                        />
                      </svg>
                    </span>
                  </span>
                  <span class="letter-message">{{ t('home.envelope.message') }}</span>
                  <span class="letter-photos">
                    <span class="mini-photo mini-photo-a">
                      <span class="mini-photo-inner">
                        <svg viewBox="0 0 120 90" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="" preserveAspectRatio="xMidYMid slice">
                          <defs>
                            <linearGradient id="pg1" x1="0%" y1="0%" x2="100%" y2="100%">
                              <stop offset="0%" style="stop-color:#F6D9E5;stop-opacity:1" />
                              <stop offset="100%" style="stop-color:#EBC7B8;stop-opacity:1" />
                            </linearGradient>
                          </defs>
                          <rect width="120" height="90" fill="url(#pg1)"/>
                          <circle cx="78" cy="28" r="12" fill="#F2A93B" fill-opacity="0.55"/>
                          <path d="M0 68 L35 42 L58 60 L76 46 L120 74 L120 90 L0 90 Z" fill="#C97B93" fill-opacity="0.35"/>
                          <path d="M0 90 L0 72 L28 54 L52 72 L72 58 L120 82 L120 90 Z" fill="#A65D7A" fill-opacity="0.28"/>
                        </svg>
                      </span>
                    </span>
                    <span class="mini-photo mini-photo-b">
                      <span class="mini-photo-inner">
                        <svg viewBox="0 0 120 90" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="" preserveAspectRatio="xMidYMid slice">
                          <defs>
                            <linearGradient id="pg2" x1="0%" y1="0%" x2="100%" y2="100%">
                              <stop offset="0%" style="stop-color:#E8F0EC;stop-opacity:1" />
                              <stop offset="100%" style="stop-color:#D6E6DD;stop-opacity:1" />
                            </linearGradient>
                          </defs>
                          <rect width="120" height="90" fill="url(#pg2)"/>
                          <circle cx="90" cy="24" r="10" fill="#F2A93B" fill-opacity="0.45"/>
                          <path d="M18 70 C18 58 30 50 42 56 C48 44 66 44 72 56 C84 52 96 60 96 72 L96 90 L18 90 Z" fill="#7FB09A" fill-opacity="0.45"/>
                          <path d="M55 90 L55 66 L60 66 L60 90 Z" fill="#8C7A6A" fill-opacity="0.35"/>
                        </svg>
                      </span>
                    </span>
                  </span>
                  <span class="letter-from">
                    <span class="letter-label">{{ t('home.envelope.from') }}</span>
                    <span class="letter-name">{{ t('home.envelope.fromName') }}</span>
                  </span>
                </span>
              </span>

              <!-- Envelope body -->
              <span class="envelope" aria-hidden="true">
                <span class="envelope-back"></span>
                <span class="envelope-pocket">
                  <span class="envelope-pocket-left"></span>
                  <span class="envelope-pocket-right"></span>
                  <span class="envelope-pocket-bottom"></span>
                </span>
                <span class="envelope-flap">
                  <span class="envelope-flap-inner"></span>
                </span>
                <span class="envelope-seal">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none">
                    <path
                      d="M12 20.5L10.55 19.18C5.4 14.36 2 11.28 2 7.5C2 4.42 4.42 2 7.5 2C9.24 2 10.91 2.81 12 4.09C13.09 2.81 14.76 2 16.5 2C19.58 2 22 4.42 22 7.5C22 11.28 18.6 14.36 13.45 19.18L12 20.5Z"
                      fill="currentColor"
                    />
                  </svg>
                </span>
              </span>
            </span>

            <span class="envelope-action">
              <span class="envelope-action-icon" aria-hidden="true">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none">
                  <path v-if="!envelopeOpen" d="M7 10L12 15L17 10" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
                  <path v-else d="M7 14L12 9L17 14" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
                </svg>
              </span>
              <span>{{ envelopeOpen ? t('home.envelope.close') : t('home.envelope.open') }}</span>
            </span>
          </button>
        </div>
      </div>
    </section>

    <!-- HOW IT WORKS -->
    <section id="how-it-works" class="section how-section" aria-labelledby="how-title">
      <div class="container-shell">
        <div class="section-heading">
          <p class="section-label">{{ t('home.how.label') }}</p>
          <h2 id="how-title" class="section-title">{{ t('home.how.title') }}</h2>
        </div>

        <div class="steps-grid">
          <article v-for="step in steps" :key="step.number" class="step-card">
            <div class="step-number" aria-hidden="true">{{ step.number }}</div>
            <h3 class="step-title">{{ t(step.titleKey) }}</h3>
            <p class="step-text">{{ t(step.textKey) }}</p>
          </article>
        </div>
      </div>
    </section>

    <!-- OCCASIONS -->
    <section class="section occasions-section" aria-labelledby="occasions-title">
      <div class="container-shell">
        <div class="section-heading">
          <p class="section-label">{{ t('home.occasions.label') }}</p>
          <h2 id="occasions-title" class="section-title">{{ t('home.occasions.title') }}</h2>
        </div>

        <div class="occasions-grid">
          <article v-for="occasion in occasions" :key="occasion.key" class="occasion-card">
            <div class="occasion-icon" :class="`occasion-icon-${occasion.icon}`" aria-hidden="true">
              <svg v-if="occasion.icon === 'cake'" width="24" height="24" viewBox="0 0 24 24" fill="none">
                <path d="M7 10C7 8.34315 8.34315 7 10 7H14C15.6569 7 17 8.34315 17 10V12H7V10Z" stroke="currentColor" stroke-width="1.5"/>
                <path d="M5 12H19V17C19 18.6569 17.6569 20 16 20H8C6.34315 20 5 18.6569 5 17V12Z" stroke="currentColor" stroke-width="1.5"/>
                <path d="M9 7V5M12 7V4M15 7V5" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
              </svg>
              <svg v-else-if="occasion.icon === 'heart'" width="24" height="24" viewBox="0 0 24 24" fill="none">
                <path d="M12 20.5L10.55 19.18C5.4 14.36 2 11.28 2 7.5C2 4.42 4.42 2 7.5 2C9.24 2 10.91 2.81 12 4.09C13.09 2.81 14.76 2 16.5 2C19.58 2 22 4.42 22 7.5C22 11.28 18.6 14.36 13.45 19.18L12 20.5Z" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round"/>
              </svg>
              <svg v-else-if="occasion.icon === 'thanks'" width="24" height="24" viewBox="0 0 24 24" fill="none">
                <path d="M12 3L13.9 8.1L19 10L13.9 11.9L12 17L10.1 11.9L5 10L10.1 8.1L12 3Z" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round"/>
                <path d="M18.5 14L19.35 16.15L21.5 17L19.35 17.85L18.5 20L17.65 17.85L15.5 17L17.65 16.15L18.5 14Z" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/>
              </svg>
              <svg v-else width="24" height="24" viewBox="0 0 24 24" fill="none">
                <path d="M12 21C16.9706 21 21 16.9706 21 12C21 7.02944 16.9706 3 12 3C7.02944 3 3 7.02944 3 12C3 16.9706 7.02944 21 12 21Z" stroke="currentColor" stroke-width="1.5"/>
                <path d="M8 13C8 13 9.5 15 12 15C14.5 15 16 13 16 13" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
                <path d="M9 9.5H9.01M15 9.5H15.01" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
              </svg>
            </div>
            <h3 class="occasion-title">{{ t(occasion.titleKey) }}</h3>
            <p class="occasion-text">{{ t(occasion.textKey) }}</p>
          </article>
        </div>

        <div class="occasions-cta">
          <p class="occasions-cta-text">{{ t('home.hero.note') }}</p>
          <RouterLink class="btn-primary" to="/creator">{{ t('home.hero.cta') }}</RouterLink>
        </div>
      </div>
    </section>
  </div>
</template>

<style scoped>
.home {
  overflow-x: clip;
}

/* HERO */
.hero {
  position: relative;
  padding: 1.1rem 0 1.25rem;
  background:
    radial-gradient(ellipse 60% 50% at 10% 10%, rgba(248, 230, 238, 0.9) 0%, rgba(251, 249, 255, 0) 100%),
    linear-gradient(180deg, #FBF8FD 0%, #FBF9FF 100%);
  border-bottom: 1px solid var(--color-border);
}

.hero-ambient {
  position: absolute;
  inset: 0;
  pointer-events: none;
  overflow: hidden;
}
.ambient {
  position: absolute;
  border-radius: 999px;
  filter: blur(2px);
}
.ambient-a {
  width: 220px;
  height: 220px;
  right: -40px;
  top: 20px;
  background: rgba(242, 169, 59, 0.1);
}
.ambient-b {
  width: 160px;
  height: 160px;
  left: 5%;
  bottom: 10px;
  background: rgba(200, 53, 107, 0.06);
}

.hero-inner {
  position: relative;
  display: grid;
  grid-template-columns: 1fr;
  gap: 1rem;
  align-items: center;
}

.hero-copy {
  max-width: 34rem;
  padding-top: 0.25rem;
}

.hero-eyebrow {
  margin: 0 0 0.7rem;
}

.hero-title {
  margin: 0;
  font-size: clamp(1.9rem, 7.2vw, 3.4rem);
  line-height: 1.18;
  letter-spacing: -0.02em;
  color: var(--color-ink);
  max-width: 10.5em;
  text-wrap: balance;
}

.hero-description {
  margin: 0.85rem 0 0;
  font-size: 1rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
  max-width: 30rem;
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.75rem;
  margin-top: 1.15rem;
}

.hero-cta {
  min-width: 160px;
}

.hero-secondary {
  min-width: 150px;
}

.hero-note {
  display: inline-flex;
  align-items: flex-start;
  gap: 0.6rem;
  margin: 1rem 0 0;
  font-size: 0.92rem;
  line-height: 1.7;
  color: var(--color-ink-muted);
}
.hero-note-dot {
  width: 8px;
  height: 8px;
  margin-top: 0.45rem;
  border-radius: 999px;
  background: var(--color-pine);
  flex-shrink: 0;
  box-shadow: 0 0 0 4px rgba(31, 111, 92, 0.1);
}

/* ENVELOPE */
.hero-visual {
  width: 100%;
  max-width: 420px;
  justify-self: center;
}

.envelope-caption {
  margin: 0 0 0.6rem;
  font-size: 0.8rem;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
  color: var(--color-ink-muted);
  text-align: center;
}

.envelope-scene {
  display: flex;
  flex-direction: column;
  align-items: center;
  width: 100%;
  padding: 0.5rem 0.25rem 0;
  border-radius: 20px;
  background: transparent;
  border: 2px solid transparent;
  cursor: pointer;
  transition: background-color 220ms ease;
}
.envelope-scene:hover {
  background: rgba(255, 255, 255, 0.5);
}
.envelope-scene:focus-visible {
  outline: 2px solid var(--color-berry);
  outline-offset: 4px;
}

.envelope-stage {
  position: relative;
  width: min(100%, 340px);
  height: 280px;
  display: block;
  overflow: hidden;
}

/* Letter */
.letter {
  position: absolute;
  left: 8%;
  right: 8%;
  bottom: 18px;
  height: 210px;
  z-index: 2;
  transform: translateY(58px);
  transition: transform 320ms cubic-bezier(0.2, 0.8, 0.2, 1);
  pointer-events: none;
}
.envelope-scene.is-open .letter {
  transform: translateY(-28px);
}

.letter-paper {
  display: flex;
  flex-direction: column;
  height: 100%;
  padding: 0.85rem 0.9rem 0.75rem;
  background: #FFFCFA;
  border: 1px solid #ECDDE5;
  border-radius: 10px;
  box-shadow: 0 8px 20px rgba(43, 27, 61, 0.08);
  overflow: hidden;
}

.letter-top {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 0.5rem;
  margin-bottom: 0.45rem;
}
.letter-label {
  display: block;
  font-size: 0.62rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--color-ink-muted);
  line-height: 1.4;
}
.letter-name {
  display: block;
  font-size: 0.86rem;
  font-weight: 600;
  color: var(--color-ink);
  line-height: 1.5;
  margin-top: 0.05rem;
}
.letter-stamp {
  width: 30px;
  height: 30px;
  border-radius: 8px;
  background: #FBF0F4;
  border: 1px solid #F0DDE6;
  color: var(--color-berry);
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}

.letter-message {
  display: block;
  font-size: 0.72rem;
  line-height: 1.7;
  color: #4F435A;
  margin-bottom: 0.55rem;
  flex: 1;
  overflow: hidden;
}

.letter-photos {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0.45rem;
  margin-top: auto;
}
.mini-photo {
  display: block;
  padding: 3px;
  background: #fff;
  border: 1px solid #EAE2EC;
  border-radius: 4px;
  box-shadow: 0 2px 6px rgba(43, 27, 61, 0.06);
}
.mini-photo-a {
  transform: rotate(-2.5deg);
}
.mini-photo-b {
  transform: rotate(2deg);
}
.mini-photo-inner {
  display: block;
  border-radius: 2px;
  overflow: hidden;
  aspect-ratio: 4 / 3;
  background: #F3EDF5;
}
.mini-photo-inner svg {
  width: 100%;
  height: 100%;
  display: block;
}

.letter-from {
  display: block;
  margin-top: 0.45rem;
  text-align: right;
}
.letter-from .letter-name {
  font-size: 0.78rem;
}

/* Envelope body */
.envelope {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  height: 175px;
  display: block;
  z-index: auto;
}

.envelope-back {
  position: absolute;
  inset: 0;
  background: #ECDDE5;
  border: 1px solid #DCC8D4;
  border-radius: 10px;
  box-shadow: 0 12px 28px rgba(43, 27, 61, 0.09);
  z-index: 1;
}

.envelope-pocket {
  position: absolute;
  inset: 0;
  z-index: 3;
  border-radius: 10px;
  overflow: hidden;
}
.envelope-pocket-left {
  position: absolute;
  left: 0;
  top: 0;
  width: 55%;
  height: 100%;
  background: #F3E8EE;
  clip-path: polygon(0 0, 100% 50%, 0 100%);
  border-right: 1px solid rgba(220, 200, 212, 0.4);
}
.envelope-pocket-right {
  position: absolute;
  right: 0;
  top: 0;
  width: 55%;
  height: 100%;
  background: #F0E4EB;
  clip-path: polygon(100% 0, 0 50%, 100% 100%);
}
.envelope-pocket-bottom {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  height: 62%;
  background: linear-gradient(180deg, #F6EEF2 0%, #EFE3EA 100%);
  clip-path: polygon(0 100%, 50% 18%, 100% 100%);
  border-top: 1px solid rgba(220, 200, 212, 0.6);
}

.envelope-flap {
  position: absolute;
  left: 0;
  right: 0;
  top: 0;
  height: 58%;
  transform-origin: top center;
  transform: rotateX(0deg);
  transition: transform 320ms cubic-bezier(0.2, 0.8, 0.2, 1);
  z-index: 5;
  transform-style: preserve-3d;
}
.envelope-scene.is-open .envelope-flap {
  transform: rotateX(170deg);
  z-index: 0;
}
.envelope-flap-inner {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, #EBD7E2 0%, #E4CDD9 100%);
  clip-path: polygon(0 0, 100% 0, 50% 100%);
  border-top-left-radius: 10px;
  border-top-right-radius: 10px;
  filter: drop-shadow(0 2px 2px rgba(43, 27, 61, 0.06));
}

.envelope-seal {
  position: absolute;
  left: 50%;
  top: 48%;
  width: 42px;
  height: 42px;
  margin-left: -21px;
  margin-top: -21px;
  border-radius: 999px;
  background: var(--color-berry);
  color: #fff;
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 6;
  box-shadow: 0 4px 10px rgba(200, 53, 107, 0.28);
  border: 3px solid #F5E9EE;
  transition: transform 260ms ease, opacity 260ms ease;
}
.envelope-scene.is-open .envelope-seal {
  transform: scale(0.85) translateY(8px);
  opacity: 0;
}

.envelope-action {
  display: inline-flex;
  align-items: center;
  gap: 0.5rem;
  margin-top: 24px;
  padding: 0.55rem 0.9rem;
  font-size: 0.88rem;
  font-weight: 600;
  color: var(--color-berry);
  background: #FBF2F6;
  border: 1px solid #F0DDE6;
  border-radius: 999px;
  transition: background-color 200ms ease, transform 200ms ease;
}
.envelope-scene:hover .envelope-action {
  background: #F7E8EE;
  transform: translateY(-1px);
}
.envelope-action-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
}

/* SECTIONS */
.section {
  padding: 3.5rem 0;
}
.section-heading {
  max-width: 40rem;
  margin-bottom: 2rem;
}
.section-title {
  margin: 0.7rem 0 0;
  font-size: clamp(1.7rem, 4.8vw, 2.6rem);
  line-height: 1.25;
  color: var(--color-ink);
  letter-spacing: -0.01em;
  text-wrap: balance;
}

/* HOW IT WORKS */
.how-section {
  background: var(--color-paper);
}
.steps-grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1rem;
}
.step-card {
  background: #FFFFFF;
  border: 1px solid var(--color-border);
  border-radius: 20px;
  padding: 1.5rem;
  box-shadow: 0 4px 14px rgba(43, 27, 61, 0.03);
  transition: transform 220ms ease, box-shadow 220ms ease, border-color 220ms ease;
}
.step-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 10px 24px rgba(43, 27, 61, 0.06);
  border-color: #D9CADF;
}
.step-number {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 52px;
  height: 36px;
  padding: 0 0.75rem;
  border-radius: 999px;
  background: #FBF0F4;
  color: var(--color-berry);
  font-size: 0.85rem;
  font-weight: 700;
  letter-spacing: 0.06em;
  margin-bottom: 1rem;
  border: 1px solid #F2DEE7;
}
.step-title {
  margin: 0 0 0.5rem;
  font-size: 1.2rem;
  line-height: 1.4;
  color: var(--color-ink);
}
.step-text {
  margin: 0;
  font-size: 0.98rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
  max-width: 28rem;
}

/* OCCASIONS */
.occasions-section {
  background: #F7F3F9;
  border-top: 1px solid var(--color-border);
  border-bottom: 1px solid var(--color-border);
}
.occasions-grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1rem;
}
.occasion-card {
  background: #FFFFFF;
  border: 1px solid var(--color-border);
  border-radius: 20px;
  padding: 1.4rem;
  transition: transform 220ms ease, box-shadow 220ms ease, border-color 220ms ease;
}
.occasion-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 10px 24px rgba(43, 27, 61, 0.06);
  border-color: #D9CADF;
}
.occasion-icon {
  width: 48px;
  height: 48px;
  border-radius: 14px;
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 1rem;
  border: 1px solid transparent;
}
.occasion-icon-cake {
  background: #FBF1E7;
  color: #A65D2A;
  border-color: #F3E3D2;
}
.occasion-icon-heart {
  background: #FBF0F4;
  color: var(--color-berry);
  border-color: #F2DEE7;
}
.occasion-icon-thanks {
  background: #F2F7F1;
  color: #55704D;
  border-color: #E3EBDF;
}
.occasion-icon-spark {
  background: #F3F1F8;
  color: #6A5A86;
  border-color: #E7E2EF;
}
.occasion-title {
  margin: 0 0 0.4rem;
  font-size: 1.15rem;
  line-height: 1.4;
  color: var(--color-ink);
}
.occasion-text {
  margin: 0;
  font-size: 0.96rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
}

.occasions-cta {
  margin-top: 2rem;
  padding: 1.25rem 1.25rem;
  background: #FFFFFF;
  border: 1px solid var(--color-border);
  border-radius: 18px;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 1rem;
}
.occasions-cta-text {
  margin: 0;
  font-size: 1rem;
  line-height: 1.7;
  color: var(--color-ink-muted);
}

/* RESPONSIVE */
@media (min-width: 768px) {
  .hero {
    padding: 2rem 0 2.25rem;
  }
  .hero-inner {
    grid-template-columns: minmax(0, 1.05fr) minmax(0, 0.95fr);
    gap: 1.5rem;
    align-items: center;
  }
  .hero-visual {
    justify-self: end;
  }
  .envelope-stage {
    height: 270px;
  }
  .steps-grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 1.25rem;
  }
  .occasions-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 1.25rem;
  }
  .occasions-cta {
    flex-direction: row;
    align-items: center;
    justify-content: space-between;
  }
}

@media (min-width: 1024px) {
  .hero {
    padding: 2.5rem 0 2.75rem;
    min-height: calc(100svh - 72px);
    display: flex;
    align-items: center;
  }
  .hero-inner {
    gap: 2rem;
  }
  .hero-description {
    font-size: 1.08rem;
  }
  .hero-visual {
    max-width: 440px;
  }
  .envelope-stage {
    width: min(100%, 380px);
    height: 290px;
  }
  .letter {
    height: 230px;
  }
  .letter-message {
    font-size: 0.76rem;
  }
  .occasions-grid {
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }
}

@media (max-width: 420px) {
  .hero {
    padding: 0.75rem 0 0.85rem;
  }
  .hero-copy {
    padding-top: 0;
  }
  .hero-eyebrow {
    margin-bottom: 0.5rem;
    font-size: 0.74rem;
  }
  .hero-title {
    font-size: 1.9rem;
    line-height: 1.16;
  }
  .hero-description {
    margin-top: 0.55rem;
    font-size: 0.93rem;
    line-height: 1.68;
    max-width: 22rem;
  }
  .hero-actions {
    margin-top: 0.8rem;
    gap: 0.6rem 0.9rem;
    align-items: center;
  }
  .hero-cta {
    min-height: 44px;
    padding: 0.72rem 1.1rem;
    font-size: 0.95rem;
  }
  .hero-secondary {
    min-height: 44px;
    padding: 0.6rem 0.25rem;
    font-size: 0.92rem;
    border-color: transparent;
    background: transparent;
    text-decoration: underline;
    text-underline-offset: 4px;
    text-decoration-color: #CFC3D8;
  }
  .hero-secondary:hover {
    background: transparent;
    border-color: transparent;
    color: var(--color-berry);
    transform: none;
  }
  .hero-note {
    margin-top: 0.65rem;
    font-size: 0.84rem;
    line-height: 1.6;
  }
  .hero-visual {
    max-width: 312px;
  }
  .envelope-caption {
    margin-bottom: 0.25rem;
    font-size: 0.72rem;
  }
  .envelope-stage {
    width: min(100%, 292px);
    height: 250px;
  }
  .envelope {
    height: 156px;
  }
  .letter {
    height: 190px;
    bottom: 14px;
  }
  .envelope-scene.is-open .letter {
    transform: translateY(-20px);
  }
  .letter-paper {
    padding: 0.7rem 0.72rem 0.6rem;
  }
  .letter-message {
    font-size: 0.67rem;
    line-height: 1.58;
    margin-bottom: 0.4rem;
  }
  .letter-name {
    font-size: 0.78rem;
  }
  .envelope-action {
    margin-top: 24px;
    padding: 0.48rem 0.8rem;
    font-size: 0.84rem;
  }
}

/* Very short phones */
@media (max-height: 740px) and (max-width: 480px) {
  .hero {
    padding-top: 0.6rem;
    padding-bottom: 0.85rem;
  }
  .hero-title {
    font-size: 1.85rem;
  }
  .hero-description {
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }
  .hero-note {
    margin-top: 0.6rem;
  }
  .envelope-stage {
    height: 246px;
  }
  .envelope {
    height: 154px;
  }
  .letter {
    height: 188px;
  }
}

@media (prefers-reduced-motion: reduce) {
  .step-card,
  .occasion-card,
  .envelope-scene,
  .envelope-action,
  .letter,
  .envelope-flap,
  .envelope-seal {
    transition: none !important;
  }
}
</style>
