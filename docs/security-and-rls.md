# Security & Row Level Security (RLS) — Digital Gift Platform

## Security Philosophy

Security is mandatory, not optional. This platform handles personal memories, gifts, and user data —
therefore every layer must be secured:

1. **Database-first security**: RLS policies are the primary defense, not frontend route guards
2. **Never trust the frontend**: Role values, owner IDs, and permissions must be verified in the database
3. **Least privilege**: Users only access what they absolutely need
4. **Defense in depth**: Multiple layers of security (RLS + Edge Functions + input validation)
5. **Audit everything**: Important actions are logged for security and compliance

## Row Level Security (RLS) Design

RLS is enabled on all user-related tables. Policies use `auth.uid()` to identify the current user,
which corresponds to the `id` in the `profiles` table (via `auth.users(id)` relationship).

### Core Principles

| Principle | Implementation |
|---|---|
| Creators own their gifts | `owner_id = auth.uid()` check in every policy |
| Public, published gifts are openly viewable | `privacy = 'public' AND status = 'published'` check |
| Private gifts are restricted | No policy allows access unless owner or explicitly permitted |
| Super admins have broad access | Check `profiles.role = 'super_admin'` |
| Frontend guards are auxiliary only | Database is the source of truth |

### Policy Patterns

#### 1. Owner-Only Access Pattern
```sql
-- Used on: gifts, gift_photos, gift_videos, gift_messages, gift_music,
--          gift_timeline, gift_languages, gift_upload_tokens, gift_approvals,
--          gift_views, gift_guestbook

CREATE POLICY [name]_manage_own ON [table]
  FOR ALL USING (id IN (SELECT gift_id FROM gifts WHERE owner_id = auth.uid()));
```

#### 2. Owner-Select Pattern
```sql
-- Used when creators should only see/manage their own resources
CREATE POLICY [name]_manage_own ON [table]
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));
```

#### 3. Public Resource Pattern
```sql
-- Used when resource should be publicly accessible
CREATE POLICY [name]_view_public ON [table]
  FOR SELECT USING (privacy = 'public' AND status = 'published');
```

#### 4. Super Admin Pattern
```sql
-- Used for administrative functions
CREATE POLICY [name]_manage_super_admin ON [table]
  FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'super_admin')
  );
```

#### 5. Public Metadata Pattern
```sql
-- Used for read-only public info (site name, etc.)
CREATE POLICY [name]_read_public ON [table]
  FOR SELECT USING (key = 'site_name');
```

### Tables with RLS Policies (from migration 002)

| Table | Policy Name | Type | Description |
|---|---|---|---|
| `profiles` | `profiles_read_own` | Select | Users read their own profile |
| `profiles` | `profiles_read_super_admin` | Select | Super admins read all profiles |
| `profiles` | `profiles_update_own` | Update | Users update their own profile, but only with `role = 'creator'` (no self-promotion) |
| `profiles` | `profiles_update_super_admin` | Update | Super admins update any profile (role changes allowed) |
| `gifts` | `gifts_manage_own` | All | Creators manage their own gifts |
| `gifts` | `gifts_view_public` | Select | Public, published gifts viewable by all |
| `gifts` | `gifts_view_own` | Select | Creators view their own gifts |
| `gift_sections` | `gift_sections_manage_own` | All | Creators manage their sections |
| `gift_sections` | `gift_sections_view_public` | Select | Public, published gift sections viewable |
| `gift_photos` | `gift_photos_manage_own` | All | Creators manage their photos |
| `gift_photos` | `gift_photos_view_public` | Select | Public, published gift photos viewable |
| `gift_videos` | `gift_videos_manage_own` | All | Creators manage their videos |
| `gift_videos` | `gift_videos_view_public` | Select | Public, published gift videos viewable |
| `gift_messages` | `gift_messages_manage_own` | All | Creators manage their messages |
| `gift_messages` | `gift_messages_view_public` | Select | Public, published gift messages viewable |
| `gift_music` | `gift_music_manage_own` | All | Creators manage their music |
| `gift_music` | `gift_music_view_public` | Select | Public, published gift music viewable |
| `gift_timeline` | `gift_timeline_manage_own` | All | Creators manage their timeline |
| `gift_timeline` | `gift_timeline_view_public` | Select | Public, published timeline viewable |
| `gift_languages` | `gift_languages_manage_own` | All | Creators manage language config |
| `gift_languages` | `gift_languages_view_public` | Select | Public, published gift languages viewable |
| `gift_upload_tokens` | `gift_upload_tokens_manage_own` | All | Creators manage their tokens |
| | | | Token validation is done server-side via `public.is_valid_upload_token()` / `public.consume_upload_token()` (no RLS policy exposes token rows) |
| `gift_approvals` | `gift_approvals_manage_own` | All | Creators manage approvals |
| `gift_approvals` | `gift_approvals_view` | Select | Approval status visible only for public, published gifts or the owner's own gifts |
| `gift_views` | `gift_views_record` | Insert | Record view analytics only for published gifts; `viewer_uuid` must be null or the current user |
| `gift_views` | `gift_views_view_own` | Select | Creators view analytics for their gifts |
| `gift_guestbook` | `gift_guestbook_insert` | Insert | Messages may only be inserted for public, published gifts |
| `gift_guestbook` | `gift_guestbook_view_public` | Select | Public approved messages viewable |
| `gift_guestbook` | `gift_guestbook_manage_own` | All | Creators manage their guestbook |
| `platform_settings` | `platform_settings_manage_super_admin` | All | Super admins manage settings |
| `platform_settings` | `platform_settings_read_public` | Select | Public can read site_name |
| `audit_logs` | `audit_logs_view_super_admin` | Select | Super admins view audit logs |
| `audit_logs` | `audit_logs_insert_system` | Insert | Audit rows may only reference an existing user (or none) |

