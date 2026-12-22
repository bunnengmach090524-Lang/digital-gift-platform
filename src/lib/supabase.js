/**
 * Supabase Client Configuration
 * 
 * This module provides the Supabase client instance for the Vue 3 application.
 * 
 * IMPORTANT:
 * - Never commit actual Supabase credentials to the repository.
 * - Use environment variables (VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY) 
 *   configured at build time or through the Supabase Dashboard.
 * - The service_role key must NEVER be used in frontend code.
 * - Only use the anon key for frontend operations; sensitive operations
 *   should go through Supabase Edge Functions or your own serverless functions.
 */

import { createClient } from '@supabase/supabase-js'

// Read from environment variables - these must be set at build time
// or via .env file (which should be git-ignored)
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error(
    'Supabase environment variables are not configured. ' +
    'VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY are required ' +
    '(see .env.example).'
  )
}

// Create Supabase client with the anon key only
// Do NOT use service_role key in frontend code
export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  // Auto token refresh is enabled; the session is persisted and
  // URL-based session detection is turned on.
  auth: {
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: true,
  },
  // Global request headers - can be used for custom headers
  global: {
    headers: {
      'X-Client-App': 'digital-gift-platform',
    },
  },
})

/**
 * Get the current user session
 * @returns {Promise<{session: any, user: any}>} Supabase session and user object
 */
export async function getCurrentSession() {
  const { data, error } = await supabase.auth.getSession()
  if (error) {
    console.error('Error getting session:', error.message)
    return { session: null, user: null }
  }
  return { session: data.session, user: data.user }
}

/**
 * Get the current user ID from the session
 * @returns {Promise<string | null>} The user's UUID or null if not logged in
 */
export async function getCurrentUserId() {
  const { data, error } = await supabase.auth.getUser()
  if (error) {
    console.error('Error getting user:', error.message)
    return null
  }
  return data.user?.id ?? null
}

/**
 * Sign in with Google OAuth
 * @returns {Promise<{error: any}>} Supabase auth error if any
 */
export async function signInWithGoogle() {
  const { error } = await supabase.auth.signInWithOAuth({
    provider: 'google',
    // Redirect to the current page after sign in
    redirectTo: window.location.origin,
  })
  return { error }
}

/**
 * Sign in with phone OTP
 * @param {string} phoneNumber - The phone number in E.164 format
 * @returns {Promise<{error: any}>} Supabase auth error if any
 */
export async function signInWithPhone(phoneNumber) {
  const { error } = await supabase.auth.signInWithOtp({
    phone: phoneNumber,
    // Type of the OTP - can be 'sms' for text message or 'push' for push notification
    // Note: SMS OTP requires a configured SMS provider
    event: 'signup',
  })
  return { error }
}

/**
 * Sign out the current user
 * @returns {Promise<{error: any}>} Supabase auth error if any
 */
export async function signOut() {
  const { error } = await supabase.auth.signOut()
  return { error }
}

/**
 * Sign up a new user with email and password
 * @param {string} email - User's email address
 * @param {string} password - User's password
 * @returns {Promise<{error: any}>} Supabase auth error if any
 */
export async function signUp(email, password) {
  const { error } = await supabase.auth.signUp({
    email,
    password,
  })
  return { error }
}

/**
 * Reset password for a user
 * @param {string} email - User's email address
 * @returns {Promise<{error: any}>} Supabase auth error if any
 */
export async function resetPassword(email) {
  const { error } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo: `${import.meta.env.VITE_SUPABASE_URL}/auth/callback`,
  })
  return { error }
}

/**
 * Get the current user's profile from the database
 * @returns {Promise<{data: any, error: any}>} User profile or error
 */
export async function getUserProfile() {
  const userId = await getCurrentUserId()
  if (!userId) return { data: null, error: new Error('User not authenticated') }

  const { data, error } = await supabase
    .from('profiles')
    .select('*')
    .eq('id', userId)
    .single()

  return { data, error }
}

/**
 * Upload a file to Supabase Storage
 * @param {string} bucket - Storage bucket name (e.g., 'gift-photos')
 * @param {string} path - File path within the bucket (e.g., 'user-id/gift-id/photo.jpg')
 * @param {File} file - The File object to upload
 * @param {object} options - Upload options
 * @returns {Promise<{data: any, error: any}>} Upload result or error
 */
export async function uploadFile(bucket, path, file, options = {}) {
  const { data, error } = await supabase.storage
    .from(bucket)
    .upload(path, file, options)

  return { data, error }
}

/**
 * Get a public URL for a file in Supabase Storage
 * @param {string} bucket - Storage bucket name
 * @param {string} path - File path within the bucket
 * @returns {string} Public URL for the file
 */
export function getPublicUrl(bucket, path) {
  return supabase.storage.from(bucket).getPublicUrl(path)
}

/**
 * Get a signed URL for private file access
 * Useful for password-protected gifts where you want controlled access
 * @param {string} bucket - Storage bucket name
 * @param {string} path - File path within the bucket
 * @param {number} expiresIn - Seconds until URL expires (default: 604800 = 7 days)
 * @returns {Promise<{data: {signedUrl: string}, error: any}>} Signed URL or error
 */
export async function getSignedUrl(bucket, path, expiresIn = 604800) {
  const { data, error } = await supabase.storage
    .from(bucket)
    .createSignedUrl(path, expiresIn)
  return { data, error }
}

/**
 * List files in a storage bucket
 * @param {string} bucket - Storage bucket name
 * @param {object} options - List options (prefix, search)
 * @returns {Promise<{data: any[], error: any}>} List of files or error
 */
export async function listFiles(bucket, options = {}) {
  const { data, error } = await supabase.storage
    .from(bucket)
    .list(options.prefix, options)
  return { data, error }
}

export default { supabase, getCurrentSession, getCurrentUserId, signInWithGoogle, signInWithPhone, signOut, signUp, resetPassword, getUserProfile, uploadFile, getPublicUrl, getSignedUrl, listFiles }