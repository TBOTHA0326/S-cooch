-- Emergency contacts — used by the SOS system.
-- When a user triggers SOS, their contacts get notified.
create table if not exists public.emergency_contacts (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles(id) on delete cascade,
  name         text not null,
  phone        text not null,
  relationship text,             -- e.g. 'spouse', 'parent', 'friend'
  created_at   timestamptz not null default now()
);

alter table public.emergency_contacts enable row level security;

create policy "Users can manage own emergency contacts"
  on public.emergency_contacts for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);


-- SOS alerts — logged when a user triggers the SOS button.
-- In production, an edge function would notify contacts and the safety team.
create table if not exists public.sos_alerts (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles(id) on delete cascade,
  group_id        uuid references public.ride_groups(id) on delete set null,
  latitude        numeric(10, 7),
  longitude       numeric(10, 7),
  status          text not null default 'active' check (status in ('active', 'resolved', 'false_alarm')),
  resolved_at     timestamptz,
  created_at      timestamptz not null default now()
);

alter table public.sos_alerts enable row level security;

-- Users can insert their own SOS alerts
create policy "Users can create SOS alerts"
  on public.sos_alerts for insert
  with check (auth.uid() = user_id);

-- Users can view and resolve their own alerts
create policy "Users can manage own SOS alerts"
  on public.sos_alerts for select
  using (auth.uid() = user_id);

create policy "Users can resolve own SOS alerts"
  on public.sos_alerts for update
  using (auth.uid() = user_id);
