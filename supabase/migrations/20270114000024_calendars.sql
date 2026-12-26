-- Other calendars: a private address that gives out a member's items, and addresses of other
-- calendars whose busy times nobody can book. CAL-02 and rules K3 and K4 in
-- docs/prd/04_pipeline_clients_followups.md; what differs is in docs/DECISIONS.md from 247. The
-- Edge Function "calendar" writes and reads the files.

create or replace function pg_temp.patch(fn regprocedure, was text, becomes text) returns void language plpgsql as $$
declare body text := pg_get_functiondef(fn);
begin
  if position(was in body) = 0 then raise exception 'patch does not fit %: %', fn, was; end if;
  execute replace(body, was, becomes);
end $$;

create table private.calendar_feeds (
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  hash text not null unique,
  parts text[] not null default '{bookings,tasks}' check (parts <@ array['bookings', 'tasks', 'days', 'followUps', 'dates']),
  names boolean not null default true,
  made_at timestamptz not null default now(),
  read_at timestamptz,
  hour timestamptz not null default now(),
  reads integer not null default 0,
  primary key (workspace_id, account_id)
);
alter table private.calendar_feeds enable row level security;

create table private.outside_calendars (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 40),
  address text not null check (address ~ '^https://[^/\s:@]+/\S*$' and char_length(address) <= 1000),
  mark text,
  read_at timestamptz,
  problem text,
  tries integer not null default 0,
  next_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index outside_calendars_person on private.outside_calendars (account_id);
create index outside_calendars_next on private.outside_calendars (next_at);
alter table private.outside_calendars enable row level security;

-- Busy times that came from another calendar. The person cannot change them here.
alter table public.busy_times add column outside_id uuid;
create index busy_times_outside on public.busy_times (outside_id) where outside_id is not null;
drop policy change on public.busy_times;
create policy change on public.busy_times for update to authenticated
  using (account_id = (select auth.uid()) and private.can_edit(workspace_id) and outside_id is null)
  with check (account_id = (select auth.uid()) and private.can_edit(workspace_id) and outside_id is null);

create function private.drop_outside(calendar uuid) returns void language sql security definer set search_path = ''
as $$
  update public.busy_times set deleted_at = now() where outside_id = calendar and deleted_at is null;
  delete from private.outside_calendars where id = calendar;
$$;

create function public.my_calendars(workspace uuid) returns jsonb language sql stable security definer set search_path = ''
as $$
  select case when private.my_role(workspace) is null then null else jsonb_build_object(
    'feed', (select jsonb_build_object('parts', f.parts, 'names', f.names, 'read_at', f.read_at) from private.calendar_feeds f where f.workspace_id = workspace and f.account_id = auth.uid()),
    'outside', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'name', o.name, 'host', substring(o.address from '^https://([^/]+)'), 'read_at', o.read_at, 'problem', o.problem,
      'times', (select count(*) from public.busy_times t where t.outside_id = o.id and t.deleted_at is null and t.ends_at > now())) order by o.created_at)
      from private.outside_calendars o where o.workspace_id = workspace and o.account_id = auth.uid()), '[]')) end
$$;

