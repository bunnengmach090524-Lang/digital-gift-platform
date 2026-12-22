<script setup>
import { ref, watch, computed } from 'vue'
import { useRoute } from 'vue-router'
import { useI18n } from 'vue-i18n'
import { useUserStore } from './stores/user'

const userStore = useUserStore()
const route = useRoute()
const { locale, t } = useI18n()
const mobileOpen = ref(false)
const isShareRoute = computed(() => route.name === 'shared-gift')

const languages = [
  { code: 'en', label: 'English' },
  { code: 'km', label: 'ភាសាខ្មែរ' },
  { code: 'zh', label: '中文' },
  { code: 'fr', label: 'Français' },
]

watch(locale, (value) => {
  if (typeof window !== 'undefined') {
    window.localStorage.setItem('gm_locale', value)
  }
  document.documentElement.lang = value
})

// Set initial lang attribute
if (typeof document !== 'undefined') {
  document.documentElement.lang = locale.value
}

watch(
  () => route.fullPath,
  () => {
    mobileOpen.value = false
  },
)

function onLocaleChange(event) {
  locale.value = event.target.value
}
</script>

<template>
  <div class="app-shell">
    <a v-if="!isShareRoute" class="skip-link" href="#main-content">{{ t('common.backHome') }}</a>

    <header v-if="!isShareRoute" class="site-header">
      <div class="container-shell header-inner">
        <RouterLink class="brand" to="/" :aria-label="t('brand.name')">
          <span class="brand-mark" aria-hidden="true">
            <svg width="28" height="28" viewBox="0 0 24 24" fill="none">
              <path
                d="M3 7.5C3 5.84315 4.34315 4.5 6 4.5H18C19.6569 4.5 21 5.84315 21 7.5V16.5C21 18.1569 19.6569 19.5 18 19.5H6C4.34315 19.5 3 18.1569 3 16.5V7.5Z"
                stroke="currentColor"
                stroke-width="1.5"
              />
              <path
                d="M3.5 7L10.4 12.55C11.3444 13.3096 12.6556 13.3096 13.6 12.55L20.5 7"
                stroke="currentColor"
                stroke-width="1.5"
                stroke-linecap="round"
              />
              <path
                d="M12 9.2C11.2 8.1 9.6 7.9 8.7 8.8C7.8 9.7 7.9 11.2 8.9 12.1L12 15L15.1 12.1C16.1 11.2 16.2 9.7 15.3 8.8C14.4 7.9 12.8 8.1 12 9.2Z"
                fill="currentColor"
                fill-opacity="0.18"
                stroke="currentColor"
                stroke-width="1.1"
                stroke-linejoin="round"
              />
            </svg>
          </span>
          <span class="brand-name">{{ t('brand.name') }}</span>
        </RouterLink>

        <button
          class="menu-toggle"
          type="button"
          :aria-expanded="mobileOpen ? 'true' : 'false'"
          aria-controls="site-nav"
          @click="mobileOpen = !mobileOpen"
        >
          <span class="sr-only">{{ mobileOpen ? t('nav.closeMenu') : t('nav.openMenu') }}</span>
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" aria-hidden="true">
            <path
              v-if="!mobileOpen"
              d="M4 7H20M4 12H20M4 17H20"
              stroke="currentColor"
              stroke-width="1.6"
              stroke-linecap="round"
            />
            <path
              v-else
              d="M6 6L18 18M18 6L6 18"
              stroke="currentColor"
              stroke-width="1.6"
              stroke-linecap="round"
            />
          </svg>
        </button>

        <nav
          id="site-nav"
          class="site-nav"
          :class="{ 'is-open': mobileOpen }"
          :aria-label="t('nav.mainNav')"
        >
          <div class="nav-links">
            <RouterLink class="nav-link" to="/">{{ t('nav.home') }}</RouterLink>
            <RouterLink v-if="userStore.isLoggedIn" class="nav-link" to="/dashboard">
              {{ t('nav.dashboard') }}
            </RouterLink>
          </div>

          <div class="nav-actions">
            <label class="locale-picker">
              <span class="locale-label">{{ t('nav.language') }}</span>
              <select class="locale-select" :value="locale" @change="onLocaleChange">
                <option v-for="lang in languages" :key="lang.code" :value="lang.code">
                  {{ lang.label }}
                </option>
              </select>
            </label>

            <RouterLink v-if="!userStore.isLoggedIn" class="btn-ghost auth-link" to="/login">
              {{ t('nav.login') }}
            </RouterLink>
            <button
              v-else
              type="button"
              class="btn-ghost auth-link"
              @click="userStore.logout()"
            >
              {{ t('nav.logout') }}
            </button>

            <RouterLink class="btn-primary nav-cta" to="/creator">
              {{ t('nav.createGift') }}
            </RouterLink>
          </div>
        </nav>
      </div>
    </header>

    <main id="main-content" class="site-main" :class="{ 'site-main-share': isShareRoute }" tabindex="-1">
      <RouterView v-slot="{ Component }">
        <Transition name="page-fade" mode="out-in">
          <component :is="Component" :key="route.path" />
        </Transition>
      </RouterView>
    </main>

    <footer v-if="!isShareRoute" class="site-footer">
      <div class="container-shell footer-inner">
        <div class="footer-brand">
          <div class="footer-brand-name">
            <span class="brand-mark small" aria-hidden="true">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none">
                <path
                  d="M3 7.5C3 5.84315 4.34315 4.5 6 4.5H18C19.6569 4.5 21 5.84315 21 7.5V16.5C21 18.1569 19.6569 19.5 18 19.5H6C4.34315 19.5 3 18.1569 3 16.5V7.5Z"
                  stroke="currentColor"
                  stroke-width="1.5"
                />
                <path
                  d="M3.5 7L10.4 12.55C11.3444 13.3096 12.6556 13.3096 13.6 12.55L20.5 7"
                  stroke="currentColor"
                  stroke-width="1.5"
                  stroke-linecap="round"
                />
              </svg>
            </span>
            <span>{{ t('brand.name') }}</span>
          </div>
          <p class="footer-tagline">{{ t('footer.tagline') }}</p>
          <p class="footer-note">{{ t('footer.note') }}</p>
        </div>

        <div class="footer-col">
          <p class="footer-heading">{{ t('footer.links') }}</p>
          <ul class="footer-links">
            <li><RouterLink class="footer-link" to="/">{{ t('nav.home') }}</RouterLink></li>
            <li><RouterLink class="footer-link" to="/creator">{{ t('nav.createGift') }}</RouterLink></li>
            <li v-if="!userStore.isLoggedIn">
              <RouterLink class="footer-link" to="/login">{{ t('nav.login') }}</RouterLink>
            </li>
          </ul>
        </div>

        <div class="footer-col">
          <p class="footer-heading">{{ t('footer.language') }}</p>
          <label class="locale-picker footer-locale">
            <span class="sr-only">{{ t('nav.language') }}</span>
            <select class="locale-select" :value="locale" @change="onLocaleChange">
              <option v-for="lang in languages" :key="lang.code" :value="lang.code">
                {{ lang.label }}
              </option>
            </select>
          </label>
        </div>
      </div>
      <div class="container-shell footer-bottom">
        <p>{{ t('footer.copyright', { year: new Date().getFullYear() }) }}</p>
      </div>
    </footer>
  </div>
