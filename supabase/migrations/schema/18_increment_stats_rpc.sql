-- Increments total_rides and fuel_saved_litres for a user after a ride is confirmed
create or replace function increment_ride_stats(
  uid uuid,
  fuel_litres numeric default 0
)
returns void language sql as $$
  update public.profiles
  set
    total_rides = total_rides + 1,
    fuel_saved_litres = fuel_saved_litres + fuel_litres
  where id = uid;
$$;
