-- Busy times, booking pages and bookings.
-- docs/prd/04_pipeline_clients_followups.md, sections 3.7, 3.8, 4.8 and 4.9.
--
-- A visitor has no account. The public page calls the functions in the part
-- "The public page"; a visitor reads and changes nothing in any other way.

create schema if not exists extensions;
create extension if not exists btree_gist with schema extensions;

-- What a booking page is made of ----------------------------------------------

create function private.good_hours(hours jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  -- {"1": [["10:00", "17:00"]]}: the ranges of each weekday, 1 is Monday.
  select coalesce(jsonb_typeof(hours) = 'object' and not exists (
    select 1 from jsonb_each(hours) d where not coalesce(d.key in ('1', '2', '3', '4', '5', '6', '7')
      and jsonb_typeof(d.value) = 'array' and jsonb_array_length(d.value) <= 6
      and not exists (select 1 from jsonb_array_elements(d.value) with ordinality r (range, n) where not coalesce(
        r.range ->> 0 ~ '^([01]\d|2[0-3]):[0-5]\d$' and r.range ->> 1 ~ '^(([01]\d|2[0-3]):[0-5]\d|24:00)$' and r.range ->> 0 < r.range ->> 1
          -- In order and apart.
          and not exists (select 1 from jsonb_array_elements(d.value) with ordinality o (range, n) where o.n < r.n and o.range ->> 1 > r.range ->> 0), false)),
      false)), false)
$$;

create function private.good_days_off(days jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(jsonb_typeof(days) = 'array' and jsonb_array_length(days) <= 100 and not exists (
    select 1 from jsonb_array_elements(days) d where not coalesce(
      d ->> 'from' ~ '^\d{4}-\d\d-\d\d$' and d ->> 'to' ~ '^\d{4}-\d\d-\d\d$' and d ->> 'from' <= d ->> 'to'
        and char_length(coalesce(d ->> 'label', '')) <= 60, false)), false)
$$;

create function private.good_types(types jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(jsonb_typeof(types) = 'array' and jsonb_array_length(types) <= 20 and pg_column_size(types) < 60000
    and (select count(distinct t ->> 'slug') = count(*) and count(distinct t ->> 'id') = count(*) from jsonb_array_elements(types) t)
    and not exists (select 1 from jsonb_array_elements(types) t where not coalesce(
      char_length(t ->> 'id') between 1 and 40
      and char_length(btrim(t ->> 'name')) between 1 and 60
      and t ->> 'slug' ~ '^[a-z0-9][a-z0-9-]{0,59}$' and t ->> 'slug' <> 'manage'
      and char_length(t ->> 'about') <= 300
      and (t ->> 'minutes')::integer between 5 and 480 and (t ->> 'minutes')::integer % 5 = 0
      and (t ->> 'before')::integer in (0, 5, 10, 15, 30, 60) and (t ->> 'after')::integer in (0, 5, 10, 15, 30, 60)
      and (t ->> 'notice')::integer between 0 and 336
      and (t ->> 'ahead')::integer between 1 and 180
      and (t ->> 'most')::integer between 1 and 20
      and (t ->> 'every')::integer in (15, 30, 60)
      and t ->> 'place' in ('video', 'phone', 'person', 'later')
      and char_length(t ->> 'where') <= 300
      and (t ->> 'place' <> 'video' or t ->> 'where' ~ '^https://\S+$')
      and (t ->> 'place' <> 'person' or btrim(t ->> 'where') <> '')
      and (t ->> 'remind')::integer in (0, 1, 24)
      and char_length(t ->> 'note') <= 500
      and jsonb_typeof(t -> 'on') = 'boolean'
      and jsonb_typeof(t -> 'questions') = 'array' and jsonb_array_length(t -> 'questions') <= 5
      and not exists (select 1 from jsonb_array_elements(t -> 'questions') q where not coalesce(
        q ->> 'kind' in ('short', 'long', 'choice', 'phone') and char_length(btrim(q ->> 'label')) between 1 and 120
        and jsonb_typeof(q -> 'required') = 'boolean'
        and (q ->> 'kind' <> 'choice' or jsonb_array_length(q -> 'options') between 2 and 20), false)), false)), false)
$$;

create table public.booking_pages (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  slug text not null unique check (slug ~ '^[a-z][a-z0-9-]{2,39}$' and slug not in (
    'admin', 'api', 'app', 'book', 'booking', 'help', 'manage', 'new', 'settings', 'support', 'tapish', 'www')),
  is_on boolean not null default false,
  intro text not null default '' check (char_length(intro) <= 300),
  privacy_url text not null default '' check (privacy_url = '' or privacy_url ~ '^https://\S+$' and char_length(privacy_url) <= 300),
  -- Until how many hours before the start a visitor can change it.
  cutoff_hours smallint not null default 2 check (cutoff_hours between 0 and 72),
  time_zone text not null check (private.is_time_zone(time_zone)),
  hours jsonb not null default '{"1":[["10:00","17:00"]],"2":[["10:00","17:00"]],"3":[["10:00","17:00"]],"4":[["10:00","17:00"]],"5":[["10:00","17:00"]]}'
    check (private.good_hours(hours)),
  days_off jsonb not null default '[]' check (private.good_days_off(days_off)),
  types jsonb not null default '[]' check (private.good_types(types)),
  -- The person saw the emails that visitors get (Rule M14).
  emails_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  unique (workspace_id, account_id)
);

-- A name that was changed leads to the new page for 90 days.
create table private.old_slugs (
  slug text primary key,
  page_id uuid not null references public.booking_pages on delete cascade,
  until timestamptz not null default now() + interval '90 days'
);

create table public.busy_times (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  all_day boolean not null default false,
  label text not null default '' check (char_length(label) <= 60),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  check (ends_at > starts_at and ends_at <= starts_at + interval '32 days')
);
create index busy_times_sync on public.busy_times (workspace_id, sync_id, id);
create index busy_times_person on public.busy_times (account_id, ends_at) where deleted_at is null;

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  page_id uuid references public.booking_pages on delete set null,
  type_id text not null,
  -- As they were when it was booked.
  title text not null,
  place text not null check (place in ('video', 'phone', 'person', 'later')),
  place_words text not null default '',
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  -- With the gaps before and after.
  blocked tstzrange not null,
  -- "held": the visitor has to confirm by email first. Nobody sees it.
  state text not null check (state in ('held', 'confirmed', 'cancelled')),
  -- How it was confirmed: by the link, known before, or on the screen only.
  how text not null check (how in ('link', 'known', 'screen')),
  visitor_name text not null check (char_length(btrim(visitor_name)) between 1 and 120),
  visitor_email text not null,
  visitor_phone text not null default '' check (char_length(visitor_phone) <= 40),
  visitor_zone text not null,
  -- [{"label", "answer"}]. Untrusted words.
  answers jsonb not null default '[]',
  lead_id uuid,
  client_id uuid,
  task_id uuid,
  moves smallint not null default 0,
  -- [{"at", "what": "booked" | "moved", "from", "to", "by"}]
  history jsonb not null default '[]',
  cancelled_at timestamptz,
  cancelled_by text check (cancelled_by in ('visitor', 'member', 'notMe')),
  cancelled_name text,
  cancel_reason text check (char_length(cancel_reason) <= 300),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete set null (lead_id),
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete set null (client_id),
  -- Rule B4: the database refuses a double booking too.
  exclude using gist (account_id extensions.gist_uuid_ops with =, blocked with &&) where (state in ('held', 'confirmed'))
);
create index bookings_sync on public.bookings (workspace_id, sync_id, id);
create index bookings_person on public.bookings (account_id, starts_at) where state = 'confirmed';

-- What only the server knows about a booking.
create table private.booking_links (
  booking_id uuid primary key references public.bookings on delete cascade,
  -- In the emails and in the address of the visitor's page.
  key text not null unique default encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'),
  -- Only in "Confirm your booking".
  confirm_key text not null unique default encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'),
  held_until timestamptz,
  -- A later try moved the hold.
  held_moved boolean not null default false,
  not_me_at timestamptz,
  remind_at timestamptz
);

create table private.booking_mails (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  booking_id uuid not null references public.bookings on delete cascade,
  kind text not null check (kind in ('confirm', 'booked', 'moved', 'cancelled', 'reminder')),
  email text not null,
  facts jsonb not null default '{}',
  sequence smallint not null default 0,
  state text not null default 'queued' check (state in ('queued', 'sending', 'sent', 'failed', 'dropped')),
  send_at timestamptz not null default now(),
  taken_at timestamptz,
  tries smallint not null default 0,
  provider_id text,
  created_at timestamptz not null default now()
);
create index booking_mails_due on private.booking_mails (send_at) where state in ('queued', 'sending');
create index booking_mails_day on private.booking_mails (workspace_id, created_at);

-- Two in seven days switch the emails to unverified addresses off (Rule M12).
create table private.booking_reports (workspace_id uuid not null references public.workspaces on delete cascade, at timestamptz not null default now());
-- A mark of the network address, never the address itself.
create table private.booking_tries (network text not null, at timestamptz not null default now());
create index booking_tries_network on private.booking_tries (network, at);

insert into private.mail_limits values
  ('hold_minutes', 30), ('confirm_a_day', 3), ('booking_mails', 100), ('booking_tries', 10), ('open_bookings', 3), ('booking_moves', 3), ('booking_reports', 2);

-- Triggers and access ----------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['busy_times', 'bookings'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
  end loop;
  create trigger stamp before insert or update on public.booking_pages for each row execute function private.stamp();
  foreach t in array array['busy_times', 'bookings', 'booking_pages'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['old_slugs', 'booking_links', 'booking_mails', 'booking_reports', 'booking_tries'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;

create policy read on public.booking_pages for select to authenticated using (private.can_read(workspace_id));
create policy add on public.booking_pages for insert to authenticated
  with check (account_id = (select auth.uid()) and private.can_edit(workspace_id));
create policy change on public.booking_pages for update to authenticated
  using (account_id = (select auth.uid()) and private.can_edit(workspace_id))
  with check (account_id = (select auth.uid()) and private.can_edit(workspace_id));
grant insert (workspace_id, account_id, slug, time_zone, types) on public.booking_pages to authenticated;
grant update (slug, is_on, intro, privacy_url, cutoff_hours, time_zone, hours, days_off, types, emails_seen_at) on public.booking_pages to authenticated;

-- The words of a busy time are the person's own (CAL-03).
create policy read on public.busy_times for select to authenticated using (account_id = (select auth.uid()) and private.can_read(workspace_id));
create policy add on public.busy_times for insert to authenticated
  with check (account_id = (select auth.uid()) and private.can_edit(workspace_id));
create policy change on public.busy_times for update to authenticated
  using (account_id = (select auth.uid()) and private.can_edit(workspace_id))
  with check (account_id = (select auth.uid()) and private.can_edit(workspace_id));
grant insert (id, workspace_id, starts_at, ends_at, all_day, label) on public.busy_times to authenticated;
grant update (starts_at, ends_at, all_day, label, deleted_at) on public.busy_times to authenticated;

-- A held time has no screen (Rule B6).
create policy read on public.bookings for select to authenticated using (state <> 'held' and private.can_read(workspace_id));

create or replace function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates',
  'clients', 'contacts', 'tasks', 'messages', 'suppressions', 'sequences', 'enrolments',
  'automations', 'approvals', 'activity', 'notices', 'busy_times', 'bookings'), false) $$;

do $$
declare
  source text := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed text := replace(source, '''notices'')', '''notices'', ''busy_times'', ''bookings'')');
begin
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;

alter table public.tasks
  drop constraint tasks_cancelled_check,
  add constraint tasks_cancelled_check check (cancelled in ('leadLost', 'booking'));

create function private.guard_page() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.slug <> old.slug then
    delete from private.old_slugs where slug = new.slug and page_id = new.id;
    insert into private.old_slugs (slug, page_id) values (old.slug, new.id)
      on conflict (slug) do update set page_id = excluded.page_id, until = now() + interval '90 days';
  end if;
  if exists (select 1 from private.old_slugs o where o.slug = new.slug and o.page_id <> new.id and o.until > now()) then
    raise exception 'slug_taken' using errcode = 'unique_violation';
  end if;
  if (select count(*) from jsonb_array_elements(new.types) t where (t ->> 'on')::boolean) > 1
    and coalesce(public.current_plan(new.workspace_id), 'free') = 'free' and auth.uid() is not null
    and (tg_op = 'INSERT' or new.types is distinct from old.types) then
    raise exception 'plan' using errcode = 'check_violation';
  end if;
  if new.is_on and (new.emails_seen_at is null
    or not exists (select 1 from jsonb_array_elements(new.types) t where (t ->> 'on')::boolean)
    or not exists (select 1 from jsonb_each(new.hours) d where jsonb_array_length(d.value) > 0)) then
    if tg_op = 'UPDATE' and old.is_on then new.is_on := false; -- The last type or hour went away.
    else raise exception 'not_ready' using errcode = 'check_violation'; end if;
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.booking_pages for each row execute function private.guard_page();

-- Which times are free -------------------------------------------------------------

-- Rule B3. "but" leaves one booking out: the one that is being moved.
create function private.free_times(page public.booking_pages, kind jsonb, first_day date, last_day date, moment timestamptz, but uuid default null)
returns setof timestamptz
language sql stable security definer set search_path = ''
as $$
  with days as (
    select d::date as day from generate_series(
      greatest(first_day, (moment at time zone page.time_zone)::date)::timestamp,
      least(last_day, (moment at time zone page.time_zone)::date + (kind ->> 'ahead')::integer)::timestamp, interval '1 day') d
    where not exists (select 1 from jsonb_array_elements(page.days_off) o where d::date between (o ->> 'from')::date and (o ->> 'to')::date)
      and (select count(*) from public.bookings b where b.account_id = page.account_id and b.type_id = kind ->> 'id' and b.state = 'confirmed'
        and b.id is distinct from but and (b.starts_at at time zone page.time_zone)::date = d::date) < (kind ->> 'most')::integer
  ), starts as (
    select distinct s.local, s.local at time zone page.time_zone as at,
      (d.day::timestamp + (r ->> 1)::interval) at time zone page.time_zone as until
    from days d, jsonb_array_elements(coalesce(page.hours -> extract(isodow from d.day)::integer::text, '[]')) r,
      generate_series(d.day::timestamp + (r ->> 0)::interval, d.day::timestamp + (r ->> 1)::interval, make_interval(mins => (kind ->> 'every')::integer)) s (local)
  )
  select f.at from (
    select s.at, tstzrange(s.at - make_interval(mins => (kind ->> 'before')::integer),
        s.at + make_interval(mins => (kind ->> 'minutes')::integer + (kind ->> 'after')::integer)) as blocked,
      tstzrange(s.at, s.at + make_interval(mins => (kind ->> 'minutes')::integer)) as meeting
    from starts s
    where s.at at time zone page.time_zone = s.local -- Not in the hour that a clock change leaves out.
      and s.at + make_interval(mins => (kind ->> 'minutes')::integer) <= s.until
      and s.at >= moment + make_interval(hours => (kind ->> 'notice')::integer)
  ) f
  where not exists (select 1 from public.bookings b where b.account_id = page.account_id and b.id is distinct from but
      and (b.state = 'confirmed' or b.state = 'held' and exists (select 1 from private.booking_links k where k.booking_id = b.id and k.held_until > moment))
      and b.blocked && f.blocked)
    and not exists (select 1 from public.busy_times t where t.account_id = page.account_id and t.deleted_at is null
      and tstzrange(t.starts_at, t.ends_at) && f.meeting)
  order by f.at
$$;

-- What a booking does ----------------------------------------------------------------

create function private.booking_mail_on() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from private.server_settings where key = 'mail_domain') $$;

-- Queues an email to the visitor when the address may get one.
create function private.mail_booking(b public.bookings, kind text, facts jsonb, moment timestamptz) returns boolean
language plpgsql security definer set search_path = ''
as $$
begin
  if not private.booking_mail_on() or private.blocked_for(b.workspace_id, b.visitor_email) is not null then return false; end if;
  -- One that was confirmed on the screen only is not proof of an address.
  if kind <> 'confirm' and not exists (select 1 from private.addresses a where a.workspace_id = b.workspace_id and a.email = b.visitor_email and a.wrote_at is not null) then return false; end if;
  if (select count(*) from private.booking_mails m where m.workspace_id = b.workspace_id and m.created_at > moment - interval '1 day') >= private.mail_limit('booking_mails') then return false; end if;
  insert into private.booking_mails (workspace_id, booking_id, kind, email, facts, sequence, send_at, created_at)
  values (b.workspace_id, b.id, kind, b.visitor_email, facts, b.moves + case when kind = 'cancelled' then 1 else 0 end, moment, moment);
  return true;
end $$;

-- Rule B5: what a confirmed booking creates.
create function private.confirm_booking(booking uuid, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  b public.bookings;
  zone text;
  lead uuid;
  client uuid;
  task uuid := gen_random_uuid();
  words text;
  remind integer;
begin
  select * into b from public.bookings x where x.id = booking for update;
  select p.time_zone, (t ->> 'remind')::integer into zone, remind from public.booking_pages p left join jsonb_array_elements(p.types) t on t ->> 'id' = b.type_id where p.id = b.page_id;
  select l.id into lead from public.leads l where l.workspace_id = b.workspace_id and lower(l.client_email) = b.visitor_email
    and l.deleted_at is null and l.stage not in ('won', 'lost', 'dismissed') order by l.updated_at desc limit 1;
  if lead is null then
    select c.id into client from public.contacts p join public.clients c on c.id = p.client_id
    where p.workspace_id = b.workspace_id and lower(p.email) = b.visitor_email and p.deleted_at is null and c.deleted_at is null limit 1;
  end if;
  if lead is null and client is null then
    lead := gen_random_uuid();
    select string_agg((a ->> 'label') || E'\n' || (a ->> 'answer'), E'\n\n') into words from jsonb_array_elements(b.answers) a where a ->> 'answer' <> '';
    insert into public.leads (id, workspace_id, title, description, source, client_name, client_email, client_phone)
    values (lead, b.workspace_id, left(b.title || ' with ' || b.visitor_name, 200), left(coalesce(words, ''), 20000), 'booking', b.visitor_name, b.visitor_email, nullif(b.visitor_phone, ''));
  end if;
  insert into public.tasks (id, workspace_id, title, lead_id, client_id, kind, due_on, due_at, time_zone, next_step, created_by)
  values (task, b.workspace_id, left(b.title || ' with ' || b.visitor_name, 200), lead, client, 'booking', (b.starts_at at time zone zone)::date, (b.starts_at at time zone zone)::time, zone,
    lead is not null and not exists (select 1 from public.tasks t where t.lead_id = lead and t.next_step and t.done_at is null and t.deleted_at is null), b.account_id);
  update public.bookings set state = 'confirmed', lead_id = lead, client_id = client, task_id = task,
    history = history || jsonb_build_array(jsonb_build_object('at', moment, 'what', 'booked', 'to', b.starts_at)) where id = b.id returning * into b;
  update private.booking_links set held_until = null,
    remind_at = case when remind > 0 and b.starts_at - make_interval(hours => remind) > moment then b.starts_at - make_interval(hours => remind) end where booking_id = b.id;
  perform private.stop_record(lead, client, 'booked');
  insert into public.notices (workspace_id, account_id, kind, words, lead_id, client_id)
  select b.workspace_id, b.account_id, 'booked', left(b.title || ' with ' || b.visitor_name, 300), lead, client
  from public.accounts a where a.id = b.account_id and not 'booked' = any (a.notices_off);
  perform private.fire('booked', b.workspace_id, lead, client, null, b.id::text, '{}');
  perform private.mail_booking(b, 'booked', '{}', moment);
end $$;

create function private.close_booking(booking uuid, who text, who_name text, why text, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare b public.bookings;
begin
  update public.bookings set state = 'cancelled', cancelled_at = moment, cancelled_by = who, cancelled_name = who_name, cancel_reason = nullif(btrim(why), '')
  where id = booking and state = 'confirmed' returning * into b;
  if b.id is null then return; end if;
  update private.booking_links set remind_at = null where booking_id = b.id;
  update private.booking_mails set state = 'dropped' where booking_id = b.id and state = 'queued';
  update public.tasks set done_at = moment, cancelled = 'booking' where id = b.task_id and done_at is null;
  if who <> 'notMe' then perform private.mail_booking(b, 'cancelled', jsonb_build_object('by', who), moment); end if;
  if who <> 'member' then
    insert into public.notices (workspace_id, account_id, kind, words, lead_id, client_id)
    select b.workspace_id, b.account_id, 'booked', left('Cancelled: ' || b.title || ' with ' || b.visitor_name, 300), b.lead_id, b.client_id
    from public.accounts a where a.id = b.account_id and not 'booked' = any (a.notices_off);
  end if;
end $$;

-- True when the new time was free and is now taken (Rule B7).
create function private.shift_booking(booking uuid, starts timestamptz, who text, moment timestamptz) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  b public.bookings;
  page public.booking_pages;
  kind jsonb;
  length interval;
  was timestamptz;
begin
  select * into b from public.bookings x where x.id = booking;
  perform pg_advisory_xact_lock(hashtextextended(b.account_id::text, 10));
  select * into b from public.bookings x where x.id = booking for update;
  select * into page from public.booking_pages p where p.id = b.page_id;
  select t into kind from jsonb_array_elements(page.types) t where t ->> 'id' = b.type_id;
  length := b.ends_at - b.starts_at;
  was := b.starts_at;
  -- The length stays the one that was booked.
  if kind is null then return false; end if;
  kind := kind || jsonb_build_object('minutes', extract(epoch from length)::integer / 60);
  if not exists (select 1 from private.free_times(page, kind, (starts at time zone page.time_zone)::date, (starts at time zone page.time_zone)::date, moment, b.id) f where f = starts) then return false; end if;
  update public.bookings set starts_at = starts, ends_at = starts + length, moves = moves + 1,
    blocked = tstzrange(starts - make_interval(mins => (kind ->> 'before')::integer), starts + length + make_interval(mins => (kind ->> 'after')::integer)),
    history = history || jsonb_build_array(jsonb_build_object('at', moment, 'what', 'moved', 'from', was, 'to', starts, 'by', who))
  where id = b.id returning * into b;
  update public.tasks set due_on = (starts at time zone page.time_zone)::date, due_at = (starts at time zone page.time_zone)::time, time_zone = page.time_zone
  where id = b.task_id and done_at is null;
  update private.booking_links set remind_at = case when (kind ->> 'remind')::integer > 0 and starts - make_interval(hours => (kind ->> 'remind')::integer) > moment
    then starts - make_interval(hours => (kind ->> 'remind')::integer) end where booking_id = b.id;
  update private.booking_mails set state = 'dropped' where booking_id = b.id and state = 'queued' and booking_mails.kind = 'reminder';
  perform private.mail_booking(b, 'moved', jsonb_build_object('was', was), moment);
  if who = 'visitor' then
    insert into public.notices (workspace_id, account_id, kind, words, lead_id, client_id)
    select b.workspace_id, b.account_id, 'booked', left('Moved: ' || b.title || ' with ' || b.visitor_name, 300), b.lead_id, b.client_id
    from public.accounts a where a.id = b.account_id and not 'booked' = any (a.notices_off);
  end if;
  return true;
end $$;

-- The public page ----------------------------------------------------------------------

create function private.find_page(name text) returns public.booking_pages
language sql stable security definer set search_path = ''
as $$
  select p.* from public.booking_pages p
  join public.memberships m on m.workspace_id = p.workspace_id and m.account_id = p.account_id and m.state = 'active' and m.role <> 'viewer'
  join public.workspaces w on w.id = p.workspace_id
  where p.is_on and (p.slug = find_page.name or p.id = (select o.page_id from private.old_slugs o where o.slug = find_page.name and o.until > now()))
  limit 1
$$;

-- What a visitor may know of a page.
create function public.booking_page(name text) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare p public.booking_pages := private.find_page(name);
begin
  if p.id is null then return null; end if;
  return (select jsonb_build_object('name', p.slug, 'person', coalesce(nullif(a.name, ''), w.name), 'business', w.name, 'intro', p.intro, 'privacy', p.privacy_url,
      'zone', p.time_zone, 'free', coalesce(public.current_plan(w.id), 'free') = 'free',
      'types', (select coalesce(jsonb_agg(jsonb_build_object('slug', t ->> 'slug', 'name', t ->> 'name', 'about', t ->> 'about', 'minutes', (t ->> 'minutes')::integer,
        'ahead', (t ->> 'ahead')::integer, 'place', t ->> 'place', 'where', case when t ->> 'place' = 'person' then t ->> 'where' end, 'questions', t -> 'questions') order by n), '[]')
        from jsonb_array_elements(p.types) with ordinality x (t, n) where (t ->> 'on')::boolean))
    from public.accounts a, public.workspaces w where a.id = p.account_id and w.id = p.workspace_id);
end $$;

-- The free times of up to 45 days. With the link of a booking: where it can move to.
create function public.booking_times(name text, type text, first_day date, last_day date, link text default null) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  p public.booking_pages;
  kind jsonb;
  b public.bookings;
begin
  if link is not null then
    select x.* into b from public.bookings x join private.booking_links k on k.booking_id = x.id where k.key = link and x.state = 'confirmed';
    select * into p from public.booking_pages x where x.id = b.page_id;
    select t || jsonb_build_object('minutes', extract(epoch from b.ends_at - b.starts_at)::integer / 60) into kind from jsonb_array_elements(p.types) t where t ->> 'id' = b.type_id;
  else
    p := private.find_page(name);
    select t into kind from jsonb_array_elements(p.types) t where t ->> 'slug' = type and (t ->> 'on')::boolean;
  end if;
  if p.id is null or kind is null then return null; end if;
  return (select coalesce(jsonb_agg(f), '[]') from private.free_times(p, kind, first_day, least(last_day, first_day + 45), now(), b.id) f);
end $$;

create function private.network() returns text
language sql stable set search_path = ''
as $$
  select encode(sha256(coalesce(h ->> 'cf-connecting-ip', btrim(split_part(h ->> 'x-forwarded-for', ',', 1)), '')::bytea), 'hex')
  from (select coalesce(nullif(current_setting('request.headers', true), ''), '{}')::jsonb as h) x
$$;

-- Rules B4, B6 and B8. The answer says nothing about an address:
-- "sent" stands for an email that went and for one that did not.
create function public.make_booking(name text, type text, starts timestamptz, zone text, details jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  p public.booking_pages;
  kind jsonb;
  moment timestamptz := now();
  mailbox text := lower(btrim(details ->> 'email'));
  visitor text := btrim(details ->> 'name');
  need text := btrim(details ->> 'need');
  phone text := btrim(coalesce(details ->> 'phone', ''));
  told jsonb;
  known boolean;
  by_mail boolean;
  b public.bookings;
  held uuid;
  mark text := private.network();
  ends timestamptz;
  around tstzrange;
begin
  -- A field that people do not see.
  if coalesce(details ->> 'website', '') <> '' then return '{"state":"person"}'; end if;
  if (select count(*) from private.booking_tries t where t.network = mark and t.at > moment - interval '1 hour') >= private.mail_limit('booking_tries') then return '{"state":"tries"}'; end if;
  insert into private.booking_tries (network) values (mark);

  p := private.find_page(name);
  if p.id is null then return '{"state":"off"}'; end if;
  select t into kind from jsonb_array_elements(p.types) t where t ->> 'slug' = type and (t ->> 'on')::boolean;
  if kind is null then return '{"state":"off"}'; end if;
  if coalesce(char_length(visitor), 0) not between 1 and 120 then return '{"state":"form","field":"name"}'; end if;
  if not private.is_email(mailbox) or char_length(mailbox) > 254 then return '{"state":"form","field":"email"}'; end if;
  if coalesce(char_length(need), 0) not between 1 and 2000 then return '{"state":"form","field":"need"}'; end if;
  if char_length(phone) > 40 or kind ->> 'place' = 'phone' and char_length(phone) < 5 then return '{"state":"form","field":"phone"}'; end if;
  if not private.is_time_zone(zone) then zone := p.time_zone; end if;
  if exists (select 1 from jsonb_array_elements(kind -> 'questions') with ordinality q (q, n)
    where char_length(coalesce(details -> 'answers' ->> (n::integer - 1), '')) > (case when q ->> 'kind' = 'long' then 2000 else 300 end)
      or (q ->> 'required')::boolean and btrim(coalesce(details -> 'answers' ->> (n::integer - 1), '')) = '') then return '{"state":"form","field":"answers"}'; end if;
  told := jsonb_build_array(jsonb_build_object('label', 'What do you need?', 'answer', need)) || coalesce((
    select jsonb_agg(jsonb_build_object('label', q ->> 'label', 'answer', btrim(coalesce(details -> 'answers' ->> (n::integer - 1), ''))) order by n)
    from jsonb_array_elements(kind -> 'questions') with ordinality q (q, n)), '[]');

  -- One at a time for each person that can be booked.
  perform pg_advisory_xact_lock(hashtextextended(p.account_id::text, 10));
  delete from public.bookings x using private.booking_links k where k.booking_id = x.id and x.account_id = p.account_id and x.state = 'held' and k.held_until <= moment;
  known := exists (select 1 from private.addresses a where a.workspace_id = p.workspace_id and a.email = mailbox and a.wrote_at is not null);
  by_mail := private.booking_mail_on() and (select count(*) from private.booking_reports r where r.workspace_id = p.workspace_id and r.at > moment - interval '7 days') < private.mail_limit('booking_reports');

  -- The same press twice.
  select x.* into b from public.bookings x where x.page_id = p.id and x.visitor_email = mailbox and x.starts_at = starts and x.type_id = kind ->> 'id' and x.state in ('held', 'confirmed');
  if b.id is not null then
    -- The key is given only while the first press is fresh: an address is no proof.
    return case when by_mail then '{"state":"sent"}'::jsonb
      when b.created_at > moment - interval '10 minutes' then jsonb_build_object('state', 'booked', 'link', (select k.key from private.booking_links k where k.booking_id = b.id))
      else '{"state":"taken"}' end;
  end if;
  select x.id into held from public.bookings x where x.page_id = p.id and x.visitor_email = mailbox and x.state = 'held';
  if (select count(*) from public.bookings x where x.page_id = p.id and x.visitor_email = mailbox and x.state = 'confirmed' and x.ends_at > moment)
    >= (case when known then private.mail_limit('open_bookings') else 1 end) then return '{"state":"most"}'; end if;
  if not exists (select 1 from private.free_times(p, kind, (starts at time zone p.time_zone)::date, (starts at time zone p.time_zone)::date, moment, held) f where f = starts) then return '{"state":"taken"}'; end if;
  ends := starts + make_interval(mins => (kind ->> 'minutes')::integer);
  around := tstzrange(starts - make_interval(mins => (kind ->> 'before')::integer), ends + make_interval(mins => (kind ->> 'after')::integer));

  if by_mail and not known then
    if held is not null then
      -- The hold moves; the first email still confirms it (Rule B8).
      update public.bookings set type_id = kind ->> 'id', title = kind ->> 'name', place = kind ->> 'place', place_words = kind ->> 'where', starts_at = starts, ends_at = ends, blocked = around,
        visitor_name = visitor, visitor_phone = phone, visitor_zone = zone, answers = told where id = held;
      update private.booking_links set held_moved = true where booking_id = held;
      return '{"state":"sent"}';
    end if;
    if private.blocked_for(p.workspace_id, mailbox) is not null
      or (select count(*) from private.booking_mails m where m.workspace_id = p.workspace_id and m.email = mailbox and m.kind = 'confirm' and m.created_at > moment - interval '1 day') >= private.mail_limit('confirm_a_day') then
      return '{"state":"sent"}';
    end if;
  end if;
  if by_mail and (select count(*) from private.booking_mails m where m.workspace_id = p.workspace_id and m.created_at > moment - interval '1 day') >= private.mail_limit('booking_mails') then return '{"state":"cap"}'; end if;

  insert into public.bookings (workspace_id, account_id, page_id, type_id, title, place, place_words, starts_at, ends_at, blocked, state, how,
    visitor_name, visitor_email, visitor_phone, visitor_zone, answers)
  values (p.workspace_id, p.account_id, p.id, kind ->> 'id', kind ->> 'name', kind ->> 'place', kind ->> 'where', starts, ends, around, 'held',
    case when known then 'known' when by_mail then 'link' else 'screen' end, visitor, mailbox, phone, zone, told) returning * into b;
  insert into private.booking_links (booking_id, held_until) values (b.id, moment + make_interval(mins => private.mail_limit('hold_minutes')));
  if by_mail and not known then
    perform private.mail_booking(b, 'confirm', '{}', moment);
    return '{"state":"sent"}';
  end if;
  perform private.confirm_booking(b.id, moment);
  if by_mail then return '{"state":"sent"}'; end if;
  return jsonb_build_object('state', 'booked', 'link', (select k.key from private.booking_links k where k.booking_id = b.id));
exception when exclusion_violation then
  return '{"state":"taken"}';
end $$;

-- BOOK-05. "look" changes nothing; a mail scanner opens links too.
create function public.booking_link(link text, action text default 'look', starts timestamptz default null, reason text default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  k private.booking_links;
  b public.bookings;
  p public.booking_pages;
  moment timestamptz := now();
  confirming boolean;
  result text := 'ok';
  person text;
begin
  select * into k from private.booking_links x where x.key = link or x.confirm_key = link for update;
  if k.booking_id is null then return '{"state":"unknown"}'; end if;
  confirming := k.confirm_key = link;
  select * into b from public.bookings x where x.id = k.booking_id for update;
  select * into p from public.booking_pages x where x.id = b.page_id;
  select coalesce(nullif(a.name, ''), w.name) into person from public.accounts a, public.workspaces w where a.id = b.account_id and w.id = b.workspace_id;
  if b.state = 'held' and k.held_until <= moment and k.not_me_at is null then
    return jsonb_build_object('state', 'expired', 'page', p.slug);
  end if;

  if action = 'confirm' and confirming and b.state = 'held' then
    insert into private.addresses (workspace_id, email, wrote_at) values (b.workspace_id, b.visitor_email, moment)
      on conflict (workspace_id, email) do update set wrote_at = coalesce(private.addresses.wrote_at, moment);
    perform private.confirm_booking(b.id, moment);
  elsif action = 'notMe' and k.not_me_at is null and b.ends_at > moment then
    update private.booking_links set not_me_at = moment where booking_id = b.id;
    if b.state = 'confirmed' then perform private.close_booking(b.id, 'notMe', null, null, moment);
    elsif b.state = 'held' then update public.bookings set state = 'cancelled', cancelled_by = 'notMe', cancelled_at = moment where id = b.id; end if;
    perform private.suppress(b.workspace_id, b.visitor_email, 'askedToStop');
    insert into private.booking_reports (workspace_id) values (b.workspace_id);
  elsif action = 'undoNotMe' and k.not_me_at > moment - interval '30 days' then
    update public.suppressions s set deleted_at = moment where s.workspace_id = b.workspace_id and s.email = b.visitor_email and s.reason = 'askedToStop' and s.deleted_at is null;
    update private.booking_links set not_me_at = null where booking_id = b.id;
    return jsonb_build_object('state', 'lifted', 'person', person);
  elsif action in ('move', 'cancel') and b.state = 'confirmed' and not confirming then
    if b.starts_at < moment + make_interval(hours => coalesce(p.cutoff_hours, 0)) then result := 'late';
    elsif action = 'cancel' then perform private.close_booking(b.id, 'visitor', b.visitor_name, left(reason, 300), moment);
    elsif b.moves >= private.mail_limit('booking_moves') then result := 'moves';
    elsif not private.shift_booking(b.id, starts, 'visitor', moment) then result := 'taken';
    end if;
  end if;

  select * into b from public.bookings x where x.id = b.id;
  select * into k from private.booking_links x where x.booking_id = b.id;
  return jsonb_build_object('result', result,
    'state', case when k.not_me_at is not null then 'notMe' when b.state = 'cancelled' then 'cancelled' when b.ends_at <= moment then 'past' else b.state end,
    'page', case when p.is_on then p.slug end, 'type', (select t ->> 'slug' from jsonb_array_elements(p.types) t where t ->> 'id' = b.type_id),
    'ahead', (select (t ->> 'ahead')::integer from jsonb_array_elements(p.types) t where t ->> 'id' = b.type_id),
    'title', b.title, 'person', person, 'starts', b.starts_at, 'ends', b.ends_at, 'zone', b.visitor_zone,
    'held_moved', k.held_moved, 'uid', b.id, 'moves', b.moves,
    'cancelled_at', b.cancelled_at, 'cancelled_by', b.cancelled_by)
    -- Before the link is pressed the page shows only what the visitor chose.
    || case when b.state = 'held' then '{}' else jsonb_build_object(
      'place', b.place, 'where', case when b.place = 'phone' then b.visitor_phone else b.place_words end,
      'note', (select t ->> 'note' from jsonb_array_elements(p.types) t where t ->> 'id' = b.type_id),
      'email', case when exists (select 1 from private.booking_mails m where m.booking_id = b.id and m.kind <> 'confirm' and m.state <> 'dropped') then b.visitor_email end,
      'screen', b.how = 'screen', 'link', k.key,
      'can', case when b.starts_at < moment + make_interval(hours => coalesce(p.cutoff_hours, 0)) then 'nothing' when b.moves >= private.mail_limit('booking_moves') then 'cancel' else 'all' end) end;
exception when exclusion_violation then
  return '{"state":"confirmed","result":"taken"}';
end $$;

-- In the app -----------------------------------------------------------------------------

create function public.my_free_times(page uuid, type text, first_day date, last_day date, booking uuid default null) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  p public.booking_pages;
  kind jsonb;
begin
  select * into p from public.booking_pages x where x.id = page;
  if p.id is null or not private.can_edit(p.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  select t into kind from jsonb_array_elements(p.types) t where t ->> 'id' = type;
  if kind is null then return '[]'; end if;
  if booking is not null then
    select kind || jsonb_build_object('minutes', extract(epoch from b.ends_at - b.starts_at)::integer / 60) into kind from public.bookings b where b.id = booking and b.workspace_id = p.workspace_id;
  end if;
  return (select coalesce(jsonb_agg(f), '[]') from private.free_times(p, kind, first_day, least(last_day, first_day + 45), now(), booking) f);
end $$;

create function private.my_booking(booking uuid) returns public.bookings
language plpgsql stable security definer set search_path = ''
as $$
declare b public.bookings;
begin
  select * into b from public.bookings x where x.id = booking and x.state <> 'held';
  if b.id is null or not (private.can_manage(b.workspace_id) or b.account_id = auth.uid() and private.can_edit(b.workspace_id)) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return b;
end $$;

create function public.move_booking(booking uuid, starts timestamptz) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare b public.bookings := private.my_booking(booking);
begin
  if b.state <> 'confirmed' or b.ends_at <= now() then return false; end if;
  return private.shift_booking(b.id, starts, 'member', now());
exception when exclusion_violation then return false;
end $$;

create function public.cancel_booking(booking uuid, reason text default null) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare b public.bookings := private.my_booking(booking);
begin
  if b.state <> 'confirmed' or b.ends_at <= now() then return false; end if;
  perform private.close_booking(b.id, 'member', (select a.name from public.accounts a where a.id = auth.uid()), left(reason, 300), now());
  return true;
end $$;

-- What the page setup shows.
create function public.booking_state(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not coalesce(private.can_read(workspace), false) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return jsonb_build_object('mail', private.booking_mail_on(),
    'screen_until', (select r.at + interval '7 days' from private.booking_reports r where r.workspace_id = workspace and r.at > now() - interval '7 days'
      order by r.at desc offset private.mail_limit('booking_reports') - 1 limit 1));
end $$;

-- Emails -----------------------------------------------------------------------------------

-- What is due for the function "mail". Reminders are made here.
create function public.booking_mail_work(most integer default 20, moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  due public.bookings;
  answer jsonb;
begin
  -- Answers go to the conversation of the lead or client.
  insert into private.conversations (workspace_id, lead_id, client_id, email, subject)
  select distinct b.workspace_id, b.lead_id, b.client_id, b.visitor_email, b.title from private.booking_mails m join public.bookings b on b.id = m.booking_id
  where m.state = 'queued' and m.kind <> 'confirm' and num_nonnulls(b.lead_id, b.client_id) = 1
    and not exists (select 1 from private.conversations c where c.workspace_id = b.workspace_id and c.email = b.visitor_email and (c.lead_id = b.lead_id or c.client_id = b.client_id));
  for due in select b.* from public.bookings b join private.booking_links k on k.booking_id = b.id where k.remind_at <= moment and b.state = 'confirmed' for update of b skip locked loop
    update private.booking_links set remind_at = null where booking_id = due.id;
    if due.starts_at > moment then perform private.mail_booking(due, 'reminder', '{}', moment); end if;
  end loop;
  -- A hold that ended needs no email, and neither does an address that asked to stop.
  update private.booking_mails m set state = 'dropped' where m.state = 'queued' and (
    m.kind = 'confirm' and not exists (select 1 from private.booking_links k join public.bookings b on b.id = k.booking_id
      where k.booking_id = m.booking_id and k.held_until > moment and b.state = 'held')
    or private.blocked_for(m.workspace_id, m.email) is not null);
  with taken as (
    update private.booking_mails m set state = 'sending', taken_at = moment, tries = tries + 1
    where m.id in (select q.id from private.booking_mails q where q.send_at <= moment and (q.state = 'queued' or q.state = 'sending' and q.taken_at < moment - interval '10 minutes')
      order by q.send_at limit most for update skip locked) returning m.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'kind', t.kind, 'to', t.email, 'to_name', b.visitor_name, 'from_name', private.sender_name(b.workspace_id, b.account_id),
    'from_address', s.address_name, 'person', coalesce(nullif(a.name, ''), w.name), 'business', w.name, 'postal', w.address, 'free', coalesce(public.current_plan(w.id), 'free') = 'free',
    'reply_key', (select c.key from private.conversations c where c.workspace_id = b.workspace_id and c.email = b.visitor_email and (c.lead_id = b.lead_id or c.client_id = b.client_id)
      order by c.last_at desc limit 1), 'uid', b.id, 'sequence', t.sequence, 'title', b.title, 'starts', b.starts_at, 'ends', b.ends_at, 'zone', b.visitor_zone, 'place', b.place,
    'where', case when b.place = 'phone' then b.visitor_phone else b.place_words end, 'note', coalesce((select x ->> 'note' from jsonb_array_elements(p.types) x where x ->> 'id' = b.type_id), ''),
    'page', p.slug, 'key', k.key, 'confirm_key', case when t.kind = 'confirm' then k.confirm_key end, 'was', t.facts ->> 'was', 'by', t.facts ->> 'by',
    'reason', case when b.cancelled_by = 'member' then b.cancel_reason end)), '[]') into answer
  from taken t join public.bookings b on b.id = t.booking_id join private.booking_links k on k.booking_id = b.id join public.workspaces w on w.id = b.workspace_id
    join public.accounts a on a.id = b.account_id join public.mail_settings s on s.workspace_id = w.id left join public.booking_pages p on p.id = b.page_id;
  return answer;
end $$;

create function public.booking_mail_done(mail uuid, provider text, problem text, moment timestamptz default now()) returns void
language sql security definer set search_path = ''
as $$
  update private.booking_mails m set provider_id = provider,
    state = case when problem is null then 'sent' when m.tries >= private.mail_limit('tries') then 'failed' else 'queued' end,
    send_at = case when problem is null then m.send_at else moment + make_interval(mins => m.tries * 5) end
  where m.id = mail
$$;

-- A bounce or a complaint about a booking email (Rule M12).
create function public.booking_mail_event(provider text, kind text) returns void
language plpgsql security definer set search_path = ''
as $$
declare m private.booking_mails;
begin
  select * into m from private.booking_mails x where x.provider_id = provider and x.state = 'sent' for update;
  if m.id is null or kind not in ('bounced', 'complained') then return; end if;
  update private.booking_mails set state = 'failed' where id = m.id;
  perform private.suppress(m.workspace_id, m.email, kind);
  if m.kind = 'confirm' then insert into private.booking_reports (workspace_id) values (m.workspace_id); end if;
end $$;

create or replace function private.wake_mail() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  url text := (select value from private.server_settings where key = 'mail_worker_url');
begin
  if url is null or not exists (select 1 from public.messages m where m.status in ('queued', 'sending') and m.send_at <= now())
    and not exists (select 1 from private.booking_mails m where m.state in ('queued', 'sending') and m.send_at <= now())
    and not exists (select 1 from private.booking_links k where k.remind_at <= now()) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret',
    (select value from private.server_settings where key = 'mail_worker_secret')), '{"task":"work"}'::jsonb;
end $$;

-- Takes away what nobody needs any more: holds that ended, tries and old names.
create function private.tidy_bookings() returns void
language sql security definer set search_path = ''
as $$
  delete from public.bookings b using private.booking_links k where k.booking_id = b.id and b.state = 'held' and k.held_until < now();
  delete from private.booking_tries where at < now() - interval '1 day';
  delete from private.old_slugs where until < now();
  delete from private.booking_reports where at < now() - interval '30 days';
$$;
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('bookings', '23 * * * *', 'select private.tidy_bookings()');
  end if;
end $$;

-- Who may call what ------------------------------------------------------------------------

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.free_times(public.booking_pages, jsonb, date, date, timestamptz, uuid), private.mail_booking(public.bookings, text, jsonb, timestamptz),
  private.confirm_booking(uuid, timestamptz), private.close_booking(uuid, text, text, text, timestamptz), private.shift_booking(uuid, timestamptz, text, timestamptz),
  private.find_page(text), private.my_booking(uuid), private.booking_mail_on(), private.network(), private.tidy_bookings(), private.wake_mail() from authenticated;
grant execute on function private.good_hours(jsonb), private.good_days_off(jsonb), private.good_types(jsonb), private.is_time_zone(text) to authenticated, service_role;

revoke execute on function public.booking_page(text), public.booking_times(text, text, date, date, text), public.make_booking(text, text, timestamptz, text, jsonb),
  public.booking_link(text, text, timestamptz, text) from public;
grant execute on function public.booking_page(text), public.booking_times(text, text, date, date, text), public.make_booking(text, text, timestamptz, text, jsonb),
  public.booking_link(text, text, timestamptz, text) to anon, authenticated, service_role;
revoke execute on function public.my_free_times(uuid, text, date, date, uuid), public.move_booking(uuid, timestamptz), public.cancel_booking(uuid, text), public.booking_state(uuid) from public, anon;
grant execute on function public.my_free_times(uuid, text, date, date, uuid), public.move_booking(uuid, timestamptz), public.cancel_booking(uuid, text), public.booking_state(uuid) to authenticated, service_role;
revoke execute on function public.booking_mail_work(integer, timestamptz), public.booking_mail_done(uuid, text, text, timestamptz), public.booking_mail_event(text, text) from public, anon, authenticated;
grant execute on function public.booking_mail_work(integer, timestamptz), public.booking_mail_done(uuid, text, text, timestamptz), public.booking_mail_event(text, text) to service_role;
