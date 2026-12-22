# Storage Architecture — Digital Gift Platform

## Overview

This document describes the Supabase Storage architecture for the Digital Gift Platform.
Storage is isolated by user and gift, with intentional public/private access control.

## Storage Buckets

Three storage buckets are configured for media assets:

| Bucket Name | Purpose | Access Level |
|---|---|---|
| `gift-photos` | Photos, cover images, gallery images | Private (intentional) |
| `gift-videos` | Videos, gift video content | Private (intentional) |
| `gift-audio` | Music, audio files for gifts | Private (intentional) |

**Important**: All buckets are created as **Private** in the Supabase Dashboard.
Public access is only granted to specific files/gifts intentionally published as public.
Never make a bucket publicly accessible if it might contain private content.

## Recommended File Path Structure

All files are organized by gift owner and gift ID to ensure isolation:

```
gifts/
  {owner_uuid}/          -- User's folder (isolates users)
    {gift_uuid}/        -- Gift-specific folder (primary organizer)
      cover.jpg          -- Gift cover image (required for listing)
      photos/
        photo1.jpg       -- Uploaded photo 1
        photo2.jpg       -- Uploaded photo 2
        ...              -- More photos
      videos/
        video1.mp4       -- Uploaded video
        ...              -- More videos
      audio/
        song.mp3         -- Uploaded audio/music
        ...              -- More audio
      messages/
        letter.txt       -- Letter content (text file)
        ...              -- Additional messages
```

**Path format**: `gifts/{gift_id}/{filename}`

**Note**: The `owner_uuid` in the path is for organizational clarity;
the definitive ownership is tracked in the `gifts` table via `owner_id`.
The application must verify `owner_id` matches the authenticated user
before allowing upload/delete operations.

## Access Control Design

### 1. Public Gifts

When a creator publishes a gift as "public":

1. The gift record in DB has `privacy = 'public'`
2. Media files may be accessed via:
   - **Signed URLs** (recommended): Generated server-side via Edge Function
     - Time-limited (e.g., 24 hours)
     - Revocable at any time
     - Audit logged
   - **Direct public URLs** (bucket set to public):
     - Only for truly public content
     - NOT recommended for password-protected gifts even if "published"
     - Can be disabled if privacy status changes

2. Frontend fetches media using:
   ```javascript
   // Signed URL example
   const { data: { signedUrl } } = await supabase.storage
     .from('gift-photos')
     .createSignedUrl(path, expiresIn);
   ```

### 2. Password-Protected Gifts

When a creator sets a gift as "password-protected":

1. The gift record has `privacy = 'password'` and `password_hash` (bcrypt/argon2)
2. Recipient must enter password before viewing any media
3. Flow:
   a. Recipient clicks gift link
   b. Frontend shows password entry form
   c. Password sent to Edge Function via secure API
   d. Edge Function verifies hash matches stored hash
   e. If correct, Edge Function generates signed URL(s)
   f. Signed URL granted for limited time (e.g., 24 hours)
   g. URL stored in `gift_views` table for audit/logging
   h. After expiration, recipient must re-enter password

4. **Never** make the bucket public for password-protected gifts

### 3. Revoked Gifts

When a creator revokes a gift:

1. Gift status changed to `revoked`
2. All signed URLs are invalidated (server-side tracking)
3. New uploads are blocked
4. Existing media may be:
   - Kept in storage but inaccessible via app
   - Physically deleted after grace period
   - Moved to "archived" folder

### 4. Scheduled Gifts

When a creator sets a future publication date:

1. Gift status = `scheduled`
2. `scheduled_publish_at` set to future timestamp
3. Before publish date: gift is in draft mode, not viewable
4. At publish date: status changes to `published`, media becomes accessible
5. Edge Function or cron job checks for scheduled gifts daily

## Upload Workflow

### Creator Uploads (Own Gift)

1. Creator selects files in the gift editor
2. Frontend generates an **upload token** via `/functions/upload-token` (Edge Function)
3. Token is gift-specific and time-limited
4. Files uploaded directly to Supabase Storage
5. File metadata recorded in `gift_photos`, `gift_videos`, or `gift_music` table
6. Creator owns the uploaded files; can delete/replace at any time

### Guest Uploads (If Enabled)

1. Creator enables guest uploads for a gift
2. System generates a **gift upload token** from `gift_upload_tokens` table
3. Token has scoped permissions:
   - `can_upload_photos`: true/false
   - `can_upload_videos`: true/false
   - `can_upload_audio`: true/false
   - `max_uploads`: maximum number of files (e.g., 10)
4. Recipient uses the token to upload files
5. Uploads saved as `pending` approval
6. Creator receives notification; can approve or reject
7. Only approved media becomes visible in the gift
8. Rejected files are removed from storage

**Token Validation**:
- Token must not be revoked (`is_revoked = FALSE`)
- Token must not be expired (`expires_at > NOW()`)
- Used count must be less than `max_uploads`
- File type and size validated before saving

## Signed URL Generation (Server-Side)

For controlled media access, use signed URLs generated by Edge Functions:

```javascript
// Edge Function: generate-signed-url
import { createClient } from '@supabase/supabase-js'

const supa = createClient(
  Deno.env.get('SUPABASE_URL'),
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') // Service role for server-side ops
)

export async function handler(request) {
  const { path, expiresIn = 86400 } = await request.json()
  
  const { data, error } = await supa.storage
    .from('gift-photos')
    .createSignedUrl(path, expiresIn)
  
  if (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 400,
      headers: { 'Content-Type': 'application/json' },
    })
  }
  
  return new Response(JSON.stringify({ signedUrl: data.signedUrl }), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  })
}
```

