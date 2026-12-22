-- -------------------------------------------------------
-- Migration: 20240101_005_secure_public_sharing_by_slug.sql
-- Purpose: Fix public sharing privacy.
--
-- Problem being fixed:
-- - Anonymous users could list public+published gifts and read their child rows
--   (messages, photos, etc.) because SELECT policies/grants allowed it.
-- - A shared gift must be readable ONLY when the visitor knows its slug.
--
-- What this migration does:
-- 1) Adds a SECURITY DEFINER helper to check whether a specific gift is
--    public+published (no listing). Used by guestbook/view policies.
-- 2) Removes anonymous/public SELECT policies on gifts and child tables.
-- 3) Revokes anon SELECT on gifts/child tables (authenticated keeps SELECT;
--    RLS still limits authenticated users to their own rows).
-- 4) Adds a SECURITY DEFINER function get_shared_gift(p_slug) that returns ONLY
--    the minimum fields needed for /g/:slug and ONLY for a public+published gift.
-- 5) Rebuilds guestbook/view policies to use the helper (so they keep working).
-- 6) Tightens storage: makes the 003 public-or-owner SELECT policy owner-only.
--    Keeps the 003 insert/delete policies unchanged.
-- 7) Normalizes short slugs, then enforces long slugs for new/updated rows.
--
-- IMPORTANT: This migration does NOT make gifts publicly listable.
-- -------------------------------------------------------

-- 1) Helper: is a specific gift public+published? (no listing)
create or replace function private.is_public_published_gift(p_gift_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.gifts g
    where g.id = p_gift_id
      and g.privacy = 'public'
      and g.status = 'published'
  );
$$;

revoke all on function private.is_public_published_gift(uuid) from public;
grant execute on function private.is_public_published_gift(uuid) to anon, authenticated;

-- 2) Remove public listing/read policies on gifts and child tables
drop policy if exists gifts_view_public on public.gifts;
drop policy if exists gift_sections_view_public on public.gift_sections;
drop policy if exists gift_photos_view_public on public.gift_photos;
drop policy if exists gift_videos_view_public on public.gift_videos;
drop policy if exists gift_messages_view_public on public.gift_messages;
drop policy if exists gift_music_view_public on public.gift_music;
drop policy if exists gift_timeline_view_public on public.gift_timeline;
drop policy if exists gift_languages_view_public on public.gift_languages;

-- 3) Remove anonymous listing ability (direct table reads)
-- Authenticated users keep SELECT; RLS still restricts them to their own data.
revoke select on table public.gifts from anon;
revoke select on table public.gift_sections from anon;
revoke select on table public.gift_photos from anon;
revoke select on table public.gift_videos from anon;
revoke select on table public.gift_messages from anon;
revoke select on table public.gift_music from anon;
revoke select on table public.gift_timeline from anon;
revoke select on table public.gift_languages from anon;

-- Ensure authenticated retains the SELECT grants (idempotent / explicit)
grant select on public.gifts, public.gift_sections, public.gift_photos,
  public.gift_videos, public.gift_messages, public.gift_music,
  public.gift_timeline, public.gift_languages
  to authenticated;

-- 4) SECURITY DEFINER read of ONE shared gift by slug
-- Returns only the fields required by the public /g/:slug page.
create or replace function public.get_shared_gift(p_slug text)
returns table (
  id uuid,
  slug text,
  recipient_name text,
  sender_name text,
  message_content text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    g.id,
    g.slug::text,
    g.recipient_name::text,
    g.sender_name::text,
    m.content as message_content
  from public.gifts g
  left join lateral (
    select gm.content
    from public.gift_messages gm
    where gm.gift_id = g.id
    order by gm.created_at asc
    limit 1
  ) m on true
  where g.slug = p_slug
    and g.privacy = 'public'
    and g.status = 'published'
  limit 1;
$$;

revoke all on function public.get_shared_gift(text) from public;
grant execute on function public.get_shared_gift(text) to anon, authenticated;

-- 5) Policies that depended on reading public gifts must keep working.
-- They now use private.is_public_published_gift(...) instead of subselecting gifts.

drop policy if exists gift_guestbook_insert on public.gift_guestbook;
create policy gift_guestbook_insert on public.gift_guestbook
  for insert to anon, authenticated
  with check (
    is_approved = false
    and private.is_public_published_gift(gift_id)
  );

drop policy if exists gift_guestbook_view_public on public.gift_guestbook;
create policy gift_guestbook_view_public on public.gift_guestbook
  for select to anon, authenticated
  using (
    is_approved = true
    and private.is_public_published_gift(gift_id)
  );

alter policy gift_guestbook_manage_own on public.gift_guestbook
  to authenticated;

drop policy if exists gift_views_record on public.gift_views;
create policy gift_views_record on public.gift_views
  for insert to anon, authenticated
  with check (
    (viewer_uuid is null or viewer_uuid = auth.uid())
    and private.is_public_published_gift(gift_id)
  );

-- 6) Storage: make 003 select policy owner-only (no public reads).
-- Keep 003 insert/delete policies unchanged.
drop policy if exists "storage_objects_select_public_or_owner" on storage.objects;

create policy "storage_objects_select_public_or_owner" on storage.objects
  for select to authenticated
  using (
    bucket_id in ('gift-photos', 'gift-videos', 'gift-audio')
    and private.owns_gift_path(name)
  );

-- 7) Normalize existing short slugs, then enforce long slugs.
update public.gifts
set slug = 'g-' || replace(gen_random_uuid()::text, '-', '')
where char_length(slug) < 24;

alter table public.gifts
  drop constraint if exists gifts_slug_length_check;

alter table public.gifts
  add constraint gifts_slug_length_check check (char_length(slug) >= 24);

-- -------------------------------------------------------
-- End of migration
-- -------------------------------------------------------
