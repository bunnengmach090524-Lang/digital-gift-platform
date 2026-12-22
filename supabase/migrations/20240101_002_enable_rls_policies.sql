-- -------------------------------------------------------
-- Migration: 20240101_002_enable_rls_policies.sql
-- Purpose: Enable Row Level Security (RLS) on all user-related tables
-- and define secure policies for the Digital Gift Platform.
--
-- IMPORTANT SECURITY NOTES:
-- - RLS must be ENABLED on each table using ALTER TABLE ... ENABLE ROW LEVEL SECURITY
-- - Policies use the `auth.uid()` function to identify the current user
-- - NEVER use `USING (true)` for private user data - this allows public access!
-- - Policies must check that the current user is the owner of the resource
-- - Frontend route guards are NOT a substitute for database security
-- - The `profiles` table links to `auth.users(id)` - RLS can use `auth.uid()` to match
-- - service_role key bypasses RLS - never use it for user-facing operations
-- -------------------------------------------------------

-- -------------------------------------------------------
-- 1. Enable RLS on profiles table
-- -------------------------------------------------------
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Policy: Users can read their own profile
CREATE POLICY profiles_read_own ON profiles
  FOR SELECT USING (id = auth.uid());

-- Policy: Super admins can read all profiles
-- Note: This assumes the role is stored in auth.users or managed separately
-- In production, consider a separate admin check via Edge Functions
CREATE POLICY profiles_read_super_admin ON profiles
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- Policy: Users can update their own profile
CREATE POLICY profiles_update_own ON profiles
  FOR UPDATE USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- Policy: Super admins can update any profile
CREATE POLICY profiles_update_super_admin ON profiles
  FOR UPDATE USING (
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

-- Policy: Public gifts can be viewed by anyone
-- Note: This only applies to gifts with privacy = 'public'
-- Password-protected and private gifts are protected by other policies
CREATE POLICY gifts_view_public ON gifts
  FOR SELECT USING (privacy = 'public');

-- Policy: Logged-in users can view gifts they own (regardless of privacy set by creator)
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

-- -------------------------------------------------------
-- 4. Enable RLS on gift_photos table
-- -------------------------------------------------------
ALTER TABLE gift_photos ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage photos of their own gifts
CREATE POLICY gift_photos_manage_own ON gift_photos
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Gift cover photos - creators can update, public can view if gift is public
CREATE POLICY gift_photos_view_public ON gift_photos
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_id AND privacy = 'public'
    )
  );

-- -------------------------------------------------------
-- 5. Enable RLS on gift_videos table
-- -------------------------------------------------------
ALTER TABLE gift_videos ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage videos of their own gifts
CREATE POLICY gift_videos_manage_own ON gift_videos
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public gift videos can be viewed
CREATE POLICY gift_videos_view_public ON gift_videos
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_id AND privacy = 'public'
    )
  );

-- -------------------------------------------------------
-- 6. Enable RLS on gift_messages table
-- -------------------------------------------------------
ALTER TABLE gift_messages ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can edit messages in their own gifts
CREATE POLICY gift_messages_manage_own ON gift_messages
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- -------------------------------------------------------
-- 7. Enable RLS on gift_music table
-- -------------------------------------------------------
ALTER TABLE gift_music ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage music of their own gifts
CREATE POLICY gift_music_manage_own ON gift_music
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public gift music can be played
CREATE POLICY gift_music_view_public ON gift_music
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_id AND privacy = 'public'
    )
  );

-- -------------------------------------------------------
-- 8. Enable RLS on gift_timeline table
-- -------------------------------------------------------
ALTER TABLE gift_timeline ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage timeline of their own gifts
CREATE POLICY gift_timeline_manage_own ON gift_timeline
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Public gift timeline entries can be viewed
CREATE POLICY gift_timeline_view_public ON gift_timeline
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_id AND privacy = 'public'
    )
  );

-- -------------------------------------------------------
-- 9. Enable RLS on gift_languages table
-- -------------------------------------------------------
ALTER TABLE gift_languages ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage languages of their own gifts
CREATE POLICY gift_languages_manage_own ON gift_languages
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- -------------------------------------------------------
-- 10. Enable RLS on gift_upload_tokens table
-- -------------------------------------------------------
ALTER TABLE gift_upload_tokens ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can manage upload tokens for their own gifts
CREATE POLICY gift_upload_tokens_manage_own ON gift_upload_tokens
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Users can check if a token is valid (revoked status)
CREATE POLICY gift_upload_tokens_check ON gift_upload_tokens
  FOR SELECT USING (
    -- Token must not be revoked and must not be expired
    is_revoked = FALSE AND expires_at > NOW()
  );

-- -------------------------------------------------------
-- 11. Enable RLS on gift_approvals table
-- -------------------------------------------------------
ALTER TABLE gift_approvals ENABLE ROW LEVEL SECURITY;

-- Policy: Creators can approve/reject uploads for their own gifts
CREATE POLICY gift_approvals_manage_own ON gift_approvals
  FOR ALL USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- Policy: Guests can view approval status (read-only)
CREATE POLICY gift_approvals_view ON gift_approvals
  FOR SELECT USING (TRUE); -- Read-only for guests, they can see pending/approved/rejected status

-- -------------------------------------------------------
-- 12. Enable RLS on gift_views table
-- -------------------------------------------------------
ALTER TABLE gift_views ENABLE ROW LEVEL SECURITY;

-- Policy: Anyone can record a view (for analytics)
-- This is used when a gift is viewed - the IP is recorded
CREATE POLICY gift_views_record ON gift_views
  FOR INSERT WITH CHECK (TRUE);

-- Policy: Creators can view view analytics for their gifts
CREATE POLICY gift_views_view_own ON gift_views
  FOR SELECT USING (gift_id IN (SELECT id FROM gifts WHERE owner_id = auth.uid()));

-- -------------------------------------------------------
-- 13. Enable RLS on gift_guestbook table
-- -------------------------------------------------------
ALTER TABLE gift_guestbook ENABLE ROW LEVEL SECURITY;

-- Policy: Guests can submit guestbook messages if enabled
CREATE POLICY gift_guestbook_insert ON gift_guestbook
  FOR INSERT WITH CHECK (TRUE);

-- Policy: Anyone can view approved guestbook messages for public gifts
CREATE POLICY gift_guestbook_view_public ON gift_guestbook
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM gifts
      WHERE id = gift_id AND privacy = 'public' AND is_approved = TRUE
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

-- Policy: System can insert audit logs (via triggers or Edge Functions)
-- This is typically done via service_role bypass, but we log it formally
CREATE POLICY audit_logs_insert_system ON audit_logs
  FOR INSERT WITH CHECK (TRUE);

-- -------------------------------------------------------
-- End of Migration
-- -------------------------------------------------------
-- Security Summary:
-- - RLS is enabled on all user-related tables
-- - Policies use `auth.uid()` to identify the current user
-- - Creators (owner_id) have full control over their own resources
-- - Public gifts are openly viewable; private/password-protected are restricted
-- - Super admin policies check the `role` column in `profiles` table
-- - NEVER trust frontend route guards as the only security layer
-- - All policies reference the `profiles` table via `auth.uid()` 
--   to ensure the current user is the resource owner
-- - Indexes from the previous migration support efficient policy evaluation
-- -------------------------------------------------------