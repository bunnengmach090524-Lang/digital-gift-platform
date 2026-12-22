#!/usr/bin/env node
/**
 * Repeatable permission/RLS smoke tests for the Digital Gift Platform.
 *
 * Uses the Supabase ANON key only (never service_role).
 * Reads configuration from environment variables (or a local .env/.env.local).
 * NEVER prints secret values.
 *
 * Required env vars:
 *   VITE_SUPABASE_URL (or SUPABASE_URL)
 *   VITE_SUPABASE_ANON_KEY (or SUPABASE_ANON_KEY)
 *   TEST_OWNER_EMAIL / TEST_OWNER_PASSWORD
 *   TEST_SECOND_EMAIL / TEST_SECOND_PASSWORD
 *   TEST_ADMIN_EMAIL / TEST_ADMIN_PASSWORD
 *
 * Run:
 *   node scripts/test-permissions.mjs
 */
import fs from 'node:fs'
import path from 'node:path'
import { createClient } from '@supabase/supabase-js'

function loadEnvFile(file) {
  try {
    const txt = fs.readFileSync(file, 'utf8')
    for (const raw of txt.split(/\r?\n/)) {
      const line = raw.trim()
      if (!line || line.startsWith('#')) continue
      const eq = line.indexOf('=')
      if (eq === -1) continue
      const key = line.slice(0, eq).trim()
      let val = line.slice(eq + 1).trim()
      if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
        val = val.slice(1, -1)
      }
      if (!(key in process.env)) process.env[key] = val
    }
  } catch {
    // ignore missing file
  }
}

// Load local env files (values are NOT printed)
for (const f of ['.env.local', '.env']) {
  loadEnvFile(path.resolve(process.cwd(), f))
}

const url = process.env.SUPABASE_URL || process.env.VITE_SUPABASE_URL
const anon = process.env.SUPABASE_ANON_KEY || process.env.VITE_SUPABASE_ANON_KEY
const creds = {
  owner: { email: process.env.TEST_OWNER_EMAIL, password: process.env.TEST_OWNER_PASSWORD },
  second: { email: process.env.TEST_SECOND_EMAIL, password: process.env.TEST_SECOND_PASSWORD },
  admin: { email: process.env.TEST_ADMIN_EMAIL, password: process.env.TEST_ADMIN_PASSWORD },
}

function missing(name) { return !process.env[name] }
const missingVars = []
if (!url) missingVars.push('VITE_SUPABASE_URL/SUPABASE_URL')
if (!anon) missingVars.push('VITE_SUPABASE_ANON_KEY/SUPABASE_ANON_KEY')
for (const [role, c] of Object.entries(creds)) {
  if (!c.email) missingVars.push(`TEST_${role.toUpperCase()}_EMAIL`)
  if (!c.password) missingVars.push(`TEST_${role.toUpperCase()}_PASSWORD`)
}

const results = []
function record(name, ok, detail) {
  results.push({ name, ok, detail })
  const status = ok ? 'PASS' : 'FAIL'
  console.log(`[${status}] ${name}`)
  if (detail) console.log(`       ${detail}`)
}

function errMsg(err) {
  if (!err) return 'no error'
  return err.message || err.error_description || JSON.stringify(err)
}

async function signIn(label, email, password) {
  const client = createClient(url, anon, { auth: { persistSession: false, autoRefreshToken: false } })
  const { data, error } = await client.auth.signInWithPassword({ email, password })
  return { client, data, error }
}