create function public.change_calendars(workspace uuid, action text, item uuid default null, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid(); code text; link text; made uuid;
begin
  if not private.can_edit(workspace) then return '{"refused": "role"}'; end if;
  if action = 'make' then
    code := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
    insert into private.calendar_feeds (workspace_id, account_id, hash) values (workspace, me, encode(sha256(convert_to(code, 'utf8')), 'hex'))
    on conflict (workspace_id, account_id) do update set hash = excluded.hash, made_at = now(), read_at = null, reads = 0;
    return jsonb_build_object('key', code);
  elsif action = 'set' then
    update private.calendar_feeds f set names = coalesce((data ->> 'names')::boolean, f.names),
      parts = coalesce((select array_agg(p) from jsonb_array_elements_text(data -> 'parts') p), case when data ? 'parts' then '{}' else f.parts end)
    where f.workspace_id = workspace and f.account_id = me;
    return '{}';
  elsif action = 'end' then
    delete from private.calendar_feeds f where f.workspace_id = workspace and f.account_id = me;
    return '{}';
  elsif action = 'add' then
    perform pg_advisory_xact_lock(hashtextextended('calendars:' || me, 0));
    if (select count(*) from private.outside_calendars o where o.account_id = me) >= 5 then return '{"refused": "many"}'; end if;
    -- Apple and Outlook write webcal: for the same thing.
    link := regexp_replace(btrim(data ->> 'address'), '^(webcals?|https):', 'https:', 'i');
    if link is null or link !~ '^https://[^/\s:@]+\.[^/\s:@]+/\S*$' or char_length(link) > 1000 or link like '%/calendar/feed/%' then return '{"refused": "address"}'; end if;
    if exists (select 1 from private.outside_calendars o where o.account_id = me and o.address = link) then return '{"refused": "same"}'; end if;
    insert into private.outside_calendars (workspace_id, account_id, name, address, next_at) values (workspace, me, left(btrim(data ->> 'name'), 40), link, now() + interval '1 minute') returning id into made;
    return jsonb_build_object('id', made);
  elsif action = 'remove' then
    perform private.drop_outside(o.id) from private.outside_calendars o where o.id = item and o.account_id = me and o.workspace_id = workspace;
    return '{}';
  end if;
  return '{"refused": "action"}';
exception when check_violation or invalid_text_representation then return '{"refused": "value"}';
end $$;

-- What the private address gives out: null when it is not known, "wait" after 60 reads in an hour.
create function public.calendar_feed(key text, moment timestamptz default now()) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare f private.calendar_feeds; items jsonb; low timestamptz := moment - interval '30 days'; high timestamptz := moment + interval '365 days'; zone text;
begin
  select * into f from private.calendar_feeds x where x.hash = encode(sha256(convert_to(key, 'utf8')), 'hex') for update;
  if f.hash is null or private.is_suspended(f.workspace_id) or not exists (select 1 from public.memberships m where m.workspace_id = f.workspace_id and m.account_id = f.account_id and m.state = 'active') then return null; end if;
  if f.hour > moment - interval '1 hour' and f.reads >= 60 then return '{"wait": true}'; end if;
  update private.calendar_feeds x set read_at = moment, reads = case when x.hour > moment - interval '1 hour' then x.reads + 1 else 1 end,
    hour = case when x.hour > moment - interval '1 hour' then x.hour else moment end where x.hash = f.hash;
  with found as (
    select b.id, 'booking' as kind, b.title || ' with ' || b.visitor_name as title, b.starts_at as starts, b.ends_at as ends, null::date as day, b.place_words as place, '/calendar/booking/' || b.id as path, b.moves::integer as sequence
    from public.bookings b where 'bookings' = any (f.parts) and b.workspace_id = f.workspace_id and b.account_id = f.account_id and b.state = 'confirmed' and b.starts_at between low and high
    union all
    select t.id, 'task', t.title, (t.due_on + t.due_at) at time zone t.time_zone, (t.due_on + t.due_at) at time zone t.time_zone + interval '30 minutes', null, '', '/today/tasks', t.version::integer
    from public.tasks t where 'tasks' = any (f.parts) and t.workspace_id = f.workspace_id and coalesce(t.assigned_to, t.created_by) = f.account_id and t.deleted_at is null and t.done_at is null and t.cancelled is null
      and t.kind <> 'booking' and t.due_at is not null and (t.due_on + t.due_at) at time zone t.time_zone between low and high
    union all
    select t.id, 'task', t.title, null, null, t.due_on, '', '/today/tasks', t.version::integer
    from public.tasks t where 'days' = any (f.parts) and t.workspace_id = f.workspace_id and coalesce(t.assigned_to, t.created_by) = f.account_id and t.deleted_at is null and t.done_at is null and t.cancelled is null
      and t.kind <> 'booking' and t.due_on is not null and t.due_at is null and t.due_on between low::date and high::date
    union all
    select e.id, 'follow-up', e.name || ': ' || e.person, e.next_at, e.next_at + interval '15 minutes', null, '', case when e.lead_id is not null then '/leads/' || e.lead_id else '/clients/' || e.client_id end, e.version::integer
    from public.enrolments e where 'followUps' = any (f.parts) and e.workspace_id = f.workspace_id and e.sender_id = f.account_id and e.deleted_at is null and e.state = 'running' and e.next_at between low and high
    union all
    select p.id, case p.kind when 'invoice' then 'invoice due' else 'proposal ends' end, case p.kind when 'invoice' then 'Invoice due: ' else 'Proposal ends: ' end || concat_ws(' ', nullif(p.number, ''), p.to_name), null, null, p.ends_on, '', case p.kind when 'invoice' then '/money/invoice/' else '/documents/proposal/' end || p.id, p.version::integer
    from public.papers p where 'dates' = any (f.parts) and p.workspace_id = f.workspace_id and p.created_by = f.account_id and p.deleted_at is null and p.kind in ('invoice', 'proposal') and p.status in ('sent', 'viewed', 'partial', 'overdue')
      and p.ends_on between low::date and high::date
  ), few as (select * from found order by coalesce(starts, day::timestamptz) limit 1000)
  select coalesce(jsonb_agg(case when f.names then to_jsonb(s) - 'kind' else to_jsonb(s) - 'kind' || jsonb_build_object('title', 'Tapish: ' || s.kind, 'place', '') end order by coalesce(starts, day::timestamptz)), '[]') into items from few s;
  return jsonb_build_object('items', items);
end $$;

-- Reading other calendars ---------------------------------------------------------------------

create function public.outside_work(most integer default 20, one uuid default null, moment timestamptz default now()) returns jsonb language sql security definer set search_path = ''
as $$
  with taken as (
    update private.outside_calendars o set next_at = moment + interval '10 minutes'
    where o.id in (select x.id from private.outside_calendars x where (x.next_at <= moment or x.id = one) and (one is null or x.id = one) and not private.is_suspended(x.workspace_id) order by x.next_at limit most for update skip locked)
    returning o.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'address', address, 'mark', mark, 'zone', private.person_zone(account_id, workspace_id))), '[]') from taken
