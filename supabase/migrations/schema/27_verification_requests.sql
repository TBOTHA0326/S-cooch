-- Verification requests — users submit ID or employer docs for review.
-- Admin reviews and approves, which flips profiles.is_verified = true.
create table if not exists public.verification_requests (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles(id) on delete cascade,
  type            text not null check (type in ('id', 'employer', 'student')),
  status          text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  document_url    text,          -- storage path to uploaded document
  selfie_url      text,          -- optional selfie for ID matching
  community_name  text,          -- employer/institution name (free text from user)
  notes           text,          -- admin notes on rejection
  submitted_at    timestamptz not null default now(),
  reviewed_at     timestamptz,
  reviewed_by     uuid references public.profiles(id) on delete set null
);

alter table public.verification_requests enable row level security;

-- Users can see their own requests
create policy "Users can view own verification requests"
  on public.verification_requests for select
  using (auth.uid() = user_id);

-- Users can submit new requests
create policy "Users can submit verification requests"
  on public.verification_requests for insert
  with check (auth.uid() = user_id);

-- Only pending requests can be updated by the user (e.g. re-upload doc)
create policy "Users can update own pending requests"
  on public.verification_requests for update
  using (auth.uid() = user_id and status = 'pending');


-- RPC called by admin/edge function to approve a verification
create or replace function public.approve_verification(p_request_id uuid, p_reviewer_id uuid)
returns void
language plpgsql security definer as $$
declare
  v_user_id uuid;
  v_type    text;
begin
  select user_id, type into v_user_id, v_type
  from public.verification_requests
  where id = p_request_id;

  update public.verification_requests
  set status = 'approved', reviewed_at = now(), reviewed_by = p_reviewer_id
  where id = p_request_id;

  -- Flip the verified flag on the profile
  update public.profiles
  set
    is_verified = true,
    id_verified_at = case when v_type = 'id' then now() else id_verified_at end,
    employer_verified_at = case when v_type in ('employer', 'student') then now() else employer_verified_at end
  where id = v_user_id;
end;
$$;
