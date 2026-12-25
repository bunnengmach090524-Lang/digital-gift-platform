<script setup>
import { ref, computed, onMounted, onBeforeUnmount, watch } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRoute, useRouter } from 'vue-router'
import { supabase } from '@/lib/supabase'
import { useUserStore } from '@/stores/user'

const { t } = useI18n()
const route = useRoute()
const router = useRouter()
const userStore = useUserStore()

const recipientName = ref('')
const senderName = ref('')
const message = ref('')
const messageTextarea = ref(null)

const saving = ref(false)
const loadingGift = ref(false)
const errorMsg = ref('')
const successMsg = ref('')

const giftId = ref(null)
const messageId = ref(null)

// --- Letter stats (Intl.Segmenter, Khmer-safe) ---
let wordSegmenter = null
let graphemeSegmenter = null

function getWordSegmenter() {
  if (!wordSegmenter && typeof Intl !== 'undefined' && Intl.Segmenter) {
    wordSegmenter = new Intl.Segmenter('en', { granularity: 'word' })
  }
  return wordSegmenter
}

function getGraphemeSegmenter() {
  if (!graphemeSegmenter && typeof Intl !== 'undefined' && Intl.Segmenter) {
    graphemeSegmenter = new Intl.Segmenter('en', { granularity: 'grapheme' })
  }
  return graphemeSegmenter
}

function countMessageStats(text) {
  const fallback = () => {
    const trimmed = text.trim()
    const words = trimmed ? trimmed.split(/\s+/).length : 0
    return { words, chars: Array.from(text).length }
  }
  if (typeof Intl === 'undefined' || !Intl.Segmenter) return fallback()
  const wordSeg = getWordSegmenter()
  const graphemeSeg = getGraphemeSegmenter()
  if (!wordSeg || !graphemeSeg) return fallback()
  let words = 0
  for (const s of wordSeg.segment(text)) {
    if (!/\s/.test(s.segment)) words++
  }
  let chars = 0
  for (const s of graphemeSeg.segment(text)) chars++
  return { words, chars }
}

const messageStats = computed(() => countMessageStats(message.value))

// --- Unsaved-changes tracking ---
const baseline = ref(null)

function setBaseline() {
  baseline.value = {
    recipient: recipientName.value,
    sender: senderName.value,
    message: message.value,
  }
}

const hasUnsavedChanges = computed(() => {
  if (!baseline.value) return false
  return (
    recipientName.value !== baseline.value.recipient ||
    senderName.value !== baseline.value.sender ||
    message.value !== baseline.value.message
  )
})

watch(hasUnsavedChanges, (dirty) => {
  if (dirty) {
    successMsg.value = ''
    errorMsg.value = ''
  }
})

// Auto-grow the message textarea with its content.
function autoResizeMessage() {
  const el = messageTextarea.value
  if (!el) return
  el.style.height = 'auto'
  el.style.height = el.scrollHeight + 'px'
}

const isEditing = computed(() => !!route.params.id)

const canSave = computed(() => {
  return (
    !saving.value &&
    !loadingGift.value &&
    recipientName.value.trim().length > 0 &&
    senderName.value.trim().length > 0 &&
    message.value.trim().length > 0
  )
})

function makeSlug() {
  // Long, cryptographically random slug (>= 32 chars) for private-by-link sharing.
  if (typeof crypto !== 'undefined' && typeof crypto.getRandomValues === 'function') {
    const bytes = new Uint8Array(24)
    crypto.getRandomValues(bytes)
    const hex = Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('')
    return `g-${hex}` // 50 chars
  }
  // Fallback (should be rare): combine multiple random values.
  const a = Math.random().toString(36).slice(2)
  const b = Math.random().toString(36).slice(2)
  const c = Math.random().toString(36).slice(2)
  return `g-${(a + b + c).slice(0, 40)}`
}

function clearNotices() {
  errorMsg.value = ''
  successMsg.value = ''
}

async function loadGift(id) {
  loadingGift.value = true
  clearNotices()
  try {
    const userId = userStore.userId
    if (!userId) {
      errorMsg.value = t('creator.signInRequired')
      return
    }

    const { data: gift, error: giftError } = await supabase
      .from('gifts')
      .select('id, owner_id, recipient_name, sender_name, status')
      .eq('id', id)
      .eq('owner_id', userId)
      .single()

    if (giftError || !gift) {
      console.error('Error loading gift:', giftError)
      errorMsg.value = t('creator.loadError')
      return
    }

    giftId.value = gift.id
    recipientName.value = gift.recipient_name || ''
    senderName.value = gift.sender_name || ''

    const { data: messages, error: msgError } = await supabase
      .from('gift_messages')
      .select('id, content, recipient_name, sender_name')
      .eq('gift_id', gift.id)
      .order('created_at', { ascending: true })
      .limit(1)

    if (msgError) {
      console.error('Error loading gift message:', msgError)
      // Gift loaded; message can still be edited/created on save.
    } else if (messages && messages.length > 0) {
      messageId.value = messages[0].id
      message.value = messages[0].content || ''
      // Prefer message names if present, fall back to gift names.
      if (!recipientName.value) recipientName.value = messages[0].recipient_name || ''
      if (!senderName.value) senderName.value = messages[0].sender_name || ''
    }
    setBaseline()
  } finally {
    loadingGift.value = false
  }
}

