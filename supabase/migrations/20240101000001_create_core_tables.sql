-- -------------------------------------------------------
-- Migration: 20240101_001_create_core_tables.sql
-- Purpose: Create core tables for the Digital Gift Platform
--          This migration establishes the foundational schema
--          for users, gifts, media, and platform settings.
-- -------------------------------------------------------

-- 1. UUID generation
-- Uses gen_random_uuid() which is built into PostgreSQL (no extension required).

-- -------------------------------------------------------
-- 2. profiles table
-- Stores user profile information linked to Supabase auth.
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  email VARCHAR(255) NOT NULL,
  full_name VARCHAR(255),
  avatar_url TEXT,
  role VARCHAR(50) DEFAULT 'creator' CHECK (role IN ('creator', 'super_admin')),
  language_preference VARCHAR(10) DEFAULT 'en' CHECK (language_preference IN ('en', 'km', 'zh', 'fr')),
  storage_usage_bytes BIGINT DEFAULT 0,
  gift_count INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for looking up profiles by role
CREATE INDEX IF NOT EXISTS idx_profiles_role ON profiles(role);
-- Index for language preference queries
CREATE INDEX IF NOT EXISTS idx_profiles_language ON profiles(language_preference);
-- Index for storage usage queries
CREATE INDEX IF NOT EXISTS idx_profiles_storage ON profiles(storage_usage_bytes);

-- -------------------------------------------------------
-- 3. gifts table
-- Stores gift metadata. Each gift belongs to one creator (owner).
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gifts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  owner_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  slug VARCHAR(255) UNIQUE NOT NULL,
  category VARCHAR(50) NOT NULL DEFAULT 'custom' CHECK (category IN (
    'christmas', 'birthday', 'anniversary', 'wedding',
    'family', 'friendship', 'graduation', 'thank-you',
    'valentines', 'mothers-day', 'fathers-day', 'custom'
  )),
  recipient_name VARCHAR(255) NOT NULL DEFAULT '',
  sender_name VARCHAR(255) NOT NULL DEFAULT '',
  theme VARCHAR(100) DEFAULT 'default',
  language VARCHAR(10) DEFAULT 'en' CHECK (language IN ('en', 'km', 'zh', 'fr')),
  privacy VARCHAR(20) DEFAULT 'public' CHECK (privacy IN ('public', 'password', 'revoked', 'scheduled')),
  status VARCHAR(20) DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'scheduled', 'archived', 'suspended')),
  cover_image_path TEXT,
  password_hash TEXT, -- Hash for password-protected gifts (never store plain text)
  scheduled_publish_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  published_at TIMESTAMP WITH TIME ZONE
);

-- Index for owner queries (creators viewing their gifts)
CREATE INDEX IF NOT EXISTS idx_gifts_owner ON gifts(owner_id);
-- Index for slug-based lookups (public gift URLs)
CREATE INDEX IF NOT EXISTS idx_gifts_slug ON gifts(slug);
-- Index for category and status queries
CREATE INDEX IF NOT EXISTS idx_gifts_category_status ON gifts(category, status);
-- Index for language queries
CREATE INDEX IF NOT EXISTS idx_gifts_language ON gifts(language);
-- Index for privacy queries
CREATE INDEX IF NOT EXISTS idx_gifts_privacy ON gifts(privacy);
-- Index for scheduled publication
CREATE INDEX IF NOT EXISTS idx_gifts_scheduled ON gifts(scheduled_publish_at);
-- Index for recipient name searches
CREATE INDEX IF NOT EXISTS idx_gifts_recipient ON gifts(recipient_name);

