-- Public job boards and saved searches. Section 4.14 of docs/prd/02_leads_inbox_scoring.md; what
-- differs is in docs/DECISIONS.md from 219. The Edge Function "leads" asks the boards; the rules
-- are here.

-- The board closed the listing, so its text is gone from the lead.
alter table public.leads add column listing_closed_at timestamptz;

create table private.boards (
  name text primary key check (name in ('jobicy', 'himalayas', 'remoteok')),
  -- Named in the setting JOB_FEEDS_ENABLED of the function.
  named boolean not null default false,
  minute smallint not null check (minute between 1 and 59),
  tried_at timestamptz,
  read_at timestamptz,
  problem text
);
insert into private.boards (name, minute) values ('jobicy', 17), ('himalayas', 29), ('remoteok', 43);

-- Listings are public: one store for every workspace.
create table private.listings (
  id uuid primary key default gen_random_uuid(),
  board text not null references private.boards,
  key text not null check (char_length(key) <= 300),
  url text not null check (url ~ '^https://' and char_length(url) <= 1000),
  apply_url text not null check (apply_url ~ '^https://' and char_length(apply_url) <= 1000),
  title text not null,
  company text not null default '',
  place text not null default '',
  work text not null default '',
  contract boolean not null default false,
  tags text[] not null default '{}',
  pay jsonb,
  description text not null default '',
  -- What a search looks through.
  words text not null default '',
  posted_at timestamptz not null,
  expires_at timestamptz,
  closed_at timestamptz,
  stored_at timestamptz not null default now(),
  unique (board, key)
);
create index listings_new on private.listings (board, stored_at);

create table public.board_choices (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  boards text[] not null default '{}'
);

create table public.job_searches (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  boards text[] not null,
  look_for text[] not null check (cardinality(look_for) between 1 and 30),
  leave_out text[] not null default '{}' check (cardinality(leave_out) <= 30),
  contract_only boolean not null default true,
  every text not null default 'hour' check (every in ('hour', 'day', 'week')),
  at_time time not null default '08:00',
  weekday smallint not null default 1 check (weekday between 1 and 7),
  add_strong boolean not null default true,
  line smallint not null default 60 check (line between 0 and 100),
  paused boolean not null default false,
  created_by uuid references auth.users on delete set null,
  created_at timestamptz not null default now(),
  -- Listings stored later than this were not looked at yet.
  seen_to timestamptz not null default now() - interval '100 years',
  next_at timestamptz not null default now(),
  claimed_at timestamptz,
  last_at timestamptz,
  last_added integer not null default 0,
  last_suggested integer not null default 0,
  deleted_at timestamptz
);
create index job_searches_workspace on public.job_searches (workspace_id) where deleted_at is null;

-- What became of a listing in one workspace.
create table public.suggestions (
  workspace_id uuid not null references public.workspaces on delete cascade,
  listing_id uuid not null references private.listings on delete cascade,
  searches uuid[] not null default '{}',
  state text not null default 'suggested' check (state in ('suggested', 'added', 'saved', 'hidden')),
  why text check (why in ('line', 'limit', 'only', 'known')),
  score smallint not null check (score between 0 and 100),
  lead_id uuid references public.leads on delete set null,
  at timestamptz not null default now(),
  primary key (workspace_id, listing_id)
);
create index suggestions_lead on public.suggestions (lead_id);

