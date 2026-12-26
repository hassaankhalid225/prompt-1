-- Two-step verification, recovery codes, a slow way back for people who lost both, and the list of
-- places where a person is signed in. The codes of the authenticator app are checked by Supabase
-- Auth; what they protect is checked here.

create table private.two_step (
  account_id uuid primary key references public.accounts on delete cascade,
  on_since timestamptz,
  codes_saved boolean not null default false,
  -- Two-step verification goes off at this time, unless the person cancels.
  reset_at timestamptz,
  warned boolean not null default false,
  was_reset_at timestamptz,
  tries integer not null default 0,
  closed_until timestamptz
);
create table private.recovery_codes (
  account_id uuid not null references public.accounts on delete cascade,
  hash text not null,
  used_at timestamptz,
  primary key (account_id, hash)
);
alter table private.two_step enable row level security;
alter table private.recovery_codes enable row level security;
revoke all on private.two_step, private.recovery_codes from anon, authenticated;

create function private.has_two_step(person uuid) returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from auth.mfa_factors f where f.user_id = person and f.status = 'verified') $$;

-- A session that still owes its second step reaches nothing. Tokens of tests and of the server carry
-- no level.
create function private.second_step_done() returns boolean language sql stable security definer set search_path = ''
as $$ select coalesce(auth.jwt() ->> 'aal', 'aal2') = 'aal2' or not private.has_two_step(auth.uid()) $$;

create or replace function private.my_role(workspace uuid) returns public.member_role
language sql stable security definer set search_path = ''
as $$
  select m.role from public.memberships m
  join public.workspaces w on w.id = m.workspace_id
  where m.workspace_id = workspace and m.account_id = (select auth.uid()) and m.state = 'active'
    and w.deletion_requested_at is null and (select private.second_step_done())
$$;

-- Runs before every request to the API (pgrst.db_pre_request below). A session that was ended
-- elsewhere stops at once, not when its token runs out.
create function public.check_request() returns void language plpgsql stable security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  visit uuid := nullif(auth.jwt() ->> 'session_id', '')::uuid;
begin
  if me is null then return; end if;
  if visit is not null and not exists (select 1 from auth.sessions s where s.id = visit and s.user_id = me) then
    raise sqlstate 'PT401' using message = 'session_ended';
  end if;
  if coalesce(current_setting('request.path', true), '') not in ('/rpc/second_step', '/rpc/staff_me') and not private.second_step_done() then
    raise sqlstate 'PT401' using message = 'second_step';
  end if;
end $$;
do $$ begin
  if exists (select 1 from pg_roles where rolname = 'authenticator') then
    alter role authenticator set pgrst.db_pre_request = 'public.check_request';
    notify pgrst, 'reload config';
  end if;
end $$;

create function private.code_mark(person uuid, code text) returns text language sql immutable set search_path = ''
as $$ select encode(sha256(convert_to(person::text || ':' || regexp_replace(upper(code), '[^A-Z0-9]', '', 'g'), 'utf8')), 'hex') $$;

create function private.security_letter(person uuid, subject text, words text) returns void language sql security definer set search_path = ''
as $$ select private.write_letter(array[private.email_of(person)], subject, array[words, 'If this was not you, sign in, change your password and sign out everywhere.'], 'Open security settings', '/settings/security') $$;

create function private.utc_words(moment timestamptz) returns text language sql stable set search_path = ''
as $$ select to_char(moment at time zone 'UTC', 'FMDD FMMonth YYYY, HH24:MI') || ' UTC' $$;

create function private.end_two_step(person uuid) returns void language sql security definer set search_path = ''
as $$
  delete from auth.mfa_factors where user_id = person;
  delete from private.recovery_codes where account_id = person;
  update private.two_step set on_since = null, codes_saved = false, reset_at = null, warned = false, tries = 0, closed_until = null where account_id = person;
$$;

