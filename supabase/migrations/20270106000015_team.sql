-- Teams: invitations, roles, removing and leaving, a new owner, several
-- workspaces for one person, and who a lead or a task belongs to.
-- Rules: docs/prd/01_start_account_settings.md, section 4.7, and decisions 175 to 182.

alter table public.memberships add column invited_by uuid references public.accounts on delete set null;
-- When the person closed the welcome card. The owner never sees one.
alter table public.memberships add column welcomed_at timestamptz;

-- A changed role or a lost access reaches the open devices at once.
create trigger tell after insert or update on public.memberships for each row execute function private.tell_devices();

create table private.invitations (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  email text not null check (email = lower(btrim(email)) and char_length(email) <= 254),
  role public.member_role not null check (role in ('admin', 'member')),
  note text not null default '' check (char_length(note) <= 300),
  key text not null unique default encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'),
  state text not null default 'waiting' check (state in ('waiting', 'joined', 'declined', 'cancelled')),
  invited_by uuid references public.accounts on delete set null,
  sent_at timestamptz not null default now(),
  ends_at timestamptz not null default now() + interval '7 days',
  created_at timestamptz not null default now()
);
create unique index invitations_one on private.invitations (workspace_id, email) where state = 'waiting';
create index invitations_for on private.invitations (email) where state = 'waiting';

-- Each email with an invitation, to count them for a day.
create table private.invitation_mails (
  workspace_id uuid not null references public.workspaces on delete cascade,
  at timestamptz not null default now()
);
create index invitation_mails_day on private.invitation_mails (workspace_id, at);

-- Addresses that want no invitations: from one workspace, or from any.
create table private.invitation_stops (
  email text not null,
  workspace_id uuid references public.workspaces on delete cascade,
  at timestamptz not null default now(),
  unique nulls not distinct (email, workspace_id)
);

create table private.ownership_asks (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  asked_by uuid not null references public.accounts on delete cascade,
  ends_at timestamptz not null default now() + interval '7 days'
);

alter table private.invitations enable row level security;
alter table private.invitation_mails enable row level security;
alter table private.invitation_stops enable row level security;
alter table private.ownership_asks enable row level security;

-- Who a record belongs to -------------------------------------------------------

alter table public.leads add column assigned_to uuid references public.accounts on delete set null;
alter table public.tasks add column assigned_to uuid references public.accounts on delete set null;
grant insert (assigned_to), update (assigned_to) on public.leads, public.tasks to authenticated;

create function private.tell_one(workspace uuid, person uuid, kind text, words text, lead uuid default null) returns void
language sql security definer set search_path = ''
as $$
  insert into public.notices (workspace_id, account_id, kind, words, lead_id)
  select workspace, a.id, kind, left(words, 300), lead
  from public.memberships m join public.accounts a on a.id = m.account_id
  where m.workspace_id = workspace and m.account_id = person and m.state = 'active' and not kind = any (a.notices_off)
$$;

create function private.guard_assigned() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  was uuid := case when tg_op = 'UPDATE' then old.assigned_to end;
begin
  if new.assigned_to is null or new.assigned_to is not distinct from was then return new; end if;
  if not exists (select 1 from public.memberships m where m.workspace_id = new.workspace_id and m.account_id = new.assigned_to
    and m.state = 'active' and m.role <> 'viewer') then
    raise exception 'not_a_member' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger assigned before insert or update of assigned_to on public.leads for each row execute function private.guard_assigned('lead');
create trigger assigned before insert or update of assigned_to on public.tasks for each row execute function private.guard_assigned('task');

create function private.tell_assigned() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.assigned_to is null or tg_op = 'UPDATE' and new.assigned_to is not distinct from old.assigned_to then return null; end if;
  if auth.uid() is not null and new.assigned_to <> auth.uid() and coalesce(current_setting('tapish.handing', true), '') <> 'on' then
    perform private.tell_one(new.workspace_id, new.assigned_to, 'team', tg_argv[0] || ':' || new.title,
      case when tg_argv[0] = 'lead' then new.id else (to_jsonb(new) ->> 'lead_id')::uuid end);
  end if;
  return null;
end $$;
create trigger tell_assigned after insert or update of assigned_to on public.leads for each row execute function private.tell_assigned('lead');
create trigger tell_assigned after insert or update of assigned_to on public.tasks for each row execute function private.tell_assigned('task');

