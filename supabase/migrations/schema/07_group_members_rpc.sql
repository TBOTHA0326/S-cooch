create or replace function increment_group_members(gid uuid)
returns void language sql as $$
  update public.ride_groups set current_members = current_members + 1 where id = gid;
$$;