-- What a person can do who passed only the first step.
--   state: the address, half hidden, and a reset that runs
--   recover: uses up a recovery code. Supabase gives a full session only for a code of the app, so
--            two-step verification goes off and the person is asked to set it up again.
--   reset, keep: starts and cancels the slow way
create function public.second_step(action text, code text default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t private.two_step;
begin
  if me is null then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  insert into private.two_step (account_id) values (me) on conflict do nothing;
  select * into t from private.two_step where account_id = me for update;
  if action = 'recover' then
    if t.closed_until > now() then return '{"no": "wait"}'; end if;
    update private.recovery_codes set used_at = now() where account_id = me and hash = private.code_mark(me, coalesce(code, '')) and used_at is null;
    if not found then
      update private.two_step set tries = case when tries >= 4 then 0 else tries + 1 end,
        closed_until = case when tries >= 4 then now() + interval '15 minutes' end where account_id = me;
      return jsonb_build_object('no', case when t.tries >= 4 then 'wait' else 'wrong' end);
    end if;
    perform private.end_two_step(me);
    perform private.security_letter(me, 'A recovery code was used', 'Someone signed in to your Tapish account with a recovery code. Two-step verification is off now. Turn it on again in your security settings.');
    return '{"done": true}';
  elsif action = 'reset' then
    if t.reset_at is null and private.has_two_step(me) then
      update private.two_step set reset_at = now() + interval '72 hours', warned = false where account_id = me returning * into t;
      perform private.write_letter(array[private.email_of(me)], 'Two-step verification will be turned off',
        array['Someone who knows the first step of your sign-in asked to turn off two-step verification. It goes off on ' || private.utc_words(t.reset_at) || '.',
          'If this was not you, sign in with your authenticator app. That cancels it. Then change your password.'], 'Sign in', '/sign-in');
    end if;
  elsif action = 'keep' then
    update private.two_step set reset_at = null, warned = false where account_id = me returning * into t;
  elsif action <> 'state' then
    raise exception 'action' using errcode = 'check_violation';
  end if;
  return jsonb_build_object('email', private.hide(private.email_of(me)), 'reset_at', t.reset_at);
end $$;

create function private.sessions_of(person uuid) returns jsonb language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'agent', left(coalesce(s.user_agent, ''), 300), 'at', s.created_at,
    'seen', greatest(s.created_at, s.refreshed_at at time zone 'UTC'), 'here', s.id::text = coalesce(auth.jwt() ->> 'session_id', ''))
    order by (s.id::text = coalesce(auth.jwt() ->> 'session_id', '')) desc, greatest(s.created_at, s.refreshed_at at time zone 'UTC') desc), '[]')
  from auth.sessions s where s.user_id = person and (s.not_after is null or s.not_after > now())
$$;

create function public.security_state() returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  t private.two_step;
begin
  if me is null or not private.second_step_done() then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  -- Whoever is inside with both steps did not lose them.
  if auth.jwt() ->> 'aal' = 'aal2' then
    update private.two_step set tries = 0, closed_until = null where account_id = me and tries > 0;
  end if;
  select * into t from private.two_step where account_id = me;
  return jsonb_build_object('on', private.has_two_step(me), 'since', t.on_since, 'saved', coalesce(t.codes_saved, false),
    'left', (select count(*) from private.recovery_codes c where c.account_id = me and c.used_at is null),
    'reset_at', t.reset_at, 'was_reset_at', t.was_reset_at, 'sessions', private.sessions_of(me));
end $$;