-- What happens on a lead is told to the person it belongs to, and to everybody
-- when it belongs to nobody.
create or replace function private.tell(workspace uuid, kind text, words text, lead uuid, client uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.notices (workspace_id, account_id, kind, words, lead_id, client_id)
  select workspace, a.id, kind, left(words, 300), lead, client
  from public.memberships m join public.accounts a on a.id = m.account_id
  where m.workspace_id = workspace and m.state = 'active' and m.role <> 'viewer' and not kind = any (a.notices_off)
    and a.id = coalesce((select l.assigned_to from public.leads l join public.memberships o on o.workspace_id = l.workspace_id
      and o.account_id = l.assigned_to and o.state = 'active' where l.id = lead), a.id)
$$;

-- Names and letters --------------------------------------------------------------

create function private.email_of(person uuid) returns text
language sql stable security definer set search_path = ''
as $$ select lower(u.email::text) from auth.users u where u.id = person $$;

create function private.name_of(person uuid) returns text
language sql stable security definer set search_path = ''
as $$ select coalesce(nullif(a.name, ''), split_part(private.email_of(a.id), '@', 1)) from public.accounts a where a.id = person $$;

create function private.workspace_name(workspace uuid) returns text
language sql stable security definer set search_path = ''
as $$ select w.name from public.workspaces w where w.id = workspace $$;

create function private.write_invitation(invitation uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into private.letters (to_address, subject, body, button, path, footer)
  select i.email, format('%s invited you to %s on Tapish', private.name_of(i.invited_by), w.name),
    array[format('%s (%s) invited you to join %s on Tapish as %s.', private.name_of(i.invited_by), private.email_of(i.invited_by), w.name, initcap(i.role::text))]
      || case when i.note <> '' then array[format('%s wrote:', private.name_of(i.invited_by)), i.note] else '{}' end
      || array['The invitation works for 7 days.', format('If you do not know %s, ignore this email.', private.name_of(i.invited_by))],
    'See the invitation', '/invitation?key=' || i.key,
    jsonb_build_array(
      jsonb_build_object('text', 'Stop invitations from this workspace', 'path', '/invitation/stop?key=' || i.key),
      jsonb_build_object('text', 'Stop all Tapish invitations', 'path', '/invitation/stop?all=1&key=' || i.key))
  from private.invitations i join public.workspaces w on w.id = i.workspace_id where i.id = invitation
$$;

-- Seats: everybody who is in, and every invitation that waits.
create function private.seats_used(workspace uuid) returns integer
language sql stable security definer set search_path = ''
as $$
  select (select count(*) from public.memberships m where m.workspace_id = workspace and m.state <> 'removed')::integer
    + (select count(*) from private.invitations i where i.workspace_id = workspace and i.state = 'waiting' and i.ends_at > now())::integer
$$;

create function private.invited_today(workspace uuid) returns integer
language sql stable security definer set search_path = ''
as $$
  select count(*)::integer from private.invitation_mails s join public.workspaces w on w.id = s.workspace_id
  where s.workspace_id = workspace and s.at >= date_trunc('day', now() at time zone w.time_zone) at time zone w.time_zone
$$;

create function private.need_manager(workspace uuid) returns void
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.can_manage(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
end $$;

create function private.need_team(workspace uuid) returns void
language plpgsql stable security definer set search_path = ''
as $$
begin
  if public.current_plan(workspace) <> 'team' then raise exception 'not_on_team' using errcode = 'check_violation'; end if;
end $$;

create function private.need_code() returns void
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.signed_in_lately() then raise exception 'confirm_first' using errcode = 'insufficient_privilege'; end if;
end $$;

-- The team as the asking person may see it ---------------------------------------

create function public.team_state(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  manages boolean := private.can_manage(workspace);
  me uuid := auth.uid();
begin
  if not private.can_read(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return jsonb_build_object(
    'plan', public.current_plan(workspace), 'role', private.my_role(workspace), 'used', private.seats_used(workspace), 'seats', 5,
    'left_today', greatest(20 - private.invited_today(workspace), 0),
    'people', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
        'id', m.account_id, 'name', a.name, 'role', m.role, 'state', m.state,
        'email', case when manages or m.account_id = me then private.email_of(m.account_id) end,
        'open_leads', case when manages then (select count(*) from public.leads l where l.workspace_id = workspace and l.assigned_to = m.account_id and l.closed_at is null and l.deleted_at is null) end,
        'open_tasks', case when manages then (select count(*) from public.tasks t where t.workspace_id = workspace and t.assigned_to = m.account_id and t.done_at is null and t.cancelled is null and t.deleted_at is null) end,
        'sequences', case when manages then (select count(*) from public.enrolments n where n.workspace_id = workspace and n.sender_id = m.account_id and n.state in ('running', 'review')) end))
        order by m.role, m.joined_at), '[]')
      from public.memberships m join public.accounts a on a.id = m.account_id where m.workspace_id = workspace and m.state <> 'removed'),
    -- Their names still stand on records.
    'former', (select coalesce(jsonb_object_agg(m.account_id, a.name), '{}') from public.memberships m join public.accounts a on a.id = m.account_id
      where m.workspace_id = workspace and m.state = 'removed'),
    'invitations', case when manages then (select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'email', i.email, 'role', i.role,
        'by', private.name_of(i.invited_by), 'ends_at', i.ends_at, 'sent_at', i.sent_at) order by i.created_at), '[]')
      from private.invitations i where i.workspace_id = workspace and i.state = 'waiting') else '[]' end,
    'owner_ask', (select jsonb_build_object('to', o.account_id, 'by', o.asked_by, 'ends_at', o.ends_at) from private.ownership_asks o
      where o.workspace_id = workspace and o.ends_at > now() and (manages or o.account_id = me)),
    'welcome', (select jsonb_build_object('by', private.name_of(m.invited_by)) from public.memberships m
      where m.workspace_id = workspace and m.account_id = me and m.invited_by is not null and m.welcomed_at is null));
