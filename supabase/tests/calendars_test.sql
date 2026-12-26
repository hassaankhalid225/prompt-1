\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email, raw_user_meta_data)
select ('a0000000-0000-0000-0000-00000000000' || n)::uuid, name || '@example.com', jsonb_build_object('name', initcap(name))
from (values (1, 'ana'), (2, 'mia'), (3, 'vic'), (4, 'ben')) x (n, name);
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set vic '''a0000000-0000-0000-0000-000000000003'''
\set ben '''a0000000-0000-0000-0000-000000000004'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
create table test.kept (name text primary key, value text);
create function test.keep(n text, v text) returns void language sql security definer as $$ insert into test.kept values (n, v) on conflict (name) do update set value = excluded.value $$;
create function test.kept(n text) returns text language sql security definer as $$ select value from test.kept where name = n $$;
create function test.titles(feed jsonb) returns text language sql as $$ select string_agg(i ->> 'title', ', ' order by i ->> 'title') from jsonb_array_elements(feed -> 'items') i $$;
grant usage on schema test to service_role;
grant execute on all functions in schema test to authenticated, anon, service_role;
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
update public.workspaces set time_zone = 'UTC';
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :mia, 'member', 'active'), (:a, :vic, 'viewer', 'active');

-- What there is
insert into public.bookings (workspace_id, account_id, type_id, title, place, place_words, starts_at, ends_at, blocked, state, how, visitor_name, visitor_email, visitor_zone, answers)
select :a, p, 'call', t, 'video', 'https://meet.example/x', at, at + interval '30 minutes', tstzrange(at, at + interval '30 minutes'), st, 'known', 'Sara', 'sara@holt.example', 'UTC', '["A secret answer"]'
from (values (:ana::uuid, 'Intro call', now() + interval '2 days', 'confirmed'), (:ana, 'Old call', now() - interval '40 days', 'confirmed'), (:ana, 'Off call', now() + interval '3 days', 'cancelled'), (:mia, 'Mia call', now() + interval '2 days', 'confirmed')) x (p, t, at, st);
insert into public.tasks (id, workspace_id, title, notes, due_on, due_at, time_zone, assigned_to, done_at) values
  (gen_random_uuid(), :a, 'Timed', 'A secret note', current_date + 5, '15:00', 'Europe/Berlin', :ana, null), (gen_random_uuid(), :a, 'Whole day', '', current_date + 5, null, null, :ana, null),
  (gen_random_uuid(), :a, 'Done', '', current_date + 5, '15:00', 'Europe/Berlin', :ana, now()), (gen_random_uuid(), :a, 'For Mia', '', current_date + 5, '15:00', 'Europe/Berlin', :mia, null);

-- The private address
set role authenticated;
select test.sign_in(:ana);
select test.is(public.my_calendars(:a) -> 'feed', 'null'::jsonb, 'there is no address at first');
select test.keep('key', public.change_calendars(:a, 'make') ->> 'key');
select test.is(char_length(test.kept('key')), 64, 'the address holds a long secret');
select test.refused('select * from private.calendar_feeds', array['42501'], 'nobody reads the table');
select test.refused($$select public.calendar_feed('x')$$, array['42501'], 'only the function asks for a feed');
select test.is(public.change_calendars(:b, 'make') ->> 'refused', 'role', 'not in the workspace of another');
select test.sign_in(:vic);
select test.is(public.change_calendars(:a, 'make') ->> 'refused', 'role', 'a viewer has no calendar of their own');
reset role;
select test.is((select count(*) from private.calendar_feeds where hash = test.kept('key')), 0::bigint, 'only a scrambled form is stored');
set role service_role;
select test.is(test.titles(public.calendar_feed(test.kept('key'))), 'Intro call with Sara, Timed', 'bookings and timed tasks of this person, nothing old or done');
select test.is(public.calendar_feed(test.kept('key'))::text like '%secret%', false, 'no notes and no answers');
select test.is((select (i ->> 'starts')::timestamptz from jsonb_array_elements(public.calendar_feed(test.kept('key')) -> 'items') i where i ->> 'title' = 'Timed'), (current_date + 5 + time '15:00') at time zone 'Europe/Berlin', 'at the right moment');
select test.is(public.calendar_feed('wrong'), null::jsonb, 'another address gives nothing');
set role authenticated;
select test.sign_in(:ana);
select public.change_calendars(:a, 'set', null, '{"parts":["days","bookings"],"names":false}') \g /dev/null
select test.is(public.change_calendars(:a, 'set', null, '{"parts":["amounts"]}') ->> 'refused', 'value', 'only known parts');
select test.is(public.my_calendars(:a) #>> '{feed,names}', 'false', 'the choices are kept');
set role service_role;
select test.is(test.titles(public.calendar_feed(test.kept('key'))), 'Tapish: booking, Tapish: task', 'without names only the kind is said');
select test.is(public.calendar_feed(test.kept('key'))::text like '%meet.example%', false, 'and no place');
select count(public.calendar_feed(test.kept('key'))) from generate_series(1, 60) \g /dev/null
select test.is(public.calendar_feed(test.kept('key')) ->> 'wait', 'true', 'sixty reads an hour');
select test.is(public.calendar_feed(test.kept('key'), now() + interval '61 minutes') ? 'items', true, 'then it goes on');
set role authenticated;
select test.keep('old', test.kept('key'));
select test.keep('key', public.change_calendars(:a, 'make') ->> 'key');
set role service_role;
select test.is(public.calendar_feed(test.kept('old')), null::jsonb, 'a new address ends the old one');
select test.is(public.calendar_feed(test.kept('key')) ? 'items', true, 'and works itself');

-- Other calendars
set role authenticated;
select test.sign_in(:mia);
select test.keep('mia', public.change_calendars(:a, 'make') ->> 'key');
select test.is(public.change_calendars(:a, 'add', null, '{"name":"Work","address":"http://"}') ->> 'refused', 'address', 'an address must be one');
select test.is(public.change_calendars(:a, 'add', null, '{"name":"Work","address":"https://user:pass@calendar.example/x"}') ->> 'refused', 'address', 'without a password in it');
select test.is(public.change_calendars(:a, 'add', null, '{"name":"Work","address":"https://calendar.example:8080/x"}') ->> 'refused', 'address', 'on the usual port');
select test.is(public.change_calendars(:a, 'add', null, '{"name":" ","address":"https://calendar.example/x"}') ->> 'refused', 'value', 'with a name');
select test.keep('cal', public.change_calendars(:a, 'add', null, '{"name":"Work","address":"webcal://calendar.example/mia.ics"}') ->> 'id');
select test.is(public.change_calendars(:a, 'add', null, '{"name":"Again","address":"https://calendar.example/mia.ics"}') ->> 'refused', 'same', 'each once');
select test.is(public.my_calendars(:a) #>> '{outside,0,host}', 'calendar.example', 'the list shows where it is, not the whole address');
select test.is(public.owns_calendar(test.kept('cal')::uuid), true, 'it is theirs');
select test.sign_in(:ana);
select test.is(public.owns_calendar(test.kept('cal')::uuid), false, 'and not another member''s');
select test.is(public.my_calendars(:a) -> 'outside', '[]'::jsonb, 'who does not see it');
select public.change_calendars(:a, 'remove', test.kept('cal')::uuid) \g /dev/null
set role service_role;
select test.is(jsonb_array_length(public.outside_work(20, test.kept('cal')::uuid)), 1, 'nor remove it');
select test.is(jsonb_array_length(public.outside_work(20)), 0, 'a calendar that is being read is not taken twice');
select public.outside_done(test.kept('cal')::uuid, jsonb_build_array(jsonb_build_array(date_trunc('day', now()) + interval '1 day', date_trunc('day', now()) + interval '25 hours', false), jsonb_build_array(date_trunc('day', now()) + interval '2 days', date_trunc('day', now()) + interval '3 days', true)), 'etag') \g /dev/null
set role authenticated;
select test.sign_in(:mia);
select test.is((select count(*) from public.busy_times where label = 'Work'), 2::bigint, 'its times block hers');
select test.is(test.touched($$update public.busy_times set label = 'x'$$), 0, 'she cannot change them here');
select test.is(public.my_calendars(:a) #>> '{outside,0,times}', '2', 'and sees how many there are');
select test.keep('stays', (select id::text from public.busy_times where all_day));
set role service_role;
select public.outside_done(test.kept('cal')::uuid, jsonb_build_array(jsonb_build_array(date_trunc('day', now()) + interval '2 days', date_trunc('day', now()) + interval '3 days', true)), 'etag2') \g /dev/null
set role authenticated;
select test.is((select string_agg(id::text, ',') from public.busy_times where deleted_at is null), test.kept('stays'), 'what is gone there is gone here, and the rest is left alone');
set role service_role;
select test.is(jsonb_array_length(public.outside_work(20, null, now() + interval '31 minutes')), 1, 'it is read every half hour');
select public.outside_done(test.kept('cal')::uuid, null, 'etag2') \g /dev/null
set role authenticated;
select test.is((select count(*) from public.busy_times where deleted_at is null), 1::bigint, 'no change leaves everything');
set role service_role;
do $$ begin for i in 1..7 loop
  perform public.outside_work(20, null, now() + i * interval '1 day');
  perform public.outside_done(test.kept('cal')::uuid, null, null, 'gone', now() + i * interval '1 day');
end loop; end $$;
select test.is(jsonb_array_length(public.outside_work(20, test.kept('cal')::uuid, now() + interval '7 days 30 seconds')), 0, 'by hand it is read once a minute');
set role authenticated;
select test.is((select count(*) from public.notices where words = 'calendarStopped:Work'), 1::bigint, 'after six failures she is told, once');
select test.is(public.my_calendars(:a) #>> '{outside,0,problem}', 'gone', 'and sees why');
select test.is((select count(*) from public.busy_times where deleted_at is null), 1::bigint, 'the known times stay blocked');
reset role;
select test.is(private.alert_kind('team', 'calendarStopped:Work'), 'connection', 'as a connection that needs attention');
select test.is((select private.alert_path(n) from public.notices n where words = 'calendarStopped:Work'), '/settings/calendar', 'which leads to the settings');

-- Leaving
update public.memberships set state = 'removed' where account_id = :mia;
select test.is((select count(*) from private.outside_calendars), 0::bigint, 'who leaves takes their calendars along');
select test.is((select count(*) from public.busy_times where deleted_at is null), 0::bigint, 'with their times');
set role service_role;
select test.is(public.calendar_feed(test.kept('mia')), null::jsonb, 'and their address stops at once');
reset role;
select test.is((select count(*) from pg_tables where schemaname in ('public', 'private') and not rowsecurity), 0::bigint, 'every table has row-level security');