-- on: after the first right code of a new app. codes: ten new recovery codes. saved: the person kept
-- them. off. in: after signing in with both steps. end: one session. others: all but this one.
create function public.change_security(action text, item uuid default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  here uuid := nullif(auth.jwt() ->> 'session_id', '')::uuid;
  code text;
  codes text[] := '{}';
  signs constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  raw bytea;
begin
  if me is null or not private.second_step_done() then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  if action = 'end' then
    delete from auth.sessions where id = item and user_id = me;
    return public.security_state();
  elsif action = 'others' then
    delete from auth.sessions where user_id = me and id is distinct from here;
    return public.security_state();
  elsif action = 'in' then
    if auth.jwt() ->> 'aal' = 'aal2' then
      update private.two_step set reset_at = null, warned = false where account_id = me and reset_at is not null;
      return jsonb_build_object('cancelled', found);
    end if;
    return '{"cancelled": false}';
  elsif action = 'saved' then
    update private.two_step set codes_saved = true where account_id = me;
    return public.security_state();
  end if;
  if not private.signed_in_lately() then raise exception 'sign_in_again' using errcode = 'insufficient_privilege'; end if;
  if action = 'off' then
    perform private.end_two_step(me);
    perform private.security_letter(me, 'Two-step verification is off', 'Two-step verification was turned off for your Tapish account.');
    return public.security_state();
  elsif action in ('on', 'codes') then
    if not private.has_two_step(me) then raise exception 'not_on' using errcode = 'check_violation'; end if;
    insert into private.two_step (account_id) values (me) on conflict do nothing;
    delete from private.recovery_codes where account_id = me;
    for i in 1..10 loop
      raw := uuid_send(gen_random_uuid()) || uuid_send(gen_random_uuid());
      -- The bytes 6 and 8 of a random uuid are not all random.
      select string_agg(substr(signs, get_byte(raw, n) % 32 + 1, 1), '' order by n) into code from unnest(array[0,1,2,3,4,5,16,17,18,19]) n;
      insert into private.recovery_codes (account_id, hash) values (me, private.code_mark(me, code));
      codes := codes || (left(code, 5) || '-' || right(code, 5));
    end loop;
    if action = 'on' then
      update private.two_step set on_since = now(), codes_saved = false, reset_at = null, was_reset_at = null where account_id = me;
      delete from auth.sessions where user_id = me and id is distinct from here;
    else
      update private.two_step set codes_saved = false where account_id = me;
      perform private.security_letter(me, 'New recovery codes', 'New recovery codes were made for your Tapish account. The old ones no longer work.');
    end if;
    return jsonb_build_object('codes', to_jsonb(codes));
  end if;
  raise exception 'action' using errcode = 'check_violation';
end $$;

-- Ends what waited 72 hours, and tells about it a day before.
create function private.reset_two_step(moment timestamptz default now()) returns void language plpgsql security definer set search_path = ''
as $$
declare t private.two_step;
begin
  for t in select * from private.two_step where reset_at <= moment for update skip locked loop
    perform private.end_two_step(t.account_id);
    update private.two_step set was_reset_at = moment where account_id = t.account_id;
    delete from auth.sessions where user_id = t.account_id;
    perform private.security_letter(t.account_id, 'Two-step verification is off', 'The reset is complete. Two-step verification is off and every device was signed out. Sign in and turn it on again.');
  end loop;
  for t in update private.two_step set warned = true where reset_at <= moment + interval '24 hours' and not warned returning * loop
    perform private.write_letter(array[private.email_of(t.account_id)], 'Tomorrow two-step verification goes off',
      array['Two-step verification of your Tapish account goes off on ' || private.utc_words(t.reset_at) || '.', 'If you did not ask for this, sign in with your authenticator app. That cancels it.'], 'Sign in', '/sign-in');
  end loop;
end $$;
do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('two-step-resets', '*/10 * * * *', 'select private.reset_two_step()');
  end if;
end $$;

-- Tells the old address that the account moved to another one.
create function private.email_moved() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if old.email is not null and new.email is distinct from old.email and exists (select 1 from public.accounts a where a.id = new.id) then
    perform private.write_letter(array[old.email::text], 'The email of your Tapish account changed',
      array['Your Tapish account now uses ' || private.hide(new.email::text) || '. This address no longer signs in to it.', 'If this was not you, answer this email.']);
  end if;
  return null;
end $$;
create trigger email_moved after update of email on auth.users for each row execute function private.email_moved();

-- Told by the change itself, so that nobody turns it on unnoticed.
create function private.app_added() returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.status = 'verified' and (tg_op = 'INSERT' or old.status is distinct from new.status) and exists (select 1 from public.accounts a where a.id = new.user_id) then
    perform private.security_letter(new.user_id, 'Two-step verification is on', 'Two-step verification was turned on for your Tapish account. From now on signing in also needs a code from your authenticator app.');
  end if;
  return null;
end $$;
create trigger app_added after insert or update of status on auth.mfa_factors for each row execute function private.app_added();

revoke execute on function private.has_two_step(uuid), private.code_mark(uuid, text), private.security_letter(uuid, text, text), private.utc_words(timestamptz),
  private.end_two_step(uuid), private.sessions_of(uuid), private.reset_two_step(timestamptz), private.email_moved(), private.app_added(), private.second_step_done() from public, anon, authenticated;
-- The gate runs with the rights of the caller, also of one who is signed out.
grant execute on function public.check_request() to anon, authenticated, service_role;
revoke execute on function public.second_step(text, text), public.security_state(), public.change_security(text, uuid) from public, anon;
grant execute on function public.second_step(text, text), public.security_state(), public.change_security(text, uuid) to authenticated;