end $$;

create function public.close_welcome(workspace uuid) returns void
language sql security definer set search_path = ''
as $$ update public.memberships set welcomed_at = now() where workspace_id = workspace and account_id = auth.uid() $$;

-- Inviting -------------------------------------------------------------------------

-- Answers what happened to each address. All go or none, except those that
-- can never go: they are named.
create function public.invite_people(workspace uuid, addresses text[], as_role text, note text default '') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  one text;
  answers jsonb := '{}';
  good text[] := '{}';
  made uuid;
begin
  perform private.need_manager(workspace);
  perform private.need_team(workspace);
  if as_role is null or as_role not in ('admin', 'member') or char_length(coalesce(note, '')) > 300 or cardinality(addresses) > 50 then
    raise exception 'value_not_allowed' using errcode = 'check_violation';
  end if;
  if as_role = 'admin' then perform private.need_code(); end if;
  -- One at a time, so that two calls cannot take the same seat.
  perform 1 from public.entitlements e where e.workspace_id = workspace for update;
  update private.invitations set state = 'cancelled' where workspace_id = workspace and state = 'waiting' and ends_at <= now();
  for one in select distinct lower(btrim(x)) from unnest(addresses) x where btrim(x) <> '' loop
    if char_length(one) > 254 or one !~ '^[^@\s<>"]+@[^@\s<>"]+\.[^@\s<>".]+$' then answers := answers || jsonb_build_object(one, 'not_an_address');
    elsif one = private.email_of(me) then answers := answers || jsonb_build_object(one, 'yours');
    elsif exists (select 1 from public.memberships m where m.workspace_id = workspace and m.state <> 'removed' and private.email_of(m.account_id) = one) then
      answers := answers || jsonb_build_object(one, 'member');
    elsif exists (select 1 from private.invitations i where i.workspace_id = workspace and i.email = one and i.state = 'waiting') then
      answers := answers || jsonb_build_object(one, 'invited');
    elsif exists (select 1 from private.invitation_stops s where s.email = one and (s.workspace_id is null or s.workspace_id = workspace)) then
      answers := answers || jsonb_build_object(one, 'stopped');
    else good := good || one;
    end if;
  end loop;
  if cardinality(good) > 5 - private.seats_used(workspace) then raise exception 'no_seats' using errcode = 'check_violation'; end if;
  if cardinality(good) > 20 - private.invited_today(workspace) then raise exception 'enough_today' using errcode = 'check_violation'; end if;
  foreach one in array good loop
    insert into private.invitations (workspace_id, email, role, note, invited_by) values (workspace, one, as_role::public.member_role, btrim(coalesce(note, '')), me) returning id into made;
    insert into private.invitation_mails (workspace_id) values (workspace);
    perform private.write_invitation(made);
    answers := answers || jsonb_build_object(one, 'sent');
  end loop;
  return answers;
