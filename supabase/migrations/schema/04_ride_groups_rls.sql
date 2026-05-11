alter table public.ride_groups enable row level security;

create policy "Anyone can view active groups"
  on public.ride_groups for select
  using (is_active = true);

create policy "Drivers can create groups"
  on public.ride_groups for insert
  with check (auth.uid() = driver_id);

create policy "Drivers can update own groups"
  on public.ride_groups for update
  using (auth.uid() = driver_id);
