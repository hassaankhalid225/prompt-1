-- AI help, proposal drafts and reusable texts.
--
-- Sections 4.1 to 4.8 and 4.16 of docs/prd/03_proposals_contracts.md, section
-- 4.3 of 02_leads_inbox_scoring.md and section 4.4 of
-- 06_analytics_assistant_admin_platform.md. The provider is called by the
-- function supabase/functions/ai. The rules that protect people and money are
-- here, so that no caller can pass them by.

-- Permission -----------------------------------------------------------------

-- Null: the person has not been asked yet.
alter table public.accounts
  add column ai_help boolean,
  add column ai_notice_version smallint;
grant update (ai_help, ai_notice_version) on public.accounts to authenticated;

alter table public.workspaces add column ai_help boolean not null default false;
grant update (ai_help) on public.workspaces to authenticated;

-- Leads ----------------------------------------------------------------------

alter table public.leads
  -- "The client asked for no AI". Null: nobody has looked yet.
  add column no_ai boolean,
  -- Set by the server for listings whose board does not allow it.
  add column ai_reading_allowed boolean not null default true,
  add column ai_read_at timestamptz;
grant insert (no_ai) on public.leads to authenticated;
grant update (no_ai) on public.leads to authenticated;

-- Section 4.7, rule 5. packages/lead_engine has the same patterns.
create function private.asks_for_no_ai(words text) returns boolean
language sql immutable set search_path = ''
as $$
  select words ~* '\mno (ai|chatgpt|gpt|llm)\M'
    or words ~* '\m(do not|don.t|without) us(e|ing) (ai|chatgpt|gpt)\M'
    or words ~* '\m(ai|chatgpt|gpt)[- ](generated|written) (proposals?|replies|responses|cover letters?|applications?|bids?)\M'
$$;

-- Limits and use -------------------------------------------------------------

-- Server settings. The app reads them for its meters.
create table public.plan_limits (
  plan public.plan_name not null,
  kind text not null check (kind in ('readings', 'drafts', 'messages')),
  most integer not null check (most >= 0),
  primary key (plan, kind)
);
insert into public.plan_limits values
  ('free', 'readings', 30), ('pro', 'readings', 500), ('team', 'readings', 2000),
  ('free', 'drafts', 5), ('pro', 'drafts', 40), ('team', 'drafts', 150),
  ('free', 'messages', 10), ('pro', 'messages', 80), ('team', 'messages', 300);

-- One count for each calendar month in UTC.
create table public.ai_use (
  workspace_id uuid not null references public.workspaces on delete cascade,
  month date not null,
  kind text not null check (kind in ('readings', 'drafts', 'messages')),
  used integer not null default 0 check (used >= 0),
  primary key (workspace_id, month, kind)
);

create table private.ai_settings (key text primary key, value numeric not null);
insert into private.ai_settings values
  ('requests_a_minute', 6), ('running_at_once', 2), ('changes_a_draft', 5), ('checks_an_hour', 30),
  -- US dollars a month. For now the trial counts as Pro.
  ('budget_free', 2), ('budget_pro', 15), ('budget_team', 50), ('budget_product', 400),
  -- 1 when staff paused AI for everybody.
  ('paused', 0);

-- One row for each thing a person asked for.
create table private.ai_tasks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid references public.accounts on delete set null,
  task text not null check (task in ('read', 'draft', 'change', 'check')),
  lead_id uuid,
  -- The unit that was taken, to give it back when the task fails.
  counted text,
  counted_in date,
  -- Whether one of the changes of the draft was taken.
  change_taken boolean not null default false,
  sample boolean not null default false,
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  outcome text
);
create index ai_tasks_recent on private.ai_tasks (account_id, started_at desc);
create index ai_tasks_lead on private.ai_tasks (lead_id, started_at desc);

-- One row for each request to the provider. Never holds a text.
create table private.ai_log (
  id bigint generated always as identity primary key,
  task_id uuid references private.ai_tasks on delete set null,
  workspace_id uuid references public.workspaces on delete cascade,
  account_id uuid references public.accounts on delete set null,
  at timestamptz not null default now(),
  duration_ms integer not null default 0,
  task text not null,
  model text not null,
  tokens_in integer not null default 0,
  cache_read integer not null default 0,
  cache_written integer not null default 0,
  tokens_out integer not null default 0,
  cost_micros bigint not null default 0,
  outcome text not null check (outcome in ('ok', 'refused', 'shape', 'provider_error', 'timed_out', 'stopped')),
  -- The provider's own word for a refusal, for staff.
  detail text check (char_length(detail) <= 200),
  try smallint not null default 1,
  instructions_version text not null default ''
);
create index ai_log_recent on private.ai_log (at desc);

-- What was spent in a month. The row without a workspace is the product.
create table private.ai_spend (
  month date not null,
  workspace_id uuid references public.workspaces on delete cascade,
  micros bigint not null default 0,
  unique nulls not distinct (month, workspace_id)
);

create function private.this_month() returns date
language sql stable set search_path = ''
as $$ select date_trunc('month', now() at time zone 'utc')::date $$;

create function private.ai_setting(name text) returns numeric
language sql stable security definer set search_path = ''
as $$ select s.value from private.ai_settings s where s.key = name $$;

-- Why AI cannot run for a workspace at this moment, or null.
create function private.ai_blocked(workspace uuid) returns text
language plpgsql stable security definer set search_path = ''
as $$
declare
  plan text := public.current_plan(workspace);
  spent bigint;
  failures integer;
  last_failure timestamptz;
