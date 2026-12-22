# Database Design — Digital Gift Platform

## Overview

This document describes the PostgreSQL database schema for the "Every Memory Has Its Own Home" Digital Gift Platform.

The schema is designed to be normalized, secure, and scalable. It supports:
- Multi-user gift creation and management
- Four language support (Khmer, English, Chinese Simplified, French)
- Public, password-protected, and private gifts
- Guest uploads with creator approval
- Media storage isolation
- Audit logging and platform settings

## Entity-Relationship Diagram (ERD)

```mermaid
erDiagram
    PROFILES ||--o{GIFTS} : "creates"
    GIFT ||--o{GIFT_PHOTOS} : "has photos"
    GIFT ||--o{GIFT_VIDEOS} : "has videos"
    GIFT ||--o{GIFT_MESSAGES} : "has messages"
    GIFT ||--o{GIFT_MUSIC} : "has music"
    GIFT ||--o{GIFT_TIMELINE} : "has timeline"
    GIFT ||--o{GIFT_LANGUAGES} : "supports languages"
    GIFT ||--o{GIFT_UPLOAD_TOKENS} : "uses upload tokens"
    GIFT ||--o{GIFT_APPROVALS} : "has approvals"
    GIFT ||--o{GIFT_VIEWS} : "receives views"
    GIFT ||--o{GIFT_GUESTBOOK} : "has guestbook entries"
    
    PROFILES {
        id UUID [PK]
        email VARCHAR [UNIQUE]
        full_name VARCHAR
        avatar_url TEXT
        role VARCHAR [default: 'creator']
        language_preference VARCHAR [default: 'en']
        storage_usage_bytes BIGINT [default: 0]
        gift_count INTEGER [default: 0]
        created_at TIMESTAMP
        updated_at TIMESTAMP
    }
    
    GIFTS {
        id UUID [PK]
        owner_id UUID [FK -> profiles.id]
        slug VARCHAR [UNIQUE]
        category VARCHAR
        recipient_name VARCHAR
        sender_name VARCHAR
        theme VARCHAR
        language VARCHAR
        privacy VARCHAR
        status VARCHAR
        cover_image_path TEXT
        password_hash TEXT
        scheduled_publish_at TIMESTAMP
        created_at TIMESTAMP
        published_at TIMESTAMP
        updated_at TIMESTAMP
    }
    
    GIFT_SECTIONS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        section_name VARCHAR
        section_order INTEGER
        config JSONB
        created_at TIMESTAMP
    }
    
    GIFT_PHOTOS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        storage_path TEXT
        file_name TEXT
        file_size_bytes BIGINT
        mime_type VARCHAR
        width INTEGER
        height INTEGER
        caption TEXT
        is_cover BOOLEAN [default: false]
        upload_order INTEGER [default: 0]
        created_at TIMESTAMP
    }
    
    GIFT_VIDEOS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        storage_path TEXT
        file_name TEXT
        file_size_bytes BIGINT
        mime_type VARCHAR
        duration_seconds INTEGER
        thumbnail_path TEXT
        upload_order INTEGER [default: 0]
        created_at TIMESTAMP
    }
    
    GIFT_MESSAGES {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        recipient_name VARCHAR [default: '']
        sender_name VARCHAR [default: '']
        title VARCHAR [default: 'Letter']
        content TEXT [not null]
        font_family VARCHAR [default: 'serif']
        font_size INTEGER [default: 14]
        text_alignment VARCHAR [default: 'left']
        letter_theme VARCHAR [default: 'default']
        created_at TIMESTAMP
        updated_at TIMESTAMP
    }
    
    GIFT_MUSIC {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        storage_path TEXT
        file_name TEXT
        file_size_bytes BIGINT
        mime_type VARCHAR
        duration_seconds INTEGER
        title VARCHAR
        artist VARCHAR
        is_muted BOOLEAN [default: false]
        volume_level INTEGER [default: 80, check: between 0 and 100]
        created_at TIMESTAMP
    }
    
    GIFT_TIMELINE {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        date TIMESTAMP
        description TEXT
        title VARCHAR [default: 'Memory']
        image_path TEXT
        sort_order INTEGER [default: 0]
        created_at TIMESTAMP
    }
    
    GIFT_LANGUAGES {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        language VARCHAR [check: in ('en','km','zh','fr')]
        is_active BOOLEAN [default: true]
        created_at TIMESTAMP
        UNIQUE (gift_id, language)
    }
    
    GIFT_UPLOAD_TOKENS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        token UUID [UNIQUE]
        role VARCHAR [default: 'guest']
        can_upload_photos BOOLEAN [default: true]
        can_upload_videos BOOLEAN [default: false]
        can_upload_audio BOOLEAN [default: false]
        max_uploads INTEGER [default: 10]
        expires_at TIMESTAMP [not null]
        used_count INTEGER [default: 0]
        is_revoked BOOLEAN [default: false]
        created_at TIMESTAMP
    }
    
    GIFT_APPROVALS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        upload_id UUID [not null]
        action VARCHAR [default: 'pending', check: in ('pending','approved','rejected')]
        approved_by UUID [FK -> profiles.id]
        approved_at TIMESTAMP
        media_id UUID
        created_at TIMESTAMP
        updated_at TIMESTAMP
    }
    
    GIFT_VIEWS {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        viewer_ip INET
        viewer_uuid UUID
        viewed_at TIMESTAMP [default: now()]
        consent BOOLEAN [default: false]
        UNIQUE (gift_id, viewer_ip, viewer_uuid)
    }
    
    GIFT_GUESTBOOK {
        id UUID [PK]
        gift_id UUID [FK -> gifts.id]
        sender_name VARCHAR [not null]
        sender_email VARCHAR
        message TEXT [not null]
        rating INTEGER [check: between 1 and 5]
        is_approved BOOLEAN [default: true]
        created_at TIMESTAMP
    }
    
    PLATFORM_SETTINGS {
        key VARCHAR [PRIMARY KEY]
        value TEXT
        value_type VARCHAR [default: 'string', check: in ('string','number','boolean','json')]
        description TEXT
        updated_at TIMESTAMP
    }
    
    AUDIT_LOGS {
        id UUID [PK]
        user_id UUID [FK -> profiles.id]
        action VARCHAR [not null]
        target_type VARCHAR
        target_id UUID
        details JSONB [default: '{}']
        ip_address INET
        created_at TIMESTAMP [default: now()]
    }
```

