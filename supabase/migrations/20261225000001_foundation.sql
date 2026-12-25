-- Accounts, workspaces, roles, the trial, onboarding, goals and the profile.
--
-- Rules that hold for every table of the product:
--   * row-level security is on, and nobody who is signed out can read anything;
--   * a workspace record is reached only through an active membership;
--   * the app may write only the columns granted here. Everything else is
--     written by the triggers and functions of this file;
--   * amounts are whole minor units with a currency code; times are UTC.

create schema private;
revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

-- Supabase grants new objects to everyone by default. Start from nothing.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke execute on functions from anon, authenticated;
-- Postgres lets everyone call a new function. That default can only be taken
-- away for all schemas together; "in schema" would have no effect here.
alter default privileges revoke execute on functions from public;

create type public.member_role as enum ('owner', 'admin', 'member', 'viewer');
create type public.plan_name as enum ('free', 'pro', 'team');

create domain public.currency_code as text check (value ~ '^[A-Z]{3}$');
create domain public.country_code as text check (value ~ '^[A-Z]{2}$');
create domain public.date_style as text
  check (value in ('dayMonthName', 'monthNameDay', 'dayMonthSlash', 'monthDaySlash', 'dayMonthPoint', 'iso'));
create domain public.number_style as text
  check (value in ('commaPoint', 'pointComma', 'spaceComma', 'apostrophePoint'));

create function private.is_time_zone(zone text) returns boolean
language sql stable set search_path = ''
as $$ select exists (select 1 from pg_catalog.pg_timezone_names where name = zone) $$;

-- Tables ---------------------------------------------------------------------

create table public.accounts (
  id uuid primary key references auth.users on delete cascade,
  name text not null default '' check (char_length(name) <= 80),
  region public.country_code,
  date_style public.date_style not null default 'dayMonthName',
  number_style public.number_style not null default 'commaPoint',
  clock24 boolean not null default true,
  week_starts_on smallint not null default 1 check (week_starts_on in (1, 6, 7)),
  -- Null follows the device.
  time_zone text,
  single_key_shortcuts boolean not null default true,
  deletion_requested_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.workspaces (
  id uuid primary key,
  -- The allowed signs of a name (section 4.3, rule 5) are letters of any
  -- script, digits, spaces and . , & ' - ( )
  name text not null check (
    char_length(name) between 2 and 80
    and name = btrim(name)
    and name !~ '[^[:alnum:][:space:].,&''()\-]'
  ),
  accent_color text check (accent_color ~ '^[0-9a-f]{6}$'),
  currency public.currency_code not null default 'USD',
  time_zone text not null default 'UTC',
  country public.country_code,
  date_style public.date_style not null default 'dayMonthName',
  number_style public.number_style not null default 'commaPoint',
  paper_size text not null default 'a4' check (paper_size in ('a4', 'letter')),
  works_with_team boolean not null default false,
  lead_origins text[] not null default '{}' check (cardinality(lead_origins) <= 20),
  legal_name text check (char_length(legal_name) <= 120),
  address text check (char_length(address) <= 400),
  contact_email text check (char_length(contact_email) <= 254),
  phone text check (char_length(phone) <= 40),
  tax_id_label text check (char_length(tax_id_label) <= 40),
  tax_id text check (char_length(tax_id) <= 60),
  deletion_requested_at timestamptz,
  deletion_requested_by uuid references public.accounts on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  sync_id bigint not null default 0
);

create table public.memberships (
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  role public.member_role not null,
  state text not null default 'active' check (state in ('active', 'paused', 'removed')),
  joined_at timestamptz not null default now(),
  removed_at timestamptz,
  updated_at timestamptz not null default now(),
  sync_id bigint not null default 0,
  primary key (workspace_id, account_id)
);
create index memberships_account on public.memberships (account_id);
create unique index memberships_one_owner on public.memberships (workspace_id)
  where role = 'owner' and state <> 'removed';

-- Written by the server only.
create table public.entitlements (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  trial_ends_at timestamptz not null,
  paid_plan public.plan_name not null default 'free',
  access_until timestamptz,
  updated_at timestamptz not null default now()
);

create table public.onboarding (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  about_you text not null default 'waiting' check (about_you in ('waiting', 'done', 'skipped')),
  rates text not null default 'waiting' check (rates in ('waiting', 'done', 'skipped')),
  origins text not null default 'waiting' check (origins in ('waiting', 'done', 'skipped')),
  setup_skipped_at timestamptz,
  finished_at timestamptz,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  sync_id bigint not null default 0
);

create table public.goals (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  income_minor bigint check (income_minor > 0),
  income_currency public.currency_code,
  projects_per_month smallint check (projects_per_month between 1 and 100),
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  sync_id bigint not null default 0,
  check ((income_minor is null) = (income_currency is null))
);

create table public.profile_facts (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in (
    'role', 'about', 'experience', 'place', 'timeZone', 'capacity',
    'skill', 'service', 'hourlyRate', 'minimumProject', 'targetProject', 'rateNote',
    'result', 'client', 'sampleWork', 'language')),
  fields jsonb not null check (jsonb_typeof(fields) = 'object' and pg_column_size(fields) <= 8192),
  use_in_proposals text not null check (use_in_proposals in ('yes', 'ask', 'private')),
  state text not null default 'confirmed' check (state in ('confirmed', 'suggested')),
  source text not null default 'typed' check (source in ('typed', 'pasted', 'file', 'draft')),
  position integer not null default 0,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  sync_id bigint not null default 0,
  -- Weekly capacity is never given to a draft (section 4.5, rule 7).
  check (kind <> 'capacity' or use_in_proposals = 'private')
);
create index profile_facts_sync on public.profile_facts (workspace_id, sync_id);
-- One of each of these in a workspace.
create unique index profile_facts_single on public.profile_facts (workspace_id, kind)
  where deleted_at is null and state = 'confirmed' and kind in (
    'role', 'about', 'experience', 'place', 'timeZone', 'capacity',
    'hourlyRate', 'minimumProject', 'targetProject');

