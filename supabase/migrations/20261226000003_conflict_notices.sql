-- Conflict notices that reach the people concerned, and a sign to the other
-- devices of a workspace that something changed.
--
-- The table public.conflicts of the last migration had one row for two people.
-- Each person now has their own, so that it syncs like any other record and one
-- person closing it does not close it for the other. No database outside
-- development has held a row of it.

drop table public.conflicts;
drop function private.note_conflict(uuid, text, uuid, text, jsonb, uuid);

create table public.conflicts (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  -- The person this notice is for.
  account_id uuid not null references public.accounts on delete cascade,
  record_table text not null check (record_table in ('leads', 'notes')),
  record_id uuid not null,
  -- 'value' stands for the amount and its currency together.
  field text not null,
  -- The names are kept here because a person cannot read the account of another.
  lost_value jsonb not null,
  lost_by uuid references public.accounts on delete cascade,
  lost_name text,
  lost_at timestamptz,
  kept_value jsonb not null,
  kept_by uuid references public.accounts on delete cascade,
  kept_name text,
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  updated_at timestamptz not null default now(),
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index conflicts_sync on public.conflicts (workspace_id, sync_id, id);
create index conflicts_account on public.conflicts (account_id);
create index conflicts_lost_by on public.conflicts (lost_by);
create index conflicts_kept_by on public.conflicts (kept_by);
create trigger stamp before insert or update on public.conflicts for each row execute function private.stamp();
create trigger versions before insert or update on public.conflicts for each row execute function private.count_versions();

alter table public.conflicts enable row level security;
create policy read_mine on public.conflicts for select to authenticated
  using (account_id = (select auth.uid()) and private.can_read(workspace_id));
create policy close_mine on public.conflicts for update to authenticated
  using (account_id = (select auth.uid()) and private.can_read(workspace_id))
  with check (account_id = (select auth.uid()) and private.can_read(workspace_id));
revoke all on public.conflicts from anon, authenticated;
grant select, update (closed_at) on public.conflicts to authenticated;
grant all on public.conflicts to service_role;

-- "versions" also says when each field last changed.
create or replace function private.count_versions() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  old_row jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}'::jsonb end;
  changed jsonb;
begin
  new.version := case when tg_op = 'UPDATE' then old.version + 1 else 1 end;
  select coalesce(jsonb_object_agg(key, jsonb_build_object('v', new.version, 'by', auth.uid(), 'at', now())), '{}')
  into changed
  from jsonb_each(to_jsonb(new))
  where (tg_op = 'INSERT' or value is distinct from old_row -> key)
    and key not in ('id', 'workspace_id', 'created_at', 'created_by', 'updated_at', 'updated_by',
      'version', 'versions', 'sync_id');
  new.versions := case when tg_op = 'UPDATE' then old.versions || changed else changed end;
  return new;
end $$;

-- One notice for each person concerned: one in all when a person met their own
-- change from another device. Notices are kept for 30 days.
create function private.note_conflict(
  workspace uuid, record_table text, record uuid, field text,
  lost jsonb, lost_by uuid, lost_at timestamptz, kept jsonb
) returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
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

-- As before, with the new notices, and with a notice closed like any change.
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
  if t is null or t not in ('leads', 'notes', 'conflicts') or jsonb_typeof(fields) is distinct from 'object'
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
  if table_name not in ('leads', 'notes', 'conflicts') then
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

grant execute on function private.note_conflict(uuid, text, uuid, text, jsonb, uuid, timestamptz, jsonb)
  to authenticated, service_role;

-- A sign to the open devices -------------------------------------------------

-- Says only that something changed. The device then pulls, and row-level
-- security decides what it gets. Once for each transaction and workspace.
create function private.tell_devices() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  sign text := pg_current_xact_id()::text || ' ' || new.workspace_id;
begin
  if current_setting('tapish.told', true) is distinct from sign then
    perform set_config('tapish.told', sign, true);
    perform realtime.send('{}'::jsonb, 'changed', 'workspace:' || new.workspace_id, true);
  end if;
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['leads', 'notes', 'conflicts'] loop
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
  end loop;
end $$;

create function private.can_hear(topic text) returns boolean
language sql stable set search_path = ''
as $$
  select case when topic ~ '^workspace:[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    then private.can_read(substr(topic, 11)::uuid) else false end
$$;
grant execute on function private.can_hear(text) to authenticated;

create policy hear_workspace on realtime.messages for select to authenticated
  using (extension = 'broadcast' and private.can_hear((select realtime.topic())));
