\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email) values ('a0000000-0000-0000-0000-000000000001', 'ana@example.com'), ('a0000000-0000-0000-0000-000000000004', 'ben@example.com');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''a0000000-0000-0000-0000-000000000004'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set here '''11111111-0000-0000-0000-000000000000'''
\set there '''22222222-0000-0000-0000-000000000000'''
\set bens '''33333333-0000-0000-0000-000000000000'''
insert into auth.sessions (id, user_id, user_agent, created_at) values (:here, :ana, 'Chrome', now()), (:there, :ana, 'Phone', now() - interval '3 days'), (:bens, :ben, 'Ben', now());
create table test.kept (name text primary key, value text);
grant all on test.kept to authenticated;
-- Signs in with a session, a level, and how long ago the last proof was.
create function test.enter(person uuid, visit uuid, aal text, ago interval default '0') returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', person::text, false);
  perform set_config('request.jwt.claims', jsonb_build_object('session_id', visit, 'aal', aal, 'amr',
    jsonb_build_array(jsonb_build_object('method', 'otp', 'timestamp', extract(epoch from now() - ago)::bigint)))::text, false);
end $$;
grant execute on function test.enter(uuid, uuid, text, interval) to authenticated;
set role authenticated;
select test.enter(:ana, :here, 'aal1');
select public.create_workspace(:a, 'Northlight') \g /dev/null

select test.is(public.security_state() ->> 'on', 'false', 'two-step verification is off at first');
select test.is(jsonb_array_length(public.security_state() -> 'sessions'), 2, 'a person sees their own sessions only');
select test.is(public.security_state() #>> '{sessions,0,here}', 'true', 'the session in use comes first');
select test.refused($$select public.change_security('on')$$, array['23514'], 'it is on only with an app that gave a right code');

reset role;
insert into auth.mfa_factors (user_id, status) values (:ana, 'unverified');
set role authenticated;
select test.is((select count(*) from public.workspaces), 1::bigint, 'an app that was not finished changes nothing');
reset role;
update auth.mfa_factors set status = 'verified';
set role authenticated;

select test.is((select count(*) from public.workspaces), 0::bigint, 'one step alone reaches no workspace');
select test.refused('select public.check_request()', array['PT401'], 'and no request at all');
select test.refused('select public.security_state()', array['42501'], 'nor the security settings');
select test.refused($$select public.change_security('off')$$, array['42501'], 'nor can it turn the second step off');
select set_config('request.path', '/rpc/second_step', false) \g /dev/null
select public.check_request() \g /dev/null
select test.is(public.second_step('state') ->> 'email', 'a•••@example.com', 'it sees only its own half-hidden address');
select set_config('request.path', '/rpc/pull', false) \g /dev/null

select test.enter(:ana, :here, 'aal2');
select public.check_request() \g /dev/null
select test.is((select count(*) from public.workspaces), 1::bigint, 'both steps open the workspace');
insert into test.kept select 'code' || n, c from jsonb_array_elements_text(public.change_security('on') -> 'codes') with ordinality x (c, n);
select test.is((select count(distinct value) from test.kept where value ~ '^[A-HJ-NP-Z2-9]{5}-[A-HJ-NP-Z2-9]{5}$'), 10::bigint, 'ten recovery codes are shown once');
select test.is(jsonb_array_length(public.security_state() -> 'sessions'), 1, 'turning it on ends the other sessions');
select test.is(public.security_state() ->> 'saved', 'false', 'the codes are not saved yet');
select test.is(public.change_security('saved') ->> 'saved', 'true', 'and then they are');
reset role;
select test.is((select count(*) from private.recovery_codes r join test.kept k on r.hash like '%' || k.value || '%'), 0::bigint, 'the codes are not readable in the database');
select test.is((select count(*) from private.letters where to_address = 'ana@example.com' and subject = 'Two-step verification is on'), 1::bigint, 'the person is told by email, once');
set role authenticated;

select test.enter(:ana, :there, 'aal2');
select test.refused('select public.check_request()', array['PT401'], 'an ended session is refused at once');
select test.enter(:ben, :here, 'aal1');
select test.refused('select public.check_request()', array['PT401'], 'a session of someone else is not a session');
select test.enter(:ben, :bens, 'aal1');
select test.is(jsonb_array_length(public.change_security('end', :here) -> 'sessions'), 1, 'nobody ends the session of someone else');
select test.enter(:ana, :here, 'aal2', '20 minutes');
select public.check_request() \g /dev/null
select test.refused($$select public.change_security('codes')$$, array['42501'], 'new codes need a fresh proof');
select test.refused($$select public.change_security('off')$$, array['42501'], 'turning off needs a fresh proof');

-- Recovery codes.
select test.enter(:ana, :here, 'aal1');
select test.is(public.second_step('recover', 'WRONG-WRONG') ->> 'no', 'wrong', 'a wrong recovery code is refused');
select public.second_step('recover', 'x') from generate_series(1, 3) \g /dev/null
select test.is(public.second_step('recover', 'x') ->> 'no', 'wait', 'the fifth wrong code closes the door');
select test.is(public.second_step('recover', (select value from test.kept where name = 'code1')) ->> 'no', 'wait', 'also for a right one');
reset role;
update private.two_step set closed_until = now() - interval '1 second';
set role authenticated;
select test.is(public.second_step('recover', (select lower(replace(value, '-', ' ')) from test.kept where name = 'code1')) ->> 'done', 'true', 'a right code works in any form');
select test.is((select count(*) from public.workspaces), 1::bigint, 'and lets the person in');
select test.is(public.security_state() ->> 'on', 'false', 'two-step verification is off after it');
select test.is(public.second_step('recover', (select value from test.kept where name = 'code2')) ->> 'no', 'wrong', 'the other codes are gone');

-- The slow way.
reset role;
insert into auth.mfa_factors (user_id, status) values (:ana, 'verified');
set role authenticated;
select test.is((public.second_step('reset') ->> 'reset_at')::timestamptz > now() + interval '71 hours', true, 'a reset takes 72 hours');
select test.enter(:ana, :here, 'aal2');
select test.is(public.change_security('in') ->> 'cancelled', 'true', 'signing in with both steps cancels it');
select test.is(public.security_state() ->> 'reset_at', null, 'nothing waits any more');
select test.enter(:ana, :here, 'aal1');
select public.second_step('reset') \g /dev/null
reset role;
select private.reset_two_step() \g /dev/null
select test.is(private.has_two_step(:ana), true, 'nothing happens before its time');
select private.reset_two_step(now() + interval '49 hours') \g /dev/null
select private.reset_two_step(now() + interval '50 hours') \g /dev/null
select test.is((select count(*) from private.letters where subject like 'Tomorrow%'), 1::bigint, 'one warning comes a day before');
select private.reset_two_step(now() + interval '73 hours') \g /dev/null
select test.is(private.has_two_step(:ana), false, 'after 72 hours it is off');
select test.is((select count(*) from auth.sessions where user_id = :ana), 0::bigint, 'and every session ended');
select test.is((select count(*) from auth.sessions where user_id = :ben), 1::bigint, 'only of this person');

update auth.users set email = 'ana@new.example' where id = :ana;
select test.is((select count(*) from private.letters where to_address = 'ana@example.com' and subject like 'The email of%'), 1::bigint, 'the old address hears about a new one');
set role authenticated;
select test.refused('select * from private.recovery_codes', array['42501'], 'nobody reads the codes');
select test.refused('select private.reset_two_step()', array['42501'], 'nobody runs the resets');
