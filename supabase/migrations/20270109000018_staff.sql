-- The staff side (docs/prd/06_analytics_assistant_admin_platform.md, sections 3.4 and 4.5). Staff see facts
-- about a workspace, never its content, unless its owner lets them look for a time. Each function here
-- asks private.need_staff first, and each change goes through public.staff_change, which writes the log.

create table private.staff (
  id uuid primary key default gen_random_uuid(),
  no integer generated always as identity unique,
  email text not null unique check (email = lower(btrim(email)) and private.is_email(email)),
  name text not null check (char_length(btrim(name)) between 1 and 80),
  role text not null check (role in ('support', 'operator', 'super')),
  suspended boolean not null default false,
  -- Set at the first sign-in with this address.
  account_id uuid unique,
  invited_at timestamptz not null default now(),
  last_at timestamptz
);
create table private.staff_visits (
  session uuid primary key,
  staff_id uuid not null references private.staff on delete cascade,
  last_at timestamptz not null default now()
);
create table private.staff_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  staff_no integer not null,
  staff_name text not null,
  role text not null,
  action text not null,
  target text not null default '',
  workspace_id uuid,
  reason text not null default '',
  before jsonb,
  after jsonb,
  ip text
);
create index staff_log_workspace on private.staff_log (workspace_id, id desc);
create table private.staff_notes (
  id bigint generated always as identity primary key,
  workspace_id uuid references public.workspaces on delete cascade,
  account_id uuid references public.accounts on delete cascade,
  staff_name text not null,
  words text not null check (char_length(words) between 1 and 2000),
  at timestamptz not null default now()
);
-- A limit, a plan or trial days given to one workspace. It ends by itself.
create table private.overrides (
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in ('drafts', 'messages', 'readings', 'budget', 'plan')),
  most numeric check (most >= 0),
  until timestamptz not null,
  category text not null check (category in ('goodwill', 'bug', 'tester', 'partner', 'abuse')),
  told boolean not null default false,
  primary key (workspace_id, kind)
);
create table private.suspensions (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  reason text not null,
  at timestamptz not null default now()
);
create table private.support_access (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  asked_at timestamptz,
  asked_by text,
  asked_why text,
  until timestamptz,
  allowed_by uuid references public.accounts on delete set null
);
create table private.support_looks (
  id bigint generated always as identity primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  at timestamptz not null default now(),
  staff text not null,
  what text not null,
  title text not null default ''
);
create index support_looks_workspace on private.support_looks (workspace_id, id desc);

-- Features that can be switched off or released step by step. Declared here, never in the panel.
create table private.flags (
  key text primary key,
  words text not null,
  state text not null default 'all' check (state in ('off', 'listed', 'share', 'all')),
  share smallint not null default 100 check (share between 0 and 100),
  least_version text not null default '' check (least_version ~ '^(\d{1,4}\.\d{1,4}\.\d{1,4})?$'),
  changed_at timestamptz
);
create table private.flag_rooms (
  key text not null references private.flags on delete cascade,
  workspace_id uuid not null references public.workspaces on delete cascade,
  is_on boolean not null,
  primary key (key, workspace_id)
);
insert into private.flags (key, words) values
  ('assistant', 'The assistant: its place, its buttons on records and its answers.'),
  ('weekly_summary', 'The page with the summary of each week.'),
  ('purchases', 'Buying a plan and changing it. Plans that were bought stay in force.');

create table private.tickets (
  id uuid primary key default gen_random_uuid(),
  no integer generated always as identity (start with 1001) unique,
  account_id uuid references public.accounts on delete cascade,
  workspace_id uuid references public.workspaces on delete set null,
  email text,
  topic text not null check (topic in ('problem', 'howto', 'plan', 'account', 'abuse', 'idea')),
  words text not null check (char_length(words) between 1 and 5000),
  about jsonb not null default '{}',
  state text not null default 'new' check (state in ('new', 'answered', 'closed')),
  assigned text,
  created_at timestamptz not null default now(),
  moved_at timestamptz not null default now()
);
create index tickets_open on private.tickets (moved_at) where state = 'new';
create index tickets_account on private.tickets (account_id, created_at desc);
create table private.ticket_replies (
  id bigint generated always as identity primary key,
  ticket_id uuid not null references private.tickets on delete cascade,
  -- Null when the person wrote it.
  staff text,
  words text not null check (char_length(words) between 1 and 5000),
  at timestamptz not null default now()
);
create index ticket_replies_ticket on private.ticket_replies (ticket_id, id);

create table private.problems (
  id uuid primary key default gen_random_uuid(),
  kind text not null,
  place text not null,
  platform text not null check (platform in ('android', 'ios', 'web', 'server', 'other')),
  state text not null default 'new' check (state in ('new', 'known', 'fixed', 'back', 'ignored')),
  fixed_in text not null default '',
  note text not null default '',
  first_at timestamptz not null default now(),
  last_at timestamptz not null default now(),
  unique (kind, place, platform)
);
create table private.problem_events (
  id bigint generated always as identity primary key,
  problem_id uuid not null references private.problems on delete cascade,
  at timestamptz not null default now(),
  workspace_id uuid references public.workspaces on delete set null,
  account_id uuid references public.accounts on delete set null,
  version text not null default '',
  screen text not null default ''
);
create index problem_events_problem on private.problem_events (problem_id, at desc);
create index problem_events_at on private.problem_events (at);

-- Addresses that get no email from any workspace. Only a fingerprint and a hint are kept.
create table private.never_mail (
  mark text primary key,
  hint text not null,
  reason text not null check (reason in ('asked', 'complained', 'bounced', 'staff')),
  at timestamptz not null default now(),
  by_name text not null default ''
);
create table private.alerts_told (kind text primary key, at timestamptz not null);