**Frontend usage**:
```javascript
const { signedUrl } = await supa.rpc('generate_signed_url', {
  path: 'gifts/{gift-id}/photo.jpg',
  expiresIn: 86400  // 24 hours
})
```

## Storage Quotas & Limits

| Limit | Default Value | Configurable Via |
|---|---|---|
| Max file size per upload | 10MB | `platform_settings` table (`max_gift_file_size`) |
| Max photos per gift | 50 | Application logic + `gift_photos` count |
| Max video duration per gift | 5 minutes | Application logic |
| Max audio duration per gift | 3 minutes | Application logic |
| User storage quota | 1GB per user | `storage_usage_bytes` in `profiles` |
| Guest upload max | 10 files per token | `gift_upload_tokens.max_uploads` |
| Password attempt limit | 5 attempts | `platform_settings.password_attempt_limit` |

### Quota Tracking

1. `profiles.storage_usage_bytes` tracks total bytes used by user's gifts
2. Updated on each upload/delete via Supabase triggers or Edge Functions
3. Checked before allowing new uploads
4. Super admins can view via platform settings or dashboard

## Cross-User Access Prevention

### Never Trust These (Must Verify Server-Side):

| Item | Danger | Fix |
|---|---|---|
| Client-provided `owner_id` | User can access another's gifts by changing ID | Always verify `owner_id = auth.uid()` in RLS/policy |
| Client-provided file paths | User can access other users' files | Paths derived from gift_id in DB, not from client |
| Bucket-level public access | Private media becomes public | Use signed URLs; keep buckets private |
| Frontend route guards | Users can directly API call | RLS policies enforce at database level |
| File extensions from client | Malicious file types | Server-side MIME type validation |

### File Name Safety

1. **Never** use client-provided file names directly
2. Generate UUID-based names: `uuid-v4()` + original extension
3. Path format: `gifts/{gift_id}/{uuid}.{ext}`
4. Original extension validated against allowed types
5. No path traversal possible (supabase storage handles this)

## Backup & Recovery

### Backup Strategy

1. **Automatic Supabase Backups**: Enable daily PostgreSQL backups in Supabase Dashboard
2. **Media files**: Supabase Storage backups depend on your external storage setup
3. **Application-level backups**:
   - Export gift metadata periodically
   - Store letter content, timeline data
   - Media references (paths, not necessarily the files)

### Graceful Deletion Lifecycle

```
Published → Expired → Grace Period → Archived → Eligible for Deletion
      ↑                                           ↓
  User sets          Expiration date reached   Automatic after grace period
  scheduled date                     (configurable: 30-90 days)
```

### Download Backup

1. Creator can export their gift data
2. Includes: metadata, letters, timeline, media references
3. Media files may need separate download (if using external backup)
4. Format: JSON + media files organized by gift

## Migration Checklist

### Creating Buckets in Supabase Dashboard

1. Go to https://supabase.com/dashboard
2. Select your project
3. Go to **Storage** → **Buckets**
4. Create three buckets:
   - Name: `gift-photos`, Public: **No** (private)
   - Name: `gift-videos`, Public: **No** (private)
   - Name: `gift-audio`, Public: **No** (private)
5. After creation, enable RLS on each bucket
6. Apply the storage policies (the SQL in `supabase/storage-policies.sql` creates the private buckets and the storage object policies; note that guest uploads still require server-side token authorization)

### Setting Up Path Organization

1. Ensure consistent path format: `gifts/{gift_id}/{filename}`
2. Application code must use this format when uploading/listing
3. Bucket browser can show files; use prefixes to filter:
   - `list(prefix: "gifts/{gift_id}/")` to get files for a specific gift

### Configuring CORS (if needed)

If using the storage from web origins different from the Supabase project:
- Set up CORS in the Supabase Dashboard
- Allow your domain(s) for media access
- Keep credentials restricted

## Security Summary

```
┌─────────────────────────────────────────────────────────┐
│  Storage buckets are PRIVATE by default                 │
│  Files organized: gifts/{gift_id}/{uuid}.{ext}          │
│  Signed URLs for controlled access (not public buckets) │
│  Upload tokens are gift-specific and revocable           │
│  Cross-user access prevented by RLS + path isolation    │
│  File names are UUID-based (not client-controlled)      │
│  Type and size validation at both frontend & server      │
│  Bucket public access never enables private content      │
│  Signed URLs time-limited and audit-logged              │
└─────────────────────────────────────────────────────────┘
```

## Applying Storage Configuration

### Using Supabase CLI:

```bash
# 1. Install CLI
npm install -g supabase

# 2. Link project
supabase link --project-ref YOUR_REF --anon-key YOUR_KEY

# 3. Create buckets
supabase storage create gift-photos --public false
supabase storage create gift-videos --public false
supabase storage create gift-audio --public false

# 4. Enable RLS (via Dashboard or SQL)
# 5. Apply policies from supabase/storage-policies.sql
```

### Using Dashboard (manual steps):

1. Go to Supabase Dashboard → Storage → Buckets
2. Create each bucket with "Public" disabled
3. Click each bucket → "Row level security"
4. Enable RLS and add policies (or run the SQL file in the SQL Editor)

### Verifying Setup

1. Try uploading a test file as an unauthenticated user → should be rejected
2. Try uploading as the gift creator → should succeed
3. Try listing files as different user → should be isolated
4. Generate signed URL → should work for owner
5. Try accessing signed URL as different user → should be rejected or time-limited