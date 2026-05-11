alter table public.trip_costs enable row level security;

create policy "Group members can view trip costs"
  on public.trip_costs for select
  using (
    auth.uid() = driver_id or
    exists (
      select 1 from public.group_members gm
      where gm.group_id = trip_costs.group_id and gm.user_id = auth.uid()
    )
  );

create policy "Drivers can insert trip costs"
  on public.trip_costs for insert
  with check (auth.uid() = driver_id);
