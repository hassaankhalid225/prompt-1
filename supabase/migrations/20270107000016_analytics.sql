-- Analytics: what a report has to know of a lead, and the costs of finding work.
-- Rules: docs/prd/06_analytics_assistant_admin_platform.md, section 4.1, and decisions 184 to 189.

-- What a lead has been through --------------------------------------------------------------

alter table public.leads
  -- When the person first wrote to the client or moved the lead on from New.
  add column contacted_at timestamptz,
  -- When the client first answered.
  add column replied_at timestamptz,
  -- The furthest of the fixed stages it ever reached.
  add column furthest text not null default 'fresh' check (furthest in ('fresh', 'contacted', 'proposalSent', 'negotiating', 'won')),
  -- The score it had when the person decided about it.
  add column decided_score smallint check (decided_score between 0 and 100);

create function private.stage_rank(stage text) returns integer
language sql immutable set search_path = ''
as $$ select coalesce(array_position(array['fresh', 'contacted', 'proposalSent', 'negotiating', 'won'], stage), 0) $$;

-- Devices never write these. A lead that is put back to New starts again.
create function private.keep_facts() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.stage is not distinct from old.stage then return new; end if;
  if new.stage = 'fresh' then
    new.contacted_at := null;
    new.replied_at := null;
    new.furthest := 'fresh';
    new.decided_score := null;
    return new;
  end if;
  new.decided_score := coalesce(new.decided_score, new.score);
  if private.stage_rank(new.stage) > private.stage_rank(new.furthest) then new.furthest := new.stage; end if;
  if private.stage_rank(new.stage) >= 2 then new.contacted_at := coalesce(new.contacted_at, new.stage_at); end if;
  if new.stage in ('negotiating', 'won') then new.replied_at := coalesce(new.replied_at, new.stage_at); end if;
  return new;
end $$;
-- After "follow_stage", which settles when the stage began, and before "stamp".
create trigger keep_facts before insert or update of stage on public.leads
  for each row execute function private.keep_facts();

create function private.keep_reply() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.lead_id is null or new.direction not in ('in', 'loggedIn') or new.automatic_reply or new.junk then return null; end if;
  update public.leads l set replied_at = least(l.replied_at, new.happened_at) where l.id = new.lead_id and l.stage <> 'fresh'
    and (l.replied_at is null or l.replied_at > new.happened_at);
  return null;
end $$;
create trigger keep_reply after insert or update of lead_id, junk on public.messages
  for each row execute function private.keep_reply();

update public.leads l set
  furthest = case when private.stage_rank(l.stage) > 0 then l.stage when l.stage = 'lost' then 'contacted' else 'fresh' end,
  contacted_at = case when l.stage not in ('fresh', 'dismissed') then l.stage_at end,
  replied_at = case when l.stage in ('negotiating', 'won') then l.stage_at end,
  decided_score = case when l.stage <> 'fresh' then l.score end
where l.stage <> 'fresh';

-- The costs of finding work ------------------------------------------------------------------

create table public.costs (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  minor bigint not null check (minor > 0),
  currency public.currency_code not null,
  spent_on date not null,
  -- A marketplace by its name or how the client was found; empty for a cost of all.
  origin text check (char_length(btrim(origin)) between 1 and 40),
  note text not null default '' check (char_length(note) <= 200),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index costs_sync on public.costs (workspace_id, sync_id, id);

create trigger stamp before insert or update on public.costs for each row execute function private.stamp();
create trigger versions before insert or update on public.costs for each row execute function private.count_versions();
create trigger tell after insert or update on public.costs for each row execute function private.tell_devices();
alter table public.costs enable row level security;
revoke all on public.costs from anon, authenticated;
grant select on public.costs to authenticated;
grant all on public.costs to service_role;
create policy read on public.costs for select to authenticated using (private.can_read(workspace_id));
create policy add on public.costs for insert to authenticated with check (private.can_edit(workspace_id));
create policy change on public.costs for update to authenticated using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));
grant insert (id, workspace_id, minor, currency, spent_on, origin, note) on public.costs to authenticated;
grant update (minor, currency, spent_on, origin, note, deleted_at) on public.costs to authenticated;

do $$
declare
  source text := pg_get_functiondef('private.is_synced(text)'::regprocedure);
  changed text := replace(source, '''time_entries'')', '''time_entries'', ''costs'')');
begin
  if changed = source then raise exception 'is_synced has changed'; end if;
  execute changed;
  source := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed := replace(source, '''time_entries'')', '''time_entries'', ''costs'')');
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;
