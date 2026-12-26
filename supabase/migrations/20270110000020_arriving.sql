-- Leads that arrive by themselves: the form on a website, a webhook, an email address and a
-- spreadsheet. Sections 4.2, 4.6 to 4.8 of docs/prd/02_leads_inbox_scoring.md; what differs is in
-- docs/DECISIONS.md from 208. The Edge Function "leads" receives; the rules are here.

create or replace function pg_temp.patch(fn regprocedure, was text, becomes text) returns void language plpgsql as $$
declare body text := pg_get_functiondef(fn);
begin
  if position(was in body) = 0 then raise exception 'patch does not fit %: %', fn, was; end if;
  execute replace(body, was, becomes);
end $$;

alter table public.notices drop constraint notices_kind_check, add constraint notices_kind_check check (kind in ('words', 'replied', 'approval', 'bounced', 'automation', 'booked', 'document', 'paid', 'plan', 'team', 'support', 'lead'));

-- What a lead knows about its way -----------------------------------------------------

alter table public.leads
  -- Nobody added it by hand.
  add column arrived boolean not null default false,
  -- A person we do not know sent it. Nothing it says is confirmed.
  add column from_stranger boolean not null default false,
  -- The person wrote to the user first.
  add column enquiry boolean not null default false,
  -- How sure the email address is: typed into a public form, read from a text, or the proven sender.
  add column address_state text check (address_state in ('typed', 'read', 'sender')),
  -- The form, the endpoint or the file.
  add column via text not null default '' check (char_length(via) <= 120),
  add column looks_like uuid,
  add column import_id uuid,
  add column import_row integer;
create unique index leads_import on public.leads (import_id, import_row);
grant update (looks_like, address_state) on public.leads to authenticated;

-- A person may say "this address is right" and "this is not the same lead", nothing else.
create function private.guard_arrival() returns trigger language plpgsql set search_path = ''
as $$
begin
  if auth.uid() is not null and (new.address_state is distinct from old.address_state and new.address_state is not null
    or new.looks_like is distinct from old.looks_like and new.looks_like is not null) then
    raise exception 'server_only' using errcode = 'check_violation';
  end if;
  if new.client_email is distinct from old.client_email and auth.uid() is not null then new.address_state := null; end if;
  return new;
end $$;
create trigger arrival before update on public.leads for each row execute function private.guard_arrival();

-- Leads that wait for the simple rules and the score.
create table private.unread (
  lead_id uuid primary key references public.leads on delete cascade,
  workspace_id uuid not null references public.workspaces on delete cascade,
  tries smallint not null default 0,
  claimed_at timestamptz
);

-- Who gets the leads that arrive: nobody, one person, or each in turn (Team).
create table public.handout (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  mode text not null default 'nobody' check (mode in ('nobody', 'one', 'turns')),
  people uuid[] not null default '{}' check (cardinality(people) <= 50),
  last uuid
);

-- Ways -----------------------------------------------------------------------------

create table public.lead_forms (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  key text not null unique default left(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), 20),
  name text not null check (char_length(btrim(name)) between 1 and 60),
  state text not null default 'draft' check (state in ('draft', 'live', 'paused')),
  draft jsonb not null,
  live jsonb,
  version integer not null default 0,
  tags text[] not null default '{}' check (cardinality(tags) <= 20),
  -- Who is told about an entry, and whether by email too.
  tell uuid[] not null default '{}' check (cardinality(tell) <= 50),
  by_email boolean not null default false,
  last_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  deleted_at timestamptz
);
create index lead_forms_workspace on public.lead_forms (workspace_id);

-- What the visitor was shown and agreed to, and what the limits count.
create table private.form_entries (
  id bigint generated always as identity primary key,
  form_id uuid not null references public.lead_forms on delete cascade,
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid references public.leads on delete set null,
  at timestamptz not null default now(),
  version integer not null,
  shown jsonb not null,
  person text not null check (person in ('passed', 'failed', 'none')),
  -- Scrambled, and emptied after a day.
  network text,
  address_mark text,
  words_mark text
);
create index form_entries_form on private.form_entries (form_id, at desc);
create index form_entries_network on private.form_entries (network, at desc);
create index form_entries_address on private.form_entries (address_mark, at desc);

create table public.lead_hooks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  label text not null check (char_length(btrim(label)) between 1 and 40),
  is_on boolean not null default true,
  signed boolean not null default true,
  last_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null
);
create index lead_hooks_workspace on public.lead_hooks (workspace_id);
create table private.hook_keys (
  hook_id uuid primary key references public.lead_hooks on delete cascade,
  token_hash text not null,
  -- The signing secret is worked out from this and the server's own key, so it is stored nowhere.
  serial uuid not null default gen_random_uuid()
);
insert into private.server_settings values ('hook_key', encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex')) on conflict do nothing;
create table private.hook_requests (
  id bigint generated always as identity primary key,
  hook_id uuid not null references public.lead_hooks on delete cascade,
  at timestamptz not null default now(),
  result text not null,
  key text,
  signature text,
  signed boolean not null,
  lead_id uuid
);
create index hook_requests_hook on private.hook_requests (hook_id, at desc);
create index hook_requests_key on private.hook_requests (hook_id, key);

create table public.mail_intake (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  key text not null unique default left(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), 16),
  -- Every email becomes a lead, not only those of known senders.
  open boolean not null default false,
  senders text[] not null default '{}' check (cardinality(senders) <= 50)
);
create table public.intake_mails (
  id bigint generated always as identity primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  mail_id text not null,
  at timestamptz not null default now(),
  sender text not null,
  subject text not null,
  result text not null check (result in ('added', 'held', 'automatic', 'empty', 'spam', 'full', 'deleted')),
  lead_id uuid,
  unique (workspace_id, mail_id)
);
create index intake_mails_time on public.intake_mails (workspace_id, at desc);

create table public.held_items (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in ('email', 'form')),
  reason text not null check (reason in ('sender', 'marketplace', 'gmail', 'spam', 'busy')),
  sender text not null,
  title text not null,
  words text not null,
  via text not null default '',
  -- What the lead will be made of.
  fields jsonb not null,
  opts jsonb not null default '{}',
  mail_id text,
  entry_id bigint,
  created_at timestamptz not null default now(),
  deleted_at timestamptz
);
create index held_items_workspace on public.held_items (workspace_id, created_at desc);

create table public.imports (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  file_name text not null check (char_length(file_name) between 1 and 200),
  account_id uuid references public.accounts on delete set null,
  person text not null default '',
  at timestamptz not null default now(),
  total integer not null check (total between 1 and 2000),
  added integer not null default 0,
  skipped integer not null default 0,
  last_row integer not null default 0,
  tag text not null check (char_length(tag) between 1 and 40),
  stage text not null check (stage in ('fresh', 'contacted')),
  -- "I have the right to contact the people in this file", as it was shown.
  declaration text not null check (char_length(declaration) between 20 and 500),
  undone_at timestamptz,
  removed integer,
  kept integer
);
create index imports_workspace on public.imports (workspace_id, at desc);
alter table public.leads add foreign key (import_id) references public.imports on delete set null (import_id);

