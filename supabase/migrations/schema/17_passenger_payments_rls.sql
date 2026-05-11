alter table public.passenger_payments enable row level security;

create policy "Passengers can view their payments"
  on public.passenger_payments for select
  using (
    auth.uid() = passenger_id or
    exists (
      select 1 from public.trip_costs tc
      where tc.id = trip_cost_id and tc.driver_id = auth.uid()
    )
  );

create policy "Passengers can mark own payment paid"
  on public.passenger_payments for update
  using (auth.uid() = passenger_id);