## Table Descriptions

### 1. `profiles`
- Links Supabase auth users to platform profiles
- Stores role (creator/super_admin), language preference, storage usage
- One row per authenticated user
- `id` references `auth.users(id)` with ON DELETE CASCADE

### 2. `gifts`
- Core gift metadata
- Each gift belongs to one owner (creator)
- Unique slug for public URL generation
- Category, recipient/sender names, theme, language, privacy, status
- Supports scheduled publishing and password protection
- **Key fields**: `owner_id`, `slug`, `privacy`, `status`, `scheduled_publish_at`

### 3. `gift_sections`
- Organizes gift content into logical sections
- Each section has a name, order, and JSON config (colors, fonts, layout)
- Supports future features like memory timelines, message sections

### 4. `gift_photos`
- References photos/videos stored in Supabase Storage
- Stores metadata: dimensions, caption, cover flag, upload order
- **Path format**: `gifts/{owner_id}/{gift_id}/photo{number}.jpg`

### 5. `gift_videos`
- Same structure as gift_photos but for video files
- Stores duration, thumbnail paths

### 6. `gift_messages`
- The letter/letter content editor content
- Fields: recipient, sender, title, content, font settings, theme
- Live preview support during editing

### 7. `gift_music`
- Music/audio player configuration
- Duration, title, artist, volume level, mute state
- Linked to storage path for the audio file

### 8. `gift_timeline`
- Memory timeline entries with dates and descriptions
- Sort order for chronological display
- Optional thumbnail images