do $$
declare t text;
begin
  foreach t in array array['handout', 'lead_forms', 'lead_hooks', 'mail_intake', 'intake_mails', 'held_items', 'imports'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['unread', 'form_entries', 'hook_keys', 'hook_requests'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;

insert into private.mail_limits (key, value) values
  ('form_tries', 3), ('form_tries_day', 10), ('form_day', 500), ('form_busy', 20), ('form_addresses', 5), ('hook_minute', 60), ('hook_day', 2000),
  ('hook_open_hour', 60), ('intake_day', 300), ('held', 100), ('held_sender', 5), ('held_domain', 20);

-- Every way ends here --------------------------------------------------------------

-- What stays of "https://www.x.com/a/?utm_source=b#c" when two links are compared.
create function private.plain_link(link text) returns text language sql immutable set search_path = ''
as $$
  select rtrim(regexp_replace(regexp_replace(regexp_replace(regexp_replace(lower(split_part(link, '#', 1)), '^https?://(www\.)?', ''),
    '([?&])((utm_[a-z]+|fbclid|gclid|ref|source)=[^&]*&?)+', '\1', 'g'), '[?&]+$', ''), '\?$', ''), '/')
$$;

-- The next person in line, or null.
create function private.next_person(workspace uuid) returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  h public.handout;
  here uuid[];
  n uuid;
begin
  if public.current_plan(workspace) is distinct from 'team' then return null; end if;
  select * into h from public.handout x where x.workspace_id = workspace for update;
  if h.mode is null or h.mode = 'nobody' then return null; end if;
  select array_agg(p order by o) into here from unnest(h.people) with ordinality u (p, o)
    where exists (select 1 from public.memberships m where m.workspace_id = workspace and m.account_id = p and m.state = 'active' and m.role <> 'viewer');
  if here is null then return null; end if;
  n := here[case when h.mode = 'one' then 1 else coalesce(array_position(here, h.last), 0) % cardinality(here) + 1 end];
  update public.handout set last = n where workspace_id = workspace;
  return n;
end $$;

-- [fields] are the columns of the lead; [opts] say how it came: arrived, stranger, enquiry, address,
-- via, import, row. Text in it is only stored.
create function private.arrive(workspace uuid, way text, fields jsonb, opts jsonb default '{}') returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  made uuid := gen_random_uuid();
  f jsonb := jsonb_strip_nulls(fields);
  mailbox text := lower(nullif(btrim(f ->> 'client_email'), ''));
  client uuid;
  known text[];
begin
  if mailbox is not null and not private.is_email(mailbox) then mailbox := null; end if;
  if mailbox is not null then
    select c.id into client from public.contacts p join public.clients c on c.id = p.client_id
      where p.workspace_id = workspace and lower(p.email) = mailbox and p.deleted_at is null and c.deleted_at is null limit 1;
  end if;
  select array_agg(k) into known from jsonb_object_keys(f) k where k in ('client_email', 'client_phone', 'client_country', 'skills', 'deadline', 'relationship', 'posted_at')
    or k = 'value_minor';
  insert into public.leads (id, workspace_id, title, description, captured_text, source, link, client_name, client_company, client_country, client_email, client_phone,
    value_minor, value_currency, budget_max_minor, budget_kind, deadline, skills, tags, relationship, posted_at, client_id, assigned_to, stage,
    arrived, from_stranger, enquiry, address_state, via, import_id, import_row, field_sources, ai_reading_allowed, marketplace, marketplace_from)
  values (made, workspace, coalesce(nullif(left(btrim(regexp_replace(coalesce(f ->> 'title', ''), '\s+', ' ', 'g')), 200), ''), 'New lead'),
    left(coalesce(f ->> 'description', ''), 20000), left(coalesce(f ->> 'captured', ''), 20000), way, left(f ->> 'link', 2000),
    nullif(left(btrim(f ->> 'client_name'), 120), ''), nullif(left(btrim(f ->> 'client_company'), 120), ''), f ->> 'client_country', left(mailbox, 254), nullif(left(btrim(f ->> 'client_phone'), 40), ''),
    (f ->> 'value_minor')::bigint, f ->> 'value_currency', (f ->> 'budget_max_minor')::bigint, f ->> 'budget_kind', (f ->> 'deadline')::date,
    coalesce((select array_agg(left(x, 50)) from (select x from jsonb_array_elements_text(f -> 'skills') x limit 30) y), '{}'),
    coalesce((select array_agg(distinct left(btrim(x), 30)) from (select x from jsonb_array_elements_text(f -> 'tags') x where btrim(x) <> '' limit 20) y), '{}'),
    f ->> 'relationship', (f ->> 'posted_at')::timestamptz, client,
    coalesce((opts ->> 'assign')::uuid, case when (opts ->> 'arrived')::boolean then private.next_person(workspace) end), coalesce(opts ->> 'stage', 'fresh'),
    coalesce((opts ->> 'arrived')::boolean, false), coalesce((opts ->> 'stranger')::boolean, false), coalesce((opts ->> 'enquiry')::boolean, false),
    case when mailbox is not null then opts ->> 'address' end, left(coalesce(opts ->> 'via', ''), 120), (opts ->> 'import')::uuid, (opts ->> 'row')::integer,
    coalesce((select jsonb_object_agg(case k when 'value_minor' then 'value' else k end, 'route') from unnest(known) k), '{}'),
    coalesce((opts ->> 'ai')::boolean, true), f ->> 'marketplace', case when f ? 'marketplace' then coalesce(f ->> 'marketplace_from', 'link') end);
  insert into private.unread (lead_id, workspace_id) values (made, workspace);
  return made;
end $$;

-- An address that nobody proved gets nothing by itself: the sequence waits for a yes.
create function private.may_write_alone(lead uuid, address text) returns boolean language sql stable security definer set search_path = ''
as $$
  select not exists (select 1 from public.leads l where l.id = lead and l.address_state in ('typed', 'read')
    and not exists (select 1 from private.addresses a where a.workspace_id = l.workspace_id and a.email = lower(address) and a.wrote_at is not null))
    and not exists (select 1 from public.leads l where l.id = lead and l.source in ('import', 'webhook', 'api', 'jobBoard') and l.client_id is null
      and not exists (select 1 from private.addresses a where a.workspace_id = l.workspace_id and a.email = lower(address) and a.wrote_at is not null))
$$;
select pg_temp.patch('private.run_automations(timestamptz)'::regprocedure, $q$if rules.level = 'autopilot' and coalesce($q$, $q$if rules.level = 'autopilot' and private.may_write_alone(l.id, address) and coalesce($q$);

-- The reader ------------------------------------------------------------------------

create function private.own_rate(workspace uuid, kind text, currency text) returns bigint language sql stable security definer set search_path = ''
as $$
  select (f.fields ->> 'minor')::bigint from public.profile_facts f where f.workspace_id = workspace and f.kind = own_rate.kind and f.deleted_at is null and f.state = 'confirmed'
    and f.fields ->> 'currency' = own_rate.currency order by f.created_at limit 1
$$;

create function public.intake_work(most integer default 50, moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare answer jsonb;
begin
  with taken as (
    update private.unread u set claimed_at = moment, tries = u.tries + 1
    where u.lead_id in (select x.lead_id from private.unread x where x.tries < 5 and (x.claimed_at is null or x.claimed_at < moment - interval '2 minutes')
      order by x.claimed_at nulls first limit least(most, 200) for update skip locked) returning u.lead_id)
  select jsonb_agg(jsonb_build_object('lead', to_jsonb(l), 'currency', w.currency, 'today', (moment at time zone w.time_zone)::date,
    'minimum_fixed', private.own_rate(w.id, 'minimumProject', w.currency), 'minimum_hourly', private.own_rate(w.id, 'hourlyRate', w.currency), 'month_first', w.date_style in ('monthNameDay', 'monthDaySlash'),
    'rules', (select r.rules from public.scoring_rules r where r.workspace_id = w.id order by r.version desc limit 1),
    'skills', (select coalesce(jsonb_agg(f.fields ->> 'name'), '[]') from public.profile_facts f where f.workspace_id = w.id and f.kind = 'skill' and f.state = 'confirmed' and f.deleted_at is null)))
  into answer from taken t join public.leads l on l.id = t.lead_id join public.workspaces w on w.id = l.workspace_id;
  return coalesce(answer, '[]');
end $$;

-- What the simple rules found, for the fields that are still empty, and the score.
create function public.intake_done(lead uuid, facts jsonb, score integer) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  l public.leads;
  twin uuid;
begin
  delete from private.unread u where u.lead_id = lead;
  select * into l from public.leads x where x.id = lead and x.deleted_at is null for update;
  if l.id is null then return; end if;
  select o.id into twin from public.leads o where o.workspace_id = l.workspace_id and o.id <> l.id and o.deleted_at is null and o.created_at <= l.created_at
    and (l.link is not null and o.link is not null and private.plain_link(o.link) = private.plain_link(l.link)
      or l.client_email is not null and lower(o.client_email) = lower(l.client_email)
        and regexp_replace(lower(o.title), '[^[:alnum:]]+', '', 'g') = regexp_replace(lower(l.title), '[^[:alnum:]]+', '', 'g'))
    order by o.created_at desc limit 1;
  update public.leads x set
    value_minor = case when x.value_minor is null then (intake_done.facts ->> 'value_minor')::bigint else x.value_minor end,
    value_currency = case when x.value_minor is null then intake_done.facts ->> 'value_currency' else x.value_currency end,
    budget_max_minor = case when x.value_minor is null then (intake_done.facts ->> 'budget_max_minor')::bigint else x.budget_max_minor end,
    budget_kind = case when x.value_minor is null then intake_done.facts ->> 'budget_kind' else x.budget_kind end,
    skills = case when x.skills = '{}' and intake_done.facts ? 'skills' then array(select jsonb_array_elements_text(intake_done.facts -> 'skills')) else x.skills end,
    client_country = coalesce(x.client_country, intake_done.facts ->> 'client_country'),
    client_phone = coalesce(x.client_phone, intake_done.facts ->> 'client_phone'),
    relationship = coalesce(x.relationship, intake_done.facts ->> 'relationship'),
    deadline = coalesce(x.deadline, (intake_done.facts ->> 'deadline')::date),
    client_signals = case when x.client_signals = '{}' then coalesce(intake_done.facts -> 'client_signals', '{}') else x.client_signals end,
    timeline_stated = x.timeline_stated or coalesce((intake_done.facts ->> 'timeline_stated')::boolean, false),
    flags = case when x.flags = '{}' then coalesce(intake_done.facts -> 'flags', '{}') else x.flags end,
    field_sources = coalesce(intake_done.facts -> 'field_sources', '{}') || x.field_sources,
    doubts = case when intake_done.facts ? 'doubts' then array(select jsonb_array_elements_text(intake_done.facts -> 'doubts')) else x.doubts end,
    needs_details = coalesce((intake_done.facts ->> 'needs_details')::boolean, false),
    looks_like = twin where x.id = l.id;
  update public.leads x set score = intake_done.score, band = case when intake_done.score >= 80 then 'hot' when intake_done.score >= 60 then 'warm' when intake_done.score >= 40 then 'mild' else 'cold' end where x.id = l.id and x.stage not in ('won', 'lost', 'dismissed');
end $$;

-- Held items -----------------------------------------------------------------------

create function private.hold(workspace uuid, item jsonb) returns boolean language plpgsql security definer set search_path = ''
as $$
declare
  who text := lower(item ->> 'sender');
  domain text := split_part(who, '@', 2);
  weak boolean := item ->> 'reason' in ('spam', 'busy');
begin
  perform pg_advisory_xact_lock(hashtextextended('held:' || workspace, 0));
  delete from public.held_items h where h.workspace_id = workspace and (h.created_at < now() - interval '14 days' or h.deleted_at < now() - interval '1 hour');
  if (select count(*) from public.held_items h where h.workspace_id = workspace and lower(h.sender) = who) >= private.mail_limit('held_sender') then return false; end if;
  if domain not in ('gmail.com', 'googlemail.com', 'outlook.com', 'hotmail.com', 'live.com', 'yahoo.com', 'icloud.com', 'me.com', 'aol.com', 'gmx.de', 'gmx.net', 'web.de', 'proton.me', 'protonmail.com', 'mail.ru', 'yandex.ru', 'qq.com', '163.com')
    and (select count(*) from public.held_items h where h.workspace_id = workspace and split_part(lower(h.sender), '@', 2) = domain) >= private.mail_limit('held_domain') then return false; end if;
  if (select count(*) from public.held_items h where h.workspace_id = workspace) >= private.mail_limit('held') then
    if weak then return false; end if;
    delete from public.held_items h where h.id = (select x.id from public.held_items x where x.workspace_id = workspace and x.reason in ('spam', 'busy') order by x.created_at limit 1);
    if not found then return false; end if;
  end if;
  insert into public.held_items (workspace_id, kind, reason, sender, title, words, via, fields, opts, mail_id, entry_id)
  values (workspace, item ->> 'kind', item ->> 'reason', left(who, 254), left(coalesce(nullif(item ->> 'title', ''), who), 200), left(coalesce(item ->> 'words', ''), 20000), coalesce(item ->> 'via', ''),
    item -> 'fields', coalesce(item -> 'opts', '{}'), item ->> 'mail', (item ->> 'entry')::bigint);
  return true;
end $$;

create function public.take_held(item uuid, action text) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  h public.held_items;
  made uuid;
begin
  select * into h from public.held_items x where x.id = item for update;
  if h.id is null or not private.can_edit(h.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if action = 'delete' then
    update public.held_items set deleted_at = now() where id = item;
    return '{"ok":true}';
  elsif action = 'undo' then
    update public.held_items set deleted_at = null where id = item;
    return '{"ok":true}';
  elsif action not in ('add', 'allow') or h.reason = 'gmail' then return '{"refused":"action"}';
  end if;
  if action = 'allow' then
    perform private.need_manager(h.workspace_id);
    if h.kind <> 'email' or h.reason = 'marketplace' then return '{"refused":"action"}'; end if;
    update public.mail_intake set senders = senders || h.sender where workspace_id = h.workspace_id and not h.sender = any (senders) and cardinality(senders) < 50;
  end if;
  -- A person looked at it, so it counts as added by hand. Its address is as sure as before.
  made := private.arrive(h.workspace_id, h.kind, h.fields, h.opts || jsonb_build_object('arrived', false, 'stranger', false, 'via', h.via));
  update public.intake_mails set result = 'added', lead_id = made where workspace_id = h.workspace_id and mail_id = h.mail_id;
  update private.form_entries set lead_id = made where id = h.entry_id;
  delete from public.held_items where id = item;
  return jsonb_build_object('ok', true, 'lead', made);
end $$;

create function public.clear_held(workspace uuid) returns integer language plpgsql security definer set search_path = ''
as $$
declare n integer;
begin
  perform private.need_manager(workspace);
  update public.held_items set deleted_at = now() where workspace_id = workspace and deleted_at is null;
  get diagnostics n = row_count;
  return n;
end $$;

-- Forms --------------------------------------------------------------------------------

create function private.good_form(form jsonb) returns text language sql immutable set search_path = ''
as $$
  select case
    when jsonb_typeof(form -> 'fields') <> 'array' or pg_column_size(form) > 60000 then 'shape'
    when jsonb_array_length(form -> 'fields') > 15 then 'most_fields'
    when (select count(*) from jsonb_array_elements(form -> 'fields') f where f ->> 'kind' in ('name', 'email')) <> 2
      or (select count(distinct f ->> 'kind') from jsonb_array_elements(form -> 'fields') f where f ->> 'kind' in ('name', 'email')) <> 2 then 'name_and_email'
    when (select count(distinct f ->> 'id') from jsonb_array_elements(form -> 'fields') f) <> jsonb_array_length(form -> 'fields') then 'shape'
    when exists (select 1 from jsonb_array_elements(form -> 'fields') f where coalesce(f ->> 'id', '') !~ '^[a-z0-9]{1,20}$'
      or not coalesce(f ->> 'kind' in ('name', 'email', 'phone', 'company', 'website', 'service', 'budget', 'timeline', 'message', 'text', 'long', 'choice', 'choices', 'number', 'date', 'tick'), false)
      or coalesce(char_length(btrim(f ->> 'label')), 0) not between 1 and 200 or char_length(coalesce(f ->> 'help', '')) > 300) then 'label'
    when exists (select 1 from jsonb_array_elements(form -> 'fields') f where f ->> 'kind' in ('service', 'timeline', 'choice', 'choices', 'budget')
      and (jsonb_typeof(f -> 'options') is distinct from 'array' or jsonb_array_length(f -> 'options') not between 2 and 20
        or exists (select 1 from jsonb_array_elements(f -> 'options') o where case when f ->> 'kind' = 'budget' then
            jsonb_typeof(o) <> 'object' or coalesce(char_length(btrim(o ->> 'label')), 0) not between 1 and 100 or coalesce(o ->> 'from', o ->> 'to') is null or (o ->> 'from')::bigint < 0 or (o ->> 'to')::bigint < coalesce((o ->> 'from')::bigint, 0)
          else jsonb_typeof(o) <> 'string' or char_length(btrim(o #>> '{}')) not between 1 and 100 end))) then 'options'
    when exists (select 1 from jsonb_array_elements(form -> 'fields') f where f ->> 'kind' = 'budget' and coalesce(f ->> 'currency', '') !~ '^[A-Z]{3}$') then 'options'
    when coalesce(char_length(btrim(form ->> 'heading')), 0) not between 1 and 120 or coalesce(char_length(btrim(form ->> 'button')), 0) not between 1 and 40 then 'text'
    when char_length(coalesce(form ->> 'intro', '')) > 1000 or char_length(coalesce(form ->> 'note', '')) > 200 or char_length(coalesce(form ->> 'news', '')) > 200
      or coalesce(char_length(btrim(form ->> 'thanks_title')), 0) not between 1 and 120 or char_length(coalesce(form ->> 'thanks', '')) > 600 then 'text'
    when coalesce(form ->> 'privacy', '') <> '' and form ->> 'privacy' !~* '^https?://[^\s"<>]{3,500}$' then 'link'
    when coalesce(form ->> 'link', '') <> '' and (form ->> 'link' !~* '^https?://[^\s"<>]{3,500}$' or coalesce(char_length(btrim(form ->> 'link_label')), 0) not between 1 and 40) then 'link'
  end
$$;

-- new, save, publish, discard, pause, resume, copy, delete, restore.
create function public.change_form(workspace uuid, action text, form uuid default null, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  f public.lead_forms;
  wrong text;
  title text;
begin
  perform private.need_manager(workspace);
  perform pg_advisory_xact_lock(hashtextextended('forms:' || workspace, 0));
  if action <> 'new' then
    select * into f from public.lead_forms x where x.id = form and x.workspace_id = workspace;
    if f.id is null then return '{"refused":"gone"}'; end if;
  end if;
  if action in ('new', 'copy', 'resume', 'publish', 'restore') and coalesce(public.current_plan(workspace), 'free') = 'free'
    and exists (select 1 from public.lead_forms x where x.workspace_id = workspace and x.deleted_at is null and x.id is distinct from form
      and (action in ('new', 'copy', 'restore') or x.state = 'live')) then return '{"refused":"plan"}'; end if;
  if action = 'copy' and coalesce(public.current_plan(workspace), 'free') = 'free' then return '{"refused":"plan"}'; end if;
  if action in ('new', 'copy') and (select count(*) from public.lead_forms x where x.workspace_id = workspace and x.deleted_at is null) >= 100 then return '{"refused":"most"}'; end if;
  case action
  when 'new' then
    insert into public.lead_forms (workspace_id, name, draft, tell, created_by) values (workspace, data ->> 'name', data -> 'draft', array[private.owner_of(workspace)], auth.uid()) returning * into f;
  when 'copy' then
    insert into public.lead_forms (workspace_id, name, draft, tags, tell, by_email, created_by)
      values (workspace, left(f.name || ' 2', 60), f.draft, f.tags, f.tell, f.by_email, auth.uid()) returning * into f;
  when 'save' then
    if pg_column_size(data -> 'draft') > 60000 then return '{"refused":"shape"}'; end if;
    update public.lead_forms x set name = coalesce(nullif(btrim(data ->> 'name'), ''), x.name), draft = coalesce(data -> 'draft', x.draft), by_email = coalesce((data ->> 'by_email')::boolean, x.by_email),
      tags = case when data ? 'tags' then array(select left(btrim(t), 30) from jsonb_array_elements_text(data -> 'tags') t where btrim(t) <> '' limit 20) else x.tags end,
      tell = case when data ? 'tell' then array(select m.account_id from public.memberships m where m.workspace_id = workspace and m.state = 'active' and m.role <> 'viewer'
        and data -> 'tell' ? m.account_id::text) else x.tell end where x.id = f.id returning * into f;
  when 'publish' then
    wrong := private.good_form(f.draft);
    if wrong is not null then return jsonb_build_object('refused', wrong); end if;
    update public.lead_forms set live = draft, version = version + 1, state = 'live' where id = f.id returning * into f;
  when 'discard' then
    update public.lead_forms set draft = live where id = f.id and live is not null returning * into f;
  when 'pause' then update public.lead_forms set state = 'paused' where id = f.id and state = 'live' returning * into f;
  when 'resume' then update public.lead_forms set state = 'live' where id = f.id and state = 'paused' and live is not null returning * into f;
  when 'delete' then update public.lead_forms set deleted_at = now() where id = f.id returning * into f;
  when 'restore' then update public.lead_forms set deleted_at = null where id = f.id returning * into f;
  else return '{"refused":"action"}';
  end case;
  if action in ('new', 'copy', 'publish', 'pause', 'delete') then
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), case action when 'delete' then 'deleted' when 'new' then 'created' when 'copy' then 'created' else 'changed' end, 'lead_forms', f.id, f.name, '{}');
  end if;
  return jsonb_build_object('ok', true, 'form', to_jsonb(f));
end $$;

-- What the public page shows. Null when there is no such form.
create function public.form_page(form text) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
  f public.lead_forms;
  w public.workspaces;
begin
  select * into f from public.lead_forms x where x.key = lower(form) and x.deleted_at is null and x.live is not null;
  if f.id is null then return null; end if;
  select * into w from public.workspaces x where x.id = f.workspace_id;
  if f.state <> 'live' or private.is_suspended(w.id) or w.deletion_requested_at is not null
    or (select count(*) from private.form_entries e where e.form_id = f.id and e.at > now() - interval '1 day') >= private.mail_limit('form_day') then return '{"state":"closed"}'; end if;
  return jsonb_build_object('state', 'open', 'form', f.live, 'business', w.name, 'ai', w.ai_help, 'accent', w.accent_color,
    'tapish', coalesce(public.current_plan(w.id), 'free') = 'free');
end $$;

-- One entry. The function in front of it knows the network (scrambled) and whether a person check passed.
-- The visitor learns no more than: thank you, too many, or which field is wrong.
create function public.form_entry(form text, entry jsonb, network text, person text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  f public.lead_forms;
  w public.workspaces;
  q jsonb;
  a text;
  wrong jsonb := '{}';
  name text; mailbox text; words text := ''; service text; budget jsonb; money jsonb; told text := '';
  fields jsonb;
  opts jsonb;
  entry_id bigint;
  made uuid;
  hold text;
  mark text; same text;
  thanks constant jsonb := '{"state":"thanks"}';
begin
  -- A field that people do not see, and a form that nobody could fill in so fast.
  if coalesce(entry ->> 'website2', '') <> '' or coalesce((entry ->> 'seconds')::numeric, 0) < 3 then return thanks; end if;
  select * into f from public.lead_forms x where x.key = lower(form) and x.deleted_at is null;
  if f.id is null or public.form_page(form) ->> 'state' is distinct from 'open' then return '{"state":"closed"}'; end if;
  select * into w from public.workspaces x where x.id = f.workspace_id;
  if (select count(*) from private.form_entries e where e.network = form_entry.network and e.at > now() - interval '10 minutes') >= private.mail_limit('form_tries')
    or (select count(*) from private.form_entries e where e.network = form_entry.network and e.at > now() - interval '1 day') >= private.mail_limit('form_tries_day') then return '{"state":"tries"}'; end if;

  for q in select x from jsonb_array_elements(f.live -> 'fields') x loop
    a := btrim(coalesce(case jsonb_typeof(entry -> 'answers' -> (q ->> 'id')) when 'array' then
      (select string_agg(v, ', ') from jsonb_array_elements_text(entry -> 'answers' -> (q ->> 'id')) v) else entry -> 'answers' ->> (q ->> 'id') end, ''));
    if a = '' then
      if coalesce((q ->> 'required')::boolean, false) or q ->> 'kind' in ('name', 'email') then wrong := wrong || jsonb_build_object(q ->> 'id', 'empty'); end if;
      continue;
    end if;
    if char_length(a) > (case when q ->> 'kind' in ('message', 'long') then 5000 when q ->> 'kind' = 'choices' then 2100 when q ->> 'kind' = 'name' then 120 when q ->> 'kind' = 'phone' then 40 else 300 end) then
      wrong := wrong || jsonb_build_object(q ->> 'id', 'long'); continue; end if;
    case q ->> 'kind'
    when 'name' then name := a;
    when 'email' then
      if not private.is_email(a) or char_length(a) > 254 then wrong := wrong || jsonb_build_object(q ->> 'id', 'email'); end if;
      mailbox := lower(a);
    when 'service', 'choice', 'timeline' then
      if not (q -> 'options') ? a then wrong := wrong || jsonb_build_object(q ->> 'id', 'choice'); end if;
      if q ->> 'kind' = 'service' then service := a; end if;
    when 'choices' then
      if exists (select 1 from jsonb_array_elements_text(case jsonb_typeof(entry -> 'answers' -> (q ->> 'id')) when 'array' then entry -> 'answers' -> (q ->> 'id') else '[""]' end) v where not (q -> 'options') ? v) then
        wrong := wrong || jsonb_build_object(q ->> 'id', 'choice'); end if;
    when 'budget' then
      -- The number of the range in the list.
      money := case when a ~ '^\d{1,2}$' then q -> 'options' -> a::integer end;
      if money is null then wrong := wrong || jsonb_build_object(q ->> 'id', 'choice'); continue; end if;
      budget := money || jsonb_build_object('currency', q ->> 'currency');
      a := money ->> 'label';
    when 'number' then if a !~ '^-?\d{1,15}([.,]\d{1,6})?$' then wrong := wrong || jsonb_build_object(q ->> 'id', 'number'); end if;
    when 'date' then if a !~ '^\d{4}-\d{2}-\d{2}$' then wrong := wrong || jsonb_build_object(q ->> 'id', 'date'); end if;
    when 'tick' then a := 'Yes';
    else null;
    end case;
    if q ->> 'kind' = 'message' then words := a; end if;
    if q ->> 'kind' not in ('name', 'email', 'message') then told := told || (q ->> 'label') || E'\n' || a || E'\n\n'; end if;
    fields := coalesce(fields, '{}') || case q ->> 'kind' when 'phone' then jsonb_build_object('client_phone', a) when 'company' then jsonb_build_object('client_company', a) else '{}' end;
  end loop;
  if wrong <> '{}' then return jsonb_build_object('state', 'form', 'wrong', wrong); end if;

  mark := encode(sha256(((select value from private.server_settings where key = 'hook_key') || mailbox)::bytea), 'hex');
  same := encode(sha256(((select value from private.server_settings where key = 'hook_key') || lower(words))::bytea), 'hex');
  perform pg_advisory_xact_lock(hashtextextended('form:' || f.id, 0));
  -- The same press twice.
  if exists (select 1 from private.form_entries e where e.form_id = f.id and e.address_mark = mark and e.words_mark = same and e.at > now() - interval '10 minutes') then return thanks; end if;
  hold := case
    when (select count(*) from private.form_entries e where e.form_id = f.id and e.at > now() - interval '1 hour') >= private.mail_limit('form_busy') then 'busy'
    when (select count(distinct e.address_mark) from private.form_entries e where e.workspace_id = w.id and e.network = form_entry.network and e.at > now() - interval '1 day' and e.address_mark <> mark) >= private.mail_limit('form_addresses') then 'busy'
    when (select count(distinct e.workspace_id) from private.form_entries e where e.address_mark = mark and e.at > now() - interval '1 day' and e.workspace_id <> w.id) >= 2 then 'spam'
    when (select count(*) from regexp_matches(words || ' ' || told, 'https?://|www\.', 'gi')) >= 3 then 'spam'
    when words <> '' and (select count(*) from private.form_entries e where e.form_id = f.id and e.words_mark = same and e.at > now() - interval '1 day') >= 3 then 'spam' end;

  insert into private.form_entries (form_id, workspace_id, version, person, network, address_mark, words_mark, shown) values (f.id, w.id, f.version, form_entry.person, form_entry.network, mark, same,
    jsonb_strip_nulls(jsonb_build_object('business', w.name, 'ai', w.ai_help, 'note', nullif(f.live ->> 'note', ''), 'privacy', nullif(f.live ->> 'privacy', ''), 'news', nullif(f.live ->> 'news', ''),
      'news_ticked', case when coalesce(f.live ->> 'news', '') <> '' then coalesce((entry ->> 'news')::boolean, false) end))) returning id into entry_id;
  fields := coalesce(fields, '{}') || jsonb_build_object('title', case when service is not null then service || ' for ' || name else 'Enquiry from ' || name end,
    'client_name', name, 'client_email', mailbox, 'relationship', 'contactedMe', 'posted_at', now(), 'description', btrim(words || E'\n\n' || told, E'\n '), 'captured', btrim(words || E'\n\n' || told, E'\n '),
    'tags', to_jsonb(f.tags) || case when coalesce(entry -> 'utm' ->> 'campaign', '') <> '' then jsonb_build_array(left(entry -> 'utm' ->> 'campaign', 30)) else '[]' end);
  if budget is not null then
    fields := fields || jsonb_strip_nulls(jsonb_build_object('value_minor', coalesce(budget -> 'from', budget -> 'to'), 'budget_max_minor', case when budget ? 'from' then budget -> 'to' end,
      'value_currency', budget ->> 'currency', 'budget_kind', 'fixed'));
  end if;
  opts := jsonb_build_object('arrived', true, 'stranger', true, 'enquiry', true, 'address', 'typed', 'via', f.name);
  update public.lead_forms set last_at = now() where id = f.id;
  if hold is not null then
    if private.hold(w.id, jsonb_build_object('kind', 'form', 'reason', hold, 'sender', mailbox, 'title', fields ->> 'title', 'words', fields ->> 'description', 'via', f.name, 'fields', fields, 'opts', opts, 'entry', entry_id)) then
      perform private.tell_one(w.id, p, 'lead', 'held:' || (fields ->> 'title')) from unnest(f.tell) p
        where not exists (select 1 from public.notices n where n.workspace_id = w.id and n.account_id = p and n.kind = 'lead' and n.words like 'held:%' and n.created_at > now() - interval '1 day');
    end if;
    return thanks;
  end if;
  made := private.arrive(w.id, 'form', fields, opts);
  update private.form_entries set lead_id = made where id = entry_id;
  perform private.tell_one(w.id, p, 'lead', 'new:' || (fields ->> 'title'), made) from unnest(f.tell) p;
  if f.by_email then
    -- Its words are a stranger's: an address in them is written so that no mail app makes it a link.
    perform private.write_letter(array(select private.email_of(m.account_id) from public.memberships m where m.workspace_id = w.id and m.state = 'active' and m.role <> 'viewer' and m.account_id = any (f.tell)),
      left('New entry in "' || f.name || '"', 150), array['Somebody filled in your form. What they wrote:', name || ', ' || replace(mailbox, '@', ' (at) '),
        left(regexp_replace(replace(replace(fields ->> 'description', '://', ': //'), '@', ' (at) '), '(\w)\.(\w)', '\1 . \2', 'g'), 4000)], 'Open the lead', '/leads/' || made);
  end if;
  return thanks;
end $$;

-- Webhooks -------------------------------------------------------------------------

create function private.hook_secret(serial uuid) returns text language sql stable security definer set search_path = ''
as $$ select 'whsec_' || encode(sha256(((select value from private.server_settings where key = 'hook_key') || serial::text)::bytea), 'hex') $$;

-- new, renew, name, on, off, signed, unsigned, delete.
create function public.change_hook(workspace uuid, action text, hook uuid default null, label text default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  h public.lead_hooks;
  token text := 'tlh_' || left(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), 40);
  made uuid := gen_random_uuid();
begin
  perform private.need_manager(workspace);
  if action not in ('delete', 'off') and coalesce(public.current_plan(workspace), 'free') = 'free' then return '{"refused":"plan"}'; end if;
  if action <> 'new' then
    select * into h from public.lead_hooks x where x.id = hook and x.workspace_id = workspace;
    if h.id is null then return '{"refused":"gone"}'; end if;
  end if;
  case action
  when 'new' then
    perform pg_advisory_xact_lock(hashtextextended('hooks:' || workspace, 0));
    if (select count(*) from public.lead_hooks x where x.workspace_id = workspace) >= 5 then return '{"refused":"most"}'; end if;
    insert into public.lead_hooks (workspace_id, label, created_by) values (workspace, btrim(label), auth.uid()) returning * into h;
    insert into private.hook_keys (hook_id, token_hash, serial) values (h.id, encode(sha256(token::bytea), 'hex'), made);
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'created', 'lead_hooks', h.id, h.label, '{}');
    return jsonb_build_object('ok', true, 'hook', h.id, 'token', token, 'secret', private.hook_secret(made));
  when 'renew' then
    update private.hook_keys set token_hash = encode(sha256(token::bytea), 'hex'), serial = made where hook_id = h.id;
    return jsonb_build_object('ok', true, 'hook', h.id, 'token', token, 'secret', private.hook_secret(made));
  when 'name' then update public.lead_hooks x set label = btrim(change_hook.label) where x.id = h.id;
  when 'on' then update public.lead_hooks set is_on = true where id = h.id;
  when 'off' then update public.lead_hooks set is_on = false where id = h.id;
  when 'signed' then update public.lead_hooks set signed = true where id = h.id;
  when 'unsigned' then update public.lead_hooks set signed = false where id = h.id;
  when 'delete' then
    delete from public.lead_hooks where id = h.id;
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'deleted', 'lead_hooks', h.id, h.label, '{}');
  else return '{"refused":"action"}';
  end case;
  return '{"ok":true}';
end $$;

create function public.hook_log(hook uuid) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare space uuid := (select h.workspace_id from public.lead_hooks h where h.id = hook);
begin
  perform private.need_manager(space);
  return coalesce((select jsonb_agg(jsonb_build_object('at', r.at, 'result', r.result, 'signed', r.signed, 'key', left(r.key, 8), 'lead', r.lead_id) order by r.id desc)
    from (select * from private.hook_requests x where x.hook_id = hook order by x.id desc limit 50) r), '[]');
end $$;

-- What the function needs to check a signature. Null: no such endpoint or a wrong token.
create function public.hook_open(hook uuid, token text) returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('signed', h.signed, 'secret', private.hook_secret(k.serial), 'state', case when not h.is_on then 'endpoint_off'
    when private.is_suspended(h.workspace_id) then 'endpoint_off' when coalesce(public.current_plan(h.workspace_id), 'free') = 'free' then 'plan_required' else 'open' end)
  from public.lead_hooks h join private.hook_keys k on k.hook_id = h.id where h.id = hook and k.token_hash = encode(sha256(token::bytea), 'hex')
$$;

create function public.hook_note(hook uuid, result text, signed boolean) returns void language sql security definer set search_path = ''
as $$ insert into private.hook_requests (hook_id, result, signed) select h.id, left(result, 40), signed from public.lead_hooks h where h.id = hook $$;

-- A request that passed the checks of the function. [fields] null is a test.
create function public.hook_take(hook uuid, key text, signature text, fields jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  h public.lead_hooks;
  before uuid;
  made uuid;
begin
  select * into h from public.lead_hooks x where x.id = hook for update;
  if h.id is null then return '{"error":"not_found"}'; end if;
  if signature is null and h.signed then return '{"error":"unauthorized"}'; end if;
  if signature is null and (select count(*) from private.hook_requests r where r.hook_id = hook and r.at > now() - interval '1 hour') >= private.mail_limit('hook_open_hour') then return '{"error":"rate_limited","after":600}'; end if;
  if (select count(*) from private.hook_requests r where r.hook_id = hook and r.at > now() - interval '1 minute') >= private.mail_limit('hook_minute') then return '{"error":"rate_limited","after":60}'; end if;
  if (select count(*) from private.hook_requests r where r.hook_id = hook and r.at > now() - interval '1 day') >= private.mail_limit('hook_day') then return '{"error":"rate_limited","after":3600}'; end if;
  if signature is not null and exists (select 1 from private.hook_requests r where r.hook_id = hook and r.signature = hook_take.signature and r.at > now() - interval '10 minutes') then
    insert into private.hook_requests (hook_id, result, key, signed) values (hook, 'signature_reused', key, true);
    return '{"error":"signature_reused"}';
  end if;
  update public.lead_hooks set last_at = now() where id = hook;
  if fields is null then
    insert into private.hook_requests (hook_id, result, signature, signed) values (hook, 'test_ok', signature, signature is not null);
    return '{"status":"test_ok"}';
  end if;
  select r.lead_id into before from private.hook_requests r where r.hook_id = hook and r.key = hook_take.key and r.result = 'created' and r.at > now() - interval '30 days' limit 1;
  if before is not null then
    insert into private.hook_requests (hook_id, result, key, signature, signed, lead_id) values (hook, 'duplicate_request', null, signature, signature is not null, before);
    return jsonb_build_object('status', 'duplicate_request', 'lead_id', before);
  end if;
  made := private.arrive(h.workspace_id, 'webhook', fields, jsonb_build_object('arrived', true, 'stranger', signature is null, 'address', case when signature is null then 'typed' end, 'via', h.label));
  insert into private.hook_requests (hook_id, result, key, signature, signed, lead_id) values (hook, 'created', key, signature, signature is not null, made);
  perform private.tell(h.workspace_id, 'lead', 'new:' || (select l.title from public.leads l where l.id = made), made, null);
  return jsonb_build_object('status', 'created', 'lead_id', made);
end $$;

-- Email ------------------------------------------------------------------------------

create function public.change_intake(workspace uuid, action text, value text default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  m public.mail_intake;
  address text := lower(btrim(value));
begin
  if not private.can_read(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  insert into public.mail_intake (workspace_id) values (workspace) on conflict do nothing;
  if action <> 'look' then perform private.need_manager(workspace); end if;
  case action
  when 'look' then null;
  when 'renew' then update public.mail_intake set key = default where workspace_id = workspace;
  when 'open' then update public.mail_intake set open = true where workspace_id = workspace;
  when 'close' then update public.mail_intake set open = false where workspace_id = workspace;
  when 'allow' then
    if not private.is_email(address) then return '{"refused":"email"}'; end if;
    if (select cardinality(senders) from public.mail_intake where workspace_id = workspace) >= 50 then return '{"refused":"most"}'; end if;
    update public.mail_intake set senders = senders || address where workspace_id = workspace and not address = any (senders);
    if not found then return '{"refused":"again"}'; end if;
  when 'forget' then update public.mail_intake set senders = array_remove(senders, address) where workspace_id = workspace;
  else return '{"refused":"action"}';
  end case;
  select * into m from public.mail_intake where workspace_id = workspace;
  return jsonb_build_object('ok', true, 'address', case when (select s.value from private.server_settings s where s.key = 'intake_domain') is not null
    then 'leads-' || m.key || '@' || (select s.value from private.server_settings s where s.key = 'intake_domain') end, 'open', m.open, 'senders', to_jsonb(m.senders));
end $$;

-- [mail]: id, sender, name, subject, text, automatic, spam, proven (the sender's own domain vouches for it),
-- marketplace (its name, of the sender's domain), first (the first sender, when it was forwarded by hand).
-- Null when the address belongs to nobody.
create function public.intake_mail(address_key text, mail jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  m public.mail_intake;
  who text := lower(btrim(mail ->> 'sender'));
  subject text := left(btrim(regexp_replace(coalesce(mail ->> 'subject', ''), '^\s*((fwd?|re|wg|tr)\s*:\s*)+', '', 'i')), 200);
  words text := left(coalesce(mail ->> 'text', ''), 20000);
  proven boolean := coalesce((mail ->> 'proven')::boolean, false);
  member uuid;
  by_hand boolean;
  first text := lower(nullif(btrim(mail -> 'first' ->> 'email'), ''));
  what text;
  reason text;
  fields jsonb;
  opts jsonb;
  made uuid;
  robot boolean;
begin
  select * into m from public.mail_intake x where x.key = lower(address_key);
  if m.workspace_id is null or private.is_suspended(m.workspace_id) then return null; end if;
  if exists (select 1 from public.intake_mails i where i.workspace_id = m.workspace_id and i.mail_id = left(mail ->> 'id', 300)) then return '{"again":true}'; end if;
  if (select count(*) from public.intake_mails i where i.workspace_id = m.workspace_id and i.at > now() - interval '1 day') >= private.mail_limit('intake_day') then
    if not exists (select 1 from public.notices n where n.workspace_id = m.workspace_id and n.kind = 'lead' and n.words = 'mails' and n.created_at > now() - interval '1 day') then
      perform private.tell_managers(m.workspace_id, 'lead', 'mails');
    end if;
    return '{"full":true}';
  end if;
  select s.account_id into member from public.memberships s join auth.users u on u.id = s.account_id where s.workspace_id = m.workspace_id and s.state = 'active' and lower(u.email) = who limit 1;
  by_hand := member is not null and proven;
  what := case when who like '%@google.com' and who like 'forwarding-noreply@%' then 'held' when coalesce((mail ->> 'automatic')::boolean, false) then 'automatic' when words = '' and subject = '' then 'empty'
    when coalesce((mail ->> 'spam')::boolean, false) and not who = any (m.senders) then 'spam' end;
  if what is null or what = 'held' then
    robot := who ~ '^(no-?reply|do-?not-?reply|notifications?|alerts?|jobs|mailer-daemon|postmaster)@' or coalesce((mail ->> 'bulk')::boolean, false);
    fields := jsonb_strip_nulls(jsonb_build_object('title', nullif(subject, ''), 'description', words, 'captured', btrim(subject || E'\n\n' || words, E'\n '), 'posted_at', now(),
      'marketplace', nullif(coalesce(mail ->> 'marketplace', ''), ''), 'marketplace_from', case when coalesce(mail ->> 'marketplace', '') <> '' then 'sender' end));
    if coalesce(mail ->> 'marketplace', '') = '' then
      fields := fields || jsonb_strip_nulls(case when by_hand then jsonb_build_object('client_email', first, 'client_name', nullif(mail -> 'first' ->> 'name', ''))
        when not robot then jsonb_build_object('client_email', who, 'client_name', nullif(btrim(mail ->> 'name'), ''), 'relationship', 'contactedMe') else '{}' end);
    end if;
    opts := jsonb_build_object('arrived', not by_hand, 'enquiry', not robot and coalesce(mail ->> 'marketplace', '') = '', 'address', case when by_hand or not proven then 'read' else 'sender' end,
      'via', case when by_hand then '' else who end,
      'stranger', not by_hand and not (who = any (m.senders) or exists (select 1 from public.contacts c where c.workspace_id = m.workspace_id and lower(c.email) = who and c.deleted_at is null)));
    reason := case when what = 'held' then 'gmail' when coalesce(mail ->> 'marketplace', '') <> '' and not by_hand then 'marketplace'
      when not (by_hand or proven and who = any (m.senders) or m.open) then 'sender' end;
    if reason is not null then
      what := case when private.hold(m.workspace_id, jsonb_build_object('kind', 'email', 'reason', reason, 'sender', who, 'title', subject, 'words', words, 'via', opts ->> 'via', 'fields', fields, 'opts', opts, 'mail', left(mail ->> 'id', 300))) then 'held' else 'full' end;
      if what = 'held' and not exists (select 1 from public.notices n where n.workspace_id = m.workspace_id and n.kind = 'lead' and n.words like 'held:%' and n.created_at > now() - interval '1 day') then
        perform private.tell_managers(m.workspace_id, 'lead', 'held:' || coalesce(nullif(subject, ''), who));
      end if;
    else
      what := 'added';
      made := private.arrive(m.workspace_id, 'email', fields, opts || jsonb_build_object('assign', case when by_hand then member end));
      if not by_hand and proven and not robot then
        -- They wrote first, and it is really their address.
        insert into private.addresses (workspace_id, email, wrote_at) values (m.workspace_id, who, now()) on conflict (workspace_id, email) do update set wrote_at = coalesce(private.addresses.wrote_at, now());
      end if;
      if not by_hand then perform private.tell(m.workspace_id, 'lead', 'new:' || (select l.title from public.leads l where l.id = made), made, null); end if;
    end if;
  end if;
  insert into public.intake_mails (workspace_id, mail_id, sender, subject, result, lead_id) values (m.workspace_id, left(mail ->> 'id', 300), left(who, 254), subject, what, made);
  return jsonb_build_object('result', what, 'lead', made);
end $$;

-- Spreadsheets ------------------------------------------------------------------------

create function public.start_import(workspace uuid, import uuid, file text, total integer, tag text, stage text, declaration text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if (select coalesce(sum(i.total), 0) from public.imports i where i.workspace_id = workspace and i.at > now() - interval '1 day') + total > 10000 then return '{"refused":"day"}'; end if;
  insert into public.imports (id, workspace_id, file_name, account_id, person, total, tag, stage, declaration)
  values (import, workspace, left(file, 200), auth.uid(), coalesce((select a.name from public.accounts a where a.id = auth.uid()), ''), total, btrim(tag), stage, declaration) on conflict (id) do nothing;
  return '{"ok":true}';
end $$;

-- Up to 200 rows: {"n": the row of the file, "fields": …} or {"n": …, "skip": true}. A row is never added twice.
create function public.import_rows(import uuid, rows jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  i public.imports;
  r jsonb;
begin
  select * into i from public.imports x where x.id = import for update;
  if i.id is null or i.account_id is distinct from auth.uid() or not private.can_edit(i.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if i.undone_at is not null or jsonb_array_length(rows) > 200 then return '{"refused":"state"}'; end if;
  for r in select x from jsonb_array_elements(rows) x where (x ->> 'n')::integer between i.last_row + 1 and i.total order by (x ->> 'n')::integer loop
    if coalesce((r ->> 'skip')::boolean, false) then i.skipped := i.skipped + 1;
    else
      perform private.arrive(i.workspace_id, 'import', (r -> 'fields') || jsonb_build_object('tags', coalesce(r -> 'fields' -> 'tags', '[]') || to_jsonb(i.tag)),
        jsonb_build_object('import', i.id, 'row', (r ->> 'n')::integer, 'stage', i.stage, 'via', i.file_name));
      i.added := i.added + 1;
    end if;
    i.last_row := (r ->> 'n')::integer;
  end loop;
  update public.imports set added = i.added, skipped = i.skipped, last_row = i.last_row where id = i.id;
  return jsonb_build_object('ok', true, 'last', i.last_row);
end $$;

create function public.undo_import(import uuid, again boolean default false) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  i public.imports;
  n integer;
begin
  select * into i from public.imports x where x.id = import for update;
  if i.id is null or not private.can_edit(i.workspace_id) or not (private.can_manage(i.workspace_id) or i.account_id = auth.uid()) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if again then
    if i.undone_at is null or i.undone_at < now() - interval '1 minute' then return '{"refused":"late"}'; end if;
    update public.leads l set deleted_at = null where l.import_id = i.id and l.deleted_at = i.undone_at;
    update public.imports set undone_at = null, removed = null, kept = null where id = i.id;
    return '{"ok":true}';
  end if;
  if i.undone_at is not null then return '{"refused":"already"}'; end if;
  if i.at < now() - interval '30 days' then return '{"refused":"late"}'; end if;
  update public.leads l set deleted_at = now() where l.import_id = i.id and l.deleted_at is null and l.stage in (i.stage, 'dismissed')
    and not exists (select 1 from public.drafts d where d.lead_id = l.id) and not exists (select 1 from public.papers p where p.lead_id = l.id);
  get diagnostics n = row_count;
  update public.imports set undone_at = now(), removed = n, kept = i.added - n where id = i.id;
  return jsonb_build_object('ok', true, 'removed', n, 'kept', i.added - n);
end $$;

-- Who gets what arrives -----------------------------------------------------------------

create function public.set_handout(workspace uuid, mode text, people uuid[]) returns void language plpgsql security definer set search_path = ''
as $$
begin
  perform private.need_manager(workspace);
  if mode <> 'nobody' then perform private.need_team(workspace); end if;
  insert into public.handout (workspace_id, mode, people) values (workspace, mode, people)
  on conflict (workspace_id) do update set mode = excluded.mode, people = excluded.people, last = null;
end $$;

-- When a paid plan ends: the form with the newest entry stays, webhooks stop. Nothing is deleted.
create function private.settle_ways() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.in_force is distinct from old.in_force and new.in_force = 'free' then
    update public.lead_forms set state = 'paused' where workspace_id = new.workspace_id and state = 'live' and deleted_at is null
      and id <> (select f.id from public.lead_forms f where f.workspace_id = new.workspace_id and f.state = 'live' and f.deleted_at is null order by f.last_at desc nulls last, f.created_at limit 1);
    if found then perform private.tell_managers(new.workspace_id, 'lead', 'forms'); end if;
  end if;
  return null;
end $$;
create trigger ways after update on public.entitlements for each row execute function private.settle_ways();

-- One question for all screens about the ways of leads.
create function public.lead_ways(workspace uuid) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare manages boolean := private.can_manage(workspace);
begin
  if not private.can_read(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return jsonb_build_object(
    'plan', coalesce(public.current_plan(workspace), 'free'), 'mail', public.change_intake(workspace, 'look'),
    'forms', coalesce((select jsonb_agg(to_jsonb(f) - 'workspace_id' - 'created_by' || jsonb_build_object('entries', (select count(*) from private.form_entries e where e.form_id = f.id and e.at > now() - interval '30 days')) order by f.created_at)
      from public.lead_forms f where f.workspace_id = workspace and f.deleted_at is null), '[]'),
    'hooks', case when manages then coalesce((select jsonb_agg(to_jsonb(h) - 'workspace_id' - 'created_by' order by h.created_at) from public.lead_hooks h where h.workspace_id = workspace), '[]') else '[]' end,
    'held', coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'kind', h.kind, 'reason', h.reason, 'sender', h.sender, 'title', h.title, 'words', h.words, 'via', h.via, 'site', h.fields ->> 'marketplace', 'at', h.created_at) order by h.created_at desc)
      from public.held_items h where h.workspace_id = workspace and h.deleted_at is null and h.created_at > now() - interval '14 days'), '[]'),
    'mails', coalesce((select jsonb_agg(jsonb_build_object('at', m.at, 'sender', m.sender, 'subject', m.subject, 'result', m.result, 'lead', m.lead_id) order by m.at desc)
      from (select * from public.intake_mails x where x.workspace_id = workspace order by x.at desc limit 50) m), '[]'),
    'imports', coalesce((select jsonb_agg(to_jsonb(i) - 'workspace_id' - 'declaration' || jsonb_build_object('mine', i.account_id = auth.uid()) order by i.at desc) from (select * from public.imports x where x.workspace_id = workspace order by x.at desc limit 20) i), '[]'),
    'handout', (select jsonb_build_object('mode', h.mode, 'people', to_jsonb(h.people)) from public.handout h where h.workspace_id = workspace));
end $$;

select pg_temp.patch('public.report_abuse(text, text, text)', $w$when 'paper' then$w$, $w$when 'form' then (select f.workspace_id from public.lead_forms f where f.key = link)
    when 'paper' then$w$);

-- The clock -----------------------------------------------------------------------------

create function private.wake_leads() returns void language plpgsql security definer set search_path = ''
as $$
declare url text := (select value from private.server_settings where key = 'leads_worker_url');
begin
  if url is null or not exists (select 1 from private.unread u where u.tries < 5 and (u.claimed_at is null or u.claimed_at < now() - interval '2 minutes')) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret', (select value from private.server_settings where key = 'mail_worker_secret')), '{}'::jsonb;
end $$;
create function private.tidy_leads() returns void language sql security definer set search_path = ''
as $$
  update private.form_entries set network = null, address_mark = null, words_mark = null where at < now() - interval '1 day' and network is not null;
  delete from private.hook_requests where at < now() - interval '30 days';
  delete from public.held_items where created_at < now() - interval '14 days' or deleted_at < now() - interval '1 hour';
  delete from public.intake_mails where at < now() - interval '30 days';
  delete from private.unread where tries >= 5;
$$;
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('leads', '10 seconds', 'select private.wake_leads()');
    perform cron.schedule('leads-tidy', '41 * * * *', 'select private.tidy_leads()');
  end if;
end $$;

-- Who may call what ------------------------------------------------------------------

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.next_person(uuid), private.arrive(uuid, text, jsonb, jsonb), private.may_write_alone(uuid, text), private.own_rate(uuid, text, text), private.hold(uuid, jsonb), private.hook_secret(uuid),
  private.settle_ways(), private.wake_leads(), private.tidy_leads() from authenticated;
revoke execute on function public.intake_work(integer, timestamptz), public.intake_done(uuid, jsonb, integer), public.form_page(text), public.form_entry(text, jsonb, text, text),
  public.hook_open(uuid, text), public.hook_note(uuid, text, boolean), public.hook_take(uuid, text, text, jsonb), public.intake_mail(text, jsonb) from public, anon, authenticated;
grant execute on function public.intake_work(integer, timestamptz), public.intake_done(uuid, jsonb, integer), public.form_page(text), public.form_entry(text, jsonb, text, text),
  public.hook_open(uuid, text), public.hook_note(uuid, text, boolean), public.hook_take(uuid, text, text, jsonb), public.intake_mail(text, jsonb) to service_role;
revoke execute on function public.take_held(uuid, text), public.clear_held(uuid), public.change_form(uuid, text, uuid, jsonb), public.change_hook(uuid, text, uuid, text), public.hook_log(uuid),
  public.change_intake(uuid, text, text), public.start_import(uuid, uuid, text, integer, text, text, text), public.import_rows(uuid, jsonb), public.undo_import(uuid, boolean),
  public.set_handout(uuid, text, uuid[]), public.lead_ways(uuid) from public, anon;
grant execute on function public.take_held(uuid, text), public.clear_held(uuid), public.change_form(uuid, text, uuid, jsonb), public.change_hook(uuid, text, uuid, text), public.hook_log(uuid),
  public.change_intake(uuid, text, text), public.start_import(uuid, uuid, text, integer, text, text, text), public.import_rows(uuid, jsonb), public.undo_import(uuid, boolean),
  public.set_handout(uuid, text, uuid[]), public.lead_ways(uuid) to authenticated, service_role;
