\set ON_ERROR_STOP on
set client_min_messages = notice;
set role anon;
select test.is(public.service_state()::text, '{"ok": false, "late": ["timers"]}', 'without a mark of the timers something is wrong');
reset role;
select private.beat() \g /dev/null
set role anon;
select test.is(public.service_state() ->> 'ok', 'true', 'with it all is well');
reset role;
insert into private.letters (to_address, subject, body, send_at) values ('a@b.example', 'x', '{x}', now() - interval '10 minutes');
select test.is(public.service_state() ->> 'ok', 'true', 'a letter may wait a little');
update private.letters set send_at = now() - interval '21 minutes';
set role anon;
select test.is(public.service_state()::text, '{"ok": false, "late": ["mail"]}', 'but not long');
reset role;
update private.letters set tries = 8;
select test.is(public.service_state() ->> 'ok', 'true', 'one that was given up is told to the staff, not here');
update private.heartbeat set at = now() - interval '6 minutes';
select private.beat() \g /dev/null
select test.is((select count(*) from private.heartbeat), 1::bigint, 'there is one mark');
