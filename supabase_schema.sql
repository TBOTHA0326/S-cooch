-- S'cooch Supabase Schema
-- Run this in your Supabase SQL editor

-- Profiles table (extends auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  display_name text not null default '',
  nickname text default '',
  role text not null default 'Passenger' check (role in ('Driver', 'Passenger', 'Both')),
  home_area text default '',
  destination text default '',
  departure_time text default '07:00',
  return_time text default '17:00',
  vehicle_make text,
  vehicle_model text,
  vehicle_seats integer,
  avatar_url text,
  current_mood text,
  total_rides integer not null default 0,
  fuel_saved_litres numeric(10,2) not null default 0,
  onboarding_complete boolean not null default false,
  created_at timestamptz not null default now()
);

-- Ride groups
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

-- Group members (passengers who joined)
create table if not exists public.group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.ride_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  unique (group_id, user_id)
);

-- Ride requests
create table if not exists public.ride_requests (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.ride_groups(id) on delete cascade,
  passenger_id uuid not null references public.profiles(id) on delete cascade,
  passenger_name text not null,
  pickup_address text not null default '',
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  unique (group_id, passenger_id)
);

-- Trip costs (recorded by driver)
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

-- Passenger payment tracking
create table if not exists public.passenger_payments (
  id uuid primary key default gen_random_uuid(),
  trip_cost_id uuid not null references public.trip_costs(id) on delete cascade,
  passenger_id uuid not null references public.profiles(id) on delete cascade,
  passenger_name text not null,
  amount numeric(10,2) not null,
  status text not null default 'pending' check (status in ('pending', 'paid')),
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

-- Recurring trips (driver's planned routes)
create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  home_area text not null,
  destination text not null,
  distance_km numeric(10,2),
  schedule text not null check (schedule in ('daily', 'weekdays', 'custom_days', 'weekly', 'monthly')),
  schedule_days text[],
  departure_time text not null,
  return_time text not null,
  start_date date not null,
  end_date date,
  vehicle_make text,
  vehicle_model text,
  tank_capacity_l integer,
  fuel_type text,
  consumption_l_per_100km numeric(5,2),
  use_auto_calc boolean default false,
  fuel_cost numeric(10,2) default 0,
  tolls_cost numeric(10,2) default 0,
  other_cost numeric(10,2) default 0,
  total_cost numeric(10,2) generated always as (fuel_cost + tolls_cost + other_cost) stored,
  cost_per_passenger numeric(10,2),
  max_passengers integer not null default 3,
  recurring_approval boolean default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Trip requests (passenger requests to join a driver trip, with diversion)
create table if not exists public.trip_requests (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  passenger_id uuid not null references public.profiles(id) on delete cascade,
  pickup_location text not null,
  pickup_diversion_km numeric(6,2),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  unique (trip_id, passenger_id)
);

alter table public.trip_requests enable row level security;
create policy "Passengers can create trip requests" on public.trip_requests for insert with check (auth.uid() = passenger_id);
create policy "Passengers can view own requests" on public.trip_requests for select using (auth.uid() = passenger_id);
create policy "Drivers can view requests for their trips" on public.trip_requests for select
  using (exists (select 1 from trips t where t.id = trip_id and t.driver_id = auth.uid()));
create policy "Drivers can respond to trip requests" on public.trip_requests for update
  using (exists (select 1 from trips t where t.id = trip_id and t.driver_id = auth.uid()));

-- RPC: increment group member count
create or replace function increment_group_members(gid uuid)
returns void language sql as $$
  update ride_groups set current_members = current_members + 1 where id = gid;
$$;

-- RLS Policies

alter table public.profiles enable row level security;
create policy "Users can view all profiles" on public.profiles for select using (true);
create policy "Users can insert own profile" on public.profiles for insert with check (auth.uid() = id);
create policy "Users can update own profile" on public.profiles for update using (auth.uid() = id);

alter table public.ride_groups enable row level security;
create policy "Anyone can view active groups" on public.ride_groups for select using (is_active = true);
create policy "Drivers can create groups" on public.ride_groups for insert with check (auth.uid() = driver_id);
create policy "Drivers can update own groups" on public.ride_groups for update using (auth.uid() = driver_id);

alter table public.group_members enable row level security;
create policy "Members can view their groups" on public.group_members for select using (auth.uid() = user_id);
create policy "Authenticated users can join" on public.group_members for insert with check (auth.uid() = user_id);

alter table public.ride_requests enable row level security;
create policy "Passengers can create requests" on public.ride_requests for insert with check (auth.uid() = passenger_id);
create policy "Drivers can view requests for their groups" on public.ride_requests for select
  using (exists (select 1 from ride_groups g where g.id = group_id and g.driver_id = auth.uid())
    or auth.uid() = passenger_id);
create policy "Drivers can update request status" on public.ride_requests for update
  using (exists (select 1 from ride_groups g where g.id = group_id and g.driver_id = auth.uid()));
create policy "Passengers can update own requests" on public.ride_requests for update
  using (auth.uid() = passenger_id)
  with check (auth.uid() = passenger_id);

alter table public.trip_costs enable row level security;
create policy "Group members can view trip costs" on public.trip_costs for select using (
  auth.uid() = driver_id or
  exists (select 1 from group_members gm where gm.group_id = trip_costs.group_id and gm.user_id = auth.uid())
);
create policy "Drivers can insert trip costs" on public.trip_costs for insert with check (auth.uid() = driver_id);

alter table public.passenger_payments enable row level security;
create policy "Passengers can view their payments" on public.passenger_payments for select
  using (auth.uid() = passenger_id or
    exists (select 1 from trip_costs tc where tc.id = trip_cost_id and tc.driver_id = auth.uid()));
create policy "Passengers can mark own payment paid" on public.passenger_payments for update
  using (auth.uid() = passenger_id);

alter table public.trips enable row level security;
create policy "Drivers can view own trips" on public.trips for select using (auth.uid() = driver_id);
create policy "Drivers can create trips" on public.trips for insert with check (auth.uid() = driver_id);
create policy "Drivers can update own trips" on public.trips for update using (auth.uid() = driver_id);
create policy "Drivers can delete own trips" on public.trips for delete using (auth.uid() = driver_id);