begin
  if private.ai_setting('paused') = 1 then return 'paused'; end if;
  select s.micros into spent from private.ai_spend s
  where s.month = private.this_month() and s.workspace_id = workspace;
  if coalesce(spent, 0) >= private.ai_setting('budget_' || plan) * 1000000 then return 'budget'; end if;
  select s.micros into spent from private.ai_spend s
  where s.month = private.this_month() and s.workspace_id is null;
  if coalesce(spent, 0) >= private.ai_setting('budget_product') * 1000000 then return 'product_budget'; end if;
  -- Five failures in a row within two minutes, the last one under two minutes ago.
  select count(*) filter (where l.outcome in ('provider_error', 'timed_out')), max(l.at)
  into failures, last_failure
  from (select * from private.ai_log order by id desc limit 5) l
  where l.at > (select max(x.at) from private.ai_log x) - interval '2 minutes';
  if failures = 5 and last_failure > now() - interval '2 minutes' then return 'outage'; end if;
  return null;
end $$;

-- Everything AI-02 and the meters show.
create function public.ai_state(workspace uuid) returns jsonb
language plpgsql stable set search_path = ''
as $$
begin
  if not private.can_read(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return jsonb_build_object(
    'plan', public.current_plan(workspace),
    'blocked', private.ai_blocked(workspace),
    'resets', (private.this_month() + interval '1 month') at time zone 'utc',
    'limits', (select jsonb_object_agg(l.kind, l.most) from public.plan_limits l where l.plan = public.current_plan(workspace)),
    'used', (select coalesce(jsonb_object_agg(u.kind, u.used), '{}') from public.ai_use u
      where u.workspace_id = workspace and u.month = private.this_month()));
end $$;

-- Drafts ---------------------------------------------------------------------

-- One for each lead, with the id of the lead, so that two devices that start
-- one offline make the same record.
create table public.drafts (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid generated always as (id) stored,
  -- [{id, part, text, ai, checked}]. "ai": the AI wrote it. "checked": a
  -- claims check has run on it since it arrived.
  paragraphs jsonb not null default '[]'
    check (jsonb_typeof(paragraphs) = 'array' and pg_column_size(paragraphs) <= 80000),
  -- {length, limit, angle, tone, points, ticked, unticked}
  brief jsonb not null default '{}' check (jsonb_typeof(brief) = 'object' and pg_column_size(brief) <= 60000),
  -- How the present text was made: the word of the newest version.
  made text not null default 'person' check (char_length(made) <= 20),
  -- What a person decided about a flag: {claim: {state, by, name, at}}
  decisions jsonb not null default '{}' check (jsonb_typeof(decisions) = 'object' and pg_column_size(decisions) <= 40000),
  copied_at timestamptz,
  submitted_at timestamptz,

  -- From here on written by the server only.
  brief_used jsonb,
  openings jsonb not null default '{}',
  claims jsonb not null default '[]',
  -- The text that the claims belong to.
  checked_text text,
  check_failed text,
  -- Passages of the lead that try to steer an AI.
  instructions jsonb not null default '[]',
  lead_was_cut boolean not null default false,
  -- The version of the lead's text that the draft answers.
  lead_version bigint,
  changes_left smallint not null default 0,
  writing uuid,
  writing_since timestamptz,

  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade
);
create index drafts_sync on public.drafts (workspace_id, sync_id, id);

create table public.draft_versions (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  draft_id uuid not null references public.drafts on delete cascade,
  -- Given by the server, from 1.
  number integer,
  made text not null check (made in ('ai', 'aiForYou', 'aiChange', 'person', 'template', 'opening',
    'rewritten', 'restored', 'stopped', 'sample', 'kept', 'submitted')),
  -- The number of the version that was restored.
  from_number integer,
  paragraphs jsonb not null check (jsonb_typeof(paragraphs) = 'array' and pg_column_size(paragraphs) <= 80000),
  brief jsonb not null default '{}' check (jsonb_typeof(brief) = 'object' and pg_column_size(brief) <= 60000),
  words integer not null default 0,
  pinned boolean not null default false,
  made_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index draft_versions_sync on public.draft_versions (workspace_id, sync_id, id);
create index draft_versions_draft on public.draft_versions (draft_id, number desc);

-- Reply templates and snippets; more kinds join with the documents.
create table public.templates (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in ('reply', 'snippet')),
  name text not null check (char_length(btrim(name)) between 1 and 80),
  body text not null default '' check (char_length(body) <= 10000),
  length text check (length in ('short', 'standard', 'detailed')),
  tags text[] not null default '{}' check (cardinality(tags) <= 5),
  shared boolean not null default true,
  -- Which starter item it came from. Such an item has no writer.
  starter text,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  check (kind = 'reply' or char_length(body) <= 2000),
  check ((kind = 'reply') = (length is not null))
);
create index templates_sync on public.templates (workspace_id, sync_id, id);

create table public.draft_reports (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  draft_id uuid not null,
  version_number integer,
  reason text not null check (reason in ('untrue', 'unsafe', 'followedLead', 'other')),
  note text not null default '' check (char_length(note) <= 1000),
  -- Only when the person ticked the box.
  texts jsonb check (pg_column_size(texts) <= 80000),
  created_at timestamptz not null default now(),
  created_by uuid default auth.uid() references public.accounts on delete set null
);

do $$
declare t text;
begin
  foreach t in array array['drafts', 'draft_versions', 'templates'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
  end loop;
end $$;
-- A draft keeps its own versions, so only templates need the history.
create trigger history after update on public.templates for each row execute function private.keep_history();

-- Whether a paragraph was written by the AI, and whether it was checked, is
-- not for a device to say: it is looked up in what the server knows. Runs as
-- the caller, and the server's own functions run as the owner.
create function private.guard_draft() returns trigger
language plpgsql set search_path = ''
as $$
declare
  known jsonb := '{}';
  place integer;
  entry jsonb;
  decision record;
begin
  if current_user <> 'authenticated' then return new; end if;
  -- The newest word about a paragraph wins: the draft over its versions.
  select coalesce(jsonb_object_agg(p ->> 'id', p order by v.number), '{}') into known
  from public.draft_versions v, jsonb_array_elements(v.paragraphs) p
  where v.draft_id = new.id and p ->> 'ai' = 'true';
  if tg_op = 'UPDATE' then
    select known || coalesce(jsonb_object_agg(p ->> 'id', p), '{}') into known
    from jsonb_array_elements(old.paragraphs) p where p ->> 'ai' = 'true';
  end if;
  for place in 0 .. jsonb_array_length(new.paragraphs) - 1 loop
    entry := new.paragraphs -> place;
    if jsonb_typeof(entry) is distinct from 'object' or jsonb_typeof(entry -> 'text') is distinct from 'string'
      or coalesce(entry ->> 'id', '') = '' then
      raise exception 'paragraph_wrong' using errcode = 'check_violation';
    end if;
    new.paragraphs := jsonb_set(new.paragraphs, array[place::text], jsonb_build_object(
      'id', entry ->> 'id', 'part', coalesce(entry ->> 'part', 'other'), 'text', entry ->> 'text',
      'ai', coalesce(known -> (entry ->> 'id') -> 'ai', 'false'),
      'checked', coalesce(known -> (entry ->> 'id') -> 'checked', 'false')));
  end loop;
  -- Who decided, and when.
  if tg_op = 'INSERT' or new.decisions is distinct from old.decisions then
    for decision in select key, value from jsonb_each(new.decisions) loop
      if tg_op = 'UPDATE' and old.decisions -> decision.key ->> 'state' is not distinct from decision.value ->> 'state' then
        new.decisions := jsonb_set(new.decisions, array[decision.key], old.decisions -> decision.key);
      else
        new.decisions := jsonb_set(new.decisions, array[decision.key], jsonb_build_object(
          'state', decision.value ->> 'state', 'by', auth.uid(), 'at', now(),
          'name', (select a.name from public.accounts a where a.id = auth.uid())));
      end if;
    end loop;
  end if;
  return new;
end $$;
create trigger guard before insert or update of paragraphs, decisions on public.drafts
  for each row execute function private.guard_draft();

-- Numbers the versions, takes the marks of the paragraphs from the draft, and
-- keeps the 50 newest and up to 10 pinned ones.
create function private.keep_versions() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare known jsonb;
begin
  if tg_op = 'INSERT' then
    perform pg_advisory_xact_lock(hashtextextended('draft:' || new.draft_id, 0));
    if not exists (select 1 from public.drafts d where d.id = new.draft_id and d.workspace_id = new.workspace_id) then
      raise exception 'draft_unknown' using errcode = 'foreign_key_violation';
    end if;
    select coalesce(max(v.number), 0) + 1 into new.number from public.draft_versions v where v.draft_id = new.draft_id;
    if new.made in ('person', 'template', 'opening', 'restored', 'kept', 'submitted') then
      select coalesce(jsonb_object_agg(p ->> 'id', p), '{}') into known
      from (
        select p from public.draft_versions v, jsonb_array_elements(v.paragraphs) p
        where v.draft_id = new.draft_id and p ->> 'ai' = 'true'
        union all
        select p from public.drafts d, jsonb_array_elements(d.paragraphs) p
        where d.id = new.draft_id and p ->> 'ai' = 'true'
      ) every (p);
      select coalesce(jsonb_agg(p || jsonb_build_object(
        'ai', coalesce(known -> (p ->> 'id') -> 'ai', 'false'),
        'checked', coalesce(known -> (p ->> 'id') -> 'checked', 'false')) order by place), '[]')
      into new.paragraphs
      from jsonb_array_elements(new.paragraphs) with ordinality list (p, place);
    end if;
    select coalesce(sum(cardinality(regexp_split_to_array(btrim(p ->> 'text'), '\s+'))) filter (where btrim(p ->> 'text') <> ''), 0)
    into new.words from jsonb_array_elements(new.paragraphs) p;
    update public.draft_versions v set deleted_at = now(), paragraphs = '[]', brief = '{}'
    where v.draft_id = new.draft_id and not v.pinned and v.deleted_at is null
      and v.number <= (
        select o.number from public.draft_versions o
        where o.draft_id = new.draft_id and not o.pinned and o.deleted_at is null
        order by o.number desc offset 49 limit 1);
  elsif new.pinned and not old.pinned and (
    select count(*) from public.draft_versions v where v.draft_id = new.draft_id and v.pinned) >= 10 then
    raise exception 'limit_reached' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger keep before insert or update of pinned on public.draft_versions
  for each row execute function private.keep_versions();

create function private.check_template_limit() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(hashtextextended('templates:' || new.workspace_id, 0));
  if new.deleted_at is null and (
    select count(*) from public.templates t
    where t.workspace_id = new.workspace_id and t.kind = new.kind and t.deleted_at is null and t.id <> new.id) >= 200 then
    raise exception 'limit_reached' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger template_limit before insert or update of deleted_at on public.templates
  for each row execute function private.check_template_limit();

-- Access ---------------------------------------------------------------------

alter table public.plan_limits enable row level security;
alter table public.ai_use enable row level security;
alter table public.drafts enable row level security;
alter table public.draft_versions enable row level security;
alter table public.templates enable row level security;
alter table public.draft_reports enable row level security;
alter table private.ai_settings enable row level security;
alter table private.ai_tasks enable row level security;
alter table private.ai_log enable row level security;
alter table private.ai_spend enable row level security;

revoke all on public.plan_limits, public.ai_use, public.drafts, public.draft_versions, public.templates,
  public.draft_reports from anon, authenticated;

create policy read on public.plan_limits for select to authenticated using (true);
create policy read on public.ai_use for select to authenticated using (private.can_read(workspace_id));

create policy read on public.drafts for select to authenticated using (private.can_read(workspace_id));
create policy add on public.drafts for insert to authenticated with check (private.can_edit(workspace_id));
create policy change on public.drafts for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));