async function saveDraft() {
  clearNotices()

  const recipient = recipientName.value.trim()
  const sender = senderName.value.trim()
  const content = message.value.trim()

  if (!recipient || !sender || !content) {
    errorMsg.value = t('creator.validationRequired')
    return
  }

  const userId = userStore.userId
  if (!userId) {
    errorMsg.value = t('creator.signInRequired')
    return
  }

  saving.value = true
  try {
    if (giftId.value) {
      // Update existing gift. Do NOT silently change publish status/privacy.
      const { error: updateGiftError } = await supabase
        .from('gifts')
        .update({
          recipient_name: recipient,
          sender_name: sender,
        })
        .eq('id', giftId.value)
        .eq('owner_id', userId)

      if (updateGiftError) throw updateGiftError

      if (messageId.value) {
        const { error: updateMsgError } = await supabase
          .from('gift_messages')
          .update({
            recipient_name: recipient,
            sender_name: sender,
            content,
          })
          .eq('id', messageId.value)
          .eq('gift_id', giftId.value)

        if (updateMsgError) throw updateMsgError
      } else {
        const { data: insertedMsg, error: insertMsgError } = await supabase
          .from('gift_messages')
          .insert({
            gift_id: giftId.value,
            recipient_name: recipient,
            sender_name: sender,
            content,
          })
          .select('id')
          .single()

        if (insertMsgError) throw insertMsgError
        messageId.value = insertedMsg.id
      }

      setBaseline()
      successMsg.value = t('creator.saveSuccess')
      return
    }

    // Create new draft.
    const slug = makeSlug()
    const { data: newGift, error: giftError } = await supabase
      .from('gifts')
      .insert({
        owner_id: userId,
        slug,
        recipient_name: recipient,
        sender_name: sender,
        status: 'draft',
      })
      .select('id')
      .single()

    if (giftError || !newGift) {
      throw giftError || new Error('Gift insert failed')
    }

    const { data: newMessage, error: messageError } = await supabase
      .from('gift_messages')
      .insert({
        gift_id: newGift.id,
        recipient_name: recipient,
        sender_name: sender,
        content,
      })
      .select('id')
      .single()

    if (messageError) {
      // Roll back the gift if the message could not be saved.
      const { error: rollbackError } = await supabase
        .from('gifts')
        .delete()
        .eq('id', newGift.id)
        .eq('owner_id', userId)

      if (rollbackError) {
        console.error('Rollback failed after message insert error:', rollbackError)
      }
      throw messageError
    }

    giftId.value = newGift.id
    messageId.value = newMessage.id
    setBaseline()
    successMsg.value = t('creator.saveSuccess')

    // Move to the edit URL so further saves update the same draft.
    router.replace({ name: 'creator-edit', params: { id: newGift.id } })
  } catch (err) {
    console.error('Error saving draft:', err)
    errorMsg.value = t('creator.saveError')
  } finally {
    saving.value = false
  }
}

function beforeUnloadHandler(e) {
  if (hasUnsavedChanges.value) {
    e.preventDefault()
    e.returnValue = t('creator.unsavedChanges')
  }
}

onMounted(() => {
  window.addEventListener('beforeunload', beforeUnloadHandler)
  if (route.params.id) {
    loadGift(route.params.id)
  } else {
    setBaseline()
  }
  autoResizeMessage()
})

onBeforeUnmount(() => {
  window.removeEventListener('beforeunload', beforeUnloadHandler)
})

watch(
  () => route.params.id,
  (id, oldId) => {
    if (id && id !== oldId) {
      loadGift(id)
    }
    if (!id && oldId) {
      giftId.value = null
      messageId.value = null
      recipientName.value = ''
      senderName.value = ''
      message.value = ''
      clearNotices()
      setBaseline()
    }
  },
)

watch(() => message.value, autoResizeMessage)
</script>

