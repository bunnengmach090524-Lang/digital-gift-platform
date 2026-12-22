-- Storage policies and function hardening.
-- Run after migrations 001 and 002.
-- Path convention: gifts/{owner_id}/{gift_id}/{filename}

-- 1. Private buckets with size and MIME limits
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('gift-photos', 'gift-photos', false, 10485760,
     array['image/jpeg','image/png','image/webp','image/gif']),
  ('gift-videos', 'gift-videos', false, 52428800,
     array['video/mp4','video/webm']),
  ('gift-audio', 'gift-audio', false, 10485760,
     array['audio/mpeg','audio/mp4','audio/ogg','audio/wav'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2. Helpers live in a schema that the API does not expose
create schema if not exists private;
grant usage on schema private to anon, authenticated;

create or replace function private.owns_gift_path(object_path text)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select object_path ~ '^gifts/[^/]+/[^/]+/[^/]+$'
    and exists (
      select 1 from public.gifts g
      where g.owner_id::text = split_part(object_path, '/', 2)
        and g.id::text = split_part(object_path, '/', 3)
        and g.owner_id = auth.uid()
    );
$$;

create or replace function private.is_public_gift_path(object_path text)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select object_path ~ '^gifts/[^/]+/[^/]+/[^/]+$'
    and exists (
      select 1 from public.gifts g
      where g.owner_id::text = split_part(object_path, '/', 2)
        and g.id::text = split_part(object_path, '/', 3)
        and g.privacy = 'public'
        and g.status = 'published'
    );
$$;

revoke all on function private.owns_gift_path(text) from public;
revoke all on function private.is_public_gift_path(text) from public;
grant execute on function private.owns_gift_path(text) to anon, authenticated;
grant execute on function private.is_public_gift_path(text) to anon, authenticated;

-- 3. Storage policies (safe to rerun)
drop policy if exists "storage_objects_select_public_or_owner" on storage.objects;
drop policy if exists "storage_objects_insert_owner" on storage.objects;
drop policy if exists "storage_objects_delete_owner" on storage.objects;

create policy "storage_objects_select_public_or_owner" on storage.objects
  for select to anon, authenticated
  using (
    bucket_id in ('gift-photos', 'gift-videos', 'gift-audio')
    and (private.is_public_gift_path(name) or private.owns_gift_path(name))
  );

create policy "storage_objects_insert_owner" on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('gift-photos', 'gift-videos', 'gift-audio')
    and private.owns_gift_path(name)
  );

create policy "storage_objects_delete_owner" on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('gift-photos', 'gift-videos', 'gift-audio')
    and private.owns_gift_path(name)
  );

drop function if exists public.storage_object_access(text, text);

-- 4. Upload-token functions: server-side (service_role) only
revoke all on function public.is_valid_upload_token(uuid) from public, anon, authenticated;
revoke all on function public.consume_upload_token(uuid) from public, anon, authenticated;
grant execute on function public.is_valid_upload_token(uuid) to service_role;
grant execute on function public.consume_upload_token(uuid) to service_role;
