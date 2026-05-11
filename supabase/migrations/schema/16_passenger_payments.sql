create table if not exists public.passenger_payments (
  id uuid primary key default gen_random_uuid(),
  trip_cost_id uuid not null references public.trip_costs(id) on delete cascade,
  passenger_id uuid not null references public.profiles(id) on delete cascade,
  passenger_name text not null,
  amount numeric(10,2) not null,
  status text not null default 'pending' check (status in ('pending', 'paid')),
  paid_at timestamptz,
  created_at timestamptz not null default now()
);
