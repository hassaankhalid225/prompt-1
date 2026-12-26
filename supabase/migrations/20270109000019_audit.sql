-- The audit log (docs/prd/06_analytics_assistant_admin_platform.md, ADM-17 and section 4.9): who changed what
-- in a workspace. It is kept for every workspace and shown on the Team plan. Nobody can change it.

create table private.audit (
  id bigint generated always as identity primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  at timestamptz not null default now(),
  -- Null: the system, a client or support.
  person uuid references public.accounts on delete set null,
  who text not null,
  by_kind text not null default 'member' check (by_kind in ('member', 'system', 'support')),
  what text not null check (what in ('created', 'changed', 'deleted', 'restored', 'exported', 'support')),
  kind text not null,
  record_id uuid,
  title text not null default '',
  -- {"stage": ["new", "won"]}. A long text has no values, only its name.
  changes jsonb not null default '{}',
  until timestamptz not null
);
create index audit_workspace on private.audit (workspace_id, id desc);
create index audit_until on private.audit (until);
alter table private.audit enable row level security;

create function private.keep_audit() returns trigger language plpgsql set search_path = ''
as $$
begin
  -- An account or a workspace that goes away takes its link along.
  if tg_op = 'UPDATE' and new.person is null and to_jsonb(new) - 'person' = to_jsonb(old) - 'person' then return new; end if;
  if tg_op = 'DELETE' and (old.until < now() or not exists (select 1 from public.workspaces w where w.id = old.workspace_id)) then return old; end if;
  raise exception 'the_log_stays' using errcode = 'insufficient_privilege';
end $$;
create trigger keep before update or delete on private.audit for each row execute function private.keep_audit();

create function private.note_audit(workspace uuid, by_kind text, who text, what text, kind text, record uuid, title text, changes jsonb) returns void
language sql security definer set search_path = ''
as $$
  insert into private.audit (workspace_id, person, who, by_kind, what, kind, record_id, title, changes, until)
  values (workspace, case when by_kind = 'member' then auth.uid() end, coalesce(who, ''), by_kind, what, kind, record, left(coalesce(title, ''), 160), changes,
    now() + case when by_kind = 'support' or public.current_plan(workspace) = 'team' then interval '24 months' else interval '90 days' end)
$$;

create function private.audit_change() returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  row_ jsonb := to_jsonb(new);
  old_ jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}' end;
  room uuid := coalesce(row_ ->> 'workspace_id', row_ ->> 'id')::uuid;
  changes jsonb := '{}';
  what text := 'created';
  title text := coalesce(nullif(row_ ->> 'number', ''), nullif(row_ ->> 'title', ''), nullif(row_ ->> 'name', ''), nullif(row_ ->> 'email', ''), '');
