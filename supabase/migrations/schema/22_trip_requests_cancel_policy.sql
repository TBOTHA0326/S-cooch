-- Allow passengers to cancel (delete) their own pending trip requests
create policy "Passengers can cancel own trip requests"
  on public.trip_requests for delete
  using (auth.uid() = passenger_id and status = 'pending');
