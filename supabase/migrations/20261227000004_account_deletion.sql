-- Deleting an account (SET-11): asked for by the person, undone within 30
-- days, then removed for good with the workspaces only they are in.

-- A sensitive action needs a sign-in of the last 10 minutes (AUTH-09). The
-- times are in the signed token, so a device cannot invent them. Renewing a
-- session does not change them.
create function private.signed_in_lately() returns boolean
language sql stable set search_path = ''
as $$
  select coalesce(max((entry ->> 'timestamp')::bigint) > extract(epoch from now()) - 600, false)
  from jsonb_array_elements(coalesce(auth.jwt() -> 'amr', '[]'::jsonb)) entry
$$;

-- A workspace that waits for its removal is closed to everybody.
create or replace function private.my_role(workspace uuid) returns public.member_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.memberships m
  join public.workspaces w on w.id = m.workspace_id
  where m.workspace_id = workspace and m.account_id = (select auth.uid()) and m.state = 'active'
    and w.deletion_requested_at is null
$$;

-- Returns the time from which nothing can be undone.
create function public.request_account_deletion() returns timestamptz
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  asked timestamptz;
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = 'insufficient_privilege';
  end if;
  if not private.signed_in_lately() then
    raise exception 'confirm_first' using errcode = 'insufficient_privilege';
  end if;
  select a.deletion_requested_at into asked from public.accounts a where a.id = me for update;
  if asked is not null then
    return asked + interval '30 days';
  end if;
  -- Other people work there: it needs another owner, or its own deletion.
  if exists (
    select 1 from public.memberships mine
    join public.memberships theirs using (workspace_id)
    where mine.account_id = me and mine.role = 'owner' and mine.state <> 'removed'
      and theirs.account_id <> me and theirs.state <> 'removed'
  ) then
    raise exception 'workspace_has_people' using errcode = 'check_violation';
  end if;
  asked := now();
  update public.accounts set deletion_requested_at = asked where id = me;
  update public.workspaces w set deletion_requested_at = asked, deletion_requested_by = me
    where w.deletion_requested_at is null and exists (
      select 1 from public.memberships m
      where m.workspace_id = w.id and m.account_id = me and m.role = 'owner' and m.state <> 'removed');
  update public.memberships set state = 'removed', removed_at = asked
    where account_id = me and role <> 'owner' and state <> 'removed';
  return asked + interval '30 days';
end $$;

create function public.keep_account() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  asked timestamptz;
begin
  select a.deletion_requested_at into asked from public.accounts a where a.id = me for update;
  if asked is null then
    return;
  end if;
  update public.workspaces set deletion_requested_at = null, deletion_requested_by = null
    where deletion_requested_by = me and deletion_requested_at = asked;
  update public.accounts set deletion_requested_at = null where id = me;
end $$;

-- Removes for good what was asked 30 days ago. Deleting the person's sign-in
-- takes the account and everything that hangs on it along.
create function private.remove_deleted() returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  removed integer;
begin
  delete from public.workspaces where deletion_requested_at < now() - interval '30 days';
  delete from auth.users u using public.accounts a
    where a.id = u.id and a.deletion_requested_at < now() - interval '30 days';
  get diagnostics removed = row_count;
  return removed;
end $$;

-- Every hour, where the scheduler exists (it does on Supabase).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('remove-deleted', '17 * * * *', 'select private.remove_deleted()');
  end if;
end $$;

revoke execute on function private.remove_deleted() from anon, authenticated;
grant execute on function private.signed_in_lately() to authenticated, service_role;
grant execute on function public.request_account_deletion(), public.keep_account() to authenticated, service_role;