create table public.writing_samples (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  body text not null check (char_length(body) between 50 and 3000),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  sync_id bigint not null default 0
);
create index writing_samples_sync on public.writing_samples (workspace_id, sync_id);
create unique index writing_samples_one_default on public.writing_samples (workspace_id)
  where is_default and deleted_at is null;

-- What a field held before a change, who changed it and when. When two people
-- change one field, the later change wins and the earlier value is here.
create table public.change_history (
  id bigint generated always as identity primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  record_table text not null,
  record_id uuid not null,
  before jsonb not null,
  changed_at timestamptz not null default now(),
  changed_by uuid references public.accounts on delete set null
);
create index change_history_record on public.change_history (workspace_id, record_table, record_id, id desc);

-- Roles ----------------------------------------------------------------------

-- The role of the signed-in person, or null when they have no access. These
-- run as their owner, so that a policy on memberships can use them.
create function private.my_role(workspace uuid) returns public.member_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.memberships m
  where m.workspace_id = workspace and m.account_id = (select auth.uid()) and m.state = 'active'
$$;

create function private.can_read(workspace uuid) returns boolean
language sql stable set search_path = ''
as $$ select private.my_role(workspace) is not null $$;

create function private.can_edit(workspace uuid) returns boolean
language sql stable set search_path = ''
as $$ select coalesce(private.my_role(workspace) in ('owner', 'admin', 'member'), false) $$;

create function private.can_manage(workspace uuid) returns boolean
language sql stable set search_path = ''
as $$ select coalesce(private.my_role(workspace) in ('owner', 'admin'), false) $$;

create function private.shares_workspace(other uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.memberships mine
    join public.memberships theirs using (workspace_id)
    where mine.account_id = (select auth.uid()) and mine.state = 'active'
      and theirs.account_id = other and theirs.state <> 'removed'
  )
$$;

-- Triggers -------------------------------------------------------------------

-- Stamps every write. sync_id is the number of the transaction, not a counter:
-- a counter can be read before an earlier number is committed, and a device
-- would then miss that row for ever. See public.sync_horizon().
create function private.stamp() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  new.updated_at := now();
  if to_jsonb(new) ? 'sync_id' then
    new.sync_id := pg_current_xact_id()::text::bigint;
  end if;
  if to_jsonb(new) ? 'updated_by' and auth.uid() is not null then
    new.updated_by := auth.uid();
  end if;
  if tg_op = 'INSERT' and to_jsonb(new) ? 'created_by' and auth.uid() is not null then
    new.created_by := auth.uid();
  end if;
  return new;
end $$;

create function private.keep_history() returns trigger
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
    and key not in ('updated_at', 'updated_by', 'sync_id');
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

