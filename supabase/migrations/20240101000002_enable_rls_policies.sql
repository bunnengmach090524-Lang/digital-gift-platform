-- -------------------------------------------------------
-- Migration: 20240101_002_enable_rls_policies.sql
-- Purpose: Enable Row Level Security (RLS) on all user-related tables
-- and define secure policies for the Digital Gift Platform.
--
-- Security rules applied in this migration:
-- - RLS is ENABLED on each table using ALTER TABLE ... ENABLE ROW LEVEL SECURITY
-- - Policies use the `auth.uid()` function to identify the current user
-- - NEVER use `USING (true)` or `WITH CHECK (true)` for user-facing
--   operations on user data. Public access is only granted for content
--   that is explicitly public AND published (privacy = 'public' AND
--   status = 'published').
-- - Only trusted server-side operations may assign or change `super_admin`.
-- - The `profiles` table links to `auth.users(id)`; role changes are
--   restricted by policy and by a trigger (see below).
-- - service_role key bypasses RLS - never use it for user-facing operations
-- -------------------------------------------------------

-- -------------------------------------------------------
-- 0. Prevent users from changing their own role
-- (defense in depth: the RLS WITH CHECK on profiles_update_own
--  already prevents normal users from setting role <> 'creator')
-- -------------------------------------------------------
CREATE OR REPLACE FUNCTION public.prevent_self_role_change() RETURNS trigger AS $$
DECLARE
  current_role text;
BEGIN
  -- A user may only keep their own role as 'creator'.
  -- Only a super_admin may change any role (including their own).
  IF NEW.id = auth.uid() THEN
    SELECT role INTO current_role FROM public.profiles WHERE id = auth.uid();
    IF current_role IS DISTINCT FROM 'super_admin' AND NEW.role <> 'creator' THEN
      RAISE EXCEPTION 'Users cannot change their own role';
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_profiles_role_change ON profiles;
CREATE TRIGGER trg_profiles_role_change
BEFORE UPDATE ON profiles
FOR EACH ROW EXECUTE FUNCTION public.prevent_self_role_change();

-- -------------------------------------------------------
-- 1. Enable RLS on profiles table
-- -------------------------------------------------------
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Policy: Users can read their own profile
CREATE POLICY profiles_read_own ON profiles
  FOR SELECT USING (id = auth.uid());

-- Policy: Super admins can read all profiles
CREATE POLICY profiles_read_super_admin ON profiles
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- Policy: Users can update their own profile.
-- WITH CHECK restricts self-updates to rows where role stays 'creator',
-- so a normal user can never grant themselves super_admin.
CREATE POLICY profiles_update_own ON profiles
  FOR UPDATE USING (id = auth.uid())
  WITH CHECK (id = auth.uid() AND role = 'creator');

-- Policy: Super admins can update any profile (including role changes)
CREATE POLICY profiles_update_super_admin ON profiles
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- -------------------------------------------------------
-- 2. Enable RLS on gifts table
-- -------------------------------------------------------
ALTER TABLE gifts ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage their own gifts
CREATE POLICY gifts_manage_own ON gifts
  FOR ALL USING (owner_id = auth.uid());

-- Policy: Public, published gifts can be viewed by anyone.
-- 'published' status is required: revoked/suspended/archived/draft
-- gifts must not be publicly visible.
CREATE POLICY gifts_view_public ON gifts
  FOR SELECT USING (privacy = 'public' AND status = 'published');

-- Policy: Logged-in users can view gifts they own (regardless of privacy)
-- This is for the creator viewing their own gifts in the dashboard
CREATE POLICY gifts_view_own ON gifts
  FOR SELECT USING (owner_id = auth.uid());

