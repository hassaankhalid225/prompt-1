-- Proposals, contracts, invoices, payments, projects, time and the client's
-- pages. docs/prd/03_proposals_contracts.md and
-- docs/prd/05_projects_time_invoices_portal.md, cut to size by decisions 155
-- and later in docs/DECISIONS.md.
--
-- The three kinds of document are one table, "papers". A draft is written like
-- every other record; from the moment it is sent only the functions here
-- change it.

-- Amounts ------------------------------------------------------------------------

create function private.share(part numeric, times numeric, by numeric) returns numeric
language sql immutable set search_path = ''
as $$ select round(part * times / by) $$;

create function private.cut_of(amount numeric, cut jsonb) returns numeric
language sql immutable set search_path = ''
as $$
  select case when jsonb_typeof(cut) is distinct from 'object' then 0
    when cut ->> 'percent' is not null then private.share(amount, (cut ->> 'percent')::numeric, 10000)
    else coalesce((cut ->> 'minor')::numeric, 0) end
$$;

-- The same calculation as Amounts in packages/paper, tested with the same cases.
create function private.work_out(content jsonb) returns jsonb
language plpgsql immutable set search_path = ''
as $$
declare
  item jsonb;
  tax jsonb;
  gross numeric;
  net numeric;
  lines jsonb := '[]';
  taxes jsonb := '[]';
  subtotal numeric := 0;
  taxable numeric := 0;
  discount numeric;
  base numeric;
  minor numeric;
  added numeric := 0;
  withheld numeric := 0;
  deducted numeric;
  reverse boolean := coalesce((content ->> 'reverse')::boolean, false);
begin
  for item in select value from jsonb_array_elements(coalesce(content -> 'items', '[]')) loop
    gross := case when item ->> 'minutes' is null
      then private.share(coalesce((item ->> 'price')::numeric, 0), coalesce((item ->> 'qty')::numeric, 1000), 1000)
      else private.share(coalesce((item ->> 'price')::numeric, 0), (item ->> 'minutes')::numeric, 60) end;
    net := gross - private.cut_of(gross, item -> 'discount');
    lines := lines || to_jsonb(net);
    if coalesce((item ->> 'optional')::boolean, false) and not coalesce((item ->> 'picked')::boolean, false) then continue; end if;
    subtotal := subtotal + net;
    if coalesce((item ->> 'taxable')::boolean, true) then taxable := taxable + net; end if;
  end loop;
  discount := private.cut_of(subtotal, content -> 'discount');
  base := case when subtotal = 0 then taxable else taxable - private.share(discount, taxable, subtotal) end;
  for tax in select value from jsonb_array_elements(coalesce(content -> 'taxes', '[]')) loop
    if reverse and not coalesce((tax ->> 'withheld')::boolean, false) then continue; end if;
    minor := private.share(base, coalesce((tax ->> 'rate')::numeric, 0), 100000);
    if coalesce((tax ->> 'withheld')::boolean, false) then withheld := withheld + minor; else added := added + minor; end if;
    taxes := taxes || jsonb_build_object('label', coalesce(tax ->> 'label', ''), 'rate', coalesce((tax ->> 'rate')::numeric, 0), 'minor', minor,
      'withheld', coalesce((tax ->> 'withheld')::boolean, false));
  end loop;
  select coalesce(sum((d ->> 'minor')::numeric), 0) into deducted from jsonb_array_elements(coalesce(content -> 'deducts', '[]')) d;
  return jsonb_build_object('subtotal', subtotal, 'discount', discount, 'base', base, 'taxes', taxes, 'total', subtotal - discount + added,
    'withheld', withheld, 'deducted', deducted, 'deposit', private.cut_of(subtotal - discount + added, content -> 'deposit'),
    'due', subtotal - discount + added - withheld - deducted, 'lines', lines);
end $$;

create function private.whole(value jsonb, least_ numeric, most numeric) returns boolean
language sql immutable set search_path = ''
as $$ select case when jsonb_typeof(value) = 'number' then value::numeric between least_ and most and value::numeric = trunc(value::numeric) else false end $$;

