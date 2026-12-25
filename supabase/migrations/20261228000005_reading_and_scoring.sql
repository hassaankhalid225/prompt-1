-- What is read from a captured lead, and the rules that score it.
--
-- Sections 4.2 to 4.10 of docs/prd/02_leads_inbox_scoring.md. The score itself
-- is not stored yet: each device works it out from these fields with the
-- package lead_engine. It is stored when leads arrive on the server.

alter table public.leads
  -- The text as it came in. Never changed.
  add column captured_text text not null default '' check (char_length(captured_text) <= 20000),
  add column marketplace text check (char_length(marketplace) between 1 and 60),
  add column marketplace_from text check (marketplace_from in ('link', 'sender', 'person', 'phrases')),
  add column budget_kind text check (budget_kind in ('fixed', 'hourly')),
  -- The upper end of a range that starts at value_minor.
  add column budget_max_minor bigint check (budget_max_minor >= 0),
  add column skills text[] not null default '{}' check (cardinality(skills) <= 30),
  add column relationship text check (relationship in (
    'pastClient', 'referral', 'contactedMe', 'invitedMe', 'publicPost', 'notSure')),
  add column posted_at timestamptz,
  add column timeline_stated boolean not null default false,
  add column deliverables_stated boolean,
  -- Payment verified, hires, spending, rating, applicants.
  add column client_signals jsonb not null default '{}'
    check (jsonb_typeof(client_signals) = 'object' and pg_column_size(client_signals) <= 2000),
  -- Red flags found in the words, each with the words.
  add column flags jsonb not null default '{}'
    check (jsonb_typeof(flags) = 'object' and pg_column_size(flags) <= 4000),
  add column cleared_flags text[] not null default '{}' check (cardinality(cleared_flags) <= 10),
  -- Who gave each value: "rules" or "ai". A field that is not named here was
  -- given by a person.
  add column field_sources jsonb not null default '{}'
    check (jsonb_typeof(field_sources) = 'object' and pg_column_size(field_sources) <= 2000),
  -- Values to look at: "currency" was assumed, "deadline" can be read two ways.
  add column doubts text[] not null default '{}' check (doubts <@ array['currency', 'deadline']),
  add column needs_details boolean not null default false,
  add check (source in ('typed', 'pasted', 'shared', 'email', 'form', 'booking', 'import', 'webhook', 'api', 'jobBoard')),
  add check ((marketplace is null) = (marketplace_from is null)),
  add check (value_minor is null or budget_max_minor is null or budget_max_minor >= value_minor);

grant insert (source, captured_text, marketplace, marketplace_from, budget_kind, budget_max_minor, skills,
  relationship, posted_at, timeline_stated, deliverables_stated, client_signals, flags, cleared_flags,
  field_sources, doubts, needs_details) on public.leads to authenticated;
grant update (marketplace, marketplace_from, budget_kind, budget_max_minor, skills, relationship, posted_at,
  timeline_stated, deliverables_stated, client_signals, cleared_flags, field_sources, doubts, needs_details)
  on public.leads to authenticated;

-- A device adds a lead by hand only. The other ways in are the server's.
drop policy add on public.leads;
create policy add on public.leads for insert to authenticated
  with check (private.can_edit(workspace_id) and source in ('typed', 'pasted', 'shared'));

-- A tag that comes from an address stays for the life of the lead.
create function private.keep_marketplace() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if old.marketplace_from in ('link', 'sender')
    and (new.marketplace, new.marketplace_from) is distinct from (old.marketplace, old.marketplace_from) then
    raise exception 'marketplace_fixed' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger marketplace before update of marketplace, marketplace_from on public.leads
  for each row execute function private.keep_marketplace();

-- Scoring rules --------------------------------------------------------------

-- Each saving is a new row, so the table is its own history. Two people who
-- save the same version collide on the key, and the second one is told.
create table public.scoring_rules (
  workspace_id uuid not null references public.workspaces on delete cascade,
  version integer not null check (version > 0),
  rules jsonb not null check (jsonb_typeof(rules) = 'object' and pg_column_size(rules) <= 16000),
  created_at timestamptz not null default now(),
  created_by uuid default auth.uid() references public.accounts on delete set null,
  primary key (workspace_id, version)
);
alter table public.scoring_rules enable row level security;
create policy read on public.scoring_rules for select to authenticated using (private.can_read(workspace_id));
create policy add on public.scoring_rules for insert to authenticated with check (private.can_manage(workspace_id));
grant select on public.scoring_rules to authenticated;
grant insert (workspace_id, version, rules) on public.scoring_rules to authenticated;
grant all on public.scoring_rules to service_role;

-- The weights are whole numbers from 0 to 100 that add up to 100, versions
-- follow each other, and the last 20 are kept.
create function private.check_rules() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  last integer := coalesce((select max(r.version) from public.scoring_rules r where r.workspace_id = new.workspace_id), 0);
  total numeric;
  wrong integer;
begin
  select coalesce(sum(value::numeric), 0), count(*) filter (where value::numeric not between 0 and 100 or value::numeric % 1 <> 0)
  into total, wrong
  from jsonb_each_text(new.rules -> 'weights')
  where key in ('budget', 'skills', 'client', 'clarity', 'timing', 'relationship');
  if total <> 100 or wrong > 0 then
    raise exception 'weights_wrong' using errcode = 'check_violation';
  end if;
  if new.version > last + 1 then
    raise exception 'version_wrong' using errcode = 'check_violation';
  end if;
  delete from public.scoring_rules r where r.workspace_id = new.workspace_id and r.version <= last - 19;
  return new;
end $$;
create trigger check_rules before insert on public.scoring_rules
  for each row execute function private.check_rules();

-- The marketplace notice -----------------------------------------------------

-- When a person read the notice about marketplace leads, and which version.
alter table public.accounts
  add column marketplace_notice_at timestamptz,
  add column marketplace_notice_version smallint;
grant update (marketplace_notice_at, marketplace_notice_version) on public.accounts to authenticated;

-- Notices --------------------------------------------------------------------

-- As before, but silent about fields that no person writes as such.
create or replace function private.note_conflict(
  workspace uuid, record_table text, record uuid, field text,
  lost jsonb, lost_by uuid, lost_at timestamptz, kept jsonb
) returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if field in ('field_sources', 'doubts', 'needs_details', 'cleared_flags', 'timeline_stated',
    'deliverables_stated', 'marketplace_from', 'client_signals', 'budget_kind', 'budget_max_minor', 'posted_at') then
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
revoke execute on all functions in schema private from public, anon;
