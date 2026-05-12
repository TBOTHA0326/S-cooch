-- Add community and safety columns to ride_groups
alter table public.ride_groups
  add column if not exists community_id         uuid references public.communities(id) on delete set null,
  add column if not exists women_only           boolean not null default false,
  add column if not exists require_verification boolean not null default false,  -- driver requires verified members only
  add column if not exists pickup_points        text[],                          -- array of named pickup stops
  add column if not exists days_of_week        text not null default 'Weekdays (Mon–Fri)';

comment on column public.ride_groups.community_id        is 'Optional link to a formal community. When set, group is only visible to community members.';
comment on column public.ride_groups.women_only          is 'If true, only women can request to join this group.';
comment on column public.ride_groups.require_verification is 'Driver requires all passengers to be identity-verified.';
comment on column public.ride_groups.pickup_points       is 'Named pickup locations along the route.';
comment on column public.ride_groups.days_of_week        is 'Schedule pattern e.g. Weekdays (Mon–Fri), Custom days.';

-- Index to make community-filtered group queries fast
create index if not exists idx_ride_groups_community_id on public.ride_groups(community_id);
create index if not exists idx_ride_groups_women_only   on public.ride_groups(women_only) where women_only = true;
