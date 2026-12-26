-- What a review of the whole database found (docs/SECURITY.md, "Review of January 2027").

create or replace function pg_temp.patch(fn regprocedure, was text, becomes text) returns void language plpgsql as $$
declare body text := pg_get_functiondef(fn);
begin
  if position(was in body) = 0 then raise exception 'patch does not fit %: %', fn, was; end if;
  execute replace(body, was, becomes);
end $$;

-- 1. Links in emails lead to our own site only ---------------------------------------------------
-- The setting "site_url" says where the app is. Without it only an app on the same machine can send,
-- so a client of the server cannot put another address into later emails of a workspace.
create function private.good_site(said text) returns text language sql stable security definer set search_path = ''
as $$
  select coalesce((select rtrim(value, '/') from private.server_settings where key = 'site_url'),
    case when rtrim(said, '/') ~ '^http://(localhost|127\.0\.0\.1)(:\d{1,5})?$' then rtrim(said, '/') end)
$$;
select pg_temp.patch('public.send_paper(uuid, jsonb)', $a$place text := rtrim(details ->> 'site', '/');$a$, $a$place text := private.good_site(details ->> 'site');$a$);
select pg_temp.patch('public.send_paper(uuid, jsonb)', $a$when place !~ '^https?://[a-z0-9.:-]+$' then 'site' end$a$, $a$when place is null then 'site' end$a$);
select pg_temp.patch('private.queue_paper_mail(public.papers, text, text, text, timestamptz)',
  $a$place text := (select s.site from public.paper_settings s where s.workspace_id = p.workspace_id);$a$,
  $a$place text := private.good_site((select s.site from public.paper_settings s where s.workspace_id = p.workspace_id));$a$);
update public.paper_settings set site = null where site is not null;

-- 2. Who is removed or no longer an admin leaves no way back ---------------------------------------
create function private.may_invite(person uuid, workspace uuid) returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.memberships m where m.workspace_id = may_invite.workspace and m.account_id = person and m.role in ('owner', 'admin') and m.state = 'active') $$;
select pg_temp.patch('private.admin_ends()', $a$    if n + m > 0 then$a$,
  $a$    update private.invitations i set state = 'cancelled' where i.workspace_id = new.workspace_id and i.invited_by = new.account_id and i.state = 'waiting';
    if n + m > 0 then$a$);
select pg_temp.patch('public.answer_invitation(uuid, boolean)', $a$  update private.invitations set state = case$a$,
  $a$  if join_it and i.invited_by is not null and not private.may_invite(i.invited_by, i.workspace_id) then raise exception 'cancelled' using errcode = 'check_violation'; end if;
  if join_it and exists (select 1 from public.accounts a where a.id = me and a.deletion_requested_at is not null) then
    raise exception 'account_ends' using errcode = 'check_violation';
  end if;
  update private.invitations set state = case$a$);

-- 3. Who wrote first ---------------------------------------------------------------------------------
-- The address with which a lead arrived. The one on the lead can be changed by a member.
create table private.lead_senders (
  lead_id uuid primary key references public.leads on delete cascade,
  email text not null
);
alter table private.lead_senders enable row level security;
revoke all on private.lead_senders from public, anon, authenticated;
insert into private.lead_senders
select l.id, lower(l.client_email) from public.leads l
where l.client_email is not null and (l.source in ('form', 'email') and l.enquiry or l.source = 'booking' and exists (
  select 1 from public.bookings b where b.lead_id = l.id and b.visitor_email = lower(l.client_email)));
create function private.wrote_first(lead uuid, mailbox text) returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from private.lead_senders s where s.lead_id = lead and s.email = mailbox) $$;
select pg_temp.patch('private.arrive(uuid, text, jsonb, jsonb)', $a$  insert into private.unread$a$,
  $a$  if mailbox is not null and way in ('form', 'email') and coalesce((opts ->> 'enquiry')::boolean, false) then insert into private.lead_senders values (made, mailbox); end if;
  insert into private.unread$a$);
select pg_temp.patch('private.confirm_booking(uuid, timestamptz)', $a$'booking', b.visitor_name, b.visitor_email, nullif(b.visitor_phone, ''));$a$,
  $a$'booking', b.visitor_name, b.visitor_email, nullif(b.visitor_phone, ''));
    insert into private.lead_senders values (lead, b.visitor_email);$a$);
select pg_temp.patch('private.look_at(uuid, uuid, uuid, text, date, timestamptz)',
  $a$coalesce(l.source in ('form', 'booking', 'email') and lower(l.client_email) = mailbox, false)$a$, $a$private.wrote_first(l.id, mailbox)$a$);