<template>
  <div class="page">
    <div class="container-shell page-inner">
      <div class="page-header">
        <div>
          <p class="section-label">{{ t('brand.name') }}</p>
          <h1 class="page-title">{{ t('creator.title') }}</h1>
          <p class="page-subtitle">{{ t('creator.subtitle') }}</p>
        </div>
      </div>

      <div class="creator-grid">
        <section class="surface-card form-card" aria-labelledby="creator-form-title">
          <h2 id="creator-form-title" class="card-title">{{ t('creator.title') }}</h2>

          <p v-if="loadingGift" class="status-message status-info" role="status">
            {{ t('common.loading') }}
          </p>

          <div class="field">
            <label class="field-label" for="recipient">{{ t('creator.recipientLabel') }}</label>
            <input
              id="recipient"
              v-model="recipientName"
              class="input-field"
              type="text"
              :placeholder="t('creator.recipientPlaceholder')"
              autocomplete="off"
              :disabled="loadingGift"
            />
          </div>

          <div class="field">
            <label class="field-label" for="sender">{{ t('creator.senderLabel') }}</label>
            <input
              id="sender"
              v-model="senderName"
              class="input-field"
              type="text"
              :placeholder="t('creator.senderPlaceholder')"
              autocomplete="off"
              :disabled="loadingGift"
            />
          </div>

          <div class="field">
            <label class="field-label" for="message">{{ t('creator.messageLabel') }}</label>
            <textarea
              id="message"
              ref="messageTextarea"
              v-model="message"
              class="input-field textarea"
              :placeholder="t('creator.messagePlaceholder')"
              :disabled="loadingGift"
            ></textarea>
            <p class="char-count">
              {{ t('creator.words') }}: {{ messageStats.words }} · {{ t('creator.characters') }}: {{ messageStats.chars }}
            </p>
          </div>

          <p v-if="errorMsg" class="status-message status-error" role="alert">
            {{ errorMsg }}
          </p>
          <p v-if="successMsg" class="status-message status-success" role="status">
            {{ successMsg }}
          </p>

          <div class="form-actions">
            <button
              type="button"
              class="btn-primary"
              :disabled="!canSave"
              @click="saveDraft"
            >
              {{ saving ? t('creator.saving') : t('creator.saveDraft') }}
            </button>
          </div>
        </section>

        <section class="surface-card preview-card" aria-labelledby="preview-title">
          <div class="preview-head">
            <p class="section-label">{{ t('creator.preview') }}</p>
            <h2 id="preview-title" class="card-title">{{ t('creator.previewTitle') }}</h2>
          </div>

          <div class="preview-letter">
            <p class="preview-to">
              <span class="preview-label">{{ t('home.envelope.to') }}</span>
              <span class="preview-value">{{ recipientName || t('home.envelope.toName') }}</span>
            </p>
            <p class="preview-message">
              {{ message || t('creator.previewEmpty') }}
            </p>
            <p class="preview-from">
              <span class="preview-label">{{ t('home.envelope.from') }}</span>
              <span class="preview-value">{{ senderName || t('home.envelope.fromName') }}</span>
            </p>
          </div>
        </section>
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
.creator-grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1rem;
}
.form-card,
.preview-card {
  padding: 1.5rem;
}
.card-title {
  margin: 0;
  font-size: 1.35rem;
  line-height: 1.35;
  color: var(--color-ink);
}
.field {
  margin-top: 1.1rem;
}
.textarea {
  min-height: 180px;
  resize: none;
  line-height: 1.75;
}
.char-count {
  margin: 0.5rem 0 0;
  font-size: 0.82rem;
  color: var(--color-ink-muted);
}
.form-actions {
  margin-top: 1.25rem;
  display: flex;
  align-items: center;
  gap: 1rem;
  flex-wrap: wrap;
}
.form-actions .btn-primary:disabled {
  opacity: 0.6;
  cursor: not-allowed;
  transform: none;
  box-shadow: none;
}
.status-message {
  margin: 1rem 0 0;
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
.preview-head {
  margin-bottom: 1rem;
}
.preview-head .card-title {
  margin-top: 0.6rem;
}
.preview-letter {
  background: #FFFCFA;
  border: 1px solid #ECDDE5;
  border-radius: 16px;
  padding: 1.25rem;
  min-height: 260px;
  display: flex;
  flex-direction: column;
}
.preview-label {
  display: block;
  font-size: 0.72rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--color-ink-muted);
  margin-bottom: 0.2rem;
}
.preview-value {
  display: block;
  font-size: 1rem;
  font-weight: 600;
  color: var(--color-ink);
}
.preview-to {
  margin: 0 0 1rem;
}
.preview-message {
  margin: 0;
  font-size: 1rem;
  line-height: 1.85;
  color: #4F435A;
  white-space: pre-wrap;
  flex: 1;
}
.preview-from {
  margin: 1.25rem 0 0;
  text-align: right;
}

@media (min-width: 900px) {
  .creator-grid {
    grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
    gap: 1.25rem;
    align-items: start;
  }
}
</style>
