-- Add community and trust fields to profiles (NewDirection pivot)
alter table public.profiles
  add column if not exists community_type        text,        -- 'university', 'company', 'estate', etc.
  add column if not exists community_name        text,        -- e.g. 'VUT', 'Sasol', 'Clearwater Estate'
  add column if not exists is_verified           boolean not null default false,
  add column if not exists women_only            boolean not null default false,
  add column if not exists id_verified_at        timestamptz,
  add column if not exists employer_verified_at  timestamptz;

comment on column public.profiles.community_type       is 'Type of closed community: university, company, industrial_park, estate, church, sports_club, general';
comment on column public.profiles.community_name       is 'Name of the specific community/institution the user belongs to';
comment on column public.profiles.is_verified          is 'True once ID or employer verification has been approved';
comment on column public.profiles.women_only           is 'User prefers to only match with women drivers/passengers';
comment on column public.profiles.id_verified_at       is 'Timestamp when ID verification was approved';
comment on column public.profiles.employer_verified_at is 'Timestamp when employer/student verification was approved';