### Critical Security Prohibitions

| Anti-Pattern | Why It's Dangerous | Correct Alternative |
|---|---|---|
| `USING (true)` for user data | Allows anyone to access all rows | Always check `owner_id = auth.uid()` or specific conditions |
| Trusting `role` from frontend | Users can modify their own role field | Check `profiles.role` in database; use Edge Functions for role changes |
| Public storage buckets for private media | Private files become publicly accessible | Use private buckets + signed URLs for controlled access |
| No RLS on profiles table | Users can read other users' profiles | Enable RLS with owner-only policies |
| Relying on frontend route guards alone | Users can directly API-call or modify URLs | RLS policies enforce security at the database level |
| Storing plain-text passwords | Security breach exposes all passwords | Use bcrypt/argon2 hashing; store only hash, never plain text |
| Exposing `service_role` key in frontend | Gives full database access to anyone who finds it | Never expose service_role in frontend code; use Edge Functions for privileged ops |

### Super Admin Access Control

Super Admin is a privileged role that must be verified server-side:

1. **Role stored in `profiles` table** — Not in frontend state or local storage
2. **Verified via SQL policy**: `EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'super_admin')`
3. **Cannot be changed by users** — Only via authorized Edge Function or direct DB admin action
4. **Audit logged** — Every super admin action recorded in `audit_logs`
5. **Least privilege principle** — Super admins can only perform actions explicitly permitted by policies

**Important**: The `role` field in `profiles` is set during onboarding (e.g., first user creates account → super_admin).
Never allow users to change their own role via profile updates. Use Edge Functions for role changes.

### Password-Protected Gift Flow

1. Creator sets gift privacy to `password`
2. Creator sets a password (hashed stored in `password_hash` column)
3. Recipient receives link + password through separate channel (not in URL)
4. When recipient tries to view:
   a. Frontend sends password to Edge Function
   b. Edge Function verifies hash matches
   c. If correct, Edge Function generates signed URL for media access
   d. Signed URL granted for limited time (e.g., 24 hours)
5. **Never** store the password hash in a way that exposes it to frontend queries

### Storage Security

| Bucket | Access Level | Policy |
|---|---|---|
| `gift-photos` | Private by default | Only creator via signed URLs; public for public gifts |
| `gift-videos` | Private by default | Only creator via signed URLs; public for public gifts |
| `gift-audio` | Private by default | Only creator via signed URLs; public for public gifts |

**Never** make a bucket publicly accessible if it might contain private content.
Password-protected gifts must NOT be accessible through a public bucket.

### Input Validation & XSS Prevention

1. **All user inputs validated** on frontend before sending to Supabase
2. **Server-side validation** via Edge Functions for critical data
3. **Database check constraints** enforce valid values (see migration 001)
4. **XSS prevention**:
   - Content stored in DB is escaped when rendered
   - `text_alignment` limited to enum values (left, center, right)
   - `font_family` limited to predefined set
   - No raw HTML stored in letter content (or sanitized if allowed)
