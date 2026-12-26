-- Clients, the people at them, tasks, and how a lead ends.
--
-- Sections 4.2 to 4.4 of docs/prd/04_pipeline_clients_followups.md. All of it
-- can be made and changed offline, so it goes through push_changes and
-- pull_changes like leads.

-- How a workspace uses its pipeline ------------------------------------------

alter table public.workspaces
  -- A lead is quiet after so many days without activity.
  add column quiet_days smallint not null default 7 check (quiet_days between 1 and 60),
  add column moves_leads boolean not null default true,
  -- The chance to win of an open stage, in percent. Nothing is assumed.
  add column stage_chances jsonb not null default '{}'
    check (jsonb_typeof(stage_chances) = 'object' and pg_column_size(stage_chances) <= 500),
  -- Reasons in the person's own words, beside the built-in ones.
  add column lost_reasons text[] not null default '{}' check (cardinality(lost_reasons) <= 15);
grant update (quiet_days, moves_leads, stage_chances, lost_reasons) on public.workspaces to authenticated;

-- Clients --------------------------------------------------------------------

create table public.clients (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  kind text not null default 'company' check (kind in ('company', 'individual')),
  company text not null default '' check (char_length(company) <= 120),
  country public.country_code,
  time_zone text check (time_zone is null or private.is_time_zone(time_zone)),
  currency public.currency_code,
  -- Defaults for new documents.
  payment_days smallint check (payment_days between 0 and 365),
  pay_method text check (pay_method in ('bank', 'paypal', 'wise', 'payoneer', 'link', 'cash', 'marketplace', 'other')),
  payment_notes text not null default '' check (char_length(payment_notes) <= 500),
  hourly_minor bigint check (hourly_minor >= 0),
  hourly_currency public.currency_code,
  address text not null default '' check (char_length(address) <= 500),
  tax_id text check (char_length(tax_id) <= 40),
  tags text[] not null default '{}' check (cardinality(tags) <= 20),
  -- Null: they work together directly.
  marketplace text check (char_length(marketplace) between 1 and 60),
  -- The lead it was won from. Where a client came from is a fact.
  won_from uuid,
  do_not_contact_at timestamptz,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id),
  check ((hourly_minor is null) = (hourly_currency is null)),
  foreign key (workspace_id, won_from) references public.leads (workspace_id, id) on delete set null (won_from)
);
create index clients_sync on public.clients (workspace_id, sync_id, id);
create index clients_lead on public.clients (workspace_id, won_from);

create table public.contacts (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  client_id uuid not null,
  name text not null check (char_length(btrim(name)) between 1 and 120),
  role text not null default '' check (char_length(role) <= 60),
  email text check (char_length(email) <= 254 and email = lower(btrim(email)) and email like '%_@_%'),
  phone text check (char_length(phone) <= 40),
  -- The one whom an email or a document goes to first.
  is_primary boolean not null default false,
  gets_invoices boolean not null default false,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id),
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index contacts_sync on public.contacts (workspace_id, sync_id, id);
create index contacts_client on public.contacts (workspace_id, client_id);
create index contacts_email on public.contacts (workspace_id, email);

-- How a lead goes on ---------------------------------------------------------

alter table public.leads
  add column stage_at timestamptz not null default now(),
  add column client_id uuid,
  add column snoozed_until timestamptz,
  add column closed_at timestamptz,
  -- What it was won for. Empty means the value of the lead.
  add column won_minor bigint check (won_minor >= 0),
  add column won_currency public.currency_code,
  -- One of the built-in reasons, or the workspace's own words.
  add column lost_reason text check (char_length(btrim(lost_reason)) between 1 and 40),
  add column close_note text not null default '' check (char_length(close_note) <= 500),
  add check ((won_minor is null) = (won_currency is null)),
  add foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete set null (client_id);
create index leads_client on public.leads (workspace_id, client_id);
update public.leads set stage_at = created_at;
grant insert (client_id) on public.leads to authenticated;
grant update (stage_at, closed_at, client_id, snoozed_until, won_minor, won_currency, lost_reason, close_note) on public.leads to authenticated;

-- A device says when a lead came into its stage: it may have been offline then.
-- It cannot say so without changing the stage, and not for a time to come.
-- What a lost or won lead said about its end goes when it is opened again;
-- the history keeps it.
create function private.follow_stage() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.stage is not distinct from old.stage then
    new.stage_at := old.stage_at;
    new.closed_at := old.closed_at;
    return new;
  end if;
  new.stage_at := case when new.stage_at is distinct from old.stage_at then least(new.stage_at, now()) else now() end;
  new.closed_at := case when new.stage in ('won', 'lost', 'dismissed') then new.stage_at end;
  if new.stage <> 'won' then
    new.won_minor := null;
    new.won_currency := null;
  end if;
  if new.stage <> 'lost' then new.lost_reason := null; end if;
  if new.stage not in ('won', 'lost') then new.close_note := ''; end if;
  return new;
end $$;
-- Before "stamp" and "versions", which note what changed.
create trigger follow_stage before update of stage, stage_at, closed_at on public.leads
  for each row execute function private.follow_stage();

-- A note is on a lead or on a client.
alter table public.notes
  alter column lead_id drop not null,
  add column client_id uuid,
  add check (num_nonnulls(lead_id, client_id) = 1),
  add foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade;
create index notes_client on public.notes (workspace_id, client_id);
grant insert (client_id) on public.notes to authenticated;

-- Tasks ----------------------------------------------------------------------