end $$;

create function public.change_invitation(invitation uuid, action text) returns void
language plpgsql security definer set search_path = ''
as $$
declare i private.invitations;
begin
  select * into i from private.invitations x where x.id = invitation for update;
  if i.id is null then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  perform private.need_manager(i.workspace_id);
  if i.state <> 'waiting' then raise exception 'over' using errcode = 'check_violation'; end if;
  if action = 'cancel' then
    update private.invitations set state = 'cancelled' where id = invitation;
    return;
  end if;
  perform private.need_team(i.workspace_id);
  perform 1 from public.entitlements e where e.workspace_id = i.workspace_id for update;
  if i.sent_at > now() - interval '1 hour' then raise exception 'wait' using errcode = 'check_violation'; end if;
  if private.invited_today(i.workspace_id) >= 20 then raise exception 'enough_today' using errcode = 'check_violation'; end if;
  if i.ends_at <= now() and private.seats_used(i.workspace_id) >= 5 then raise exception 'no_seats' using errcode = 'check_violation'; end if;
  if exists (select 1 from private.invitation_stops s where s.email = i.email and (s.workspace_id is null or s.workspace_id = i.workspace_id)) then
    raise exception 'stopped' using errcode = 'check_violation';
  end if;
  update private.invitations set sent_at = now(), ends_at = now() + interval '7 days', invited_by = auth.uid() where id = invitation;
  insert into private.invitation_mails (workspace_id) values (i.workspace_id);
  perform private.write_invitation(invitation);
end $$;

-- What the invited person sees, by the key of the link. Nothing else about the
-- workspace is told.
create function private.invitation_view(i private.invitations) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  mine text := private.email_of(auth.uid());
begin
  return jsonb_build_object('id', i.id, 'workspace', private.workspace_name(i.workspace_id), 'workspace_id', case when i.email = mine then i.workspace_id end,
    'by', private.name_of(i.invited_by), 'role', i.role,
    'state', case
      when i.id is null then 'broken'
      when i.state <> 'waiting' then i.state
      when (select w.deletion_requested_at from public.workspaces w where w.id = i.workspace_id) is not null then 'gone'
      when i.ends_at <= now() then 'ended'
      when public.current_plan(i.workspace_id) <> 'team' then 'closed'
      else 'waiting' end,
    'for_me', i.email = mine,
    'email', case when mine is null or i.email = mine then i.email
      else left(i.email, 1) || '***@' || split_part(i.email, '@', 2) end);
end $$;

create function public.see_invitation(key text) returns jsonb
language sql stable security definer set search_path = ''
as $$ select coalesce((select private.invitation_view(i) from private.invitations i where i.key = see_invitation.key), '{"state":"broken"}') $$;

create function public.my_invitations() returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(v), '[]') from (
    select private.invitation_view(i) v from private.invitations i
    where i.email = private.email_of(auth.uid()) and i.state = 'waiting' and i.ends_at > now() order by i.created_at) x
  where v ->> 'state' = 'waiting'
$$;

-- Joins or declines. Only the account with the invited, confirmed address can.
create function public.answer_invitation(invitation uuid, join_it boolean) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  i private.invitations;
  state text;
begin
  select * into i from private.invitations x where x.id = invitation;
  if i.id is null or me is null or not exists (select 1 from auth.users u where u.id = me and lower(u.email::text) = i.email and u.email_confirmed_at is not null) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  perform 1 from public.entitlements e where e.workspace_id = i.workspace_id for update;
  select * into i from private.invitations x where x.id = invitation for update;
  state := private.invitation_view(i) ->> 'state';
  if state <> 'waiting' then raise exception '%', state using errcode = 'check_violation'; end if;
  update private.invitations set state = case when join_it then 'joined' else 'declined' end where id = invitation;
  if not join_it then
    perform private.tell_one(i.workspace_id, i.invited_by, 'team', 'declined:' || i.email);
    return null;
  end if;
  -- Someone who comes back starts fresh.
  insert into public.memberships (workspace_id, account_id, role, invited_by) values (i.workspace_id, me, i.role, i.invited_by)
  on conflict (workspace_id, account_id) do update set role = excluded.role, state = 'active', joined_at = now(), removed_at = null,
    invited_by = excluded.invited_by, welcomed_at = null;
  perform private.tell_one(i.workspace_id, p, 'team', 'joined:' || private.name_of(me))
    from (select i.invited_by p union select private.owner_of(i.workspace_id)) x where p is not null;
  return i.workspace_id;