select pg_temp.patch('public.mail_work(integer, timestamptz)',
  $a$exists (select 1 from public.leads l where l.id = m.lead_id and l.source in ('form', 'booking', 'email') and lower(l.client_email) = m.other_email)$a$,
  $a$private.wrote_first(m.lead_id, m.other_email)$a$);

-- An answer on a page proves an address only when the page was sent there, or a code was.
create or replace function private.client_answered() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into private.addresses (workspace_id, email, wrote_at)
  select p.workspace_id, p.to_email, new.at from public.papers p where p.id = new.paper_id and p.to_email is not null
    and (exists (select 1 from public.messages m where m.paper_id = p.id and m.other_email = p.to_email and m.direction = 'out' and m.status in ('sent', 'delivered'))
      or exists (select 1 from private.paper_codes c where c.paper_id = p.id and c.proved_at is not null))
  on conflict (workspace_id, email) do update set wrote_at = coalesce(private.addresses.wrote_at, excluded.wrote_at);
  return null;
end $$;

-- 4. "I did not book this" taken back lifts only what it did -----------------------------------------
alter table private.booking_links add column stopped_by uuid references public.suppressions on delete set null;
select pg_temp.patch('public.booking_link(text, text, timestamptz, text)', $a$    perform private.suppress(b.workspace_id, b.visitor_email, 'askedToStop');$a$,
  $a$    with made as (insert into public.suppressions (id, workspace_id, email, reason) values (gen_random_uuid(), b.workspace_id, b.visitor_email, 'askedToStop')
      on conflict do nothing returning id)
    update private.booking_links set stopped_by = (select id from made) where booking_id = b.id;$a$);
select pg_temp.patch('public.booking_link(text, text, timestamptz, text)',
  $a$where s.workspace_id = b.workspace_id and s.email = b.visitor_email and s.reason = 'askedToStop' and s.deleted_at is null;$a$,
  $a$where s.id = k.stopped_by and s.deleted_at is null;$a$);

-- 5. An account that ends ----------------------------------------------------------------------------
select pg_temp.patch('public.create_workspace(uuid, text, text, text)', $a$  if exists (
    select 1 from public.memberships m$a$, $a$  if exists (select 1 from public.accounts a where a.id = me and a.deletion_requested_at is not null) then
    raise exception 'account_ends' using errcode = 'check_violation';
  end if;
  if exists (
    select 1 from public.memberships m$a$);
create or replace function private.remove_deleted() returns integer language plpgsql security definer set search_path = ''
as $$
declare removed integer; gone uuid[]; addresses text[];
begin
  select array_agg(a.id), array_agg(lower(u.email)) into gone, addresses
  from public.accounts a join auth.users u on u.id = a.id where a.deletion_requested_at < now() - interval '30 days';
  delete from public.workspaces w where w.deletion_requested_at < now() - interval '30 days'
    -- Nobody is left who could open it.
    or w.id in (select m.workspace_id from public.memberships m where m.role = 'owner' and m.state <> 'removed' and m.account_id = any (gone))
      and not exists (select 1 from public.memberships m where m.workspace_id = w.id and m.state <> 'removed' and m.account_id <> all (gone));
  delete from private.letters l where l.to_address = any (addresses);
  delete from auth.users u where u.id = any (gone);
  get diagnostics removed = row_count;
  return removed;
end $$;
-- Emails of the app are kept as long as the staff may need them for a question.
create function private.tidy_letters() returns void language sql security definer set search_path = ''
as $$ delete from private.letters where coalesce(sent_at, created_at) < now() - interval '30 days' $$;
do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then perform cron.schedule('letters-tidy', '37 4 * * *', 'select private.tidy_letters()'); end if;
end $$;

-- 6. What a member may see and point at --------------------------------------------------------------
-- The history of a template that is not shared belongs to its author.
drop policy read on public.change_history;
create policy read on public.change_history for select to authenticated using (private.can_read(workspace_id)
  and (record_table <> 'templates' or exists (select 1 from public.templates t where t.id = record_id)));

select pg_temp.patch('private.look_at(uuid, uuid, uuid, text, date, timestamptz)', $a$left join public.leads l on l.id = lead$a$, $a$left join public.leads l on l.id = lead and l.workspace_id = w.id$a$);
select pg_temp.patch('private.look_at(uuid, uuid, uuid, text, date, timestamptz)', $a$left join public.clients c on c.id = client$a$, $a$left join public.clients c on c.id = client and c.workspace_id = w.id$a$);
select pg_temp.patch('private.look_at(uuid, uuid, uuid, text, date, timestamptz)', $a$private.is_marketplace(lead, client)$a$, $a$private.is_marketplace(l.id, c.id)$a$);
select pg_temp.patch('private.values_for(uuid, uuid, uuid, text, uuid)', $a$from public.leads l where l.id = lead)$a$, $a$from public.leads l where l.id = lead and l.workspace_id = workspace)$a$);
select pg_temp.patch('private.values_for(uuid, uuid, uuid, text, uuid)', $a$from public.clients c where c.id = client)$a$, $a$from public.clients c where c.id = client and c.workspace_id = workspace)$a$);
select pg_temp.patch('private.zone_of(uuid, uuid)', $a$where c.id = client)$a$, $a$where c.id = client and c.workspace_id = w.id)$a$);
select pg_temp.patch('private.plan_sequence(uuid, uuid, uuid, uuid, text, text, uuid, jsonb, timestamptz)',
  $a$where (e.lead_id = lead or e.client_id = client)$a$, $a$where e.workspace_id = workspace and (e.lead_id = lead or e.client_id = client)$a$);

