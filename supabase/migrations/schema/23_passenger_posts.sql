-- Passenger "looking for a lift" posts
create table if not exists public.passenger_posts (
  id            uuid primary key default gen_random_uuid(),
  passenger_id  uuid not null references public.profiles(id) on delete cascade,
  passenger_name text not null,
  home_area     text not null,
  destination   text not null,
  departure_time text not null,
  return_time   text not null default '17:00',
  notes         text,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now()
);

alter table public.passenger_posts enable row level security;

-- Anyone logged in can view active posts
create policy "Anyone can view active passenger posts"
  on public.passenger_posts for select
  using (auth.role() = 'authenticated' and is_active = true);

-- Passengers can insert their own posts
create policy "Passengers can create posts"
  on public.passenger_posts for insert
  with check (auth.uid() = passenger_id);

-- Passengers can update/deactivate their own posts
create policy "Passengers can update own posts"
  on public.passenger_posts for update
  using (auth.uid() = passenger_id);

-- Passengers can delete their own posts
create policy "Passengers can delete own posts"
  on public.passenger_posts for delete
  using (auth.uid() = passenger_id);