</template>

<style scoped>
.app-shell {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: var(--color-paper);
  color: var(--color-ink);
}

.site-header {
  position: sticky;
  top: 0;
  z-index: 50;
  background: rgba(251, 249, 255, 0.94);
  backdrop-filter: blur(10px);
  border-bottom: 1px solid rgba(230, 223, 236, 0.9);
}

.header-inner {
  min-height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
  padding-block: 0.75rem;
}

.brand {
  display: inline-flex;
  align-items: center;
  gap: 0.7rem;
  color: var(--color-ink);
  text-decoration: none;
  flex-shrink: 0;
  z-index: 2;
}
.brand-mark {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 42px;
  height: 42px;
  border-radius: 14px;
  background: #F8EFF4;
  color: var(--color-berry);
  border: 1px solid #F0DDE6;
  flex-shrink: 0;
}
.brand-mark.small {
  width: 36px;
  height: 36px;
  border-radius: 12px;
}
.brand-name {
  font-size: 1.25rem;
  font-weight: 700;
  line-height: 1.2;
  letter-spacing: -0.01em;
  white-space: nowrap;
}

.menu-toggle {
  display: none;
  width: 46px;
  height: 46px;
  align-items: center;
  justify-content: center;
  border-radius: 12px;
  border: 1px solid var(--color-border-strong);
  background: #fff;
  color: var(--color-ink);
  margin-left: auto;
}
.menu-toggle:hover {
  background: var(--color-paper-warm);
  border-color: #BBAEC7;
}

.site-nav {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1.25rem;
  flex: 1;
}

.nav-links {
  display: flex;
  align-items: center;
  gap: 0.25rem;
}

.nav-link {
  display: inline-flex;
  align-items: center;
  padding: 0.625rem 0.85rem;
  border-radius: 10px;
  font-size: 0.95rem;
  font-weight: 500;
  color: var(--color-ink-muted);
  transition: color 180ms ease, background-color 180ms ease;
  white-space: nowrap;
}
.nav-link:hover {
  color: var(--color-ink);
  background: var(--color-paper-warm);
}
.nav-link.router-link-active {
  color: var(--color-berry);
  background: #FBF0F4;
  font-weight: 600;
}