do $$
declare t text;
begin
  foreach t in array array['board_choices', 'job_searches', 'suggestions'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  alter table private.boards enable row level security;
  alter table private.listings enable row level security;
end $$;
insert into private.mail_limits (key, value) values ('searches', 10), ('board_leads_day', 30);

create function private.board_title(board text) returns text language sql immutable set search_path = ''
as $$ select case board when 'jobicy' then 'Jobicy' when 'himalayas' then 'Himalayas' when 'remoteok' then 'Remote OK' end $$;

-- The boards ---------------------------------------------------------------------------

-- Boards that nobody named any more lose their listings; what became a lead stays.
create function private.settle_boards(enabled text[]) returns void language plpgsql security definer set search_path = ''
as $$
begin
  update private.boards b set named = b.name = any (enabled) where b.named is distinct from (b.name = any (enabled));
  delete from private.listings l where not (l.board = any (enabled)) and not exists (select 1 from public.suggestions s where s.listing_id = l.id and s.state in ('added', 'saved'));
  delete from public.suggestions s using private.listings l where l.id = s.listing_id and not (l.board = any (enabled)) and s.state not in ('added', 'saved');
end $$;

-- The latest moment a board should have been asked: once an hour, at its own minute.
create function private.board_slot(minute smallint, moment timestamptz) returns timestamptz language sql immutable set search_path = ''
as $$ select date_trunc('hour', moment, 'UTC') + make_interval(mins => minute) - case when date_trunc('hour', moment, 'UTC') + make_interval(mins => minute) > moment then interval '1 hour' else interval '0' end $$;

-- Which boards to ask now, and the listings there that people keep.
create function public.board_work(enabled text[], moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare answer jsonb;
begin
  perform private.settle_boards(enabled);
  with due as (
    update private.boards b set tried_at = moment where (b.tried_at is null or b.tried_at < private.board_slot(b.minute, moment)) returning b.*)
  select jsonb_agg(jsonb_build_object('board', d.name, 'open', (select coalesce(jsonb_agg(x.key), '[]') from (
      select l.key from private.listings l where l.board = d.name and l.closed_at is null
        and exists (select 1 from public.suggestions s where s.listing_id = l.id and s.state <> 'hidden') order by l.posted_at desc limit 300) x)))
  into answer from due d where d.named;
  return coalesce(answer, '[]');
end $$;

-- The text of a board leaves the lead; what the user wrote stays.
create function private.close_listing(listing uuid, moment timestamptz) returns void language plpgsql security definer set search_path = ''
as $$
declare l private.listings;
begin
  update private.listings x set closed_at = moment where x.id = listing and x.closed_at is null returning * into l;
  if l.id is null then return; end if;
  update public.leads d set listing_closed_at = moment, captured_text = '',
    title = case when d.title = left(btrim(regexp_replace(l.title, '\s+', ' ', 'g')), 200) then 'Closed listing on ' || private.board_title(l.board) else d.title end,
    description = case when d.description = left(l.description, 20000) then '' else d.description end,
    client_company = case when d.client_company = nullif(left(btrim(l.company), 120), '') then null else d.client_company end,
    value_minor = case when d.field_sources ->> 'value' = 'route' then null else d.value_minor end,
    value_currency = case when d.field_sources ->> 'value' = 'route' then null else d.value_currency end,
    budget_max_minor = case when d.field_sources ->> 'value' = 'route' then null else d.budget_max_minor end,
    budget_kind = case when d.field_sources ->> 'value' = 'route' then null else d.budget_kind end,
    skills = case when d.field_sources ->> 'skills' = 'route' then '{}' else d.skills end
  where d.id in (select s.lead_id from public.suggestions s where s.listing_id = l.id);
  delete from public.suggestions s where s.listing_id = l.id and s.state in ('suggested', 'hidden');
  update private.listings x set description = '', words = '' where x.id = l.id;
end $$;

create function public.board_take(board text, listings jsonb, closed text[] default '{}', problem text default null, moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  n integer := 0;
  x uuid;
begin
  if problem is not null then
    update private.boards b set problem = left(board_take.problem, 200) where b.name = board;
    return 0;
  end if;
  insert into private.listings as l (board, key, url, apply_url, title, company, place, work, contract, tags, pay, description, words, posted_at, expires_at, stored_at)
  select board, i ->> 'key', i ->> 'url', i ->> 'apply_url', left(i ->> 'title', 200), left(coalesce(i ->> 'company', ''), 120), left(coalesce(i ->> 'place', ''), 300), left(coalesce(i ->> 'work', ''), 60),
    coalesce((i ->> 'contract')::boolean, false), t.tags, nullif(i -> 'pay', 'null'), left(coalesce(i ->> 'description', ''), 20000),
    lower(concat_ws(' ', i ->> 'title', array_to_string(t.tags, ' '), left(i ->> 'description', 20000))), (i ->> 'posted_at')::timestamptz, (i ->> 'expires_at')::timestamptz, moment
  from (select distinct on (e ->> 'key') e i from jsonb_array_elements(listings) e order by e ->> 'key') d,
    lateral (select coalesce(array_agg(left(v, 50)), '{}') tags from (select v from jsonb_array_elements_text(case when jsonb_typeof(i -> 'tags') = 'array' then i -> 'tags' else '[]' end) v limit 20) y) t
  where (i ->> 'posted_at')::timestamptz > moment - interval '30 days' and coalesce((i ->> 'expires_at')::timestamptz, 'infinity') > moment and coalesce(btrim(i ->> 'title'), '') <> ''
  on conflict on constraint listings_board_key_key do update set title = excluded.title, tags = excluded.tags, pay = excluded.pay, description = excluded.description, words = excluded.words,
    apply_url = excluded.apply_url, url = excluded.url, expires_at = excluded.expires_at where l.closed_at is null;
  get diagnostics n = row_count;
  for x in select l.id from private.listings l where l.board = board_take.board and l.closed_at is null and (l.key = any (closed) or l.expires_at <= moment) loop
    perform private.close_listing(x, moment);
  end loop;
  -- After 30 days a listing is old, whatever the board says. A lead keeps what it has.
  delete from private.listings l where l.board = board_take.board and l.posted_at < moment - interval '30 days'
    and not exists (select 1 from public.suggestions s where s.listing_id = l.id and s.state in ('added', 'saved'));
  delete from public.suggestions s using private.listings l where l.id = s.listing_id and l.board = board_take.board and l.posted_at < moment - interval '30 days' and s.state in ('suggested', 'hidden');
  update private.boards b set read_at = moment, problem = null where b.name = board;
  update public.job_searches s set next_at = moment where s.every = 'hour' and s.deleted_at is null and not s.paused and board = any (s.boards);
  return n;
end $$;

-- The searches -------------------------------------------------------------------------

create function private.next_search(every text, at_time time, weekday smallint, zone text, moment timestamptz) returns timestamptz language sql stable set search_path = ''
as $$
  select case when every = 'hour' then moment + interval '1 hour' else
    (select min(x) from (select ((moment at time zone zone)::date + d + at_time) at time zone zone as x, (moment at time zone zone)::date + d as day from generate_series(0, 8) d) y
      where x > moment and (every = 'day' or extract(isodow from day) = weekday)) end
$$;

-- Whole words, whatever the case. "c++" and "node.js" are words too.
create function private.has_word(words text, wanted text) returns boolean language sql immutable set search_path = ''
as $$
  select position(lower(btrim(wanted)) in words) > 0
    and words ~ ('(^|[^[:alnum:]])' || regexp_replace(lower(btrim(wanted)), '([^[:alnum:][:space:]])', '\\\1', 'g') || '($|[^[:alnum:]+#])')
$$;

create function private.matches(l private.listings, boards text[], look_for text[], leave_out text[], contract_only boolean) returns boolean language sql stable set search_path = ''
as $$
  select l.board = any (boards) and l.closed_at is null
    and (not contract_only or l.contract or private.has_word(l.words, 'contract') and l.board = 'remoteok' or private.has_word(l.words, 'freelance') or private.has_word(l.words, 'freelancer'))
    and exists (select 1 from unnest(look_for) k where private.has_word(l.words, k))
    and not exists (select 1 from unnest(leave_out) k where private.has_word(l.words, k))
$$;

-- A listing in the columns of a lead, for the score and for the lead.
create function private.listing_lead(l private.listings) returns jsonb language sql stable set search_path = ''
as $$
  select jsonb_strip_nulls(jsonb_build_object('title', l.title, 'description', l.description, 'link', l.url, 'client_company', l.company, 'skills', to_jsonb(l.tags), 'relationship', 'publicPost', 'posted_at', l.posted_at,
    'value_minor', case when l.pay ->> 'per' = 'hour' then coalesce(l.pay -> 'min_minor', l.pay -> 'max_minor') end, 'budget_max_minor', case when l.pay ->> 'per' = 'hour' and l.pay ? 'min_minor' then l.pay -> 'max_minor' end,
    'value_currency', case when l.pay ->> 'per' = 'hour' then l.pay -> 'currency' end, 'budget_kind', case when l.pay ->> 'per' = 'hour' then 'hourly' end))
$$;

-- One search that is due, with the listings it has not seen.
create function public.search_work(moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  s public.job_searches;
  open text[];
  answer jsonb;
begin
  select * into s from public.job_searches x where x.next_at <= moment and x.deleted_at is null and not x.paused and (x.claimed_at is null or x.claimed_at < moment - interval '2 minutes')
    and not private.is_suspended(x.workspace_id) order by x.next_at limit 1 for update skip locked;
  if s.id is null then return null; end if;
  update public.job_searches x set claimed_at = moment where x.id = s.id;
  select array_agg(b.name) into open from private.boards b join public.board_choices c on c.workspace_id = s.workspace_id and b.name = any (c.boards) where b.named and b.name = any (s.boards);
  select jsonb_build_object('search', s.id, 'to', moment, 'currency', w.currency, 'today', (moment at time zone w.time_zone)::date,
    'minimum_fixed', private.own_rate(w.id, 'minimumProject', w.currency), 'minimum_hourly', private.own_rate(w.id, 'hourlyRate', w.currency), 'month_first', false,
    'rules', (select r.rules from public.scoring_rules r where r.workspace_id = w.id order by r.version desc limit 1),
    'skills', (select coalesce(jsonb_agg(f.fields ->> 'name'), '[]') from public.profile_facts f where f.workspace_id = w.id and f.kind = 'skill' and f.state = 'confirmed' and f.deleted_at is null),
    'listings', coalesce((select jsonb_agg(jsonb_build_object('listing', l.id, 'lead', private.listing_lead(l) || '{"source":"jobBoard","captured_text":"","field_sources":{}}')) from (
      select * from private.listings l where l.stored_at > s.seen_to and l.stored_at <= moment and l.posted_at > case when s.last_at is null then moment - interval '7 days' else moment - interval '30 days' end
        and private.matches(l, coalesce(open, '{}'), s.look_for, s.leave_out, s.contract_only)
        and not exists (select 1 from public.suggestions g where g.workspace_id = s.workspace_id and g.listing_id = l.id and g.state <> 'suggested')
      order by l.posted_at desc limit 300) l), '[]'))
  into answer from public.workspaces w where w.id = s.workspace_id;
  return answer;
end $$;

create function private.save_listing(workspace uuid, listing uuid, score integer, by_search boolean, person uuid default null) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  l private.listings;
  made uuid;
begin
  select * into l from private.listings x where x.id = listing and x.closed_at is null;
  if l.id is null then return null; end if;
  made := private.arrive(workspace, 'jobBoard', private.listing_lead(l), jsonb_build_object('arrived', by_search, 'via', private.board_title(l.board), 'ai', l.board = 'jobicy', 'assign', person));
  update public.leads x set score = save_listing.score, band = case when save_listing.score >= 80 then 'hot' when save_listing.score >= 60 then 'warm' when save_listing.score >= 40 then 'mild' else 'cold' end where x.id = made;
  return made;
end $$;

create function private.board_leads_today(workspace uuid, moment timestamptz) returns bigint language sql stable security definer set search_path = ''
as $$ select count(*) from public.suggestions g join public.workspaces w on w.id = g.workspace_id where g.workspace_id = workspace and g.state = 'added' and (g.at at time zone w.time_zone)::date = (moment at time zone w.time_zone)::date $$;

create function public.search_done(search uuid, "to" timestamptz, scores jsonb, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  s public.job_searches;
  zone text;
  item record;
  why text;
  made uuid;
  added integer := 0;
  suggested integer := 0;
  room bigint;
begin
  select * into s from public.job_searches x where x.id = search and x.deleted_at is null for update;
  if s.id is null then return; end if;
  select w.time_zone into zone from public.workspaces w where w.id = s.workspace_id;
  -- One at a time in a workspace, so that the daily limit holds.
  perform pg_advisory_xact_lock(hashtext('boards'), hashtext(s.workspace_id::text));
  room := private.mail_limit('board_leads_day') - private.board_leads_today(s.workspace_id, moment);
  for item in select l.*, (x ->> 'score')::integer points from jsonb_array_elements(scores) x join private.listings l on l.id = (x ->> 'listing')::uuid where l.closed_at is null order by (x ->> 'score')::integer desc, l.posted_at desc loop
    update public.suggestions g set searches = g.searches || s.id where g.workspace_id = s.workspace_id and g.listing_id = item.id and not s.id = any (g.searches);
    if exists (select 1 from public.suggestions g where g.workspace_id = s.workspace_id and g.listing_id = item.id and (g.state <> 'suggested' or not s.add_strong or item.points < s.line)) then continue; end if;
    made := null;
    why := case when exists (select 1 from public.leads d where d.workspace_id = s.workspace_id and d.deleted_at is null and d.link is not null and private.plain_link(d.link) = private.plain_link(item.url)) then 'known'
      when not s.add_strong then 'only' when item.points < s.line then 'line' when room <= 0 then 'limit' end;
    if why = 'known' then continue; end if;
    if why is null then
      made := private.save_listing(s.workspace_id, item.id, item.points, true);
      room := room - 1; added := added + 1;
      if item.points >= 80 then perform private.tell(s.workspace_id, 'lead', 'board:' || item.title, made, null); end if;
    else suggested := suggested + 1; end if;
    insert into public.suggestions as g (workspace_id, listing_id, searches, state, why, score, lead_id, at) values (s.workspace_id, item.id, array[s.id], case when made is null then 'suggested' else 'added' end, why, item.points, made, moment)
      on conflict (workspace_id, listing_id) do update set state = excluded.state, why = excluded.why, score = excluded.score, lead_id = excluded.lead_id, at = excluded.at;
  end loop;
  update public.job_searches x set seen_to = "to", last_at = moment, claimed_at = null, last_added = added, last_suggested = suggested, next_at = private.next_search(x.every, x.at_time, x.weekday, zone, moment) where x.id = s.id;
end $$;

-- What the app asks ----------------------------------------------------------------------

create function private.search_json(s public.job_searches) returns jsonb language sql stable set search_path = ''
as $$ select to_jsonb(s) - array['workspace_id', 'created_by', 'seen_to', 'claimed_at', 'deleted_at'] || jsonb_build_object('at_time', to_char(s.at_time, 'HH24:MI')) $$;

create function private.listing_json(l private.listings) returns jsonb language sql stable set search_path = ''
as $$ select to_jsonb(l) - array['key', 'words', 'stored_at', 'closed_at', 'expires_at'] $$;

create function public.job_boards(workspace uuid) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare mine text[];
begin
  if not private.can_read(workspace) then raise exception 'not_allowed' using errcode = '42501'; end if;
  select c.boards into mine from public.board_choices c where c.workspace_id = workspace;
  return jsonb_build_object(
    'boards', (select coalesce(jsonb_agg(jsonb_build_object('name', b.name, 'on', b.name = any (coalesce(mine, '{}')), 'read_at', b.read_at) order by b.name), '[]') from private.boards b where b.named),
    'searches', (select coalesce(jsonb_agg(private.search_json(s) order by s.created_at), '[]') from public.job_searches s where s.workspace_id = workspace and s.deleted_at is null),
    'added_today', private.board_leads_today(workspace, now()),
    'suggestions', (select coalesce(jsonb_agg(x.j), '[]') from (select private.listing_json(l) || jsonb_build_object('score', g.score, 'why', g.why, 'searches', g.searches) j
      from public.suggestions g join private.listings l on l.id = g.listing_id where g.workspace_id = workspace and g.state = 'suggested' and l.closed_at is null and l.board = any (coalesce(mine, '{}'))
        and exists (select 1 from public.job_searches s where s.id = any (g.searches) and s.deleted_at is null)
      order by g.score desc, l.posted_at desc limit 200) x));
end $$;

create function private.need_boards(workspace uuid) returns void language plpgsql security definer set search_path = ''
as $$ begin
  if not private.can_manage(workspace) then raise exception 'not_allowed' using errcode = '42501'; end if;
end $$;

create function public.change_board(workspace uuid, board text, turned_on boolean) returns void language plpgsql security definer set search_path = ''
as $$
begin
  perform private.need_boards(workspace);
  if not exists (select 1 from private.boards b where b.name = board and b.named) then raise exception 'no_board' using errcode = 'check_violation'; end if;
  insert into public.board_choices as c (workspace_id, boards) values (workspace, case when turned_on then array[board] else '{}'::text[] end)
    on conflict (workspace_id) do update set boards = array_remove(c.boards, board) || case when turned_on then array[board] else '{}'::text[] end;
  -- A search looks again at what it could not see before.
  if turned_on then update public.job_searches s set seen_to = now() - interval '7 days', next_at = now() where s.workspace_id = workspace and board = any (s.boards) and s.every = 'hour'; end if;
end $$;

create function private.words_of(list jsonb) returns text[] language sql immutable set search_path = ''
as $$ select coalesce(array_agg(w order by n), '{}') from (select left(btrim(regexp_replace(v, '\s+', ' ', 'g')), 40) w, min(o) n from jsonb_array_elements_text(coalesce(list, '[]')) with ordinality x (v, o) where btrim(v) <> '' group by 1 order by 2 limit 30) y $$;

create function public.change_search(workspace uuid, action text, search uuid default null, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  s public.job_searches;
  zone text := (select w.time_zone from public.workspaces w where w.id = workspace);
begin
  perform private.need_boards(workspace);
  if action = 'new' then
    if (select count(*) from public.job_searches x where x.workspace_id = workspace and x.deleted_at is null) >= private.mail_limit('searches') then return '{"refused":"limit"}'; end if;
    s.id := gen_random_uuid(); s.workspace_id := workspace; s.created_by := auth.uid(); s.created_at := now(); s.paused := false; s.last_added := 0; s.last_suggested := 0;
  else
    select * into s from public.job_searches x where x.id = search and x.workspace_id = workspace and (x.deleted_at is null or action = 'back') for update;
    if s.id is null then return '{"refused":"gone"}'; end if;
  end if;
  if action in ('new', 'save') then
    s.name := btrim(data ->> 'name'); s.boards := private.words_of(data -> 'boards'); s.look_for := private.words_of(data -> 'look_for'); s.leave_out := private.words_of(data -> 'leave_out');
    s.contract_only := (data ->> 'contract_only')::boolean; s.every := data ->> 'every'; s.at_time := (data ->> 'at_time')::time; s.weekday := (data ->> 'weekday')::smallint;
    s.add_strong := (data ->> 'add_strong')::boolean; s.line := (data ->> 'line')::smallint;
    if cardinality(s.boards) = 0 then return '{"refused":"boards"}'; end if;
    if cardinality(s.look_for) = 0 then return '{"refused":"words"}'; end if;
    s.seen_to := now() - interval '7 days';
    s.next_at := case when s.every = 'hour' or action = 'new' then now() else private.next_search(s.every, s.at_time, s.weekday, zone, now()) end;
    -- Suggestions of a changed search are found again.
    update public.suggestions g set searches = array_remove(g.searches, s.id) where g.workspace_id = workspace and g.state = 'suggested' and s.id = any (g.searches);
    delete from public.suggestions g where g.workspace_id = workspace and g.state = 'suggested' and g.searches = '{}';
  elsif action = 'pause' then s.paused := true;
  elsif action = 'resume' then s.paused := false; s.next_at := now();
  elsif action = 'run' then s.next_at := now(); s.claimed_at := null;
  elsif action = 'delete' then s.deleted_at := now();
  elsif action = 'back' then s.deleted_at := null;
  else raise exception 'bad_action' using errcode = 'check_violation'; end if;
  delete from public.job_searches x where x.id = s.id;
  insert into public.job_searches select s.*;
  if action in ('new', 'run', 'resume', 'save') then perform private.wake_boards(); end if;
  return jsonb_build_object('search', private.search_json(s));
end $$;

-- What a search would find now. The app works out the scores itself.
create function public.preview_search(workspace uuid, data jsonb) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare mine text[];
begin
  if not private.can_read(workspace) then raise exception 'not_allowed' using errcode = '42501'; end if;
  select array_agg(b.name) into mine from private.boards b join public.board_choices c on c.workspace_id = workspace and b.name = any (c.boards) where b.named and b.name = any (private.words_of(data -> 'boards'));
  return (select jsonb_build_object('count', count(*), 'listings', coalesce(jsonb_agg(private.listing_json(x.l) order by x.n) filter (where n <= 100), '[]')) from (
    select l, row_number() over (order by l.posted_at desc) n from private.listings l where l.posted_at > now() - interval '7 days'
      and private.matches(l, coalesce(mine, '{}'), private.words_of(data -> 'look_for'), private.words_of(data -> 'leave_out'), (data ->> 'contract_only')::boolean)) x (l, n));
end $$;

create function public.change_suggestion(workspace uuid, listing uuid, action text) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  g public.suggestions;
  made uuid;
begin
  if not private.can_edit(workspace) then raise exception 'not_allowed' using errcode = '42501'; end if;
  select * into g from public.suggestions x where x.workspace_id = workspace and x.listing_id = listing for update;
  if g.listing_id is null then return '{"refused":"gone"}'; end if;
  if action = 'save' then
    if g.lead_id is not null and g.state in ('added', 'saved') then return jsonb_build_object('lead', g.lead_id); end if;
    made := private.save_listing(workspace, listing, g.score, false, auth.uid());
    if made is null then return '{"refused":"gone"}'; end if;
    update public.suggestions x set state = 'saved', lead_id = made, at = now() where x.workspace_id = workspace and x.listing_id = listing;
    return jsonb_build_object('lead', made);
  elsif action = 'hide' and g.state = 'suggested' then update public.suggestions x set state = 'hidden' where x.workspace_id = workspace and x.listing_id = listing;
  elsif action = 'back' then
    update public.leads d set deleted_at = now() where d.id = g.lead_id and g.state = 'saved' and d.deleted_at is null;
    update public.suggestions x set state = 'suggested', lead_id = null where x.workspace_id = workspace and x.listing_id = listing and x.state in ('hidden', 'saved');
  end if;
  return '{}';
end $$;

create function private.wake_boards(moment timestamptz default now()) returns void language plpgsql security definer set search_path = ''
as $$
declare url text := (select value from private.server_settings where key = 'leads_worker_url');
begin
  if url is null or not exists (select 1 from private.boards b where b.tried_at is null or b.tried_at < private.board_slot(b.minute, moment))
    and not exists (select 1 from public.job_searches s where s.next_at <= moment and s.deleted_at is null and not s.paused and (s.claimed_at is null or s.claimed_at < moment - interval '2 minutes')) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url || '/boards', jsonb_build_object('content-type', 'application/json', 'x-worker-secret', (select value from private.server_settings where key = 'mail_worker_secret')), '{}'::jsonb;
end $$;
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    execute $q$select cron.schedule('boards', '* * * * *', 'select private.wake_boards()')$q$;
  end if;
end $$;

revoke execute on function public.board_work(text[], timestamptz), public.board_take(text, jsonb, text[], text, timestamptz), public.search_work(timestamptz), public.search_done(uuid, timestamptz, jsonb, timestamptz) from public, anon, authenticated;
grant execute on function public.board_work(text[], timestamptz), public.board_take(text, jsonb, text[], text, timestamptz), public.search_work(timestamptz), public.search_done(uuid, timestamptz, jsonb, timestamptz) to service_role;
revoke execute on function public.job_boards(uuid), public.change_board(uuid, text, boolean), public.change_search(uuid, text, uuid, jsonb), public.preview_search(uuid, jsonb), public.change_suggestion(uuid, uuid, text) from public, anon;
grant execute on function public.job_boards(uuid), public.change_board(uuid, text, boolean), public.change_search(uuid, text, uuid, jsonb), public.preview_search(uuid, jsonb), public.change_suggestion(uuid, uuid, text) to authenticated, service_role;
