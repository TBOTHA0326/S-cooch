# S'cooch Database Schema

Run these files in numbered order in the Supabase SQL editor.
Each file is self-contained and idempotent (`create if not exists`).

| File | What it creates |
|------|----------------|
| 01_profiles.sql | `profiles` table |
| 02_profiles_rls.sql | RLS policies for profiles |
| 03_ride_groups.sql | `ride_groups` table |
| 04_ride_groups_rls.sql | RLS policies for ride_groups |
| 05_group_members.sql | `group_members` table |
| 06_group_members_rls.sql | RLS policies for group_members |
| 07_group_members_rpc.sql | `increment_group_members` function |
| 08_ride_requests.sql | `ride_requests` table (group-based) |
| 09_ride_requests_rls.sql | RLS policies for ride_requests |
| 10_trips.sql | `trips` table (driver recurring routes) |
| 11_trips_rls.sql | RLS policies for trips |
| 12_trip_requests.sql | `trip_requests` table (diversion-aware) |
| 13_trip_requests_rls.sql | RLS policies for trip_requests |
| 14_trip_costs.sql | `trip_costs` table |
| 15_trip_costs_rls.sql | RLS policies for trip_costs |
| 16_passenger_payments.sql | `passenger_payments` table |
| 17_passenger_payments_rls.sql | RLS policies for passenger_payments |