end $$;

create function public.stop_invitations(key text, all_of_them boolean) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare i private.invitations;
begin
  select * into i from private.invitations x where x.key = stop_invitations.key;
  if i.id is null then return false; end if;
  insert into private.invitation_stops (email, workspace_id) values (i.email, case when not all_of_them then i.workspace_id end) on conflict do nothing;
  update private.invitations x set state = 'declined' where x.email = i.email and x.state = 'waiting' and (all_of_them or x.workspace_id = i.workspace_id);
  return true;
end $$;

-- Roles, removing, leaving -----------------------------------------------------------

-- Gives the open work of one person to another one, or to nobody.
create function private.hand_over(workspace uuid, person uuid, heir uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if heir is not null and (heir = person or not exists (select 1 from public.memberships m where m.workspace_id = workspace and m.account_id = heir and m.state = 'active' and m.role <> 'viewer')) then
    raise exception 'not_a_member' using errcode = 'check_violation';
  end if;
  perform set_config('tapish.handing', 'on', true);
  update public.leads set assigned_to = heir where workspace_id = workspace and assigned_to = person and closed_at is null and deleted_at is null;
  update public.tasks set assigned_to = heir where workspace_id = workspace and assigned_to = person and done_at is null and cancelled is null and deleted_at is null;
  perform set_config('tapish.handing', '', true);
end $$;

-- Ends the access of a person and switches off what was theirs.
create function private.take_out(workspace uuid, person uuid, heir uuid) returns void
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_variable
declare
  next_sender uuid := coalesce(heir, private.owner_of(workspace));
begin
  perform private.hand_over(workspace, person, heir);
  -- What was on its way comes back as a text to look at, in the new name.
  update public.messages m set status = 'review', send_at = null, held = null, asks = 'ask', sender_id = next_sender
    where m.workspace_id = workspace and m.sender_id = person and m.status = 'queued' and m.how = 'sequence';
  update public.messages m set status = 'cancelled', send_at = null, held = null
    where m.workspace_id = workspace and m.sender_id = person and m.status = 'queued' and m.how <> 'sequence';
  update public.messages m set sender_id = next_sender where m.workspace_id = workspace and m.sender_id = person and m.status = 'review';
  update public.enrolments e set state = case when e.state in ('running', 'review') then 'paused' else e.state end, sender_id = next_sender
    where e.workspace_id = workspace and e.sender_id = person and e.state in ('running', 'review', 'paused');
  update public.booking_pages p set is_on = false where p.workspace_id = workspace and p.account_id = person;
  delete from public.senders s where s.workspace_id = workspace and s.account_id = person;
  update public.time_entries t set ended_at = now() where t.workspace_id = workspace and t.account_id = person and t.started_at is not null and t.ended_at is null and t.deleted_at is null;
  delete from private.ownership_asks o where o.workspace_id = workspace and o.account_id = person;
  update public.memberships m set state = 'removed', removed_at = now() where m.workspace_id = workspace and m.account_id = person;
end $$;

create function private.member_role_of(workspace uuid, person uuid) returns public.member_role
language sql stable security definer set search_path = ''
as $$ select m.role from public.memberships m where m.workspace_id = workspace and m.account_id = person and m.state <> 'removed' $$;

create function public.change_role(workspace uuid, person uuid, new_role text) returns void
language plpgsql security definer set search_path = ''
as $$
declare now_role public.member_role;
begin
  perform private.need_manager(workspace);
  now_role := private.member_role_of(workspace, person);
  if now_role is null or now_role = 'owner' or new_role is null or new_role not in ('admin', 'member') then
    raise exception 'value_not_allowed' using errcode = 'check_violation';
  end if;
  if new_role = 'admin' and now_role <> 'admin' then perform private.need_code(); end if;
  if now_role::text = new_role then return; end if;
  update public.memberships m set role = new_role::public.member_role where m.workspace_id = workspace and m.account_id = person;
  if person <> auth.uid() then perform private.tell_one(workspace, person, 'team', 'role:' || new_role); end if;
end $$;

create function public.remove_person(workspace uuid, person uuid, heir uuid default null) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.need_manager(workspace);
  if coalesce(private.member_role_of(workspace, person), 'owner') = 'owner' or person = auth.uid() then
    raise exception 'value_not_allowed' using errcode = 'check_violation';
  end if;
  perform private.take_out(workspace, person, heir);
  perform private.write_letter(array[private.email_of(person)], format('You were removed from %s', private.workspace_name(workspace)),
    array[format('You were removed from %s on Tapish. You can no longer open it.', private.workspace_name(workspace)), 'Your account and your other workspaces stay as they are.']);
end $$;

create function public.leave_workspace(workspace uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid();
begin
  if coalesce(private.member_role_of(workspace, me), 'owner') = 'owner' then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  perform private.take_out(workspace, me, private.owner_of(workspace));
  perform private.tell_managers(workspace, 'team', 'left:' || private.name_of(me));
end $$;

-- A new owner ------------------------------------------------------------------------

create function public.ask_ownership(workspace uuid, person uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid();
begin
  if private.my_role(workspace) is distinct from 'owner' then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if person is null then
    delete from private.ownership_asks o where o.workspace_id = workspace;
    return;
  end if;
  perform private.need_code();
  delete from private.ownership_asks o where o.workspace_id = workspace and o.ends_at <= now();
  if person = me or not exists (select 1 from public.memberships m where m.workspace_id = workspace and m.account_id = person and m.state = 'active')
    or exists (select 1 from private.ownership_asks o where o.workspace_id = workspace) then
    raise exception 'value_not_allowed' using errcode = 'check_violation';
  end if;
  if (select count(*) from public.memberships m where m.account_id = person and m.role = 'owner' and m.state <> 'removed') >= 3 then
    raise exception 'owns_enough' using errcode = 'check_violation';
  end if;
  insert into private.ownership_asks (workspace_id, account_id, asked_by) values (workspace, person, me);
  perform private.tell_one(workspace, person, 'team', 'owner_ask:' || private.name_of(me));
  perform private.write_letter(array[private.email_of(person)], format('%s wants to make you the owner of %s', private.name_of(me), private.workspace_name(workspace)),
    array[format('%s wants to make you the owner of %s on Tapish. You would control the plan, the team and the deletion of the workspace.', private.name_of(me), private.workspace_name(workspace)),
      'You have 7 days to accept or decline. Until then nothing changes.'], 'Answer', '/settings/team');
end $$;

create function public.answer_ownership(workspace uuid, accept boolean) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  o private.ownership_asks;
begin
  perform 1 from public.accounts a where a.id = me for update;
  select * into o from private.ownership_asks x where x.workspace_id = workspace and x.account_id = me and x.ends_at > now() for update;
  if o.workspace_id is null or private.my_role(workspace) is null then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if not accept then
    delete from private.ownership_asks x where x.workspace_id = workspace;
    perform private.tell_one(workspace, o.asked_by, 'team', 'owner_no:' || private.name_of(me));
    return;
  end if;
  if (select count(*) from public.memberships m where m.account_id = me and m.role = 'owner' and m.state <> 'removed') >= 3 then
    raise exception 'owns_enough' using errcode = 'check_violation';
  end if;
  delete from private.ownership_asks x where x.workspace_id = workspace;
  update public.memberships m set role = 'admin' where m.workspace_id = workspace and m.account_id = o.asked_by;
  update public.memberships m set role = 'owner' where m.workspace_id = workspace and m.account_id = me;
  perform private.tell_one(workspace, o.asked_by, 'team', 'owner_yes:' || private.name_of(me));
  perform private.write_letter(array[private.email_of(me), private.email_of(o.asked_by)], format('%s has a new owner', private.workspace_name(workspace)),
    array[format('%s is now the owner of %s on Tapish. %s is now an Admin.', private.name_of(me), private.workspace_name(workspace), private.name_of(o.asked_by)),
      'If this is not what you wanted, answer this email.']);
end $$;

-- Several workspaces -------------------------------------------------------------------

create function public.my_workspaces() returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', w.id, 'name', w.name, 'role', m.role, 'paused', m.state = 'paused',
    'plan', public.current_plan(w.id), 'trial', e.trial_ends_at > now() and coalesce(e.paid_plan, 'free') = 'free',
    'owner', private.name_of(private.owner_of(w.id)),
    'unread', (select count(*) from public.notices n where n.workspace_id = w.id and n.account_id = m.account_id and n.read_at is null and n.deleted_at is null)) order by m.joined_at), '[]')
  from public.memberships m join public.workspaces w on w.id = m.workspace_id join public.entitlements e on e.workspace_id = w.id
  where m.account_id = auth.uid() and m.state <> 'removed' and w.deletion_requested_at is null
