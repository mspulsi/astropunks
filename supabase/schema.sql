-- Astropunks database schema (ADR 0004).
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

-- Create the Profile (and grant starter Cosmetics) when an account is created. The display name comes from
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
  -- Every new player starts owning the starter Cosmetics.
  insert into public.owned_cosmetics (profile_id, cosmetic_id)
  select new.id, c.id from public.cosmetics c where c.starter
  on conflict do nothing;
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

-- ---------------------------------------------------------------------------
-- Cosmetics: a read-only catalog, and which Profile owns which Cosmetic.
-- ---------------------------------------------------------------------------

create table if not exists public.cosmetics (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slot text not null check (slot in ('trail', 'outline', 'ring')),
  description text not null default '',
  starter boolean not null default false,  -- owned by every new player
  unique (id, slot)                        -- target of loadout_cosmetics' slot check
);

alter table public.cosmetics enable row level security;

drop policy if exists "cosmetics: everyone can read" on public.cosmetics;
create policy "cosmetics: everyone can read" on public.cosmetics
  for select to anon, authenticated
  using (true);

revoke all on public.cosmetics from anon, authenticated;
grant select on public.cosmetics to anon, authenticated;

-- The catalog. Re-running the script updates these rows in place.
insert into public.cosmetics (id, name, slot, description, starter) values
  ('c0000000-0000-4000-8000-000000000001', 'Ember trail',      'trail',   'Glowing sparks follow you.',         true),
  ('c0000000-0000-4000-8000-000000000002', 'Frost trail',      'trail',   'A cold mist in your wake.',          true),
  ('c0000000-0000-4000-8000-000000000003', 'Neon outline',     'outline', 'A bright edge around your character.', true),
  ('c0000000-0000-4000-8000-000000000004', 'Shadow outline',   'outline', 'A dark, smoky edge.',                false),
  ('c0000000-0000-4000-8000-000000000005', 'Gold avatar ring', 'ring',    'A gold ring around your avatar.',    false),
  ('c0000000-0000-4000-8000-000000000006', 'Leaf ring',        'ring',    'A ring of green leaves.',            false)
on conflict (id) do update
  set name = excluded.name, slot = excluded.slot,
      description = excluded.description, starter = excluded.starter;

create table if not exists public.owned_cosmetics (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  cosmetic_id uuid not null references public.cosmetics (id) on delete cascade,
  unlocked_at timestamptz not null default now(),
  primary key (profile_id, cosmetic_id)
);

alter table public.owned_cosmetics enable row level security;

-- Players can see what they own but cannot grant themselves anything; rows are
-- created by the sign-up trigger (starters) or by grant_cosmetic.sql (demos).
drop policy if exists "owned_cosmetics: owner can read" on public.owned_cosmetics;
create policy "owned_cosmetics: owner can read" on public.owned_cosmetics
  for select to authenticated
  using ((select auth.uid()) = profile_id);

revoke all on public.owned_cosmetics from anon, authenticated;
grant select on public.owned_cosmetics to authenticated;

-- Players who signed up before starters existed get them too.
insert into public.owned_cosmetics (profile_id, cosmetic_id)
select p.id, c.id from public.profiles p cross join public.cosmetics c where c.starter
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Loadouts: a named Role + equipped Cosmetics. At most one active per Profile.
-- ---------------------------------------------------------------------------

create table if not exists public.loadouts (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 32),
  role text not null check (role in ('damager', 'support_tank', 'healer_enhancer')),
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, profile_id)  -- target of loadout_cosmetics' owner check
);

create unique index if not exists loadouts_one_active_per_profile
  on public.loadouts (profile_id) where is_active;

alter table public.loadouts enable row level security;

drop policy if exists "loadouts: owner can read" on public.loadouts;
create policy "loadouts: owner can read" on public.loadouts
  for select to authenticated using ((select auth.uid()) = profile_id);
drop policy if exists "loadouts: owner can create" on public.loadouts;
create policy "loadouts: owner can create" on public.loadouts
  for insert to authenticated with check ((select auth.uid()) = profile_id);