create policy read on public.draft_versions for select to authenticated using (private.can_read(workspace_id));
create policy add on public.draft_versions for insert to authenticated with check (
  private.can_edit(workspace_id) and made in ('person', 'template', 'opening', 'restored', 'kept', 'submitted'));
create policy change on public.draft_versions for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));

create policy read on public.templates for select to authenticated
  using (private.can_read(workspace_id) and (shared or created_by = (select auth.uid())));
create policy add on public.templates for insert to authenticated
  with check (private.can_edit(workspace_id) and starter is null);
create policy change on public.templates for update to authenticated
  using ((private.can_edit(workspace_id) and created_by = (select auth.uid())) or (shared and private.can_manage(workspace_id)))
  with check ((private.can_edit(workspace_id) and created_by = (select auth.uid())) or (shared and private.can_manage(workspace_id)));

create policy add on public.draft_reports for insert to authenticated with check (private.can_edit(workspace_id));

grant select on public.plan_limits, public.ai_use, public.drafts, public.draft_versions, public.templates to authenticated;
grant insert (id, workspace_id, paragraphs, brief, made, decisions, copied_at, submitted_at) on public.drafts to authenticated;
grant update (paragraphs, brief, made, decisions, copied_at, submitted_at) on public.drafts to authenticated;
grant insert (id, workspace_id, draft_id, made, from_number, paragraphs, brief, pinned, made_at) on public.draft_versions to authenticated;
grant update (pinned) on public.draft_versions to authenticated;
grant insert (id, workspace_id, kind, name, body, length, tags, shared) on public.templates to authenticated;
grant update (name, body, length, tags, shared, deleted_at) on public.templates to authenticated;
grant insert (workspace_id, draft_id, version_number, reason, note, texts) on public.draft_reports to authenticated;
grant all on public.plan_limits, public.ai_use, public.drafts, public.draft_versions, public.templates,
  public.draft_reports to service_role;