do $$
declare t text;
begin
  foreach t in array array['staff', 'staff_visits', 'staff_log', 'staff_notes', 'overrides', 'suspensions', 'support_access', 'support_looks', 'flags',
    'flag_rooms', 'tickets', 'ticket_replies', 'problems', 'problem_events', 'never_mail', 'alerts_told'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;

-- Nobody changes the log. It goes after 24 months.
create function private.keep_log() returns trigger language plpgsql set search_path = ''
as $$
begin
  if tg_op = 'DELETE' and old.at < now() - interval '24 months' then return old; end if;
  raise exception 'the_log_stays' using errcode = 'insufficient_privilege';
end $$;
create trigger keep before update or delete on private.staff_log for each row execute function private.keep_log();

alter table public.notices drop constraint notices_kind_check;
alter table public.notices add constraint notices_kind_check
  check (kind in ('words', 'replied', 'approval', 'bounced', 'automation', 'booked', 'document', 'paid', 'plan', 'team', 'support'));

-- Changes one passage of a function that an earlier migration made. It stops when the passage is not there.
create or replace function pg_temp.patch(fn regprocedure, was text, becomes text) returns void language plpgsql
as $$
declare body text := pg_get_functiondef(fn);
begin
  if position(was in body) = 0 then raise exception '% has changed', fn; end if;
  execute replace(body, was, becomes);
end $$;

-- What staff can set for one workspace -------------------------------------------------------------

create function private.limit_of(workspace uuid, kind text) returns integer
language sql stable security definer set search_path = ''
as $$
  select coalesce(
    (select o.most::integer from private.overrides o where o.workspace_id = workspace and o.kind = limit_of.kind and o.until > now()),
    (select p.most from public.plan_limits p where p.plan = public.current_plan(workspace) and p.kind = limit_of.kind))
$$;
create function private.limits_of(workspace uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_object_agg(k, private.limit_of(workspace, k)) from unnest(array['readings', 'drafts', 'messages']) k
$$;
create function private.is_suspended(workspace uuid) returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from private.suspensions s where s.workspace_id = workspace) $$;

select pg_temp.patch('public.ai_start(text,uuid,jsonb,boolean,boolean)', $q$select p.most into most from public.plan_limits p
    where p.plan = public.current_plan(l.workspace_id) and p.kind = coalesce(unit, 'drafts');$q$, $q$most := private.limit_of(l.workspace_id, coalesce(unit, 'drafts'));$q$);
select pg_temp.patch('public.assistant_start(uuid,uuid,uuid,text,jsonb)', $q$select p.most into most from public.plan_limits p where p.plan = public.current_plan(workspace) and p.kind = 'messages';$q$,
  $q$most := private.limit_of(workspace, 'messages');$q$);
select pg_temp.patch('public.ai_state(uuid)', $q$(select jsonb_object_agg(l.kind, l.most) from public.plan_limits l where l.plan = public.current_plan(workspace))$q$, $q$private.limits_of(workspace)$q$);
select pg_temp.patch('public.billing_state(uuid)', $q$(select jsonb_object_agg(l.kind, l.most) from public.plan_limits l where l.plan = now_on)$q$, $q$private.limits_of(workspace)$q$);
select pg_temp.patch('public.billing_state(uuid)', $q$    'manages', manages,$q$, $q$    'manages', manages,
    'given', (select jsonb_agg(jsonb_build_object('kind', o.kind, 'until', o.until) order by o.kind) from private.overrides o where o.workspace_id = workspace and o.until > now() and o.kind in ('drafts', 'messages', 'readings')),$q$);
select pg_temp.patch('private.ai_blocked(uuid)', $q$>= private.ai_setting('budget_' || plan) * 1000000$q$,
  $q$>= coalesce((select o.most from private.overrides o where o.workspace_id = workspace and o.kind = 'budget' and o.until > now()), private.ai_setting('budget_' || plan)) * 1000000$q$);

-- A suspended workspace can be read, exported and deleted. Nothing in it changes and nothing leaves it.
create or replace function private.can_edit(workspace uuid) returns boolean language sql stable set search_path = ''
as $$ select coalesce(private.my_role(workspace) in ('owner', 'admin', 'member'), false) and not private.is_suspended(workspace) $$;
create or replace function private.can_manage(workspace uuid) returns boolean language sql stable set search_path = ''
as $$ select coalesce(private.my_role(workspace) in ('owner', 'admin'), false) and not private.is_suspended(workspace) $$;
select pg_temp.patch('public.mail_work(integer,timestamptz)', $q$    where (q.status = 'queued' and q.send_at <= moment)
      or (q.status = 'sending' and i.claimed_at < moment - interval '10 minutes')$q$, $q$    where ((q.status = 'queued' and q.send_at <= moment)
      or (q.status = 'sending' and i.claimed_at < moment - interval '10 minutes')) and not private.is_suspended(q.workspace_id)$q$);
select pg_temp.patch('public.booking_mail_work(integer,timestamptz)', $q$where q.send_at <= moment and ($q$, $q$where q.send_at <= moment and not private.is_suspended(q.workspace_id) and ($q$);
select pg_temp.patch('private.find_page(text)', $q$where p.is_on and ($q$, $q$where p.is_on and not private.is_suspended(p.workspace_id) and ($q$);
select pg_temp.patch('private.find_paper(text)', $q$where k.key = link and $q$, $q$where k.key = link and not private.is_suspended(p.workspace_id) and $q$);
do $$
declare name regprocedure;
begin
  select p.oid::regprocedure into strict name from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosrc like '%from private.portals x where x.key = link and x.is_on;%';
  perform pg_temp.patch(name, 'from private.portals x where x.key = link and x.is_on;',
    'from private.portals x join public.clients y on y.id = x.client_id where x.key = link and x.is_on and not private.is_suspended(y.workspace_id);');
end $$;

create function private.mark_of(address text) returns text language sql immutable set search_path = ''
as $$ select encode(sha256(convert_to(lower(btrim(address)), 'utf8')), 'hex') $$;
select pg_temp.patch('private.blocked_for(uuid,text)', $q$    union all$q$, $q$    union all
    select case n.reason when 'bounced' then 'bounced' else 'complained' end, 0 from private.never_mail n where n.mark = private.mark_of(mailbox)
    union all$q$);

-- Feature switches --------------------------------------------------------------------------------

create function private.version_of(words text) returns integer[] language sql immutable set search_path = ''
as $$ select coalesce(string_to_array(substring(words from '^\d{1,4}\.\d{1,4}\.\d{1,4}'), '.')::integer[], '{0,0,0}') $$;
create function private.flag_on(workspace uuid, name text, version text default null) returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((select case
      when f.state = 'off' then false
      when version is not null and f.least_version <> '' and private.version_of(version) < private.version_of(f.least_version) then false
      else coalesce((select r.is_on from private.flag_rooms r where r.key = f.key and r.workspace_id = workspace),
        case f.state when 'all' then true when 'share' then ('x' || left(md5(workspace || f.key), 6))::bit(24)::integer % 100 < f.share else false end)
    end from private.flags f where f.key = name), true)
$$;
select pg_temp.patch('public.assistant_start(uuid,uuid,uuid,text,jsonb)', $q$  if not w.ai_help then return$q$, $q$  if not private.flag_on(workspace, 'assistant') then return '{"refused": "not_available"}'; end if;
  if private.is_suspended(workspace) then return '{"refused": "no_permission"}'; end if;
  if not w.ai_help then return$q$);
select pg_temp.patch('public.billing_person(uuid)', $q$  return (select$q$, $q$  if not private.flag_on(workspace, 'purchases') then raise exception 'not_available' using errcode = 'check_violation'; end if;
  return (select$q$);

-- What the app asks when it starts and from time to time.
create function public.workspace_state(workspace uuid, version text default null) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.can_read(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return jsonb_build_object(
    'flags', (select jsonb_object_agg(f.key, private.flag_on(workspace, f.key, version)) from private.flags f),
    'suspended', (select s.reason from private.suspensions s where s.workspace_id = workspace),
    'support_until', case when private.my_role(workspace) = 'owner' then (select a.until from private.support_access a where a.workspace_id = workspace and a.until > now()) end);
end $$;

-- Help from a person ------------------------------------------------------------------------------

create function private.ticket_ref(no integer) returns text language sql immutable set search_path = '' as $$ select 'T-' || no $$;
create function private.often_here(kind text, most integer) returns void
language plpgsql security definer set search_path = ''
as $$
declare spot text := private.network() || ':' || kind;
begin
  perform pg_advisory_xact_lock(hashtextextended(spot, 0));
  if (select count(*) from private.paper_tries t where t.network = spot and t.at > now() - interval '1 day') >= most then
    raise exception 'too_many' using errcode = 'check_violation';
  end if;
  insert into private.paper_tries (network) values (spot);
end $$;

-- Also for a person who is not signed in, who then gives an address.
create function public.ask_support(topic text, words text, address text default null, workspace uuid default null, about jsonb default '{}') returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t private.tickets;
begin
  words := btrim(words);
  address := lower(btrim(coalesce(nullif(btrim(address), ''), private.email_of(me))));
  if words is null or char_length(words) not between 10 and 5000 then raise exception 'words' using errcode = 'check_violation'; end if;
  if address is null or not private.is_email(address) then raise exception 'address' using errcode = 'check_violation'; end if;
  if workspace is not null and not private.can_read(workspace) then workspace := null; end if;
  if me is null then perform private.often_here('ask', 3);
  else
    perform pg_advisory_xact_lock(hashtextextended('ask:' || me, 0));
    if (select count(*) from private.tickets x where x.account_id = me and x.created_at > now() - interval '1 day') >= 5 then
      raise exception 'too_many' using errcode = 'check_violation';
    end if;
  end if;
  insert into private.tickets (account_id, workspace_id, email, topic, words, about)
  values (me, workspace, address, topic, words, (select coalesce(jsonb_object_agg(key, left(value #>> '{}', 200)), '{}') from jsonb_each(about)
    where key in ('version', 'platform', 'screen', 'connection', 'errors'))) returning * into t;
  -- Nobody can have this email sent to somebody else: it goes to the address of the account only.
  if address = private.email_of(me) then
    perform private.write_letter(array[address], format('We have your message (%s)', private.ticket_ref(t.no)),
      array['A person at Tapish reads your message and answers it. This is what you wrote:', words], 'See your messages', '/help/messages');
  end if;
  return private.ticket_ref(t.no);
end $$;

create function public.my_tickets() returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ref', private.ticket_ref(t.no), 'topic', t.topic, 'words', t.words, 'state', t.state, 'at', t.created_at,
    'replies', (select coalesce(jsonb_agg(jsonb_build_object('staff', split_part(r.staff, ' (', 1), 'words', r.words, 'at', r.at) order by r.id), '[]') from private.ticket_replies r where r.ticket_id = t.id))
    order by t.moved_at desc), '[]')
  from (select * from private.tickets x where x.account_id = (select auth.uid()) order by x.moved_at desc limit 50) t
$$;

create function public.answer_ticket(ticket uuid, words text) returns void
language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid();
begin
  words := btrim(words);
  if words is null or char_length(words) not between 1 and 5000 then raise exception 'words' using errcode = 'check_violation'; end if;
  perform 1 from private.tickets t where t.id = ticket and t.account_id = me for update;
  if not found then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if (select count(*) from private.ticket_replies r join private.tickets t on t.id = r.ticket_id where t.account_id = me and r.staff is null and r.at > now() - interval '1 day') >= 20 then
    raise exception 'too_many' using errcode = 'check_violation';
  end if;
  insert into private.ticket_replies (ticket_id, words) values (ticket, answer_ticket.words);
  update private.tickets set state = 'new', moved_at = now() where id = ticket;
end $$;

-- A person who got an unwanted email or saw a bad page. The report names the workspace by the link.
create function public.report_abuse(kind text, link text, words text) returns void
language plpgsql security definer set search_path = ''
as $$
declare room uuid;
begin
  words := btrim(words);
  if words is null or char_length(words) not between 1 and 2000 then raise exception 'words' using errcode = 'check_violation'; end if;
  room := case kind
    when 'email' then (select s.workspace_id from private.stop_links s where s.key = link)
    when 'page' then (select p.workspace_id from public.booking_pages p where p.slug = link)
    when 'paper' then (select p.workspace_id from public.papers p join private.paper_links k on k.paper_id = p.id where k.key = link) end;
  if room is null then raise exception 'unknown_link' using errcode = 'check_violation'; end if;
  perform private.often_here('abuse', 10);
  insert into private.tickets (workspace_id, topic, words, about) values (room, 'abuse', words, jsonb_build_object('from', kind));
end $$;

-- The app stopped the sending of a workspace by itself: a person looks at it.
create function private.sending_stopped() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into private.tickets (workspace_id, topic, words, about) values (new.workspace_id, 'abuse',
    case new.paused_for when 'spam' then 'Sending was paused by itself: too many of its emails were marked as spam.' else 'Sending was paused by itself: too many of its emails were not delivered.' end,
    '{"from": "check"}');
  return null;
end $$;
create trigger stopped after update on public.mail_settings for each row
  when (new.paused_for in ('spam', 'bounces') and new.paused_until is distinct from old.paused_until and new.paused_until is not null) execute function private.sending_stopped();

-- Errors of the app and the server ------------------------------------------------------------------

-- What comes in is a kind of error and a place in the code. Anything that looks different is not kept.
create function private.note_problem(kind text, place text, platform text, version text, screen text, workspace uuid, person uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare p private.problems;
begin
  kind := case when kind ~ '^[A-Za-z_][A-Za-z0-9_<>.,: ]{0,79}$' then kind else 'Error' end;
  place := case when place ~ '^[A-Za-z0-9_./:<> -]{1,160}$' then place else 'unknown' end;
  version := case when version ~ '^[0-9.+]{1,20}$' then version else '' end;
  screen := case when screen ~ '^[A-Za-z_/:-]{1,80}$' then screen else '' end;
  platform := case when platform in ('android', 'ios', 'web', 'server') then platform else 'other' end;
  insert into private.problems as x (kind, place, platform) values (kind, place, platform)
  on conflict on constraint problems_kind_place_platform_key do update set last_at = now(),
    state = case when x.state = 'fixed' and (x.fixed_in = '' or version = '' or private.version_of(version) >= private.version_of(x.fixed_in)) then 'back' else x.state end
  returning * into p;
  insert into private.problem_events (problem_id, workspace_id, account_id, version, screen) values (p.id, workspace, person, version, screen);
end $$;
create function public.report_problem(kind text, place text, platform text, version text default '', screen text default '', workspace uuid default null) returns void
language plpgsql security definer set search_path = ''
as $$
declare me uuid := auth.uid();
begin
  if me is null then perform private.often_here('problem', 20);
  elsif (select count(*) from private.problem_events e where e.account_id = me and e.at > now() - interval '1 hour') >= 30 then return; end if;
  if platform = 'server' then platform := 'other'; end if;
  if workspace is not null and not private.can_read(workspace) then workspace := null; end if;
  perform private.note_problem(kind, place, platform, version, screen, workspace, me);
end $$;
create function public.server_problem(kind text, place text) returns void
language sql security definer set search_path = ''
as $$ select private.note_problem(kind, place, 'server', '', '', null, null) $$;

-- Support access, for the owner -----------------------------------------------------------------------

create function private.need_owner(workspace uuid) returns void language plpgsql stable security definer set search_path = ''
as $$
begin
  if private.my_role(workspace) is distinct from 'owner' then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
end $$;
create function public.support_access(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare a private.support_access;
begin
  perform private.need_owner(workspace);
  select * into a from private.support_access where workspace_id = workspace;
  return jsonb_build_object(
    'until', case when a.until > now() then a.until end,
    'asked', case when a.asked_at > now() - interval '7 days' then jsonb_build_object('at', a.asked_at, 'why', a.asked_why) end,
    'looks', (select coalesce(jsonb_agg(jsonb_build_object('at', l.at, 'staff', l.staff, 'what', l.what, 'title', l.title) order by l.id desc), '[]')
      from (select * from private.support_looks x where x.workspace_id = workspace order by x.id desc limit 500) l));
end $$;
-- Hours are 24, 72 or 168. Null ends it, or says no to a question.
create function public.set_support_access(workspace uuid, hours integer) returns jsonb
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.need_owner(workspace);
  if hours is not null and hours not in (24, 72, 168) then raise exception 'hours' using errcode = 'check_violation'; end if;
  insert into private.support_access as a (workspace_id, until, allowed_by) values (workspace, now() + make_interval(hours => hours), auth.uid())
  on conflict (workspace_id) do update set until = excluded.until, allowed_by = excluded.allowed_by, asked_at = null, asked_why = null, asked_by = null;
  return public.support_access(workspace);
end $$;
-- Another owner decides anew.
create function private.owner_changed() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  update private.support_access set until = null, asked_at = null where workspace_id = new.workspace_id;
  return null;
end $$;
create trigger owner_changed after update of role on public.memberships for each row
  when (new.role = 'owner' and old.role <> 'owner') execute function private.owner_changed();

-- Who is staff ------------------------------------------------------------------------------------------

create function private.staff_rank(role text) returns integer language sql immutable set search_path = ''
as $$ select array_position(array['support', 'operator', 'super'], role) $$;

-- The one gate. Signed in with a code by email and then with the authenticator app, at most 12 hours ago,
-- and not idle for 30 minutes.
create function private.staff_door() returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  s private.staff;
  jwt jsonb := auth.jwt();
  proved timestamptz;
  visit uuid := nullif(jwt ->> 'session_id', '')::uuid;
begin
  select * into s from private.staff x where x.account_id = auth.uid();
  if s.id is null then
    update private.staff x set account_id = u.id from auth.users u
    where u.id = auth.uid() and u.email_confirmed_at is not null and x.email = lower(u.email) and x.account_id is null and x.invited_at > now() - interval '48 hours'
      and not exists (select 1 from public.memberships m where m.account_id = u.id)
    returning x.* into s;
  end if;
  if s.id is null then return '{"no": "not_staff"}'; end if;
  if s.suspended then return '{"no": "suspended"}'; end if;
  select to_timestamp(max((e ->> 'timestamp')::bigint)) into proved from jsonb_array_elements(coalesce(jwt -> 'amr', '[]')) e where e ->> 'method' = 'totp';
  if jwt ->> 'aal' is distinct from 'aal2' or proved is null or visit is null then return '{"no": "second_step"}'; end if;
  if proved < now() - interval '12 hours' or exists (select 1 from private.staff_visits v where v.session = visit and v.last_at < now() - interval '30 minutes') then
    return '{"no": "signed_out"}';
  end if;
  insert into private.staff_visits (session, staff_id) values (visit, s.id) on conflict (session) do update set last_at = now();
  update private.staff set last_at = now() where id = s.id;
  return jsonb_build_object('id', s.id, 'no', null, 'number', 'S-' || lpad(s.no::text, 3, '0'), 'name', s.name, 'role', s.role);
end $$;
create function private.need_staff(least_ text default 'support') returns private.staff
language plpgsql security definer set search_path = ''
as $$
declare
  door jsonb := private.staff_door();
  s private.staff;
begin
  if door ->> 'no' is not null then raise exception '%', door ->> 'no' using errcode = 'insufficient_privilege'; end if;
  select * into s from private.staff where id = (door ->> 'id')::uuid;
  if private.staff_rank(s.role) < private.staff_rank(least_) then raise exception 'role' using errcode = 'insufficient_privilege'; end if;
  return s;
end $$;
create function public.staff_me() returns jsonb language sql security definer set search_path = ''
as $$ select private.staff_door() - 'id' $$;

create function private.staff_sign(s private.staff) returns text language sql immutable set search_path = ''
as $$ select split_part(s.name, ' ', 1) || ' (S-' || lpad(s.no::text, 3, '0') || ')' $$;
create function private.log_staff(s private.staff, action text, target text, workspace uuid, reason text, before jsonb, after jsonb) returns void
language sql security definer set search_path = ''
as $$
  insert into private.staff_log (staff_no, staff_name, role, action, target, workspace_id, reason, before, after, ip)
  values (s.no, s.name, s.role, action, coalesce(target, ''), workspace, coalesce(reason, ''), before, after, private.visitor() ->> 'ip')
$$;

-- Staff and customers are never the same account.
create function private.no_staff_inside() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from private.staff s where s.email = private.email_of(new.account_id)) then
    raise exception 'staff_account' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger no_staff before insert on public.memberships for each row execute function private.no_staff_inside();

-- The first person is added with this in the SQL editor of the database: select private.first_staff('address', 'Name');
create function private.first_staff(address text, person text) returns text
language plpgsql set search_path = ''
as $$
begin
  if exists (select 1 from private.staff where role = 'super' and not suspended and account_id is not null) then raise exception 'There is a Super admin already. Add people in the panel.'; end if;
  if exists (select 1 from auth.users u join public.memberships m on m.account_id = u.id where lower(u.email) = lower(btrim(address))) then
    raise exception 'This address has a workspace. Use another address for staff.';
  end if;
  insert into private.staff (email, name, role) values (lower(btrim(address)), person, 'super')
  on conflict (email) do update set role = 'super', suspended = false, invited_at = now(), name = excluded.name;
  return 'Sign in at /admin within 48 hours.';
end $$;

-- What staff read ------------------------------------------------------------------------------------------

create function private.last_active(workspace uuid) returns timestamptz
language sql stable security definer set search_path = ''
as $$
  select greatest(
    (select max(updated_at) from public.leads where workspace_id = workspace and updated_by is not null),
    (select max(updated_at) from public.tasks where workspace_id = workspace and updated_by is not null),
    (select max(updated_at) from public.clients where workspace_id = workspace and updated_by is not null),
    (select max(updated_at) from public.papers where workspace_id = workspace and updated_by is not null),
    (select max(updated_at) from public.notes where workspace_id = workspace and updated_by is not null))
$$;
create function private.plan_state(workspace uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('plan', case when w.deletion_requested_at is not null then public.current_plan(w.id)::text
      when public.current_plan(w.id) = 'pro' and e.paid_plan = 'free' and coalesce(e.granted_until < now(), true) then 'trial' else public.current_plan(w.id)::text end,
    'state', case when w.deletion_requested_at is not null then 'deleted' when private.is_suspended(w.id) then 'suspended' when e.state = 'problem' then 'problem'
      when e.state = 'cancelled' and e.access_until > now() then 'ends' when e.paid_plan <> 'free' then 'active' when e.granted_until > now() then 'given' when e.trial_ends_at > now() then 'trial' else 'free' end,
    'period', e.period, 'channel', e.channel, 'until', case when e.paid_plan <> 'free' then e.access_until when e.granted_until > now() then e.granted_until when e.trial_ends_at > now() then e.trial_ends_at end)
  from public.workspaces w join public.entitlements e on e.workspace_id = w.id where w.id = workspace
$$;
create function private.mail_rates(workspace uuid, since interval, moment timestamptz default now()) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('sent', count(*), 'automatic', count(*) filter (where m.how = 'sequence'), 'bounced', count(*) filter (where m.status = 'bounced'), 'spam', count(*) filter (where m.status = 'complained'))
  from public.messages m where (workspace is null or m.workspace_id = workspace) and m.direction = 'out' and m.happened_at > moment - since
    and m.status in ('sent', 'delivered', 'delayed', 'bounced', 'complained')
$$;

create function private.staff_alerts(moment timestamptz default now()) returns table (kind text, urgent boolean, words text)
language plpgsql stable security definer set search_path = ''
as $$
declare
  spent numeric := coalesce((select s.micros from private.ai_spend s where s.month = private.this_month() and s.workspace_id is null), 0) / 1000000.0;
  budget numeric := private.ai_setting('budget_product');
  rates jsonb := private.mail_rates(null, interval '7 days', moment);
  n integer;
begin
  if private.ai_setting('paused') = 1 then return query select 'ai_paused', true, 'AI is paused for everyone.'; end if;
  if budget > 0 and spent >= budget * 0.5 then
    return query select 'ai_' || case when spent >= budget then 100 when spent >= budget * 0.8 then 80 else 50 end, spent >= budget * 0.8, format('AI has used %s%% of the monthly budget of $%s.', floor(spent * 100 / budget), trunc(budget));
  end if;
  select count(*) into n from public.messages m where m.status = 'queued' and m.send_at < moment - interval '15 minutes' and not private.is_suspended(m.workspace_id);
  if n > 0 then return query select 'mail_late', true, format('Emails more than 15 minutes late: %s. Look if the mail function runs.', n); end if;
  select count(*) into n from private.letters l where l.sent_at is null and l.tries >= 8;
  if n > 0 then return query select 'letters', true, format('Account emails that could not be sent: %s.', n); end if;
  if (rates ->> 'sent')::integer >= 20 then
    if (rates ->> 'spam')::numeric / (rates ->> 'sent')::numeric >= 0.001 then
      return query select 'spam', (rates ->> 'spam')::numeric / (rates ->> 'sent')::numeric >= 0.003, format('Marked as spam in 7 days: %s of %s emails.', rates ->> 'spam', rates ->> 'sent');
    end if;
    if (rates ->> 'bounced')::numeric / (rates ->> 'sent')::numeric >= 0.02 then
      return query select 'bounces', (rates ->> 'bounced')::numeric / (rates ->> 'sent')::numeric >= 0.05, format('Not delivered in 7 days: %s of %s emails.', rates ->> 'bounced', rates ->> 'sent');
    end if;
  end if;
  select count(*) into n from private.runs r where r.state = 'failed' and r.created_at > moment - interval '1 hour';
  if n > 20 then return query select 'runs', true, format('Automation runs that failed in the last hour: %s.', n); end if;
  for n in select count(distinct e.workspace_id) from private.problem_events e join private.problems p on p.id = e.problem_id
    where e.at > moment - interval '1 hour' and p.state in ('new', 'back') group by e.problem_id having count(distinct e.workspace_id) >= 5 loop
    return query select 'errors', true, format('One error hit %s workspaces in the last hour.', n);
    exit;
  end loop;
  select count(*) into n from private.problems p where p.state = 'back';
  if n > 0 then return query select 'errors_back', false, format('Errors that came back after a fix: %s.', n); end if;
  select count(*) into n from public.entitlements e where e.state = 'problem';
  if n > 0 then return query select 'payments', false, format('Subscriptions with a payment problem: %s.', n); end if;
  select count(*) into n from private.tickets t where t.state = 'new' and t.moved_at < moment - case when extract(isodow from moment) in (6, 7, 1) then interval '3 days' else interval '1 day' end;
  if n > 0 then return query select 'support', false, format('Messages that have waited more than one working day: %s.', n); end if;
  if (select count(*) from private.staff s where s.role = 'super' and not s.suspended and s.account_id is not null) < 2 then
    return query select 'one_super', false, 'Only one Super admin exists. Add a second so nobody gets locked out.';
  end if;
end $$;

create function private.staff_queues() returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_agg(jsonb_build_object('name', name, 'waiting', waiting, 'late', late, 'oldest', oldest, 'failed', failed)) from (
    select 1 as o, 'Emails of workspaces' as name, count(*) filter (where m.status = 'queued') as waiting, count(*) filter (where m.status = 'queued' and m.send_at < now() - interval '15 minutes') as late,
      min(m.send_at) filter (where m.status = 'queued') as oldest, count(*) filter (where m.status = 'notSent' and m.updated_at > now() - interval '1 day') as failed from public.messages m where m.direction = 'out' and m.status in ('queued', 'notSent')
    union all select 2, 'Booking emails', count(*) filter (where state = 'queued'), count(*) filter (where state = 'queued' and send_at < now() - interval '15 minutes'), min(send_at) filter (where state = 'queued'), count(*) filter (where state = 'failed' and created_at > now() - interval '1 day') from private.booking_mails where state in ('queued', 'failed')
    union all select 3, 'Account emails', count(*) filter (where tries < 8), count(*) filter (where tries < 8 and send_at < now() - interval '15 minutes'), min(created_at) filter (where tries < 8), count(*) filter (where tries >= 8) from private.letters where sent_at is null
    union all select 4, 'Sequence steps', count(*), count(*) filter (where next_at < now() - interval '15 minutes'), min(next_at), 0 from public.enrolments where state = 'running' and deleted_at is null
    union all select 5, 'Automation runs', count(*) filter (where state = 'running'), count(*) filter (where state = 'running' and next_at < now() - interval '15 minutes'), min(next_at) filter (where state = 'running'), count(*) filter (where state = 'failed' and created_at > now() - interval '1 day') from private.runs
    union all select 6, 'AI requests', count(*) filter (where ended_at is null), count(*) filter (where ended_at is null and started_at < now() - interval '15 minutes'), min(started_at) filter (where ended_at is null), count(*) filter (where outcome = 'error' and started_at > now() - interval '1 day') from private.ai_tasks where ended_at is null or started_at > now() - interval '1 day'
  ) q
$$;

create function private.staff_overview() returns jsonb
language sql stable security definer set search_path = ''
as $$
  with rooms as (select w.id, w.name, w.created_at, private.last_active(w.id) as active, private.plan_state(w.id) as plan,
      (select a.level from public.autopilot a where a.workspace_id = w.id) as level
    from public.workspaces w where w.deletion_requested_at is null),
  people as (select a.created_at from public.accounts a join auth.users u on u.id = a.id
    where a.deletion_requested_at is null and u.email_confirmed_at is not null and not exists (select 1 from private.staff s where s.email = lower(u.email)))
  select jsonb_build_object(
    'at', now(),
    'alerts', (select coalesce(jsonb_agg(jsonb_build_object('kind', kind, 'urgent', urgent, 'words', words) order by urgent desc), '[]') from private.staff_alerts()),
    'accounts', (select jsonb_build_array(count(*) filter (where created_at > now() - interval '1 day'), count(*) filter (where created_at > now() - interval '7 days'), count(*) filter (where created_at > now() - interval '30 days'), count(*)) from people),
    'workspaces', (select jsonb_build_array(count(*) filter (where created_at > now() - interval '1 day'), count(*) filter (where created_at > now() - interval '7 days'), count(*) filter (where created_at > now() - interval '30 days'), count(*)) from rooms),
    'active', (select jsonb_build_array(count(*) filter (where active > now() - interval '1 day'), count(*) filter (where active > now() - interval '7 days'), count(*) filter (where active > now() - interval '30 days')) from rooms),
    'days', (select jsonb_agg(jsonb_build_object('day', d::date, 'accounts', (select count(*) from people p where (p.created_at at time zone 'utc')::date = d::date)) order by d)
      from generate_series((now() at time zone 'utc')::date - 29, (now() at time zone 'utc')::date, interval '1 day') d),
    'plans', (select coalesce(jsonb_object_agg(k, n), '{}') from (select plan ->> 'plan' as k, count(*) as n from rooms group by 1) x),
    'levels', (select coalesce(jsonb_object_agg(k, n), '{}') from (select level::text as k, count(*) as n from rooms where level is not null group by 1) x),
    'trials_ending', (select count(*) from rooms where plan ->> 'state' = 'trial' and (plan ->> 'until')::timestamptz < now() + interval '7 days'),
    'payment_problems', (select count(*) from rooms where plan ->> 'state' = 'problem'),
    'suspended', (select count(*) from rooms where plan ->> 'state' = 'suspended'),
    'paused_sending', (select count(*) from public.mail_settings s where s.paused_until > now()),
    'ai', jsonb_build_object(
      'spent', (select coalesce(sum(s.micros), 0) from private.ai_spend s where s.month = private.this_month() and s.workspace_id is null), 'budget', private.ai_setting('budget_product'),
      'today', (select coalesce(sum(l.cost_micros), 0) from private.ai_log l where l.at > date_trunc('day', now() at time zone 'utc') at time zone 'utc'),
      'top', (select coalesce(jsonb_agg(x), '[]') from (select r.id, r.name, r.plan ->> 'plan' as plan, s.micros from private.ai_spend s join rooms r on r.id = s.workspace_id where s.month = private.this_month() order by s.micros desc limit 10) x)),
    'mail', jsonb_build_object('day', private.mail_rates(null, interval '1 day'), 'week', private.mail_rates(null, interval '7 days')),
    'queues', private.staff_queues(),
    'problems', (select count(*) from private.problems p where p.state in ('new', 'back')),
    'problem_events', (select count(*) from private.problem_events e where e.at > now() - interval '1 day'),
    'tickets', (select jsonb_build_object('open', count(*) filter (where t.topic <> 'abuse'), 'abuse', count(*) filter (where t.topic = 'abuse'), 'oldest', min(t.moved_at)) from private.tickets t where t.state = 'new'),
    'deletions', (select count(*) from public.workspaces w where w.deletion_requested_at is not null) + (select count(*) from public.accounts a where a.deletion_requested_at is not null))
$$;

create function private.page_of(ask jsonb) returns integer language sql immutable set search_path = ''
as $$ select greatest(0, least(2000, coalesce((ask ->> 'page')::integer, 0))) * 50 $$;

create function private.staff_workspaces(ask jsonb) returns jsonb
language sql stable security definer set search_path = ''
as $$
  with found as (
    select w.id, w.name, w.country, w.created_at, private.email_of(private.owner_of(w.id)) as owner, private.plan_state(w.id) as plan, private.last_active(w.id) as active,
      (select a.level::text from public.autopilot a where a.workspace_id = w.id) as level,
      (select count(*) from public.memberships m where m.workspace_id = w.id and m.state <> 'removed') as people,
      exists (select 1 from public.mail_settings s where s.workspace_id = w.id and s.paused_until > now()) as paused,
      exists (select 1 from private.overrides o where o.workspace_id = w.id and o.until > now()) as given,
      exists (select 1 from private.support_access a where a.workspace_id = w.id and a.until > now()) as access
    from public.workspaces w
    where coalesce(ask ->> 'words', '') = '' or w.id::text = ask ->> 'words' or (char_length(ask ->> 'words') >= 3 and position(lower(ask ->> 'words') in lower(w.name)) > 0)
      or exists (select 1 from public.memberships m join auth.users u on u.id = m.account_id where m.workspace_id = w.id and m.state <> 'removed' and lower(u.email) = lower(ask ->> 'words'))
  ), kept as (select * from found where (coalesce(ask ->> 'plan', '') = '' or plan ->> 'plan' = ask ->> 'plan') and (coalesce(ask ->> 'state', '') = '' or plan ->> 'state' = ask ->> 'state')
    and (coalesce(ask ->> 'level', '') = '' or level = ask ->> 'level')
    and (case ask ->> 'mark' when 'paused' then paused when 'given' then given when 'access' then access else true end))
  select jsonb_build_object('count', (select count(*) from kept), 'rows', (select coalesce(jsonb_agg(to_jsonb(k)), '[]') from (select * from kept
    order by case when ask ->> 'sort' = 'active' then active end desc nulls last, case when ask ->> 'sort' = 'name' then lower(name) end, created_at desc limit 50 offset private.page_of(ask)) k))
$$;

create function private.staff_workspace(room uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'id', w.id, 'name', left(w.name, 80), 'created_at', w.created_at, 'country', w.country, 'zone', w.time_zone, 'currency', w.currency, 'active', private.last_active(w.id), 'deletion', w.deletion_requested_at,
    'plan', private.plan_state(w.id), 'suspended', (select to_jsonb(s) from private.suspensions s where s.workspace_id = w.id),
    'members', (select jsonb_agg(jsonb_build_object('id', m.account_id, 'name', private.name_of(m.account_id), 'email', private.email_of(m.account_id), 'role', m.role, 'state', m.state) order by m.role, m.joined_at) from public.memberships m where m.workspace_id = w.id),
    'counts', jsonb_build_object(
      'Leads', (select count(*) from public.leads x where x.workspace_id = w.id and x.deleted_at is null),
      'Clients', (select count(*) from public.clients x where x.workspace_id = w.id and x.deleted_at is null),
      'Proposals', (select count(*) from public.papers x where x.workspace_id = w.id and x.kind = 'proposal' and x.deleted_at is null),
      'Contracts', (select count(*) from public.papers x where x.workspace_id = w.id and x.kind = 'contract' and x.deleted_at is null),
      'Invoices', (select count(*) from public.papers x where x.workspace_id = w.id and x.kind = 'invoice' and x.deleted_at is null),
      'Projects', (select count(*) from public.projects x where x.workspace_id = w.id and x.deleted_at is null),
      'Tasks', (select count(*) from public.tasks x where x.workspace_id = w.id and x.deleted_at is null),
      'Time entries', (select count(*) from public.time_entries x where x.workspace_id = w.id and x.deleted_at is null),
      'Sequences running', (select count(*) from public.enrolments x where x.workspace_id = w.id and x.state = 'running' and x.deleted_at is null),
      'Automations on', (select count(*) from public.automations x where x.workspace_id = w.id and x.is_on and x.deleted_at is null),
      'Waiting for approval', (select count(*) from public.approvals x where x.workspace_id = w.id and x.state = 'waiting' and x.deleted_at is null)),
    'limits', private.limits_of(w.id), 'used', (select coalesce(jsonb_object_agg(u.kind, u.used), '{}') from public.ai_use u where u.workspace_id = w.id and u.month = private.this_month()),
    'spent', coalesce((select s.micros from private.ai_spend s where s.month = private.this_month() and s.workspace_id = w.id), 0),
    'budget', coalesce((select o.most from private.overrides o where o.workspace_id = w.id and o.kind = 'budget' and o.until > now()), private.ai_setting('budget_' || public.current_plan(w.id))),
    'overrides', (select coalesce(jsonb_agg(to_jsonb(o) - 'workspace_id' - 'told' order by o.kind), '[]') from private.overrides o where o.workspace_id = w.id and o.until > now()),
    'mail', jsonb_build_object('week', private.mail_rates(w.id, interval '7 days'), 'month', private.mail_rates(w.id, interval '30 days'),
      'paused_until', (select s.paused_until from public.mail_settings s where s.workspace_id = w.id and s.paused_until > now()), 'paused_for', (select s.paused_for from public.mail_settings s where s.workspace_id = w.id),
      'blocked', (select count(*) from public.suppressions s where s.workspace_id = w.id and s.deleted_at is null)),
    'level', (select a.level from public.autopilot a where a.workspace_id = w.id), 'autopilot_paused', (select a.paused_at from public.autopilot a where a.workspace_id = w.id),
    'flags', (select jsonb_agg(jsonb_build_object('key', f.key, 'on', private.flag_on(w.id, f.key), 'own', (select r.is_on from private.flag_rooms r where r.key = f.key and r.workspace_id = w.id)) order by f.key) from private.flags f),
    'access', (select jsonb_build_object('until', case when a.until > now() then a.until end, 'asked_at', case when a.asked_at > now() - interval '7 days' then a.asked_at end) from private.support_access a where a.workspace_id = w.id),
    'tickets', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ref', private.ticket_ref(t.no), 'topic', t.topic, 'state', t.state, 'at', t.created_at) order by t.created_at desc), '[]') from private.tickets t where t.workspace_id = w.id),
    'notes', (select coalesce(jsonb_agg(jsonb_build_object('at', n.at, 'by', n.staff_name, 'words', n.words) order by n.id desc), '[]') from private.staff_notes n where n.workspace_id = w.id),
    'log', (select coalesce(jsonb_agg(jsonb_build_object('at', l.at, 'by', l.staff_name, 'action', l.action, 'reason', l.reason) order by l.id desc), '[]') from (select * from private.staff_log x where x.workspace_id = w.id order by x.id desc limit 20) l))
  from public.workspaces w where w.id = room
$$;

create function private.staff_accounts(ask jsonb, one uuid default null) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if one is null then
    return (with kept as (
      select a.id, a.name, lower(u.email::text) as email, a.created_at, u.last_sign_in_at as last_in, (select count(*) from public.memberships m where m.account_id = a.id and m.state <> 'removed') as workspaces,
        case when a.deletion_requested_at is not null then 'deleted' when u.banned_until > now() then 'suspended' when u.email_confirmed_at is null then 'unconfirmed' else 'active' end as state
      from public.accounts a join auth.users u on u.id = a.id where not exists (select 1 from private.staff s where s.email = lower(u.email))
        and (coalesce(ask ->> 'words', '') = '' or a.id::text = ask ->> 'words' or lower(u.email) = lower(btrim(ask ->> 'words'))))
      select jsonb_build_object('count', (select count(*) from kept k where coalesce(ask ->> 'state', '') in ('', k.state)),
        'rows', (select coalesce(jsonb_agg(to_jsonb(x)), '[]') from (select * from kept k where coalesce(ask ->> 'state', '') in ('', k.state) order by k.created_at desc limit 50 offset private.page_of(ask)) x)));
  end if;
  return (select jsonb_build_object('id', a.id, 'name', a.name, 'email', lower(u.email::text), 'created_at', a.created_at, 'zone', a.time_zone, 'last_in', u.last_sign_in_at,
      'state', case when a.deletion_requested_at is not null then 'deleted' when u.banned_until > now() then 'suspended' when u.email_confirmed_at is null then 'unconfirmed' else 'active' end,
      'second_step', exists (select 1 from auth.mfa_factors f where f.user_id = a.id and f.status = 'verified'), 'sessions', (select count(*) from auth.sessions s where s.user_id = a.id),
      'workspaces', (select coalesce(jsonb_agg(jsonb_build_object('id', w.id, 'name', left(w.name, 80), 'role', m.role, 'state', m.state)), '[]') from public.memberships m join public.workspaces w on w.id = m.workspace_id where m.account_id = a.id),
      'letters', (select coalesce(jsonb_agg(jsonb_build_object('at', l.created_at, 'subject', case when l.subject like 'Re: %' or l.subject like 'We have your message%' then 'Answer from support' else l.subject end, 'sent', l.sent_at, 'test', l.simulated) order by l.created_at desc), '[]')
        from (select * from private.letters x where x.to_address = lower(u.email) order by x.created_at desc limit 20) l),
      'tickets', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ref', private.ticket_ref(t.no), 'topic', t.topic, 'state', t.state, 'at', t.created_at) order by t.created_at desc), '[]') from private.tickets t where t.account_id = a.id),
      'notes', (select coalesce(jsonb_agg(jsonb_build_object('at', n.at, 'by', n.staff_name, 'words', n.words) order by n.id desc), '[]') from private.staff_notes n where n.account_id = a.id),
      'log', (select coalesce(jsonb_agg(jsonb_build_object('at', l.at, 'by', l.staff_name, 'action', l.action, 'reason', l.reason) order by l.id desc), '[]') from private.staff_log l where l.target = a.id::text))
    from public.accounts a join auth.users u on u.id = a.id where a.id = one);
end $$;

create function private.staff_ticket(ticket uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('id', t.id, 'ref', private.ticket_ref(t.no), 'topic', t.topic, 'words', t.words, 'about', t.about, 'state', t.state, 'assigned', t.assigned, 'email', t.email, 'at', t.created_at,
    'account', t.account_id, 'workspace', t.workspace_id, 'workspace_name', (select left(w.name, 80) from public.workspaces w where w.id = t.workspace_id), 'plan', (select private.plan_state(t.workspace_id)),
    'mail', case when t.topic = 'abuse' and t.workspace_id is not null then private.mail_rates(t.workspace_id, interval '7 days') end,
    'access', (select case when a.until > now() then a.until end from private.support_access a where a.workspace_id = t.workspace_id),
    'replies', (select coalesce(jsonb_agg(jsonb_build_object('staff', r.staff, 'words', r.words, 'at', r.at) order by r.id), '[]') from private.ticket_replies r where r.ticket_id = t.id),
    'earlier', (select coalesce(jsonb_agg(jsonb_build_object('id', e.id, 'ref', private.ticket_ref(e.no), 'topic', e.topic, 'state', e.state, 'at', e.created_at) order by e.created_at desc), '[]') from private.tickets e
      where e.id <> t.id and (e.email = t.email or t.topic = 'abuse' and e.topic = 'abuse' and e.workspace_id = t.workspace_id)))
  from private.tickets t where t.id = ticket
$$;

-- What the owner let staff look at. Nothing here can change a record.
create function private.support_view(s private.staff, room uuid, kind text, record uuid) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  answer jsonb;
  name text;
begin
  if not exists (select 1 from private.support_access a where a.workspace_id = room and a.until > now()) then raise exception 'access_ended' using errcode = 'check_violation'; end if;
  if kind is null or kind not in ('leads', 'clients', 'tasks', 'papers', 'projects', 'messages', 'sequences', 'automations', 'approvals', 'activity', 'schedules', 'templates') then
    raise exception 'kind' using errcode = 'check_violation';
  end if;
  if record is null then
    execute format($f$select coalesce(jsonb_agg(x), '[]') from (select r.id, left(coalesce(j ->> 'number', j ->> 'title', j ->> 'name', nullif(j ->> 'subject', ''), j ->> 'what', ''), 120) as title,
      coalesce(j ->> 'stage', j ->> 'status', j ->> 'state', '') as state, r.updated_at from public.%I r, lateral to_jsonb(r) j where r.workspace_id = $1 and r.deleted_at is null order by r.updated_at desc limit 200) x$f$, kind)
    into answer using room;
  else
    execute format('select to_jsonb(r) - array[''versions'', ''version'', ''sync_id'', ''workspace_id'', ''created_by'', ''updated_by''] from public.%I r where r.workspace_id = $1 and r.id = $2', kind) into answer using room, record;
    if answer is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
    name := left(coalesce(answer ->> 'number', answer ->> 'title', answer ->> 'name', nullif(answer ->> 'subject', ''), answer ->> 'what', ''), 120);
  end if;
  insert into private.support_looks (workspace_id, staff, what, title) values (room, private.staff_sign(s), kind || case when record is null then ':list' else '' end, coalesce(name, ''));
  perform private.log_staff(s, 'looked', kind || coalesce(':' || record, ''), room, '', null, null);
  return jsonb_build_object('rows', case when record is null then answer end, 'record', case when record is not null then answer end,
    'until', (select a.until from private.support_access a where a.workspace_id = room));
end $$;

create function public.staff_read(what text, ask jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  s private.staff := private.need_staff();
  skip integer := private.page_of(ask);
  one uuid := nullif(ask ->> 'id', '')::uuid;
  words text := btrim(coalesce(ask ->> 'words', ''));
begin
  if what in ('workspaces', 'accounts', 'deliveries') and words like '%@%' then perform private.log_staff(s, 'searched_email', private.hide(lower(words)), null, '', null, null); end if;
  case what
    when 'overview' then return private.staff_overview();
    when 'workspaces' then return private.staff_workspaces(ask);
    when 'workspace' then return private.staff_workspace(one);
    when 'accounts' then return private.staff_accounts(ask);
    when 'account' then return private.staff_accounts(ask, one);
    when 'view' then return private.support_view(s, one, ask ->> 'kind', nullif(ask ->> 'record', '')::uuid);
    when 'tickets' then
      return (with kept as (select t.* from private.tickets t where (coalesce(ask ->> 'state', '') = '' or t.state = ask ->> 'state') and (coalesce(ask ->> 'topic', '') = '' or t.topic = ask ->> 'topic'))
        select jsonb_build_object('count', (select count(*) from kept), 'rows', (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'ref', private.ticket_ref(k.no), 'topic', k.topic, 'words', left(k.words, 120), 'email', k.email,
          'workspace', (select left(w.name, 80) from public.workspaces w where w.id = k.workspace_id), 'state', k.state, 'assigned', k.assigned, 'at', k.moved_at)), '[]')
          from (select * from kept order by (state = 'new') desc, case when state = 'new' then moved_at end, moved_at desc limit 50 offset skip) k)));
    when 'ticket' then return private.staff_ticket(one);
    when 'subscriptions' then
      return (with kept as (select e.workspace_id as id, left(w.name, 80) as name, e.paid_plan as plan, e.period, e.channel, e.state, e.access_until as until, e.next_plan, e.next_period, u.provider
          from public.entitlements e join public.workspaces w on w.id = e.workspace_id left join private.subscriptions u on u.workspace_id = e.workspace_id where e.paid_plan <> 'free')
        select jsonb_build_object('count', (select count(*) from kept k where coalesce(ask ->> 'state', '') in ('', k.state)),
          'rows', (select coalesce(jsonb_agg(to_jsonb(k)), '[]') from (select * from kept k where coalesce(ask ->> 'state', '') in ('', k.state) order by k.until limit 50 offset skip) k),
          'totals', (select jsonb_build_object('pro_month', count(*) filter (where plan = 'pro' and period = 'month'), 'pro_year', count(*) filter (where plan = 'pro' and period = 'year'),
            'team_month', count(*) filter (where plan = 'team' and period = 'month'), 'team_year', count(*) filter (where plan = 'team' and period = 'year')) from kept where state <> 'cancelled'),
          'left', (select coalesce(jsonb_agg(jsonb_build_object('at', r.at, 'plan', r.plan, 'reason', r.reason, 'words', r.words) order by r.id desc), '[]') from (select * from private.leaving_reasons order by id desc limit 20) r)));
    when 'flags' then
      return (select jsonb_agg(to_jsonb(f) || jsonb_build_object('rooms', (select coalesce(jsonb_agg(jsonb_build_object('id', r.workspace_id, 'name', left(w.name, 80), 'on', r.is_on)), '[]') from private.flag_rooms r join public.workspaces w on w.id = r.workspace_id where r.key = f.key),
        'on_for', (select count(*) from public.workspaces w where private.flag_on(w.id, f.key)), 'of', (select count(*) from public.workspaces),
        'log', (select coalesce(jsonb_agg(jsonb_build_object('at', l.at, 'by', l.staff_name, 'reason', l.reason, 'before', l.before, 'after', l.after) order by l.id desc), '[]') from private.staff_log l where l.action = 'set_flag' and l.target = f.key)) order by f.key) from private.flags f);
    when 'ai' then
      return jsonb_build_object('settings', (select jsonb_object_agg(a.key, a.value) from private.ai_settings a), 'limits', (select jsonb_agg(to_jsonb(p) order by p.kind, p.plan) from public.plan_limits p),
        'spent', coalesce((select sum(x.micros) from private.ai_spend x where x.month = private.this_month() and x.workspace_id is null), 0),
        'tasks', (select coalesce(jsonb_agg(x order by x.cost desc), '[]') from (select l.task, l.model, count(*) as requests, round(avg(l.tokens_in + l.cache_read + l.cache_written)) as tokens_in, round(avg(l.tokens_out)) as tokens_out, sum(l.cost_micros) as cost,
          count(*) filter (where l.outcome in ('provider_error', 'timed_out')) as failed from private.ai_log l where l.at >= private.this_month() group by 1, 2) x),
        'ratings', (select jsonb_build_object('good', count(*) filter (where m.rating = 1), 'bad', count(*) filter (where m.rating = -1)) from public.chat_messages m where m.rating is not null and m.said_at > now() - interval '30 days'),
        'shared', (select coalesce(jsonb_agg(jsonb_build_object('at', a.at, 'question', a.question, 'answer', a.answer, 'reasons', a.reasons, 'words', a.words) order by a.at desc), '[]') from (select * from private.shared_answers order by at desc limit 50) a),
        'log', (select coalesce(jsonb_agg(jsonb_build_object('at', l.at, 'by', l.staff_name, 'target', l.target, 'reason', l.reason, 'before', l.before, 'after', l.after) order by l.id desc), '[]') from (select * from private.staff_log y where y.action in ('set_ai', 'set_plan_limit') order by y.id desc limit 30) l));
    when 'problems' then
      return (with kept as (select p.*, (select count(*) from private.problem_events e where e.problem_id = p.id and e.at > now() - interval '1 day') as day, (select count(*) from private.problem_events e where e.problem_id = p.id and e.at > now() - interval '7 days') as week,
          (select count(distinct e.workspace_id) from private.problem_events e where e.problem_id = p.id) as workspaces, (select count(distinct e.account_id) from private.problem_events e where e.problem_id = p.id) as people
        from private.problems p where (coalesce(ask ->> 'state', '') = '' or p.state = ask ->> 'state' or ask ->> 'state' = 'open' and p.state in ('new', 'back', 'known')) and (coalesce(ask ->> 'platform', '') = '' or p.platform = ask ->> 'platform'))
        select jsonb_build_object('count', (select count(*) from kept), 'rows', (select coalesce(jsonb_agg(to_jsonb(k)), '[]') from (select * from kept order by people desc, last_at desc limit 50 offset skip) k)));
    when 'problem' then
      return (select to_jsonb(p) || jsonb_build_object('events', (select coalesce(jsonb_agg(jsonb_build_object('at', e.at, 'workspace', e.workspace_id, 'version', e.version, 'screen', e.screen) order by e.id desc), '[]') from (select * from private.problem_events x where x.problem_id = p.id order by x.id desc limit 20) e),
        'versions', (select coalesce(jsonb_object_agg(v, n), '{}') from (select version as v, count(*) as n from private.problem_events x where x.problem_id = p.id group by 1) y)) from private.problems p where p.id = one);
    when 'deliveries' then
      return (with kept as (
          select m.happened_at as at, m.workspace_id as workspace, case when m.paper_id is not null then 'document' when m.how = 'sequence' then 'sequence' else 'email' end as kind, m.how = 'sequence' as automatic, m.other_email as email, m.status::text as state, m.reason as why, m.simulated as test
            from public.messages m where m.direction = 'out' and m.status <> 'draft' and m.happened_at > now() - interval '90 days'
          union all select b.created_at, b.workspace_id, 'booking', true, b.email, b.state, null, null from private.booking_mails b
          union all select l.created_at, null, 'account', true, l.to_address, case when l.sent_at is not null then 'sent' when l.tries >= 8 then 'failed' else 'queued' end, null, l.simulated from private.letters l)
        select jsonb_build_object('rows', (select coalesce(jsonb_agg(to_jsonb(k) || jsonb_build_object('email', private.hide(k.email))), '[]') from (select * from kept x where (words = '' or lower(x.email) = lower(words)) and (coalesce(ask ->> 'state', '') = '' or x.state = ask ->> 'state')
          and (coalesce(ask ->> 'kind', '') = '' or x.kind = ask ->> 'kind') and (one is null or x.workspace = one) order by x.at desc limit 50 offset skip) k),
          'queues', private.staff_queues(),
          'failed', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'at', l.created_at, 'email', private.hide(l.to_address), 'subject', l.subject)), '[]') from (select * from private.letters x where x.sent_at is null and x.tries >= 8 order by x.created_at desc limit 50) l)));
    when 'automation' then
      return jsonb_build_object(
        'levels', (select coalesce(jsonb_object_agg(k, n), '{}') from (select a.level::text as k, count(*) as n from public.autopilot a join public.workspaces w on w.id = a.workspace_id and w.deletion_requested_at is null group by 1) x),
        'day', private.mail_rates(null, interval '1 day'), 'week', private.mail_rates(null, interval '7 days'), 'lines', jsonb_build_object('spam', private.mail_limit('pause_spam'), 'bounces', private.mail_limit('pause_bounces')),
        'paused', (select coalesce(jsonb_agg(jsonb_build_object('id', w.id, 'name', left(w.name, 80), 'for', m.paused_for, 'until', m.paused_until, 'week', private.mail_rates(w.id, interval '7 days'))), '[]') from public.mail_settings m join public.workspaces w on w.id = m.workspace_id where m.paused_until > now()),
        'by_people', (select count(*) from public.autopilot a where a.paused_at is not null),
        'waiting', (select count(*) from public.approvals a where a.state = 'waiting' and a.deleted_at is null), 'waiting_long', (select count(distinct a.workspace_id) from public.approvals a where a.state = 'waiting' and a.deleted_at is null and a.created_at < now() - interval '7 days'),
        'near', (select coalesce(jsonb_agg(x), '[]') from (select w.id, left(w.name, 80) as name, r as week from public.workspaces w, lateral private.mail_rates(w.id, interval '7 days') r
          where (r ->> 'sent')::integer >= 20 and ((r ->> 'spam')::numeric * 100 / (r ->> 'sent')::numeric >= private.mail_limit('pause_spam') / 2.0 or (r ->> 'bounced')::numeric * 100 / (r ->> 'sent')::numeric >= private.mail_limit('pause_bounces') / 2.0)) x));
    when 'blocked' then
      return jsonb_build_object('found', case when words <> '' then (select to_jsonb(n) - 'mark' from private.never_mail n where n.mark = private.mark_of(words)) end,
        'count', (select count(*) from private.never_mail), 'rows', (select coalesce(jsonb_agg(to_jsonb(n) - 'mark' order by n.at desc), '[]') from (select * from private.never_mail order by at desc limit 50 offset skip) n));
    when 'deletions' then
      return (select coalesce(jsonb_agg(x order by x.due), '[]') from (
        select 'workspace' as kind, w.id, left(w.name, 80) as name, w.deletion_requested_at as asked, w.deletion_requested_at + interval '30 days' as due from public.workspaces w where w.deletion_requested_at is not null
        union all select 'account', a.id, private.email_of(a.id), a.deletion_requested_at, a.deletion_requested_at + interval '30 days' from public.accounts a where a.deletion_requested_at is not null) x);
    when 'staff' then
      perform private.need_staff('super');
      return (select jsonb_agg(jsonb_build_object('id', x.id, 'number', 'S-' || lpad(x.no::text, 3, '0'), 'name', x.name, 'email', x.email, 'role', x.role, 'last_at', x.last_at, 'me', x.id = s.id,
        'state', case when x.suspended then 'suspended' when x.account_id is not null then 'active' when x.invited_at < now() - interval '48 hours' then 'expired' else 'invited' end) order by x.no) from private.staff x);
    when 'log' then
      return (with kept as (select * from private.staff_log l where (s.role = 'super' or l.staff_no = s.no) and (one is null or l.workspace_id = one) and (coalesce(ask ->> 'action', '') = '' or l.action = ask ->> 'action'))
        select jsonb_build_object('count', (select count(*) from kept), 'rows', (select coalesce(jsonb_agg(to_jsonb(k)), '[]') from (select * from kept order by id desc limit case when s.role = 'super' and ask ? 'all' then 20000 else 50 end offset skip) k)));
    else raise exception 'unknown' using errcode = 'check_violation';
  end case;
end $$;

-- What staff change ----------------------------------------------------------------------------------------

-- The owner always hears what was done and why, in the app and by email.
create function private.tell_owner(room uuid, words text, reason text) returns void
language sql security definer set search_path = ''
as $$
  select private.tell_one(room, private.owner_of(room), 'support', 'did:' || words || ' ' || reason),
    private.write_letter(array[private.email_of(private.owner_of(room))], 'Tapish support made a change to your workspace', array[words, 'Reason: ' || reason, 'You can answer in the app.'], 'Write to us', '/help/contact')
$$;

create function public.staff_change(action text, target text, value jsonb default '{}', reason text default '') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  s private.staff;
  room uuid;
  person uuid;
  least_ text := case
    when action in ('note', 'account_note', 'pause_sending', 'ask_access', 'ticket_take', 'ticket_reply', 'ticket_close') then 'support'
    when action in ('resume_sending', 'give_plan', 'extend_trial', 'limit', 'end_limit', 'sign_out', 'set_flag', 'flag_room', 'problem', 'letter_again', 'letter_drop', 'block', 'unblock') then 'operator'
    when action in ('suspend', 'restore', 'account_suspend', 'account_restore', 'set_ai', 'set_plan_limit', 'staff_add', 'staff_role', 'staff_suspend', 'staff_restore', 'staff_remove', 'staff_reset') then 'super' end;
  before jsonb;
  after jsonb;
  words text;
  most numeric := (value ->> 'most')::numeric;
  until timestamptz := (value ->> 'until')::timestamptz;
  t private.tickets;
  other private.staff;
begin
  if least_ is null then raise exception 'unknown' using errcode = 'check_violation'; end if;
  s := private.need_staff(least_);
  reason := btrim(coalesce(reason, ''));
  if action not in ('note', 'account_note', 'ticket_take', 'ticket_reply', 'ticket_close') and char_length(reason) not between 10 and 500 then raise exception 'reason' using errcode = 'check_violation'; end if;
  if action in ('note', 'pause_sending', 'resume_sending', 'ask_access', 'give_plan', 'extend_trial', 'limit', 'end_limit', 'suspend', 'restore', 'flag_room') then
    select w.id into room from public.workspaces w where w.id = target::uuid for update;
    if room is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
  elsif action in ('account_note', 'sign_out', 'account_suspend', 'account_restore') then
    select a.id into person from public.accounts a where a.id = target::uuid for update;
    if person is null or exists (select 1 from private.staff x where x.account_id = person) then raise exception 'not_found' using errcode = 'check_violation'; end if;
  elsif action like 'staff_%' and action <> 'staff_add' then
    -- One at a time, so that a Super admin always stays.
    perform pg_advisory_xact_lock(hashtextextended('staff', 0));
    select * into other from private.staff x where x.id = target::uuid for update;
    if other.id is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
    if other.id = s.id then raise exception 'yourself' using errcode = 'check_violation'; end if;
    before := jsonb_build_object('name', other.name, 'role', other.role, 'suspended', other.suspended);
  end if;

  case action
    when 'note' then insert into private.staff_notes (workspace_id, staff_name, words) values (room, s.name, value ->> 'words');
    when 'account_note' then insert into private.staff_notes (account_id, staff_name, words) values (person, s.name, value ->> 'words');
    when 'pause_sending' then
      until := now() + make_interval(days => least(365, greatest(1, coalesce((value ->> 'days')::integer, 7))));
      update public.mail_settings m set paused_until = until, paused_for = 'staff' where m.workspace_id = room;
      after := jsonb_build_object('until', until);
      perform private.tell_owner(room, 'Tapish support paused the sending of emails.', reason);
    when 'resume_sending' then
      select jsonb_build_object('until', m.paused_until, 'for', m.paused_for) into before from public.mail_settings m where m.workspace_id = room;
      update public.mail_settings m set paused_until = null, paused_for = null where m.workspace_id = room;
      perform private.tell_owner(room, 'Tapish support ended the pause of sending. Emails go out again.', reason);
    when 'ask_access' then
      insert into private.support_access as a (workspace_id, asked_at, asked_by, asked_why) values (room, now(), private.staff_sign(s), reason)
      on conflict (workspace_id) do update set asked_at = now(), asked_by = excluded.asked_by, asked_why = excluded.asked_why;
      perform private.tell_one(room, private.owner_of(room), 'support', 'asked:' || reason);
      perform private.write_letter(array[private.email_of(private.owner_of(room))], 'Tapish support asked to look at your workspace', array['Tapish support asked to look at your workspace. They can only read, for the time you choose, and you see what they open.', 'Reason: ' || reason,
        'If you do nothing, nobody gets access.'], 'Answer', '/settings/support-access');
    when 'give_plan' then
      if value ->> 'plan' not in ('pro', 'team') then raise exception 'plan' using errcode = 'check_violation'; end if;
      if until is null or until <= now() or until > now() + interval '12 months 1 day' then raise exception 'until' using errcode = 'check_violation'; end if;
      select jsonb_build_object('plan', e.granted_plan, 'until', e.granted_until) into before from public.entitlements e where e.workspace_id = room;
      insert into private.overrides (workspace_id, kind, until, category) values (room, 'plan', until, coalesce(value ->> 'category', 'goodwill'))
      on conflict (workspace_id, kind) do update set until = excluded.until, category = excluded.category, told = false;
      update public.entitlements e set granted_plan = (value ->> 'plan')::public.plan_name, granted_until = until where e.workspace_id = room;
      perform private.settle_plan(room, now());
      after := jsonb_build_object('plan', value ->> 'plan', 'until', until);
      perform private.tell_owner(room, format('Your workspace has the %s plan until %s. Nothing is charged.', initcap(value ->> 'plan'), private.date_words(until, room)), reason);
    when 'extend_trial' then
      if coalesce((value ->> 'days')::integer, 0) not between 1 and 30 then raise exception 'days' using errcode = 'check_violation'; end if;
      select jsonb_build_object('until', e.trial_ends_at) into before from public.entitlements e where e.workspace_id = room;
      update public.entitlements e set trial_ends_at = greatest(e.trial_ends_at, now()) + make_interval(days => (value ->> 'days')::integer), trial_told = 0 where e.workspace_id = room returning e.trial_ends_at into until;
      perform private.settle_plan(room, now());
      after := jsonb_build_object('until', until);
      perform private.tell_owner(room, format('Your trial now ends on %s.', private.date_words(until, room)), reason);
    when 'limit' then
      if value ->> 'kind' not in ('drafts', 'messages', 'readings', 'budget') or most is null or most < 0 or most > 100000 then raise exception 'limit' using errcode = 'check_violation'; end if;
      if until is null or until <= now() or until > now() + interval '12 months 1 day' then raise exception 'until' using errcode = 'check_violation'; end if;
      if most < (case when value ->> 'kind' = 'budget' then private.ai_setting('budget_' || public.current_plan(room)) else (select p.most from public.plan_limits p where p.plan = public.current_plan(room) and p.kind = value ->> 'kind') end)
        and (s.role <> 'super' or value ->> 'category' is distinct from 'abuse') then raise exception 'below_plan' using errcode = 'check_violation'; end if;
      select to_jsonb(o) - 'workspace_id' - 'told' into before from private.overrides o where o.workspace_id = room and o.kind = value ->> 'kind';
      insert into private.overrides (workspace_id, kind, most, until, category) values (room, value ->> 'kind', most, until, coalesce(value ->> 'category', 'goodwill'))
      on conflict (workspace_id, kind) do update set most = excluded.most, until = excluded.until, category = excluded.category, told = false;
      after := jsonb_build_object('kind', value ->> 'kind', 'most', most, 'until', until);
      if value ->> 'kind' <> 'budget' then
        perform private.tell_owner(room, format('Your monthly limit for %s is %s until %s.', case value ->> 'kind' when 'drafts' then 'AI proposal drafts' when 'messages' then 'assistant messages' else 'lead readings' end, trunc(most), private.date_words(until, room)), reason);
      end if;
    when 'end_limit' then
      select to_jsonb(o) - 'workspace_id' - 'told' into before from private.overrides o where o.workspace_id = room and o.kind = value ->> 'kind';
      if before is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      delete from private.overrides o where o.workspace_id = room and o.kind = value ->> 'kind';
      if value ->> 'kind' = 'plan' then
        update public.entitlements e set granted_until = now() where e.workspace_id = room;
        perform private.settle_plan(room, now());
      end if;
      perform private.tell_owner(room, 'A change by Tapish support to your plan or limits has ended.', reason);
    when 'suspend' then
      insert into private.suspensions (workspace_id, reason) values (room, reason) on conflict (workspace_id) do update set reason = excluded.reason;
      perform private.tell_owner(room, 'Your workspace is suspended. You can read and export everything. Nothing can be changed or sent.', reason);
    when 'restore' then
      delete from private.suspensions x where x.workspace_id = room;
      perform private.tell_owner(room, 'Your workspace works again.', reason);
    when 'flag_room' then
      if not exists (select 1 from private.flags f where f.key = value ->> 'key') then raise exception 'not_found' using errcode = 'check_violation'; end if;
      delete from private.flag_rooms r where r.workspace_id = room and r.key = value ->> 'key';
      if value ->> 'on' is not null then insert into private.flag_rooms (key, workspace_id, is_on) values (value ->> 'key', room, (value ->> 'on')::boolean); end if;
      after := value;
    when 'set_flag' then
      select to_jsonb(f) - 'words' - 'changed_at' into before from private.flags f where f.key = target for update;
      if before is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      update private.flags f set state = value ->> 'state', share = coalesce((value ->> 'share')::smallint, f.share), least_version = coalesce(value ->> 'least_version', f.least_version), changed_at = now()
      where f.key = target returning to_jsonb(f) - 'words' - 'changed_at' into after;
    when 'sign_out' then
      delete from auth.sessions x where x.user_id = person;
      perform private.write_letter(array[private.email_of(person)], 'You were signed out on every device', array['Tapish support signed you out on every device. Sign in again with your email address.', 'Reason: ' || reason]);
    when 'account_suspend' then
      update auth.users u set banned_until = now() + interval '100 years' where u.id = person;
      delete from auth.sessions x where x.user_id = person;
      perform private.write_letter(array[private.email_of(person)], 'Your Tapish account is suspended', array['You cannot sign in for now. Your data stays as it is.', 'Reason: ' || reason, 'Write to us if you think this is a mistake. We can also export or delete your data for you.'], 'Write to us', '/help/contact');
    when 'account_restore' then
      update auth.users u set banned_until = null where u.id = person;
      perform private.write_letter(array[private.email_of(person)], 'Your Tapish account works again', array['You can sign in again.', 'Reason: ' || reason]);
    when 'set_ai' then
      select to_jsonb(a.value) into before from private.ai_settings a where a.key = target for update;
      if before is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      if most is null or most < 0 or most > 100000 or target = 'paused' and most not in (0, 1) then raise exception 'limit' using errcode = 'check_violation'; end if;
      update private.ai_settings a set value = most where a.key = target;
      after := to_jsonb(most);
    when 'set_plan_limit' then
      select to_jsonb(p.most) into before from public.plan_limits p where p.plan || ':' || p.kind = target for update;
      if before is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      if most is null or most not between 0 and 100000 then raise exception 'limit' using errcode = 'check_violation'; end if;
      update public.plan_limits p set most = (value ->> 'most')::integer where p.plan || ':' || p.kind = target;
      after := to_jsonb(most);
    when 'problem' then
      if value ->> 'state' not in ('known', 'fixed', 'ignored', 'new') then raise exception 'state' using errcode = 'check_violation'; end if;
      select jsonb_build_object('state', p.state, 'fixed_in', p.fixed_in) into before from private.problems p where p.id = target::uuid for update;
      if before is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      update private.problems p set state = value ->> 'state', fixed_in = case when value ->> 'fixed_in' ~ '^\d{1,4}\.\d{1,4}\.\d{1,4}$' then value ->> 'fixed_in' else '' end, note = reason where p.id = target::uuid;
      after := value;
    when 'letter_again' then
      update private.letters l set tries = 0, send_at = now() where l.id = target::uuid and l.sent_at is null and l.tries >= 8;
      if not found then raise exception 'not_found' using errcode = 'check_violation'; end if;
    when 'letter_drop' then
      delete from private.letters l where l.id = target::uuid and l.sent_at is null and l.tries >= 8;
      if not found then raise exception 'not_found' using errcode = 'check_violation'; end if;
    when 'block' then
      if not coalesce(private.is_email(lower(btrim(target))), false) then raise exception 'address' using errcode = 'check_violation'; end if;
      insert into private.never_mail (mark, hint, reason, by_name) values (private.mark_of(target), private.hide(lower(btrim(target))), case when value ->> 'reason' = 'asked' then 'asked' else 'staff' end, s.name) on conflict (mark) do nothing;
      target := private.hide(lower(btrim(target)));
    when 'unblock' then
      select n.reason into words from private.never_mail n where n.mark = private.mark_of(target);
      if words is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      if words in ('asked', 'complained') and not coalesce((value ->> 'owner_asked')::boolean, false) then raise exception 'owner_must_ask' using errcode = 'check_violation'; end if;
      delete from private.never_mail n where n.mark = private.mark_of(target);
      target := private.hide(lower(btrim(target)));
    when 'ticket_take', 'ticket_reply', 'ticket_close' then
      select * into t from private.tickets x where x.id = target::uuid for update;
      if t.id is null then raise exception 'not_found' using errcode = 'check_violation'; end if;
      room := t.workspace_id;
      if action = 'ticket_take' then update private.tickets x set assigned = s.name where x.id = t.id;
      elsif action = 'ticket_close' then update private.tickets x set state = 'closed', moved_at = now() where x.id = t.id;
      else
        words := btrim(coalesce(value ->> 'words', ''));
        if t.email is null then raise exception 'no_address' using errcode = 'check_violation'; end if;
        if char_length(words) not between 1 and 5000 then raise exception 'words' using errcode = 'check_violation'; end if;
        -- The first answer wins. The page says how many replies it showed.
        if (select count(*) from private.ticket_replies r where r.ticket_id = t.id) <> coalesce((value ->> 'seen')::integer, -1) then raise exception 'moved_on' using errcode = 'check_violation'; end if;
        insert into private.ticket_replies (ticket_id, staff, words) values (t.id, private.staff_sign(s), words);
        update private.tickets x set state = 'answered', assigned = coalesce(x.assigned, s.name), moved_at = now() where x.id = t.id;
        perform private.write_letter(array[t.email], format('Re: your message to Tapish (%s)', private.ticket_ref(t.no)), string_to_array(words, E'\n\n') || array[split_part(s.name, ' ', 1) || ', Tapish support'],
          case when t.account_id is not null then 'Answer' else 'Write to us again' end, case when t.account_id is not null then '/help/messages' else '/help/contact' end);
        if room is not null and t.account_id is not null then perform private.tell_one(room, t.account_id, 'support', 'answered:' || private.ticket_ref(t.no)); end if;
        after := jsonb_build_object('words', words);
      end if;
      target := private.ticket_ref(t.no);
    when 'staff_add' then
      target := lower(btrim(target));
      if exists (select 1 from auth.users u join public.memberships m on m.account_id = u.id where lower(u.email) = target) then raise exception 'is_customer' using errcode = 'check_violation'; end if;
      insert into private.staff (email, name, role) values (target, value ->> 'name', value ->> 'role')
      on conflict (email) do update set name = excluded.name, role = excluded.role, invited_at = now() where private.staff.account_id is null;
      if not found then raise exception 'exists' using errcode = 'check_violation'; end if;
      after := value;
      perform private.write_letter(array[target], 'You were added to the staff of Tapish', array[format('%s added you to the staff of Tapish.', s.name), 'Sign in with this email address within 48 hours and set up an authenticator app.'], 'Sign in', '/admin');
    when 'staff_role' then update private.staff x set role = value ->> 'role' where x.id = other.id; after := value;
    when 'staff_suspend' then update private.staff x set suspended = true where x.id = other.id; delete from auth.sessions x where x.user_id = other.account_id;
    when 'staff_restore' then update private.staff x set suspended = false where x.id = other.id;
    when 'staff_remove' then delete from private.staff x where x.id = other.id; delete from auth.sessions x where x.user_id = other.account_id;
    when 'staff_reset' then delete from auth.mfa_factors f where f.user_id = other.account_id; delete from auth.sessions x where x.user_id = other.account_id;
  end case;

  if action like 'staff_%' then
    if not exists (select 1 from private.staff x where x.role = 'super' and not x.suspended and x.account_id is not null) then raise exception 'last_super' using errcode = 'check_violation'; end if;
    if action <> 'staff_add' then target := other.email; end if;
    perform private.write_letter((select array_agg(x.email) from private.staff x where x.role = 'super' and not x.suspended), 'The staff of Tapish changed', array[format('%s: %s (%s).', s.name, replace(action, '_', ' '), target), 'Reason: ' || reason], 'Open the staff list', '/admin/staff');
  end if;
  perform private.log_staff(s, action, target, room, reason, before, after);
  return jsonb_build_object('done', true);
end $$;

-- Each hour --------------------------------------------------------------------------------------------------

create function private.run_staff(moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  r record;
  done integer := 0;
begin
  for r in update private.overrides o set told = true where not o.told and o.until between moment and moment + interval '3 days' and o.kind <> 'budget' returning o.* loop
    perform private.tell_one(r.workspace_id, private.owner_of(r.workspace_id), 'support', format('did:What Tapish support gave you ends on %s.', private.date_words(r.until, r.workspace_id)));
    perform private.write_letter(array[private.email_of(private.owner_of(r.workspace_id))], format('A change by Tapish support ends on %s', private.date_words(r.until, r.workspace_id)),
      array[case when r.kind = 'plan' then 'The plan that Tapish support gave your workspace ends on that day. Nothing is deleted and nothing is charged.' else 'The limit that Tapish support set for your workspace goes back to the one of your plan on that day.' end], 'See your plan', '/settings/billing');
    done := done + 1;
  end loop;
  delete from private.overrides o where o.until < moment;
  for r in update private.support_access a set until = null where a.until <= moment returning a.workspace_id loop
    perform private.tell_one(r.workspace_id, private.owner_of(r.workspace_id), 'support', 'ended');
    done := done + 1;
  end loop;
  update private.tickets t set state = 'closed' where t.state = 'answered' and t.moved_at < moment - interval '14 days';
  delete from private.tickets t where t.state = 'closed' and t.moved_at < moment - interval '24 months';
  delete from private.problem_events e where e.at < moment - interval '90 days';
  delete from private.problems p where p.last_at < moment - interval '90 days';
  delete from private.staff_log l where l.at < moment - interval '24 months';
  delete from private.support_looks l where l.at < moment - interval '24 months';
  delete from private.staff_visits v where v.last_at < moment - interval '2 days';
  -- Each alert goes out once a day while it lasts.
  for r in select a.* from private.staff_alerts(moment) a where a.kind <> 'one_super' and not exists (select 1 from private.alerts_told t where t.kind = a.kind and t.at > moment - interval '1 day') loop
    insert into private.alerts_told (kind, at) values (r.kind, moment) on conflict (kind) do update set at = excluded.at;
    perform private.write_letter((select array_agg(x.email) from private.staff x where x.role in ('super', 'operator') and not x.suspended and x.account_id is not null),
      case when r.urgent then 'Urgent: ' else '' end || r.words, array[r.words], 'Open the panel', '/admin');
    done := done + 1;
  end loop;
  return done;
end $$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then perform cron.schedule('staff', '*/10 * * * *', 'select private.run_staff()'); end if;
end $$;

revoke execute on all functions in schema private from public, anon;
do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'private'::regnamespace and p.proname in ('limit_of', 'limits_of', 'mark_of', 'version_of', 'flag_on', 'ticket_ref', 'often_here', 'sending_stopped',
    'note_problem', 'need_owner', 'owner_changed', 'staff_rank', 'staff_door', 'need_staff', 'staff_sign', 'log_staff', 'no_staff_inside', 'first_staff', 'last_active', 'plan_state', 'mail_rates', 'staff_alerts', 'staff_overview', 'staff_queues',
    'page_of', 'staff_workspaces', 'staff_workspace', 'staff_accounts', 'staff_ticket', 'support_view', 'tell_owner', 'run_staff', 'keep_log') loop
    execute format('revoke execute on function %s from authenticated', f);
  end loop;
  foreach f in array array['public.workspace_state(uuid,text)', 'public.my_tickets()', 'public.answer_ticket(uuid,text)', 'public.support_access(uuid)', 'public.set_support_access(uuid,integer)', 'public.staff_me()', 'public.staff_read(text,jsonb)', 'public.staff_change(text,text,jsonb,text)']::regprocedure[] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  foreach f in array array['public.ask_support(text,text,text,uuid,jsonb)', 'public.report_abuse(text,text,text)', 'public.report_problem(text,text,text,text,text,uuid)']::regprocedure[] loop
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
  revoke execute on function public.server_problem(text, text) from public, anon, authenticated;
  grant execute on function public.server_problem(text, text) to service_role;
end $$;
-- The rules of the tables ask these.
grant execute on function private.is_suspended(uuid) to authenticated;
-- ai_state runs with the rights of the caller.
grant execute on function private.limits_of(uuid) to authenticated;
