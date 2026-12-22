-- Fixes for migrations 001-002. Run after 003.

-- 1. Super admin check without recursive RLS on profiles
create or replace function private.is_super_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'super_admin'
  );
$$;
revoke all on function private.is_super_admin() from public;
grant execute on function private.is_super_admin() to authenticated;

drop policy if exists profiles_read_super_admin on public.profiles;
create policy profiles_read_super_admin on public.profiles
  for select to authenticated using (private.is_super_admin());

-- Role changes are done only with service_role or the SQL editor.
-- Column grants below stop users from editing role, email or quotas.
drop policy if exists profiles_update_super_admin on public.profiles;
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());
drop trigger if exists trg_profiles_role_change on public.profiles;
drop function if exists public.prevent_self_role_change();

drop policy if exists platform_settings_manage_super_admin on public.platform_settings;
create policy platform_settings_manage_super_admin on public.platform_settings
  for all to authenticated
  using (private.is_super_admin()) with check (private.is_super_admin());

drop policy if exists audit_logs_view_super_admin on public.audit_logs;
create policy audit_logs_view_super_admin on public.audit_logs
  for select to authenticated using (private.is_super_admin());

-- 2. Audit logs: only the server may write
drop policy if exists audit_logs_insert_system on public.audit_logs;

-- 3. Approvals: owner only
drop policy if exists gift_approvals_view on public.gift_approvals;

-- 4. Guestbook: every new message waits for approval
alter table public.gift_guestbook alter column is_approved set default false;

drop policy if exists gift_guestbook_insert on public.gift_guestbook;
create policy gift_guestbook_insert on public.gift_guestbook
  for insert to anon, authenticated
  with check (
    is_approved = false
    and exists (
      select 1 from public.gifts g
      where g.id = gift_guestbook.gift_id
        and g.privacy = 'public' and g.status = 'published'
    )
  );

drop policy if exists gift_guestbook_view_public on public.gift_guestbook;
create policy gift_guestbook_view_public on public.gift_guestbook
  for select to anon, authenticated
  using (
    is_approved = true
    and exists (
      select 1 from public.gifts g
      where g.id = gift_guestbook.gift_id
        and g.privacy = 'public' and g.status = 'published'
    )
  );

-- 5. Views: public published gifts only
drop policy if exists gift_views_record on public.gift_views;
create policy gift_views_record on public.gift_views
  for insert to anon, authenticated
  with check (
    (viewer_uuid is null or viewer_uuid = auth.uid())
    and exists (
      select 1 from public.gifts g
      where g.id = gift_views.gift_id
        and g.privacy = 'public' and g.status = 'published'
    )
  );

-- 6. Owners cannot lift a suspension
create or replace function private.protect_suspended_gift()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if old.status = 'suspended' and new.status <> 'suspended'
     and auth.uid() is not null and not private.is_super_admin() then
    raise exception 'This gift is suspended';
  end if;
  return new;
end;
$$;
drop trigger if exists trg_gifts_protect_suspended on public.gifts;
create trigger trg_gifts_protect_suspended
  before update on public.gifts
  for each row execute function private.protect_suspended_gift();

-- 7. Create a profile when a user signs up
create or replace function private.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, coalesce(new.email, ''), new.raw_user_meta_data ->> 'full_name')
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

insert into public.profiles (id, email)
select id, coalesce(email, '') from auth.users
on conflict (id) do nothing;

-- 8. Explicit grants
revoke all on all tables in schema public from anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;
grant all on all tables in schema public to service_role;

grant select on public.gifts, public.gift_sections, public.gift_photos,
  public.gift_videos, public.gift_messages, public.gift_music,
  public.gift_timeline, public.gift_languages, public.platform_settings
  to anon, authenticated;

grant insert, update, delete on public.gifts, public.gift_sections,
  public.gift_photos, public.gift_videos, public.gift_messages,
  public.gift_music, public.gift_timeline, public.gift_languages,
  public.platform_settings to authenticated;

grant select, insert, update, delete
  on public.gift_upload_tokens, public.gift_approvals to authenticated;

grant select on public.profiles, public.audit_logs, public.gift_views to authenticated;
grant update (full_name, avatar_url, language_preference) on public.profiles to authenticated;

grant insert (gift_id, viewer_uuid, consent) on public.gift_views to anon, authenticated;

-- sender_email is never readable from the browser
grant select (id, gift_id, sender_name, message, rating, is_approved, created_at)
  on public.gift_guestbook to anon, authenticated;
grant insert (gift_id, sender_name, sender_email, message, rating)
  on public.gift_guestbook to anon, authenticated;
grant update (is_approved), delete on public.gift_guestbook to authenticated;