create function private.good_cut(cut jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select case when cut is null or cut = 'null' then true
    when jsonb_typeof(cut) <> 'object' then false
    when cut ? 'percent' then private.whole(cut -> 'percent', 0, 10000)
    else private.whole(cut -> 'minor', 0, 999999999999) end
$$;

create function private.good_link(link text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(link, '') = '' or (link ~ '^https://[^\s<>"]+$' and char_length(link) <= 500) $$;

-- Section 8.4.1 and the limits of a proposal. What it does not know it refuses.
create function private.good_content(content jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(jsonb_typeof(content) = 'object' and pg_column_size(content) < 400000
    and jsonb_typeof(coalesce(content -> 'sections', '[]')) = 'array' and jsonb_array_length(coalesce(content -> 'sections', '[]')) <= 60
    and jsonb_typeof(coalesce(content -> 'items', '[]')) = 'array' and jsonb_array_length(coalesce(content -> 'items', '[]')) <= 200
    and jsonb_typeof(coalesce(content -> 'taxes', '[]')) = 'array' and jsonb_array_length(coalesce(content -> 'taxes', '[]')) <= 4
    and jsonb_typeof(coalesce(content -> 'deducts', '[]')) = 'array' and jsonb_array_length(coalesce(content -> 'deducts', '[]')) <= 20
    and not exists (select 1 from jsonb_array_elements(coalesce(content -> 'sections', '[]')) s
      where not coalesce(char_length(coalesce(s ->> 'title', '')) <= 200 and char_length(coalesce(s ->> 'body', '')) <= 20000, false))
    and not exists (select 1 from jsonb_array_elements(coalesce(content -> 'items', '[]')) i where not coalesce(
      char_length(coalesce(i ->> 'name', '')) <= 1000 and char_length(coalesce(i ->> 'details', '')) <= 2000 and char_length(coalesce(i ->> 'unit', '')) <= 12
      and private.whole(coalesce(i -> 'price', '0'), -999999999999, 999999999999) and private.whole(coalesce(i -> 'qty', '1000'), 0, 99999999)
      and (i -> 'minutes' is null or i -> 'minutes' = 'null' or private.whole(i -> 'minutes', 0, 10000000)) and private.good_cut(i -> 'discount'), false))
    and not exists (select 1 from jsonb_array_elements(coalesce(content -> 'taxes', '[]')) t where not coalesce(
      char_length(coalesce(t ->> 'label', '')) <= 40 and private.whole(coalesce(t -> 'rate', '0'), 0, 100000), false))
    and not exists (select 1 from jsonb_array_elements(coalesce(content -> 'deducts', '[]')) d where not coalesce(private.whole(d -> 'minor', 0, 999999999999), false))
    and private.good_cut(content -> 'discount') and private.good_cut(content -> 'deposit')
    and private.good_link(content -> 'pay' ->> 'link')
    and char_length(coalesce(content ->> 'notes', '')) <= 5000 and char_length(coalesce(content ->> 'terms', '')) <= 10000
    and char_length(coalesce(content ->> 'reference', '')) <= 60, false)
$$;

-- ISO 4217, as in app/lib/core/format/currencies.g.dart.
create function private.decimals(currency text) returns integer
language sql immutable set search_path = ''
as $$
  select case when currency in ('BIF', 'CLP', 'DJF', 'GNF', 'ISK', 'JPY', 'KMF', 'KRW', 'PYG', 'RWF', 'UGX', 'VND', 'VUV', 'XAF', 'XOF', 'XPF') then 0
    when currency in ('BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND') then 3 else 2 end
$$;

create function private.write_money(minor numeric, currency text, style text) returns text
language sql immutable set search_path = ''
as $$
  select currency || U&'\00A0' || translate(trim(to_char(minor / power(10::numeric, private.decimals(currency)),
      case private.decimals(currency) when 0 then 'FM999,999,999,999,990' when 3 then 'FM999,999,999,990.000' else 'FM999,999,999,990.00' end)),
    ',.', case style when 'pointComma' then '.,' when 'spaceComma' then U&'\00A0' || ',' when 'apostrophePoint' then '''.' else ',.' end)
$$;

create function private.write_day(day date, style text) returns text
language sql immutable set search_path = ''
as $$
  select case when style in ('monthNameDay', 'monthDaySlash') then to_char(day, 'Mon FMDD, YYYY')
    when style = 'iso' then to_char(day, 'YYYY Mon FMDD') else to_char(day, 'FMDD Mon YYYY') end
$$;

create function private.today(workspace uuid, moment timestamptz) returns date
language sql stable security definer set search_path = ''
as $$ select (moment at time zone w.time_zone)::date from public.workspaces w where w.id = workspace $$;

-- Tables -------------------------------------------------------------------------

-- How a workspace writes its papers. One row, read and changed online.
create table public.paper_settings (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  invoice_prefix text not null default 'INV-' check (invoice_prefix ~ '^[A-Za-z0-9/_-]{0,12}$'),
  first_invoice integer not null default 1 check (first_invoice between 1 and 99999999),
  days smallint not null default 14 check (days between 0 and 365),
  valid_days smallint not null default 14 check (valid_days between 1 and 365),
  -- [{"label", "rate", "withheld"}], put on a new paper.
  taxes jsonb not null default '[]' check (private.good_content(jsonb_build_object('taxes', taxes))),
  reverse_note text not null default 'Reverse charge: the customer accounts for the tax.' check (char_length(reverse_note) <= 200),
  -- [{"id", "name", "currency", "lines": [{"label", "value"}], "note", "link"}]
  pay jsonb not null default '[]' check (jsonb_typeof(pay) = 'array' and jsonb_array_length(pay) <= 20 and pg_column_size(pay) < 60000),
  notes text not null default '' check (char_length(notes) <= 2000),
  terms text not null default '' check (char_length(terms) <= 10000),
  -- The parts of a new contract. Null: the ones that come with the app.
  clauses jsonb check (clauses is null or private.good_content(jsonb_build_object('sections', clauses))),
  -- Days counted from the due date.
  remind_days smallint[] not null default '{-3,1,7,14}' check (cardinality(remind_days) between 1 and 8 and -60 <= all (remind_days) and 180 >= all (remind_days)),
  remind_subject text not null default 'Invoice {{paper.number}}: {{paper.balance}} due {{paper.due}}' check (char_length(btrim(remind_subject)) between 1 and 200),
  remind_body text not null default E'Hi {{client.first_name}},\n\nA short reminder about invoice {{paper.number}}. {{paper.balance}} is due on {{paper.due}}.\n\nThe invoice and the payment details are here:\n{{paper.link}}\n\nIf you have paid already, thank you, and please ignore this.\n\n{{my.name}}'
    check (char_length(btrim(remind_body)) between 1 and 5000),
  invoice_subject text not null default 'Invoice {{paper.number}} from {{my.business_name}}' check (char_length(btrim(invoice_subject)) between 1 and 200),
  invoice_body text not null default E'Hi {{client.first_name}},\n\nHere is invoice {{paper.number}} for {{paper.balance}}, due on {{paper.due}}.\n\nThe invoice and the payment details are here:\n{{paper.link}}\n\nThank you,\n{{my.name}}'
    check (char_length(btrim(invoice_body)) between 1 and 5000),
  -- Minutes that time is rounded to for an invoice. 0: the nearest minute.
  round_minutes smallint not null default 0 check (round_minutes in (0, 5, 6, 10, 15, 30, 60)),
  -- Where the client's pages are. Learned from the app when it sends.
  site text check (site ~ '^https?://[a-z0-9.:-]+$'),
  updated_at timestamptz not null default now()
);

create table public.projects (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 160),
  client_id uuid,
  lead_id uuid,
  -- The contract or proposal it began with.
  paper_id uuid,
  status text not null default 'active' check (status in ('active', 'onHold', 'completed', 'cancelled')),
  notes text not null default '' check (char_length(notes) <= 5000),
  starts_on date,
  ends_on date,
  currency public.currency_code,
  budget_minor bigint check (budget_minor between 0 and 999999999999),
  hourly_minor bigint check (hourly_minor between 0 and 999999999999),
  -- [{"id", "name", "minor", "due_on", "done_at", "paper_id"}]
  milestones jsonb not null default '[]' check (jsonb_typeof(milestones) = 'array' and jsonb_array_length(milestones) <= 50 and pg_column_size(milestones) < 60000),
  -- Null: worked out from the milestones or the tasks.
  progress smallint check (progress between 0 and 100),
  -- The client sees it in the portal.
  shared boolean not null default true,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id),
  check (budget_minor is null and hourly_minor is null or currency is not null),
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete set null (client_id),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete set null (lead_id)
);
create index projects_sync on public.projects (workspace_id, sync_id, id);

-- Invoices that are made again and again.
create table public.schedules (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  client_id uuid not null,
  name text not null check (char_length(btrim(name)) between 1 and 160),
  currency public.currency_code not null,
  content jsonb not null check (private.good_content(content)),
  days smallint not null default 14 check (days between 0 and 365),
  every text not null check (every in ('week', 'twoWeeks', 'month', 'quarter', 'year')),
  first_on date not null,
  next_on date not null,
  ends_on date,
  is_on boolean not null default true,
  -- Sent without asking. Only an owner or an admin sets it, and any other
  -- change of what is sent takes it away.
  automatic boolean not null default false,
  to_email text check (char_length(to_email) <= 254),
  to_name text not null default '' check (char_length(to_name) <= 120),
  problem text,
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
create index schedules_sync on public.schedules (workspace_id, sync_id, id);
create index schedules_due on public.schedules (next_on) where is_on and deleted_at is null;

create table public.papers (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null check (kind in ('proposal', 'contract', 'invoice')),
  lead_id uuid,
  client_id uuid,
  project_id uuid,
  -- The paper it was made from.
  from_id uuid references public.papers on delete set null,
  schedule_id uuid references public.schedules on delete set null,
  title text not null default '' check (char_length(title) <= 200),
  -- Given at the first sending. The number of an invoice has no gaps.
  number text,
  status text not null default 'draft' check (status in ('draft', 'sent', 'viewed', 'accepted', 'declined', 'expired',
    'signed', 'complete', 'partial', 'paid', 'overdue', 'void')),
  currency public.currency_code not null,
  content jsonb not null default '{}' check (private.good_content(content)),
  -- Worked out from the content.
  totals jsonb not null default '{}',
  total_minor bigint not null default 0,
  due_minor bigint not null default 0,
  paid_minor bigint not null default 0,
  -- "Valid until", "Sign by" or "Due". A draft invoice counts "days" from its sending.
  ends_on date,
  days smallint check (days between 0 and 365),
  issued_on date,
  -- How it was sent last, as the client sees it.
  frozen jsonb,
  sent_version smallint not null default 0,
  to_email text check (char_length(to_email) <= 254),
  to_name text not null default '' check (char_length(to_name) <= 120),
  first_sent_at timestamptz,
  sent_at timestamptz,
  viewed_at timestamptz,
  views integer not null default 0,
  answered_at timestamptz,
  paid_on date,
  link_on boolean not null default true,
  reminders boolean not null default false,
  -- The day of the last reminder, counted from the due date.
  reminded smallint,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (workspace_id, id),
  foreign key (workspace_id, lead_id) references public.leads (workspace_id, id) on delete set null (lead_id),
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id) on delete set null (client_id),
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id) on delete set null (project_id)
);
create index papers_sync on public.papers (workspace_id, sync_id, id);
create unique index papers_number on public.papers (workspace_id, kind, number) where number is not null;
create index papers_open on public.papers (ends_on) where status in ('sent', 'viewed', 'partial', 'overdue');
alter table public.projects add foreign key (paper_id) references public.papers on delete set null;

-- What happened to a paper. Never changed; each line seals the one before it.
create table public.paper_events (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  paper_id uuid not null references public.papers on delete cascade,
  what text not null check (what in ('sent', 'opened', 'accepted', 'declined', 'asked', 'codeSent', 'codeRight', 'signed', 'signedByUs',
    'complete', 'withdrawn', 'voided', 'expired', 'overdue', 'reminded', 'saysPaid', 'paid', 'linkOff', 'linkOn', 'linkReset')),
  who text not null default '',
  -- Words of the client in here are untrusted text.
  facts jsonb not null default '{}',
  sent_version smallint not null default 0,
  at timestamptz not null,
  seal text not null,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0
);
create index paper_events_sync on public.paper_events (workspace_id, sync_id, id);
create index paper_events_paper on public.paper_events (paper_id, at);

create table public.payments (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  paper_id uuid not null,
  kind text not null default 'payment' check (kind in ('payment', 'refund', 'writeOff')),
  minor bigint not null check (minor between 1 and 999999999999),
  paid_on date not null check (paid_on > '2000-01-01'),
  method text check (method in ('bank', 'paypal', 'wise', 'payoneer', 'link', 'cash', 'marketplace', 'other')),
  note text not null default '' check (char_length(note) <= 500),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (workspace_id, paper_id) references public.papers (workspace_id, id) on delete cascade
);
create index payments_sync on public.payments (workspace_id, sync_id, id);
create index payments_paper on public.payments (paper_id);

create table public.time_entries (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  project_id uuid,
  task_id uuid,
  note text not null default '' check (char_length(note) <= 500),
  started_at timestamptz not null,
  -- Empty while it runs.
  ended_at timestamptz,
  -- The day it belongs to where the person was.
  day date not null,
  billable boolean not null default true,
  -- The invoice it is on. It is locked once that is sent.
  paper_id uuid references public.papers on delete set null,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  check (ended_at is null or ended_at >= started_at and ended_at <= started_at + interval '24 hours'),
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id) on delete set null (project_id),
  foreign key (workspace_id, task_id) references public.tasks (workspace_id, id) on delete set null (task_id)
);
create index time_entries_sync on public.time_entries (workspace_id, sync_id, id);
create index time_entries_running on public.time_entries (account_id) where ended_at is null and deleted_at is null;
create index time_entries_paper on public.time_entries (paper_id);

alter table public.tasks
  add column project_id uuid,
  add foreign key (workspace_id, project_id) references public.projects (workspace_id, id) on delete set null (project_id);
grant insert (project_id), update (project_id) on public.tasks to authenticated;
-- The email a paper went with. The PDF is attached to it.
alter table public.messages add column paper_id uuid references public.papers on delete set null;

-- Only the server ----------------------------------------------------------------

create table private.paper_versions (
  paper_id uuid not null references public.papers on delete cascade,
  no smallint not null,
  body jsonb not null,
  hash text not null,
  -- [{"side": "us"|"client", "name", "party", "email", "checked", "at", "typed", "strokes"}]
  signatures jsonb not null default '[]',
  created_at timestamptz not null default now(),
  primary key (paper_id, no)
);
create table private.paper_links (
  paper_id uuid primary key references public.papers on delete cascade,
  key text not null unique default encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex')
);
-- The files as they were first made. "signed" has the signatures and the record.
create table private.paper_files (
  paper_id uuid not null references public.papers on delete cascade,
  no smallint not null,
  kind text not null check (kind in ('sent', 'signed')),
  bytes bytea not null check (octet_length(bytes) <= 10000000),
  hash text not null,
  created_at timestamptz not null default now(),
  primary key (paper_id, no, kind)
);
create table private.paper_counters (
  workspace_id uuid not null references public.workspaces on delete cascade,
  kind text not null,
  last integer not null,
  primary key (workspace_id, kind)
);
create table private.paper_codes (
  id uuid primary key default gen_random_uuid(),
  paper_id uuid not null references public.papers on delete cascade,
  code text not null,
  -- Shows that the code was right. Good for an hour.
  proof text unique,
  proved_at timestamptz,
  tries smallint not null default 0,
  state text not null default 'queued' check (state in ('queued', 'sending', 'sent', 'failed', 'dropped')),
  taken_at timestamptz,
  created_at timestamptz not null default now()
);
create index paper_codes_paper on private.paper_codes (paper_id, created_at);
create table private.paper_tries (network text not null, at timestamptz not null default now());
create index paper_tries_network on private.paper_tries (network, at);
create table private.portals (
  client_id uuid primary key references public.clients on delete cascade,
  key text not null unique default encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'),
  is_on boolean not null default true,
  opened_at timestamptz,
  created_at timestamptz not null default now()
);

insert into private.mail_limits values ('page_opens', 30), ('free_papers', 3), ('code_minutes', 10), ('codes_an_hour', 5), ('code_tries', 5);

-- Rules of the records -------------------------------------------------------------

create function private.guard_paper() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  t jsonb;
  by_person boolean := auth.uid() is not null and current_setting('tapish.server', true) is distinct from 'on';
begin
  if by_person and tg_op = 'UPDATE' then
    if old.status <> 'draft' and (new.title, new.content, new.currency, new.client_id, new.lead_id, new.ends_on, new.days, new.deleted_at)
      is distinct from (old.title, old.content, old.currency, old.client_id, old.lead_id, old.ends_on, old.days, old.deleted_at) then
      raise exception 'already_sent' using errcode = 'check_violation';
    end if;
    -- A number that was given stays. Invoices are voided, not deleted.
    if new.deleted_at is not null and old.deleted_at is null and old.kind = 'invoice' and old.number is not null then
      raise exception 'has_number' using errcode = 'check_violation';
    end if;
  end if;
  if tg_op = 'INSERT' or new.content is distinct from old.content then
    if not private.good_content(new.content) then raise exception 'bad_content' using errcode = 'check_violation'; end if;
    t := private.work_out(new.content);
    if greatest(abs((t ->> 'total')::numeric), abs((t ->> 'due')::numeric), abs((t ->> 'subtotal')::numeric)) > 999999999999 then
      raise exception 'too_large' using errcode = 'check_violation';
    end if;
    new.totals := t;
    new.total_minor := (t ->> 'total')::bigint;
    new.due_minor := (t ->> 'due')::bigint;
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.papers for each row execute function private.guard_paper();

create function private.paper_gone() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.deleted_at is not null and old.deleted_at is null or new.status = 'void' and old.status <> 'void' then
    perform set_config('tapish.server', 'on', true);
    update public.time_entries set paper_id = null where paper_id = new.id;
    update public.approvals set state = 'gone' where subject_id = new.id and state = 'waiting';
    update public.projects p set milestones = (select jsonb_agg(case when m ->> 'paper_id' = new.id::text then m - 'paper_id' else m end order by n)
      from jsonb_array_elements(p.milestones) with ordinality x (m, n)) where p.workspace_id = new.workspace_id and p.milestones @> jsonb_build_array(jsonb_build_object('paper_id', new.id));
    perform set_config('tapish.server', 'off', true);
  end if;
  return null;
end $$;
create trigger gone after update of deleted_at, status on public.papers for each row execute function private.paper_gone();

create function private.received(paper uuid) returns bigint
language sql stable security definer set search_path = ''
as $$ select coalesce(sum(case p.kind when 'payment' then p.minor when 'refund' then -p.minor end), 0)::bigint from public.payments p where p.paper_id = paper and p.deleted_at is null $$;

create function private.guard_payment() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  got bigint;
  off bigint;
begin
  select * into p from public.papers where id = new.paper_id for update;
  if p.kind <> 'invoice' or p.status in ('draft', 'void') then raise exception 'not_an_open_invoice' using errcode = 'check_violation'; end if;
  if tg_op = 'UPDATE' and new.paper_id <> old.paper_id then raise exception 'other_invoice' using errcode = 'check_violation'; end if;
  if new.paid_on > private.today(new.workspace_id, now()) + 1 then raise exception 'in_the_future' using errcode = 'check_violation'; end if;
  select coalesce(sum(case x.kind when 'payment' then x.minor when 'refund' then -x.minor end), 0), coalesce(sum(x.minor) filter (where x.kind = 'writeOff'), 0)
    into got, off from public.payments x where x.paper_id = new.paper_id and x.deleted_at is null and x.id <> new.id;
  if new.deleted_at is null then
    if new.kind = 'refund' and new.minor > got then raise exception 'refund_too_large' using errcode = 'check_violation'; end if;
    if new.kind = 'writeOff' and (got <= 0 or new.minor > p.due_minor - got - off) then raise exception 'write_off' using errcode = 'check_violation'; end if;
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.payments for each row execute function private.guard_payment();

create function private.guard_time() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if current_setting('tapish.server', true) = 'on' or auth.uid() is null then return new; end if;
  if tg_op = 'UPDATE' and exists (select 1 from public.papers p where p.id = old.paper_id and p.status not in ('draft', 'void')) then
    raise exception 'on_an_invoice' using errcode = 'check_violation';
  end if;
  if new.paper_id is not null and (tg_op = 'INSERT' or new.paper_id is distinct from old.paper_id)
    and not exists (select 1 from public.papers p where p.id = new.paper_id and p.workspace_id = new.workspace_id and p.kind = 'invoice' and p.status = 'draft' and p.deleted_at is null) then
    raise exception 'no_draft' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.time_entries for each row execute function private.guard_time();

-- One running timer for each person. The one that started later keeps running.
create function private.one_timer() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare later timestamptz;
begin
  if new.ended_at is not null or new.deleted_at is not null then return null; end if;
  update public.time_entries t set ended_at = least(new.started_at, t.started_at + interval '24 hours')
  where t.workspace_id = new.workspace_id and t.account_id = new.account_id and t.id <> new.id and t.ended_at is null and t.deleted_at is null and t.started_at <= new.started_at;
  select min(t.started_at) into later from public.time_entries t
  where t.workspace_id = new.workspace_id and t.account_id = new.account_id and t.id <> new.id and t.ended_at is null and t.deleted_at is null;
  if later is not null then update public.time_entries set ended_at = least(later, new.started_at + interval '24 hours') where id = new.id; end if;
  return null;
end $$;
create trigger one_timer after insert or update of started_at, ended_at, deleted_at on public.time_entries for each row
  when (pg_trigger_depth() < 2) execute function private.one_timer();

create function private.guard_schedule() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  new.to_email := lower(btrim(new.to_email));
  if auth.uid() is null then return new; end if;
  if new.automatic and (not private.can_manage(new.workspace_id) or coalesce(public.current_plan(new.workspace_id), 'free') = 'free') then
    if tg_op = 'INSERT' or not old.automatic then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
    if (new.content, new.to_email, new.days, new.currency) is distinct from (old.content, old.to_email, old.days, old.currency) then new.automatic := false; end if;
  end if;
  if new.is_on and coalesce(public.current_plan(new.workspace_id), 'free') = 'free' and (tg_op = 'INSERT' or not old.is_on) then
    raise exception 'plan' using errcode = 'check_violation';
  end if;
  -- Days that are over are not made up for.
  new.next_on := greatest(new.next_on, private.today(new.workspace_id, now()));
  new.problem := null;
  return new;
end $$;
create trigger guard before insert or update on public.schedules for each row execute function private.guard_schedule();

create function private.guard_project() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.status is distinct from old.status then
    new.closed_at := case when new.status in ('completed', 'cancelled') then now() end;
  end if;
  if tg_op = 'UPDATE' and new.deleted_at is not null and old.deleted_at is null and auth.uid() is not null and (
    exists (select 1 from public.time_entries t where t.project_id = new.id and t.deleted_at is null)
    or exists (select 1 from public.papers p where p.project_id = new.id and p.kind = 'invoice' and p.number is not null)) then
    raise exception 'project_in_use' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before insert or update on public.projects for each row execute function private.guard_project();

create function private.project_closed() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.time_entries set ended_at = least(now(), started_at + interval '24 hours') where project_id = new.id and ended_at is null and deleted_at is null;
  return null;
end $$;
create trigger closed after update of status on public.projects for each row when (new.status in ('completed', 'cancelled') and old.status not in ('completed', 'cancelled'))
  execute function private.project_closed();

-- Access -----------------------------------------------------------------------------

do $$
declare t text;
begin
  foreach t in array array['projects', 'schedules', 'papers', 'paper_events', 'payments', 'time_entries'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
  end loop;
  foreach t in array array['projects', 'schedules', 'papers', 'paper_events', 'payments', 'time_entries', 'paper_settings'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['projects', 'schedules', 'papers', 'payments'] loop
    execute format('create policy read on public.%I for select to authenticated using (private.can_read(workspace_id))', t);
    execute format('create policy add on public.%I for insert to authenticated with check (private.can_edit(workspace_id))', t);
    execute format('create policy change on public.%I for update to authenticated using (private.can_edit(workspace_id)) with check (private.can_edit(workspace_id))', t);
  end loop;
  foreach t in array array['paper_versions', 'paper_links', 'paper_files', 'paper_counters', 'paper_codes', 'paper_tries', 'portals'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;
create policy read on public.paper_events for select to authenticated using (private.can_read(workspace_id));
create policy read on public.paper_settings for select to authenticated using (private.can_read(workspace_id));
create policy change on public.paper_settings for update to authenticated using (private.can_manage(workspace_id)) with check (private.can_manage(workspace_id));
grant update (invoice_prefix, first_invoice, days, valid_days, taxes, reverse_note, pay, notes, terms, clauses, remind_days, remind_subject, remind_body,
  invoice_subject, invoice_body, round_minutes) on public.paper_settings to authenticated;
-- A member has the times of their own; who runs the workspace sees all.
create policy read on public.time_entries for select to authenticated
  using (private.can_read(workspace_id) and (account_id = (select auth.uid()) or private.my_role(workspace_id) <> 'member'));
create policy add on public.time_entries for insert to authenticated with check (account_id = (select auth.uid()) and private.can_edit(workspace_id));
create policy change on public.time_entries for update to authenticated
  using (private.can_edit(workspace_id) and (account_id = (select auth.uid()) or private.can_manage(workspace_id)))
  with check (private.can_edit(workspace_id) and (account_id = (select auth.uid()) or private.can_manage(workspace_id)));

grant insert (id, workspace_id, name, client_id, lead_id, paper_id, status, notes, starts_on, ends_on, currency, budget_minor, hourly_minor, milestones, progress, shared) on public.projects to authenticated;
grant update (name, client_id, status, notes, starts_on, ends_on, currency, budget_minor, hourly_minor, milestones, progress, shared, deleted_at) on public.projects to authenticated;
grant insert (id, workspace_id, client_id, name, currency, content, days, every, first_on, next_on, ends_on, is_on, automatic, to_email, to_name) on public.schedules to authenticated;
grant update (name, currency, content, days, every, first_on, next_on, ends_on, is_on, automatic, to_email, to_name, deleted_at) on public.schedules to authenticated;
grant insert (id, workspace_id, kind, lead_id, client_id, project_id, from_id, title, currency, content, ends_on, days, reminders) on public.papers to authenticated;
grant update (lead_id, client_id, project_id, title, currency, content, ends_on, days, reminders, deleted_at) on public.papers to authenticated;
grant insert (id, workspace_id, paper_id, kind, minor, paid_on, method, note) on public.payments to authenticated;
grant update (kind, minor, paid_on, method, note, deleted_at) on public.payments to authenticated;
grant insert (id, workspace_id, project_id, task_id, note, started_at, ended_at, day, billable, paper_id) on public.time_entries to authenticated;
grant update (project_id, task_id, note, started_at, ended_at, day, billable, paper_id, deleted_at) on public.time_entries to authenticated;

create function private.start_papers() returns trigger
language plpgsql security definer set search_path = ''
as $$ begin insert into public.paper_settings (workspace_id) values (new.id) on conflict do nothing; return null; end $$;
create trigger start_papers after insert on public.workspaces for each row execute function private.start_papers();
insert into public.paper_settings (workspace_id) select id from public.workspaces on conflict do nothing;

create or replace function private.is_synced(t text) returns boolean
language sql immutable set search_path = ''
as $$ select coalesce(t in ('leads', 'notes', 'conflicts', 'drafts', 'draft_versions', 'templates',
  'clients', 'contacts', 'tasks', 'messages', 'suppressions', 'sequences', 'enrolments',
  'automations', 'approvals', 'activity', 'notices', 'busy_times', 'bookings',
  'projects', 'schedules', 'papers', 'paper_events', 'payments', 'time_entries'), false) $$;

do $$
declare
  source text := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed text := replace(source, '''busy_times'', ''bookings'')', '''busy_times'', ''bookings'', ''projects'', ''schedules'', ''papers'', ''payments'', ''time_entries'')');
begin
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;

-- What happens to a paper ----------------------------------------------------------------

create function private.note_event(p public.papers, what text, who text, facts jsonb, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  last text;
  told jsonb := jsonb_strip_nulls(coalesce(facts, '{}'));
begin
  perform pg_advisory_xact_lock(hashtextextended('paper:' || p.id, 0));
  select e.seal into last from public.paper_events e where e.paper_id = p.id order by e.at desc, e.sync_id desc, e.created_at desc limit 1;
  -- Two lines of one moment keep their order.
  moment := greatest(moment, (select max(e.at) + interval '1 millisecond' from public.paper_events e where e.paper_id = p.id));
  insert into public.paper_events (workspace_id, paper_id, what, who, facts, sent_version, at, seal)
  values (p.workspace_id, p.id, what, left(coalesce(who, ''), 200), told, p.sent_version, moment,
    encode(sha256(convert_to(concat_ws('|', coalesce(last, ''), p.id, what, who, told::text, p.sent_version, extract(epoch from moment)), 'UTF8')), 'hex'));
end $$;

-- The device of the client, for the record.
create function private.visitor() returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_strip_nulls(jsonb_build_object('ip', left(coalesce(h ->> 'cf-connecting-ip', nullif(btrim(split_part(h ->> 'x-forwarded-for', ',', 1)), '')), 60), 'device', left(h ->> 'user-agent', 200)))
  from (select coalesce(nullif(current_setting('request.headers', true), ''), '{}')::jsonb as h) x
$$;

-- The statuses of section 8.6.
create function private.refresh_invoice(paper uuid, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  paid bigint;
  state text;
begin
  select * into p from public.papers where id = paper for update;
  if p.kind <> 'invoice' or p.status in ('draft', 'void') then return; end if;
  select coalesce(sum(case x.kind when 'refund' then -x.minor else x.minor end), 0) into paid from public.payments x where x.paper_id = paper and x.deleted_at is null;
  state := case when p.due_minor - paid <= 0 then 'paid' when p.ends_on < private.today(p.workspace_id, moment) then 'overdue'
    when paid > 0 then 'partial' when p.viewed_at is not null then 'viewed' else 'sent' end;
  if (state, paid) is not distinct from (p.status, p.paid_minor) then return; end if;
  perform set_config('tapish.server', 'on', true);
  update public.papers set status = state, paid_minor = paid,
    paid_on = case when state = 'paid' then coalesce((select max(x.paid_on) from public.payments x where x.paper_id = paper and x.deleted_at is null), private.today(p.workspace_id, moment)) end
  where id = paper returning * into p;
  perform set_config('tapish.server', 'off', true);
  if state = 'paid' then
    update public.messages m set status = 'cancelled', send_at = null, held = null where m.paper_id = paper and m.how = 'sequence' and m.status in ('queued', 'review');
    perform private.note_event(p, 'paid', '', jsonb_build_object('minor', paid), moment);
    perform private.fire('invoicePaid', p.workspace_id, p.lead_id, p.client_id, null, paper::text, '{}');
  elsif state = 'overdue' then
    perform private.note_event(p, 'overdue', '', '{}', moment);
    perform private.tell(p.workspace_id, 'document', 'Overdue: ' || p.number || ' ' || p.to_name, p.lead_id, p.client_id);
    perform private.fire('invoiceOverdue', p.workspace_id, p.lead_id, p.client_id, null, paper::text, '{}');
  end if;
end $$;

create function private.payment_moved() returns trigger
language plpgsql security definer set search_path = ''
as $$ begin perform private.refresh_invoice(new.paper_id); return null; end $$;
create trigger moved after insert or update on public.payments for each row execute function private.payment_moved();

-- What the client gets to see and what is signed.
create function private.freeze(p public.papers) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'kind', p.kind, 'title', p.title, 'number', p.number, 'version', p.sent_version, 'currency', p.currency, 'decimals', private.decimals(p.currency),
    'paper', w.paper_size, 'date_style', w.date_style, 'number_style', w.number_style, 'free', coalesce(public.current_plan(w.id), 'free') = 'free',
    'accent', case when coalesce(public.current_plan(w.id), 'free') <> 'free' then w.accent_color end, 'issued', p.issued_on, 'ends', p.ends_on,
    'from', jsonb_build_object('name', coalesce(nullif(btrim(w.legal_name), ''), w.name), 'address', w.address, 'email', w.contact_email, 'phone', w.phone,
      'tax_label', w.tax_id_label, 'tax_id', w.tax_id),
    'to', jsonb_build_object('name', coalesce(nullif(p.to_name, ''), c.name, l.client_name, l.client_company, ''),
      'company', coalesce(case when c.kind = 'company' then coalesce(nullif(c.company, ''), c.name) end, l.client_company),
      'address', nullif(c.address, ''), 'tax_id', nullif(c.tax_id, ''), 'email', p.to_email),
    'totals', p.totals)) || jsonb_build_object('content', p.content)
  from public.workspaces w left join public.clients c on c.id = p.client_id left join public.leads l on l.id = p.lead_id and p.client_id is null
  where w.id = p.workspace_id
$$;

-- Gives the number, freezes the text and opens the link. The caller has checked everything.
create function private.issue_paper(paper uuid, moment timestamptz) returns public.papers
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  s public.paper_settings;
  body jsonb;
  n integer;
begin
  select * into p from public.papers where id = paper for update;
  select * into s from public.paper_settings where workspace_id = p.workspace_id;
  if p.number is null then
    insert into private.paper_counters values (p.workspace_id, p.kind, case when p.kind = 'invoice' then s.first_invoice else 1 end)
      on conflict (workspace_id, kind) do update set last = private.paper_counters.last + 1 returning last into n;
    p.number := case p.kind when 'proposal' then 'P-' when 'contract' then 'C-' else s.invoice_prefix end || lpad(n::text, greatest(4, char_length(n::text)), '0');
  end if;
  p.issued_on := private.today(p.workspace_id, moment);
  if p.kind = 'invoice' then p.ends_on := coalesce(p.ends_on, p.issued_on + coalesce(p.days, s.days)); end if;
  p.sent_version := p.sent_version + 1;
  body := private.freeze(p);
  perform set_config('tapish.server', 'on', true);
  update public.papers set number = p.number, issued_on = p.issued_on, ends_on = p.ends_on, sent_version = p.sent_version, frozen = body, status = 'sent',
    first_sent_at = coalesce(first_sent_at, moment), sent_at = moment, viewed_at = null, answered_at = null, link_on = true, reminded = null
  where id = paper returning * into p;
  update public.approvals set state = 'done' where subject_id = paper and state = 'waiting';
  perform set_config('tapish.server', 'off', true);
  insert into private.paper_versions (paper_id, no, body, hash) values (paper, p.sent_version, body, encode(sha256(convert_to(body::text, 'UTF8')), 'hex'));
  insert into private.paper_links (paper_id) values (paper) on conflict do nothing;
  return p;
end $$;

create function private.paper_url(p public.papers, site text) returns text
language sql stable security definer set search_path = ''
as $$ select site || case p.kind when 'proposal' then '/p/' when 'contract' then '/c/' else '/i/' end || k.key from private.paper_links k where k.paper_id = p.id $$;

create function private.paper_facts(p public.papers, sender uuid, site text) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select private.values_for(p.workspace_id, case when p.client_id is null then p.lead_id end, p.client_id, coalesce(nullif(p.to_name, ''), c.name, ''), sender)
    || jsonb_build_object('paper.number', p.number, 'paper.title', p.title, 'paper.balance', private.write_money(p.due_minor - p.paid_minor, p.currency, w.number_style),
      'paper.due', private.write_day(p.ends_on, w.date_style), 'paper.link', private.paper_url(p, site))
  from public.workspaces w left join public.clients c on c.id = p.client_id where w.id = p.workspace_id
$$;

create function private.good_signature(signature jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce(case when jsonb_typeof(signature -> 'strokes') = 'array' then
      jsonb_array_length(signature -> 'strokes') between 1 and 100 and pg_column_size(signature) < 60000
      and (select count(*) from jsonb_array_elements(signature -> 'strokes') s, jsonb_array_elements(s) n) >= 40
      and not exists (select 1 from jsonb_array_elements(signature -> 'strokes') s, jsonb_array_elements(s) n where jsonb_typeof(n) <> 'number' or n::numeric not between 0 and 2000)
    else char_length(btrim(signature ->> 'typed')) between 2 and 100 end, false)
$$;

create function private.we_sign(p public.papers, signature jsonb, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  person text := coalesce(nullif(btrim(signature ->> 'name'), ''), (select a.name from public.accounts a where a.id = auth.uid()));
begin
  update private.paper_versions v set signatures = v.signatures || jsonb_strip_nulls(jsonb_build_object('side', 'us', 'name', left(person, 120), 'party', p.frozen -> 'from' ->> 'name',
    'email', (select u.email from auth.users u where u.id = auth.uid()), 'checked', 'Signed in to Tapish', 'at', moment, 'typed', signature ->> 'typed', 'strokes', signature -> 'strokes'))
  where v.paper_id = p.id and v.no = p.sent_version;
  perform private.note_event(p, 'signedByUs', person, private.visitor(), moment);
end $$;

-- Sends a draft, or a new version of a paper that was taken back.
-- details: how "email" or "link", email, name, subject, body, site, total (as
-- shown), confirmed, why, signature (a contract that we sign first), reminders.
create function public.send_paper(paper uuid, details jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  s public.paper_settings;
  mailbox text := lower(btrim(details ->> 'email'));
  place text := rtrim(details ->> 'site', '/');
  moment timestamptz := now();
  today date;
  answer jsonb;
  mail uuid := gen_random_uuid();
  link text;
  why text;
  d jsonb;
  open bigint;
begin
  select * into p from public.papers where id = paper for update;
  if p.id is null or not private.can_edit(p.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  perform pg_advisory_xact_lock(hashtextextended('papers:' || p.workspace_id, 0));
  if p.deleted_at is not null or p.status = 'void' then return '{"refused":"gone"}'; end if;
  if p.status <> 'draft' then return '{"refused":"sent"}'; end if;
  select * into s from public.paper_settings where workspace_id = p.workspace_id;
  today := private.today(p.workspace_id, moment);
  why := case
    when coalesce(p.client_id, p.lead_id) is null then 'noClient'
    when p.kind = 'invoice' and p.client_id is null then 'noClient'
    when exists (select 1 from public.clients c where c.id = p.client_id and c.deleted_at is not null) then 'gone'
    when private.is_marketplace(p.lead_id, p.client_id) is not null then 'marketplace'
    when p.kind <> 'invoice' and btrim(p.title) = '' then 'noTitle'
    when p.kind = 'invoice' and jsonb_array_length(coalesce(p.content -> 'items', '[]')) = 0 then 'noItems'
    when p.kind <> 'invoice' and not exists (select 1 from jsonb_array_elements(coalesce(p.content -> 'sections', '[]')) x where btrim(coalesce(x ->> 'body', '')) <> '') then 'noText'
    when p.content::text ~ '\[\[' then 'fillIn'
    when exists (select 1 from jsonb_array_elements(coalesce(p.content -> 'items', '[]')) i where btrim(coalesce(i ->> 'name', '')) = '') then 'noItemName'
    when p.due_minor < 0 or p.total_minor < 0 or (p.totals ->> 'discount')::numeric > greatest((p.totals ->> 'subtotal')::numeric, 0)
      or (p.totals ->> 'deposit')::numeric > p.total_minor then 'belowZero'
    when p.ends_on < today then 'dateOver'
    when p.kind = 'invoice' and p.content -> 'pay' is null and not coalesce((p.content ->> 'no_pay')::boolean, false) then 'noPay'
    when coalesce(public.current_plan(p.workspace_id), 'free') = 'free' and p.first_sent_at is null and (select count(*) from public.papers x
      where x.workspace_id = p.workspace_id and x.first_sent_at >= date_trunc('month', today::timestamp) at time zone (select w.time_zone from public.workspaces w where w.id = p.workspace_id))
      >= private.mail_limit('free_papers') then 'plan'
    when details ->> 'signature' is not null and not private.good_signature(details -> 'signature') then 'signature'
    when place !~ '^https?://[a-z0-9.:-]+$' then 'site' end;
  if why is not null then return jsonb_build_object('refused', why); end if;
  for d in select value from jsonb_array_elements(coalesce(p.content -> 'deducts', '[]')) loop
    -- What was paid on the deposit, less what other invoices took off already.
    select private.received(x.id) - coalesce((select sum((e ->> 'minor')::bigint) from public.papers o, jsonb_array_elements(coalesce(o.content -> 'deducts', '[]')) e
      where o.workspace_id = p.workspace_id and o.id <> p.id and o.status not in ('draft', 'void') and e ->> 'id' = d ->> 'id'), 0)
      into open from public.papers x where x.id::text = d ->> 'id' and x.workspace_id = p.workspace_id and x.client_id = p.client_id and x.currency = p.currency and x.kind = 'invoice';
    if open is null or (d ->> 'minor')::bigint > open then return '{"refused":"deposit"}'; end if;
  end loop;
  if (details ->> 'total')::numeric is distinct from (case when p.kind = 'invoice' then p.due_minor else p.total_minor end)::numeric then return '{"refused":"total"}'; end if;
  if details ->> 'how' = 'email' and not private.is_email(mailbox) then return '{"refused":"noAddress"}'; end if;
  if p.kind = 'contract' and not private.is_email(mailbox) then return '{"refused":"noAddress"}'; end if;

  begin
    perform set_config('tapish.server', 'on', true);
    update public.papers set to_email = mailbox, to_name = left(coalesce(btrim(details ->> 'name'), ''), 120),
      reminders = p.kind = 'invoice' and details ->> 'how' = 'email' and coalesce((details ->> 'reminders')::boolean, false) where id = paper;
    perform set_config('tapish.server', 'off', true);
    update public.paper_settings set site = place where workspace_id = p.workspace_id and site is distinct from place;
    p := private.issue_paper(paper, moment);
    link := private.paper_url(p, place);
    if p.kind = 'contract' and details -> 'signature' is not null and details -> 'signature' <> 'null' then perform private.we_sign(p, details -> 'signature', moment); end if;
    if details ->> 'how' = 'email' then
      insert into public.messages (id, workspace_id, lead_id, client_id, direction, status, other_email, other_name, subject, body, paper_id)
      values (mail, p.workspace_id, case when p.client_id is null then p.lead_id end, p.client_id, 'out', 'draft', mailbox, p.to_name,
        left(replace(details ->> 'subject', '{{paper.number}}', p.number), 200), left(replace(replace(details ->> 'body', '{{paper.link}}', link), '{{paper.number}}', p.number), 20000), paper);
      answer := public.send_message(mail, coalesce((details ->> 'confirmed')::boolean, false), details ->> 'why');
      -- Nothing of this has happened then, also not the number.
      if answer ? 'refused' then raise exception 'refused' using errcode = 'TP001', detail = answer::text; end if;
    end if;
    perform private.note_event(p, 'sent', private.sender_name(p.workspace_id, auth.uid()),
      jsonb_build_object('email', mailbox, 'how', details ->> 'how', 'total', p.total_minor, 'currency', p.currency), moment);
    if p.kind = 'proposal' then
      update public.leads set stage = 'proposalSent', stage_at = moment where id = p.lead_id and stage in ('fresh', 'contacted');
    elsif p.kind = 'invoice' then
      perform private.refresh_invoice(paper, moment);
      perform private.fire('invoiceSent', p.workspace_id, p.lead_id, p.client_id, null, paper::text, '{}');
    end if;
  exception when sqlstate 'TP001' then
    get stacked diagnostics answer = pg_exception_detail;
    return answer;
  end;
  return jsonb_build_object('ok', true, 'number', p.number, 'link', link, 'message', case when details ->> 'how' = 'email' then mail end, 'send_at', answer -> 'send_at');
end $$;

-- Won: the client is made as in clientFromLead of the app (Rule P7).
create function private.win_lead(p public.papers, moment timestamptz) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  l public.leads;
  made uuid := p.client_id;
begin
  select * into l from public.leads where id = p.lead_id for update;
  if l.id is null then return made; end if;
  made := coalesce(made, l.client_id);
  if made is null then
    made := gen_random_uuid();
    insert into public.clients (id, workspace_id, name, kind, country, currency, won_from)
    values (made, l.workspace_id, left(coalesce(nullif(btrim(l.client_company), ''), nullif(btrim(l.client_name), ''), nullif(p.to_name, ''), l.title), 120),
      case when l.client_company is null then 'individual' else 'company' end, l.client_country, p.currency, l.id);
    insert into public.contacts (id, workspace_id, client_id, name, email, phone, is_primary, gets_invoices)
    values (gen_random_uuid(), l.workspace_id, made, coalesce(nullif(p.to_name, ''), nullif(btrim(l.client_name), ''), p.to_email, l.title), coalesce(p.to_email, lower(btrim(l.client_email))), l.client_phone, true, true);
  end if;
  if l.stage <> 'won' then
    update public.leads set stage = 'won', stage_at = moment, client_id = made, won_minor = p.total_minor, won_currency = p.currency where id = l.id;
  end if;
  return made;
end $$;

-- Makes the next paper and puts it in front of the person. Nothing is sent.
create function private.prepare(p public.papers, kind text, content jsonb, title text, project uuid, moment timestamptz) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  made uuid := gen_random_uuid();
  s public.paper_settings;
  day date := private.today(p.workspace_id, moment);
begin
  if exists (select 1 from public.papers x where x.from_id = p.id and x.kind = prepare.kind and x.deleted_at is null) then return null; end if;
  select * into s from public.paper_settings where workspace_id = p.workspace_id;
  insert into public.papers (id, workspace_id, kind, lead_id, client_id, project_id, from_id, title, currency, content, days, ends_on, to_email, to_name, created_by)
  values (made, p.workspace_id, prepare.kind, p.lead_id, p.client_id, project, p.id, prepare.title, p.currency, prepare.content,
    case when prepare.kind = 'invoice' then coalesce((select c.payment_days from public.clients c where c.id = p.client_id), s.days) end,
    case when prepare.kind = 'contract' then day + 30 end, p.to_email, p.to_name, p.created_by);
  if (select a.level from public.autopilot a where a.workspace_id = p.workspace_id) <> 'manual' then
    insert into public.approvals (workspace_id, kind, client_id, subject_id, title, made_by) values (p.workspace_id, prepare.kind, p.client_id, made, prepare.title, 'papers') on conflict do nothing;
    perform private.tell(p.workspace_id, 'approval', prepare.title, null, p.client_id);
  end if;
  perform private.did(p.workspace_id, 'documentMade', jsonb_build_object('title', prepare.title, 'kind', prepare.kind), 'app', '', p.lead_id, p.client_id);
  return made;
end $$;

-- What was agreed: the options that were taken, as normal items.
create function private.chosen(content jsonb) returns jsonb
language sql immutable set search_path = ''
as $$
  select coalesce(jsonb_agg(i - 'optional' - 'picked' order by n), '[]') from jsonb_array_elements(coalesce(content -> 'items', '[]')) with ordinality x (i, n)
  where not coalesce((i ->> 'optional')::boolean, false) or coalesce((i ->> 'picked')::boolean, false)
$$;

-- The first invoice: the deposit, or everything.
create function private.first_invoice(p public.papers) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'items', case when (p.totals ->> 'deposit')::bigint > 0
      then jsonb_build_array(jsonb_build_object('id', 'deposit', 'name', 'Deposit for ' || p.title,
        'details', case when jsonb_array_length(p.totals -> 'taxes') > 0 then 'A part of the agreed ' || private.write_money(p.total_minor, p.currency, (select w.number_style from public.workspaces w where w.id = p.workspace_id)) || ', taxes included' end, 'qty', 1000, 'price', (p.totals ->> 'deposit')::bigint))
      else private.chosen(p.content) end,
    'discount', case when (p.totals ->> 'deposit')::bigint = 0 then p.content -> 'discount' end,
    'taxes', case when (p.totals ->> 'deposit')::bigint = 0 then p.content -> 'taxes' end,
    'is_deposit', (p.totals ->> 'deposit')::bigint > 0,
    'reverse', p.content -> 'reverse', 'reverse_note', p.content -> 'reverse_note',
    'pay', (select x from jsonb_array_elements(s.pay) x order by (x ->> 'currency' = p.currency) desc nulls last limit 1),
    'notes', nullif(s.notes, ''), 'terms', nullif(s.terms, '')))
  from public.paper_settings s where s.workspace_id = p.workspace_id
$$;

create function private.start_work(p public.papers, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare made uuid;
begin
  if (select a.level from public.autopilot a where a.workspace_id = p.workspace_id) = 'manual' then return; end if;
  if not exists (select 1 from public.projects x where x.paper_id = p.id) then
    made := gen_random_uuid();
    insert into public.projects (id, workspace_id, name, client_id, lead_id, paper_id, currency, budget_minor, starts_on, created_by)
    values (made, p.workspace_id, left(p.title, 160), p.client_id, p.lead_id, p.id, p.currency, nullif(p.total_minor, 0), private.today(p.workspace_id, moment), p.created_by);
    perform set_config('tapish.server', 'on', true);
    update public.papers set project_id = made where id = p.id;
    perform set_config('tapish.server', 'off', true);
  end if;
  if p.total_minor > 0 then perform private.prepare(p, 'invoice', private.first_invoice(p), p.title, made, moment); end if;
end $$;

create function private.paper_accepted(p public.papers, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  client uuid := private.win_lead(p, moment);
  next text := coalesce(p.content ->> 'next', 'contract');
begin
  if p.client_id is null and client is not null then
    perform set_config('tapish.server', 'on', true);
    update public.papers set client_id = client where id = p.id returning * into p;
    perform set_config('tapish.server', 'off', true);
  end if;
  perform private.fire('proposalAccepted', p.workspace_id, p.lead_id, p.client_id, null, p.id::text, '{}');
  if (select a.level from public.autopilot a where a.workspace_id = p.workspace_id) = 'manual' then return; end if;
  if next = 'contract' then
    -- The clauses are put in by the app when the draft is opened, if the workspace has none of its own.
    perform private.prepare(p, 'contract', (p.content - 'sections' - 'next' - 'terms' - 'notes') || jsonb_build_object('sections', coalesce((select s.clauses from public.paper_settings s where s.workspace_id = p.workspace_id), '[]'),
      'scope', p.content -> 'sections', 'items', private.chosen(p.content)), p.title, null, moment);
  elsif next = 'invoice' then
    perform private.start_work(p, moment);
  end if;
end $$;

create function private.contract_complete(p public.papers, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform set_config('tapish.server', 'on', true);
  update public.papers set status = 'complete', answered_at = moment where id = p.id returning * into p;
  perform set_config('tapish.server', 'off', true);
  perform private.note_event(p, 'complete', '', '{}', moment);
  perform private.win_lead(p, moment);
  perform private.fire('contractSigned', p.workspace_id, p.lead_id, p.client_id, null, p.id::text, '{}');
  perform private.start_work(p, moment);
end $$;

-- What a person does with a paper that was sent.
create function public.change_paper(paper uuid, action text, details jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  moment timestamptz := now();
  person text;
begin
  select * into p from public.papers where id = paper for update;
  if p.id is null or not private.can_edit(p.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  person := private.sender_name(p.workspace_id, auth.uid());
  if action = 'link' then
    return jsonb_build_object('ok', true, 'key', (select k.key from private.paper_links k where k.paper_id = paper));
  elsif action = 'sign' then
    if p.kind <> 'contract' or p.status <> 'signed' then return '{"refused":"state"}'; end if;
    if not private.good_signature(details) then return '{"refused":"signature"}'; end if;
    perform private.we_sign(p, details, moment);
    perform private.contract_complete(p, moment);
    return '{"ok":true}';
  end if;
  perform set_config('tapish.server', 'on', true);
  if action = 'takeBack' then
    -- To change it. The client sees that a new version comes.
    if p.kind = 'invoice' or p.status not in ('sent', 'viewed', 'declined', 'expired', 'signed') then return '{"refused":"state"}'; end if;
    update public.papers set status = 'draft', ends_on = case when ends_on < private.today(workspace_id, moment) then null else ends_on end where id = paper;
    perform private.note_event(p, 'withdrawn', person, '{}', moment);
  elsif action = 'void' then
    if p.status in ('draft', 'void', 'accepted', 'complete') or p.paid_minor <> 0 or (p.status = 'paid' and p.due_minor > 0) then return '{"refused":"state"}'; end if;
    update public.papers set status = 'void', answered_at = moment where id = paper;
    update public.messages m set status = 'cancelled', send_at = null, held = null where m.paper_id = paper and m.status in ('queued', 'review');
    perform private.note_event(p, 'voided', person, jsonb_build_object('reason', left(details ->> 'reason', 300)), moment);
  elsif action in ('linkOff', 'linkOn') and p.number is not null then
    update public.papers set link_on = action = 'linkOn' where id = paper;
    perform private.note_event(p, action, person, '{}', moment);
  elsif action = 'linkReset' and p.number is not null then
    delete from private.paper_links where paper_id = paper;
    insert into private.paper_links (paper_id) values (paper);
    perform private.note_event(p, action, person, '{}', moment);
  else
    return '{"refused":"state"}';
  end if;
  perform set_config('tapish.server', 'off', true);
  return '{"ok":true}';
end $$;

-- The client's page ------------------------------------------------------------------------

-- True when this network asks too often (section 4.19).
create function private.too_often() returns boolean
language plpgsql security definer set search_path = ''
as $$
declare mark text := private.network();
begin
  if (select count(*) from private.paper_tries t where t.network = mark and t.at > now() - interval '1 minute') >= private.mail_limit('page_opens') then return true; end if;
  insert into private.paper_tries (network) values (mark);
  return false;
end $$;

create function private.hide(email text) returns text
language sql immutable set search_path = ''
as $$ select left(email, 1) || U&'\2022\2022\2022@' || split_part(email, '@', 2) $$;

create function private.show_paper(p public.papers) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  shown jsonb;
  over boolean := p.status in ('accepted', 'declined', 'complete', 'paid', 'void') and coalesce(p.answered_at, p.paid_on::timestamptz, p.sent_at) < now() - interval '90 days';
begin
  shown := jsonb_build_object('kind', p.kind, 'number', p.number, 'business', p.frozen -> 'from' ->> 'name', 'person', (select coalesce(nullif(a.name, ''), p.frozen -> 'from' ->> 'name') from public.accounts a where a.id = p.created_by),
    'status', p.status, 'date', coalesce(p.answered_at, p.sent_at), 'version', p.sent_version, 'files', coalesce((select jsonb_agg(jsonb_build_object('version', f.no, 'hash', f.hash)) from private.paper_files f where f.paper_id = p.id and f.kind = 'signed'), '[]'));
  if p.status = 'draft' then return shown || '{"state":"updating"}'; end if;
  if p.status = 'void' then return shown || jsonb_build_object('state', 'void', 'reason', (select e.facts ->> 'reason' from public.paper_events e where e.paper_id = p.id and e.what = 'voided' order by e.at desc limit 1)); end if;
  if over then return shown || '{"state":"old"}'; end if;
  return shown || jsonb_build_object('state', 'open', 'paper', p.frozen, 'balance', p.due_minor - p.paid_minor, 'paid', p.paid_minor,
    'code', private.booking_mail_on(), 'to', private.hide(p.to_email), 'to_name', p.to_name,
    'signed', coalesce((select jsonb_agg(jsonb_build_object('side', x ->> 'side', 'name', x ->> 'name', 'at', x ->> 'at') order by n) from private.paper_versions v, jsonb_array_elements(v.signatures) with ordinality y (x, n)
      where v.paper_id = p.id and v.no = p.sent_version), '[]'),
    'payments', case when p.kind = 'invoice' then coalesce((select jsonb_agg(jsonb_build_object('on', x.paid_on, 'minor', x.minor, 'kind', x.kind) order by x.paid_on) from public.payments x where x.paper_id = p.id and x.deleted_at is null), '[]') end,
    'picked', case when p.status = 'accepted' then p.content -> 'items' end, 'totals', case when p.status = 'accepted' then p.totals end,
    'says_paid', (select max(e.at) from public.paper_events e where e.paper_id = p.id and e.what = 'saysPaid'));
end $$;

create function private.find_paper(link text) returns public.papers
language sql stable security definer set search_path = ''
as $$
  select p.* from public.papers p join private.paper_links k on k.paper_id = p.id join public.workspaces w on w.id = p.workspace_id
  where k.key = link and p.link_on and p.deleted_at is null and p.number is not null and w.deletion_requested_at is null
$$;

create function public.open_paper(link text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare p public.papers;
begin
  if private.too_often() then return '{"state":"tooOften"}'; end if;
  p := private.find_paper(link);
  if p.id is null then return '{"state":"unknown"}'; end if;
  return private.show_paper(p);
end $$;

-- What the page works out while options are ticked.
create function private.with_picks(content jsonb, picks jsonb) returns jsonb
language sql immutable set search_path = ''
as $$
  select content || jsonb_build_object('items', coalesce((select jsonb_agg(case when coalesce((i ->> 'optional')::boolean, false)
    then i || jsonb_build_object('picked', coalesce(picks, '[]') ? coalesce(i ->> 'id', '')) else i end order by n) from jsonb_array_elements(content -> 'items') with ordinality x (i, n)), '[]'))
$$;
create function public.paper_total(link text, picks jsonb) returns jsonb
language sql stable security definer set search_path = ''
as $$ select private.work_out(private.with_picks(p.content, picks)) from private.find_paper(link) p where p.kind = 'proposal' and p.status in ('sent', 'viewed') $$;

create function public.answer_paper(link text, action text, details jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  moment timestamptz := now();
  person text := left(btrim(coalesce(details ->> 'name', '')), 120);
  words text := left(btrim(coalesce(details ->> 'text', '')), 2000);
  k private.paper_codes;
  checked text;
  sums jsonb;
  picked jsonb;
  made text;
begin
  if private.too_often() then return '{"result":"tooOften"}'; end if;
  p := private.find_paper(link);
  if p.id is null then return '{"state":"unknown"}'; end if;
  select * into p from public.papers where id = p.id for update;

  if action = 'seen' then
    if p.status = 'draft' or exists (select 1 from public.paper_events e where e.paper_id = p.id and e.what = 'opened' and e.at > moment - interval '30 minutes') then return '{"result":"ok"}'; end if;
    perform set_config('tapish.server', 'on', true);
    update public.papers set views = views + 1, viewed_at = coalesce(viewed_at, moment), status = case when status = 'sent' then 'viewed' else status end where id = p.id;
    perform set_config('tapish.server', 'off', true);
    perform private.note_event(p, 'opened', '', private.visitor(), moment);
    if p.viewed_at is null then perform private.tell(p.workspace_id, 'document', 'Opened: ' || p.number || ' ' || p.to_name, p.lead_id, p.client_id); end if;
    return '{"result":"ok"}';
  end if;

  if action = 'ask' then
    if words = '' or p.status in ('draft', 'void') then return '{"result":"form"}'; end if;
    if (select count(*) from public.paper_events e where e.paper_id = p.id and e.what = 'asked' and e.at > moment - interval '1 day') >= 10 then return '{"result":"tooOften"}'; end if;
    perform private.note_event(p, 'asked', person, private.visitor() || jsonb_build_object('text', words), moment);
    perform private.tell(p.workspace_id, 'document', 'Question about ' || p.number || ': ' || left(words, 200), p.lead_id, p.client_id);
    perform private.stop_record(p.lead_id, p.client_id, 'markedReplied');
    return '{"result":"ok"}';
  end if;

  if action = 'paid' then
    if p.kind <> 'invoice' or p.status in ('draft', 'void', 'paid') then return '{"result":"form"}'; end if;
    if (select count(*) from public.paper_events e where e.paper_id = p.id and e.what = 'saysPaid' and e.at > moment - interval '1 day') >= 3 then return '{"result":"tooOften"}'; end if;
    perform private.note_event(p, 'saysPaid', person, private.visitor() || jsonb_build_object('text', left(words, 500)), moment);
    perform private.tell(p.workspace_id, 'document', p.to_name || ' says that ' || p.number || ' is paid. Check your account and record it.', p.lead_id, p.client_id);
    return jsonb_build_object('result', 'ok') || private.show_paper(p);
  end if;

  -- From here on it is about this version, and only while it is open.
  if (details ->> 'version')::integer is distinct from p.sent_version then return jsonb_build_object('result', 'changed') || private.show_paper(p); end if;
  if p.status not in ('sent', 'viewed') or p.kind = 'invoice' then return jsonb_build_object('result', 'state') || private.show_paper(p); end if;
  if p.ends_on < private.today(p.workspace_id, moment) then return jsonb_build_object('result', 'state') || private.show_paper(p); end if;

  if action = 'code' then
    if not private.booking_mail_on() or p.kind <> 'contract' or private.blocked_for(p.workspace_id, p.to_email) is not null then return '{"result":"noCode"}'; end if;
    if exists (select 1 from private.paper_codes c where c.paper_id = p.id and c.created_at > moment - interval '60 seconds')
      or (select count(*) from private.paper_codes c where c.paper_id = p.id and c.created_at > moment - interval '1 hour') >= private.mail_limit('codes_an_hour') then return '{"result":"tooOften"}'; end if;
    update private.paper_codes set state = 'dropped' where paper_id = p.id and proof is null;
    insert into private.paper_codes (paper_id, code) values (p.id, lpad(((('x' || encode(substr(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 1, 6), 'hex'))::bit(48)::bigint) % 1000000)::text, 6, '0'));
    perform private.note_event(p, 'codeSent', '', jsonb_build_object('email', p.to_email), moment);
    return '{"result":"ok"}';
  elsif action = 'check' then
    select * into k from private.paper_codes c where c.paper_id = p.id and c.proof is null and c.state <> 'dropped' and c.created_at > moment - make_interval(mins => private.mail_limit('code_minutes'))
      order by c.created_at desc limit 1 for update;
    if k.id is null or k.tries >= private.mail_limit('code_tries') then return '{"result":"codeOver"}'; end if;
    if k.code <> regexp_replace(coalesce(details ->> 'code', ''), '\D', '', 'g') then
      update private.paper_codes set tries = tries + 1 where id = k.id;
      return '{"result":"codeWrong"}';
    end if;
    made := encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex');
    update private.paper_codes set proof = made, proved_at = moment where id = k.id;
    perform private.note_event(p, 'codeRight', person, private.visitor(), moment);
    return jsonb_build_object('result', 'ok', 'proof', made);
  end if;

  if p.kind = 'contract' then
    if private.booking_mail_on() then
      if not exists (select 1 from private.paper_codes c where c.paper_id = p.id and c.proof = details ->> 'proof' and c.proved_at > moment - interval '60 minutes') then return '{"result":"who"}'; end if;
      checked := 'Address checked by code';
    elsif lower(btrim(coalesce(details ->> 'email', ''))) is distinct from p.to_email then return '{"result":"who"}';
    else checked := 'Address typed, not checked by code';
    end if;
  end if;

  if action = 'decline' then
    perform set_config('tapish.server', 'on', true);
    update public.papers set status = 'declined', answered_at = moment where id = p.id returning * into p;
    perform set_config('tapish.server', 'off', true);
    perform private.note_event(p, 'declined', person, private.visitor() || jsonb_build_object('reason', left(details ->> 'reason', 60), 'text', nullif(left(words, 500), '')), moment);
    perform private.tell(p.workspace_id, 'document', 'Declined: ' || p.number || ' ' || p.to_name, p.lead_id, p.client_id);
    return jsonb_build_object('result', 'ok') || private.show_paper(p);
  elsif action = 'accept' and p.kind = 'proposal' then
    if char_length(person) < 2 or not coalesce((details ->> 'agree')::boolean, false) then return '{"result":"form"}'; end if;
    picked := private.with_picks(p.content, details -> 'picks');
    sums := private.work_out(picked);
    if (details ->> 'total')::numeric is distinct from (sums ->> 'total')::numeric then return jsonb_build_object('result', 'changed') || private.show_paper(p); end if;
    perform set_config('tapish.server', 'on', true);
    update public.papers set status = 'accepted', answered_at = moment, content = picked where id = p.id returning * into p;
    perform set_config('tapish.server', 'off', true);
    perform private.note_event(p, 'accepted', person, private.visitor() || jsonb_build_object('total', p.total_minor, 'currency', p.currency, 'deposit', (sums ->> 'deposit')::numeric,
      'picks', details -> 'picks', 'sentence', left(details ->> 'sentence', 300), 'hash', (select v.hash from private.paper_versions v where v.paper_id = p.id and v.no = p.sent_version)), moment);
    perform private.tell(p.workspace_id, 'document', 'Accepted: ' || p.number || ' ' || p.to_name, p.lead_id, p.client_id);
    perform private.paper_accepted(p, moment);
    return jsonb_build_object('result', 'ok') || private.show_paper(p);
  elsif action = 'sign' and p.kind = 'contract' then
    if char_length(person) < 2 or not coalesce((details ->> 'agree')::boolean, false) or not coalesce((details ->> 'read')::boolean, false) then return '{"result":"form"}'; end if;
    if not private.good_signature(details -> 'signature') then return '{"result":"signature"}'; end if;
    update private.paper_versions v set signatures = v.signatures || jsonb_strip_nulls(jsonb_build_object('side', 'client', 'name', person, 'party', coalesce(p.frozen -> 'to' ->> 'company', p.frozen -> 'to' ->> 'name'),
      'email', p.to_email, 'checked', checked, 'at', moment, 'typed', details -> 'signature' ->> 'typed', 'strokes', details -> 'signature' -> 'strokes'))
    where v.paper_id = p.id and v.no = p.sent_version;
    perform set_config('tapish.server', 'on', true);
    update public.papers set status = 'signed', answered_at = moment where id = p.id returning * into p;
    perform set_config('tapish.server', 'off', true);
    perform private.note_event(p, 'signed', person, private.visitor() || jsonb_build_object('email', p.to_email, 'checked', checked, 'consent', left(details ->> 'sentence', 1000)), moment);
    perform private.tell(p.workspace_id, 'document', 'Signed: ' || p.number || ' ' || person, p.lead_id, p.client_id);
    if exists (select 1 from private.paper_versions v where v.paper_id = p.id and v.no = p.sent_version and v.signatures @> '[{"side":"us"}]') then perform private.contract_complete(p, moment); end if;
    select * into p from public.papers where id = p.id;
    return jsonb_build_object('result', 'ok') || private.show_paper(p);
  end if;
  return '{"result":"form"}';
end $$;

-- The file ------------------------------------------------------------------------------------

create function private.event_words(e public.paper_events) returns text
language sql stable set search_path = ''
as $$
  select concat_ws('. ', case e.what
    when 'sent' then 'Sent by ' || e.who || case when e.facts ->> 'how' = 'email' then ' to ' || (e.facts ->> 'email') else ' as a link' end || ', version ' || e.sent_version
    when 'opened' then 'The page was opened' when 'accepted' then 'Accepted by ' || e.who when 'declined' then 'Declined' || coalesce(' by ' || nullif(e.who, ''), '')
    when 'asked' then 'The client asked a question' when 'codeSent' then 'A code was sent to ' || (e.facts ->> 'email') when 'codeRight' then 'The code was entered correctly'
    when 'signed' then 'Signed by ' || e.who || ' (' || (e.facts ->> 'email') || '). ' || (e.facts ->> 'checked') when 'signedByUs' then 'Signed by ' || e.who
    when 'complete' then 'Everyone has signed' when 'withdrawn' then 'Taken back for a new version' when 'voided' then 'Cancelled by ' || e.who else e.what end,
    'Network ' || (e.facts ->> 'ip'), nullif(e.facts ->> 'device', ''), 'Agreed to: ' || (e.facts ->> 'consent'))
$$;

-- For the function "papers": the file, or what it needs to make it.
create function public.paper_job(link text, want text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  v private.paper_versions;
  f private.paper_files;
  shown jsonb;
begin
  p := private.find_paper(link);
  if p.id is null then return null; end if;
  shown := private.show_paper(p);
  if shown ->> 'state' <> 'open' or want = 'signed' and p.status <> 'complete' then return null; end if;
  select * into f from private.paper_files x where x.paper_id = p.id and x.no = p.sent_version and x.kind = want;
  if f.hash is not null then return jsonb_build_object('stored', encode(f.bytes, 'base64'), 'number', p.number, 'client', p.frozen -> 'to' ->> 'name', 'version', p.sent_version); end if;
  select * into v from private.paper_versions x where x.paper_id = p.id and x.no = p.sent_version;
  return jsonb_build_object('paper', v.body, 'number', p.number, 'client', p.frozen -> 'to' ->> 'name', 'version', p.sent_version,
    'record', case when want = 'signed' then jsonb_build_object('hash', v.hash, 'signatures', v.signatures,
      'events', (select jsonb_agg(jsonb_build_object('at', e.at, 'words', private.event_words(e)) order by e.at) from public.paper_events e where e.paper_id = p.id and e.what not in ('linkOff', 'linkOn', 'linkReset', 'reminded')
        and e.at <= (select max(c.at) from public.paper_events c where c.paper_id = p.id and c.what = 'complete')),
      'seal', (select e.seal from public.paper_events e where e.paper_id = p.id and e.what = 'complete' order by e.at desc limit 1)) end);
end $$;

-- Keeps the first one that was made and answers with it.
create function public.keep_paper_file(link text, want text, no integer, file text) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers := private.find_paper(link);
  raw bytea := decode(file, 'base64');
begin
  if p.id is null or p.sent_version <> no then return null; end if;
  insert into private.paper_files (paper_id, no, kind, bytes, hash) values (p.id, keep_paper_file.no, want, raw, encode(sha256(raw), 'hex')) on conflict do nothing;
  return (select encode(f.bytes, 'base64') from private.paper_files f where f.paper_id = p.id and f.no = keep_paper_file.no and f.kind = want);
end $$;

-- The codes for the mail worker. "code" leaves the database once.
create function public.paper_code_work(most integer default 20) returns jsonb
language sql security definer set search_path = ''
as $$
  with taken as (
    update private.paper_codes c set state = 'sending', taken_at = now() where c.id in (select x.id from private.paper_codes x
      where x.created_at > now() - make_interval(mins => private.mail_limit('code_minutes')) and (x.state = 'queued' or x.state = 'sending' and x.taken_at < now() - interval '2 minutes') order by x.created_at limit most for update skip locked) returning c.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'code', t.code, 'to', p.to_email, 'to_name', p.to_name, 'title', p.title, 'number', p.number, 'business', p.frozen -> 'from' ->> 'name',
    'from_address', s.address_name)), '[]') from taken t join public.papers p on p.id = t.paper_id join public.mail_settings s on s.workspace_id = p.workspace_id
$$;
create function public.paper_code_done(code uuid, problem text) returns void
language sql security definer set search_path = ''
as $$ update private.paper_codes set state = case when problem is null then 'sent' else 'failed' end where id = paper_code_done.code and state = 'sending' $$;

-- The email carries the PDF.
do $$
declare
  source text := pg_get_functiondef('public.mail_work(integer,timestamptz)'::regprocedure);
  changed text := replace(source, '''signature'', (select', '''paper'', (select k.key from private.paper_links k join public.papers x on x.id = k.paper_id where x.id = m.paper_id and x.link_on), ''signature'', (select');
begin
  if changed = source then raise exception 'mail_work has changed'; end if;
  execute changed;
  source := pg_get_functiondef('private.wake_mail()'::regprocedure);
  changed := replace(source, 'and not exists (select 1 from private.booking_links k', 'and not exists (select 1 from private.paper_codes c where c.state = ''queued'' and c.created_at > now() - interval ''10 minutes'')
    and not exists (select 1 from private.booking_links k');
  if changed = source then raise exception 'wake_mail has changed'; end if;
  execute changed;
end $$;

-- The portal of a client ------------------------------------------------------------------------

create function public.client_portal(client uuid, action text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  c public.clients;
  k private.portals;
begin
  select * into c from public.clients where id = client and deleted_at is null;
  if c.id is null or not private.can_edit(c.workspace_id) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if action = 'on' then
    if c.marketplace is not null then return '{"refused":"marketplace"}'; end if;
    insert into private.portals (client_id) values (client) on conflict (client_id) do update set is_on = true;
  elsif action = 'off' then update private.portals set is_on = false where client_id = client;
  elsif action = 'reset' then
    delete from private.portals where client_id = client;
    insert into private.portals (client_id) values (client);
  end if;
  select * into k from private.portals where client_id = client;
  return jsonb_build_object('on', coalesce(k.is_on, false), 'key', case when k.is_on then k.key end, 'opened_at', k.opened_at);
end $$;

create function private.progress(p public.projects) returns integer
language sql stable security definer set search_path = ''
as $$
  select case when p.status = 'completed' then 100 when p.progress is not null then p.progress::integer
    when jsonb_array_length(p.milestones) > 0 then (select case when bool_and(coalesce((m ->> 'minor')::bigint, 0) > 0)
        then trunc(100 * coalesce(sum((m ->> 'minor')::bigint) filter (where m ->> 'done_at' is not null), 0) / sum((m ->> 'minor')::bigint))
        else trunc(100.0 * count(*) filter (where m ->> 'done_at' is not null) / count(*)) end::integer from jsonb_array_elements(p.milestones) m)
    else coalesce((select trunc(100.0 * count(*) filter (where t.done_at is not null) / nullif(count(*), 0))::integer from public.tasks t where t.project_id = p.id and t.deleted_at is null), 0) end
$$;

create function public.open_portal(link text) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  k private.portals;
  c public.clients;
  w public.workspaces;
begin
  if private.too_often() then return '{"state":"tooOften"}'; end if;
  select * into k from private.portals x where x.key = link and x.is_on;
  select * into c from public.clients x where x.id = k.client_id and x.deleted_at is null and x.marketplace is null;
  select * into w from public.workspaces x where x.id = c.workspace_id and x.deletion_requested_at is null;
  if w.id is null then return '{"state":"unknown"}'; end if;
  update private.portals set opened_at = now() where client_id = c.id;
  return jsonb_build_object('state', 'open', 'business', w.name, 'email', w.contact_email, 'phone', w.phone, 'client', c.name, 'number_style', w.number_style, 'date_style', w.date_style,
    'free', coalesce(public.current_plan(w.id), 'free') = 'free',
    'papers', (select coalesce(jsonb_agg(jsonb_build_object('kind', p.kind, 'number', p.number, 'title', p.title, 'status', p.status, 'date', p.issued_on, 'ends', p.ends_on, 'currency', p.currency,
        'decimals', private.decimals(p.currency), 'total', p.total_minor, 'balance', p.due_minor - p.paid_minor, 'key', l.key) order by p.sent_at desc), '[]')
      from public.papers p join private.paper_links l on l.paper_id = p.id where p.client_id = c.id and p.link_on and p.deleted_at is null and p.status not in ('draft', 'void')),
    'projects', (select coalesce(jsonb_agg(jsonb_build_object('name', p.name, 'status', p.status, 'progress', private.progress(p), 'ends', p.ends_on,
        'milestones', (select coalesce(jsonb_agg(jsonb_build_object('name', m ->> 'name', 'due', m ->> 'due_on', 'done', m ->> 'done_at' is not null) order by n), '[]') from jsonb_array_elements(p.milestones) with ordinality x (m, n))) order by p.created_at desc), '[]')
      from public.projects p where p.client_id = c.id and p.shared and p.deleted_at is null and p.status <> 'cancelled'));
end $$;

-- What comes with time ------------------------------------------------------------------------------

create function private.next_run(first_day date, every text, after date) returns date
language sql immutable set search_path = ''
as $$
  select min(d) from (select case every when 'week' then first_day + 7 * n when 'twoWeeks' then first_day + 14 * n
    else (first_day + make_interval(months => n * case every when 'month' then 1 when 'quarter' then 3 else 12 end))::date end as d
    from generate_series(0, 1300) n) x where d > after
$$;

create function private.fill_days(words text, day date) returns text
language sql immutable set search_path = ''
as $$
  select replace(replace(replace(replace(words, '{month}', trim(to_char(day, 'Month'))), '{year}', to_char(day, 'YYYY')),
    '{previous_month}', trim(to_char(day - interval '1 month', 'Month'))), '{next_month}', trim(to_char(day + interval '1 month', 'Month')))
$$;

create function private.fill_words(content jsonb, day date) returns jsonb
language sql immutable set search_path = ''
as $$
  select jsonb_strip_nulls(content || jsonb_build_object('notes', private.fill_days(content ->> 'notes', day),
    'items', (select jsonb_agg(i || jsonb_build_object('name', private.fill_days(i ->> 'name', day)) || case when i ? 'details' then jsonb_build_object('details', private.fill_days(i ->> 'details', day)) else '{}' end order by n)
      from jsonb_array_elements(content -> 'items') with ordinality x (i, n))))
$$;

-- An email that a rule sends. It waits its cancel time and goes in the open hours.
create function private.queue_paper_mail(p public.papers, subject text, body text, name text, moment timestamptz) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  rules public.autopilot;
  facts jsonb;
  made uuid := gen_random_uuid();
  sender uuid;
  place text := (select s.site from public.paper_settings s where s.workspace_id = p.workspace_id);
begin
  if place is null or p.to_email is null or private.blocked_for(p.workspace_id, p.to_email) is not null or private.is_marketplace(p.lead_id, p.client_id) is not null
    or not exists (select 1 from private.addresses a where a.workspace_id = p.workspace_id and a.email = p.to_email and a.reviewed_at is not null) then return false; end if;
  sender := coalesce((select m.account_id from public.memberships m where m.workspace_id = p.workspace_id and m.account_id = p.created_by and m.state = 'active' and m.role <> 'viewer'),
    (select m.account_id from public.memberships m where m.workspace_id = p.workspace_id and m.role = 'owner' and m.state = 'active' limit 1));
  select * into rules from public.autopilot where workspace_id = p.workspace_id;
  facts := private.paper_facts(p, sender, place);
  subject := private.fill(subject, facts);
  body := private.fill(body, facts);
  if subject || body ~ '\{\{|\[\[' then return false; end if;
  insert into public.messages (id, workspace_id, lead_id, client_id, direction, status, other_email, other_name, subject, body, sender_id, how, sequence_name, paper_id, send_at, happened_at)
  values (made, p.workspace_id, case when p.client_id is null then p.lead_id end, p.client_id, 'out', 'queued', p.to_email, p.to_name, left(subject, 200), left(body, 20000), sender, 'sequence', name, p.id,
    private.open_from(rules, private.zone_of(p.workspace_id, p.client_id), moment + make_interval(mins => rules.cancel_minutes)), moment);
  insert into private.mail_items (message_id) values (made);
  return true;
end $$;

create function private.run_papers(moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  p public.papers;
  s public.paper_settings;
  r public.schedules;
  w public.workspaces;
  ran integer := 0;
  due integer;
  made uuid;
  sent boolean;
begin
  for p in select x.* from public.papers x where x.kind <> 'invoice' and x.status in ('sent', 'viewed') and x.ends_on < private.today(x.workspace_id, moment) for update skip locked loop
    perform set_config('tapish.server', 'on', true);
    update public.papers set status = 'expired' where id = p.id;
    perform set_config('tapish.server', 'off', true);
    perform private.note_event(p, 'expired', '', '{}', moment);
    ran := ran + 1;
  end loop;
  for p in select x.* from public.papers x where x.kind = 'invoice' and x.status in ('sent', 'viewed', 'partial') and x.ends_on < private.today(x.workspace_id, moment) loop
    perform private.refresh_invoice(p.id, moment);
    ran := ran + 1;
  end loop;

  -- Reminders: the last step that is due, once, and only if it became due in the last two days.
  for p in select x.* from public.papers x where x.kind = 'invoice' and x.reminders and x.link_on and x.status in ('sent', 'viewed', 'partial', 'overdue') for update skip locked loop
    select * into s from public.paper_settings where workspace_id = p.workspace_id;
    select max(d) into due from unnest(s.remind_days) d where d <= private.today(p.workspace_id, moment) - p.ends_on and d > coalesce(p.reminded, -32000);
    if due is null or p.issued_on + 1 > private.today(p.workspace_id, moment) then continue; end if;
    -- The client said that it is paid: five days to look.
    if exists (select 1 from public.paper_events e where e.paper_id = p.id and e.what = 'saysPaid' and e.at > moment - interval '5 days')
      and (select count(*) from public.paper_events e where e.paper_id = p.id and e.what = 'saysPaid') <= 2 then continue; end if;
    perform set_config('tapish.server', 'on', true);
    update public.papers set reminded = due where id = p.id;
    perform set_config('tapish.server', 'off', true);
    if private.today(p.workspace_id, moment) - p.ends_on - due <= 2 and private.queue_paper_mail(p, s.remind_subject, s.remind_body, 'Payment reminders', moment) then
      perform private.note_event(p, 'reminded', '', jsonb_build_object('day', due), moment);
      ran := ran + 1;
    end if;
  end loop;

  for r in select x.* from public.schedules x where x.is_on and x.deleted_at is null and x.next_on <= (moment at time zone 'UTC')::date + 1 for update skip locked loop
    select * into w from public.workspaces where id = r.workspace_id;
    if (moment at time zone w.time_zone) < r.next_on + time '09:00' then continue; end if;
    if r.ends_on < r.next_on or coalesce(public.current_plan(r.workspace_id), 'free') = 'free' then
      update public.schedules set is_on = false, problem = case when r.ends_on < r.next_on then 'ended' else 'plan' end where id = r.id;
      continue;
    end if;
    made := gen_random_uuid();
    insert into public.papers (id, workspace_id, kind, client_id, schedule_id, title, currency, content, days, to_email, to_name, created_by)
    values (made, r.workspace_id, 'invoice', r.client_id, r.id, r.name, r.currency, private.fill_words(r.content, r.next_on), r.days, r.to_email, r.to_name, r.created_by) returning * into p;
    update public.schedules set next_on = private.next_run(first_on, every, next_on), problem = null where id = r.id;
    ran := ran + 1;
    sent := false;
    if r.automatic and p.due_minor > 0 and (p.content -> 'pay' is not null or coalesce((p.content ->> 'no_pay')::boolean, false))
      and exists (select 1 from public.autopilot a where a.workspace_id = r.workspace_id and a.paused_at is null) then
      begin
        select * into s from public.paper_settings where workspace_id = r.workspace_id;
        p := private.issue_paper(made, moment);
        if not private.queue_paper_mail(p, s.invoice_subject, s.invoice_body, r.name, moment) then raise exception 'refused' using errcode = 'TP001'; end if;
        perform set_config('tapish.server', 'on', true);
        update public.papers set reminders = true where id = made;
        perform set_config('tapish.server', 'off', true);
        perform private.note_event(p, 'sent', 'Tapish', jsonb_build_object('email', p.to_email, 'how', 'email', 'total', p.total_minor, 'currency', p.currency), moment);
        perform private.did(r.workspace_id, 'documentSent', jsonb_build_object('title', p.number, 'name', p.to_name), 'app', '', null, r.client_id);
        sent := true;
      exception when sqlstate 'TP001' then sent := false;
      end;
    end if;
    if not sent then
      insert into public.approvals (workspace_id, kind, client_id, subject_id, title, made_by) values (r.workspace_id, 'invoice', r.client_id, made, r.name, 'papers') on conflict do nothing;
      perform private.tell(r.workspace_id, 'approval', r.name, null, r.client_id);
    end if;
  end loop;
  return ran;
end $$;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('papers', '* * * * *', 'select private.run_papers()');
    perform cron.schedule('paper-tries', '41 * * * *', 'delete from private.paper_tries where at < now() - interval ''1 day''');
    perform cron.schedule('paper-codes', '43 * * * *', 'delete from private.paper_codes where created_at < now() - interval ''1 day''');
  end if;
end $$;

-- Who may call what -------------------------------------------------------------------------------------

revoke execute on all functions in schema private from public, anon;
do $$
declare f record;
begin
  -- What only the functions above call.
  for f in select p.oid::regprocedure as name from pg_proc p where p.pronamespace = 'private'::regnamespace and p.proname in ('note_event', 'refresh_invoice', 'freeze', 'issue_paper', 'paper_url', 'paper_facts',
    'we_sign', 'win_lead', 'prepare', 'first_invoice', 'start_work', 'paper_accepted', 'contract_complete', 'too_often', 'show_paper', 'find_paper', 'queue_paper_mail', 'run_papers', 'received', 'visitor', 'progress') loop
    execute format('revoke execute on function %s from authenticated', f.name);
  end loop;
  for f in select p.oid::regprocedure as name from pg_proc p where p.pronamespace = 'private'::regnamespace and p.proname in ('share', 'cut_of', 'work_out', 'whole', 'good_cut', 'good_link', 'good_content') loop
    execute format('grant execute on function %s to authenticated, service_role', f.name);
  end loop;
end $$;
revoke execute on function public.send_paper(uuid, jsonb), public.change_paper(uuid, text, jsonb), public.client_portal(uuid, text) from public, anon;
grant execute on function public.send_paper(uuid, jsonb), public.change_paper(uuid, text, jsonb), public.client_portal(uuid, text) to authenticated, service_role;
revoke execute on function public.paper_job(text, text), public.keep_paper_file(text, text, integer, text), public.paper_code_work(integer), public.paper_code_done(uuid, text) from public, anon, authenticated;
grant execute on function public.paper_job(text, text), public.keep_paper_file(text, text, integer, text), public.paper_code_work(integer), public.paper_code_done(uuid, text) to service_role;
revoke execute on function public.open_paper(text), public.paper_total(text, jsonb), public.answer_paper(text, text, jsonb), public.open_portal(text) from public;
grant execute on function public.open_paper(text), public.paper_total(text, jsonb), public.answer_paper(text, text, jsonb), public.open_portal(text) to anon, authenticated, service_role;
