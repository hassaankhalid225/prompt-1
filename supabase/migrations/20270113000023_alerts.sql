-- Telling people outside the app: push, email, Slack and Telegram, each person's own quiet hours,
-- the daily digest and the weekly summary (docs/prd/01, sections 4.8 and 4.9).
-- The list in the app (public.notices) stays the source: an alert is a copy of a row there.

-- What a person chose. Empty means the starting settings.
create function private.good_alerts(a jsonb) returns boolean language sql immutable set search_path = ''
as $$
  select jsonb_typeof(a) = 'object' and pg_column_size(a) < 4000
    and not exists (select 1 from jsonb_object_keys(a) k where k not in ('push', 'email', 'chat', 'quiet', 'digest', 'weekly'))
    and not exists (select 1 from jsonb_each(a) e where e.key in ('push', 'email', 'chat', 'quiet', 'digest') and jsonb_typeof(e.value) <> 'object')
    and not exists (select 1 from jsonb_each(a) e, jsonb_each(case when jsonb_typeof(e.value) = 'object' then e.value else '{}' end) c
      where e.key in ('push', 'email', 'chat') and jsonb_typeof(c.value) <> 'boolean')
    and jsonb_typeof(coalesce(a -> 'weekly', 'true')) = 'boolean'
    and jsonb_typeof(coalesce(a #> '{quiet,on}', 'true')) = 'boolean'
    and coalesce(a #>> '{quiet,from}', '22:00') ~ '^([01]\d|2[0-3]):[0-5]\d$' and coalesce(a #>> '{quiet,to}', '07:00') ~ '^([01]\d|2[0-3]):[0-5]\d$'
    and coalesce(a #>> '{quiet,from}', '22:00') <> coalesce(a #>> '{quiet,to}', '07:00')
    and coalesce(a #> '{quiet,days}', '[1]') <@ '[1,2,3,4,5,6,7]' and jsonb_typeof(coalesce(a #> '{quiet,days}', '[1]')) = 'array'
    and jsonb_typeof(coalesce(a #> '{quiet,still}', '[]')) = 'array'
    and jsonb_typeof(coalesce(a #> '{digest,on}', 'true')) = 'boolean' and jsonb_typeof(coalesce(a #> '{digest,weekdays}', 'true')) = 'boolean'
    and coalesce(a #>> '{digest,at}', '08:00') ~ '^([01]\d|2[0-3]):[0-5]\d$'
$$;
alter table public.accounts add column alerts jsonb not null default '{}' check (private.good_alerts(alerts));
grant update (alerts) on public.accounts to authenticated;
-- The list in the app has everything from now on. What was switched off there is a choice of a channel now.
update public.accounts set notices_off = '{}' where notices_off <> '{}';
revoke update (notices_off) on public.accounts from authenticated;

create table private.push_devices (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.accounts (id) on delete cascade,
  kind text not null check (kind in ('web', 'phone')),
  -- The address of a browser, or the token of a phone. Whoever knows it can only send with our key.
  address text not null unique check (char_length(address) <= 2000),
  p256dh text check (char_length(p256dh) <= 200),
  auth text check (char_length(auth) <= 100),
  name text not null default '' check (char_length(name) <= 80),
  details boolean not null default false,
  created_at timestamptz not null default now(),
  check (kind = 'phone' or (p256dh is not null and auth is not null))
);
create index on private.push_devices (account_id);

create table private.chats (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces (id) on delete cascade,
  account_id uuid not null references public.accounts (id) on delete cascade,
  channel text not null check (channel in ('slack', 'telegram')),
  -- Slack's address for posting, or the number of the Telegram chat. It never leaves the server.
  address text not null check (char_length(address) <= 500),
  name text not null default '' check (char_length(name) <= 120),
  details boolean not null default false,
  problem text,
  created_at timestamptz not null default now(),
  unique (workspace_id, account_id, channel)
);
create index on private.chats (account_id);

-- One attempt to connect a chat. Only the hash of the code is kept.
create table private.chat_codes (
  hash text primary key,
  workspace_id uuid not null references public.workspaces (id) on delete cascade,
  account_id uuid not null references public.accounts (id) on delete cascade,
  channel text not null,
  ends_at timestamptz not null default now() + interval '10 minutes'
);

create table private.alerts (
  id uuid primary key default gen_random_uuid(),
  notice_id uuid references public.notices (id) on delete cascade,
  workspace_id uuid references public.workspaces (id) on delete cascade,
  account_id uuid not null references public.accounts (id) on delete cascade,
  channel text not null check (channel in ('push', 'email', 'slack', 'telegram')),
  target uuid,
  kind text not null,
  short text not null,
  full_text text not null,
  path text not null default '/notifications',
  -- More than one event in one message.
  burst integer not null default 0,
  held boolean not null default false,
  tries smallint not null default 0,
  send_at timestamptz not null default now(),
  sent_at timestamptz,
  problem text,
  created_at timestamptz not null default now()
);
create index on private.alerts (send_at) where sent_at is null;
create index on private.alerts (account_id, kind, created_at);
create index on private.alerts (notice_id);

create table private.digests (
  account_id uuid primary key references public.accounts (id) on delete cascade,
  daily_at timestamptz,
  weekly_on date
);

-- The link under an email that changes what is sent, without signing in. It works for 60 days.
create table private.mail_choices (
  key text primary key default replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
  account_id uuid not null references public.accounts (id) on delete cascade,
  kind text not null,
  created_at timestamptz not null default now()
);

alter table private.push_devices enable row level security;
alter table private.chats enable row level security;
alter table private.chat_codes enable row level security;
alter table private.alerts enable row level security;
alter table private.digests enable row level security;
alter table private.mail_choices enable row level security;

-- An email that can be stopped carries the key for the mail app's own button.
alter table private.letters add column choice text;

create or replace function public.letter_work(most integer) returns jsonb language sql security definer set search_path = ''
as $$
  with due as (
    select id from private.letters where sent_at is null and send_at <= now() and tries < 8 order by send_at limit most for update skip locked
  ), taken as (
    update private.letters l set tries = tries + 1, send_at = now() + interval '1 hour' from due where l.id = due.id returning l.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'to', to_address, 'subject', subject, 'body', body, 'button', button, 'path', path, 'footer', footer, 'choice', choice)), '[]') from taken
$$;

create function private.optional_letter(person uuid, kind text, subject text, body text[], button text, path text) returns void
language plpgsql security definer set search_path = ''
as $$
declare link text;
begin
  if private.email_of(person) is null then return; end if;
  insert into private.mail_choices (account_id, kind) values (person, kind) returning key into link;
  insert into private.letters (to_address, subject, body, button, path, footer, choice)
  values (lower(private.email_of(person)), subject, body, button, path, jsonb_build_array(jsonb_build_object('text', 'Change which emails you get', 'path', '/emails/' || link)), link);
end $$;

-- The row of the settings an event belongs to. A kind that is not in private.alert_starts cannot be chosen.
create function private.alert_kind(kind text, words text) returns text language sql immutable set search_path = ''
as $$
  select case
    when kind = 'lead' and words like 'hot:%' then 'hot'
    when kind = 'document' and words like 'Opened: %' then 'opened'
    when kind = 'team' and split_part(words, ':', 1) in ('hookStopped', 'chatStopped') then 'connection'
    when kind = 'team' and split_part(words, ':', 1) in ('keyMade', 'keyGone', 'setupLeft') then 'security'
    when kind = 'team' and split_part(words, ':', 1) in ('lead', 'task') then 'assigned'
    else kind end
$$;

-- Starting settings: push, email, chat. Null: not offered there. 'security' is always sent.
-- Emails about the plan, the team and support have their own texts, so they are not sent twice.
create function private.alert_starts(kind text) returns boolean[] language sql immutable set search_path = ''
as $$
  select case kind
    when 'hot' then '{t,f,t}' when 'lead' then '{t,f,f}' when 'assigned' then '{t,f,f}'
    when 'replied' then '{t,t,t}' when 'booked' then '{t,t,f}' when 'approval' then '{t,f,f}'
    when 'document' then '{t,t,t}' when 'opened' then '{f,f,f}' when 'paid' then '{t,t,f}'
    when 'words' then '{t,f,f}' when 'bounced' then '{t,f,f}' when 'automation' then '{t,f,f}'
    when 'team' then '{f,f,f}' when 'connection' then '{t,t,null}' when 'security' then '{t,t,null}'
    when 'support' then '{t,null,null}' when 'plan' then '{f,null,null}'
    when 'test' then '{t,t,t}' end::boolean[]
$$;

create function private.wants_alert(alerts jsonb, kind text, channel text) returns boolean language sql immutable set search_path = ''
as $$
  select coalesce(case when kind = 'security' then null else (alerts #>> array[channel, kind])::boolean end and s.at is not null, s.at, false)
  from (select (private.alert_starts(kind))[case channel when 'push' then 1 when 'email' then 2 else 3 end] as at) s
$$;

-- What it says where others may look on, and what it says in the person's own mailbox.
create function private.alert_words(kind text, words text) returns text[] language sql immutable set search_path = ''
as $$
  select case kind
    when 'lead' then case w.what
      when 'new' then array['New lead', 'New lead: ' || w.about]
      when 'hot' then array['A hot lead just arrived', 'A hot lead just arrived: ' || w.about]
      when 'board' then array['A job search found a strong match', 'A job search found a strong match: ' || w.about]
      when 'held' then array['Something is waiting in Held items', 'Waiting in Held items: ' || w.about]
      when 'mails' then array['Too many emails arrived today', 'More emails arrived at your lead address than one day takes. The rest was turned away.']
      when 'forms' then array['A form reached its limit', 'Your forms got more entries than one day takes. The rest waits in Held items.']
      else array['News about a lead', words] end
    when 'replied' then array['A client replied', words || ' replied']
    when 'approval' then array['Something is waiting for your yes', '“' || words || '” is waiting for your yes']
    when 'bounced' then array['An email did not arrive', 'An email to ' || words || ' did not arrive']
    when 'automation' then array['An automation was switched off', 'The automation “' || words || '” failed five times and is off']
    when 'booked' then array[case w.what when 'Cancelled' then 'A booking was cancelled' when 'Moved' then 'A booking was moved' else 'New booking' end,
      case when w.what in ('Cancelled', 'Moved') then words else 'New booking: ' || words end]
    when 'document' then array[case when w.what = 'Accepted' then 'A proposal was accepted' when w.what = 'Declined' then 'A document was declined'
      when w.what = 'Signed' then 'A contract was signed' when w.what = 'Overdue' then 'An invoice is overdue' when w.what = 'Opened' then 'A document was opened'
      when words like 'Question about %' then 'A client asked a question' when words like '% says that %' then 'A client says they have paid an invoice' else 'News about a document' end, words]
    when 'paid' then array['An invoice was paid', words]
    when 'words' then array['An automation has a note for you', words]
    when 'team' then case w.what
      when 'lead' then array['A lead was assigned to you', 'A lead was assigned to you: ' || w.about]
      when 'task' then array['A task was assigned to you', 'A task was assigned to you: ' || w.about]
      when 'hookStopped' then array['A connection needs attention', 'The webhook to ' || w.about || ' failed too often and is off.']
      when 'chatStopped' then array['A connection needs attention', w.about || ' takes no more alerts from Tapish. Connect it again.']
      when 'keyMade' then array['Security: an API key was made', 'The API key “' || w.about || '” was made. If nobody in your team did this, revoke it.']
      when 'keyGone' then array['Security: an API key was revoked', 'The API key “' || w.about || '” was revoked.']
      when 'setupLeft' then array['Security: keys and webhooks were switched off', w.about || ' is no longer an admin, so the keys and webhooks they set up are off.']
      when 'joined' then array['Your team changed', w.about || ' joined your team']
      when 'left' then array['Your team changed', w.about || ' left your team']
      when 'declined' then array['Your team changed', w.about || ' declined your invitation']
      else array['Your team changed', 'Your team changed. Open Tapish to see how.'] end
    when 'support' then array['News from Tapish support', case when w.what in ('ended', 'asked') then 'Tapish support asked to look at your workspace, or its access ended.' else 'Tapish support wrote to you.' end]
    when 'plan' then array['News about your plan', 'There is news about your plan.']
    when 'test' then array['Test from Tapish. Notifications are working.', 'Test from Tapish. Notifications are working.']
    else array['News in Tapish', words] end
  from (select case when position(':' in words) > 0 then split_part(words, ':', 1) else words end as what, btrim(substr(words, position(':' in words) + 1)) as about) w
$$;

create function private.alert_path(n public.notices) returns text language sql immutable set search_path = ''
as $$
  select case
    when n.lead_id is not null then '/leads/' || n.lead_id
    when n.client_id is not null then '/clients/' || n.client_id
    when n.kind = 'approval' then '/today'
    when n.words like 'chatStopped:%' then '/settings/notifications'
    when private.alert_kind(n.kind, n.words) in ('connection', 'security') then '/settings/api'
    when n.kind = 'plan' then '/settings/billing'
    else '/notifications' end
$$;

create function private.person_zone(person uuid, workspace uuid default null) returns text language sql stable security definer set search_path = ''
as $$
  select coalesce((select a.time_zone from public.accounts a where a.id = person), (select w.time_zone from public.workspaces w where w.id = workspace),
    (select w.time_zone from public.memberships m join public.workspaces w on w.id = m.workspace_id where m.account_id = person and m.state = 'active' order by m.workspace_id limit 1), 'UTC')
$$;

-- When the quiet hours that run now end. Null: none run.
create function private.quiet_until(alerts jsonb, zone text, moment timestamptz) returns timestamptz language plpgsql stable set search_path = ''
as $$
declare
  q jsonb := alerts -> 'quiet';
  since time := coalesce(q ->> 'from', '22:00')::time;
  till time := coalesce(q ->> 'to', '07:00')::time;
  days jsonb := coalesce(q -> 'days', '[1,2,3,4,5,6,7]');
  here timestamp := moment at time zone zone;
  began date;
begin
  if not coalesce((q ->> 'on')::boolean, false) then return null; end if;
  -- The day that counts is the one on which the quiet hours began.
  if since < till then
    if here::time < since or here::time >= till then return null; end if;
    began := here::date;
  elsif here::time >= since then began := here::date;
  elsif here::time < till then began := here::date - 1;
  else return null; end if;
  if not days @> to_jsonb(extract(isodow from began)::integer) then return null; end if;
  return ((case when since < till then began else began + 1 end) + till) at time zone zone;
end $$;

create function private.alert_group(kind text, n integer) returns text language sql immutable set search_path = ''
as $$
  select n || ' ' || case kind
    when 'hot' then case n when 1 then 'hot lead' else 'hot leads' end when 'lead' then case n when 1 then 'new lead' else 'new leads' end
    when 'replied' then case n when 1 then 'client reply' else 'client replies' end when 'approval' then 'waiting for your yes'
    when 'booked' then case n when 1 then 'booking' else 'bookings' end when 'document' then case n when 1 then 'document answer' else 'document answers' end
    when 'opened' then case n when 1 then 'opened document' else 'opened documents' end when 'paid' then case n when 1 then 'paid invoice' else 'paid invoices' end
    when 'bounced' then case n when 1 then 'email that did not arrive' else 'emails that did not arrive' end when 'assigned' then 'assigned to you'
    else case n when 1 then 'other notification' else 'other notifications' end end
$$;

-- One alert for one device, chat or mailbox. From the fourth of a kind in ten minutes they come as one.
create function private.put_alert(n public.notices, a public.accounts, the_channel text, the_target uuid, moment timestamptz) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  k text := private.alert_kind(n.kind, n.words);
  w text[] := private.alert_words(n.kind, n.words);
  quiet timestamptz;
  recent integer;
begin
  if the_channel <> 'email' and k <> 'security' and k <> 'test' and not coalesce(a.alerts #> '{quiet,still}', '[]') ? k then
    quiet := private.quiet_until(a.alerts, private.person_zone(a.id, n.workspace_id), moment);
  end if;
  if quiet is null and k <> 'test' then
    update private.alerts x set burst = x.burst + 1 where x.account_id = a.id and x.channel = the_channel and x.target is not distinct from the_target
      and x.kind = k and x.burst > 0 and x.sent_at is null and x.tries = 0;
    if found then return; end if;
    select count(*) into recent from private.alerts x where x.account_id = a.id and x.channel = the_channel and x.target is not distinct from the_target and x.kind = k and x.created_at > moment - interval '10 minutes';
    if recent >= 3 then
      insert into private.alerts (workspace_id, account_id, channel, target, kind, short, full_text, burst, send_at, created_at)
      values (n.workspace_id, a.id, the_channel, the_target, k, '', '', 1, moment + interval '10 minutes', moment);
      return;
    end if;
  end if;
  insert into private.alerts (notice_id, workspace_id, account_id, channel, target, kind, short, full_text, path, held, send_at, created_at)
  values (n.id, n.workspace_id, a.id, the_channel, the_target, k, w[1], w[2], private.alert_path(n), quiet is not null,
    coalesce(quiet, case when n.kind = 'lead' and n.words like 'new:%' and exists (select 1 from private.unread u where u.lead_id = n.lead_id) then moment + interval '90 seconds' else moment end), moment);
end $$;

create function private.send_alerts(n public.notices, moment timestamptz default now()) returns void language plpgsql security definer set search_path = ''
as $$
declare
  a public.accounts;
  k text := private.alert_kind(n.kind, n.words);
  d record;
begin
  select * into a from public.accounts where id = n.account_id;
  if a.id is null or n.deleted_at is not null then return; end if;
  if private.wants_alert(a.alerts, k, 'push') then
    for d in select id from private.push_devices where account_id = a.id loop perform private.put_alert(n, a, 'push', d.id, moment); end loop;
  end if;
  if private.wants_alert(a.alerts, k, 'chat') then
    -- Two people with the same channel: one post.
    for d in select c.id, c.channel, c.address from private.chats c where c.account_id = a.id and c.workspace_id = n.workspace_id and c.problem is null loop
      if k = 'test' or not exists (select 1 from private.alerts x join private.chats o on o.id = x.target join public.notices s on s.id = x.notice_id
        where o.address = d.address and o.id <> d.id and s.workspace_id = n.workspace_id and s.kind = n.kind and s.words = n.words and s.lead_id is not distinct from n.lead_id
          and x.created_at > moment - interval '1 minute') then
        perform private.put_alert(n, a, d.channel, d.id, moment);
      end if;
    end loop;
  end if;
  if private.wants_alert(a.alerts, k, 'email') then perform private.put_alert(n, a, 'email', null, moment); end if;
end $$;

create function private.notice_alerts() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.words not like 'hot:%' or old.words like 'hot:%' then return null; end if;
    delete from private.alerts where notice_id = new.id and sent_at is null and tries = 0;
  end if;
  perform private.send_alerts(new);
  return null;
exception when others then
  -- An alert never stops what happened.
  raise warning 'alert not made: %', sqlerrm;
  return null;
end $$;
create trigger notice_alerts after insert or update of words on public.notices for each row execute function private.notice_alerts();

-- A lead that turns out to be hot once it is read: the news about it says so.
create function private.lead_hot() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.arrived and new.stage = 'fresh' and new.created_at > now() - interval '1 day' then
    update public.notices n set words = 'hot:' || substr(n.words, 5) where n.lead_id = new.id and n.kind = 'lead' and n.words like 'new:%' and n.deleted_at is null;
  end if;
  return null;
end $$;
create trigger lead_hot after update of band on public.leads for each row when (new.band = 'hot' and old.band is distinct from 'hot') execute function private.lead_hot();

-- What waits is put together, emails are written, and the rest is handed to the function `alerts`.
create function private.gather_alerts(moment timestamptz default now()) returns void language plpgsql security definer set search_path = ''
as $$
declare g record; x private.alerts;
begin
  for g in select account_id, channel, target, count(*) n, min(workspace_id::text)::uuid room, min(short) one, min(full_text) one_full, min(path) path, min(kind) kind
    from private.alerts where held and sent_at is null and send_at <= moment group by account_id, channel, target loop
    if g.n > 1 then
      insert into private.alerts (workspace_id, account_id, channel, target, kind, short, full_text, burst)
      select g.room, g.account_id, g.channel, g.target, 'quiet', t.said, t.said, g.n
      from (select 'While quiet hours were on: ' || string_agg(private.alert_group(kind, n), ', ' order by n desc, kind) || '.' said
        from (select kind, count(*)::integer n from private.alerts where held and sent_at is null and send_at <= moment and account_id = g.account_id and channel = g.channel and target is not distinct from g.target group by kind) q) t;
      delete from private.alerts where held and sent_at is null and send_at <= moment and account_id = g.account_id and channel = g.channel and target is not distinct from g.target;
    else
      update private.alerts set held = false where held and sent_at is null and send_at <= moment and account_id = g.account_id and channel = g.channel and target is not distinct from g.target;
    end if;
  end loop;
  update private.alerts set short = private.alert_group(kind, burst) || ' in the last minutes', full_text = private.alert_group(kind, burst) || ' in the last minutes'
  where burst > 0 and short = '' and sent_at is null and send_at <= moment;
  for x in select * from private.alerts where channel = 'email' and sent_at is null and send_at <= moment for update skip locked loop
    perform private.optional_letter(x.account_id, x.kind, x.short, array[x.full_text], 'Open in Tapish', x.path);
    update private.alerts set sent_at = moment where id = x.id;
  end loop;
end $$;

create function public.alert_work(most integer default 50, moment timestamptz default now()) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare found jsonb;
begin
  perform private.gather_alerts(moment);
  with due as (
    select id from private.alerts where sent_at is null and channel <> 'email' and send_at <= moment and tries < 3 order by send_at limit most for update skip locked
  ), taken as (
    update private.alerts x set tries = x.tries + 1, send_at = moment + case x.tries when 0 then interval '1 minute' else interval '5 minutes' end from due where x.id = due.id returning x.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'channel', t.channel, 'kind', t.kind, 'text', case when coalesce(d.details, c.details) then t.full_text else t.short end,
    'details', coalesce(d.details, c.details, false), 'path', t.path, 'phone', d.kind = 'phone', 'address', coalesce(d.address, c.address), 'p256dh', d.p256dh, 'auth', d.auth)), '[]') into found
  from taken t left join private.push_devices d on d.id = t.target left join private.chats c on c.id = t.target where coalesce(d.address, c.address) is not null;
  return found;
end $$;

create function public.alert_done(alert uuid, trouble text default null, gone boolean default false) returns void language plpgsql security definer set search_path = ''
as $$
declare x private.alerts; c private.chats;
begin
  update private.alerts set sent_at = case when trouble is null then now() end, problem = left(trouble, 200) where id = alert returning * into x;
  if not gone or x.id is null then return; end if;
  delete from private.push_devices where id = x.target;
  update private.chats set problem = 'gone' where id = x.target and problem is null returning * into c;
  if c.id is not null then perform private.tell_one(c.workspace_id, c.account_id, 'team', 'chatStopped:' || initcap(c.channel)); end if;
  delete from private.alerts where target = x.target and sent_at is null;
end $$;

-- The daily digest and the weekly summary.
create function private.some(lines text[], n bigint) returns text language sql immutable set search_path = ''
as $$ select array_to_string(lines, ' · ') || case when n > cardinality(lines) then format(' · and %s more', n - cardinality(lines)) else '' end $$;

create function private.digest_body(person uuid, since timestamptz, moment timestamptz) returns text[] language plpgsql stable security definer set search_path = ''
as $$
declare
  r record; said text[] := '{}'; part text[]; list text[]; n bigint; today date := (moment at time zone private.person_zone(person))::date;
  many boolean := (select count(*) > 1 from public.memberships m where m.account_id = person and m.state = 'active');
begin
  for r in select w.id, w.name, m.role from public.memberships m join public.workspaces w on w.id = m.workspace_id
    where m.account_id = person and m.state = 'active' and w.deletion_requested_at is null order by w.name loop
    part := '{}';
    if r.role <> 'viewer' then
      select array_agg(title order by created_at) filter (where i <= 10), count(*) into list, n from (select coalesce(nullif(a.title, ''), 'Something') title, a.created_at, row_number() over (order by a.created_at) i
        from public.approvals a left join public.leads l on l.id = a.lead_id where a.workspace_id = r.id and a.state = 'waiting' and a.deleted_at is null and a.ends_at > moment and coalesce(l.assigned_to, person) = person) q;
      if n > 0 then part := part || ('Waiting for your yes (' || n || '): ' || private.some(list, n)); end if;
      select array_agg(title order by due_on) filter (where i <= 10), count(*) into list, n from (select t.title, t.due_on, row_number() over (order by t.due_on, t.created_at) i
        from public.tasks t where t.workspace_id = r.id and t.done_at is null and t.cancelled is null and t.deleted_at is null and t.due_on <= today and coalesce(t.assigned_to, person) = person) q;
      if n > 0 then part := part || ('Follow-ups and tasks due (' || n || '): ' || private.some(list, n)); end if;
      select array_agg(line order by ends_on) filter (where i <= 10), count(*) into list, n from (select p.number || ' ' || p.to_name line, p.ends_on, row_number() over (order by p.ends_on) i
        from public.papers p where p.workspace_id = r.id and p.kind = 'invoice' and p.deleted_at is null and p.status in ('sent', 'viewed', 'partial') and p.ends_on between today and today + 3) q;
      if n > 0 then part := part || ('Payments due within 3 days (' || n || '): ' || private.some(list, n)); end if;
      select array_agg(line order by ends_on) filter (where i <= 10), count(*) into list, n from (select p.number || ' ' || p.to_name line, p.ends_on, row_number() over (order by p.ends_on) i
        from public.papers p where p.workspace_id = r.id and p.kind = 'invoice' and p.deleted_at is null and p.status = 'overdue') q;
      if n > 0 then part := part || ('Overdue invoices (' || n || '): ' || private.some(list, n)); end if;
    end if;
    select array_agg(line order by i) filter (where i <= 10), count(*) into list, n from (select case when l.band = 'hot' then 'Hot: ' else '' end || l.title line, row_number() over (order by l.band = 'hot' desc, l.created_at desc) i
      from public.leads l where l.workspace_id = r.id and l.arrived and l.deleted_at is null and l.stage <> 'dismissed' and l.created_at > since and coalesce(l.assigned_to, person) = person) q;
    if n > 0 then part := part || ('New leads (' || n || '): ' || private.some(list, n)); end if;
    if cardinality(part) > 0 then
      if r.role <> 'viewer' then
        if exists (select 1 from public.autopilot a where a.workspace_id = r.id and a.paused_at is not null) then part := 'Autopilot is paused.'::text || part; end if;
        select count(*) into n from public.activity a where a.workspace_id = r.id and a.created_at > since;
        if n > 0 then part := part || format('Done for you since the last digest: %s %s.', n, case n when 1 then 'thing' else 'things' end); end if;
      end if;
      said := said || case when many then array[r.name || ':'] else '{}' end || part;
    end if;
  end loop;
  return said;
end $$;

create function private.week_body(person uuid, first_day date, zone text) returns text[] language plpgsql stable security definer set search_path = ''
as $$
declare
  r record; said text[] := '{}'; a timestamptz := first_day::timestamp at time zone zone; b timestamptz := (first_day + 7)::timestamp at time zone zone;
  part text[]; n bigint; money text;
  many boolean := (select count(*) > 1 from public.memberships m where m.account_id = person and m.state = 'active');
begin
  for r in select w.id, w.name from public.memberships m join public.workspaces w on w.id = m.workspace_id where m.account_id = person and m.state = 'active' and w.deletion_requested_at is null order by w.name loop
    part := '{}';
    select count(*) into n from public.leads l where l.workspace_id = r.id and l.deleted_at is null and l.created_at >= a and l.created_at < b;
    if n > 0 then part := part || ('New leads: ' || n); end if;
    select count(*) into n from public.papers p where p.workspace_id = r.id and p.kind = 'proposal' and p.deleted_at is null and p.first_sent_at >= a and p.first_sent_at < b;
    if n > 0 then part := part || ('Proposals sent: ' || n); end if;
    select count(*) into n from public.papers p where p.workspace_id = r.id and p.kind = 'proposal' and p.deleted_at is null and p.status = 'accepted' and p.answered_at >= a and p.answered_at < b;
    if n > 0 then part := part || ('Proposals accepted: ' || n); end if;
    select string_agg(cur || ' ' || trim(to_char(s / power(10::numeric, private.decimals(cur)), case private.decimals(cur) when 0 then 'FM999,999,999,990' when 3 then 'FM999,999,999,990.000' else 'FM999,999,999,990.00' end)), ' · ' order by cur) into money
    from (select p.currency::text cur, sum(case y.kind when 'refund' then -y.minor else y.minor end) s from public.payments y join public.papers p on p.id = y.paper_id
      where y.workspace_id = r.id and y.kind <> 'writeOff' and y.deleted_at is null and y.paid_on >= first_day and y.paid_on < first_day + 7 group by 1) q where s <> 0;
    if money is not null then part := part || ('Money received: ' || money); end if;
    if cardinality(part) > 0 then said := said || case when many then array[r.name || ':'] else '{}' end || part; end if;
  end loop;
  return said;
end $$;

create function private.run_digests(moment timestamptz default now()) returns integer language plpgsql security definer set search_path = ''
as $$
declare
  a record; here timestamp; body text[]; last private.digests; ran integer := 0; monday date;
begin
  for a in select x.id, x.alerts, private.person_zone(x.id) zone from public.accounts x where x.deletion_requested_at is null
    and exists (select 1 from public.memberships m where m.account_id = x.id and m.state = 'active') loop
    here := moment at time zone a.zone;
    -- Two hours, so that a server that slept still sends it, and a changed time does not send an old one.
    if here::time < coalesce(a.alerts #>> '{digest,at}', '08:00')::time or here > here::date + coalesce(a.alerts #>> '{digest,at}', '08:00')::time + interval '2 hours' then continue; end if;
    insert into private.digests (account_id) values (a.id) on conflict do nothing;
    select * into last from private.digests d where d.account_id = a.id for update;
    if coalesce((last.daily_at at time zone a.zone)::date, '-infinity') < here::date then
      update private.digests set daily_at = moment where account_id = a.id;
      if coalesce((a.alerts #>> '{digest,on}')::boolean, true) and not (coalesce((a.alerts #>> '{digest,weekdays}')::boolean, false) and extract(isodow from here) > 5) then
        body := private.digest_body(a.id, greatest(coalesce(last.daily_at, moment - interval '1 day'), moment - interval '7 days'), moment);
        if cardinality(body) > 0 then
          perform private.optional_letter(a.id, 'digest', 'Your Tapish day, ' || to_char(here, 'FMDD FMMonth YYYY'), body, 'Open Today', '/today');
          ran := ran + 1;
        end if;
      end if;
    end if;
    monday := date_trunc('week', here)::date;
    if extract(isodow from here) = 1 and coalesce(last.weekly_on, '-infinity') < monday then
      update private.digests set weekly_on = monday where account_id = a.id;
      if coalesce((a.alerts ->> 'weekly')::boolean, true) then
        body := private.week_body(a.id, monday - 7, a.zone);
        if cardinality(body) > 0 then
          perform private.optional_letter(a.id, 'weekly', 'Your weekly summary is ready', array['Last week in Tapish:'] || body, 'Open the summary', '/analytics/week');
          ran := ran + 1;
        end if;
      end if;
    end if;
  end loop;
  return ran;
end $$;

-- The page behind "Change which emails you get". It shows no data of a workspace.
create function public.mail_choice(link text, change jsonb default null) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  c private.mail_choices; a public.accounts; address text; k text; next jsonb; every text[] := array['hot', 'lead', 'assigned', 'replied', 'booked', 'approval', 'document', 'opened', 'paid', 'words', 'bounced', 'automation', 'team', 'connection'];
begin
  select * into c from private.mail_choices where key = link;
  if c.key is null then return '{"state": "unknown"}'; end if;
  if c.created_at < now() - interval '60 days' then return '{"state": "expired"}'; end if;
  select * into a from public.accounts where id = c.account_id for update;
  next := a.alerts || jsonb_build_object('email', coalesce(a.alerts -> 'email', '{}'), 'digest', coalesce(a.alerts -> 'digest', '{}'));
  if change is not null then
    if jsonb_typeof(change -> 'kind') = 'boolean' then
      if c.kind = 'digest' then next := jsonb_set(next, '{digest,on}', change -> 'kind');
      elsif c.kind = 'weekly' then next := jsonb_set(next, '{weekly}', change -> 'kind');
      elsif c.kind = any (every) then next := jsonb_set(next, array['email', c.kind], change -> 'kind'); end if;
    end if;
    if jsonb_typeof(change -> 'digest') = 'boolean' then next := jsonb_set(next, '{digest,on}', change -> 'digest'); end if;
    if jsonb_typeof(change -> 'all') = 'boolean' then
      if (change ->> 'all')::boolean then next := next - 'email' - 'weekly' || jsonb_build_object('digest', (next -> 'digest') - 'on');
      else
        foreach k in array every loop next := jsonb_set(next, array['email', k], 'false'); end loop;
        next := jsonb_set(next, '{digest,on}', 'false') || '{"weekly": false}';
      end if;
    end if;
    if next <> a.alerts then update public.accounts set alerts = next where id = a.id; end if;
  end if;
  address := private.email_of(c.account_id);
  return jsonb_build_object('state', 'ok', 'kind', c.kind, 'address', left(address, 1) || '•••@' || split_part(address, '@', 2),
    'on', case c.kind when 'digest' then coalesce((next #>> '{digest,on}')::boolean, true) when 'weekly' then coalesce((next ->> 'weekly')::boolean, true) else private.wants_alert(next, c.kind, 'email') end,
    'always', not c.kind = any (every || array['digest', 'weekly']),
    'digest', coalesce((next #>> '{digest,on}')::boolean, true),
    'all', coalesce((next #>> '{digest,on}')::boolean, true) or coalesce((next ->> 'weekly')::boolean, true) or exists (select 1 from unnest(every) x where private.wants_alert(next, x, 'email')));
end $$;

-- What a person set up. Addresses and keys are never given out.
create function public.my_alerts(workspace uuid) returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'devices', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'details', d.details, 'created_at', d.created_at) order by d.created_at desc) from private.push_devices d where d.account_id = auth.uid()), '[]'),
    'chats', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'channel', c.channel, 'name', c.name, 'details', c.details, 'problem', c.problem) order by c.channel) from private.chats c where c.account_id = auth.uid() and c.workspace_id = workspace), '[]'))
$$;

create function public.change_alerts(action text, item uuid default null, data jsonb default '{}') returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid(); room uuid := (data ->> 'workspace')::uuid; made uuid; code text; host text := substring(data ->> 'address' from '^https://([^/:?#@]+)/');
begin
  if me is null then return '{"refused": "role"}'; end if;
  if action = 'device' then
    -- Only the push services of browsers: our server sends a request to this address.
    if data ->> 'kind' = 'web' and not coalesce(host = 'fcm.googleapis.com' or host = 'updates.push.services.mozilla.com' or host = 'web.push.apple.com' or host ~ '^[a-z0-9-]+\.push\.apple\.com$' or host ~ '^[a-z0-9-]+\.notify\.windows\.com$', false) then
      return '{"refused": "address"}';
    end if;
    if (data ->> 'kind') is null or data ->> 'kind' not in ('web', 'phone') or coalesce(data ->> 'address', '') = '' then return '{"refused": "address"}'; end if;
    insert into private.push_devices (account_id, kind, address, p256dh, auth, name)
    values (me, data ->> 'kind', data ->> 'address', data ->> 'p256dh', data ->> 'auth', left(coalesce(data ->> 'name', ''), 80))
    on conflict (address) do update set account_id = excluded.account_id, p256dh = excluded.p256dh, auth = excluded.auth, name = excluded.name,
      details = private.push_devices.details and private.push_devices.account_id = excluded.account_id returning id into made;
    delete from private.push_devices where id in (select id from private.push_devices where account_id = me order by created_at desc offset 10);
    return jsonb_build_object('id', made);
  elsif action = 'forget' then
    delete from private.push_devices where account_id = me and (id = item or address = data ->> 'address');
    delete from private.alerts where target = item and account_id = me and sent_at is null;
    return '{}';
  elsif action = 'details' then
    update private.push_devices set details = (data ->> 'on')::boolean where id = item and account_id = me;
    update private.chats set details = (data ->> 'on')::boolean where id = item and account_id = me;
    return '{}';
  elsif action = 'disconnect' then
    delete from private.chats where id = item and account_id = me;
    delete from private.alerts where target = item and account_id = me and sent_at is null;
    return '{}';
  elsif action = 'code' then
    if private.my_role(room) is null or data ->> 'channel' not in ('slack', 'telegram') then return '{"refused": "role"}'; end if;
    code := replace(gen_random_uuid()::text || left(gen_random_uuid()::text, 8), '-', '');
    delete from private.chat_codes where account_id = me or ends_at < now();
    insert into private.chat_codes (hash, workspace_id, account_id, channel) values (encode(sha256(convert_to(code, 'utf8')), 'hex'), room, me, data ->> 'channel');
    return jsonb_build_object('code', code);
  elsif action = 'test' then
    perform private.send_alerts(n) from (select (jsonb_populate_record(null::public.notices, jsonb_build_object('id', null, 'workspace_id', room, 'account_id', me, 'kind', 'test', 'words', ''))).*) n
      where private.my_role(room) is not null and not exists (select 1 from private.alerts x where x.account_id = me and x.kind = 'test' and x.created_at > now() - interval '20 seconds');
    return '{}';
  end if;
  return '{"refused": "action"}';
end $$;

-- Called with the person's own sign-in: a code made by somebody else connects nothing.
create function public.take_chat_code(code text) returns boolean language plpgsql security definer set search_path = ''
as $$
begin
  return exists (select 1 from private.chat_codes c where c.hash = encode(sha256(convert_to(code, 'utf8')), 'hex') and c.account_id = auth.uid() and c.channel = 'slack' and c.ends_at > now());
end $$;

create function public.connect_chat(code text, the_channel text, the_address text, the_name text) returns text language plpgsql security definer set search_path = ''
as $$
declare c private.chat_codes;
begin
  delete from private.chat_codes where hash = encode(sha256(convert_to(code, 'utf8')), 'hex') and channel = the_channel returning * into c;
  if c.hash is null then return 'unknown'; end if;
  if c.ends_at < now() then return 'expired'; end if;
  if not exists (select 1 from public.memberships m where m.workspace_id = c.workspace_id and m.account_id = c.account_id and m.state = 'active') then return 'unknown'; end if;
  insert into private.chats (workspace_id, account_id, channel, address, name) values (c.workspace_id, c.account_id, the_channel, the_address, left(the_name, 120))
  on conflict (workspace_id, account_id, channel) do update set address = excluded.address, name = excluded.name, problem = null, details = false;
  return 'ok';
end $$;

-- Somebody who is removed gets no more alerts of the workspace.
create function private.chats_end() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.state <> 'active' then
    delete from private.chats where workspace_id = new.workspace_id and account_id = new.account_id;
    delete from private.alerts where workspace_id = new.workspace_id and account_id = new.account_id and sent_at is null;
  end if;
  return null;
end $$;
create trigger chats_end after update of state on public.memberships for each row execute function private.chats_end();

create function private.wake_alerts() returns void language plpgsql security definer set search_path = ''
as $$
declare url text := (select value from private.server_settings where key = 'alerts_worker_url');
begin
  perform private.gather_alerts();
  if url is null then
    -- No service is set up: what cannot be sent does not pile up. The list in the app has it.
    delete from private.alerts where sent_at is null and channel <> 'email' and created_at < now() - interval '1 day';
    return;
  end if;
  if not exists (select 1 from private.alerts where sent_at is null and channel <> 'email' and send_at <= now() and tries < 3) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret', (select value from private.server_settings where key = 'mail_worker_secret')), '{}'::jsonb;
end $$;

create function private.tidy_alerts() returns void language sql security definer set search_path = ''
as $$
  delete from private.alerts where created_at < now() - interval '3 days';
  delete from private.mail_choices where created_at < now() - interval '90 days';
  delete from private.chat_codes where ends_at < now();
  update public.notices set deleted_at = now() where created_at < now() - interval '90 days' and deleted_at is null;
$$;

do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('alerts', '10 seconds', 'select private.wake_alerts()');
    perform cron.schedule('digests', '*/5 * * * *', 'select private.run_digests()');
    perform cron.schedule('alerts-tidy', '51 * * * *', 'select private.tidy_alerts()');
  end if;
end $$;

revoke execute on all functions in schema private from public, anon;
grant execute on function private.good_alerts(jsonb) to authenticated;
revoke execute on function private.optional_letter(uuid, text, text, text[], text, text), private.person_zone(uuid, uuid), private.put_alert(public.notices, public.accounts, text, uuid, timestamptz), private.send_alerts(public.notices, timestamptz),
  private.gather_alerts(timestamptz), private.digest_body(uuid, timestamptz, timestamptz), private.week_body(uuid, date, text), private.run_digests(timestamptz), private.wake_alerts(), private.tidy_alerts() from authenticated;
revoke execute on function public.alert_work(integer, timestamptz), public.alert_done(uuid, text, boolean), public.mail_choice(text, jsonb), public.connect_chat(text, text, text, text) from public, anon, authenticated;
grant execute on function public.alert_work(integer, timestamptz), public.alert_done(uuid, text, boolean), public.mail_choice(text, jsonb), public.connect_chat(text, text, text, text) to service_role;
revoke execute on function public.my_alerts(uuid), public.change_alerts(text, uuid, jsonb), public.take_chat_code(text) from public, anon;
grant execute on function public.my_alerts(uuid), public.change_alerts(text, uuid, jsonb), public.take_chat_code(text) to authenticated;