-- Sync -----------------------------------------------------------------------

create function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates'), false) $$;

-- As before, and two changes. A value that no person wrote is lost without a
-- notice, and so is one of a reusable text (its history has it). The lost text
-- of a draft is kept as one of its versions.
create or replace function private.note_conflict(
  workspace uuid, record_table text, record uuid, field text,
  lost jsonb, lost_by uuid, lost_at timestamptz, kept jsonb
) returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if record_table = 'drafts' then
    if field = 'paragraphs' and lost <> '[]' then
      insert into public.draft_versions (id, workspace_id, draft_id, made, paragraphs)
      values (gen_random_uuid(), workspace, record, 'kept', lost);
    end if;
    return;
  end if;
  if lost_by is null or record_table in ('draft_versions', 'templates')
    or field in ('field_sources', 'doubts', 'needs_details', 'cleared_flags', 'timeline_stated',
    'deliverables_stated', 'marketplace_from', 'client_signals', 'budget_kind', 'budget_max_minor', 'posted_at', 'no_ai') then
    return;
  end if;
  delete from public.conflicts c
  where c.workspace_id = workspace and c.created_at < now() - interval '30 days';
  insert into public.conflicts (workspace_id, account_id, record_table, record_id, field,
    lost_value, lost_by, lost_name, lost_at, kept_value, kept_by, kept_name)
  select workspace, person.id, record_table, record, field,
    lost, loser.id, nullif(loser.name, ''), lost_at, kept, winner.id, nullif(winner.name, '')
  from public.accounts person
  join public.accounts winner on winner.id = auth.uid()
  left join public.accounts loser on loser.id = note_conflict.lost_by
  where person.id in (winner.id, loser.id);
end $$;

-- As before, for the new tables too.
create or replace function private.apply_change(change jsonb) returns jsonb
language plpgsql set search_path = ''
as $$
declare
  t text := change ->> 'table';
  record_id uuid := (change ->> 'id')::uuid;
  workspace uuid := (change ->> 'workspace')::uuid;
  fields jsonb := change -> 'fields';
  seen jsonb := coalesce(change -> 'seen', '{}');
  columns text;
  present jsonb;
  field text;
  conflicts jsonb := '[]';
  result jsonb;
  value_noted boolean := false;