5. **File name sanitization**: Unique UUID-based names, no user-controlled paths

### Rate Limiting

1. **Password attempts**: Limited to 5 attempts per gift (configurable via `platform_settings`)
2. **View rate limiting**: `gift_views` table tracks views by IP + viewer UUID
3. **Upload token limits**: `max_uploads` per token, tokens revoked after use
4. **Supabase Auth rate limits**: Built-in; configure in Supabase Dashboard
5. **Edge Functions** can add additional rate limiting for custom operations

### Error Handling & Safe Messages

1. **Never expose database errors** to end users
2. **Generic error messages** for authentication failures
3. **Log detailed errors** server-side for debugging
4. **User-friendly messages**:
   - "Incorrect password. Please try again."
   - "Gift not found or no longer available."
   - "You do not have permission to perform this action."
   - "Something went wrong. Please try again later."

### Testing Checklist

- [ ] Unauthenticated access to public gifts works
- [ ] User A cannot access User B's private gifts
- [ ] User A cannot access User B's media files
- [ ] Public gift viewing works without authentication
- [ ] Private gift access requires creator authentication
- [ ] Unauthorized uploads are rejected (403 or similar)
- [ ] Unauthorized deletes are rejected
- [ ] Profile role escalation is impossible (role can't be changed by user)
- [ ] RLS policies are active on all user-related tables
- [ ] Super admin policies work correctly
- [ ] Guest upload tokens are revoked after use
- [ ] Password-protected gifts require verification
- [ ] Guestbook messages can be approved/rejected by creator
- [ ] View analytics are recorded but not expose private data

## Environment Variable Security

| Variable | Purpose | Should Frontend Have? |
|---|---|---|
| `VITE_SUPABASE_URL` | Project URL for client initialization | ✅ Yes (public key) |
| `VITE_SUPABASE_ANON_KEY` | Auth and RLS-enabled client | ✅ Yes (safe, limited powers) |
| `SUPABASE_SERVICE_ROLE_KEY` | Admin operations, bypasses RLS | ❌ NO — Never in frontend |
| `SUPABASE_JWT_SECRET` | JWT verification (backend only) | ❌ NO — Backend only |

### .env File Management

- `.env` and `.env.*` files are gitignored (see `.gitignore`)
- Never commit actual credentials to the repository
- Use `.env.example` to document required variables
- At deployment, set environment variables in the hosting platform (Vercel, Netlify, etc.)

## Security Summary

```
┌─────────────────────────────────────────────────────────┐
│  Security is layered, not reliant on one measure        │
├─────────────────────────────────────────────────────────┤
│  ✅ RLS on all user tables                               │
│  ✅ Profiles linked to auth.users                       │
│  ✅ No plain-text passwords                             │
│  ✅ Unique slugs per gift                               │
│  ✅ Storage isolation by gift                           │
│  ✅ Revocable upload tokens                             │
│  ✅ Super admin verified in database                      │
│  ✅ Audit logging enabled                               │
│  ✅ Input validation everywhere                          │
│  ✅ Rate limiting for passwords & uploads                 │
│  ❌ Frontend route guards as ONLY security               │
│  ❌ service_role key in frontend code                    │
│  ❌ Public buckets for private media                     │
│  ❌ Trusting client-provided owner IDs                   │
└─────────────────────────────────────────────────────────┘
```

## Applying and Testing RLS

### Step 1: Enable RLS
```sql
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE gifts ENABLE ROW LEVEL SECURITY;
-- ... repeat for all tables
```

### Step 2: Create Policies
Copy the CREATE POLICY statements from the migration 002 file and execute in the Supabase SQL Editor.

### Step 3: Test Policies
1. Log in as different users
2. Try to access each other's gifts, media, profiles
3. Verify public gifts are visible to everyone
4. Verify private gifts are only visible to owner
5. Test super admin access
6. Test password-protected gift flow

### Step 4: Verify with `supabase auth`
```bash
# Set the anon key as environment variable
export VITE_SUPABASE_ANON_KEY=your_key

# The supabase client will automatically use auth.uid() 
-- in RLS policy evaluation when a user is signed in
```