$$;

-- Older functions that now know about teams ----------------------------------------------

-- Off the Team plan, invitations and a waiting change of the owner end.
do $$
declare
  body text := pg_get_functiondef('private.settle_plan(uuid, timestamptz)'::regprocedure);
  was text := $q$and role <> 'owner' and state = 'active';$q$;
begin
  if position(was in body) = 0 then raise exception 'settle_plan has changed'; end if;
  execute replace(body, was, was || $q$
    update private.invitations set state = 'cancelled' where workspace_id = workspace and state = 'waiting';
    delete from private.ownership_asks where workspace_id = workspace;$q$);
end $$;

-- Who deletes their account leaves the workspaces of others the usual way.
do $$
declare
  body text := pg_get_functiondef('public.request_account_deletion()'::regprocedure);
  was text := $q$  update public.memberships set state = 'removed', removed_at = asked
    where account_id = me and role <> 'owner' and state <> 'removed';$q$;
begin
  if position(was in body) = 0 then raise exception 'request_account_deletion has changed'; end if;
  execute replace(body, was, $q$  perform private.take_out(m.workspace_id, me, private.owner_of(m.workspace_id)), private.tell_managers(m.workspace_id, 'team', 'left:' || private.name_of(me))
    from public.memberships m where m.account_id = me and m.role <> 'owner' and m.state <> 'removed';$q$);
