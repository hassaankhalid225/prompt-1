-- Email and follow-up sequences: docs/prd/04_pipeline_clients_followups.md,
-- sections 3.4, 3.5, 4.5 and 4.6.
--
-- Every rule about sending lives here, so that no caller can go around it. The
-- Edge Function "mail" only takes what mail_work gives it, hands it to the mail
-- service, and tells what happened. A device reads these records by sync and
-- asks for a send with a function.

-- Settings -------------------------------------------------------------------

-- What the workspace lets the app do by itself (decision 39).
create table public.autopilot (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  level text not null default 'assisted' check (level in ('manual', 'assisted', 'autopilot')),
  paused_at timestamptz,
  -- Automatic emails go out between these times on these days (1 is Monday),
  -- where the client is.
  opens time not null default '08:00',
  closes time not null default '18:00',
  days smallint[] not null default '{1,2,3,4,5}' check (cardinality(days) between 1 and 7 and days <@ '{1,2,3,4,5,6,7}'),
  -- How long an automatic email can still be stopped.
  cancel_minutes smallint not null default 10 check (cancel_minutes between 0 and 60),
  -- Null: as many as the plan allows.
  a_day smallint check (a_day >= 0),
  -- To one address in seven days.
  per_person smallint not null default 5 check (per_person between 1 and 7),
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  check (opens < closes)
);

create table public.mail_settings (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  -- The part before the @ of the address the workspace sends from.
  address_name text not null unique check (address_name ~ '^[a-z0-9][a-z0-9-]{1,28}[a-z0-9]$'),
  paused_until timestamptz,
  paused_for text check (paused_for in ('spam', 'bounces', 'staff')),
  updated_at timestamptz not null default now()
);

create table public.senders (
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null references public.accounts on delete cascade,
  with_business boolean not null default true,
  signature text not null default '' check (char_length(signature) <= 500),
  copy_replies boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (workspace_id, account_id)
);

create table private.mail_limits (key text primary key, value integer not null);
insert into private.mail_limits values
  ('free', 20), ('pro', 100), ('team', 300), ('new_workspace', 20), ('new_workspace_days', 14), ('first_emails', 5),
  ('undo_seconds', 10), ('pause_spam', 2), ('pause_bounces', 5), ('pause_days', 7), ('review_days', 14), ('tries', 3);

-- Words that a sender name or address may not hold (Rule M1).
create table private.reserved_words (word text primary key);
insert into private.reserved_words values
  ('tapish'), ('support'), ('billing'), ('security'), ('admin'), ('administrator'), ('postmaster'), ('abuse'), ('noreply'),
  ('helpdesk'), ('payments'), ('paypal'), ('stripe'), ('wise'), ('payoneer'), ('visa'), ('mastercard'), ('hsbc'), ('barclays'),
  ('citibank'), ('chase'), ('revolut'), ('upwork'), ('fiverr'), ('google'), ('microsoft'), ('apple'), ('amazon');

-- Where the worker is. Set once by hand at deployment.
create table private.server_settings (key text primary key, value text not null);

-- Words are compared without signs, and digits as the letters they look like.
create function private.is_reserved(name text) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from private.reserved_words w,
      -- The second half are Cyrillic letters that look like Latin ones.
      lateral (select translate(lower(normalize(name, nfkc)), '01345$@' || 'аеорсухі', 'oleassa' || 'aeopcyxi') as plain) n
    where w.word = any (regexp_split_to_array(n.plain, '[^a-z]+'))
      or w.word = regexp_replace(n.plain, '[^a-z]', '', 'g'))
$$;

