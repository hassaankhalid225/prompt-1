-- Automations, approvals, "Done for you" and notices.
-- docs/prd/04_pipeline_clients_followups.md, sections 3.6 and 4.7 to 4.10.

-- The score is worked out on a device by packages/lead_engine and noted here,
-- so that an automation can start from it.
alter table public.leads
  add column score smallint check (score between 0 and 100),
  add column band text check (band in ('cold', 'mild', 'warm', 'hot'));

-- Leads with a lower score are dismissed. The level itself is in migration 8.
-- manual: nothing starts by itself. assisted: it prepares and asks.
-- autopilot: a sequence that was approved once starts without asking.
alter table public.autopilot add column dismiss_below smallint check (dismiss_below between 1 and 79);
grant update (level, dismiss_below) on public.autopilot to authenticated;

-- The kinds of notices a person does not want.
alter table public.accounts add column notices_off text[] not null default '{}' check (cardinality(notices_off) <= 20);
grant update (notices_off) on public.accounts to authenticated;

create function private.good_automation(trigger jsonb, conditions jsonb, steps jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(
    jsonb_typeof(trigger) = 'object' and trigger ->> 'kind' in (
      'leadCaptured', 'bandReached', 'belowLine', 'stageChanged', 'noReply', 'replied', 'taskOverdue', 'booked',
      'proposalAccepted', 'contractSigned', 'invoiceSent', 'invoicePaid', 'invoiceOverdue')
    and (not trigger ? 'days' or (trigger ->> 'days')::integer between 1 and 90)
    and jsonb_typeof(conditions) = 'array' and jsonb_array_length(conditions) <= 10
    and not exists (select 1 from jsonb_array_elements(conditions) c where not coalesce(
      c ->> 'field' in ('source', 'stage', 'band', 'country', 'direct', 'client', 'tag') and jsonb_typeof(c -> 'in') = 'array'
        and jsonb_array_length(c -> 'in') between 1 and 50, false))
    and jsonb_typeof(steps) = 'array' and jsonb_array_length(steps) between 1 and 20
    and not exists (select 1 from jsonb_array_elements(steps) s where not coalesce(case s ->> 'kind'
      when 'wait' then (s ->> 'days')::integer between 1 and 90
      when 'task' then char_length(btrim(s ->> 'title')) between 1 and 200 and (s ->> 'days')::integer between 0 and 90
      when 'notify' then char_length(btrim(s ->> 'text')) between 1 and 200
      when 'tag' then char_length(btrim(s ->> 'tag')) between 1 and 40
      when 'stage' then s ->> 'to' in ('contacted', 'proposalSent', 'negotiating')
      when 'sequence' then (s ->> 'sequence')::uuid is not null
      when 'onlyIf' then s ->> 'stage' in ('fresh', 'contacted', 'proposalSent', 'negotiating')
      when 'draft' then true
      when 'dismiss' then true
      else false end, false)), false)
$$;

create table public.automations (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  -- The key of one that ships with the app. Only its switch can change.
  built_in text,
  is_on boolean not null default false,
  -- "kind" and what must be the same, such as {"kind":"bandReached","band":"hot"}.
  "trigger" jsonb not null,
  conditions jsonb not null default '[]',
  steps jsonb not null,
  last_run_at timestamptz,
  failures smallint not null default 0,
  paused_for text check (paused_for in ('failing')),
  -- Which sequences it may start without asking: their id and a mark of the
  -- words that were approved.
  reviewed jsonb not null default '{}',
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, built_in),
  check (private.good_automation("trigger", conditions, steps))
);
create index automations_sync on public.automations (workspace_id, sync_id, id);

