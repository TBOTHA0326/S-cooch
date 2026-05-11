alter table public.trips enable row level security;

create policy "Drivers can view own trips"
  on public.trips for select
  using (auth.uid() = driver_id);

create policy "Drivers can create trips"
  on public.trips for insert
  with check (auth.uid() = driver_id);

create policy "Drivers can update own trips"
  on public.trips for update
  using (auth.uid() = driver_id);

create policy "Drivers can delete own trips"
  on public.trips for delete
  using (auth.uid() = driver_id);