drop policy if exists "loadouts: owner can update" on public.loadouts;
create policy "loadouts: owner can update" on public.loadouts
  for update to authenticated
  using ((select auth.uid()) = profile_id) with check ((select auth.uid()) = profile_id);
drop policy if exists "loadouts: owner can delete" on public.loadouts;
create policy "loadouts: owner can delete" on public.loadouts
  for delete to authenticated using ((select auth.uid()) = profile_id);

-- Clients write only name and role; is_active changes through set_active_loadout().
revoke all on public.loadouts from anon;
revoke insert, update, delete on public.loadouts from authenticated;
grant select, delete on public.loadouts to authenticated;
grant insert (name, role), update (name, role) on public.loadouts to authenticated;

-- A player's first Loadout becomes active automatically.
create or replace function public.loadouts_before_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.is_active := not exists (
    select 1 from public.loadouts where profile_id = new.profile_id and is_active
  );
  return new;
end;
$$;

drop trigger if exists loadouts_before_insert on public.loadouts;
create trigger loadouts_before_insert
  before insert on public.loadouts
  for each row execute function public.loadouts_before_insert();

create or replace function public.loadouts_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists loadouts_touch on public.loadouts;
create trigger loadouts_touch
  before update on public.loadouts
  for each row execute function public.loadouts_touch();

-- Deleting the active Loadout activates the most recently updated one left.
-- Skipped when the whole Profile is being deleted.
create or replace function public.loadouts_after_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.is_active and exists (select 1 from public.profiles where id = old.profile_id) then
    update public.loadouts set is_active = true
    where id = (
      select id from public.loadouts
      where profile_id = old.profile_id
      order by updated_at desc
      limit 1
    );
  end if;
  return old;
end;
$$;

drop trigger if exists loadouts_after_delete on public.loadouts;
create trigger loadouts_after_delete
  after delete on public.loadouts
  for each row execute function public.loadouts_after_delete();

revoke execute on function public.loadouts_before_insert() from public, anon, authenticated;
revoke execute on function public.loadouts_touch() from public, anon, authenticated;
revoke execute on function public.loadouts_after_delete() from public, anon, authenticated;

-- Makes one of the caller's Loadouts active and clears the flag on the others.
-- Called as POST /rest/v1/rpc/set_active_loadout {"loadout_id": "..."}.
create or replace function public.set_active_loadout(loadout_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.loadouts l where l.id = loadout_id and l.profile_id = auth.uid()
  ) then
    raise exception 'Loadout not found' using errcode = 'P0002';
  end if;
  update public.loadouts l set is_active = false
  where l.profile_id = auth.uid() and l.is_active and l.id <> loadout_id;
  update public.loadouts l set is_active = true where l.id = loadout_id;
end;
$$;