### 9. `gift_languages`
- Language configuration per gift
- Supports multiple languages per gift
- Unique constraint: one active language combo per gift
- Languages: en, km, zh, fr

### 10. `gift_upload_tokens`
- Secure, gift-specific, revocable upload tokens
- For guest upload system (Feature 11)
- Each token has: permissions (photos/videos/audio), max uploads, expiration
- Tokens are single-use or limited-use, then revoked
- **Security**: Tokens are generated server-side, never exposed to client

### 11. `gift_approvals`
- Creator approval/rejection of guest uploads
- Links the upload to the actual media record (gift_photos, gift_videos, etc.)
- Tracks who approved and when
- Status: pending, approved, rejected

### 12. `gift_views`
- Tracks gift views for analytics and rate limiting
- Unique constraint per (gift_id, ip, viewer_uuid) to prevent double-counting
- IP address for rate limiting password attempts

### 13. `gift_guestbook`
- Guestbook messages from recipients/guests
- Optional rating (1-5)
- Approval system for creator moderation
- Messages are approved/rejected by the creator

### 14. `platform_settings`
- Global platform configuration
- Key-value store for settings like:
  - Site name
  - Max file sizes
  - Allowed file types
  - Default settings
- Only super admins can modify

### 15. `audit_logs`
- Records administrative actions
- User who performed the action, what action, target, details, IP
- Used for security monitoring and compliance
- Super admins can view; system inserts via Edge Functions

## Indexes and Performance

| Table | Index | Purpose |
|---|---|---|
| `profiles` | `idx_profiles_role` | Filter users by role |
| `profiles` | `idx_profiles_language` | Language preference queries |
| `gifts` | `idx_gifts_owner` | Creator viewing their gifts |
| `gifts` | `idx_gifts_slug` | Public URL slug lookups |
| `gifts` | `idx_gifts_category_status` | Category + status filtering |
| `gifts` | `idx_gifts_language` | Language configuration queries |
| `gifts` | `idx_gifts_privacy` | Privacy setting queries |
| `gifts` | `idx_gifts_scheduled` | Scheduled publication |
| `gift_photos` | `idx_gift_photos_gift` | Photos per gift |
| `gift_photos` | `idx_gift_photos_cover` | Cover photo queries |
| `gift_videos` | `idx_gift_videos_gift` | Videos per gift |
| `gift_messages` | `idx_gift_messages_gift` | Messages per gift |
| `gift_music` | `idx_gift_music_gift` | Music per gift |
| `gift_timeline` | `idx_gift_timeline_gift` | Timeline entries per gift |
| `gift_timeline` | `idx_gift_timeline_date` | Date-ordered timeline |
| `gift_languages` | `idx_gift_languages_gift` | Languages per gift |
| `gift_upload_tokens` | `idx_gift_upload_tokens_gift` | Tokens per gift |
| `gift_upload_tokens` | `idx_gift_upload_tokens_token` | Token single-use lookups |
| `gift_approvals` | `idx_gift_approvals_gift` | Approvals per gift |
| `gift_views` | `idx_gift_views_gift` | View analytics per gift |
| `gift_guestbook` | `idx_gift_guestbook_gift` | Guestbook messages per gift |
| `audit_logs` | `idx_audit_logs_action` | Action type filtering |
| `audit_logs` | `idx_audit_logs_user` | User action history |
| `audit_logs` | `idx_audit_logs_target` | Target resource filtering |

## Unique Constraints

| Table | Constraint | Purpose |
|---|---|---|
| `profiles` | `email UNIQUE` | Each user has unique email |
| `gifts` | `slug UNIQUE` | Each gift has unique URL slug |
| `gift_languages` | `UNIQUE (gift_id, language)` | A gift can't have duplicate language entries |
| `gift_upload_tokens` | `token UNIQUE` | Each upload token is unique |
| `gift_views` | `UNIQUE (gift_id, viewer_ip, viewer_uuid)` | Prevent double-counting views |
| `platform_settings` | `key PRIMARY KEY` | Single settings row per key |

