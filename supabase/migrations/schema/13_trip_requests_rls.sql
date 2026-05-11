alter table public.trip_requests enable row level security;

create policy "Passengers can create trip requests"
  on public.trip_requests for insert
  with check (auth.uid() = passenger_id);

create policy "Passengers can view own trip requests"
  on public.trip_requests for select
  using (auth.uid() = passenger_id);

create policy "Drivers can view requests for their trips"
  on public.trip_requests for select
  using (
    exists (select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid())
  );

create policy "Drivers can respond to trip requests"
  on public.trip_requests for update
  using (
    exists (select 1 from public.trips t where t.id = trip_id and t.driver_id = auth.uid())
  );