begin
  if tg_op = 'UPDATE' then
    what := case when old_ ->> 'deleted_at' is null and row_ ->> 'deleted_at' is not null then 'deleted' when old_ ->> 'deleted_at' is not null and row_ ->> 'deleted_at' is null then 'restored' else 'changed' end;
    if what = 'changed' then
      select coalesce(jsonb_object_agg(n.key, case
          when jsonb_typeof(n.value) in ('object', 'array') or jsonb_typeof(old_ -> n.key) in ('object', 'array') or char_length(n.value #>> '{}') > 60 or char_length(old_ ->> n.key) > 60 then 'null'::jsonb
          else jsonb_build_array(old_ -> n.key, n.value) end), '{}') into changes
      from jsonb_each(row_) n
      where n.value is distinct from old_ -> n.key and n.key not in ('id', 'workspace_id', 'created_by', 'updated_by', 'version', 'versions', 'sync_id', 'score', 'score_parts',
        'failures', 'views', 'reminded', 'progress', 'next_on', 'frozen', 'totals', 'sent_version', 'content_hash', 'position', 'furthest')
        -- Times that the app notes by itself.
        and (n.key not like '%\_at' or n.key in ('archived_at', 'paused_at', 'do_not_contact_at', 'due_at', 'send_at'));
      if changes = '{}' then return null; end if;
    end if;
  end if;
  -- What the app does by itself stands in "Done for you". Here it is only what a client or a payment moved.
  if me is null and tg_table_name not in ('papers', 'payments', 'memberships') then return null; end if;
  if tg_table_name = 'memberships' then title := private.name_of((row_ ->> 'account_id')::uuid); end if;
  if tg_table_name = 'payments' then title := coalesce((select p.number from public.papers p where p.id = (row_ ->> 'paper_id')::uuid), ''); end if;
  perform private.note_audit(room, case when me is null then 'system' else 'member' end, coalesce(private.name_of(me), 'Tapish'), what, tg_table_name, (row_ ->> 'id')::uuid, title, changes);
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['leads', 'clients', 'papers', 'projects', 'payments', 'costs', 'schedules', 'automations', 'sequences', 'templates', 'workspaces', 'memberships', 'autopilot',
    'paper_settings', 'mail_settings', 'scoring_rules', 'approvals', 'suppressions', 'booking_pages', 'goals'] loop
    execute format('create trigger audit after insert or update on public.%I for each row execute function private.audit_change()', t);
  end loop;
end $$;

-- What staff did stands there too.
create function private.audit_staff() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.workspace_id is not null and new.action not in ('note', 'ticket_take', 'ticket_close', 'ticket_reply', 'searched_email') and exists (select 1 from public.workspaces w where w.id = new.workspace_id) then
    perform private.note_audit(new.workspace_id, 'support', split_part(new.staff_name, ' ', 1) || ' (S-' || lpad(new.staff_no::text, 3, '0') || ')', 'support', new.action, null, case when new.action = 'looked' then split_part(new.target, ':', 1) else new.reason end, '{}');
  end if;
  return null;
end $$;
create trigger audit after insert on private.staff_log for each row execute function private.audit_staff();

create function public.audit_log(workspace uuid, ask jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  whole boolean := coalesce((ask ->> 'export')::boolean, false);
  from_ timestamptz := coalesce((ask ->> 'from')::timestamptz, now() - interval '30 days');
  to_ timestamptz := coalesce((ask ->> 'to')::timestamptz, now());
  answer jsonb;
begin
  perform private.need_manager(workspace);
  perform private.need_team(workspace);
  if to_ - from_ > interval '367 days' then raise exception 'too_long' using errcode = 'check_violation'; end if;
  select jsonb_build_object('rows', coalesce(jsonb_agg(to_jsonb(x) - 'workspace_id' - 'until' order by x.id desc), '[]')) into answer from (
    select a.* from private.audit a
    where a.workspace_id = workspace and a.at >= from_ and a.at < to_ and a.id < coalesce((ask ->> 'before')::bigint, 9223372036854775807)
      and (coalesce(ask ->> 'person', '') = '' or a.person = (ask ->> 'person')::uuid) and (coalesce(ask ->> 'kind', '') = '' or a.kind = ask ->> 'kind')
      and (coalesce(ask ->> 'words', '') = '' or position(lower(ask ->> 'words') in lower(a.title)) > 0)
    order by a.id desc limit case when whole then 50000 else 50 end) x;
  if whole then
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'exported', 'audit', null, jsonb_array_length(answer -> 'rows')::text, '{}');
    if private.my_role(workspace) <> 'owner' then
      perform private.tell_one(workspace, private.owner_of(workspace), 'support', format('exported:%s exported the audit log: %s rows.', private.name_of(auth.uid()), jsonb_array_length(answer -> 'rows')));
    end if;
  end if;
  return answer;
end $$;

-- In the export of the whole workspace, on every plan.
create function public.audit_all(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if private.my_role(workspace) is distinct from 'owner' then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return (select coalesce(jsonb_agg(to_jsonb(a) - 'workspace_id' - 'until' order by a.id), '[]') from private.audit a where a.workspace_id = workspace);
end $$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then perform cron.schedule('audit', '29 3 * * *', 'delete from private.audit where until < now()'); end if;
end $$;

revoke execute on function private.keep_audit(), private.note_audit(uuid, text, text, text, text, uuid, text, jsonb), private.audit_change(), private.audit_staff() from public, anon, authenticated;
revoke execute on function public.audit_log(uuid, jsonb), public.audit_all(uuid) from public, anon;
grant execute on function public.audit_log(uuid, jsonb), public.audit_all(uuid) to authenticated;