async function main() {
  console.log('=== Digital Gift Platform - Permission tests (anon key only) ===')
  console.log(`URL configured: ${url ? 'yes' : 'NO'}`)
  console.log(`Anon key configured: ${anon ? 'yes' : 'NO'}`)
  console.log('')

  if (missingVars.length) {
    console.log('MISSING REQUIRED ENV VARS (values not shown):')
    for (const v of missingVars) console.log(` - ${v}`)
    console.log('\nSet them in the environment or a local .env.local (gitignored).')
    console.log('Do NOT paste secrets into chat.')
    process.exitCode = 2
    return
  }

  // --- sign in clients ---
  const anonClient = createClient(url, anon, { auth: { persistSession: false, autoRefreshToken: false } })

  const owner = await signIn('owner', creds.owner.email, creds.owner.password)
  const second = await signIn('second', creds.second.email, creds.second.password)
  const admin = await signIn('admin', creds.admin.email, creds.admin.password)

  record('sign in: owner', !owner.error && !!owner.data?.user, owner.error ? errMsg(owner.error) : `user id ${owner.data.user.id}`)
  record('sign in: second user', !second.error && !!second.data?.user, second.error ? errMsg(second.error) : `user id ${second.data.user.id}`)
  record('sign in: admin', !admin.error && !!admin.data?.user, admin.error ? errMsg(admin.error) : `user id ${admin.data.user.id}`)

  if (owner.error || second.error || admin.error) {
    console.log('\nCannot continue: one or more test users failed to sign in.')
    console.log('Manual setup required (see instructions printed by the agent).')
    summarize()
    return
  }

  const ownerId = owner.data.user.id
  const secondId = second.data.user.id
  const adminId = admin.data.user.id

  // --- profiles exist (proves signup trigger/backfill) ---
  for (const [label, c, id] of [['owner', owner.client, ownerId], ['second', second.client, secondId], ['admin', admin.client, adminId]]) {
    const { data, error } = await c.from('profiles').select('id,role,email,full_name').eq('id', id).maybeSingle()
    record(`profile exists: ${label}`, !error && !!data, error ? errMsg(error) : `role=${data?.role} id=${data?.id}`)
  }

  // --- admin is actually super_admin ---
  const { data: adminProfile } = await admin.client.from('profiles').select('role').eq('id', adminId).maybeSingle()
  record('admin has super_admin role (manual SQL step)', adminProfile?.role === 'super_admin', `actual role=${adminProfile?.role ?? 'unknown'}`)

  // --- user cannot change own role/email/quotas ---
  {
    const { error } = await owner.client.from('profiles').update({ role: 'super_admin' }).eq('id', ownerId)
    record('owner cannot escalate own role', !!error, error ? errMsg(error) : 'UPDATE unexpectedly succeeded')
  }
  {
    const { error } = await owner.client.from('profiles').update({ email: 'hacked@example.com' }).eq('id', ownerId)
    record('owner cannot change own email', !!error, error ? errMsg(error) : 'UPDATE unexpectedly succeeded')
  }
  {
    const { error } = await owner.client.from('profiles').update({ storage_usage_bytes: 999999999 }).eq('id', ownerId)
    record('owner cannot change own storage quota', !!error, error ? errMsg(error) : 'UPDATE unexpectedly succeeded')
  }
  {
    // allowed self-update
    const { error } = await owner.client.from('profiles').update({ full_name: 'Owner Test Name' }).eq('id', ownerId)
    record('owner can update own full_name', !error, error ? errMsg(error) : 'ok')
  }

  // --- setup: owner creates a draft gift and a published gift ---
  const runId = Date.now().toString(36)
  const draftSlug = `perm-draft-${runId}`
  const pubSlug = `perm-pub-${runId}`

  const { data: draftGift, error: draftErr } = await owner.client
    .from('gifts').insert({ owner_id: ownerId, slug: draftSlug, status: 'draft', privacy: 'private', recipient_name: 'R', sender_name: 'S' })
    .select('id,slug,status,privacy').single()
  record('owner can create draft gift', !draftErr && !!draftGift, draftErr ? errMsg(draftErr) : `gift_id=${draftGift.id}`)

  const { data: pubGift, error: pubErr } = await owner.client
    .from('gifts').insert({ owner_id: ownerId, slug: pubSlug, status: 'published', privacy: 'public', recipient_name: 'R', sender_name: 'S' })
    .select('id,slug,status,privacy').single()
  record('owner can create published public gift', !pubErr && !!pubGift, pubErr ? errMsg(pubErr) : `gift_id=${pubGift.id}`)

  // --- second user cannot read or change owner's draft ---
  if (draftGift) {
    const { data, error } = await second.client.from('gifts').select('id,slug').eq('id', draftGift.id).maybeSingle()
    record('second user cannot read owner draft gift', !error && !data, error ? errMsg(error) : (data ? 'ROW WAS RETURNED (leak)' : 'no row returned'))
    const { data: upd, error: updErr } = await second.client.from('gifts').update({ recipient_name: 'HACKED' }).eq('id', draftGift.id).select('id')
    record('second user cannot update owner draft gift', !updErr && (!upd || upd.length === 0), updErr ? errMsg(updErr) : (upd?.length ? 'ROW UPDATED (bad)' : '0 rows updated'))
  }

  // --- anonymous cannot list gifts or messages (private-by-link sharing) ---
  {
    const { data, error } = await anonClient.from('gifts').select('id,slug,status,privacy')
    const rows = data || []
    record('anon cannot list gifts', rows.length === 0, error ? errMsg(error) : `returned ${rows.length} row(s)`)
  }
  {
    const { data, error } = await anonClient.from('gifts').select('id,slug,status,privacy').in('slug', [draftSlug, pubSlug])
    const slugs = (data || []).map(r => r.slug)
    record('anon cannot read draft gift by slug query', !slugs.includes(draftSlug), error ? errMsg(error) : `returned slugs=${JSON.stringify(slugs)}`)
    record('anon cannot read published gift by slug query (no listing)', !slugs.includes(pubSlug), error ? errMsg(error) : `returned slugs=${JSON.stringify(slugs)}`)
  }
  if (pubGift) {
    const { data, error } = await anonClient.from('gift_messages').select('id,gift_id,content').eq('gift_id', pubGift.id)
    const rows = data || []
    record('anon cannot list gift_messages for a published gift', rows.length === 0, error ? errMsg(error) : `returned ${rows.length} row(s)`)
  }
  {
    // Private-by-link: anon can fetch ONE gift by known slug via RPC only.
    const { data, error } = await anonClient.rpc('get_shared_gift', { p_slug: pubSlug })
    const row = Array.isArray(data) ? data[0] : data
    const ok = !error && !!row && row.slug === pubSlug
    record('anon can fetch shared gift by known slug via RPC', ok, error ? errMsg(error) : `slug=${row?.slug ?? 'none'}`)
  }
  {
    const { data, error } = await anonClient.rpc('get_shared_gift', { p_slug: draftSlug })
    const row = Array.isArray(data) ? data[0] : data
    record('anon cannot fetch draft gift by slug via RPC', !error && !row, error ? errMsg(error) : (row ? 'ROW WAS RETURNED (leak)' : 'no row returned'))
  }

  // --- storage: owner uploads to draft; others cannot download; owner can upload/delete on published ---
  if (draftGift && pubGift) {
    const draftPath = `gifts/${ownerId}/${draftGift.id}/test.txt`
    const pubPath = `gifts/${ownerId}/${pubGift.id}/test.txt`
    const body = new Blob(['hello'], { type: 'text/plain' })

    const upDraft = await owner.client.storage.from('gift-photos').upload(draftPath, body, { contentType: 'text/plain', upsert: true })
    record('owner can upload file to draft gift path', !upDraft.error, upDraft.error ? errMsg(upDraft.error) : draftPath)

    const upPub = await owner.client.storage.from('gift-photos').upload(pubPath, body, { contentType: 'text/plain', upsert: true })
    record('owner can upload file to published gift path', !upPub.error, upPub.error ? errMsg(upPub.error) : pubPath)

    // second user cannot download draft file
    const secDown = await second.client.storage.from('gift-photos').download(draftPath)
    record('second user cannot download draft gift file', !!secDown.error, secDown.error ? errMsg(secDown.error) : 'DOWNLOAD SUCCEEDED (leak)')

    // anonymous cannot download draft file
    const anonDown = await anonClient.storage.from('gift-photos').download(draftPath)
    record('anon cannot download draft gift file', !!anonDown.error, anonDown.error ? errMsg(anonDown.error) : 'DOWNLOAD SUCCEEDED (leak)')

    // anonymous cannot download public published file (private-by-link; storage is owner-only)
    const anonDownPub = await anonClient.storage.from('gift-photos').download(pubPath)
    record('anon cannot download public published gift file', !!anonDownPub.error, anonDownPub.error ? errMsg(anonDownPub.error) : 'DOWNLOAD SUCCEEDED (leak)')

    // owner can delete file on published gift
    const delPub = await owner.client.storage.from('gift-photos').remove([pubPath])
    const delPubOk = !delPub.error && (!delPub.data || delPub.data.length >= 0)
    // storage.remove returns data array; verify by attempting download as owner
    const ownerDownAfterDel = await owner.client.storage.from('gift-photos').download(pubPath)
    record('owner can delete file on published gift', !delPub.error && !!ownerDownAfterDel.error, delPub.error ? errMsg(delPub.error) : (ownerDownAfterDel.error ? 'deleted (download now fails)' : 'FILE STILL DOWNLOADABLE'))

    // cleanup draft file
    await owner.client.storage.from('gift-photos').remove([draftPath])
  } else {
    record('storage tests skipped (missing test gifts)', false, 'prerequisite failed')
  }

  // --- guestbook: insert as anon on published gift, starts unapproved, sender_email not readable ---
  if (pubGift) {
    const { data: gbIns, error: gbErr } = await anonClient
      .from('gift_guestbook')
      .insert({ gift_id: pubGift.id, sender_name: 'Guest', sender_email: 'guest@example.com', message: 'hello', rating: 5, is_approved: true })
      .select('id,is_approved')
      .single()
    // If insert succeeded, is_approved must be false (policy/column default/force). If it failed because is_approved=true was rejected, that's also acceptable.
    if (gbErr) {
      // Try without forcing is_approved=true
      const { data: gb2, error: gb2Err } = await anonClient
        .from('gift_guestbook')
        .insert({ gift_id: pubGift.id, sender_name: 'Guest', sender_email: 'guest@example.com', message: 'hello', rating: 5 })
        .select('id,is_approved')
        .single()
      record('guestbook insert (anon, public published gift)', !gb2Err && !!gb2, gb2Err ? errMsg(gb2Err) : `id=${gb2.id} is_approved=${gb2.is_approved}`)
      record('guestbook starts unapproved', !!gb2 && gb2.is_approved === false, gb2 ? `is_approved=${gb2.is_approved}` : 'no row')
      if (gb2) {
        // sender_email should not be selectable
        const { data: readBack, error: readErr } = await anonClient
          .from('gift_guestbook')
          .select('id,sender_name,sender_email,message,is_approved')
          .eq('id', gb2.id)
          .maybeSingle()
        const hasEmail = readBack && Object.prototype.hasOwnProperty.call(readBack, 'sender_email') && readBack.sender_email != null
        record('guestbook sender_email is not readable by anon', !readErr && !hasEmail, readErr ? errMsg(readErr) : `columns=${Object.keys(readBack || {}).join(',')}`)
      }
    } else {
      record('guestbook insert (anon, public published gift)', true, `id=${gbIns.id} is_approved=${gbIns.is_approved}`)
      record('guestbook starts unapproved', gbIns.is_approved === false, `is_approved=${gbIns.is_approved}`)
      const { data: readBack, error: readErr } = await anonClient
        .from('gift_guestbook')
        .select('id,sender_name,sender_email,message,is_approved')
        .eq('id', gbIns.id)
        .maybeSingle()
      const hasEmail = readBack && Object.prototype.hasOwnProperty.call(readBack, 'sender_email') && readBack.sender_email != null
      record('guestbook sender_email is not readable by anon', !readErr && !hasEmail, readErr ? errMsg(readErr) : `columns=${Object.keys(readBack || {}).join(',')}`)
    }
  }

  // --- normal users cannot write platform_settings or audit_logs ---
  {
    const { error } = await owner.client.from('platform_settings').insert({ key: `test_${runId}`, value: 'x', value_type: 'string' })
    record('normal user cannot insert platform_settings', !!error, error ? errMsg(error) : 'INSERT unexpectedly succeeded')
  }
  {
    const { error } = await owner.client.from('platform_settings').update({ value: 'hacked' }).eq('key', 'site_name')
    record('normal user cannot update platform_settings', !!error, error ? errMsg(error) : 'UPDATE unexpectedly succeeded')
  }
  {
    const { error } = await owner.client.from('audit_logs').insert({ action: 'test', user_id: ownerId })
    record('normal user cannot insert audit_logs', !!error, error ? errMsg(error) : 'INSERT unexpectedly succeeded')
  }
  {
    // admin also cannot insert audit_logs via client (server-only)
    const { error } = await admin.client.from('audit_logs').insert({ action: 'test', user_id: adminId })
    record('admin client cannot insert audit_logs (server-only)', !!error, error ? errMsg(error) : 'INSERT unexpectedly succeeded')
  }

  // --- anonymous cannot call upload-token functions ---
  {
    const { data, error } = await anonClient.rpc('is_valid_upload_token', { p_token: '00000000-0000-0000-0000-000000000000' })
    record('anon cannot call is_valid_upload_token RPC', !!error, error ? errMsg(error) : `returned=${JSON.stringify(data)}`)
  }
  {
    const { data, error } = await anonClient.rpc('consume_upload_token', { p_token: '00000000-0000-0000-0000-000000000000' })
    record('anon cannot call consume_upload_token RPC', !!error, error ? errMsg(error) : `returned=${JSON.stringify(data)}`)
  }

  // --- cleanup test gifts (owner) ---
  if (draftGift) {
    await owner.client.from('gifts').delete().eq('id', draftGift.id)
  }
  if (pubGift) {
    // clean up guestbook rows for this gift first (owner can delete)
    await owner.client.from('gift_guestbook').delete().eq('gift_id', pubGift.id)
    await owner.client.from('gifts').delete().eq('id', pubGift.id)
  }

  summarize()
}

function summarize() {
  const passed = results.filter(r => r.ok).length
  const failed = results.filter(r => !r.ok).length
  console.log('\n=== SUMMARY ===')
  console.log(`Passed: ${passed}`)
  console.log(`Failed: ${failed}`)
  console.log(`Total:  ${results.length}`)
  if (failed > 0) {
    console.log('\nFailed tests:')
    for (const r of results.filter(r => !r.ok)) console.log(` - ${r.name}: ${r.detail}`)
    process.exitCode = 1
  }
}

main().catch((e) => {
  console.error('FATAL:', e?.message || e)
  process.exitCode = 1
})