end $$;

-- An invitation that waits holds a seat on the plan screen too.
do $$
declare
  body text := pg_get_functiondef('public.billing_state(uuid)'::regprocedure);
  was text := $q$'people', (select count(*) from public.memberships m where m.workspace_id = workspace and m.state <> 'removed'))$q$;
begin
  if position(was in body) = 0 then raise exception 'billing_state has changed'; end if;
  execute replace(body, was, $q$'people', private.seats_used(workspace))$q$);
end $$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.tell_one(uuid, uuid, text, text, uuid), private.email_of(uuid), private.name_of(uuid), private.workspace_name(uuid),
  private.write_invitation(uuid), private.seats_used(uuid), private.invited_today(uuid), private.need_manager(uuid), private.need_team(uuid), private.need_code(),
  private.invitation_view(private.invitations), private.hand_over(uuid, uuid, uuid), private.take_out(uuid, uuid, uuid), private.member_role_of(uuid, uuid),
  private.guard_assigned(), private.tell_assigned() from authenticated;
revoke execute on function public.team_state(uuid), public.close_welcome(uuid), public.invite_people(uuid, text[], text, text), public.change_invitation(uuid, text),
  public.see_invitation(text), public.my_invitations(), public.answer_invitation(uuid, boolean), public.stop_invitations(text, boolean),
  public.change_role(uuid, uuid, text), public.remove_person(uuid, uuid, uuid), public.leave_workspace(uuid), public.ask_ownership(uuid, uuid),
  public.answer_ownership(uuid, boolean), public.my_workspaces() from public, anon;
grant execute on function public.team_state(uuid), public.close_welcome(uuid), public.invite_people(uuid, text[], text, text), public.change_invitation(uuid, text),
  public.see_invitation(text), public.my_invitations(), public.answer_invitation(uuid, boolean), public.stop_invitations(text, boolean),
  public.change_role(uuid, uuid, text), public.remove_person(uuid, uuid, uuid), public.leave_workspace(uuid), public.ask_ownership(uuid, uuid),
  public.answer_ownership(uuid, boolean), public.my_workspaces() to authenticated, service_role;
-- The page of an invitation opens before the person has an account.
grant execute on function public.see_invitation(text), public.stop_invitations(text, boolean) to anon;