## Delete Behavior (Foreign Keys)

| Referenced Table | Referencing Table | ON DELETE Action |
|---|---|---|
| `profiles` | `gifts` | CASCADE — Delete user deletes all their gifts |
| `profiles` | `gift_sections` | CASCADE — Delete user deletes their gift sections |
| `profiles` | `gift_upload_tokens` | CASCADE — Delete user revokes all upload tokens |
| `profiles` | `audit_logs` | SET NULL — Delete user keeps logs but clears user_id |
| `gifts` | `gift_sections` | CASCADE — Delete gift deletes its sections |
| `gifts` | `gift_photos` | CASCADE — Delete gift removes its photos |
| `gifts` | `gift_videos` | CASCADE — Delete gift removes its videos |
| `gifts` | `gift_messages` | CASCADE — Delete gift removes its messages |
| `gifts` | `gift_music` | CASCADE — Delete gift removes its music |
| `gifts` | `gift_timeline` | CASCADE — Delete gift removes its timeline |
| `gifts` | `gift_languages` | CASCADE — Delete gift removes its language config |
| `gifts` | `gift_upload_tokens` | CASCADE — Delete gift revokes its tokens |
| `gifts` | `gift_approvals` | CASCADE — Delete gift removes its approvals |
| `gifts` | `gift_views` | CASCADE — Delete gift removes its view records |
| `gifts` | `gift_guestbook` | CASCADE — Delete gift removes its guestbook |
| `gift_upload_tokens` | (none direct) | — |
| `gift_approvals` | `gift_photos/videos/messages` | SET NULL — Delete token approvals but keep media if needed |

## Security Design Highlights

1. **Profiles table links to auth.users**: Ensures automatic sync with Supabase Auth
2. **All gifts have owner_id**: Every gift must have an owner — prevents orphan gifts
3. **RLS policies (separate migration)**: Row Level Security enforces ownership at the database level
4. **No plain-text passwords**: `password_hash` in gifts is for password-protected gift verification (bcrypt or similar)
5. **Unique slugs**: Prevents URL collisions and ensures each gift has a unique URL
6. **Storage path isolation**: Files organized by gift_id in paths; RLS prevents cross-user access
7. **Upload tokens are revocable**: Server-generated, time-limited, permission-scoped tokens
8. **Guestbook moderation**: Creator can approve/reject messages — guests can't edit the whole gift
9. **Audit logging**: All admin actions recorded for security and compliance
10. **Platform settings controlled**: Only super admins can modify global configuration

## Applying Migrations

### Using Supabase CLI (if installed):

```bash
# 1. Install Supabase CLI
npm install -g supabase

# 2. Link your local project to your Supabase project
supabase link --project-ref YOUR_PROJECT_REF --anon-key YOUR_ANON_KEY

# 3. Apply migrations
supabase db push

# Or manually run migrations
supabase db migrate
```

### Using Supabase SQL Editor:

1. Go to https://supabase.com/dashboard
2. Select your project
3. Go to **SQL Editor**
4. Create a new query
5. Copy and paste the migration SQL files
6. Execute each migration in order (numbered filenames)
7. Enable RLS: `ALTER TABLE table_name ENABLE ROW LEVEL SECURITY;`
8. Create policies as defined in the RLS migration

### Manual Execution:

1. Ensure the `uuid-ossp` extension is enabled
2. Run each migration file in timestamp order
3. Verify tables were created: `\dt`
4. Enable RLS on each table
5. Create the policies from the RLS migration

## Future Considerations

- **Expiration and Backup** (Phase 10): Add `expires_at` to gifts, graceful deletion lifecycle
- **Template Marketplace** (Phase 9): `gift_templates` and `template_categories` tables
- **Abuse Protection** (Phase 11): `gift_reports`, `moderation_actions` tables
- **Storage quotas**: Track `storage_usage_bytes` in profiles and enforce limits