begin
  if not private.is_synced(t) or jsonb_typeof(fields) is distinct from 'object'
    or fields = '{}' or fields ?| array['id', 'workspace_id'] then
    return jsonb_build_object('status', 'refused', 'reason', 'value_not_allowed');
  end if;
  select string_agg(quote_ident(key), ', ') into columns from jsonb_object_keys(fields) key;

  -- A lead has one draft. Starting it on a second device is a change of the first.
  if change ->> 'op' = 'insert' and not (t = 'drafts' and exists (select 1 from public.drafts d where d.id = record_id)) then
    execute format(
      'insert into public.%1$I as r (id, workspace_id, %2$s) select $1, $2, %2$s
       from jsonb_populate_record(null::public.%1$I, $3) returning to_jsonb(r)', t, columns)
    into result using record_id, workspace, fields;
    return jsonb_build_object('status', 'applied', 'record', result, 'conflicts', conflicts);
  end if;

  -- The lock keeps two people's changes to one record in line.
  execute format('select to_jsonb(r) from public.%I r where id = $1 and workspace_id = $2 for update', t)
  into present using record_id, workspace;
  if present is null then
    return jsonb_build_object('status', 'refused', 'reason', 'no_permission');
  end if;
  if present ->> 'deleted_at' is not null and not fields ? 'deleted_at' then
    perform private.note_refused_edit(workspace, t, record_id, fields);
    return jsonb_build_object('status', 'refused', 'reason', 'record_deleted', 'record', present);
  end if;

  execute format(
    'update public.%1$I r set (%2$s) = (select %2$s from jsonb_populate_record(r, $2)) where id = $1
     returning to_jsonb(r)', t, columns)
  into result using record_id, fields;

  if t <> 'conflicts' then
    for field in select key from jsonb_object_keys(fields) key where key <> 'deleted_at' loop
      if present -> field is distinct from result -> field
        and coalesce((present -> 'versions' -> field ->> 'v')::bigint, 0) > coalesce((seen ->> field)::bigint, 0) then
        conflicts := conflicts || to_jsonb(field);
        if field not in ('value_minor', 'value_currency') then
          perform private.note_conflict(workspace, t, record_id, field, present -> field,
            (present -> 'versions' -> field ->> 'by')::uuid, (present -> 'versions' -> field ->> 'at')::timestamptz,
            result -> field);
        elsif not value_noted then
          value_noted := true;
          perform private.note_conflict(workspace, t, record_id, 'value',
            jsonb_build_object('minor', present -> 'value_minor', 'currency', present -> 'value_currency'),
            (present -> 'versions' -> field ->> 'by')::uuid, (present -> 'versions' -> field ->> 'at')::timestamptz,
            jsonb_build_object('minor', result -> 'value_minor', 'currency', result -> 'value_currency'));
        end if;
      end if;
    end loop;
  end if;
  return jsonb_build_object('status', 'applied', 'record', result, 'conflicts', conflicts);
end $$;

create or replace function public.pull_changes(
  workspace uuid,
  table_name text,
  since bigint,
  until bigint default null,
  after_sync bigint default null,
  after_id uuid default null,
  page_size integer default 500
) returns jsonb
language plpgsql stable set search_path = ''
as $$
declare
  horizon bigint := coalesce(until, public.sync_horizon());
  size integer := least(greatest(page_size, 1), 500);
  rows jsonb;
begin
  if not private.can_read(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if not private.is_synced(table_name) then
    raise exception 'table_unknown' using errcode = 'check_violation';
  end if;
  execute format(
    'select coalesce(jsonb_agg(to_jsonb(p) order by p.sync_id, p.id), ''[]'') from (
       select * from public.%I
       where workspace_id = $1 and sync_id >= $2 and sync_id < $3
         and (sync_id, id) > (coalesce($4, -1), coalesce($5, ''00000000-0000-0000-0000-000000000000''))
       order by sync_id, id limit $6) p', table_name)
  into rows using workspace, since, horizon, after_sync, after_id, size;
  return jsonb_build_object('until', horizon, 'rows', rows, 'more', jsonb_array_length(rows) = size);
end $$;

grant execute on function private.is_synced(text), private.this_month(), private.ai_blocked(uuid) to authenticated, service_role;

-- Asking the AI --------------------------------------------------------------

-- Called by the function "ai" with the sign-in of the person. Checks
-- everything in the order of section 4.3, rule 2, takes one unit of the
-- month and answers with what the task needs, or with the reason why not:
--   {"task": id, "lead": {...}, "facts": [...], ...} or {"refused": reason}
-- "sample": the server has no key, so nothing is counted.
create function public.ai_start(
  task text, lead uuid, brief jsonb default null, sample boolean default false, use_draft boolean default false
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  l public.leads;
  d public.drafts;
  w public.workspaces;
  words text;
  unit text;
  most integer;
  now_used integer;
  blocked text;
  task_id uuid;
  take_change boolean := false;
  facts jsonb;
  changes integer := private.ai_setting('changes_a_draft');
begin
  if task not in ('read', 'draft', 'change', 'check') then
    raise exception 'task_unknown' using errcode = 'check_violation';
  end if;
  select * into l from public.leads x where x.id = lead and x.deleted_at is null;
  if me is null or l.id is null or not coalesce(private.can_edit(l.workspace_id), false) then
    return '{"refused": "no_permission"}';
  end if;
  select * into w from public.workspaces x where x.id = l.workspace_id;
  if not w.ai_help then return '{"refused": "off_workspace"}'; end if;
  if not coalesce((select a.ai_help from public.accounts a where a.id = me), false) then
    return '{"refused": "off_person"}';
  end if;

  -- From here on one request of a workspace after the other.
  perform pg_advisory_xact_lock(hashtextextended('ai:' || l.workspace_id, 0));
  words := l.title || E'\n' || l.captured_text || E'\n' || l.description;
  if l.no_ai is null and private.asks_for_no_ai(words) then
    update public.leads set no_ai = true where id = l.id returning * into l;
  end if;
  -- The check reads the person's own words and writes nothing.
  if l.no_ai and task <> 'check' then return '{"refused": "no_ai"}'; end if;
  if task = 'read' and not l.ai_reading_allowed then return '{"refused": "board"}'; end if;

  select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'kind', f.kind, 'fields', f.fields, 'use', f.use_in_proposals)
    order by f.kind, f.position), '[]')
  into facts from public.profile_facts f
  where f.workspace_id = l.workspace_id and f.deleted_at is null and f.state = 'confirmed' and f.use_in_proposals <> 'private';

  if task <> 'read' then
    select * into d from public.drafts x where x.id = l.id for update;
    brief := coalesce(brief, d.brief, '{}');
  end if;
  if task in ('draft', 'change') then
    if l.stage in ('won', 'lost', 'dismissed') then return '{"refused": "closed"}'; end if;
    if not exists (select 1 from jsonb_array_elements(facts) f where f ->> 'kind' in ('skill', 'service')) then
      return '{"refused": "profile"}';
    end if;
    if l.ai_reading_allowed and char_length(btrim(l.captured_text || l.description)) < 40 then
      return '{"refused": "lead_short"}';
    end if;
    if not l.ai_reading_allowed and coalesce(jsonb_array_length(brief -> 'points'), 0) = 0 then
      return '{"refused": "points"}';
    end if;
  end if;

  if (select count(*) from private.ai_tasks t where t.account_id = me and t.started_at > now() - interval '1 minute'
      and (t.task = 'check') = (ai_start.task = 'check'))
      >= private.ai_setting('requests_a_minute') * (case when task = 'check' then 5 else 1 end)
    or (select count(*) from private.ai_tasks t where t.account_id = me and t.ended_at is null
      and t.started_at > now() - interval '2 minutes') >= private.ai_setting('running_at_once') then
    return '{"refused": "too_fast"}';
  end if;
  if task = 'check' and (select count(*) from private.ai_tasks t where t.lead_id = l.id and t.task = 'check'
    and t.started_at > now() - interval '1 hour') >= private.ai_setting('checks_an_hour') then
    return '{"refused": "checks_used"}';
  end if;
  if task = 'check' and sample then return '{"refused": "not_available"}'; end if;

  unit := case when sample then null when task = 'read' then 'readings' when task = 'draft' then 'drafts' end;
  if task = 'change' and not sample then
    if coalesce(d.changes_left, 0) > 0 then
      take_change := true;
    elsif use_draft then
      unit := 'drafts';
    end if;
  end if;
  if unit is not null or (task = 'change' and not sample and not take_change) then
    select p.most into most from public.plan_limits p
    where p.plan = public.current_plan(l.workspace_id) and p.kind = coalesce(unit, 'drafts');
    select u.used into now_used from public.ai_use u
    where u.workspace_id = l.workspace_id and u.month = private.this_month() and u.kind = coalesce(unit, 'drafts');
    if coalesce(now_used, 0) >= most then
      return jsonb_build_object('refused', 'limit', 'most', most);
    end if;
    if unit is null then
      return jsonb_build_object('refused', 'changes_used', 'left', most - coalesce(now_used, 0));
    end if;
  end if;
  if not sample then
    blocked := private.ai_blocked(l.workspace_id);
    if blocked is not null then return jsonb_build_object('refused', blocked); end if;
  end if;
  if task in ('draft', 'change') and d.writing is not null and d.writing_since > now() - interval '2 minutes' then
    return '{"refused": "running"}';
  end if;

  insert into private.ai_tasks (workspace_id, account_id, task, lead_id, counted, counted_in, change_taken, sample)
  values (l.workspace_id, me, task, l.id, unit, case when unit is not null then private.this_month() end, take_change, sample)
  returning id into task_id;
  if unit is not null then
    insert into public.ai_use as u (workspace_id, month, kind, used) values (l.workspace_id, private.this_month(), unit, 1)
    on conflict (workspace_id, month, kind) do update set used = u.used + 1;
  end if;
  if task <> 'read' then
    insert into public.drafts as x (id, workspace_id, brief) values (l.id, l.workspace_id, ai_start.brief)
    on conflict (id) do update set brief = excluded.brief where x.brief is distinct from excluded.brief;
    select * into d from public.drafts x where x.id = l.id;
  end if;
  if task in ('draft', 'change') then
    update public.drafts set writing = task_id, writing_since = now(),
      changes_left = case when take_change then changes_left - 1 when task = 'change' and unit is not null then changes - 1 else changes_left end
    where id = d.id returning * into d;
  end if;

  return jsonb_build_object(
    'task', task_id,
    'lead', to_jsonb(l) - array['versions', 'created_by', 'updated_by', 'client_email', 'client_phone'],
    'lead_version', coalesce((l.versions -> 'description' ->> 'v')::bigint, 0),
    'currency', w.currency,
    'facts', facts,
    'samples', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'body', s.body, 'default', s.is_default)), '[]')
      from public.writing_samples s where s.workspace_id = l.workspace_id and s.deleted_at is null),
    'draft', case when d.id is not null then jsonb_build_object('paragraphs', d.paragraphs, 'brief', d.brief,
      'decisions', d.decisions, 'instructions', d.instructions) end);
