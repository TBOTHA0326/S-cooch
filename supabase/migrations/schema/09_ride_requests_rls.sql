alter table public.ride_requests enable row level security;

create policy "Passengers can create requests"
  on public.ride_requests for insert
  with check (auth.uid() = passenger_id);

create policy "Drivers can view requests for their groups"
  on public.ride_requests for select
  using (
    exists (select 1 from public.ride_groups g where g.id = group_id and g.driver_id = auth.uid())
    or auth.uid() = passenger_id
  );

create policy "Drivers can update request status"
  on public.ride_requests for update
  using (
    exists (select 1 from public.ride_groups g where g.id = group_id and g.driver_id = auth.uid())
  );