-- A record points only at records of its own workspace.
update public.projects x set paper_id = null where paper_id is not null and not exists (select 1 from public.papers p where p.id = x.paper_id and p.workspace_id = x.workspace_id);
update public.papers x set from_id = null where from_id is not null and not exists (select 1 from public.papers p where p.id = x.from_id and p.workspace_id = x.workspace_id);
alter table public.projects drop constraint projects_paper_id_fkey,
  add constraint projects_paper_id_fkey foreign key (workspace_id, paper_id) references public.papers (workspace_id, id) on delete set null (paper_id);
alter table public.papers drop constraint papers_from_id_fkey, drop constraint papers_schedule_id_fkey,
  add constraint papers_from_id_fkey foreign key (workspace_id, from_id) references public.papers (workspace_id, id) on delete set null (from_id),
  add constraint papers_schedule_id_fkey foreign key (workspace_id, schedule_id) references public.schedules (workspace_id, id) on delete set null (schedule_id);

-- Whatever a member changes on an invoice that sends itself, an admin has to say yes to again.
select pg_temp.patch('private.guard_schedule()', $a$if (new.content, new.to_email, new.days, new.currency) is distinct from (old.content, old.to_email, old.days, old.currency) then$a$,
  $a$if (new.content, new.to_email, new.to_name, new.client_id, new.days, new.currency, new.every, new.first_on, new.next_on, new.ends_on, new.is_on)
      is distinct from (old.content, old.to_email, old.to_name, old.client_id, old.days, old.currency, old.every, old.first_on, old.next_on, old.ends_on, old.is_on) then$a$);

-- 7. Sending ---------------------------------------------------------------------------------------
-- A name that is taken on after an email was queued is looked at again.
select pg_temp.patch('public.mail_work(integer, timestamptz)', $a$      or w.deletion_requested_at is not null$a$,
  $a$      or w.deletion_requested_at is not null
      or private.is_reserved(private.sender_name(m.workspace_id, m.sender_id))$a$);

-- One sequence at a time on the Free plan. What runs when a plan ends runs to its end.
select pg_temp.patch('private.plan_sequence(uuid, uuid, uuid, uuid, text, text, uuid, jsonb, timestamptz)', $a$  if not private.is_email(address) then$a$,
  $a$  if coalesce(public.current_plan(workspace), 'free') = 'free' and exists (select 1 from public.enrolments e
    where e.workspace_id = workspace and e.state in ('running', 'review') and e.sequence_id is distinct from sequence) then return '{"refused":"plan"}'; end if;
  if not private.is_email(address) then$a$);