$$;

-- "times" is every busy stretch from now on, or null when nothing changed or the reading failed.
create function public.outside_done(calendar uuid, times jsonb default null, new_mark text default null, trouble text default null, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare o private.outside_calendars;
begin
  select * into o from private.outside_calendars x where x.id = calendar for update;
  if o.id is null then return; end if;
  if trouble is not null then
    -- What was read before stays blocked: too much is better than a double booking.
    update private.outside_calendars set tries = tries + 1, problem = trouble, next_at = moment + case when tries < 5 then interval '30 minutes' else interval '6 hours' end where id = o.id;
    if o.tries = 5 then perform private.tell_one(o.workspace_id, o.account_id, 'team', 'calendarStopped:' || o.name); end if;
    return;
  end if;
  update private.outside_calendars set tries = 0, problem = null, read_at = moment, mark = new_mark, next_at = moment + interval '30 minutes' where id = o.id;
  if times is null then return; end if;
  update public.busy_times t set deleted_at = moment
  where t.outside_id = o.id and t.deleted_at is null and t.ends_at > moment
    and not exists (select 1 from jsonb_array_elements(times) x where (x ->> 0)::timestamptz = t.starts_at and (x ->> 1)::timestamptz = t.ends_at and (x ->> 2)::boolean = t.all_day);
  insert into public.busy_times (id, workspace_id, account_id, starts_at, ends_at, all_day, label, outside_id)
  select gen_random_uuid(), o.workspace_id, o.account_id, n.s, n.e, n.d, o.name, o.id
  from (select distinct (x ->> 0)::timestamptz as s, (x ->> 1)::timestamptz as e, (x ->> 2)::boolean as d from jsonb_array_elements(times) x) n
  where n.e > moment and not exists (select 1 from public.busy_times t where t.outside_id = o.id and t.deleted_at is null and t.starts_at = n.s and t.ends_at = n.e and t.all_day = n.d);
end $$;

-- Whether a calendar belongs to the person who asks. The function "calendar" reads it at once.
create function public.owns_calendar(calendar uuid) returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from private.outside_calendars o where o.id = calendar and o.account_id = auth.uid() and private.can_edit(o.workspace_id)) $$;

create function private.calendars_end() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.state <> 'active' then
    delete from private.calendar_feeds where workspace_id = new.workspace_id and account_id = new.account_id;
    perform private.drop_outside(o.id) from private.outside_calendars o where o.workspace_id = new.workspace_id and o.account_id = new.account_id;
  end if;
  return null;
end $$;
create trigger calendars_end after update of state on public.memberships for each row execute function private.calendars_end();

select pg_temp.patch('private.alert_kind(text,text)', $q$('hookStopped', 'chatStopped')$q$, $q$('hookStopped', 'chatStopped', 'calendarStopped')$q$);
select pg_temp.patch('private.alert_words(text,text)', $q$      when 'keyMade' then$q$, $q$      when 'calendarStopped' then array['A connection needs attention', 'The calendar “' || w.about || '” cannot be read any more. Its last known busy times stay blocked.']
      when 'keyMade' then$q$);
select pg_temp.patch('private.alert_path(public.notices)', $q$    when private.alert_kind$q$, $q$    when n.words like 'calendarStopped:%' then '/settings/calendar'
    when private.alert_kind$q$);

create function private.wake_calendars() returns void language plpgsql security definer set search_path = ''
as $$
declare url text := (select value from private.server_settings where key = 'calendar_worker_url');
begin
  if url is null or not exists (select 1 from private.outside_calendars where next_at <= now()) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret', (select value from private.server_settings where key = 'mail_worker_secret')), '{}'::jsonb;
end $$;
create function private.tidy_calendars() returns void language sql security definer set search_path = ''
as $$ delete from public.busy_times where outside_id is not null and (ends_at < now() - interval '60 days' or deleted_at < now() - interval '60 days') $$;

do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('calendars', '* * * * *', 'select private.wake_calendars()');
    perform cron.schedule('calendars-tidy', '23 4 * * *', 'select private.tidy_calendars()');
  end if;
end $$;

revoke execute on function private.drop_outside(uuid), private.calendars_end(), private.wake_calendars(), private.tidy_calendars() from public, anon, authenticated;
revoke execute on function public.my_calendars(uuid), public.change_calendars(uuid, text, uuid, jsonb), public.owns_calendar(uuid) from public, anon;
grant execute on function public.my_calendars(uuid), public.change_calendars(uuid, text, uuid, jsonb), public.owns_calendar(uuid) to authenticated;
revoke execute on function public.calendar_feed(text, timestamptz), public.outside_work(integer, uuid, timestamptz), public.outside_done(uuid, jsonb, text, text, timestamptz) from public, anon, authenticated;
grant execute on function public.calendar_feed(text, timestamptz), public.outside_work(integer, uuid, timestamptz), public.outside_done(uuid, jsonb, text, text, timestamptz) to service_role;
