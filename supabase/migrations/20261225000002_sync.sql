-- Offline changes: what a device sends, what it gets back, and the first two
-- records that can be made and edited offline, leads and notes.
--
-- The rules are section 4.7 of docs/prd/06_analytics_assistant_admin_platform.md:
--   * a change is compared field by field, and the one that reaches the server
--     later wins;
--   * it is a conflict when the sender had not seen the field's present value
--     and the two values differ. The lost value stays in the history and both
--     people get a notice;
--   * a change sent twice is applied once;
--   * a refused change is answered with a reason, never dropped.

-- Records --------------------------------------------------------------------

-- "versions" says for each field when it last changed (a number that grows
-- with each write to the record) and who changed it.
create table public.leads (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 200),
  description text not null default '' check (char_length(description) <= 20000),
  stage text not null default 'fresh' check (stage in (
    'fresh', 'contacted', 'proposalSent', 'negotiating', 'won', 'lost', 'dismissed')),
  -- How the lead arrived. Set by the server.
  source text not null default 'typed',
  link text check (char_length(link) <= 2000),
  client_name text check (char_length(client_name) <= 120),
  client_company text check (char_length(client_company) <= 120),
  client_country public.country_code,
  client_email text check (char_length(client_email) <= 254),
  client_phone text check (char_length(client_phone) <= 40),
  value_minor bigint check (value_minor >= 0),
  value_currency public.currency_code,
  deadline date,
  tags text[] not null default '{}' check (cardinality(tags) <= 20),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id)
);
create index leads_sync on public.leads (workspace_id, sync_id, id);

create table public.notes (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid not null,
  body text not null check (char_length(btrim(body)) between 1 and 5000),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  -- A note cannot point at a lead of another workspace.
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade
);
create index notes_sync on public.notes (workspace_id, sync_id, id);
create index notes_lead on public.notes (workspace_id, lead_id);

create table public.conflicts (
  id bigint generated always as identity primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  record_table text not null,
  record_id uuid not null,
  field text not null,
  lost_value jsonb not null,
  lost_by uuid references public.accounts on delete set null,
  won_by uuid references public.accounts on delete set null,
  created_at timestamptz not null default now()
);
create index conflicts_workspace on public.conflicts (workspace_id, id);

-- The answer to every change already handled, by its key.
create table private.handled_changes (
  account_id uuid not null references public.accounts on delete cascade,
  key uuid not null,
  answer jsonb not null,
  handled_at timestamptz not null default now(),
  primary key (account_id, key)
);

-- Triggers -------------------------------------------------------------------

create function private.count_versions() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  old_row jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}'::jsonb end;
  changed jsonb;
begin
  new.version := case when tg_op = 'UPDATE' then old.version + 1 else 1 end;
  select coalesce(jsonb_object_agg(key, jsonb_build_object('v', new.version, 'by', auth.uid())), '{}')
  into changed
  from jsonb_each(to_jsonb(new))
  where (tg_op = 'INSERT' or value is distinct from old_row -> key)
    and key not in ('id', 'workspace_id', 'created_at', 'created_by', 'updated_at', 'updated_by',
      'version', 'versions', 'sync_id');
  new.versions := case when tg_op = 'UPDATE' then old.versions || changed else changed end;
  return new;
end $$;

create or replace function private.keep_history() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  old_row jsonb := to_jsonb(old);
  new_row jsonb := to_jsonb(new);
  before jsonb;
begin
  select jsonb_object_agg(key, value) into before
  from jsonb_each(old_row)
  where value is distinct from new_row -> key
    and key not in ('updated_at', 'updated_by', 'sync_id', 'version', 'versions');
  if before is not null then
    insert into public.change_history (workspace_id, record_table, record_id, before, changed_by)
    values (
      coalesce(old_row ->> 'workspace_id', old_row ->> 'id')::uuid,
      tg_table_name,
      coalesce(old_row ->> 'id', old_row ->> 'workspace_id')::uuid,
      before,
      auth.uid()
    );
  end if;
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['leads', 'notes'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger history after update on public.%I for each row execute function private.keep_history()', t);
  end loop;
end $$;

-- An edit to a deleted record, kept beside the values the record held.
alter table public.change_history add column refused_edit jsonb;

-- Row-level security ---------------------------------------------------------

alter table public.leads enable row level security;
alter table public.notes enable row level security;
alter table public.conflicts enable row level security;
alter table private.handled_changes enable row level security;

create policy read on public.leads for select to authenticated using (private.can_read(workspace_id));
create policy add on public.leads for insert to authenticated with check (private.can_edit(workspace_id));
create policy change on public.leads for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));

-- A note is changed only by the person who wrote it.
create policy read on public.notes for select to authenticated using (private.can_read(workspace_id));
create policy add on public.notes for insert to authenticated with check (private.can_edit(workspace_id));
create policy change on public.notes for update to authenticated
  using (private.can_edit(workspace_id) and created_by = (select auth.uid()))
  with check (private.can_edit(workspace_id) and created_by = (select auth.uid()));

create policy read_mine on public.conflicts for select to authenticated
  using ((select auth.uid()) in (lost_by, won_by) and private.can_read(workspace_id));

