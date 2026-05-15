-- Migration: add onboarding_complete to profiles + create trip_requests table
-- Run this if you already have an existing database from the initial schema

alter table public.profiles
  add column if not exists onboarding_complete boolean not null default false;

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

-- Migration: add pickup_address + unique constraint to ride_requests
-- ride_requests is the group join-request table. The pickup_address column was
-- missing, causing the upsert to fail whenever a user entered a pickup address.
-- The unique constraint is required for ON CONFLICT upsert to work correctly.

alter table public.ride_requests
  add column if not exists pickup_address text not null default '';

alter table public.ride_requests
  drop constraint if exists ride_requests_group_passenger_unique;
alter table public.ride_requests
  add constraint ride_requests_group_passenger_unique unique (group_id, passenger_id);

-- Passengers need an update policy so the upsert can replace a previous pending
-- request (e.g. if they change their pickup address and resubmit).
drop policy if exists "Passengers can update own requests" on public.ride_requests;
create policy "Passengers can update own requests" on public.ride_requests for update
  using  (auth.uid() = passenger_id)
  with check (auth.uid() = passenger_id);