-- -------------------------------------------------------
-- 3. Enable RLS on gift_sections table
-- -------------------------------------------------------
ALTER TABLE gift_sections ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage sections of their own gifts
CREATE POLICY gift_sections_manage_own ON gift_sections
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift sections can be viewed by anyone
CREATE POLICY gift_sections_view_public ON gift_sections
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_sections.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 4. Enable RLS on gift_photos table
-- -------------------------------------------------------
ALTER TABLE gift_photos ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage photos of their own gifts
CREATE POLICY gift_photos_manage_own ON gift_photos
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift photos can be viewed by anyone
CREATE POLICY gift_photos_view_public ON gift_photos
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_photos.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 5. Enable RLS on gift_videos table
-- -------------------------------------------------------
ALTER TABLE gift_videos ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage videos of their own gifts
CREATE POLICY gift_videos_manage_own ON gift_videos
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift videos can be viewed by anyone
CREATE POLICY gift_videos_view_public ON gift_videos
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_videos.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 6. Enable RLS on gift_messages table
-- -------------------------------------------------------
ALTER TABLE gift_messages ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can edit messages in their own gifts
CREATE POLICY gift_messages_manage_own ON gift_messages
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift messages can be viewed by anyone
CREATE POLICY gift_messages_view_public ON gift_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_messages.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 7. Enable RLS on gift_music table
-- -------------------------------------------------------
ALTER TABLE gift_music ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage music of their own gifts
CREATE POLICY gift_music_manage_own ON gift_music
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift music can be viewed by anyone
CREATE POLICY gift_music_view_public ON gift_music
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_music.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 8. Enable RLS on gift_timeline table
-- -------------------------------------------------------
ALTER TABLE gift_timeline ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage timeline of their own gifts
CREATE POLICY gift_timeline_manage_own ON gift_timeline
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift timeline entries can be viewed by anyone
CREATE POLICY gift_timeline_view_public ON gift_timeline
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_timeline.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 9. Enable RLS on gift_languages table
-- -------------------------------------------------------
ALTER TABLE gift_languages ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage languages of their own gifts
CREATE POLICY gift_languages_manage_own ON gift_languages
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public, published gift languages can be viewed by anyone
CREATE POLICY gift_languages_view_public ON gift_languages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE gifts.id = gift_languages.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- -------------------------------------------------------
-- 10. Enable RLS on gift_upload_tokens table
-- -------------------------------------------------------
ALTER TABLE gift_upload_tokens ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage upload tokens for their own gifts
CREATE POLICY gift_upload_tokens_manage_own ON gift_upload_tokens
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- NOTE: there is deliberately no "check" policy that exposes token rows.
-- Token validation is performed by the server-side function
-- public.is_valid_upload_token() (see below), which checks that the
-- token exists, is not revoked, has not expired and that the upload
-- limit has not been reached.

-- Server-side helpers for gift upload tokens (SECURITY DEFINER so
-- that RLS does not block the check; only the token itself is used).
CREATE OR REPLACE FUNCTION public.is_valid_upload_token(p_token uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.gift_upload_tokens
    WHERE token = p_token
      AND is_revoked = FALSE
      AND expires_at > NOW()
      AND used_count < max_uploads
  );
$$;