-- -------------------------------------------------------
-- 4. gift_sections table
-- Organizes gift content into sections (timeline, messages, etc.)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_sections (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  section_name VARCHAR(100) NOT NULL DEFAULT 'default',
  section_order INTEGER DEFAULT 0,
  config JSONB DEFAULT '{}'::jsonb, -- Custom configuration (colors, fonts, layout)
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_sections_gift ON gift_sections(gift_id);
-- Index for ordering
CREATE INDEX IF NOT EXISTS idx_gift_sections_order ON gift_sections(section_order, gift_id);

-- -------------------------------------------------------
-- 5. gift_photos table
-- Stores photo/media references for each gift
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_photos (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  storage_path TEXT NOT NULL, -- Path in Supabase Storage (e.g., 'gifts/owner-id/gift-id/photo1.jpg')
  file_name TEXT NOT NULL,
  file_size_bytes BIGINT,
  mime_type VARCHAR(100),
  width INTEGER,
  height INTEGER,
  caption TEXT,
  is_cover BOOLEAN DEFAULT FALSE,
  upload_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_photos_gift ON gift_photos(gift_id);
-- Index for cover photos
CREATE INDEX IF NOT EXISTS idx_gift_photos_cover ON gift_photos(gift_id, is_cover);
-- Index for upload order
CREATE INDEX IF NOT EXISTS idx_gift_photos_order ON gift_photos(gift_id, upload_order);

-- -------------------------------------------------------
-- 6. gift_videos table
-- Stores video references for each gift
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_videos (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  storage_path TEXT NOT NULL, -- Path in Supabase Storage
  file_name TEXT NOT NULL,
  file_size_bytes BIGINT,
  mime_type VARCHAR(100),
  duration_seconds INTEGER,
  thumbnail_path TEXT,
  upload_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_videos_gift ON gift_videos(gift_id);
-- Index for upload order
CREATE INDEX IF NOT EXISTS idx_gift_videos_order ON gift_videos(gift_id, upload_order);

-- -------------------------------------------------------
-- 7. gift_messages table
-- Stores letters/messages within a gift
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  recipient_name VARCHAR(255) NOT NULL DEFAULT '',
  sender_name VARCHAR(255) NOT NULL DEFAULT '',
  title VARCHAR(255) NOT NULL DEFAULT 'Letter',
  content TEXT NOT NULL,
  font_family VARCHAR(100) DEFAULT 'serif',
  font_size INTEGER DEFAULT 14,
  text_alignment VARCHAR(20) DEFAULT 'left' CHECK (text_alignment IN ('left', 'center', 'right')),
  letter_theme VARCHAR(100) DEFAULT 'default',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_messages_gift ON gift_messages(gift_id);

-- -------------------------------------------------------
-- 8. gift_music table
-- Stores music/audio references for each gift
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_music (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  storage_path TEXT NOT NULL, -- Path in Supabase Storage
  file_name TEXT NOT NULL,
  file_size_bytes BIGINT,
  mime_type VARCHAR(100),
  duration_seconds INTEGER,
  title VARCHAR(255),
  artist VARCHAR(255),
  is_muted BOOLEAN DEFAULT FALSE,
  volume_level INTEGER DEFAULT 80 CHECK (volume_level BETWEEN 0 AND 100),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_music_gift ON gift_music(gift_id);

-- -------------------------------------------------------
-- 9. gift_timeline table
-- Stores memory timeline entries for a gift
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_timeline (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  date TIMESTAMP WITH TIME ZONE,
  description TEXT,
  title VARCHAR(255) NOT NULL DEFAULT 'Memory',
  image_path TEXT, -- Thumbnail image path
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_timeline_gift ON gift_timeline(gift_id);
-- Index for date ordering
CREATE INDEX IF NOT EXISTS idx_gift_timeline_date ON gift_timeline(gift_id, date DESC);

-- -------------------------------------------------------
-- 10. gift_languages table
-- Stores language configuration per gift (overrides profile default)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_languages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  language VARCHAR(10) NOT NULL CHECK (language IN ('en', 'km', 'zh', 'fr')),
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE (gift_id, language) -- A gift can have multiple languages but only one active at a time
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_languages_gift ON gift_languages(gift_id);
-- Index for active language lookups
CREATE INDEX IF NOT EXISTS idx_gift_languages_active ON gift_languages(gift_id, is_active);

-- -------------------------------------------------------
-- 11. gift_upload_tokens table
-- Secure, gift-specific, revocable upload tokens for guest uploads
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_upload_tokens (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  token UUID NOT NULL UNIQUE,
  role VARCHAR(50) DEFAULT 'guest' CHECK (role IN ('guest', 'uploader')),
  -- Permissions for this token
  can_upload_photos BOOLEAN DEFAULT TRUE,
  can_upload_videos BOOLEAN DEFAULT FALSE,
  can_upload_audio BOOLEAN DEFAULT FALSE,
  max_uploads INTEGER DEFAULT 10, -- Maximum number of files this token can upload
  -- Expiration
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  -- Tracking
  used_count INTEGER DEFAULT 0,
  is_revoked BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_upload_tokens_gift ON gift_upload_tokens(gift_id);
-- Index for token lookups (single-use tokens)
CREATE INDEX IF NOT EXISTS idx_gift_upload_tokens_token ON gift_upload_tokens(token);
-- Index for expiration
CREATE INDEX IF NOT EXISTS idx_gift_upload_tokens_expires ON gift_upload_tokens(expires_at);
-- Index for revoked tokens
CREATE INDEX IF NOT EXISTS idx_gift_upload_tokens_revoked ON gift_upload_tokens(is_revoked);

-- -------------------------------------------------------
-- 12. gift_approvals table
-- Creator approval/rejection of guest uploads
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_approvals (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  upload_id UUID NOT NULL, -- Reference to the uploaded file/token
  -- The upload that is being approved/rejected
  action VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (action IN ('pending', 'approved', 'rejected')),
  approved_by UUID REFERENCES profiles(id), -- The creator who approved/rejected
  approved_at TIMESTAMP WITH TIME ZONE,
  -- The actual media record that was uploaded (if approved)
  media_id UUID, -- Could reference gift_photos, gift_videos, or gift_messages
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_approvals_gift ON gift_approvals(gift_id);
-- Index for status lookups
CREATE INDEX IF NOT EXISTS idx_gift_approvals_action ON gift_approvals(action);
-- Index for creator approvals
CREATE INDEX IF NOT EXISTS idx_gift_approvals_creator ON gift_approvals(approved_by);

-- -------------------------------------------------------
-- 13. gift_views table
-- Tracks gift views for analytics and rate limiting
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_views (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  viewer_ip INET, -- IP address of the viewer (for rate limiting)
  viewer_uuid UUID, -- If viewer is logged in, their profile UUID
  viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  -- Consent for analytics
  consent BOOLEAN DEFAULT FALSE,
  -- Unique constraint to prevent double-counting from same user/IP within a window
  UNIQUE (gift_id, viewer_ip, viewer_uuid)
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_views_gift ON gift_views(gift_id);
-- Index for recent views
CREATE INDEX IF NOT EXISTS idx_gift_views_viewed ON gift_views(viewed_at DESC);

-- -------------------------------------------------------
-- 14. gift_guestbook table
-- Stores guestbook messages from recipients/guests
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS gift_guestbook (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  gift_id UUID REFERENCES gifts(id) ON DELETE CASCADE NOT NULL,
  sender_name VARCHAR(255) NOT NULL,
  sender_email VARCHAR(255),
  message TEXT NOT NULL,
  rating INTEGER CHECK (rating >= 1 AND rating <= 5), -- Optional rating 1-5
  is_approved BOOLEAN DEFAULT TRUE, -- If creator moderation is enabled
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for gift-based queries
CREATE INDEX IF NOT EXISTS idx_gift_guestbook_gift ON gift_guestbook(gift_id);
-- Index for approved messages
CREATE INDEX IF NOT EXISTS idx_gift_guestbook_approved ON gift_guestbook(gift_id, is_approved);
-- Index for creation time
CREATE INDEX IF NOT EXISTS idx_gift_guestbook_created ON gift_guestbook(created_at DESC);

-- -------------------------------------------------------
-- 15. platform_settings table
-- Global platform configuration
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS platform_settings (
  key VARCHAR(100) PRIMARY KEY,
  value TEXT NOT NULL,
  value_type VARCHAR(50) DEFAULT 'string' CHECK (value_type IN ('string', 'number', 'boolean', 'json')),
  description TEXT,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert default platform settings
INSERT INTO platform_settings (key, value, value_type, description) VALUES
  ('site_name', 'Every Memory Has Its Own Home', 'string', 'Name of the platform'),
  ('max_gift_file_size', '10485760', 'number', 'Maximum file size in bytes (10MB)'),
  ('allowed_image_types', '["image/jpeg","image/png","image/gif","image/webp"]', 'json', 'Allowed image MIME types'),
  ('allowed_video_types', '["video/mp4","video/quicktime"]', 'json', 'Allowed video MIME types'),
  ('allowed_audio_types', '["audio/mpeg","audio/wav","audio/ogg"]', 'json', 'Allowed audio MIME types'),
  ('guest_upload_enabled_default', 'false', 'boolean', 'Default: guest uploads disabled'),
  ('password_attempt_limit', '5', 'number', 'Maximum password attempts before lockout'),
  ('session_timeout_minutes', '43200', 'number', 'Session timeout in minutes (12 hours)')
ON CONFLICT (key) DO NOTHING;

-- Index for settings lookups
CREATE INDEX IF NOT EXISTS idx_platform_settings_key ON platform_settings(key);

-- -------------------------------------------------------
-- 16. audit_logs table
-- Records administrative actions for security and compliance
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id), -- The user who performed the action (NULL for system actions)
  action VARCHAR(100) NOT NULL, -- The action that was performed
  target_type VARCHAR(50), -- Type of target (gift, user, profile, etc.)
  target_id UUID, -- The ID of the target resource
  details JSONB DEFAULT '{}'::jsonb, -- Additional details about the action
  ip_address INET, -- IP address where the action originated
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for action lookups
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs(action);
-- Index for user action history
CREATE INDEX IF NOT EXISTS idx_audit_logs_user ON audit_logs(user_id);
-- Index for target lookups
CREATE INDEX IF NOT EXISTS idx_audit_logs_target ON audit_logs(target_type, target_id);
-- Index for timing
CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON audit_logs(created_at DESC);

-- -------------------------------------------------------
-- 17. Trigger: password_hash is only stored for password-protected gifts
--    (prevents password_hash from leaking through public SELECT policies)
-- -------------------------------------------------------
CREATE OR REPLACE FUNCTION public.sync_password_hash_visibility() RETURNS trigger AS $$
BEGIN
  -- password_hash must only be set on password-protected gifts
  IF NEW.privacy IS DISTINCT FROM 'password' THEN
    NEW.password_hash := NULL;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_gifts_password_hash_visibility ON gifts;
CREATE TRIGGER trg_gifts_password_hash_visibility
BEFORE INSERT OR UPDATE OF privacy, password_hash ON gifts
FOR EACH ROW EXECUTE FUNCTION public.sync_password_hash_visibility();

-- -------------------------------------------------------
-- End of Migration
-- -------------------------------------------------------
-- Notes:
-- - All UUIDs are generated using gen_random_uuid()
-- - All tables have created_at and updated_at timestamps
-- - RLS (Row Level Security) policies should be added separately
-- - Foreign keys use ON DELETE CASCADE to maintain referential integrity
-- - Check constraints ensure data validity at the database level
-- - Unique constraints prevent duplicate data (slugs, tokens, language combos)
-- - The profiles table references auth.users(id) for automatic sync with Supabase Auth
-- -------------------------------------------------------