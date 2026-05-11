create table if not exists public.ride_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  driver_id uuid not null references public.profiles(id) on delete cascade,
  driver_name text not null,
  home_area text not null,
  destination text not null,
  departure_time text not null,
  return_time text default '17:00',
  max_seats integer not null default 3,
  current_members integer not null default 1,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