create table public.tasks (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 200),
  notes text not null default '' check (char_length(notes) <= 2000),
  lead_id uuid,
  client_id uuid,
  -- A day, and a time of that day where the task was set.
  due_on date,
  due_at time,
  time_zone text check (time_zone is null or private.is_time_zone(time_zone)),
  repeats text check (repeats in ('day', 'weekday', 'week', 'twoWeeks', 'month', 'year')),
  repeat_until date,
  -- The first day of a series. The later ones are counted from it.
  series_start date,
  -- What happens next on its lead. One open task of a lead has the mark.
  next_step boolean not null default false,
  kind text not null default 'task' check (kind in (
    'task', 'review', 'booking', 'marketplace', 'emailProblem')),
  done_at timestamptz,
  done_by uuid references public.accounts on delete set null,
  -- Closed without being done: "leadLost".
  cancelled text check (cancelled in ('leadLost')),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id),
  check (num_nonnulls(lead_id, client_id) <= 1),
  check (due_at is null or (due_on is not null and time_zone is not null)),
  check (repeats is null or (due_on is not null and series_start is not null)),
  check (not next_step or lead_id is not null),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade,
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index tasks_sync on public.tasks (workspace_id, sync_id, id);
create index tasks_lead on public.tasks (workspace_id, lead_id) where deleted_at is null and done_at is null;

create function private.follow_task() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.done_at is null then
    new.done_by := null;
    new.cancelled := null;
  else
    if tg_op = 'INSERT' or old.done_at is null then new.done_by := auth.uid(); end if;
    new.next_step := false;
  end if;
  if new.deleted_at is not null then new.next_step := false; end if;
  -- The mark goes to the task that got it last.
  if new.next_step and (tg_op = 'INSERT' or not old.next_step) then
    update public.tasks t set next_step = false
    where t.workspace_id = new.workspace_id and t.lead_id = new.lead_id and t.id <> new.id and t.next_step;
  end if;
  return new;
end $$;
create trigger follow_task before insert or update on public.tasks
  for each row execute function private.follow_task();

-- The same treatment as every synced table -----------------------------------

do $$
declare t text;
begin
  foreach t in array array['clients', 'contacts', 'tasks'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger history after update on public.%I for each row execute function private.keep_history()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('create policy add on public.%I for insert to authenticated with check (private.can_edit(workspace_id))', t);
    execute format('create policy change on public.%I for update to authenticated
      using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;

grant insert (id, workspace_id, name, kind, company, country, time_zone, currency, payment_days, pay_method, payment_notes, hourly_minor,
  hourly_currency, address, tax_id, tags, marketplace, won_from) on public.clients to authenticated;
grant update (name, kind, company, country, time_zone, currency, payment_days, pay_method, payment_notes, hourly_minor, hourly_currency,
  address, tax_id, tags, marketplace, do_not_contact_at, archived_at, deleted_at) on public.clients to authenticated;
grant insert (id, workspace_id, client_id, name, role, email, phone, is_primary, gets_invoices) on public.contacts to authenticated;
grant update (name, role, email, phone, is_primary, gets_invoices, deleted_at) on public.contacts to authenticated;
grant insert (id, workspace_id, title, notes, lead_id, client_id, due_on, due_at, time_zone, repeats, repeat_until,
  series_start, next_step) on public.tasks to authenticated;
grant update (title, notes, lead_id, client_id, due_on, due_at, time_zone, repeats, repeat_until, series_start,
  next_step, done_at, cancelled, deleted_at) on public.tasks to authenticated;

-- A client that came from a marketplace stays one, and only an owner or an
-- admin deletes a client or lets a person be written to again.
create function private.guard_client() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    if new.won_from is not null then
      new.marketplace := (select l.marketplace from public.leads l
        where l.workspace_id = new.workspace_id and l.id = new.won_from);
    end if;
    return new;
  end if;
  if new.marketplace is distinct from old.marketplace and old.won_from is not null and old.marketplace is not null then
    raise exception 'marketplace_fixed' using errcode = 'check_violation';
  end if;
  if new.deleted_at is not null and old.deleted_at is null and exists (
    select from public.leads l where l.workspace_id = new.workspace_id and l.client_id = new.id and l.deleted_at is null) then
    raise exception 'client_in_use' using errcode = 'check_violation';
  end if;
  if current_user = 'authenticated' and not private.can_manage(new.workspace_id) and (
    (new.deleted_at is not null and old.deleted_at is null and old.created_by is distinct from auth.uid())
    or (new.do_not_contact_at is null and old.do_not_contact_at is not null
      and old.do_not_contact_at < now() - interval '1 minute')) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.clients
  for each row execute function private.guard_client();

alter table public.conflicts drop constraint conflicts_record_table_check;
alter table public.conflicts add constraint conflicts_record_table_check
  check (record_table in ('leads', 'notes', 'clients', 'contacts', 'tasks'));

-- As before, and nobody is told about a mark that moves by itself.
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
    'deliverables_stated', 'marketplace_from', 'client_signals', 'budget_kind', 'budget_max_minor', 'posted_at', 'no_ai',
    'stage_at', 'closed_at', 'snoozed_until', 'client_id', 'close_note', 'won_minor', 'won_currency', 'lost_reason', 'next_step', 'series_start',
    'time_zone', 'is_primary', 'gets_invoices', 'done_at', 'cancelled', 'archived_at', 'do_not_contact_at',
    'hourly_minor', 'hourly_currency') then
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

create or replace function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates',
  'clients', 'contacts', 'tasks'), false) $$;

revoke execute on function private.follow_stage(), private.follow_task(), private.guard_client() from public, anon, authenticated;
