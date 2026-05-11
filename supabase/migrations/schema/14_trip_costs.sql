create table if not exists public.trip_costs (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.ride_groups(id) on delete cascade,
  driver_id uuid not null references public.profiles(id) on delete cascade,
  total_cost numeric(10,2) not null,
  fuel_cost numeric(10,2) not null default 0,
  tolls_cost numeric(10,2) not null default 0,
  other_cost numeric(10,2) not null default 0,
  passenger_count integer not null default 1,
  notes text default '',
  trip_date date not null default current_date,
  created_at timestamptz not null default now()
);