end $$;

-- One request to the provider, with its cost.
create function public.ai_log_request(task_id uuid, entry jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t private.ai_tasks;
  cost bigint := coalesce((entry ->> 'cost_micros')::bigint, 0);
begin
  select * into strict t from private.ai_tasks x where x.id = task_id;
  insert into private.ai_log (task_id, workspace_id, account_id, duration_ms, task, model, tokens_in, cache_read,
    cache_written, tokens_out, cost_micros, outcome, detail, try, instructions_version)
  values (t.id, t.workspace_id, t.account_id, coalesce((entry ->> 'duration_ms')::integer, 0), coalesce(entry ->> 'task', t.task),
    entry ->> 'model', coalesce((entry ->> 'tokens_in')::integer, 0), coalesce((entry ->> 'cache_read')::integer, 0),
    coalesce((entry ->> 'cache_written')::integer, 0), coalesce((entry ->> 'tokens_out')::integer, 0), cost,
    entry ->> 'outcome', left(entry ->> 'detail', 200), coalesce((entry ->> 'try')::smallint, 1::smallint),
    coalesce(entry ->> 'instructions_version', ''));
  if cost > 0 then
    insert into private.ai_spend as s (month, workspace_id, micros)
    values (private.this_month(), t.workspace_id, cost), (private.this_month(), null, cost)
    on conflict (month, workspace_id) do update set micros = s.micros + excluded.micros;
  end if;
end $$;

-- Closes a task. One that failed gives back what it took.
create function private.end_task(task_id uuid, outcome text) returns private.ai_tasks
language plpgsql security definer set search_path = ''
as $$
declare t private.ai_tasks;
begin
  update private.ai_tasks x set ended_at = now(), outcome = end_task.outcome
  where x.id = task_id and x.ended_at is null returning * into t;
  if t.id is null then raise exception 'task_ended' using errcode = 'check_violation'; end if;
  if outcome not in ('done', 'stopped') then
    if t.counted is not null then
      update public.ai_use u set used = greatest(u.used - 1, 0)
      where u.workspace_id = t.workspace_id and u.month = t.counted_in and u.kind = t.counted;
    end if;
    if t.task in ('draft', 'change') then
      update public.drafts d set writing = null, writing_since = null,
        changes_left = case when t.change_taken then d.changes_left + 1
          when t.task = 'change' and t.counted is not null then 0 else d.changes_left end
      where d.id = t.lead_id and d.writing = t.id;
    end if;
  end if;
  return t;
end $$;

create function public.ai_fail(task_id uuid, reason text) returns void
language plpgsql security definer set search_path = ''
as $$ begin perform private.end_task(task_id, left(reason, 40)); end $$;

-- Whether the person asked to stop. The app calls ai_stop.
create function public.ai_stop(lead uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update private.ai_tasks t set outcome = 'stopping'
  where t.lead_id = lead and t.account_id = auth.uid() and t.ended_at is null;
end $$;
create function public.ai_stopping(task_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$ select coalesce((select t.outcome = 'stopping' from private.ai_tasks t where t.id = task_id), false) $$;

-- A finished draft or change: {made, paragraphs, openings, claims, checked,
-- check_failed, instructions, cut, lead_version, stopped}. Written in the name
-- of the person who asked.
create function public.ai_save_draft(task_id uuid, result jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t private.ai_tasks := private.end_task(task_id, case when (result ->> 'stopped')::boolean then 'stopped' else 'done' end);
  d public.drafts;
  full_draft boolean := t.task = 'draft';
begin
  perform set_config('request.jwt.claim.sub', coalesce(t.account_id::text, ''), true);
  select * into strict d from public.drafts x where x.id = t.lead_id for update;
  -- What was there before stays as a version, unless it already is one.
  if d.paragraphs <> '[]' and d.paragraphs is distinct from (
    select v.paragraphs from public.draft_versions v where v.draft_id = d.id and v.deleted_at is null order by v.number desc limit 1) then
    insert into public.draft_versions (id, workspace_id, draft_id, made, paragraphs, brief)
    values (gen_random_uuid(), d.workspace_id, d.id, 'person', d.paragraphs, d.brief);
  end if;
  insert into public.draft_versions (id, workspace_id, draft_id, made, paragraphs, brief)
  values (gen_random_uuid(), d.workspace_id, d.id, result ->> 'made', result -> 'paragraphs', d.brief);
  update public.drafts set
    paragraphs = result -> 'paragraphs',
    made = result ->> 'made',
    claims = coalesce(result -> 'claims', '[]'),
    checked_text = result ->> 'checked_text',
    check_failed = result ->> 'check_failed',
    decisions = '{}',
    openings = case when full_draft or result ? 'openings' then coalesce(result -> 'openings', '{}') else openings end,
    instructions = coalesce(result -> 'instructions', instructions),
    lead_was_cut = coalesce((result ->> 'cut')::boolean, lead_was_cut),
    lead_version = case when full_draft then (result ->> 'lead_version')::bigint else lead_version end,
    brief_used = case when full_draft or result ->> 'made' = 'rewritten' then d.brief else brief_used end,
    changes_left = case when full_draft and not t.sample then private.ai_setting('changes_a_draft') else changes_left end,
    copied_at = null,
    writing = null,
    writing_since = null
  where id = d.id;
end $$;

-- The result of a claims check: {text, claims, checked: [paragraph ids]}. It
-- says something only about the text that was checked.
create function public.ai_save_claims(task_id uuid, result jsonb) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  t private.ai_tasks := private.end_task(task_id, 'done');
  d public.drafts;
begin
  select * into strict d from public.drafts x where x.id = t.lead_id for update;
  update public.drafts set
    claims = result -> 'claims',
    checked_text = result ->> 'text',
    check_failed = null,
    paragraphs = (
      select coalesce(jsonb_agg(case
        when exists (select 1 from jsonb_array_elements(result -> 'checked') c where c ->> 'id' = p ->> 'id' and c ->> 'text' = p ->> 'text')
        then p || '{"checked": true}' else p end order by place), '[]')
      from jsonb_array_elements(d.paragraphs) with ordinality list (p, place))
  where id = d.id;
  return true;
end $$;

-- What was read: {groups: {name: {column: value}}, flags: {...}}. A group is
-- one thing a person can enter. It is used only when it is still empty or was
-- not given by a person.
create function public.ai_save_reading(task_id uuid, result jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  t private.ai_tasks := private.end_task(task_id, 'done');
  l public.leads;
  now_row jsonb;
  patch jsonb := '{}';
  sources jsonb;
  entry record;
  given boolean;
begin
  -- In nobody's name: no person wrote these values.
  perform set_config('request.jwt.claim.sub', '', true);
  select * into strict l from public.leads x where x.id = t.lead_id for update;
  now_row := to_jsonb(l);
  sources := l.field_sources;
  for entry in select key, value from jsonb_each(result -> 'groups') loop
    if entry.key not in ('title', 'value', 'skills', 'client_name', 'client_company', 'client_country', 'client_email',
      'client_phone', 'client_signals', 'relationship', 'deadline', 'posted_at', 'deliverables_stated', 'timeline_stated')
      or (entry.key in ('client_email', 'client_phone') and l.marketplace is not null) then
      continue;
    end if;
    select not sources ? entry.key and bool_or(coalesce(now_row -> key, 'null') not in ('null', '""', '[]', '{}', 'false')) into given
    from jsonb_object_keys(entry.value) key;
    if given and entry.key not in ('title') then continue; end if;
    -- The first title is the first line of the text. It says so in its source.
    if entry.key = 'title' and not sources ? 'title' then continue; end if;
    patch := patch || entry.value;
    sources := sources || jsonb_build_object(entry.key, 'ai');
  end loop;
  l := jsonb_populate_record(l, patch);
  update public.leads x set
    title = l.title, value_minor = l.value_minor, value_currency = l.value_currency, budget_max_minor = l.budget_max_minor,
    budget_kind = l.budget_kind, skills = l.skills, client_name = l.client_name, client_company = l.client_company,
    client_country = l.client_country, client_email = l.client_email, client_phone = l.client_phone,
    client_signals = l.client_signals, relationship = l.relationship, deadline = l.deadline, posted_at = l.posted_at,
    deliverables_stated = l.deliverables_stated, timeline_stated = l.timeline_stated,
    flags = coalesce(result -> 'flags', '{}') || x.flags,
    doubts = case when patch ? 'value_currency' then array_remove(x.doubts, 'currency') else x.doubts end,
    needs_details = l.value_minor is null and l.skills = '{}',
    field_sources = sources, ai_read_at = now()
  where x.id = t.lead_id;
  return jsonb_build_object('changed', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(patch) key));
end $$;

revoke execute on function public.ai_state(uuid), public.ai_start(text, uuid, jsonb, boolean, boolean), public.ai_stop(uuid),
  public.ai_stopping(uuid), public.ai_log_request(uuid, jsonb), public.ai_fail(uuid, text), public.ai_save_draft(uuid, jsonb),
  public.ai_save_claims(uuid, jsonb), public.ai_save_reading(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.ai_state(uuid), public.ai_start(text, uuid, jsonb, boolean, boolean), public.ai_stop(uuid)
  to authenticated, service_role;
grant execute on function public.ai_stopping(uuid), public.ai_log_request(uuid, jsonb), public.ai_fail(uuid, text),
  public.ai_save_draft(uuid, jsonb), public.ai_save_claims(uuid, jsonb), public.ai_save_reading(uuid, jsonb) to service_role;

-- The starter set ------------------------------------------------------------

create function private.add_starters(workspace uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.templates (id, workspace_id, kind, name, body, length, tags, starter)
  select gen_random_uuid(), workspace, s.kind, s.name, s.body, s.length, s.tags, s.starter
  from (values
    ('reply', 'short', 'Short reply', E'Hi {{client.first_name}},\n\nYou need [[what the client needs, in their own words]].\n\nI would start with [[the first thing you would do]].\n\n[[One skill or result that fits this job]].\n\n[[One question that helps you begin]]?', 'short', '{}'::text[]),
    ('reply', 'standard', 'Standard reply', E'Hi {{client.first_name}},\n\nYou need [[what the client needs, in their own words]]. What matters most here is [[the result they are after]].\n\nThis is how I would do it:\n1. [[First step, and what they get from it]]\n2. [[Second step]]\n3. [[Last step, and how it is handed over]]\n\n[[One or two skills or results that fit this job]].\n\n[[One question, or one next step such as a short call]]?', 'standard', '{}'),
    ('reply', 'detailed', 'Detailed reply', E'Hi {{client.first_name}},\n\nYou need [[what the client needs, in their own words]]. The result you are after is [[the result]], and the hard part is [[the risk you see]].\n\nHow I would do it\n1. [[First step, and what they get from it]]\n2. [[Second step]]\n3. [[Third step]]\n4. [[Last step, and how it is handed over]]\n\nWork like this\n[[Two or three results that fit this job, with their real numbers]].\n\nWhat I need from you\n[[Access, texts or decisions you need to begin]].\n\n[[One next step, such as a short call this week]]?', 'detailed', '{}'),
    ('snippet', 'howIWork', 'How I work', 'I work in short steps. You see something working after each one, and we agree on the next step before I start it.', null, '{process}'),
    ('snippet', 'howPayment', 'How payment works', 'A deposit starts the work. The rest is split over the steps we agree on, so you pay for what you have seen.', null, '{payment}'),
    ('snippet', 'whatINeed', 'What I need to start', 'To start I need access to what exists today, the texts and pictures you want to use, and the name of one person who decides.', null, '{process}'),
    ('snippet', 'revisions', 'Revisions', 'Each step includes two rounds of changes. If you want more, I tell you the cost before I start.', null, '{process}'),
    ('snippet', 'whenICanStart', 'When I can start', 'I can start on [[date]] and expect the first result by [[date]].', null, '{timing}'),
    ('snippet', 'thanks', 'Thanks and next step', 'Thanks for reading. If this fits, send me a time for a short call and I will bring a plan for the first step.', null, '{closing}')
  ) s (kind, starter, name, body, length, tags)
  where not exists (
    select 1 from public.templates t where t.workspace_id = workspace and t.starter = s.starter and t.kind = s.kind
      and t.deleted_at is null and t.version = 1);
$$;

create function private.start_workspace() returns trigger
language plpgsql security definer set search_path = ''
as $$ begin perform private.add_starters(new.id); return null; end $$;
create trigger starters after insert on public.workspaces for each row execute function private.start_workspace();
select private.add_starters(w.id) from public.workspaces w;

-- "Restore starter set": adds what was deleted or changed as a fresh copy.
create function public.restore_starters(workspace uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not coalesce(private.can_manage(workspace), false) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  perform private.add_starters(workspace);
end $$;
revoke execute on function public.restore_starters(uuid) from public, anon;
grant execute on function public.restore_starters(uuid) to authenticated, service_role;

revoke execute on all functions in schema private from public, anon;
