alter table public.group_members enable row level security;

create policy "Members can view their groups"
  on public.group_members for select
  using (auth.uid() = user_id);

create policy "Authenticated users can join"
  on public.group_members for insert
  with check (auth.uid() = user_id);
