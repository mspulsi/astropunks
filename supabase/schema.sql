-- Co-op Game database schema (ADR 0004).
-- Paste into the Supabase SQL Editor and click Run. Safe to re-run: every
-- statement is idempotent, so run the whole file again after any change.

-- ---------------------------------------------------------------------------
-- Profile: one row per auth user, created automatically on sign-up.
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (char_length(btrim(display_name)) between 1 and 32),
  avatar text,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- A signed-in player can read and update only their own row. There is no
-- insert policy (the sign-up trigger creates the row) and no delete policy
-- (delete_account() removes the auth user, which cascades).
drop policy if exists "profiles: owner can read" on public.profiles;
create policy "profiles: owner can read" on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "profiles: owner can update" on public.profiles;
create policy "profiles: owner can update" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Only display_name and avatar are editable; anonymous visitors get nothing.
revoke all on public.profiles from anon;
revoke insert, update, delete on public.profiles from authenticated;
grant select on public.profiles to authenticated;
grant update (display_name, avatar) on public.profiles to authenticated;

-- Create the Profile when an account is created. The display name comes from
-- the sign-up request's user metadata.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    left(coalesce(nullif(btrim(new.raw_user_meta_data ->> 'display_name'), ''), 'Player'), 32)
  );
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Account deletion: a signed-in player deletes their own auth user. Every
-- table that references it cascades, so this removes all of their data.
-- Called from the app as POST /rest/v1/rpc/delete_account.
-- ---------------------------------------------------------------------------

create or replace function public.delete_account()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from auth.users where id = auth.uid();
$$;

revoke execute on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