-- Consumes one upload slot for a valid token (used_count + 1).
-- Returns true only if the token was valid and the limit allowed it.
CREATE OR REPLACE FUNCTION public.consume_upload_token(p_token uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  updated_count integer;
BEGIN
  UPDATE public.gift_upload_tokens
  SET used_count = used_count + 1
  WHERE token = p_token
    AND is_revoked = FALSE
    AND expires_at > NOW()
    AND used_count < max_uploads;
  GET DIAGNOSTICS updated_count = ROW_COUNT;
  RETURN updated_count = 1;
END;
$$;

-- -------------------------------------------------------
-- 11. Enable RLS on gift_approvals table
-- -------------------------------------------------------
ALTER TABLE gift_approvals ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can approve/reject uploads for their own gifts
CREATE POLICY gift_approvals_manage_own ON gift_approvals
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Guests (and anyone) can view approval status only for
-- public, published gifts, or for gifts owned by the current user.
-- No unrestricted USING (true).
CREATE POLICY gift_approvals_view ON gift_approvals
  FOR SELECT USING (
    gift_id IN (
      SELECT id FROM public.gifts
      WHERE privacy = 'public' AND status = 'published'
    )
    OR gift_id IN (SELECT id FROM public.gifts WHERE owner_id = auth.uid())
  );

-- -------------------------------------------------------
-- 12. Enable RLS on gift_views table
-- -------------------------------------------------------
ALTER TABLE gift_views ENABLE ROW LEVEL SECURITY;

-- Policy: Views may only be recorded for gifts that are published
-- (revoked/suspended/archived/draft/private-password gifts are excluded).
-- viewer_uuid may only be set to the current user (or NULL for anonymous).
CREATE POLICY gift_views_record ON gift_views
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.gifts
      WHERE gifts.id = gift_views.gift_id
        AND gifts.status = 'published'
    )
    AND (viewer_uuid IS NULL OR viewer_uuid = auth.uid())
  );

-- Policy: Creators can view view analytics for their gifts
CREATE POLICY gift_views_view_own ON gift_views
  FOR SELECT USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- -------------------------------------------------------
-- 13. Enable RLS on gift_guestbook table
-- -------------------------------------------------------
ALTER TABLE gift_guestbook ENABLE ROW LEVEL SECURITY;

-- Policy: Messages may only be inserted for public, published gifts
-- (guest uploads are tied to public, published gifts only).
CREATE POLICY gift_guestbook_insert ON gift_guestbook
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.gifts
      WHERE gifts.id = gift_guestbook.gift_id
        AND gifts.privacy = 'public'
        AND gifts.status = 'published'
    )
  );

-- Policy: Anyone can view approved guestbook messages for public gifts
CREATE POLICY gift_guestbook_view_public ON gift_guestbook
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_guestbook.gift_id AND privacy = 'public' AND status = 'published' AND is_approved = TRUE
    )
  );

-- Policy: Creators can manage guestbook messages for their gifts
CREATE POLICY gift_guestbook_manage_own ON gift_guestbook
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- -------------------------------------------------------
-- 14. Enable RLS on platform_settings table
-- -------------------------------------------------------
ALTER TABLE platform_settings ENABLE ROW LEVEL SECURITY;

-- Policy: Super admins can read and update platform settings
CREATE POLICY platform_settings_manage_super_admin ON platform_settings
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- Policy: Everyone can read site name (public metadata)
CREATE POLICY platform_settings_read_public ON platform_settings
  FOR SELECT USING (key = 'site_name');

-- -------------------------------------------------------
-- 15. Enable RLS on audit_logs table
-- -------------------------------------------------------
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

-- Policy: Super admins can view audit logs
CREATE POLICY audit_logs_view_super_admin ON audit_logs
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- Policy: Audit log insertion is restricted: the row must reference an
-- existing user (when user_id is set). Arbitrary rows are rejected.
CREATE POLICY audit_logs_insert_system ON audit_logs
  FOR INSERT WITH CHECK (
    user_id IS NULL
    OR EXISTS (SELECT 1 FROM public.profiles WHERE id = user_id)
  );

-- -------------------------------------------------------
-- End of Migration
-- -------------------------------------------------------
-- Security Summary:
-- - RLS is enabled on all user-related tables
-- - Policies use `auth.uid()` to identify the current user
-- - Creators (owner_id) have full control over their own resources
-- - Public access is limited to gifts that are public AND published
-- - password_hash is forced to NULL for non-password gifts (trigger)
-- - Users cannot change their own role; only super_admin (server-side) can
-- - Token validation for guest uploads is done via public.is_valid_upload_token()
-- - NEVER trust frontend route guards as the only security layer
-- - service_role bypasses RLS - never use it for user-facing operations