create table private.runs (
  id bigint generated always as identity primary key,
  automation_id uuid not null references public.automations on delete cascade,
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid references public.leads on delete cascade,
  client_id uuid references public.clients on delete cascade,
  task_id uuid references public.tasks on delete cascade,
  -- The event. The same one never starts an automation twice.
  cause text not null,
  position smallint not null default 0,
  next_at timestamptz not null default now(),
  state text not null default 'running' check (state in ('running', 'finished', 'stopped', 'failed')),
  problem text,
  created_at timestamptz not null default now(),
  unique (automation_id, cause)
);
create index runs_due on private.runs (next_at) where state = 'running';
create index runs_day on private.runs (workspace_id, created_at);
alter table private.runs enable row level security;

create table public.approvals (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in ('startSequence', 'draftProposal', 'contract', 'invoice', 'testimonial')),
  lead_id uuid,
  client_id uuid,
  -- The sequence, or the document that was prepared.
  subject_id uuid,
  title text not null default '' check (char_length(title) <= 200),
  automation_id uuid references public.automations on delete set null,
  made_by text not null default '' check (char_length(made_by) <= 60),
  state text not null default 'waiting' check (state in ('waiting', 'done', 'skipped', 'gone')),
  ends_at timestamptz not null default now() + interval '14 days',
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade,
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index approvals_sync on public.approvals (workspace_id, sync_id, id);
create unique index approvals_once on public.approvals (kind, coalesce(lead_id, client_id), coalesce(subject_id, '00000000-0000-0000-0000-000000000000'))
  where state = 'waiting';

create table public.activity (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  what text not null check (what in ('emailSent', 'taskMade', 'tagged', 'moved', 'dismissed', 'asked', 'sequenceStarted',
    'followUpsStopped', 'followUpsFinished', 'notified', 'failed', 'booked', 'documentMade', 'documentSent')),
  -- Names for the line, such as the subject or the stage. Never the words of
  -- a received message.
  facts jsonb not null default '{}',
  by_kind text not null check (by_kind in ('automation', 'sequence', 'app')),
  by_name text not null default '',
  lead_id uuid references public.leads on delete set null,
  client_id uuid references public.clients on delete set null,
  undo jsonb,
  undone_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index activity_sync on public.activity (workspace_id, sync_id, id);

create table public.notices (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  kind text not null check (kind in ('words', 'replied', 'approval', 'bounced', 'automation', 'booked', 'document', 'paid')),
  words text not null default '' check (char_length(words) <= 300),
  lead_id uuid references public.leads on delete cascade,
  client_id uuid references public.clients on delete cascade,
  read_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index notices_sync on public.notices (workspace_id, sync_id, id);

-- Triggers and access ----------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['automations', 'approvals', 'activity', 'notices'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['automations', 'approvals', 'activity'] loop
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
  end loop;
end $$;
create trigger history after update on public.automations for each row execute function private.keep_history();

create policy add on public.automations for insert to authenticated with check (private.can_manage(workspace_id));
create policy change on public.automations for update to authenticated
  using (private.can_manage(workspace_id)) with check (private.can_manage(workspace_id));
grant insert (id, workspace_id, name, is_on, "trigger", conditions, steps) on public.automations to authenticated;
grant update (name, is_on, "trigger", conditions, steps, deleted_at) on public.automations to authenticated;

create policy change on public.approvals for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));
grant update (state) on public.approvals to authenticated;

create policy read on public.notices for select to authenticated using (account_id = (select auth.uid()) and private.can_read(workspace_id));
create policy change on public.notices for update to authenticated
  using (account_id = (select auth.uid())) with check (account_id = (select auth.uid()));
grant update (read_at) on public.notices to authenticated;

create function private.guard_automation() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then return new; end if;
  if new.built_in is not null then
    if tg_op = 'UPDATE' and (new.name, new."trigger", new.conditions, new.steps, new.deleted_at)
      is distinct from (old.name, old."trigger", old.conditions, old.steps, old.deleted_at) then
      raise exception 'built_in' using errcode = 'check_violation';
    end if;
  else
    if exists (select 1 from jsonb_array_elements(new.steps) s where s ->> 'kind' in ('draft', 'dismiss')) then
      raise exception 'built_in' using errcode = 'check_violation';
    end if;
    if exists (select 1 from jsonb_array_elements(new.steps) s where s ->> 'kind' = 'sequence' and not exists (
      select 1 from public.sequences q where q.id = (s ->> 'sequence')::uuid and q.workspace_id = new.workspace_id)) then
      raise exception 'no_sequence' using errcode = 'check_violation';
    end if;
    if new.is_on and coalesce(public.current_plan(new.workspace_id), 'free') = 'free' then
      raise exception 'plan' using errcode = 'check_violation';
    end if;
    if new.is_on and (tg_op = 'INSERT' or not old.is_on) and (select count(*) from public.automations a
      where a.workspace_id = new.workspace_id and a.built_in is null and a.is_on and a.deleted_at is null) >= 50 then
      raise exception 'too_many' using errcode = 'check_violation';
    end if;
  end if;
  if new.is_on and tg_op = 'UPDATE' and not old.is_on then
    new.failures := 0;
    new.paused_for := null;
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.automations for each row execute function private.guard_automation();

create function private.guard_approval() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is not null and old.state <> 'waiting' and new.state = 'waiting' then
    raise exception 'decided' using errcode = 'check_violation';
  end if;
  if auth.uid() is not null and new.state = 'gone' and old.state <> 'gone' and current_setting('tapish.server', true) is distinct from 'on' then
    raise exception 'value' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before update on public.approvals for each row execute function private.guard_approval();

create or replace function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates',
  'clients', 'contacts', 'tasks', 'messages', 'suppressions', 'sequences', 'enrolments',
  'automations', 'approvals', 'activity', 'notices'), false) $$;

