-- Communities table — represents a university, company, estate, etc.
-- Multiple users belong to a community; communities anchor trust and matching density.
create table if not exists public.communities (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  type         text not null check (type in ('university', 'company', 'industrial_park', 'estate', 'church', 'sports_club', 'general')),
  description  text,
  city         text,
  province     text,
  member_count integer not null default 0,
  is_verified  boolean not null default false,   -- admin-verified community (e.g. official university)
  invite_code  text unique,                       -- optional code for closed-community onboarding
  created_by   uuid references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now()
);

alter table public.communities enable row level security;

-- Anyone authenticated can browse communities
create policy "Authenticated users can view communities"
  on public.communities for select
  using (auth.role() = 'authenticated');

-- Any user can propose a new community
create policy "Users can create communities"
  on public.communities for insert
  with check (auth.uid() = created_by);

-- Only the creator can update their community (until admin takes over)
create policy "Creator can update their community"
  on public.communities for update
  using (auth.uid() = created_by);


-- community_members join table — tracks which users belong to which community
create table if not exists public.community_members (
  id           uuid primary key default gen_random_uuid(),
  community_id uuid not null references public.communities(id) on delete cascade,
  user_id      uuid not null references public.profiles(id) on delete cascade,
  role         text not null default 'member' check (role in ('member', 'admin')),
  joined_at    timestamptz not null default now(),
  unique (community_id, user_id)
);

alter table public.community_members enable row level security;

create policy "Users can view their community memberships"
  on public.community_members for select
  using (auth.uid() = user_id);

create policy "Users can join communities"
  on public.community_members for insert
  with check (auth.uid() = user_id);

create policy "Users can leave communities"
  on public.community_members for delete
  using (auth.uid() = user_id);


-- RPC to increment community member count on join
create or replace function public.increment_community_members(p_community_id uuid)
returns void
language plpgsql security definer as $$
begin
  update public.communities
  set member_count = member_count + 1
  where id = p_community_id;
end;
$$;
