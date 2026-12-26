-- The paid plan (docs/prd/01_start_account_settings.md, sections 3.8 and 4.6). The entitlement says
-- which plan a workspace has. Only signed messages of a payment service, staff and the clock write it.

alter table public.entitlements
  add column period text check (period in ('month', 'year')),
  add column state text not null default 'none' check (state in ('none', 'active', 'cancelled', 'problem')),
  add column channel text check (channel in ('web', 'app_store', 'play_store')),
  add column next_plan public.plan_name,
  add column next_period text check (next_period in ('month', 'year')),
  add column granted_plan public.plan_name,
  add column granted_until timestamptz,
  -- The plan whose effects are in place, and since when.
  add column in_force public.plan_name not null default 'pro',
  add column in_force_since timestamptz not null default now(),
  -- How many of the three notices about the trial have gone.
  add column trial_told smallint not null default 0,
  -- The end of the plan set Autopilot back to Assisted.
  add column level_lowered boolean not null default false;

-- The highest of what was paid, what staff gave and the trial. The message about a renewal can come
-- some hours after the period has ended, so a plan that renews has one more day.
create or replace function public.current_plan(workspace uuid) returns public.plan_name
language sql stable set search_path = ''
as $$
  select greatest(
    case when e.paid_plan <> 'free' and (e.access_until is null or e.access_until > now() - case when e.state = 'active' then interval '1 day' else interval '0' end) then e.paid_plan end,
    case when e.granted_until > now() then e.granted_plan end,
    case when e.trial_ends_at > now() then 'pro'::public.plan_name end,
    'free'::public.plan_name)
  from public.entitlements e where e.workspace_id = workspace
$$;

-- What the payment service needs to know, and what only managers may see.
create table private.subscriptions (
  workspace_id uuid primary key references public.workspaces on delete cascade,
  provider text not null,
  subscription text not null,
  customer text,
  payer uuid references public.accounts on delete set null,
  payer_email text,
  price_minor bigint,
  currency text,
  -- Of the newest message. An older one that arrives late changes nothing.
  told_at timestamptz not null,
  problem_at timestamptz,
  problems_told smallint not null default 0,
  renewal_told timestamptz,
  unique (provider, subscription)
);
create table private.billing_events (id text primary key, at timestamptz not null default now());
-- One store account or one start of a purchase belongs to one workspace.
create table private.purchases (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid references public.accounts on delete set null,
  plan public.plan_name not null,
  period text not null,
  provider text not null,
  outside_id text,
  created_at timestamptz not null default now(),
  finished_at timestamptz
);
create index purchases_workspace on private.purchases (workspace_id, created_at);
create table private.leaving_reasons (
  id bigint generated always as identity primary key,
  plan public.plan_name not null,
  reason text,
  words text,
  at timestamptz not null default now()
);

create table public.plan_payments (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  outside_id text not null unique,
  at timestamptz not null,
  plan public.plan_name,
  period text,
  amount_minor bigint not null,
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  state text not null check (state in ('paid', 'refunded', 'failed'))
);
create index plan_payments_workspace on public.plan_payments (workspace_id, at desc);

-- Emails of Tapish itself about the account: the plan, the team. They never go to a client.
create table private.letters (
  id uuid primary key default gen_random_uuid(),
  to_address text not null,
  subject text not null,
  body text[] not null,
  button text,
  path text,
  footer jsonb,
  tries smallint not null default 0,
  send_at timestamptz not null default now(),
  sent_at timestamptz,
  simulated boolean not null default false,
  created_at timestamptz not null default now()
);
create index letters_waiting on private.letters (send_at) where sent_at is null;