do $$
declare
  source text := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed text := replace(source, '''enrolments'')', '''enrolments'', ''automations'', ''approvals'', ''activity'', ''notices'')');
begin
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;

-- Writing down what happened -----------------------------------------------------

create function private.did(workspace uuid, what text, facts jsonb, by_kind text, by_name text, lead uuid, client uuid, undo jsonb default null)
returns void
language sql security definer set search_path = ''
as $$
  insert into public.activity (workspace_id, what, facts, by_kind, by_name, lead_id, client_id, undo)
  values (workspace, what, jsonb_strip_nulls(facts), by_kind, by_name, lead, client, undo)
$$;

-- A notice for everyone who works in the workspace and wants that kind.
create function private.tell(workspace uuid, kind text, words text, lead uuid, client uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.notices (workspace_id, account_id, kind, words, lead_id, client_id)
  select workspace, a.id, kind, left(words, 300), lead, client
  from public.memberships m join public.accounts a on a.id = m.account_id
  where m.workspace_id = workspace and m.state = 'active' and m.role <> 'viewer' and not kind = any (a.notices_off)
$$;

-- Starting ------------------------------------------------------------------------

-- Starts every automation that waits for this event. What an automation does
-- starts no other one.
create function private.fire(event text, workspace uuid, lead uuid, client uuid, task uuid, cause text, facts jsonb, only_one uuid default null) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if current_setting('tapish.automation', true) = 'on' then return; end if;
  if not exists (select 1 from public.autopilot p where p.workspace_id = workspace and p.level <> 'manual' and p.paused_at is null) then return; end if;
  if (select count(*) from private.runs r where r.workspace_id = workspace and r.created_at > now() - interval '1 day') >= 200 then return; end if;
  insert into private.runs (automation_id, workspace_id, lead_id, client_id, task_id, cause)
  select a.id, workspace, lead, client, task, event || ':' || cause
  from public.automations a
  where a.workspace_id = workspace and a.is_on and a.deleted_at is null and a."trigger" ->> 'kind' = event
    and facts @> (a."trigger" - 'kind' - 'days')
    -- The ones with a number of days start each at their own time.
    and (only_one is null or a.id = only_one)
    and (a.built_in is not null or coalesce(public.current_plan(workspace), 'free') <> 'free')
  on conflict do nothing;
end $$;

create function private.lead_moved() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  line smallint;
begin
  if tg_op = 'INSERT' then
    if new.source <> 'import' then
      perform private.fire('leadCaptured', new.workspace_id, new.id, new.client_id, null, new.id::text, jsonb_build_object('source', new.source));
    end if;
    return null;
  end if;
  if new.deleted_at is not null then
    if old.deleted_at is null then perform private.end_approvals(new.id, null); end if;
    return null;
  end if;
  if new.stage is distinct from old.stage then
    if new.stage in ('won', 'lost', 'dismissed') then perform private.end_approvals(new.id, null); end if;
    perform private.fire('stageChanged', new.workspace_id, new.id, new.client_id, null, new.id || ':' || new.stage || ':' || new.version,
      jsonb_build_object('from', old.stage, 'to', new.stage));
  end if;
  if new.stage in ('won', 'lost', 'dismissed') then return null; end if;
  if new.band is distinct from old.band and new.band is not null then
    -- Once for each band: a score that goes up and down does not ask again.
    perform private.fire('bandReached', new.workspace_id, new.id, new.client_id, null, new.id || ':' || new.band, jsonb_build_object('band', new.band));
  end if;
  if new.score is distinct from old.score and new.stage = 'fresh' then
    select a.dismiss_below into line from public.autopilot a where a.workspace_id = new.workspace_id;
    if new.score < line then
      perform private.fire('belowLine', new.workspace_id, new.id, new.client_id, null, new.id::text, '{}');
    end if;
  end if;
  return null;
end $$;

create function private.end_approvals(lead uuid, client uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform set_config('tapish.server', 'on', true);
  update public.approvals a set state = 'gone' where (a.lead_id = lead or a.client_id = client) and a.state = 'waiting';
  perform set_config('tapish.server', 'off', true);
end $$;
create trigger automations after insert or update on public.leads for each row execute function private.lead_moved();

create function private.message_moved() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  who text := coalesce(nullif(new.other_name, ''), new.other_email, '');
begin
  if tg_op = 'INSERT' and (new.direction = 'loggedIn' or new.direction = 'in' and not new.automatic_reply and not new.junk) then
    perform private.fire('replied', new.workspace_id, new.lead_id, new.client_id, null, new.id::text, '{}');
    if new.direction = 'in' then perform private.tell(new.workspace_id, 'replied', who, new.lead_id, new.client_id); end if;
  elsif new.status = 'review' and (tg_op = 'INSERT' or old.status <> 'review') and new.asks is not null then
    if tg_op = 'INSERT' then perform private.tell(new.workspace_id, 'approval', new.subject, new.lead_id, new.client_id); end if;
  elsif tg_op = 'UPDATE' and new.status is distinct from old.status then
    if new.status = 'sent' and new.how = 'sequence' then
      perform private.did(new.workspace_id, 'emailSent', jsonb_build_object('title', new.subject, 'name', who), 'sequence',
        coalesce(new.sequence_name, ''), new.lead_id, new.client_id);
    elsif new.status = 'bounced' then
      perform private.tell(new.workspace_id, 'bounced', who, new.lead_id, new.client_id);
    end if;
  end if;
  return null;
end $$;
create trigger automations after insert or update of status on public.messages for each row execute function private.message_moved();

create function private.enrolment_ended() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.state = 'finished' or new.state = 'stopped' and new.reason not in ('removed', 'moved') then
    perform private.did(new.workspace_id, case new.state when 'finished' then 'followUpsFinished' else 'followUpsStopped' end,
      jsonb_build_object('title', new.name, 'name', new.person, 'reason', new.reason), 'sequence', new.name, new.lead_id, new.client_id);
  end if;
  return null;
end $$;
create trigger activity after update of state on public.enrolments for each row when (new.state is distinct from old.state)
  execute function private.enrolment_ended();

-- A sequence that a person started answers the question to start it, and
-- counts as the approval of its words for that automation.
create function private.enrolment_started() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  asked public.approvals;
begin
  for asked in update public.approvals a set state = 'done'
    where a.state = 'waiting' and a.kind = 'startSequence' and (a.lead_id = new.lead_id or a.client_id = new.client_id) returning * loop
    if asked.automation_id is not null and asked.subject_id = new.sequence_id and auth.uid() is not null and private.can_manage(new.workspace_id) then
      update public.automations u set reviewed = u.reviewed || jsonb_build_object(new.sequence_id::text,
        (select md5(q.steps::text) from public.sequences q where q.id = new.sequence_id)) where u.id = asked.automation_id;
    end if;
  end loop;
  return null;
end $$;
create trigger started after insert on public.enrolments for each row execute function private.enrolment_started();

-- The device tells the scores it worked out. Only open leads that it may edit.
create function public.note_scores(workspace uuid, scores jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not coalesce(private.can_edit(workspace), false) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  update public.leads l set score = (s ->> 'score')::smallint, band = s ->> 'band'
  from jsonb_array_elements(scores) s
  where l.id = (s ->> 'id')::uuid and l.workspace_id = workspace and l.deleted_at is null and l.stage not in ('won', 'lost', 'dismissed')
    and (l.score, l.band) is distinct from ((s ->> 'score')::smallint, s ->> 'band');
end $$;

-- Running ---------------------------------------------------------------------------

create function private.meets(conditions jsonb, lead public.leads, client public.clients) returns boolean
language sql stable security definer set search_path = ''
as $$
  select not exists (select 1 from jsonb_array_elements(conditions) c where not coalesce(case c ->> 'field'
    when 'source' then c -> 'in' ? lead.source
    when 'stage' then c -> 'in' ? lead.stage
    when 'band' then c -> 'in' ? lead.band
    when 'country' then c -> 'in' ? coalesce(client.country::text, lead.client_country::text)
    when 'direct' then c -> 'in' ? case when coalesce(lead.marketplace, client.marketplace) is null then 'yes' else 'no' end
    when 'client' then c -> 'in' ? case when client.id is null then 'new' else 'returning' end
    when 'tag' then coalesce(lead.tags, '{}') || coalesce(client.tags, '{}') && array(select jsonb_array_elements_text(c -> 'in'))
    end, false))
$$;

create function private.run_automations(moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  r private.runs;
  a public.automations;
  l public.leads;
  c public.clients;
  q public.sequences;
  rules public.autopilot;
  step jsonb;
  facts jsonb;
  words text;
  made uuid;
  address text;
  person text;
  sender uuid;
  answer jsonb;
  ran integer := 0;
begin
  -- What comes with time: nobody answered, or a task is late. Only what became
  -- so in the last two days, so that a new automation does not go through old
  -- leads at once.
  perform private.fire('noReply', x.workspace_id, x.lead_id, null, null, x.message::text, '{}', x.automation)
  from (
    select u.workspace_id, u.id as automation, m.lead_id, m.id as message
    from public.automations u
    join lateral (
      select distinct on (m.lead_id) m.* from public.messages m join public.leads o on o.id = m.lead_id
      where m.workspace_id = u.workspace_id and o.deleted_at is null and o.stage in ('contacted', 'proposalSent', 'negotiating')
        and m.status in ('sent', 'delivered', 'received', 'logged') and not m.automatic_reply
      order by m.lead_id, m.happened_at desc) m on true
    where u.is_on and u.deleted_at is null and u."trigger" ->> 'kind' = 'noReply' and m.direction in ('out', 'loggedOut')
      and m.happened_at <= moment - make_interval(days => (u."trigger" ->> 'days')::integer)
      and m.happened_at > moment - make_interval(days => (u."trigger" ->> 'days')::integer + 2)
  ) x;
  perform private.fire('taskOverdue', t.workspace_id, t.lead_id, coalesce(t.client_id, o.client_id), t.id, t.id || ':' || t.due_on, '{}', u.id)
  from public.automations u
  join public.workspaces w on w.id = u.workspace_id
  join public.tasks t on t.workspace_id = u.workspace_id and t.deleted_at is null and t.done_at is null
  left join public.leads o on o.id = t.lead_id
  where u.is_on and u.deleted_at is null and u."trigger" ->> 'kind' = 'taskOverdue'
    and t.due_on + (u."trigger" ->> 'days')::integer <= (moment at time zone w.time_zone)::date
    and t.due_on + (u."trigger" ->> 'days')::integer > (moment at time zone w.time_zone)::date - 2;

  perform set_config('tapish.server', 'on', true);
  update public.approvals p set state = 'gone' where p.state = 'waiting' and p.ends_at < moment;
  perform set_config('tapish.server', 'off', true);
  delete from private.runs x where x.created_at < moment - interval '90 days' and x.state <> 'running';

  perform set_config('tapish.automation', 'on', true);
  for r in select x.* from private.runs x join public.autopilot p on p.workspace_id = x.workspace_id and p.paused_at is null and p.level <> 'manual'
    where x.state = 'running' and x.next_at <= moment order by x.id limit 200 for update of x skip locked
  loop
    ran := ran + 1;
    select * into a from public.automations where id = r.automation_id;
    if not a.is_on or a.deleted_at is not null then
      update private.runs set state = 'stopped', problem = 'off' where id = r.id;
      continue;
    end if;
    l := null; c := null;
    select * into l from public.leads where id = r.lead_id and deleted_at is null;
    select * into c from public.clients where id = coalesce(r.client_id, l.client_id) and deleted_at is null;
    if r.lead_id is not null and l.id is null then
      update private.runs set state = 'stopped', problem = 'recordDeleted' where id = r.id;
      continue;
    end if;
    if r.position = 0 and not private.meets(a.conditions, l, c) then
      update private.runs set state = 'stopped', problem = 'conditions' where id = r.id;
      continue;
    end if;
    select * into rules from public.autopilot where workspace_id = r.workspace_id;
    -- What it makes belongs to the person who made it, or to the owner.
    sender := coalesce(
      (select m.account_id from public.memberships m where m.workspace_id = r.workspace_id and m.account_id = a.created_by and m.state = 'active'),
      (select m.account_id from public.memberships m where m.workspace_id = r.workspace_id and m.role = 'owner' and m.state = 'active' limit 1));
    begin
      person := coalesce(l.client_name, (select k.name from public.contacts k where k.client_id = c.id and k.deleted_at is null order by k.is_primary desc, k.created_at limit 1), c.name, '');
      address := lower(coalesce(l.client_email, (select k.email from public.contacts k where k.client_id = c.id and k.email is not null and k.deleted_at is null
        order by k.is_primary desc, k.created_at limit 1)));
      facts := private.values_for(r.workspace_id, l.id, c.id, person, sender) || jsonb_build_object('lead.title', coalesce(private.plain_name(l.title), ''));
      while r.position < jsonb_array_length(a.steps) loop
        step := a.steps -> r.position::integer;
        r.position := r.position + 1;
        case step ->> 'kind'
        when 'wait' then
          r.next_at := moment + make_interval(days => (step ->> 'days')::integer);
          exit;
        when 'onlyIf' then
          if l.stage is distinct from step ->> 'stage' then r.position := 32000; end if;
        when 'task' then
          made := gen_random_uuid();
          words := left(private.fill(step ->> 'title', facts), 200);
          insert into public.tasks (id, workspace_id, title, lead_id, client_id, due_on, created_by)
          values (made, r.workspace_id, words, l.id, case when l.id is null then c.id end,
            (moment at time zone (select w.time_zone from public.workspaces w where w.id = r.workspace_id))::date + (step ->> 'days')::integer, sender);
          perform private.did(r.workspace_id, 'taskMade', jsonb_build_object('title', words), 'automation', a.name, l.id, c.id, jsonb_build_object('task', made));
        when 'notify' then
          perform private.tell(r.workspace_id, 'words', private.fill(step ->> 'text', facts), l.id, c.id);
        when 'tag' then
          if l.id is not null and not (step ->> 'tag') = any (l.tags) and cardinality(l.tags) < 20 then
            update public.leads x set tags = x.tags || array[step ->> 'tag'] where x.id = l.id returning * into l;
            perform private.did(r.workspace_id, 'tagged', jsonb_build_object('title', l.title, 'tag', step ->> 'tag'), 'automation', a.name, l.id, c.id,
              jsonb_build_object('tag', step ->> 'tag'));
          end if;
        when 'stage' then
          if l.stage in ('fresh', 'contacted', 'proposalSent', 'negotiating') and l.stage <> step ->> 'to' then
            words := l.stage;
            update public.leads x set stage = step ->> 'to', stage_at = moment where x.id = l.id returning * into l;
            perform private.did(r.workspace_id, 'moved', jsonb_build_object('title', l.title, 'stage', l.stage), 'automation', a.name, l.id, c.id,
              jsonb_build_object('stage', words, 'from', l.stage));
          end if;
        when 'dismiss' then
          if l.stage = 'fresh' then
            update public.leads x set stage = 'dismissed', stage_at = moment where x.id = l.id returning * into l;
            perform private.did(r.workspace_id, 'dismissed', jsonb_build_object('title', l.title, 'score', l.score), 'automation', a.name, l.id, c.id,
              '{"stage":"fresh","from":"dismissed"}');
          end if;
        when 'draft' then
          if l.stage = 'fresh' and coalesce(not l.no_ai, true) and not exists (select 1 from public.drafts d where d.id = l.id and d.deleted_at is null) then
            insert into public.approvals (workspace_id, kind, lead_id, title, automation_id, made_by)
            values (r.workspace_id, 'draftProposal', l.id, l.title, a.id, a.name) on conflict do nothing;
          end if;
        when 'sequence' then
          select * into q from public.sequences where id = (step ->> 'sequence')::uuid and deleted_at is null and is_on;
          if q.id is not null and address is not null and private.is_marketplace(l.id, c.id) is null
            and not exists (select 1 from public.enrolments e where (e.lead_id = l.id or l.id is null and e.client_id = c.id) and e.state in ('running', 'review', 'paused')) then
            answer := null;
            if rules.level = 'autopilot' and coalesce(public.current_plan(r.workspace_id), 'free') <> 'free'
              and a.reviewed ->> q.id::text = md5(q.steps::text) then
              answer := private.begin_sequence(r.workspace_id, q.id, l.id, case when l.id is null then c.id end, address, person, sender, '{}', moment);
              if answer ? 'ok' then
                perform private.did(r.workspace_id, 'sequenceStarted', jsonb_build_object('title', q.name, 'name', person), 'automation', a.name, l.id, c.id);
              end if;
            end if;
            if not coalesce(answer ? 'ok', false) then
              insert into public.approvals (workspace_id, kind, lead_id, client_id, subject_id, title, automation_id, made_by)
              values (r.workspace_id, 'startSequence', l.id, case when l.id is null then c.id end, q.id, q.name, a.id, a.name) on conflict do nothing;
              if found then
                perform private.did(r.workspace_id, 'asked', jsonb_build_object('title', q.name, 'name', person), 'automation', a.name, l.id, c.id);
                perform private.tell(r.workspace_id, 'approval', q.name, l.id, c.id);
              end if;
            end if;
          end if;
        end case;
      end loop;
      update private.runs set position = least(r.position, 32000), next_at = r.next_at,
        state = case when r.position >= jsonb_array_length(a.steps) then 'finished' else 'running' end where id = r.id;
      update public.automations set last_run_at = moment, failures = 0 where id = a.id;
    exception when others then
      update private.runs set state = 'failed', problem = left(sqlerrm, 200) where id = r.id;
      update public.automations set last_run_at = moment, failures = failures + 1,
        is_on = is_on and failures < 4, paused_for = case when failures >= 4 then 'failing' else paused_for end where id = a.id returning * into a;
      perform private.did(r.workspace_id, 'failed', jsonb_build_object('title', a.name), 'automation', a.name, l.id, c.id);
      if a.paused_for is not null then perform private.tell(r.workspace_id, 'automation', a.name, null, null); end if;
    end;
  end loop;
  perform set_config('tapish.automation', 'off', true);
  return ran;
end $$;

-- Takes back one thing the app did, when nobody changed it since.
create function public.undo_activity(entry uuid) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  d public.activity;
  done integer := 0;
begin
  select * into d from public.activity where id = entry for update;
  if d.id is null or not coalesce(private.can_edit(d.workspace_id), false) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if d.undo is null or d.undone_at is not null then return false; end if;
  perform set_config('tapish.automation', 'on', true);
  if d.undo ? 'stage' then
    update public.leads l set stage = d.undo ->> 'stage', stage_at = now() where l.id = d.lead_id and l.stage = d.undo ->> 'from' and l.deleted_at is null;
  elsif d.undo ? 'tag' then
    update public.leads l set tags = array_remove(l.tags, d.undo ->> 'tag') where l.id = d.lead_id and d.undo ->> 'tag' = any (l.tags) and l.deleted_at is null;
  elsif d.undo ? 'task' then
    update public.tasks t set deleted_at = now() where t.id = (d.undo ->> 'task')::uuid and t.done_at is null and t.deleted_at is null;
  end if;
  get diagnostics done = row_count;
  perform set_config('tapish.automation', 'off', true);
  if done = 0 then return false; end if;
  update public.activity set undone_at = now() where id = entry;
  return true;
end $$;

-- What ships with the app -------------------------------------------------------------

create function private.add_automations(workspace uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.automations (id, workspace_id, name, built_in, is_on, "trigger", steps)
  select gen_random_uuid(), workspace, s.name, s.key, true, s.starts::jsonb, s.steps
  from (values
    ('draftProposal', 'Draft a proposal for hot leads', '{"kind":"bandReached","band":"hot"}', '[{"id":"1","kind":"draft"}]'::jsonb),
    ('tellHot', 'Tell me when a lead is hot', '{"kind":"bandReached","band":"hot"}', '[{"id":"1","kind":"notify","text":"{{lead.title}} is hot"}]'),
    ('dismissBelow', 'Dismiss leads below my line', '{"kind":"belowLine"}', '[{"id":"1","kind":"dismiss"}]'),
    ('followProposal', 'Follow up after a proposal', '{"kind":"stageChanged","to":"proposalSent"}',
      (select jsonb_build_array(jsonb_build_object('id', '1', 'kind', 'sequence', 'sequence', q.id)) from public.sequences q
        where q.workspace_id = workspace and q.starter = 'afterProposal' and q.deleted_at is null limit 1))
  ) s (key, name, starts, steps)
  where s.steps is not null
  on conflict (workspace_id, built_in) do nothing;
$$;

create or replace function private.start_workspace() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.add_starters(new.id);
  perform private.start_mail(new.id);
  perform private.add_mail_starters(new.id);
  perform private.add_automations(new.id);
  return null;
end $$;
select private.add_automations(w.id) from public.workspaces w;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('automations', '* * * * *', 'select private.run_automations()');
  end if;
end $$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.did(uuid, text, jsonb, text, text, uuid, uuid, jsonb), private.tell(uuid, text, text, uuid, uuid),
  private.fire(text, uuid, uuid, uuid, uuid, text, jsonb, uuid), private.end_approvals(uuid, uuid), private.run_automations(timestamptz),
  private.add_automations(uuid), private.meets(jsonb, public.leads, public.clients) from authenticated;
revoke execute on function public.note_scores(uuid, jsonb), public.undo_activity(uuid) from public, anon;
grant execute on function public.note_scores(uuid, jsonb), public.undo_activity(uuid) to authenticated, service_role;
grant execute on function private.good_automation(jsonb, jsonb, jsonb) to authenticated, service_role;
