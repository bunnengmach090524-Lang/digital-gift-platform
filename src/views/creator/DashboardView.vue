<script setup>
import { ref, onMounted } from 'vue'
import { useI18n } from 'vue-i18n'
import { RouterLink, useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'
import { useUserStore } from '@/stores/user'

const { t } = useI18n()
const router = useRouter()
const userStore = useUserStore()

const gifts = ref([])
const loading = ref(true)
const errorMsg = ref('')
const noticeMsg = ref('')
const deletingId = ref(null)
const actionId = ref(null)
const copiedId = ref(null)

async function loadGifts() {
  loading.value = true
  errorMsg.value = ''
  try {
    const userId = userStore.userId
    if (!userId) {
      gifts.value = []
      return
    }

    const { data, error } = await supabase
      .from('gifts')
      .select('id, recipient_name, sender_name, status, privacy, slug, created_at, updated_at')
      .eq('owner_id', userId)
      .order('updated_at', { ascending: false })

    if (error) throw error
    gifts.value = data || []
  } catch (err) {
    console.error('Error loading gifts:', err)
    errorMsg.value = t('dashboard.loadError')
  } finally {
    loading.value = false
  }
}

function openGift(gift) {
  router.push({ name: 'creator-edit', params: { id: gift.id } })
}

function editGift(gift) {
  router.push({ name: 'creator-edit', params: { id: gift.id } })
}

function shareUrl(gift) {
  return `${window.location.origin}/g/${gift.slug}`
}

async function copyLink(gift) {
  errorMsg.value = ''
  noticeMsg.value = ''
  try {
    const url = shareUrl(gift)
    if (navigator.clipboard?.writeText) {
      await navigator.clipboard.writeText(url)
    } else {
      const ta = document.createElement('textarea')
      ta.value = url
      ta.setAttribute('readonly', '')
      ta.style.position = 'absolute'
      ta.style.left = '-9999px'
      document.body.appendChild(ta)
      ta.select()
      document.execCommand('copy')
      document.body.removeChild(ta)
    }
    copiedId.value = gift.id
    noticeMsg.value = t('dashboard.copySuccess')
    window.setTimeout(() => {
      if (copiedId.value === gift.id) copiedId.value = null
    }, 2000)
  } catch (err) {
    console.error('Error copying link:', err)
    errorMsg.value = t('dashboard.copyError')
  }
}

async function publishGift(gift) {
  errorMsg.value = ''
  noticeMsg.value = ''
  actionId.value = gift.id
  try {
    const userId = userStore.userId
    const { data, error } = await supabase
      .from('gifts')
      .update({ privacy: 'public', status: 'published' })
      .eq('id', gift.id)
      .eq('owner_id', userId)
      .select('id, status, privacy')
      .single()

    if (error) throw error
    gift.status = data.status
    gift.privacy = data.privacy
    noticeMsg.value = t('dashboard.publishSuccess')
  } catch (err) {
    console.error('Error publishing gift:', err)
    errorMsg.value = t('dashboard.publishError')
  } finally {
    actionId.value = null
  }
}

async function unpublishGift(gift) {
  errorMsg.value = ''
  noticeMsg.value = ''
  actionId.value = gift.id
  try {
    const userId = userStore.userId
    const { data, error } = await supabase
      .from('gifts')
      .update({ status: 'draft' })
      .eq('id', gift.id)
      .eq('owner_id', userId)
      .select('id, status, privacy')
      .single()

    if (error) throw error
    gift.status = data.status
    gift.privacy = data.privacy
    noticeMsg.value = t('dashboard.unpublishSuccess')
  } catch (err) {
    console.error('Error unpublishing gift:', err)
    errorMsg.value = t('dashboard.unpublishError')
  } finally {
    actionId.value = null
  }
}

async function deleteGift(gift) {
  const confirmed = window.confirm(t('dashboard.deleteConfirm'))
  if (!confirmed) return

  deletingId.value = gift.id
  errorMsg.value = ''
  noticeMsg.value = ''
  try {
    const userId = userStore.userId
    const { error } = await supabase
      .from('gifts')
      .delete()
      .eq('id', gift.id)
      .eq('owner_id', userId)

    if (error) throw error
    gifts.value = gifts.value.filter((g) => g.id !== gift.id)
  } catch (err) {
    console.error('Error deleting gift:', err)
    errorMsg.value = t('dashboard.deleteError')
  } finally {
    deletingId.value = null
  }
}

function formatDate(value) {
  if (!value) return ''
  try {
    return new Date(value).toLocaleDateString()
  } catch {
    return ''
  }
}

onMounted(loadGifts)
</script>

<template>
  <div class="page">
    <div class="container-shell page-inner">
      <div class="page-header">
        <div>
          <p class="section-label">{{ t('brand.name') }}</p>
          <h1 class="page-title">{{ t('dashboard.title') }}</h1>
          <p class="page-subtitle">{{ t('dashboard.subtitle') }}</p>
        </div>
        <RouterLink class="btn-primary" to="/creator">{{ t('dashboard.newGift') }}</RouterLink>
      </div>

      <p v-if="errorMsg" class="status-message status-error" role="alert">{{ errorMsg }}</p>
      <p v-if="noticeMsg" class="status-message status-success" role="status">{{ noticeMsg }}</p>
      <p v-if="loading" class="status-message status-info" role="status">{{ t('dashboard.loading') }}</p>

      <div v-if="!loading" class="grid">
        <article class="surface-card new-card">
          <div class="new-card-icon" aria-hidden="true">
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none">
              <path d="M12 5V19M5 12H19" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"/>
            </svg>
          </div>
          <h2 class="card-title">{{ t('dashboard.newGift') }}</h2>
          <p class="card-text">{{ t('dashboard.newGiftText') }}</p>
          <RouterLink class="btn-secondary new-card-btn" to="/creator">{{ t('nav.createGift') }}</RouterLink>
        </article>

        <article v-if="gifts.length === 0" class="surface-card empty-card">
          <div class="empty-icon" aria-hidden="true">
            <svg width="28" height="28" viewBox="0 0 24 24" fill="none">
              <path d="M3 7.5C3 5.84315 4.34315 4.5 6 4.5H18C19.6569 4.5 21 5.84315 21 7.5V16.5C21 18.1569 19.6569 19.5 18 19.5H6C4.34315 19.5 3 18.1569 3 16.5V7.5Z" stroke="currentColor" stroke-width="1.5"/>
              <path d="M3.5 7L10.4 12.55C11.3444 13.3096 12.6556 13.3096 13.6 12.55L20.5 7" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
            </svg>
          </div>
          <h2 class="card-title">{{ t('dashboard.emptyTitle') }}</h2>
          <p class="card-text">{{ t('dashboard.emptyText') }}</p>
        </article>

        <article
          v-for="gift in gifts"
          :key="gift.id"
          class="surface-card gift-card"
        >
          <div class="gift-card-top">
            <span class="status-pill" :class="`status-pill-${gift.status || 'draft'}`">
              {{ t(`dashboard.status.${gift.status || 'draft'}`) }}
            </span>
            <span v-if="gift.updated_at" class="gift-date">{{ formatDate(gift.updated_at) }}</span>
          </div>

          <h2 class="card-title">{{ gift.recipient_name || t('dashboard.untitled') }}</h2>
          <p class="card-text">
            <span class="meta-label">{{ t('dashboard.for') }}</span>
            {{ gift.recipient_name || t('dashboard.untitled') }}
          </p>
          <p class="card-text meta-line">
            <span class="meta-label">{{ t('dashboard.from') }}</span>
            {{ gift.sender_name || '—' }}
          </p>

          <p v-if="gift.status === 'published'" class="share-url" :title="shareUrl(gift)">
            {{ shareUrl(gift) }}
          </p>

          <div class="card-actions">
            <button type="button" class="btn-secondary btn-small" @click="openGift(gift)">
              {{ t('dashboard.open') }}
            </button>
            <button type="button" class="btn-ghost btn-small" @click="editGift(gift)">
              {{ t('dashboard.edit') }}
            </button>

            <button
              v-if="gift.status !== 'published'"
              type="button"
              class="btn-secondary btn-small"
              :disabled="actionId === gift.id"
              @click="publishGift(gift)"
            >
              {{ actionId === gift.id ? t('common.loading') : t('dashboard.publish') }}
            </button>

            <button
              v-else
              type="button"
              class="btn-ghost btn-small"
              :disabled="actionId === gift.id"
              @click="unpublishGift(gift)"
            >
              {{ actionId === gift.id ? t('common.loading') : t('dashboard.unpublish') }}
            </button>

            <button
              v-if="gift.status === 'published'"
              type="button"
              class="btn-secondary btn-small"
              @click="copyLink(gift)"
            >
              {{ copiedId === gift.id ? t('dashboard.copied') : t('dashboard.copyLink') }}
            </button>

            <button
              type="button"
              class="btn-ghost btn-small btn-danger"
              :disabled="deletingId === gift.id"
              @click="deleteGift(gift)"
            >
              {{ deletingId === gift.id ? t('common.loading') : t('dashboard.delete') }}
            </button>
          </div>
        </article>
      </div>
    </div>
  </div>
</template>

<style scoped>
.page {
  padding: 2rem 0 3rem;
}
.page-inner {
  display: flex;
  flex-direction: column;
  gap: 1.75rem;
}
.page-header {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 1rem;
}
.page-title {
  margin: 0.6rem 0 0;
  font-size: clamp(1.9rem, 5vw, 2.8rem);
  line-height: 1.2;
  color: var(--color-ink);
}
.page-subtitle {
  margin: 0.7rem 0 0;
  font-size: 1rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
  max-width: 34rem;
}
.grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1rem;
}
.new-card,
.empty-card,
.gift-card {
  padding: 1.5rem;
}
.new-card-icon,
.empty-icon {
  width: 52px;
  height: 52px;
  border-radius: 16px;
  background: #FBF0F4;
  border: 1px solid #F2DEE7;
  color: var(--color-berry);
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 1rem;
}
.card-title {
  margin: 0;
  font-size: 1.25rem;
  line-height: 1.35;
  color: var(--color-ink);
}
.card-text {
  margin: 0.6rem 0 0;
  font-size: 0.96rem;
  line-height: 1.75;
  color: var(--color-ink-muted);
  max-width: 28rem;
}
.meta-line {
  margin-top: 0.25rem;
}
.meta-label {
  font-weight: 600;
  color: var(--color-ink);
  margin-right: 0.35rem;
}
.share-url {
  margin: 0.9rem 0 0;
  font-size: 0.82rem;
  line-height: 1.6;
  color: var(--color-ink-muted);
  word-break: break-all;
}
.new-card-btn {
  margin-top: 1.25rem;
}
.empty-card {
  background: #FCFAFE;
}
.gift-card-top {
  margin-bottom: 1rem;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  flex-wrap: wrap;
}
.gift-date {
  font-size: 0.82rem;
  color: var(--color-ink-muted);
}
.card-actions {
  margin-top: 1.25rem;
  display: flex;
  align-items: center;
  gap: 0.5rem;
  flex-wrap: wrap;
}
.btn-small {
  padding: 0.55rem 0.9rem;
  font-size: 0.88rem;
  min-height: 38px;
}
.btn-danger {
  color: #8C2F2F;
}
.btn-danger:hover {
  background: #FFF6F6;
  color: #8C2F2F;
}
.status-message {
  margin: 0;
  padding: 0.8rem 0.9rem;
  border-radius: 12px;
  font-size: 0.92rem;
  line-height: 1.65;
}
.status-error {
  background: #FFF6F6;
  border: 1px solid #F2D7D7;
  color: #8C2F2F;
}
.status-success {
  background: #F4F8F6;
  border: 1px solid #D7E8E1;
  color: #2F5F52;
}
.status-info {
  background: #F7F4FA;
  border: 1px solid #E6DFEC;
  color: var(--color-ink-muted);
}

@media (min-width: 768px) {
  .page-header {
    flex-direction: row;
    justify-content: space-between;
    align-items: flex-end;
  }
  .grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 1.25rem;
  }
}
@media (min-width: 1024px) {
  .grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
}
</style>