create function private.start_mail(workspace uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  base text := (select left(trim(both '-' from regexp_replace(lower(w.name), '[^a-z0-9]+', '-', 'g')), 22)
    from public.workspaces w where w.id = workspace);
  name text;
begin
  insert into public.autopilot (workspace_id) values (workspace) on conflict do nothing;
  if exists (select 1 from public.mail_settings m where m.workspace_id = workspace) then return; end if;
  base := trim(both '-' from base);
  if char_length(base) < 3 or private.is_reserved(base) then base := 'studio'; name := null; else name := base; end if;
  loop
    if name is not null then
      insert into public.mail_settings (workspace_id, address_name) values (workspace, name) on conflict do nothing;
      exit when found;
    end if;
    name := base || '-' || substr(md5(gen_random_uuid()::text), 1, 5);
  end loop;
end $$;

-- Records --------------------------------------------------------------------

-- Emails and logged messages of a lead or a client, in one line of time.
create table public.messages (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid,
  client_id uuid,
  -- "loggedOut" and "loggedIn" went another way and were noted by hand.
  direction text not null check (direction in ('out', 'in', 'loggedOut', 'loggedIn')),
  status text not null check (status in ('draft', 'review', 'queued', 'sending', 'sent', 'delivered', 'delayed', 'bounced',
    'complained', 'notSent', 'cancelled', 'received', 'logged')),
  other_email text check (char_length(other_email) <= 254),
  other_name text not null default '' check (char_length(other_name) <= 120),
  subject text not null default '' check (char_length(subject) <= 200),
  body text not null default '' check (char_length(body) <= 20000),
  channel text check (channel in ('email', 'marketplace', 'whatsapp', 'phone', 'person', 'other')),
  -- When a logged message was, when an email arrived or went.
  happened_at timestamptz not null default now(),
  send_at timestamptz,
  sender_id uuid references public.accounts on delete set null,
  how text check (how in ('hand', 'approved', 'sequence')),
  enrolment_id uuid,
  -- "Sent by 'After a call', step 2" stays true when the sequence is gone.
  sequence_name text,
  step smallint,
  -- Why a step asks first: ask, firstEmail, missing, fillIn.
  asks text,
  -- Why the person may be written to (Rule M17).
  reason text check (reason in ('asked', 'worked', 'business')),
  is_first boolean not null default false,
  automatic_reply boolean not null default false,
  junk boolean not null default false,
  new_address boolean not null default false,
  -- The server has no mail service: nothing left it.
  simulated boolean not null default false,
  held text check (held in ('quietHours', 'dailyLimit', 'personLimit', 'paused', 'autopilotPaused')),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  check (num_nonnulls(lead_id, client_id) = 1),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade,
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index messages_sync on public.messages (workspace_id, sync_id, id);
create index messages_due on public.messages (send_at) where status in ('queued', 'sending');
create index messages_sent on public.messages (workspace_id, happened_at) where direction = 'out';
create index messages_address on public.messages (workspace_id, other_email);

create table private.conversations (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  lead_id uuid,
  client_id uuid,
  email text not null,
  subject text not null,
  key text not null unique default 'r' || translate(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), '-', ''),
  last_at timestamptz not null default now(),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade,
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index conversations_record on private.conversations (workspace_id, email, last_at desc);

-- What only the server needs to know about a message.
create table private.mail_items (
  message_id uuid primary key references public.messages on delete cascade,
  conversation_id uuid references private.conversations on delete set null,
  provider_id text unique,
  -- The Message-ID header, for the thread in the other mailbox.
  header_id text,
  tries smallint not null default 0,
  claimed_at timestamptz,
  problem text
);

-- What is known of an address in one workspace.
create table private.addresses (
  workspace_id uuid not null references public.workspaces on delete cascade,
  email text not null,
  -- A person saw a whole email to it and sent it (Rule M2).
  reviewed_at timestamptz,
  -- It wrote to the workspace (Rule M3).
  wrote_at timestamptz,
  primary key (workspace_id, email)
);

create table public.suppressions (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  email text not null check (char_length(email) <= 254 and email = lower(btrim(email)) and email like '%_@_%'),
  reason text not null default 'doNotContact' check (reason in ('bounced', 'complained', 'unsubscribed', 'askedToStop', 'doNotContact')),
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
create unique index suppressions_one on public.suppressions (workspace_id, email, reason) where deleted_at is null;
create index suppressions_sync on public.suppressions (workspace_id, sync_id, id);

create table private.stop_links (
  key text primary key default translate(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), '-', ''),
  workspace_id uuid not null references public.workspaces on delete cascade,
  email text not null,
  -- "followUps" stops what goes by itself; "all" stops every email.
  kind text not null check (kind in ('followUps', 'all')),
  sender_name text not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

-- Each notice of the mail service is handled once.
create table private.mail_events (id text primary key, at timestamptz not null default now());

-- Sequences ------------------------------------------------------------------

-- Steps are a list: {"id","kind":"wait","days"} | {"id","kind":"email",
-- "subject","body","auto"} | {"id","kind":"task","title","days"}.
create function private.good_steps(steps jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select jsonb_typeof(steps) = 'array' and jsonb_array_length(steps) <= 20 and pg_column_size(steps) <= 200000
    and not exists (
      select 1 from jsonb_array_elements(case when jsonb_typeof(steps) = 'array' then steps else '[]' end) s
      where not coalesce(case s ->> 'kind'
        when 'wait' then jsonb_typeof(s -> 'days') = 'number' and (s ->> 'days')::numeric between 1 and 365
          and (s ->> 'days')::numeric % 1 = 0
        when 'email' then char_length(s ->> 'subject') <= 200 and char_length(s ->> 'body') <= 20000
          and s ->> 'subject' !~ '[\n\r]' and jsonb_typeof(s -> 'auto') = 'boolean'
        when 'task' then char_length(s ->> 'title') <= 200 and jsonb_typeof(s -> 'days') = 'number'
          and (s ->> 'days')::numeric between 0 and 365 and (s ->> 'days')::numeric % 1 = 0
      end, false) or coalesce(char_length(s ->> 'id'), 0) not between 1 and 40)
$$;

create table public.sequences (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  target text not null check (target in ('leads', 'clients')),
  is_on boolean not null default false,
  send_at time not null default '10:00',
  steps jsonb not null default '[]' check (private.good_steps(steps)),
  starter text,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index sequences_sync on public.sequences (workspace_id, sync_id, id);
create unique index sequences_name on public.sequences (workspace_id, lower(name)) where deleted_at is null;

-- One lead or client in a sequence. It keeps the steps as the person saw them
-- when they pressed "Start": nothing else is ever sent for it.
create table public.enrolments (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  sequence_id uuid references public.sequences on delete set null,
  name text not null,
  lead_id uuid,
  client_id uuid,
  email text not null,
  person text not null default '',
  sender_id uuid references public.accounts on delete set null,
  state text not null default 'running' check (state in ('running', 'review', 'paused', 'finished', 'stopped')),
  -- Why it stopped.
  reason text,
  steps jsonb not null,
  -- The step that comes next, counted from 0, and when.
  position smallint not null default 0,
  next_at timestamptz,
  -- The day that waits are counted from, where the client is.
  base_day date not null,
  time_zone text not null,
  send_at time not null,
  -- [{"step","result","at","message"}]
  results jsonb not null default '[]',
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  check (num_nonnulls(lead_id, client_id) = 1),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete cascade,
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete cascade
);
create index enrolments_sync on public.enrolments (workspace_id, sync_id, id);
create index enrolments_due on public.enrolments (next_at) where state = 'running';
create unique index enrolments_one_lead on public.enrolments (lead_id) where state in ('running', 'review', 'paused');
create unique index enrolments_one_client on public.enrolments (client_id) where state in ('running', 'review', 'paused');
alter table public.messages add foreign key (enrolment_id) references public.enrolments on delete set null;

-- Triggers and access --------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['messages', 'suppressions', 'sequences', 'enrolments'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['autopilot', 'mail_settings', 'senders'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['mail_limits', 'reserved_words', 'server_settings', 'conversations', 'mail_items', 'addresses',
    'stop_links', 'mail_events'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;
create trigger history after update on public.sequences for each row execute function private.keep_history();

create policy change on public.autopilot for update to authenticated
  using (private.can_manage(workspace_id)) with check (private.can_manage(workspace_id));
grant update (paused_at, opens, closes, days, cancel_minutes, a_day, per_person) on public.autopilot to authenticated;

create policy add on public.senders for insert to authenticated
  with check (private.can_edit(workspace_id) and account_id = (select auth.uid()));
create policy change on public.senders for update to authenticated
  using (private.can_edit(workspace_id) and account_id = (select auth.uid()))
  with check (private.can_edit(workspace_id) and account_id = (select auth.uid()));
grant insert (workspace_id, account_id, with_business, signature, copy_replies) on public.senders to authenticated;
grant update (with_business, signature, copy_replies) on public.senders to authenticated;

-- A device writes drafts and logged messages. Everything else about a message
-- is written by the functions below.
create policy add on public.messages for insert to authenticated with check (
  private.can_edit(workspace_id) and ((direction = 'out' and status = 'draft') or (direction like 'logged%' and status = 'logged')));
create policy change on public.messages for update to authenticated
  using (private.can_edit(workspace_id) and status in ('draft', 'review', 'notSent', 'logged'))
  with check (private.can_edit(workspace_id));
grant insert (id, workspace_id, lead_id, client_id, direction, status, other_email, other_name, subject, body, channel, happened_at)
  on public.messages to authenticated;
grant update (other_email, other_name, subject, body, channel, happened_at, deleted_at) on public.messages to authenticated;

create policy add on public.suppressions for insert to authenticated
  with check (private.can_edit(workspace_id) and reason = 'doNotContact');
create policy change on public.suppressions for update to authenticated
  using (private.can_manage(workspace_id) and reason in ('doNotContact', 'bounced')) with check (private.can_manage(workspace_id));
grant insert (id, workspace_id, email, note) on public.suppressions to authenticated;
grant update (deleted_at) on public.suppressions to authenticated;

create policy add on public.sequences for insert to authenticated with check (private.can_edit(workspace_id) and starter is null);
create policy change on public.sequences for update to authenticated
  using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id));
grant insert (id, workspace_id, name, target, is_on, send_at, steps) on public.sequences to authenticated;
grant update (name, is_on, send_at, steps, deleted_at) on public.sequences to authenticated;

create function private.guard_message() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  new.subject := btrim(regexp_replace(new.subject, '\s*[\n\r]+\s*', ' ', 'g'));
  new.other_email := lower(btrim(new.other_email));
  if tg_op = 'INSERT' and auth.uid() is not null and new.direction in ('out', 'loggedOut') then
    new.sender_id := coalesce(new.sender_id, auth.uid());
  end if;
  if new.status = 'logged' and new.happened_at > now() + interval '5 minutes' then
    raise exception 'in_the_future' using errcode = 'check_violation';
  end if;
  -- Text that a sequence waits with is dropped by "Skip", which moves it on.
  if tg_op = 'UPDATE' and new.deleted_at is not null and old.status = 'review' and old.enrolment_id is not null then
    raise exception 'skip_it' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.messages for each row execute function private.guard_message();

-- An address that failed gets one more try, once.
create function private.guard_suppression() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.deleted_at is null and old.deleted_at is not null then
    raise exception 'stays_removed' using errcode = 'check_violation';
  end if;
  if old.reason = 'bounced' and new.deleted_at is not null and exists (
    select 1 from public.suppressions s where s.workspace_id = new.workspace_id and s.email = new.email
      and s.reason = 'bounced' and s.id <> new.id) then
    raise exception 'tried_already' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before update on public.suppressions for each row execute function private.guard_suppression();

-- Only an owner or an admin lets a step send by itself (Rule S3). When a
-- member changes such a step, it asks first again.
create function private.guard_sequence() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is not null and not (tg_op = 'INSERT' and new.starter is not null) and not private.can_manage(new.workspace_id) then
    new.steps := (
      select coalesce(jsonb_agg(case
        when s.value ->> 'kind' = 'email' and (s.value ->> 'auto')::boolean and not (tg_op = 'UPDATE' and old.steps @> jsonb_build_array(s.value))
          then s.value || '{"auto":false}' else s.value end order by s.ordinality), '[]')
      from jsonb_array_elements(new.steps) with ordinality s);
  end if;
  -- Fill-in text and a title from outside never go by themselves.
  new.steps := (
    select coalesce(jsonb_agg(case
      when s.value ->> 'kind' = 'email' and (s.value ->> 'subject') || (s.value ->> 'body') ~ '\[\[|\{\{\s*lead\.title'
        then s.value || '{"auto":false}' else s.value end order by s.ordinality), '[]')
    from jsonb_array_elements(new.steps) with ordinality s);
  if new.is_on and (jsonb_array_length(new.steps) = 0 or exists (
    select 1 from jsonb_array_elements(new.steps) s
    where (s ->> 'kind' = 'email' and (btrim(s ->> 'subject') = '' or btrim(s ->> 'body') = ''))
      or (s ->> 'kind' = 'task' and btrim(s ->> 'title') = ''))) then
    raise exception 'not_finished' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.sequences for each row execute function private.guard_sequence();

-- Small rules ----------------------------------------------------------------

create function private.mail_limit(name text) returns integer
language sql stable security definer set search_path = ''
as $$ select value from private.mail_limits where key = name $$;

create function private.is_email(address text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(address ~ '^[^@\s<>,;:"]+@[^@\s<>,;:"]+\.[^@\s<>,;:".]+$', false) $$;

-- Why an address cannot be written to; null when it can. "unsubscribed" stops
-- only what goes by itself.
create function private.blocked_for(workspace uuid, mailbox text) returns text
language sql stable security definer set search_path = ''
as $$
  select reason from (
    select s.reason, case when s.reason = 'unsubscribed' then 1 else 0 end as rank
    from public.suppressions s where s.workspace_id = workspace and s.email = mailbox and s.deleted_at is null
    union all
    select 'doNotContact', 0 from public.contacts p join public.clients c on c.id = p.client_id
    where p.workspace_id = workspace and p.email = mailbox and p.deleted_at is null and c.do_not_contact_at is not null
  ) r order by rank limit 1
$$;

create function private.zone_of(workspace uuid, client uuid) returns text
language sql stable security definer set search_path = ''
as $$
  select coalesce((select c.time_zone from public.clients c where c.id = client), w.time_zone)
  from public.workspaces w where w.id = workspace
$$;

-- The first moment from "moment" on that is not in the quiet hours.
create function private.open_from(rules public.autopilot, zone text, moment timestamptz) returns timestamptz
language plpgsql stable set search_path = ''
as $$
declare
  here timestamp := moment at time zone zone;
  day date := here::date;
begin
  if extract(isodow from day)::smallint = any (rules.days) then
    if here::time < rules.opens then return (day + rules.opens) at time zone zone; end if;
    if here::time < rules.closes then return moment; end if;
  end if;
  loop
    day := day + 1;
    exit when extract(isodow from day)::smallint = any (rules.days);
  end loop;
  return (day + rules.opens) at time zone zone;
end $$;

-- "clock" on this day or the next one that is not quiet.
create function private.open_day(rules public.autopilot, day date) returns date
language plpgsql immutable set search_path = ''
as $$
begin
  while not extract(isodow from day)::smallint = any (rules.days) loop day := day + 1; end loop;
  return day;
end $$;

create function private.open_clock(rules public.autopilot, clock time) returns time
language sql immutable set search_path = ''
as $$ select case when clock >= rules.opens and clock < rules.closes then clock else rules.opens end $$;

create function private.plain_name(name text) returns text
language sql immutable set search_path = ''
as $$ select btrim(left(regexp_replace(regexp_replace(coalesce(name, ''), '(https?://|www\.)\S*', '', 'gi'), '[<>{}\[\]\n\r]', '', 'g'), 80)) $$;

-- What the values in double curly brackets stand for.
create function private.values_for(workspace uuid, lead uuid, client uuid, person text, sender uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'client.name', nullif(private.plain_name(person), ''),
    'client.first_name', nullif(split_part(private.plain_name(person), ' ', 1), ''),
    'client.company', nullif(private.plain_name(coalesce(
      (select l.client_company from public.leads l where l.id = lead),
      (select coalesce(nullif(c.company, ''), case when c.kind = 'company' then c.name end) from public.clients c where c.id = client))), ''),
    'lead.title', (select l.title from public.leads l where l.id = lead),
    'my.name', nullif(a.name, ''),
    'my.first_name', nullif(split_part(a.name, ' ', 1), ''),
    'my.email', u.email,
    'my.business_name', w.name))
  from public.workspaces w
  left join public.accounts a on a.id = sender
  left join auth.users u on u.id = sender
  where w.id = workspace
$$;

create function private.fill(words text, facts jsonb) returns text
language plpgsql immutable set search_path = ''
as $$
declare
  result text := '';
  rest text := words;
  found text[];
  at integer;
begin
  -- One pass from left to right: a value is never read as a template again.
  loop
    found := regexp_match(rest, '\{\{\s*([a-z_.]+)\s*\}\}');
    exit when found is null;
    at := position(substring(rest from '\{\{\s*[a-z_.]+\s*\}\}') in rest);
    result := result || left(rest, at - 1) || coalesce(facts ->> found[1], substring(rest from '\{\{\s*[a-z_.]+\s*\}\}'));
    rest := substr(rest, at + char_length(substring(rest from '\{\{\s*[a-z_.]+\s*\}\}')));
  end loop;
  return result || rest;
end $$;

-- How many emails count on one day of the workspace (Rule M6).
create function private.sent_on(workspace uuid, day date, only_first boolean, only_automatic boolean) returns integer
language sql stable security definer set search_path = ''
as $$
  select count(*)::integer from public.messages m join public.workspaces w on w.id = m.workspace_id
  where m.workspace_id = workspace and m.direction = 'out'
    and m.status in ('queued', 'sending', 'sent', 'delivered', 'delayed', 'bounced', 'complained')
    and (coalesce(m.send_at, m.happened_at) at time zone w.time_zone)::date = day
    and (m.is_first or not only_first) and (m.how = 'sequence' or not only_automatic)
$$;

create function private.day_limit(workspace uuid, moment timestamptz) returns integer
language sql stable security definer set search_path = ''
as $$
  select least(private.mail_limit(coalesce(public.current_plan(w.id), 'free')::text),
    case when w.created_at > moment - make_interval(days => private.mail_limit('new_workspace_days')) then private.mail_limit('new_workspace') end)
  from public.workspaces w where w.id = workspace
$$;

create function private.sender_name(workspace uuid, sender uuid) returns text
language sql stable security definer set search_path = ''
as $$
  select case when a.name = '' then w.name
    when coalesce(s.with_business, true) and lower(a.name) <> lower(w.name) then a.name || ', ' || w.name else a.name end
  from public.workspaces w join public.accounts a on a.id = sender
  left join public.senders s on s.workspace_id = w.id and s.account_id = a.id
  where w.id = workspace
$$;

create function private.is_marketplace(lead uuid, client uuid) returns text
language sql stable security definer set search_path = ''
as $$
  select coalesce((select coalesce(l.marketplace, c.marketplace) from public.leads l left join public.clients c on c.id = l.client_id where l.id = lead),
    (select c.marketplace from public.clients c where c.id = client))
$$;

-- Stopping -------------------------------------------------------------------

-- Ends sequences and drops what they still had to send. Stopping never sends.
create function private.stop_enrolments(ids uuid[], why text) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.enrolments e set state = 'stopped', reason = why, next_at = null
  where e.id = any (ids) and e.state in ('running', 'review', 'paused');
  update public.messages m set status = 'cancelled', send_at = null, held = null
  where m.enrolment_id = any (ids) and m.status in ('review', 'queued');
end $$;

-- For a reason about the person: on every record (Rule S4).
create function private.stop_person(workspace uuid, address text, why text) returns void
language sql security definer set search_path = ''
as $$
  select private.stop_enrolments(array(select e.id from public.enrolments e
    where e.workspace_id = workspace and e.email = address and e.state in ('running', 'review', 'paused')), why)
$$;

create function private.stop_record(lead uuid, client uuid, why text) returns void
language sql security definer set search_path = ''
as $$
  select private.stop_enrolments(array(select e.id from public.enrolments e
    where (e.lead_id = lead or e.client_id = client) and e.state in ('running', 'review', 'paused')), why)
$$;

create function private.lead_ends() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  why text := case when new.deleted_at is not null and old.deleted_at is null then 'recordDeleted'
    when new.stage is distinct from old.stage then case new.stage when 'won' then 'leadWon' when 'lost' then 'leadLost' when 'dismissed' then 'leadDismissed' end end;
begin
  if why is not null then
    perform private.stop_record(new.id, null, why);
    -- Rule P6: nothing goes out after a lead is lost.
    if why <> 'leadWon' then
      update public.messages m set status = 'cancelled', send_at = null where m.lead_id = new.id and m.status = 'queued';
    end if;
  end if;
  if new.client_id is not null and new.client_id is distinct from old.client_id and new.stage not in ('won', 'lost', 'dismissed') then
    perform private.stop_record(null, new.client_id, 'newLead');
  end if;
  return null;
end $$;
create trigger lead_ends after update of stage, deleted_at, client_id on public.leads for each row execute function private.lead_ends();

create function private.client_lead_added() returns trigger
language plpgsql security definer set search_path = ''
as $$ begin perform private.stop_record(null, new.client_id, 'newLead'); return null; end $$;
create trigger client_lead_added after insert on public.leads for each row when (new.client_id is not null)
  execute function private.client_lead_added();

create function private.client_ends() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  why text := case when new.deleted_at is not null and old.deleted_at is null then 'recordDeleted'
    when new.do_not_contact_at is not null and old.do_not_contact_at is null then 'doNotContact'
    when new.archived_at is not null and old.archived_at is null then 'clientArchived' end;
  address text;
begin
  if why is null then return null; end if;
  perform private.stop_record(null, new.id, why);
  if why = 'doNotContact' then
    for address in select p.email from public.contacts p where p.client_id = new.id and p.email is not null and p.deleted_at is null loop
      perform private.stop_person(new.workspace_id, address, why);
      update public.messages m set status = 'cancelled', send_at = null
      where m.workspace_id = new.workspace_id and m.other_email = address and m.status = 'queued';
    end loop;
  elsif why = 'recordDeleted' then
    update public.messages m set status = 'cancelled', send_at = null where m.client_id = new.id and m.status = 'queued';
  end if;
  return null;
end $$;
create trigger client_ends after update of archived_at, do_not_contact_at, deleted_at on public.clients
  for each row execute function private.client_ends();

create function private.message_logged() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.direction = 'loggedIn' then
    perform private.stop_record(new.lead_id, new.client_id, 'markedReplied');
  elsif new.lead_id is not null then
    update public.leads l set stage = 'contacted', stage_at = new.happened_at where l.id = new.lead_id and l.stage = 'fresh';
  end if;
  return null;
end $$;
create trigger message_logged after insert on public.messages for each row when (new.status = 'logged')
  execute function private.message_logged();

create function private.address_blocked() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.stop_person(new.workspace_id, new.email, new.reason);
  if new.reason <> 'unsubscribed' then
    update public.messages m set status = 'cancelled', send_at = null
    where m.workspace_id = new.workspace_id and m.other_email = new.email and m.status = 'queued';
  end if;
  return null;
end $$;
create trigger address_blocked after insert on public.suppressions for each row execute function private.address_blocked();

create function private.sequence_deleted() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.stop_enrolments(array(select e.id from public.enrolments e where e.sequence_id = new.id), 'sequenceDeleted');
  return null;
end $$;
create trigger sequence_deleted after update of deleted_at on public.sequences for each row
  when (new.deleted_at is not null and old.deleted_at is null) execute function private.sequence_deleted();

-- Sending by a person ---------------------------------------------------------

-- What a person must know before they send to an address.
create function private.look_at(workspace uuid, lead uuid, client uuid, mailbox text, day date, moment timestamptz) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'known', a.reviewed_at is not null,
    'wrote', a.wrote_at is not null,
    'enquiry', coalesce(l.source in ('form', 'booking', 'email') and lower(l.client_email) = mailbox, false),
    'blocked', private.blocked_for(workspace, mailbox),
    'marketplace', private.is_marketplace(lead, client),
    'postal', coalesce(btrim(w.address), '') <> '',
    'paused_until', case when s.paused_until > moment then s.paused_until end,
    'today', private.sent_on(workspace, day, false, false),
    'limit', private.day_limit(workspace, moment),
    'first_today', private.sent_on(workspace, day, true, false),
    'first_limit', private.mail_limit('first_emails'),
    'country', coalesce(l.client_country, c.country))
  from public.workspaces w
  join public.mail_settings s on s.workspace_id = w.id
  left join private.addresses a on a.workspace_id = w.id and a.email = mailbox
  left join public.leads l on l.id = lead
  left join public.clients c on c.id = client
  where w.id = workspace
$$;

create function public.look_at_address(workspace uuid, lead uuid, client uuid, address text) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return private.look_at(workspace, lead, client, lower(btrim(address)),
    (select (now() at time zone w.time_zone)::date from public.workspaces w where w.id = workspace), now());
end $$;

create function private.after_step(enrolment uuid, done_index integer, result text, message uuid, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  e public.enrolments;
  rules public.autopilot;
  i integer := done_index + 1;
  waits integer := 0;
  day date;
  notes jsonb;
begin
  select * into e from public.enrolments where id = enrolment for update;
  select * into rules from public.autopilot where workspace_id = e.workspace_id;
  notes := e.results;
  if done_index >= 0 then
    notes := notes || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('step', done_index, 'result', result, 'at', moment, 'message', message)));
    day := (moment at time zone e.time_zone)::date;
  else
    day := e.base_day;
  end if;
  while e.steps -> i ->> 'kind' = 'wait' loop
    waits := waits + (e.steps -> i ->> 'days')::integer;
    i := i + 1;
  end loop;
  update public.enrolments set results = notes, position = i, base_day = day,
    state = case when i >= jsonb_array_length(e.steps) then 'finished' else 'running' end,
    next_at = case
      when i >= jsonb_array_length(e.steps) then null
      when waits = 0 then moment
      else (private.open_day(rules, day + waits) + private.open_clock(rules, e.send_at)) at time zone e.time_zone end
  where id = enrolment;
end $$;

-- Sends a draft, or a text that waits for a yes. Answers {"ok":true} with the
-- time, or {"refused": why} and what the person needs to see.
create function public.send_message(message uuid, confirmed boolean default false, why text default null, at timestamptz default null)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  m public.messages;
  w public.workspaces;
  look jsonb;
  facts jsonb;
  line text;
  words text;
  day date;
  first boolean;
  moment timestamptz := now();
  due timestamptz;
begin
  select * into m from public.messages where id = message;
  if m.id is null or not private.can_edit(m.workspace_id) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  -- Two sends of one workspace are counted one after the other.
  perform pg_advisory_xact_lock(hashtextextended('mail:' || m.workspace_id, 0));
  select * into m from public.messages where id = message for update;
  -- Pressed twice: it goes once.
  if m.status in ('queued', 'sending', 'sent', 'delivered') then return jsonb_build_object('ok', true, 'send_at', m.send_at); end if;
  if m.deleted_at is not null or m.status not in ('draft', 'review', 'notSent') then return '{"refused":"gone"}'; end if;
  if exists (select 1 from public.leads l where l.id = m.lead_id and l.deleted_at is not null)
    or exists (select 1 from public.clients c where c.id = m.client_id and c.deleted_at is not null) then return '{"refused":"gone"}'; end if;
  select * into w from public.workspaces where id = m.workspace_id;
  if not private.is_email(m.other_email) then return '{"refused":"noAddress"}'; end if;
  if m.subject = '' then return '{"refused":"noSubject"}'; end if;
  if btrim(m.body) = '' then return '{"refused":"noMessage"}'; end if;
  if at is not null and (at < moment or at > moment + interval '90 days') then return '{"refused":"badTime"}'; end if;
  facts := private.values_for(m.workspace_id, m.lead_id, m.client_id, m.other_name, coalesce(m.sender_id, auth.uid()));
  line := private.fill(m.subject, facts);
  words := private.fill(m.body, facts);
  if m.subject || m.body ~ '\[\[' then return '{"refused":"fillIn"}'; end if;
  if (m.subject || m.body) ~ '\{\{\s*[a-z_.]+\s*\}\}' and exists (
    select 1 from regexp_matches(m.subject || m.body, '\{\{\s*([a-z_.]+)\s*\}\}', 'g') v where not facts ? v[1]) then
    return '{"refused":"missing"}';
  end if;
  if private.is_reserved(private.sender_name(m.workspace_id, coalesce(m.sender_id, auth.uid()))) then return '{"refused":"nameReserved"}'; end if;

  due := coalesce(at, moment);
  day := (due at time zone w.time_zone)::date;
  look := private.look_at(m.workspace_id, m.lead_id, m.client_id, m.other_email, day, moment);
  if look ->> 'marketplace' is not null then return jsonb_build_object('refused', 'marketplace', 'look', look); end if;
  if look ->> 'blocked' is not null and (look ->> 'blocked' <> 'unsubscribed' or m.enrolment_id is not null) then
    return jsonb_build_object('refused', 'blocked', 'look', look);
  end if;
  if look ->> 'paused_until' is not null and not (look ->> 'wrote')::boolean then return jsonb_build_object('refused', 'paused', 'look', look); end if;
  if (look ->> 'today')::integer >= (look ->> 'limit')::integer then return jsonb_build_object('refused', 'dailyLimit', 'look', look); end if;
  if not (look ->> 'postal')::boolean and (m.enrolment_id is not null or not (look ->> 'wrote')::boolean and not (look ->> 'enquiry')::boolean) then
    return jsonb_build_object('refused', 'noPostalAddress', 'look', look);
  end if;
  first := not (look ->> 'known')::boolean and not (look ->> 'wrote')::boolean and not (look ->> 'enquiry')::boolean;
  if first and (look ->> 'first_today')::integer >= (look ->> 'first_limit')::integer then
    return jsonb_build_object('refused', 'firstLimit', 'look', look);
  end if;
  if not (look ->> 'known')::boolean and not confirmed then return jsonb_build_object('refused', 'review', 'look', look); end if;
  if first and coalesce(why not in ('asked', 'worked', 'business'), true) then return jsonb_build_object('refused', 'why', 'look', look); end if;

  due := coalesce(at, moment + make_interval(secs => private.mail_limit('undo_seconds')));
  update public.messages set status = 'queued', send_at = due, held = null, subject = line, body = words,
    how = case when m.status = 'review' then 'approved' else 'hand' end,
    sender_id = coalesce(m.sender_id, auth.uid()), reason = case when first then why end, is_first = first
  where id = message;
  insert into private.mail_items (message_id) values (message)
    on conflict (message_id) do update set tries = 0, claimed_at = null, problem = null;
  if m.enrolment_id is not null and m.status = 'review' then
    perform private.after_step(m.enrolment_id, m.step, 'approved', message, due);
  end if;
  return jsonb_build_object('ok', true, 'send_at', due);
exception when string_data_right_truncation or check_violation then
  return '{"refused":"tooLong"}';
end $$;

-- "Undo", or "Stop" on something that waits for its time. False: too late.
create function public.stop_message(message uuid) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare m public.messages;
begin
  select * into m from public.messages where id = message for update;
  if m.id is null or not private.can_edit(m.workspace_id) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if m.status <> 'queued' then return false; end if;
  -- What a sequence had written goes; what a person wrote is a draft again.
  update public.messages set status = case when m.how = 'hand' then 'draft' else 'cancelled' end, send_at = null, held = null, is_first = false
  where id = message;
  return true;
end $$;

-- Leaves out one email of a sequence. The next steps go on.
create function public.skip_message(message uuid) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare m public.messages;
begin
  select * into m from public.messages where id = message for update;
  if m.id is null or not private.can_edit(m.workspace_id) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if m.status <> 'review' then return false; end if;
  update public.messages set status = 'cancelled' where id = message;
  if m.enrolment_id is not null then perform private.after_step(m.enrolment_id, m.step, 'skipped', message, now()); end if;
  return true;
end $$;

-- Sequences ------------------------------------------------------------------

-- Checks a start and works out every step with its day and its real words.
create function private.plan_sequence(workspace uuid, sequence uuid, lead uuid, client uuid, address text, person text, sender uuid,
  changes jsonb, moment timestamptz) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  s public.sequences;
  rules public.autopilot;
  look jsonb;
  facts jsonb;
  zone text;
  day date;
  waits integer := 0;
  due timestamptz := moment;
  step jsonb;
  steps jsonb := '[]';
  plan jsonb := '[]';
  known boolean;
  asks text;
  subject text;
  body text;
  stage text;
  their_client uuid;
begin
  select * into s from public.sequences q where q.id = sequence and q.workspace_id = workspace and q.deleted_at is null;
  if s.id is null or not s.is_on then return '{"refused":"off"}'; end if;
  if (s.target = 'leads') <> (lead is not null) then return '{"refused":"off"}'; end if;
  if lead is not null then
    select l.stage, l.client_id into stage, their_client from public.leads l where l.id = lead and l.workspace_id = workspace and l.deleted_at is null;
    if stage is null or stage in ('won', 'lost', 'dismissed') then return '{"refused":"ended"}'; end if;
  elsif not exists (select 1 from public.clients c where c.id = client and c.workspace_id = workspace and c.deleted_at is null and c.archived_at is null) then
    return '{"refused":"ended"}';
  end if;
  if not private.is_email(address) then return '{"refused":"noAddress"}'; end if;
  zone := private.zone_of(workspace, coalesce(client, their_client));
  select * into rules from public.autopilot a where a.workspace_id = workspace;
  look := private.look_at(workspace, lead, client, address, (moment at time zone zone)::date, moment);
  if look ->> 'marketplace' is not null then return jsonb_build_object('refused', 'marketplace', 'look', look); end if;
  if look ->> 'blocked' is not null then return jsonb_build_object('refused', 'blocked', 'look', look); end if;
  if not (look ->> 'postal')::boolean then return jsonb_build_object('refused', 'noPostalAddress', 'look', look); end if;
  facts := private.values_for(workspace, lead, client, person, sender);
  known := (look ->> 'known')::boolean;
  day := (moment at time zone zone)::date;
  for step in select value from jsonb_array_elements(s.steps) loop
    if step ->> 'kind' = 'wait' then
      waits := waits + (step ->> 'days')::integer;
      steps := steps || jsonb_build_array(step);
      plan := plan || jsonb_build_array(step);
      continue;
    end if;
    if waits > 0 then
      day := private.open_day(rules, day + waits);
      due := (day + private.open_clock(rules, s.send_at)) at time zone zone;
      waits := 0;
    end if;
    if step ->> 'kind' = 'email' then
      -- Only the words can be other ones for this person, not how it is sent.
      step := step || jsonb_strip_nulls(jsonb_build_object(
        'subject', changes -> (step ->> 'id') -> 'subject', 'body', changes -> (step ->> 'id') -> 'body'));
      subject := private.fill(step ->> 'subject', facts);
      body := private.fill(step ->> 'body', facts);
      asks := case
        when subject || body ~ '\[\[' then 'fillIn'
        when subject || body ~ '\{\{\s*[a-z_.]+\s*\}\}' then 'missing'
        when not known then 'firstEmail'
        when not (step ->> 'auto')::boolean then 'ask' end;
      steps := steps || jsonb_build_array(step);
      plan := plan || jsonb_build_array(step || jsonb_strip_nulls(jsonb_build_object('subject', subject, 'body', body, 'asks', asks, 'at', due, 'day', day)));
      -- After a yes to the first email the address is known.
      known := true;
    else
      step := step || jsonb_build_object('title', private.fill(step ->> 'title', facts));
      steps := steps || jsonb_build_array(step);
      plan := plan || jsonb_build_array(step || jsonb_build_object('at', due, 'day', day));
    end if;
  end loop;
  if not private.good_steps(steps) then return '{"refused":"tooLong"}'; end if;
  return jsonb_build_object('ok', true, 'zone', zone, 'steps', steps, 'plan', plan,
    'running', (select e.name from public.enrolments e where (e.lead_id = lead or e.client_id = client) and e.state in ('running', 'review', 'paused')));
end $$;

create function public.preview_sequence(workspace uuid, sequence uuid, lead uuid, client uuid, address text, person text, changes jsonb default '{}')
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return private.plan_sequence(workspace, sequence, lead, client, lower(btrim(address)), person, auth.uid(), changes, now()) - 'steps';
end $$;

-- Starts it for a person, or for an automation whose sequence was approved.
create function private.begin_sequence(workspace uuid, sequence uuid, lead uuid, client uuid, address text, person text, sender uuid,
  changes jsonb, moment timestamptz) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  plan jsonb;
  s public.sequences;
  made uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended('mail:' || workspace, 0));
  plan := private.plan_sequence(workspace, sequence, lead, client, lower(btrim(address)), person, sender, changes, moment);
  if plan ? 'refused' then return plan; end if;
  perform private.stop_record(lead, client, 'moved');
  select * into s from public.sequences where id = sequence;
  insert into public.enrolments (workspace_id, sequence_id, name, lead_id, client_id, email, person, sender_id, steps, base_day, time_zone, send_at)
  values (workspace, sequence, s.name, lead, client, lower(btrim(address)), person, sender, plan -> 'steps',
    (moment at time zone (plan ->> 'zone'))::date, plan ->> 'zone', s.send_at)
  returning id into made;
  -- Eight seconds in which "Undo" leaves nothing behind.
  perform private.after_step(made, -1, null, null, moment + interval '8 seconds');
  return jsonb_build_object('ok', true, 'id', made);
end $$;

create function public.start_sequence(workspace uuid, sequence uuid, lead uuid, client uuid, address text, person text, changes jsonb default '{}')
returns jsonb
language plpgsql security definer set search_path = ''
as $$
begin
  if not private.can_edit(workspace) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return private.begin_sequence(workspace, sequence, lead, client, address, person, auth.uid(), changes, now());
end $$;

create function public.change_enrolment(enrolment uuid, action text) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  e public.enrolments;
  rules public.autopilot;
  day date;
begin
  select * into e from public.enrolments where id = enrolment for update;
  if e.id is null or not private.can_edit(e.workspace_id) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  if action = 'remove' and e.state in ('running', 'review', 'paused') then
    perform private.stop_enrolments(array[enrolment], 'removed');
  elsif action = 'pause' and e.state in ('running', 'review') then
    -- What was on its way comes back as a text to look at.
    update public.messages m set status = 'review', send_at = null, held = null, asks = 'ask'
    where m.enrolment_id = enrolment and m.status = 'queued' and m.how = 'sequence';
    update public.enrolments set state = 'paused' where id = enrolment;
  elsif action = 'resume' and e.state = 'paused' then
    select * into rules from public.autopilot where workspace_id = e.workspace_id;
    day := (now() at time zone e.time_zone)::date;
    update public.enrolments set
      state = case when exists (select 1 from public.messages m where m.enrolment_id = enrolment and m.status = 'review') then 'review' else 'running' end,
      -- A step whose time has passed goes at the next sending time, not at once.
      next_at = case when e.next_at < now() then
        (private.open_day(rules, day + case when (now() at time zone e.time_zone)::time >= private.open_clock(rules, e.send_at) then 1 else 0 end)
          + private.open_clock(rules, e.send_at)) at time zone e.time_zone
        else e.next_at end
    where id = enrolment;
  else
    return false;
  end if;
  return true;
end $$;

-- Runs the steps whose time has come. Called every minute.
create function private.run_sequences(moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  e public.enrolments;
  rules public.autopilot;
  step jsonb;
  facts jsonb;
  subject text;
  body text;
  asks text;
  made uuid;
  ran integer := 0;
begin
  perform private.stop_enrolments(array(select m.enrolment_id from public.messages m
    where m.status = 'review' and m.enrolment_id is not null
      and m.created_at < moment - make_interval(days => private.mail_limit('review_days'))), 'notReviewed');
  for e in
    select r.* from public.enrolments r
    join public.autopilot a on a.workspace_id = r.workspace_id and a.paused_at is null
    left join public.sequences s on s.id = r.sequence_id
    where r.state = 'running' and r.next_at <= moment and coalesce(s.is_on, true)
      and exists (select 1 from public.memberships p where p.workspace_id = r.workspace_id and p.account_id = r.sender_id and p.state = 'active')
    order by r.next_at limit 200 for update of r skip locked
  loop
    ran := ran + 1;
    select * into rules from public.autopilot where workspace_id = e.workspace_id;
    step := e.steps -> e.position::integer;
    facts := private.values_for(e.workspace_id, e.lead_id, e.client_id, e.person, e.sender_id);
    if step ->> 'kind' = 'task' then
      made := gen_random_uuid();
      insert into public.tasks (id, workspace_id, title, lead_id, client_id, due_on, created_by)
      values (made, e.workspace_id, left(private.fill(step ->> 'title', facts), 200), e.lead_id, e.client_id,
        (moment at time zone (select w.time_zone from public.workspaces w where w.id = e.workspace_id))::date + (step ->> 'days')::integer, e.sender_id);
      perform private.after_step(e.id, e.position, 'task', null, moment);
      continue;
    end if;
    if private.blocked_for(e.workspace_id, e.email) is not null or private.is_marketplace(e.lead_id, e.client_id) is not null then
      perform private.after_step(e.id, e.position, 'blocked', null, moment);
      continue;
    end if;
    subject := private.fill(step ->> 'subject', facts);
    body := private.fill(step ->> 'body', facts);
    asks := case
      when subject || body ~ '\[\[' then 'fillIn'
      when subject || body ~ '\{\{\s*[a-z_.]+\s*\}\}' then 'missing'
      when not exists (select 1 from private.addresses a where a.workspace_id = e.workspace_id and a.email = e.email and a.reviewed_at is not null) then 'firstEmail'
      when not (step ->> 'auto')::boolean then 'ask' end;
    made := gen_random_uuid();
    insert into public.messages (id, workspace_id, lead_id, client_id, direction, status, other_email, other_name, subject, body,
      sender_id, how, enrolment_id, sequence_name, step, asks, send_at, happened_at)
    values (made, e.workspace_id, e.lead_id, e.client_id, 'out', case when asks is null then 'queued' else 'review' end, e.email, e.person,
      left(subject, 200), left(body, 20000), e.sender_id, 'sequence', e.id, e.name, e.position, asks,
      case when asks is null then private.open_from(rules, e.time_zone, moment + make_interval(mins => rules.cancel_minutes)) end, moment);
    insert into private.mail_items (message_id) values (made);
    if asks is null then
      perform private.after_step(e.id, e.position, 'sent', made, moment);
    else
      update public.enrolments set state = 'review', next_at = null where id = e.id;
    end if;
  end loop;
  return ran;
end $$;

-- For the worker ---------------------------------------------------------------

-- Gives out what is due, after checking everything again.
create function public.mail_work(most integer default 20, moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  m public.messages;
  w public.workspaces;
  rules public.autopilot;
  settings public.mail_settings;
  automatic boolean;
  wrote boolean;
  known boolean;
  enquiry boolean;
  why text;
  later timestamptz;
  hold text;
  zone text;
  talk private.conversations;
  stop_key text;
  footer text;
  sender text;
  given jsonb := '[]';
begin
  for m in
    select q.* from public.messages q join private.mail_items i on i.message_id = q.id
    where (q.status = 'queued' and q.send_at <= moment)
      or (q.status = 'sending' and i.claimed_at < moment - interval '10 minutes')
    order by q.send_at limit most for update of q skip locked
  loop
    -- One workspace at a time, so that its limits are counted right.
    perform pg_advisory_xact_lock(hashtextextended('mail:' || m.workspace_id, 0));
    select * into w from public.workspaces where id = m.workspace_id;
    select * into rules from public.autopilot where workspace_id = m.workspace_id;
    select * into settings from public.mail_settings where workspace_id = m.workspace_id;
    automatic := m.how = 'sequence';
    select a.reviewed_at is not null, a.wrote_at is not null into known, wrote
    from private.addresses a where a.workspace_id = m.workspace_id and a.email = m.other_email;
    known := coalesce(known, false);
    wrote := coalesce(wrote, false);
    enquiry := exists (select 1 from public.leads l where l.id = m.lead_id and l.source in ('form', 'booking', 'email') and lower(l.client_email) = m.other_email);
    why := private.blocked_for(m.workspace_id, m.other_email);
    if (why is not null and (automatic or m.enrolment_id is not null or why <> 'unsubscribed'))
      or private.is_marketplace(m.lead_id, m.client_id) is not null
      or w.deletion_requested_at is not null
      or not exists (select 1 from public.memberships p where p.workspace_id = m.workspace_id and p.account_id = m.sender_id and p.state = 'active')
      or (automatic and not known)
      or (automatic and exists (select 1 from public.enrolments e where e.id = m.enrolment_id and e.state = 'stopped')) then
      update public.messages set status = 'cancelled', send_at = null, held = null where id = m.id;
      continue;
    end if;
    hold := null;
    zone := private.zone_of(m.workspace_id, coalesce(m.client_id, (select l.client_id from public.leads l where l.id = m.lead_id)));
    -- A try again after a crash is the same email, so the limits passed it already.
    if m.status = 'queued' then
      if settings.paused_until > moment and not wrote then
        hold := 'paused'; later := settings.paused_until;
      elsif private.sent_on(m.workspace_id, (moment at time zone w.time_zone)::date, false, false)
        - (select count(*) from public.messages q where q.workspace_id = m.workspace_id and q.status = 'queued' and q.direction = 'out'
            and (q.send_at at time zone w.time_zone)::date = (moment at time zone w.time_zone)::date)::integer
        >= private.day_limit(m.workspace_id, moment) then
        hold := 'dailyLimit'; later := ((m.send_at at time zone w.time_zone) + interval '1 day') at time zone w.time_zone;
      elsif automatic then
        if rules.paused_at is not null then
          hold := 'autopilotPaused'; later := moment + interval '15 minutes';
        elsif rules.a_day is not null and (
          select count(*) from public.messages q where q.workspace_id = m.workspace_id and q.how = 'sequence'
            and q.status in ('sending', 'sent', 'delivered', 'delayed', 'bounced', 'complained')
            and (q.happened_at at time zone w.time_zone)::date = (moment at time zone w.time_zone)::date) >= rules.a_day then
          hold := 'dailyLimit'; later := ((m.send_at at time zone zone) + interval '1 day') at time zone zone;
        else
          select case when count(*) filter (where (q.happened_at at time zone w.time_zone)::date = (moment at time zone w.time_zone)::date) >= 1
              or count(*) >= rules.per_person then 'personLimit' end into hold
          from public.messages q where q.workspace_id = m.workspace_id and q.other_email = m.other_email and q.how = 'sequence'
            and q.status in ('sending', 'sent', 'delivered', 'delayed', 'bounced', 'complained')
            and (q.happened_at at time zone w.time_zone)::date > (moment at time zone w.time_zone)::date - 7;
          if hold is not null then
            later := ((m.send_at at time zone zone) + interval '1 day') at time zone zone;
          elsif private.open_from(rules, zone, moment) > moment then
            hold := 'quietHours'; later := private.open_from(rules, zone, moment);
          end if;
        end if;
        if hold is not null then later := private.open_from(rules, zone, greatest(later, moment)); end if;
      end if;
      if hold is not null then
        update public.messages set send_at = greatest(later, moment + interval '1 minute'), held = hold where id = m.id;
        continue;
      end if;
    end if;

    -- The conversation it belongs to: the last one with this address on this record.
    select c.* into talk from private.conversations c
    where c.workspace_id = m.workspace_id and c.email = m.other_email
      and (c.lead_id = m.lead_id or c.client_id = m.client_id) and (automatic or m.how = 'approved' or m.subject ilike 'Re:%')
    order by c.last_at desc limit 1;
    if talk.id is null then
      insert into private.conversations (workspace_id, lead_id, client_id, email, subject)
      values (m.workspace_id, m.lead_id, m.client_id, m.other_email, m.subject) returning * into talk;
    else
      update private.conversations set last_at = moment where id = talk.id;
    end if;
    sender := private.sender_name(m.workspace_id, m.sender_id);
    -- Which ending it carries: Rules M8 and M17.
    footer := case when m.enrolment_id is not null then 'followUps' when not wrote and not enquiry then 'all' end;
    stop_key := null;
    if footer is not null then
      insert into private.stop_links (workspace_id, email, kind, sender_name) values (m.workspace_id, m.other_email, footer, sender) returning key into stop_key;
    end if;
    update public.messages set status = 'sending', held = null, happened_at = moment where id = m.id;
    update private.mail_items set claimed_at = moment, conversation_id = talk.id, tries = tries + 1 where message_id = m.id;
    given := given || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'id', m.id, 'from_name', sender, 'from_address', settings.address_name, 'to', m.other_email, 'to_name', private.plain_name(m.other_name),
      'subject', m.subject, 'body', m.body, 'reply_key', talk.key, 'stop_key', stop_key, 'stop_kind', footer,
      'signature', (select nullif(s.signature, '') from public.senders s where s.workspace_id = m.workspace_id and s.account_id = m.sender_id),
      'person', (select nullif(a.name, '') from public.accounts a where a.id = m.sender_id),
      'person_email', (select u.email from auth.users u where u.id = m.sender_id),
      'business', w.name, 'postal', case when footer is not null then w.address end,
      'free', public.current_plan(m.workspace_id) = 'free',
      'references', (select jsonb_agg(h.header_id order by h.at) from (
        select i.header_id, q.happened_at as at from private.mail_items i join public.messages q on q.id = i.message_id
        where i.conversation_id = talk.id and i.header_id is not null order by q.happened_at desc limit 10) h))));
  end loop;
  return given;
end $$;

-- What became of one. "problem" null: the mail service took it.
create function public.mail_done(message uuid, provider text, header text, problem text, simulated boolean, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  m public.messages;
  item private.mail_items;
begin
  select * into m from public.messages where id = message for update;
  select * into item from private.mail_items where message_id = message;
  if m.status <> 'sending' then return; end if;
  if problem is not null then
    update private.mail_items set problem = left(mail_done.problem, 300), claimed_at = null where message_id = message;
    if item.tries >= private.mail_limit('tries') then
      update public.messages set status = 'notSent', send_at = null where id = message;
    else
      update public.messages set status = 'queued', send_at = moment + make_interval(mins => case item.tries when 1 then 5 else 30 end) where id = message;
    end if;
    return;
  end if;
  update public.messages set status = 'sent', happened_at = moment, simulated = mail_done.simulated where id = message;
  update private.mail_items set provider_id = provider, header_id = header where message_id = message;
  -- A person saw it before it went.
  if m.how <> 'sequence' then
    insert into private.addresses (workspace_id, email, reviewed_at) values (m.workspace_id, m.other_email, moment)
      on conflict (workspace_id, email) do update set reviewed_at = coalesce(private.addresses.reviewed_at, moment);
  end if;
  update public.leads l set stage = 'contacted', stage_at = moment where l.id = m.lead_id and l.stage = 'fresh';
end $$;

create function private.suppress(workspace uuid, address text, why text) returns void
language sql security definer set search_path = ''
as $$
  insert into public.suppressions (id, workspace_id, email, reason) values (gen_random_uuid(), workspace, address, why) on conflict do nothing
$$;

-- A notice of the mail service: delivered, delayed, bounced or complained.
create function public.mail_event(event text, provider text, kind text, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  m public.messages;
  spam integer;
  bounces integer;
  sent integer;
begin
  insert into private.mail_events (id) values (event) on conflict do nothing;
  if not found then return; end if;
  select q.* into m from public.messages q join private.mail_items i on i.message_id = q.id where i.provider_id = provider for update of q;
  if m.id is null then return; end if;
  if kind in ('delivered', 'delayed') then
    -- Notices can arrive in any order.
    update public.messages set status = kind where id = m.id and status in ('sent', 'delayed');
    return;
  end if;
  if kind = 'failed' then
    update public.messages set status = 'notSent' where id = m.id and status in ('sent', 'delayed');
    return;
  end if;
  if kind not in ('bounced', 'complained') or m.status = kind then return; end if;
  update public.messages set status = kind where id = m.id;
  perform private.suppress(m.workspace_id, m.other_email, kind);
  if kind = 'bounced' then
    update private.addresses set reviewed_at = null where workspace_id = m.workspace_id and email = m.other_email;
    insert into public.tasks (id, workspace_id, title, lead_id, client_id, kind, due_on, created_by)
    values (gen_random_uuid(), m.workspace_id, left('Check the email address of ' || coalesce(nullif(m.other_name, ''), m.other_email), 200), m.lead_id, m.client_id,
      'emailProblem', (moment at time zone (select w.time_zone from public.workspaces w where w.id = m.workspace_id))::date, m.sender_id);
  end if;
  -- Rule M12.
  select count(*) filter (where q.status = 'complained'), count(*) filter (where q.status = 'bounced'), count(*) into spam, bounces, sent
  from public.messages q where q.workspace_id = m.workspace_id and q.direction = 'out' and q.happened_at > moment - interval '7 days'
    and q.status in ('sent', 'delivered', 'delayed', 'bounced', 'complained');
  if spam >= private.mail_limit('pause_spam') or (bounces >= private.mail_limit('pause_bounces') and bounces * 10 >= sent) then
    update public.mail_settings set paused_until = moment + make_interval(days => private.mail_limit('pause_days')),
      paused_for = case when spam >= private.mail_limit('pause_spam') then 'spam' else 'bounces' end
    where workspace_id = m.workspace_id;
  end if;
end $$;

-- An email that arrived at a private reply address. The words of it are kept
-- and change nothing; only that it arrived does (Rules M9 and G6). Answers
-- with the copy for the person's own mailbox, or null when no such address exists.
create function public.mail_receive(event text, reply_key text, address text, sender_name text, subject text, body text,
  header text, automatic boolean, spam boolean, moment timestamptz default now()) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  talk private.conversations;
  made uuid := gen_random_uuid();
  from_email text := lower(btrim(address));
  last public.messages;
  name text;
begin
  select * into talk from private.conversations c where c.key = lower(reply_key) for update;
  if talk.id is null or exists (select 1 from public.leads l where l.id = talk.lead_id and l.deleted_at is not null)
    or exists (select 1 from public.clients c where c.id = talk.client_id and c.deleted_at is not null) then return null; end if;
  insert into private.mail_events (id) values (event) on conflict do nothing;
  if not found then return '{"again":true}'; end if;
  select q.* into last from public.messages q join private.mail_items i on i.message_id = q.id
  where i.conversation_id = talk.id and q.direction = 'out' order by q.happened_at desc limit 1;
  name := coalesce(nullif(private.plain_name(sender_name), ''), last.other_name, '');
  insert into public.messages (id, workspace_id, lead_id, client_id, direction, status, other_email, other_name, subject, body, channel,
    happened_at, automatic_reply, junk, new_address, sender_id)
  values (made, talk.workspace_id, talk.lead_id, talk.client_id, 'in', 'received', left(from_email, 254), name,
    left(coalesce(mail_receive.subject, ''), 200), left(coalesce(mail_receive.body, ''), 20000), 'email', moment, automatic, spam, from_email <> talk.email, last.sender_id);
  insert into private.mail_items (message_id, conversation_id, header_id) values (made, talk.id, header);
  if automatic or spam then return '{"kept":true}'; end if;
  update private.conversations set last_at = moment where id = talk.id;
  insert into private.addresses (workspace_id, email, wrote_at) values (talk.workspace_id, from_email, moment)
    on conflict (workspace_id, email) do update set wrote_at = coalesce(private.addresses.wrote_at, moment);
  perform private.stop_record(talk.lead_id, talk.client_id, 'replied');
  perform private.stop_person(talk.workspace_id, talk.email, 'replied');
  perform private.stop_person(talk.workspace_id, from_email, 'replied');
  return jsonb_build_object('kept', true, 'copy', (
    select jsonb_build_object('to', u.email, 'from_name', coalesce(nullif(name, ''), from_email), 'reply_to', from_email)
    from auth.users u left join public.senders s on s.workspace_id = talk.workspace_id and s.account_id = u.id
    where u.id = last.sender_id and coalesce(s.copy_replies, true)));
end $$;

-- The page behind a stop link. "look" changes nothing (Rule M8).
create function public.stop_link(link text, action text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  l private.stop_links;
  why text;
  active boolean;
begin
  select * into l from private.stop_links s where s.key = link for update;
  if l.key is null then return '{"state":"unknown"}'; end if;
  why := case l.kind when 'all' then 'askedToStop' else 'unsubscribed' end;
  if action = 'stop' then
    perform private.suppress(l.workspace_id, l.email, why);
    update private.stop_links set used_at = coalesce(used_at, now()) where key = link;
  elsif action = 'undo' and l.used_at > now() - interval '30 days' then
    update public.suppressions s set deleted_at = now()
    where s.workspace_id = l.workspace_id and s.email = l.email and s.reason = why and s.deleted_at is null;
    update private.stop_links set used_at = null where key = link;
  end if;
  active := exists (select 1 from public.suppressions s where s.workspace_id = l.workspace_id and s.email = l.email and s.reason = why and s.deleted_at is null);
  return jsonb_build_object('state', case when active then 'stopped' else 'on' end, 'kind', l.kind, 'sender', l.sender_name);
end $$;

-- What the settings show.
create function public.mail_state(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare today date := (select (now() at time zone w.time_zone)::date from public.workspaces w where w.id = workspace);
begin
  if not coalesce(private.can_read(workspace), false) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  return (select jsonb_build_object(
    'address', s.address_name, 'domain', (select value from private.server_settings where key = 'mail_domain'),
    'paused_until', case when s.paused_until > now() then s.paused_until end, 'paused_for', s.paused_for,
    'today', private.sent_on(workspace, today, false, false), 'limit', private.day_limit(workspace, now()),
    'first_today', private.sent_on(workspace, today, true, false), 'first_limit', private.mail_limit('first_emails'),
    'week', (select jsonb_build_object('sent', count(*), 'bounced', count(*) filter (where m.status = 'bounced'), 'complained', count(*) filter (where m.status = 'complained'))
      from public.messages m where m.workspace_id = workspace and m.direction = 'out' and m.happened_at > now() - interval '7 days'
        and m.status in ('sent', 'delivered', 'delayed', 'bounced', 'complained')))
    from public.mail_settings s where s.workspace_id = workspace);
end $$;

-- Sync -----------------------------------------------------------------------

create or replace function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates',
  'clients', 'contacts', 'tasks', 'messages', 'suppressions', 'sequences', 'enrolments'), false) $$;

-- As before; the new records make no notices. The history of a sequence and
-- the conversation itself show what happened.
do $$
declare
  source text := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed text := replace(source, '(''draft_versions'', ''templates'')', '(''draft_versions'', ''templates'', ''messages'', ''suppressions'', ''sequences'', ''enrolments'')');
begin
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;

-- Email templates --------------------------------------------------------------

alter table public.templates
  add column subject text not null default '' check (char_length(subject) <= 200),
  drop constraint templates_kind_check,
  add constraint templates_kind_check check (kind in ('reply', 'snippet', 'email')),
  drop constraint templates_check,
  add constraint templates_check check (kind <> 'snippet' or char_length(body) <= 2000);
grant insert (subject) on public.templates to authenticated;
grant update (subject) on public.templates to authenticated;

create function private.add_mail_starters(workspace uuid) returns void
language sql security definer set search_path = ''
as $$
  insert into public.templates (id, workspace_id, kind, name, subject, body, starter)
  select gen_random_uuid(), workspace, 'email', s.name, s.subject, s.body, s.starter
  from (values
    ('checkingIn', 'Checking in', 'Checking in', E'Hi {{client.first_name}},\n\nI wanted to check in. Is there anything you need from me?\n\n{{my.first_name}}'),
    ('thanksForWriting', 'Thanks for your enquiry', 'Thanks for your enquiry', E'Hi {{client.first_name}},\n\nThank you for getting in touch. I have read your message and I would like to know a little more:\n\n[[Ask one or two questions about the work]]\n\n{{my.first_name}}')
  ) s (starter, name, subject, body)
  where not exists (select 1 from public.templates t where t.workspace_id = workspace and t.starter = s.starter and t.kind = 'email'
    and t.deleted_at is null and t.version = 1);

  insert into public.sequences (id, workspace_id, name, target, is_on, steps, starter)
  select gen_random_uuid(), workspace, s.name, s.target, true, s.steps::jsonb, s.starter
  from (values
    ('afterProposal', 'After a proposal', 'leads', '[{"id":"1","kind":"wait","days":2},{"id":"2","kind":"email","auto":true,"subject":"Any questions about the proposal?","body":"Hi {{client.first_name}},\n\nI sent you a proposal a few days ago. If anything is unclear, or you would like changes, just reply to this email.\n\n{{my.first_name}}"},{"id":"3","kind":"wait","days":3},{"id":"4","kind":"email","auto":true,"subject":"Following up on the proposal","body":"Hi {{client.first_name}},\n\nA quick follow-up on the proposal I sent. If the timing or the scope needs to change, tell me and I will adjust it.\n\n{{my.first_name}}"},{"id":"5","kind":"wait","days":5},{"id":"6","kind":"email","auto":true,"subject":"Should I keep this open?","body":"Hi {{client.first_name}},\n\nI have not heard back, so I will assume the timing is not right and close this on my side. If you would like to pick it up again, reply any time and I will be glad to help.\n\n{{my.first_name}}"},{"id":"7","kind":"wait","days":4},{"id":"8","kind":"task","days":0,"title":"No reply from {{client.name}}. Mark the lead as lost or plan a next step."}]'),
    ('afterCall', 'After a call', 'leads', '[{"id":"1","kind":"email","auto":false,"subject":"Thanks for the call","body":"Hi {{client.first_name}},\n\nThank you for your time today. Here is what I understood:\n\n[[Write what you agreed on the call]]\n\nNext step: [[Write the next step]]\n\n{{my.first_name}}"},{"id":"2","kind":"wait","days":3},{"id":"3","kind":"email","auto":true,"subject":"Next steps after our call","body":"Hi {{client.first_name}},\n\nI wanted to check whether you had any more thoughts after our call. I am happy to answer questions or send a proposal.\n\n{{my.first_name}}"},{"id":"4","kind":"wait","days":4},{"id":"5","kind":"task","days":0,"title":"No reply from {{client.name}} after the call. Plan a next step or mark the lead as lost."}]'),
    ('pastClient', 'Re-contact a past client', 'clients', '[{"id":"1","kind":"wait","days":90},{"id":"2","kind":"email","auto":false,"subject":"Checking in","body":"Hi {{client.first_name}},\n\nIt has been a while since we last worked together. [[Add one line about their project or news]]\n\nIf you have anything coming up that I can help with, I would be glad to hear about it.\n\n{{my.first_name}}"}]')
  ) s (starter, name, target, steps)
  where not exists (select 1 from public.sequences q where q.workspace_id = workspace and q.deleted_at is null
    and (q.starter = s.starter or lower(q.name) = lower(s.name)));
$$;

create or replace function private.start_workspace() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.add_starters(new.id);
  perform private.start_mail(new.id);
  perform private.add_mail_starters(new.id);
  return null;
end $$;
select private.start_mail(w.id), private.add_mail_starters(w.id) from public.workspaces w;

create or replace function public.restore_starters(workspace uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not coalesce(private.can_manage(workspace), false) then
    raise exception 'no_permission' using errcode = 'insufficient_privilege';
  end if;
  perform private.add_starters(workspace);
  perform private.add_mail_starters(workspace);
end $$;

-- The clock --------------------------------------------------------------------

-- Wakes the Edge Function when something is due. Without an address of the
-- function (a fresh server) nothing happens.
create function private.wake_mail() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  url text := (select value from private.server_settings where key = 'mail_worker_url');
begin
  if url is null or not exists (select 1 from public.messages m where m.status in ('queued', 'sending') and m.send_at <= now()) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret',
    (select value from private.server_settings where key = 'mail_worker_secret')), '{"task":"work"}'::jsonb;
end $$;

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_net') then create extension if not exists pg_net; end if;
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('sequences', '* * * * *', 'select private.run_sequences()');
    perform cron.schedule('mail', '10 seconds', 'select private.wake_mail()');
  end if;
end $$;

-- Who may call what ------------------------------------------------------------

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.is_reserved(text), private.start_mail(uuid), private.values_for(uuid, uuid, uuid, text, uuid),
  private.blocked_for(uuid, text), private.look_at(uuid, uuid, uuid, text, date, timestamptz), private.sent_on(uuid, date, boolean, boolean),
  private.stop_enrolments(uuid[], text), private.stop_person(uuid, text, text), private.stop_record(uuid, uuid, text),
  private.after_step(uuid, integer, text, uuid, timestamptz), private.run_sequences(timestamptz), private.suppress(uuid, text, text),
  private.plan_sequence(uuid, uuid, uuid, uuid, text, text, uuid, jsonb, timestamptz),
  private.begin_sequence(uuid, uuid, uuid, uuid, text, text, uuid, jsonb, timestamptz), private.wake_mail(), private.add_mail_starters(uuid),
  private.sender_name(uuid, uuid), private.zone_of(uuid, uuid), private.is_marketplace(uuid, uuid), private.day_limit(uuid, timestamptz)
  from authenticated;
grant execute on function private.good_steps(jsonb), private.is_synced(text) to authenticated, service_role;

revoke execute on function public.mail_work(integer, timestamptz), public.mail_done(uuid, text, text, text, boolean, timestamptz),
  public.mail_event(text, text, text, timestamptz), public.stop_link(text, text),
  public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, timestamptz) from public, anon, authenticated;
grant execute on function public.mail_work(integer, timestamptz), public.mail_done(uuid, text, text, text, boolean, timestamptz),
  public.mail_event(text, text, text, timestamptz), public.stop_link(text, text),
  public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, timestamptz) to service_role;

revoke execute on function public.look_at_address(uuid, uuid, uuid, text), public.send_message(uuid, boolean, text, timestamptz),
  public.stop_message(uuid), public.skip_message(uuid), public.preview_sequence(uuid, uuid, uuid, uuid, text, text, jsonb),
  public.start_sequence(uuid, uuid, uuid, uuid, text, text, jsonb), public.change_enrolment(uuid, text), public.mail_state(uuid) from public, anon;
grant execute on function public.look_at_address(uuid, uuid, uuid, text), public.send_message(uuid, boolean, text, timestamptz),
  public.stop_message(uuid), public.skip_message(uuid), public.preview_sequence(uuid, uuid, uuid, uuid, text, text, jsonb),
  public.start_sequence(uuid, uuid, uuid, uuid, text, text, jsonb), public.change_enrolment(uuid, text), public.mail_state(uuid) to authenticated, service_role;