-- Two imports at the same moment cannot both take what is left of the day.
select pg_temp.patch('public.start_import(uuid, uuid, text, integer, text, text, text)', $a$  if (select coalesce(sum(i.total), 0)$a$,
  $a$  if total is null or total < 1 then raise exception 'total' using errcode = 'check_violation'; end if;
  perform pg_advisory_xact_lock(hashtextextended('import:' || workspace, 0));
  if (select coalesce(sum(i.total), 0)$a$);

-- 8. Replies whose sender nobody can vouch for -------------------------------------------------------
-- They are kept and shown with a note. They prove nothing about the address and no copy goes out.
alter table public.messages add column unproven boolean not null default false;
grant select (unproven) on public.messages to authenticated;
do $$
declare body text := pg_get_functiondef('public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, timestamptz)'::regprocedure);
begin
  drop function public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, timestamptz);
  body := replace(body, 'spam boolean, moment', 'spam boolean, proven boolean, moment');
  body := replace(body, 'new_address, sender_id)', 'new_address, sender_id, unproven)');
  body := replace(body, 'from_email <> talk.email, last.sender_id);', 'from_email <> talk.email, last.sender_id, not coalesce(proven, false));');
  body := replace(body, '  insert into private.addresses (workspace_id, email, wrote_at) values (talk.workspace_id, from_email, moment)',
    '  if coalesce(proven, false) then insert into private.addresses (workspace_id, email, wrote_at) values (talk.workspace_id, from_email, moment)');
  body := replace(body, 'coalesce(private.addresses.wrote_at, moment);', 'coalesce(private.addresses.wrote_at, moment); end if;');
  body := replace(body, '  return jsonb_build_object(''kept'', true, ''copy''', '  if not coalesce(proven, false) then return ''{"kept":true}''; end if;
  return jsonb_build_object(''kept'', true, ''copy''');
  if position('proven boolean' in body) = 0 or position('end if;
  perform private.stop_record' in body) = 0 or position('{"kept":true}''; end if;
  return jsonb_build_object' in body) = 0 or position('not coalesce(proven, false));' in body) = 0 then raise exception 'mail_receive has changed'; end if;
  execute body;
end $$;

-- 9. Names of strangers ------------------------------------------------------------------------------
-- A name stands in emails that leave with our address, so it is no place for a link.
create function private.is_link(words text) returns boolean language sql immutable set search_path = ''
as $$ select coalesce(words ~* '://|www\.|[[:alnum:]_-]\.[[:alpha:]]{2,}|@', false) and not coalesce(words ~* '^(dr|mr|ms|mrs|prof|st)\.[[:alpha:]]+( [[:alpha:]''-]+)*$', false) $$;
select pg_temp.patch('public.make_booking(text, text, timestamptz, text, jsonb)', $a$if coalesce(char_length(visitor), 0) not between 1 and 120 then$a$,
  $a$if coalesce(char_length(visitor), 0) not between 1 and 120 or private.is_link(visitor) then$a$);
select pg_temp.patch('public.form_entry(text, jsonb, text, text)', $a$when 'name' then name := a;$a$,
  $a$when 'name' then
      name := a;
      if private.is_link(a) then wrong := wrong || jsonb_build_object(q ->> 'id', 'name'); end if;$a$);

-- 10. Other calendars ----------------------------------------------------------------------------------
-- A try is counted when it begins, so a file that stops the reader is not read again and again. By hand
-- a calendar is read once a minute.
alter table private.outside_calendars add column taken_at timestamptz;
create or replace function public.outside_work(most integer default 20, one uuid default null, moment timestamptz default now()) returns jsonb
language sql security definer set search_path = ''
as $$
  with taken as (
    update private.outside_calendars o set taken_at = moment, tries = tries + 1,
      next_at = moment + case when o.tries < 5 then interval '10 minutes' else interval '6 hours' end
    where o.id in (select x.id from private.outside_calendars x
      where case when one is null then x.next_at <= moment else x.id = one and coalesce(x.taken_at, '-infinity') <= moment - interval '1 minute' end
        and not private.is_suspended(x.workspace_id) order by x.next_at limit most for update skip locked)
    returning o.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'address', address, 'mark', mark, 'zone', private.person_zone(account_id, workspace_id))), '[]') from taken
$$;
select pg_temp.patch('public.outside_done(uuid, jsonb, text, text, timestamptz)', $a$set tries = tries + 1, problem = trouble, next_at = moment + case when tries < 5 then$a$,
  $a$set problem = trouble, next_at = moment + case when tries < 6 then$a$);
select pg_temp.patch('public.outside_done(uuid, jsonb, text, text, timestamptz)', $a$if o.tries = 5 then$a$, $a$if o.tries = 6 then$a$);

-- 11. Answers of the AI that a person stops --------------------------------------------------------------
-- The provider is paid for them, so only the first ones of a month are given back.
create index ai_tasks_by_person on private.ai_tasks (account_id, ended_at);
select pg_temp.patch('private.end_task(uuid, text)', $a$    if t.counted is not null then$a$,
  $a$    if t.counted is not null and not (outcome in ('cancelled', 'stopped_early') and (select count(*) from private.ai_tasks x
      where x.account_id = t.account_id and x.outcome in ('cancelled', 'stopped_early') and x.ended_at >= private.this_month()) > 10) then$a$);

revoke execute on function private.good_site(text), private.may_invite(uuid, uuid), private.wrote_first(uuid, text), private.tidy_letters(), private.is_link(text),
  private.client_answered(), private.remove_deleted() from public, anon, authenticated;
revoke execute on function public.outside_work(integer, uuid, timestamptz), public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, boolean, timestamptz) from public, anon, authenticated;
grant execute on function public.outside_work(integer, uuid, timestamptz), public.mail_receive(text, text, text, text, text, text, text, boolean, boolean, boolean, timestamptz) to service_role;
