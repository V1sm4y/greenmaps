create extension if not exists pgcrypto;

create table if not exists public.app_users (
  id text primary key,
  username text not null unique,
  full_name text not null,
  email text not null unique,
  title text not null,
  home_city text not null,
  preferred_mode text not null,
  weekly_eco_trips integer not null default 0,
  lifetime_carbon_saved_grams integer not null default 0,
  monthly_carbon_saved_grams integer not null default 0,
  lifetime_fuel_savings_inr double precision not null default 0,
  greener_trips_completed integer not null default 0,
  streak_days integer not null default 0,
  eco_percentile integer not null default 0,
  consistency_percentile integer not null default 0,
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.user_settings (
  user_id text primary key references public.app_users(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.trip_history (
  id text primary key,
  user_id text not null references public.app_users(id) on delete cascade,
  payload jsonb not null,
  occurred_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists trip_history_user_id_occurred_at_idx
  on public.trip_history (user_id, occurred_at desc);

alter table public.app_users enable row level security;
alter table public.user_settings enable row level security;
alter table public.trip_history enable row level security;

drop policy if exists "demo read app_users" on public.app_users;
create policy "demo read app_users"
on public.app_users
for select
to anon, authenticated
using (true);

drop policy if exists "demo write app_users" on public.app_users;
create policy "demo write app_users"
on public.app_users
for insert
to anon, authenticated
with check (true);

drop policy if exists "demo update app_users" on public.app_users;
create policy "demo update app_users"
on public.app_users
for update
to anon, authenticated
using (true)
with check (true);

drop policy if exists "demo read user_settings" on public.user_settings;
create policy "demo read user_settings"
on public.user_settings
for select
to anon, authenticated
using (true);

drop policy if exists "demo write user_settings" on public.user_settings;
create policy "demo write user_settings"
on public.user_settings
for insert
to anon, authenticated
with check (true);

drop policy if exists "demo update user_settings" on public.user_settings;
create policy "demo update user_settings"
on public.user_settings
for update
to anon, authenticated
using (true)
with check (true);

drop policy if exists "demo read trip_history" on public.trip_history;
create policy "demo read trip_history"
on public.trip_history
for select
to anon, authenticated
using (true);

drop policy if exists "demo write trip_history" on public.trip_history;
create policy "demo write trip_history"
on public.trip_history
for insert
to anon, authenticated
with check (true);

drop policy if exists "demo update trip_history" on public.trip_history;
create policy "demo update trip_history"
on public.trip_history
for update
to anon, authenticated
using (true)
with check (true);

drop policy if exists "demo delete trip_history" on public.trip_history;
create policy "demo delete trip_history"
on public.trip_history
for delete
to anon, authenticated
using (true);

insert into public.app_users (
  id,
  username,
  full_name,
  email,
  title,
  home_city,
  preferred_mode,
  weekly_eco_trips,
  lifetime_carbon_saved_grams,
  monthly_carbon_saved_grams,
  lifetime_fuel_savings_inr,
  greener_trips_completed,
  streak_days,
  eco_percentile,
  consistency_percentile
)
values
  (
    'asha-raman',
    'asha.raman',
    'Asha Raman',
    'asha.raman@gmail.com',
    'UX student commuter',
    'Chennai',
    'transit',
    10,
    184200,
    28750,
    12480,
    132,
    41,
    92,
    88
  ),
  (
    'rohan-iyer',
    'rohan.iyer',
    'Rohan Iyer',
    'rohan.iyer@gmail.com',
    'Operations analyst',
    'Chennai',
    'twoWheeler',
    8,
    149600,
    23640,
    9680,
    109,
    26,
    84,
    79
  )
on conflict (id) do update
set
  username = excluded.username,
  full_name = excluded.full_name,
  email = excluded.email,
  title = excluded.title,
  home_city = excluded.home_city,
  preferred_mode = excluded.preferred_mode,
  weekly_eco_trips = excluded.weekly_eco_trips,
  lifetime_carbon_saved_grams = excluded.lifetime_carbon_saved_grams,
  monthly_carbon_saved_grams = excluded.monthly_carbon_saved_grams,
  lifetime_fuel_savings_inr = excluded.lifetime_fuel_savings_inr,
  greener_trips_completed = excluded.greener_trips_completed,
  streak_days = excluded.streak_days,
  eco_percentile = excluded.eco_percentile,
  consistency_percentile = excluded.consistency_percentile,
  updated_at = timezone('utc', now());