grant select on public.leads, public.notes, public.conflicts to authenticated;
grant insert (id, workspace_id, title, description, stage, link, client_name, client_company, client_country,
  client_email, client_phone, value_minor, value_currency, deadline, tags) on public.leads to authenticated;
grant update (title, description, stage, link, client_name, client_company, client_country,
  client_email, client_phone, value_minor, value_currency, deadline, tags, deleted_at) on public.leads to authenticated;
grant insert (id, workspace_id, lead_id, body) on public.notes to authenticated;
grant update (body, deleted_at) on public.notes to authenticated;
grant all on public.leads, public.notes, public.conflicts to service_role;

-- Bookkeeping ----------------------------------------------------------------

-- These run as their owner. The private schema is not part of the web API, and
-- each one works only for the signed-in person.

create function private.earlier_answer(change_key uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$ select h.answer from private.handled_changes h where h.account_id = (select auth.uid()) and h.key = change_key $$;

create function private.remember_answer(change_key uuid, given jsonb) returns void
language sql security definer set search_path = ''
as $$ insert into private.handled_changes (account_id, key, answer) values (auth.uid(), change_key, given) $$;

create function private.note_conflict(workspace uuid, record_table text, record uuid, field text, lost jsonb, lost_by uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  insert into public.conflicts (workspace_id, record_table, record_id, field, lost_value, lost_by, won_by)
  values (workspace, record_table, record, field, lost,
    (select a.id from public.accounts a where a.id = note_conflict.lost_by), auth.uid());
end $$;

create function private.note_refused_edit(workspace uuid, record_table text, record uuid, edit jsonb)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  insert into public.change_history (workspace_id, record_table, record_id, before, refused_edit, changed_by)
  values (workspace, record_table, record, '{}', edit, auth.uid());
end $$;

-- Sending --------------------------------------------------------------------

-- One change. Runs with the rights of the person, so row-level security and
-- the column grants decide what is allowed.
create function private.apply_change(change jsonb) returns jsonb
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
begin
  if t is null or t not in ('leads', 'notes') or jsonb_typeof(fields) is distinct from 'object'
    or fields = '{}' or fields ?| array['id', 'workspace_id'] then
    return jsonb_build_object('status', 'refused', 'reason', 'value_not_allowed');
  end if;
  select string_agg(quote_ident(key), ', ') into columns from jsonb_object_keys(fields) key;

  if change ->> 'op' = 'insert' then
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

  for field in select key from jsonb_object_keys(fields) key loop
    if present -> field is distinct from result -> field
      and coalesce((present -> 'versions' -> field ->> 'v')::bigint, 0) > coalesce((seen ->> field)::bigint, 0) then
      perform private.note_conflict(workspace, t, record_id, field, coalesce(present -> field, 'null'),
        (present -> 'versions' -> field ->> 'by')::uuid);
      conflicts := conflicts || to_jsonb(field);
    end if;
  end loop;
  return jsonb_build_object('status', 'applied', 'record', result, 'conflicts', conflicts);
end $$;

-- Up to 50 changes in the order they were made. Each stands alone: one that is
-- refused does not stop the next. An error that is not about the change itself
-- fails the whole call, and the device sends it again.
create function public.push_changes(changes jsonb) returns jsonb
language plpgsql set search_path = ''
as $$
declare
  change jsonb;
  answer jsonb;
  answers jsonb := '[]';
begin
  if auth.uid() is null then
    raise exception 'not_signed_in' using errcode = 'insufficient_privilege';
  end if;
  if jsonb_typeof(changes) is distinct from 'array' or jsonb_array_length(changes) > 50 then
    raise exception 'too_many_changes' using errcode = 'check_violation';
  end if;
  -- Two copies of one call wait for each other.
  perform pg_advisory_xact_lock(hashtextextended('push:' || auth.uid(), 0));
  for change in select value from jsonb_array_elements(changes) loop
    answer := private.earlier_answer((change ->> 'key')::uuid);
    if answer is null then
      begin
        answer := private.apply_change(change);
      exception
        when insufficient_privilege then
          answer := jsonb_build_object('status', 'refused', 'reason', 'no_permission');
        -- Classes 22 and 23: a bad value or a broken rule of the data.
        when data_exception or integrity_constraint_violation or undefined_column then
          answer := jsonb_build_object('status', 'refused', 'reason', 'value_not_allowed');
      end;
      perform private.remember_answer((change ->> 'key')::uuid, answer);
    end if;
    answers := answers || jsonb_build_array(answer || jsonb_build_object('key', change ->> 'key'));
  end loop;
  return answers;
end $$;

-- Receiving ------------------------------------------------------------------

-- One page of the rows of one table that changed since the device's last
-- complete sync. The first page fixes "until"; the device sends it back for the
-- next pages and keeps it as its new "since" once every table is finished.
create function public.pull_changes(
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
  if table_name not in ('leads', 'notes') then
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

grant execute on function
  private.earlier_answer(uuid), private.remember_answer(uuid, jsonb), private.apply_change(jsonb),
  private.note_conflict(uuid, text, uuid, text, jsonb, uuid), private.note_refused_edit(uuid, text, uuid, jsonb),
  public.push_changes(jsonb), public.pull_changes(uuid, text, bigint, bigint, bigint, uuid, integer)
  to authenticated, service_role;