create function private.check_time_zone() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.time_zone is not null and not private.is_time_zone(new.time_zone) then
    raise exception 'time_zone_unknown' using errcode = 'check_violation';
  end if;
  return new;
end $$;

-- The limits of section 4.5, rule 8. The lock makes two devices that add at
-- the same moment count one after the other.
create function private.check_profile_limit() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  most integer;
  held integer;
begin
  if new.deleted_at is not null then
    return new;
  end if;
  perform pg_advisory_xact_lock(hashtextextended('profile:' || new.workspace_id, 0));
  if tg_table_name = 'writing_samples' then
    most := 5;
    select count(*) into held from public.writing_samples
    where workspace_id = new.workspace_id and deleted_at is null and id <> new.id;
  else
    if new.state = 'suggested' then
      return new;
    end if;
    most := case new.kind
      when 'skill' then 50 when 'service' then 20 when 'rateNote' then 10 when 'result' then 50
      when 'client' then 100 when 'sampleWork' then 30 when 'language' then 10 else 1 end;
    select count(*) into held from public.profile_facts
    where workspace_id = new.workspace_id and kind = new.kind
      and state = 'confirmed' and deleted_at is null and id <> new.id;
  end if;
  if held >= most then
    raise exception 'limit_reached' using errcode = 'check_violation', detail = most::text;
  end if;
  return new;
end $$;

create trigger stamp before insert or update on public.accounts
  for each row execute function private.stamp();
create trigger time_zone before insert or update of time_zone on public.accounts
  for each row execute function private.check_time_zone();
create trigger time_zone before insert or update of time_zone on public.workspaces
  for each row execute function private.check_time_zone();
create trigger profile_limit before insert or update on public.profile_facts
  for each row execute function private.check_profile_limit();
create trigger profile_limit before insert or update on public.writing_samples
  for each row execute function private.check_profile_limit();

do $$
declare t text;
begin
  foreach t in array array['workspaces', 'memberships', 'onboarding', 'goals', 'profile_facts', 'writing_samples'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
  end loop;
  foreach t in array array['workspaces', 'goals', 'profile_facts', 'writing_samples'] loop
    execute format('create trigger history after update on public.%I for each row execute function private.keep_history()', t);
  end loop;
end $$;

-- An account row for every person who signs up.
create function private.new_account() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.accounts (id, name)
  values (new.id, left(btrim(coalesce(new.raw_user_meta_data ->> 'name', '')), 80));
  return new;
end $$;
create trigger new_account after insert on auth.users
  for each row execute function private.new_account();

-- Functions the app calls ----------------------------------------------------

-- Makes a workspace with its owner, its 21-day trial and its empty records.
-- The id comes from the device, so a repeated call is answered, not repeated.
create function public.create_workspace(
  id uuid,
  name text,
  time_zone text default 'UTC',
  country text default null
) returns uuid
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_column
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not_signed_in' using errcode = 'insufficient_privilege';
  end if;
  -- One at a time for a person, so the limit cannot be passed by two calls.
  perform 1 from public.accounts a where a.id = me for update;
  if exists (
    select 1 from public.memberships m
    where m.workspace_id = create_workspace.id and m.account_id = me and m.role = 'owner'
  ) then
    return create_workspace.id;
  end if;
  if (select count(*) from public.memberships m
      where m.account_id = me and m.role = 'owner' and m.state <> 'removed') >= 3 then
    raise exception 'workspace_limit_reached' using errcode = 'check_violation';
  end if;
  insert into public.workspaces (id, name, time_zone, country, paper_size)
  values (
    create_workspace.id,
    btrim(create_workspace.name),
    create_workspace.time_zone,
    create_workspace.country,
    case when create_workspace.country in ('US', 'CA') then 'letter' else 'a4' end
  );
  insert into public.memberships (workspace_id, account_id, role) values (create_workspace.id, me, 'owner');
  insert into public.entitlements (workspace_id, trial_ends_at)
    values (create_workspace.id, now() + interval '504 hours');
  insert into public.onboarding (workspace_id) values (create_workspace.id);
  insert into public.goals (workspace_id) values (create_workspace.id);
  return create_workspace.id;
end $$;

-- The plan in force. The trial gives Pro until its last moment.
create function public.current_plan(workspace uuid) returns public.plan_name
language sql stable set search_path = ''
as $$
  select case
    when e.paid_plan <> 'free' and (e.access_until is null or e.access_until > now()) then e.paid_plan
    when e.trial_ends_at > now() then 'pro'
    else 'free'
  end::public.plan_name
  from public.entitlements e where e.workspace_id = workspace
$$;

-- A device asks for rows with sync_id >= its last horizon and < this one.
-- Every transaction below the horizon has ended, so nothing can appear there
-- later. After a move to another database the numbers start again; the device
-- must then load everything once.
create function public.sync_horizon() returns bigint
language sql stable set search_path = ''
as $$ select pg_snapshot_xmin(pg_current_snapshot())::text::bigint $$;

-- Row-level security ---------------------------------------------------------

alter table public.accounts enable row level security;
alter table public.workspaces enable row level security;
alter table public.memberships enable row level security;
alter table public.entitlements enable row level security;
alter table public.onboarding enable row level security;
alter table public.goals enable row level security;
alter table public.profile_facts enable row level security;
alter table public.writing_samples enable row level security;
alter table public.change_history enable row level security;

create policy read_own on public.accounts for select to authenticated using (id = (select auth.uid()));
create policy change_own on public.accounts for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy read on public.workspaces for select to authenticated using (private.can_read(id));
create policy change on public.workspaces for update to authenticated
  using (private.can_manage(id)) with check (private.can_manage(id));

create policy read on public.memberships for select to authenticated using (private.can_read(workspace_id));
create policy read on public.entitlements for select to authenticated using (private.can_read(workspace_id));
create policy read on public.change_history for select to authenticated using (private.can_read(workspace_id));

create policy read on public.onboarding for select to authenticated using (private.can_read(workspace_id));
create policy change on public.onboarding for update to authenticated
  using (private.can_manage(workspace_id)) with check (private.can_manage(workspace_id));

create policy read on public.goals for select to authenticated using (private.can_read(workspace_id));
create policy change on public.goals for update to authenticated
  using (private.can_manage(workspace_id)) with check (private.can_manage(workspace_id));

-- A suggestion, and where a fact came from, are set by the server only.
create policy read on public.profile_facts for select to authenticated using (private.can_read(workspace_id));
create policy add on public.profile_facts for insert to authenticated
  with check (private.can_edit(workspace_id) and state = 'confirmed' and source = 'typed');
create policy change on public.profile_facts for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));

