-- Add unique constraint so upsert works for group join requests
alter table public.ride_requests
  add constraint ride_requests_group_passenger_unique unique (group_id, passenger_id);