revoke execute on function public.set_active_loadout(uuid) from public, anon;
grant execute on function public.set_active_loadout(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Loadout Cosmetics: what a Loadout has equipped, one per slot. The foreign
-- keys make the database itself refuse a Cosmetic the player does not own,
-- a Loadout that is not theirs, or a slot that does not match the Cosmetic.
-- ---------------------------------------------------------------------------

create table if not exists public.loadout_cosmetics (
  loadout_id uuid not null,
  profile_id uuid not null default auth.uid(),
  slot text not null,
  cosmetic_id uuid not null,
  primary key (loadout_id, slot),
  foreign key (loadout_id, profile_id)
    references public.loadouts (id, profile_id) on delete cascade,
  foreign key (profile_id, cosmetic_id)
    references public.owned_cosmetics (profile_id, cosmetic_id) on delete cascade,
  foreign key (cosmetic_id, slot)
    references public.cosmetics (id, slot)
);

alter table public.loadout_cosmetics enable row level security;

drop policy if exists "loadout_cosmetics: owner can read" on public.loadout_cosmetics;
create policy "loadout_cosmetics: owner can read" on public.loadout_cosmetics
  for select to authenticated using ((select auth.uid()) = profile_id);
drop policy if exists "loadout_cosmetics: owner can equip" on public.loadout_cosmetics;
create policy "loadout_cosmetics: owner can equip" on public.loadout_cosmetics
  for insert to authenticated with check ((select auth.uid()) = profile_id);
drop policy if exists "loadout_cosmetics: owner can unequip" on public.loadout_cosmetics;
create policy "loadout_cosmetics: owner can unequip" on public.loadout_cosmetics
  for delete to authenticated using ((select auth.uid()) = profile_id);

revoke all on public.loadout_cosmetics from anon;
revoke insert, update, delete on public.loadout_cosmetics from authenticated;
grant select, delete on public.loadout_cosmetics to authenticated;
grant insert (loadout_id, cosmetic_id) on public.loadout_cosmetics to authenticated;

-- The slot always comes from the catalog, so clients only send the Cosmetic.
create or replace function public.loadout_cosmetics_fill_slot()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.slot := (select c.slot from public.cosmetics c where c.id = new.cosmetic_id);
  return new;
end;
$$;

drop trigger if exists loadout_cosmetics_fill_slot on public.loadout_cosmetics;
create trigger loadout_cosmetics_fill_slot
  before insert on public.loadout_cosmetics
  for each row execute function public.loadout_cosmetics_fill_slot();

revoke execute on function public.loadout_cosmetics_fill_slot() from public, anon, authenticated;

-- Replaces everything a Loadout has equipped in one transaction: either the
-- whole new set is saved or, if any Cosmetic is refused, nothing changes.
-- Runs with the caller's permissions, so all the rules above still apply.
-- Called as POST /rest/v1/rpc/set_loadout_cosmetics {"loadout_id", "cosmetic_ids"}.
create or replace function public.set_loadout_cosmetics(loadout_id uuid, cosmetic_ids uuid[])
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not exists (select 1 from public.loadouts l where l.id = loadout_id) then
    raise exception 'Loadout not found' using errcode = 'P0002';
  end if;
  delete from public.loadout_cosmetics lc where lc.loadout_id = set_loadout_cosmetics.loadout_id;
  insert into public.loadout_cosmetics (loadout_id, cosmetic_id)
  select set_loadout_cosmetics.loadout_id, unnest(cosmetic_ids);
end;
$$;

revoke execute on function public.set_loadout_cosmetics(uuid, uuid[]) from public, anon;
grant execute on function public.set_loadout_cosmetics(uuid, uuid[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Level Results (ticket 04): one row per finished Level per player. Results
-- are made on the phone, queued there while offline and uploaded later
-- (ADR 0005). The phone picks the id, so uploading the same result twice
-- (e.g. after a dropped connection) is ignored instead of making a copy.
-- ---------------------------------------------------------------------------

create table if not exists public.level_results (
  id uuid primary key,                       -- made on the device
  profile_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  level text not null check (char_length(level) between 1 and 32),
  role text not null check (role in ('damager', 'support_tank', 'healer_enhancer')),
  party_size int not null check (party_size between 1 and 10),  -- 1: Practice Solo
  outcome text not null check (outcome in ('won', 'failed')),
  duration_seconds int not null check (duration_seconds between 0 and 86400),
  finished_at timestamptz not null,
  uploaded_at timestamptz not null default now()
);

create index if not exists level_results_by_profile
  on public.level_results (profile_id, finished_at desc);

alter table public.level_results enable row level security;

drop policy if exists "level_results: owner can read" on public.level_results;
create policy "level_results: owner can read" on public.level_results
  for select to authenticated using ((select auth.uid()) = profile_id);
drop policy if exists "level_results: owner can create" on public.level_results;
create policy "level_results: owner can create" on public.level_results
  for insert to authenticated with check ((select auth.uid()) = profile_id);
drop policy if exists "level_results: owner can delete" on public.level_results;
create policy "level_results: owner can delete" on public.level_results
  for delete to authenticated using ((select auth.uid()) = profile_id);

-- A result is a record of what happened: it can be deleted, never edited.
revoke all on public.level_results from anon;
revoke insert, update, delete on public.level_results from authenticated;
grant select, delete on public.level_results to authenticated;
grant insert (id, level, role, party_size, outcome, duration_seconds, finished_at)
  on public.level_results to authenticated;