do $$
declare t text;
begin
  foreach t in array array['subscriptions', 'billing_events', 'purchases', 'leaving_reasons', 'letters'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;
alter table public.plan_payments enable row level security;
revoke all on public.plan_payments from anon, authenticated;
create policy read on public.plan_payments for select to authenticated using (private.can_manage(workspace_id));
grant select on public.plan_payments to authenticated;
grant all on public.plan_payments to service_role;

alter table public.notices drop constraint notices_kind_check;
alter table public.notices add constraint notices_kind_check
  check (kind in ('words', 'replied', 'approval', 'bounced', 'automation', 'booked', 'document', 'paid', 'plan', 'team'));

-- Telling ------------------------------------------------------------------------

create function private.tell_managers(workspace uuid, kind text, words text) returns void
language sql security definer set search_path = ''
as $$
  insert into public.notices (workspace_id, account_id, kind, words)
  select workspace, m.account_id, kind, left(words, 300) from public.memberships m
  where m.workspace_id = workspace and m.state = 'active' and m.role in ('owner', 'admin')
$$;

create function private.owner_of(workspace uuid) returns uuid
language sql stable security definer set search_path = ''
as $$ select m.account_id from public.memberships m where m.workspace_id = workspace and m.role = 'owner' and m.state <> 'removed' $$;

create function private.write_letter(addresses text[], subject text, body text[], button text default null, path text default null) returns void
language sql security definer set search_path = ''
as $$
  insert into private.letters (to_address, subject, body, button, path)
  select distinct lower(a), subject, body, button, path from unnest(addresses) a where a is not null
$$;

create function private.date_words(moment timestamptz, workspace uuid) returns text
language sql stable security definer set search_path = ''
as $$ select to_char(moment at time zone (select w.time_zone from public.workspaces w where w.id = workspace), 'FMDD FMMonth YYYY') $$;

create function private.price_words(minor bigint, currency text) returns text
language sql immutable set search_path = ''
as $$ select currency || ' ' || to_char(minor / 100.0, 'FM999999990.00') $$;

-- What a plan switches ------------------------------------------------------------

create function private.settle_plan(workspace uuid, moment timestamptz default now()) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  e public.entitlements;
  plan public.plan_name;
begin
  select * into e from public.entitlements where workspace_id = workspace for update;
  plan := coalesce(public.current_plan(workspace), 'free');
  if e.workspace_id is null or plan = e.in_force then return; end if;
  update public.entitlements set in_force = plan, in_force_since = moment, updated_at = moment where workspace_id = workspace;
  if plan <> 'team' then
    update public.memberships set state = 'paused' where workspace_id = workspace and role <> 'owner' and state = 'active';
  else
    update public.memberships set state = 'active' where workspace_id = workspace and state = 'paused';
  end if;
  if plan = 'free' then
    update public.autopilot set level = 'assisted' where workspace_id = workspace and level = 'autopilot';
    if found then update public.entitlements set level_lowered = true where workspace_id = workspace; end if;
    perform private.tell_managers(workspace, 'plan', 'ended:' || e.in_force);
  end if;
end $$;

-- Autopilot itself is part of the plan, so the choice is refused without it.
create function private.guard_level() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.level is distinct from old.level then
    if new.level = 'autopilot' and coalesce(public.current_plan(new.workspace_id), 'free') = 'free' then
      raise exception 'plan' using errcode = 'check_violation';
    end if;
    if auth.uid() is not null then
      update public.entitlements set level_lowered = false where workspace_id = new.workspace_id and level_lowered;
    end if;
  end if;
  return new;
end $$;
create trigger guard_level before update on public.autopilot for each row execute function private.guard_level();

-- Messages of the payment services --------------------------------------------------

-- One message in our own form; supabase/functions/billing checks the signature and translates. The
-- answer "second" means that this workspace is paid for twice, so the new one must be given back.
create function public.apply_billing(event jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  space uuid := (event ->> 'workspace')::uuid;
  moment timestamptz := (event ->> 'at')::timestamptz;
  of_provider text := event ->> 'provider';
  of_subscription text := event ->> 'subscription';
  held private.subscriptions;
  e public.entitlements;
  now_state text := event ->> 'state';
  wanted public.plan_name := (event ->> 'plan')::public.plan_name;
  till timestamptz := (event ->> 'until')::timestamptz;
  mailbox text[];
  title text;
begin
  insert into private.billing_events (id) values (of_provider || ':' || (event ->> 'id')) on conflict do nothing;
  if not found then return '{"ok":true,"again":true}'; end if;
  if space is null then
    select s.workspace_id into space from private.subscriptions s where s.provider = of_provider and s.subscription = of_subscription;
  end if;
  select * into e from public.entitlements where workspace_id = space for update;
  -- Of a workspace that was removed.
  if e.workspace_id is null then return '{"ok":true,"unknown":true}'; end if;

  if event ->> 'what' = 'payment' then
    insert into public.plan_payments (workspace_id, outside_id, at, plan, period, amount_minor, currency, state)
    values (space, event ->> 'payment', moment, wanted, event ->> 'period', (event ->> 'amount')::bigint, event ->> 'currency', event ->> 'result')
    on conflict (outside_id) do update set state = case when plan_payments.state = 'refunded' then 'refunded' else excluded.state end;
    return '{"ok":true}';
  end if;

  select * into held from private.subscriptions where workspace_id = space;
  if held.workspace_id is not null and held.subscription <> of_subscription then
    if now_state = 'none' then return '{"ok":true}'; end if;
    if e.paid_plan <> 'free' and coalesce(e.access_until > now(), true) then
      -- Told again until the money went back.
      delete from private.billing_events where id = of_provider || ':' || (event ->> 'id');
      return '{"second":true}';
    end if;
  end if;
  if held.subscription = of_subscription and held.told_at > moment then return '{"ok":true,"late":true}'; end if;
  if now_state = 'problem' then
    -- Seven days to put it right, counted from the first failure.
    till := coalesce(till, case when e.state = 'problem' then e.access_until end, moment + interval '7 days');
  end if;

  insert into private.subscriptions as s (workspace_id, provider, subscription, customer, payer, payer_email, price_minor, currency, told_at, problem_at)
  values (space, of_provider, of_subscription, event ->> 'customer', (event ->> 'payer')::uuid,
    (select u.email from auth.users u where u.id = (event ->> 'payer')::uuid), (event ->> 'price_minor')::bigint, event ->> 'currency', moment,
    case when now_state = 'problem' then moment end)
  on conflict (workspace_id) do update set provider = excluded.provider, subscription = excluded.subscription,
    customer = coalesce(excluded.customer, s.customer), payer = coalesce(excluded.payer, s.payer), payer_email = coalesce(excluded.payer_email, s.payer_email),
    price_minor = coalesce(excluded.price_minor, s.price_minor), currency = coalesce(excluded.currency, s.currency), told_at = excluded.told_at,
    problem_at = case when now_state = 'problem' then coalesce(s.problem_at, moment) end,
    problems_told = case when now_state = 'problem' then s.problems_told else 0 end,
    renewal_told = case when s.subscription = excluded.subscription then s.renewal_told end;

  update public.entitlements set
    paid_plan = case when now_state = 'none' then 'free' else wanted end,
    period = case when now_state = 'none' then null else event ->> 'period' end,
    state = now_state,
    channel = case when now_state = 'none' then null else event ->> 'channel' end,
    access_until = case when now_state = 'none' then null else till end,
    next_plan = case when now_state = 'active' then (event ->> 'next_plan')::public.plan_name end,
    next_period = case when now_state = 'active' then event ->> 'next_period' end,
    updated_at = now()
  where workspace_id = space;

  title := initcap(wanted::text);
  mailbox := array[(select u.email from auth.users u where u.id = private.owner_of(space)), (select s.payer_email from private.subscriptions s where s.workspace_id = space)];
  if now_state = 'active' and e.state = 'none' then
    update private.purchases set finished_at = now() where workspace_id = space and finished_at is null;
    perform private.tell_managers(space, 'plan', 'bought:' || wanted);
  elsif now_state = 'cancelled' and e.state <> 'cancelled' then
    perform private.write_letter(mailbox, format('Your Tapish %s plan is cancelled', title), array[
      format('You keep %s until %s. You will not be charged again.', title, private.date_words(till, space)),
      'Then the workspace moves to Free. Nothing is deleted.'], 'See your plan', '/settings/billing');
  end if;
  perform private.settle_plan(space);
  return '{"ok":true}';
end $$;

-- The clock: ends of plans, reminders --------------------------------------------------

create function private.run_billing(moment timestamptz default now()) returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  r record;
  done integer := 0;
  mailbox text[];
  title text;
  days integer;
begin
  for r in select e.workspace_id from public.entitlements e where e.paid_plan <> 'free'
    and e.access_until < moment - case when e.state = 'active' then interval '1 day' else interval '0' end for update skip locked loop
    update public.entitlements set paid_plan = 'free', period = null, state = 'none', channel = null, access_until = null, next_plan = null, next_period = null
    where workspace_id = r.workspace_id;
    done := done + 1;
  end loop;
  for r in select e.workspace_id from public.entitlements e where e.in_force <> coalesce(public.current_plan(e.workspace_id), 'free') loop
    perform private.settle_plan(r.workspace_id, moment);
    done := done + 1;
  end loop;

  -- The trial: 7 days before, 2 days before, at the end.
  for r in select e.* from public.entitlements e join public.workspaces w on w.id = e.workspace_id and w.deletion_requested_at is null
    where e.paid_plan = 'free' and e.trial_told < 3 and e.trial_ends_at < moment + interval '7 days' and coalesce(e.granted_until < moment, true)
    for update of e skip locked
  loop
    days := case when r.trial_ends_at <= moment then 3 when r.trial_ends_at <= moment + interval '2 days' then 2 else 1 end;
    if days <= r.trial_told then continue; end if;
    update public.entitlements set trial_told = days where workspace_id = r.workspace_id;
    done := done + 1;
    perform private.tell_managers(r.workspace_id, 'plan', case when days = 3 then 'trialOver:' else 'trialEnds:' end || to_char(r.trial_ends_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'));
    perform private.write_letter(array[(select u.email from auth.users u where u.id = private.owner_of(r.workspace_id))],
      case when days = 3 then 'Your Tapish trial has ended' else format('Your Tapish trial ends on %s', private.date_words(r.trial_ends_at, r.workspace_id)) end,
      array[case when days = 3 then 'Your workspace is on the Free plan now.' else format('After %s your workspace moves to the Free plan by itself.', private.date_words(r.trial_ends_at, r.workspace_id)) end,
        'There is no card on file and nothing will be charged. Nothing is deleted.']
      || case when exists (select 1 from public.autopilot a where a.workspace_id = r.workspace_id and a.level = 'autopilot') or r.level_lowered
        then array['Autopilot goes back to Assisted. Tapish will still prepare everything for you.'] else '{}' end,
      'See your plan', '/settings/billing');
  end loop;

  -- A yearly plan: 7 days before it renews.
  for r in select e.*, s.price_minor, s.currency, s.payer_email from public.entitlements e join private.subscriptions s using (workspace_id)
    where e.state = 'active' and e.period = 'year' and e.access_until between moment and moment + interval '7 days'
      and s.renewal_told is distinct from e.access_until for update of s skip locked
  loop
    update private.subscriptions set renewal_told = r.access_until where workspace_id = r.workspace_id;
    done := done + 1;
    title := initcap(r.paid_plan::text);
    mailbox := array[(select u.email from auth.users u where u.id = private.owner_of(r.workspace_id)), r.payer_email];
    perform private.tell_managers(r.workspace_id, 'plan', 'renews:' || to_char(r.access_until at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'));
    perform private.write_letter(mailbox, format('Your Tapish %s plan renews on %s', title, private.date_words(r.access_until, r.workspace_id)), array[
      format('Your Tapish %s plan renews on %s%s.', title, private.date_words(r.access_until, r.workspace_id), coalesce(' for ' || private.price_words(r.price_minor, r.currency), '')),
      case r.channel when 'app_store' then 'To stop it, cancel before that date in your App Store subscriptions.'
        when 'play_store' then 'To stop it, cancel before that date in your Google Play subscriptions.'
        else 'To stop it, cancel before that date in Settings, Plan and billing.' end], 'See your plan', '/settings/billing');
  end loop;

  -- A payment that failed: on the day, 3 days later and 6 days later.
  for r in select e.*, s.problem_at, s.problems_told, s.payer_email from public.entitlements e join private.subscriptions s using (workspace_id)
    where e.state = 'problem' and s.problems_told < 3 and s.problem_at + s.problems_told * interval '3 days' <= moment for update of s skip locked
  loop
    update private.subscriptions set problems_told = problems_told + 1 where workspace_id = r.workspace_id;
    done := done + 1;
    title := initcap(r.paid_plan::text);
    if r.problems_told = 0 then perform private.tell_managers(r.workspace_id, 'plan', 'problem:' || to_char(r.access_until at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')); end if;
    perform private.write_letter(array[(select u.email from auth.users u where u.id = private.owner_of(r.workspace_id)), r.payer_email],
      'We could not take the payment for Tapish', array[
      format('The payment to renew your %s plan did not go through.', title),
      format('Update your payment method by %s to keep %s. Nothing is deleted if you do not.', private.date_words(r.access_until, r.workspace_id), title)],
      'See your plan', '/settings/billing');
  end loop;
  return done;
end $$;
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('billing', '* * * * *', 'select private.run_billing()');
  end if;
end $$;

-- What the app asks ----------------------------------------------------------------------

create function public.billing_state(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  e public.entitlements;
  s private.subscriptions;
  zone text := (select w.time_zone from public.workspaces w where w.id = workspace);
  manages boolean := private.can_manage(workspace);
  now_on public.plan_name := public.current_plan(workspace);
begin
  if not private.can_read(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  select * into e from public.entitlements where workspace_id = workspace;
  select * into s from private.subscriptions where workspace_id = workspace;
  return jsonb_build_object(
    'plan', now_on, 'paid', e.paid_plan, 'period', e.period, 'state', e.state, 'channel', e.channel, 'until', e.access_until,
    'next_plan', e.next_plan, 'next_period', e.next_period, 'trial_ends_at', e.trial_ends_at,
    'granted', case when e.granted_until > now() then e.granted_plan end, 'granted_until', e.granted_until,
    'manages', manages,
    'price_minor', case when manages then s.price_minor end, 'currency', case when manages then s.currency end,
    'owner_email', case when manages then (select u.email from auth.users u where u.id = private.owner_of(workspace)) end,
    'limits', (select jsonb_object_agg(l.kind, l.most) from public.plan_limits l where l.plan = now_on)
      || jsonb_build_object('people', case when now_on = 'team' then 5 else 1 end)
      || case when now_on = 'free' then jsonb_build_object('papers', private.mail_limit('free_papers'), 'sequences', 1) else '{}' end,
    'used', (select coalesce(jsonb_object_agg(u.kind, u.used), '{}') from public.ai_use u where u.workspace_id = workspace and u.month = private.this_month())
      || jsonb_build_object(
        'papers', (select count(*) from public.papers p where p.workspace_id = workspace and p.first_sent_at >= date_trunc('month', now() at time zone zone) at time zone zone),
        'sequences', (select count(distinct n.sequence_id) from public.enrolments n where n.workspace_id = workspace and n.state in ('running', 'review')),
        'people', (select count(*) from public.memberships m where m.workspace_id = workspace and m.state <> 'removed')),
    'paused', jsonb_strip_nulls(jsonb_build_object(
      'level', case when e.level_lowered then 1 end,
      'automations', case when now_on = 'free' then nullif((select count(*) from public.automations a where a.workspace_id = workspace and a.built_in is null and a.is_on and a.deleted_at is null), 0) end,
      'schedules', case when now_on = 'free' then nullif((select count(*) from public.schedules c where c.workspace_id = workspace and c.is_on and c.deleted_at is null), 0) end,
      'people', nullif((select count(*) from public.memberships m where m.workspace_id = workspace and m.state = 'paused'), 0))),
    'uses', jsonb_build_object(
      'level', (select a.level from public.autopilot a where a.workspace_id = workspace),
      'automations', (select count(*) from public.automations a where a.workspace_id = workspace and a.built_in is null and a.is_on and a.deleted_at is null),
      'schedules', (select count(*) from public.schedules c where c.workspace_id = workspace and c.is_on and c.deleted_at is null),
      'people', (select count(*) - 1 from public.memberships m where m.workspace_id = workspace and m.state <> 'removed')));
end $$;

-- For the billing function, which has checked who asks by calling this as that person.
create function public.billing_person(workspace uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.can_manage(workspace) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return (select jsonb_build_object('account', u.id, 'email', u.email, 'workspace', workspace,
    'name', (select w.name from public.workspaces w where w.id = workspace)) from auth.users u where u.id = auth.uid());
end $$;

create function public.billing_refs(workspace uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('provider', s.provider, 'subscription', s.subscription, 'customer', s.customer, 'payer', s.payer,
    'plan', e.paid_plan, 'period', e.period, 'state', e.state, 'channel', e.channel, 'until', e.access_until, 'price_minor', s.price_minor, 'currency', s.currency,
    'live', e.paid_plan <> 'free' and coalesce(e.access_until > now(), true))
  from public.entitlements e left join private.subscriptions s using (workspace_id) where e.workspace_id = workspace
$$;

create function public.note_purchase(workspace uuid, account uuid, plan text, period text, provider text) returns uuid
language sql security definer set search_path = ''
as $$
  insert into private.purchases (workspace_id, account_id, plan, period, provider)
  values (workspace, account, plan::public.plan_name, period, provider) returning id
$$;

create function public.purchase_of(purchase uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('workspace', p.workspace_id, 'payer', p.account_id, 'plan', p.plan, 'period', p.period, 'name', w.name,
    'fresh', p.finished_at is null and p.created_at > now() - interval '1 day')
  from private.purchases p join public.workspaces w on w.id = p.workspace_id where p.id = purchase
$$;

create function public.note_leaving(plan text, reason text, words text) returns void
language sql security definer set search_path = ''
as $$ insert into private.leaving_reasons (plan, reason, words) values (plan::public.plan_name, left(reason, 40), nullif(left(btrim(words), 500), '')) $$;

create function public.receipt_of(payment uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$ select jsonb_build_object('workspace', p.workspace_id, 'outside', p.outside_id) from public.plan_payments p where p.id = payment $$;

-- For the mail function.
create function public.letter_work(most integer) returns jsonb
language sql security definer set search_path = ''
as $$
  with due as (
    select id from private.letters where sent_at is null and send_at <= now() and tries < 8 order by send_at limit most for update skip locked
  ), taken as (
    update private.letters l set tries = tries + 1, send_at = now() + interval '1 hour' from due where l.id = due.id returning l.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'to', to_address, 'subject', subject, 'body', body, 'button', button, 'path', path, 'footer', footer)), '[]') from taken
$$;
create function public.letter_done(letter uuid, problem text, simulated boolean) returns void
language sql security definer set search_path = ''
as $$ update private.letters set sent_at = case when problem is null then now() end, simulated = letter_done.simulated where id = letter $$;

do $$
declare
  source text := pg_get_functiondef('private.wake_mail()'::regprocedure);
  changed text := replace(source, 'and not exists (select 1 from private.paper_codes c',
    'and not exists (select 1 from private.letters l where l.sent_at is null and l.send_at <= now() and l.tries < 8)
    and not exists (select 1 from private.paper_codes c');
begin
  if changed = source then raise exception 'wake_mail has changed'; end if;
  execute changed;
end $$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.tell_managers(uuid, text, text), private.owner_of(uuid), private.write_letter(text[], text, text[], text, text),
  private.settle_plan(uuid, timestamptz), private.run_billing(timestamptz), private.date_words(timestamptz, uuid), private.price_words(bigint, text)
  from authenticated;
revoke execute on function public.apply_billing(jsonb), public.billing_state(uuid), public.billing_person(uuid), public.billing_refs(uuid),
  public.note_purchase(uuid, uuid, text, text, text), public.purchase_of(uuid), public.note_leaving(text, text, text), public.receipt_of(uuid),
  public.letter_work(integer), public.letter_done(uuid, text, boolean) from public, anon, authenticated;
grant execute on function public.billing_state(uuid), public.billing_person(uuid) to authenticated, service_role;
grant execute on function public.apply_billing(jsonb), public.billing_refs(uuid), public.note_purchase(uuid, uuid, text, text, text), public.purchase_of(uuid),
  public.note_leaving(text, text, text), public.receipt_of(uuid), public.letter_work(integer), public.letter_done(uuid, text, boolean) to service_role;
