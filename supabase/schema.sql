-- PresentMe Production Schema (Postgres + RLS + Auto-Profile Trigger + ML View)
-- Run this in Supabase SQL Editor.

create extension if not exists pgcrypto;

-- 1. User Profiles & Consent
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null default '',
  university text not null default '',
  ml_training_consent boolean not null default true,
  accepted_terms_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "Users manage own profile" on public.profiles;
create policy "Users manage own profile"
  on public.profiles for all
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Automatically create profile row on auth.users insert (works even when email confirmation is enabled)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id,
    email,
    full_name,
    university,
    ml_training_consent,
    accepted_terms_at
  )
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(new.raw_user_meta_data->>'university', ''),
    coalesce((new.raw_user_meta_data->>'ml_training_consent')::boolean, true),
    now()
  )
  on conflict (id) do update set
    email = excluded.email,
    full_name = excluded.full_name,
    university = excluded.university,
    ml_training_consent = excluded.ml_training_consent;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Campus & Exclusion Zones
create table if not exists public.campus_zones (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  name text not null,
  lat double precision not null,
  lng double precision not null,
  radius_meters double precision not null default 150,
  is_exclusion boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.campus_zones enable row level security;

drop policy if exists "Users manage own zones" on public.campus_zones;
create policy "Users manage own zones"
  on public.campus_zones for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 3. Subjects
create table if not exists public.subjects (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  name text not null,
  code text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.subjects enable row level security;

drop policy if exists "Users manage own subjects" on public.subjects;
create policy "Users manage own subjects"
  on public.subjects for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 4. Timetable Slots
create table if not exists public.timetable_slots (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  day_of_week int not null check (day_of_week between 1 and 7),
  start_minutes int not null,
  end_minutes int not null,
  subject_id text not null,
  teacher_name text not null default '',
  block text not null default '',
  room_number text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.timetable_slots enable row level security;

drop policy if exists "Users manage own slots" on public.timetable_slots;
create policy "Users manage own slots"
  on public.timetable_slots for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 5. Tamper-Evident Proof Records
create table if not exists public.proof_records (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null,
  date_key text not null,
  slot_id text not null,
  subject_id text not null,
  subject_name text not null,
  slot_start_minutes int not null,
  slot_end_minutes int not null,
  timestamp_utc timestamptz not null,
  arrival_utc timestamptz,
  departure_utc timestamptz,
  lat double precision,
  lng double precision,
  accuracy_meters double precision,
  distance_from_zone_meters double precision,
  zone_name text,
  source text not null,
  is_mocked boolean not null default false,
  minutes_on_campus int not null default 0,
  status text not null,
  portal_status text not null default 'unmarked',
  previous_hash text not null,
  proof_code text not null,
  server_received_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (user_id, id)
);

-- Enforce immutable server_received_at so clients cannot backdate proofs
create or replace function public.set_proof_server_timestamp()
returns trigger
language plpgsql
as $$
begin
  if tg_op = 'INSERT' then
    new.server_received_at := now();
  else
    new.server_received_at := old.server_received_at;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_proof_server_timestamp on public.proof_records;
create trigger trg_proof_server_timestamp
  before insert or update on public.proof_records
  for each row execute function public.set_proof_server_timestamp();

-- AI Timetable Scan Rate-Limit Log (max 5/day per user)
create table if not exists public.ai_scan_logs (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.ai_scan_logs enable row level security;

drop policy if exists "Users read/insert own ai scan logs" on public.ai_scan_logs;
create policy "Users read/insert own ai scan logs"
  on public.ai_scan_logs for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

alter table public.proof_records enable row level security;

drop policy if exists "Users manage own proofs" on public.proof_records;
create policy "Users manage own proofs"
  on public.proof_records for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 6. Anonymized ML Training Dataset View (service_role only — not readable by clients)
create or replace view public.ml_training_attendance_dataset as
select
  encode(digest(pr.user_id::text, 'sha256'), 'hex') as anon_user_hash,
  pr.date_key,
  extract(isodow from pr.date_key::date)::int as day_of_week,
  pr.slot_start_minutes,
  (pr.slot_end_minutes - pr.slot_start_minutes) as slot_duration_minutes,
  pr.subject_name,
  pr.minutes_on_campus,
  pr.distance_from_zone_meters,
  pr.accuracy_meters,
  pr.source,
  pr.is_mocked,
  pr.status,
  pr.portal_status,
  (pr.status = 'present' and pr.source <> 'manual' and not pr.is_mocked and pr.portal_status = 'absent') as has_portal_dispute
from public.proof_records pr
join public.profiles p on p.id = pr.user_id
where p.ml_training_consent = true;

revoke all on public.ml_training_attendance_dataset from anon, authenticated;

-- 7. Self-service Account Deletion RPC (GDPR / DPDP compliance)
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;

-- 8. Private Storage Bucket for Timetable Screenshots
insert into storage.buckets (id, name, public)
values ('timetables', 'timetables', false)
on conflict (id) do nothing;

drop policy if exists "Users upload own timetables" on storage.objects;
create policy "Users upload own timetables"
  on storage.objects for all
  to authenticated
  using (bucket_id = 'timetables' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'timetables' and (storage.foldername(name))[1] = auth.uid()::text);