create policy read on public.writing_samples for select to authenticated using (private.can_read(workspace_id));
create policy add on public.writing_samples for insert to authenticated with check (private.can_edit(workspace_id));
create policy change on public.writing_samples for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));

-- Names of the people in a shared workspace, and nothing else about them.
create view public.people with (security_barrier) as
  select a.id, a.name from public.accounts a
  where a.id = (select auth.uid()) or private.shares_workspace(a.id);

-- Grants: which columns the app may write ------------------------------------

grant select on
  public.accounts, public.workspaces, public.memberships, public.entitlements, public.onboarding,
  public.goals, public.profile_facts, public.writing_samples, public.change_history, public.people
  to authenticated;

grant update (name, region, date_style, number_style, clock24, week_starts_on, time_zone, single_key_shortcuts)
  on public.accounts to authenticated;
grant update (name, accent_color, currency, time_zone, country, date_style, number_style, paper_size,
  works_with_team, lead_origins, legal_name, address, contact_email, phone, tax_id_label, tax_id)
  on public.workspaces to authenticated;
grant update (about_you, rates, origins, setup_skipped_at, finished_at) on public.onboarding to authenticated;
grant update (income_minor, income_currency, projects_per_month) on public.goals to authenticated;
grant insert (id, workspace_id, kind, fields, use_in_proposals, position) on public.profile_facts to authenticated;
grant update (fields, use_in_proposals, position, deleted_at) on public.profile_facts to authenticated;
grant insert (id, workspace_id, name, body, is_default) on public.writing_samples to authenticated;
grant update (name, body, is_default, deleted_at) on public.writing_samples to authenticated;

grant all on all tables in schema public to service_role;
grant execute on function
  private.my_role(uuid), private.can_read(uuid), private.can_edit(uuid), private.can_manage(uuid),
  private.shares_workspace(uuid), private.is_time_zone(text)
  to authenticated, service_role;
grant execute on function
  public.create_workspace(uuid, text, text, text), public.current_plan(uuid), public.sync_horizon()
  to authenticated, service_role;