.nav-actions {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  margin-left: auto;
}

.locale-picker {
  display: inline-flex;
  align-items: center;
  gap: 0.55rem;
}
.locale-label {
  font-size: 0.875rem;
  font-weight: 500;
  color: var(--color-ink-muted);
  white-space: nowrap;
}
.locale-select {
  min-height: 42px;
  padding: 0.5rem 2rem 0.5rem 0.75rem;
  border-radius: 10px;
  border: 1px solid var(--color-border-strong);
  background-color: #fff;
  color: var(--color-ink);
  font-size: 0.92rem;
  line-height: 1.4;
  appearance: none;
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%235A4D66' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpolyline points='6 9 12 15 18 9'/%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: right 0.65rem center;
  cursor: pointer;
  transition: border-color 180ms ease, box-shadow 180ms ease;
}
.locale-select:hover {
  border-color: #A99BB5;
}
.locale-select:focus {
  outline: none;
  border-color: var(--color-berry);
  box-shadow: 0 0 0 4px rgba(200, 53, 107, 0.1);
}

.auth-link {
  white-space: nowrap;
}
.nav-cta {
  padding: 0.75rem 1.25rem;
  font-size: 0.95rem;
}

.site-main {
  flex: 1;
  display: flex;
  flex-direction: column;
}
.site-main:focus {
  outline: none;
}

/* Footer */
.site-footer {
  border-top: 1px solid var(--color-border);
  background: #F7F4FA;
  padding-top: 2.5rem;
  margin-top: auto;
}
.footer-inner {
  display: grid;
  grid-template-columns: minmax(0, 1.2fr) minmax(0, 0.5fr) minmax(0, 0.7fr);
  gap: 2rem;
  align-items: start;
  padding-bottom: 2rem;
}
.footer-brand-name {
  display: inline-flex;
  align-items: center;
  gap: 0.65rem;
  font-size: 1.1rem;
  font-weight: 700;
  color: var(--color-ink);
  margin-bottom: 0.75rem;
}
.footer-tagline {
  font-size: 1rem;
  color: var(--color-ink);
  font-weight: 500;
  margin: 0 0 0.35rem;
  line-height: 1.6;
}
.footer-note {
  font-size: 0.9375rem;
  color: var(--color-ink-muted);
  margin: 0;
  line-height: 1.7;
  max-width: 28rem;
}
.footer-heading {
  font-size: 0.8125rem;
  font-weight: 700;
  letter-spacing: 0.1em;
  text-transform: uppercase;
  color: var(--color-ink-muted);
  margin: 0 0 0.9rem;
}
.footer-links {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 0.55rem;
}
.footer-link {
  color: var(--color-ink);
  font-size: 0.95rem;
  line-height: 1.6;
  transition: color 180ms ease;
}
.footer-link:hover {
  color: var(--color-berry);
  text-decoration: underline;
  text-underline-offset: 3px;
}
.footer-locale .locale-select {
  min-width: 160px;
  width: 100%;
  max-width: 220px;
}
.footer-bottom {
  border-top: 1px solid var(--color-border);
  padding-block: 1rem 1.5rem;
  font-size: 0.875rem;
  color: var(--color-ink-muted);
}
.footer-bottom p {
  margin: 0;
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

@media (max-width: 980px) {
  .menu-toggle {
    display: inline-flex;
  }
  .site-nav {
    display: none;
    position: absolute;
    top: calc(100% + 1px);
    left: 0;
    right: 0;
    flex-direction: column;
    align-items: stretch;
    gap: 1rem;
    padding: 1rem 1rem 1.25rem;
    background: rgba(251, 249, 255, 0.98);
    border-bottom: 1px solid var(--color-border);
    box-shadow: 0 16px 30px rgba(43, 27, 61, 0.06);
  }
  .site-nav.is-open {
    display: flex;
  }
  .nav-links {
    flex-direction: column;
    align-items: stretch;
  }
  .nav-link {
    padding: 0.8rem 0.5rem;
  }
  .nav-actions {
    flex-direction: column;
    align-items: stretch;
    margin-left: 0;
    padding-top: 0.5rem;
    border-top: 1px solid var(--color-border);
  }
  .locale-picker {
    justify-content: space-between;
  }
  .locale-select {
    flex: 1;
    max-width: 220px;
  }
  .auth-link,
  .nav-cta {
    width: 100%;
  }
  .footer-inner {
    grid-template-columns: 1fr;
    gap: 1.75rem;
  }
}

@media (min-width: 981px) {
  .site-nav {
    display: flex !important;
  }
}
</style>
