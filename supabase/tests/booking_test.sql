\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''

create function test.kind(more jsonb default '{}') returns jsonb language sql as $$
  select '{"id":"call","slug":"call","name":"Intro call","about":"","minutes":30,"before":0,"after":15,"notice":0,"ahead":180,"most":4,"every":30,
    "place":"video","where":"https://meet.example/ana","questions":[],"remind":24,"note":"Bring your questions.","on":true}'::jsonb || more $$;
-- The nth Monday from next week on, and a time of it in New York.
create function test.at(clock text, week integer default 1, zone text default 'America/New_York') returns timestamptz language sql as $$
  select (date_trunc('week', now() at time zone zone) + make_interval(weeks => week) + clock::interval) at time zone zone $$;
create function test.free(week integer default 1) returns text language sql security definer as $$
  select string_agg(to_char(t::timestamptz at time zone 'America/New_York', 'HH24:MI'), ' ' order by t)
  from jsonb_array_elements_text(public.booking_times('ana-reyes', 'call', test.at('0', week)::date, test.at('0', week)::date)) t $$;
create function test.book(clock text, email text, more jsonb default '{}', week integer default 1) returns text language sql as $$
  select public.make_booking('ana-reyes', 'call', test.at(clock, week), 'Europe/London',
    jsonb_build_object('name', 'Sara Holt', 'email', email, 'need', 'A new shop.') || more) ->> 'state' $$;
create function test.key(email text, which text default 'key') returns text language sql security definer as $$
  select case which when 'key' then k.key else k.confirm_key end from private.booking_links k join public.bookings b on b.id = k.booking_id where b.visitor_email = $1 order by b.created_at desc, b.starts_at desc limit 1 $$;
create function test.mails(kind text) returns bigint language sql security definer as $$ select count(*) from private.booking_mails m where m.kind = $1 and m.state <> 'dropped' $$;
create function test.all_bookings(state text) returns bigint language sql security definer as $$ select count(*) from public.bookings b where b.state = $1 $$;
create function test.fresh() returns void language sql security definer as $$ delete from private.booking_tries where true $$;
grant execute on all functions in schema test to authenticated, anon;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null

-- The page ------------------------------------------------------------------------------
insert into public.booking_pages (workspace_id, slug, time_zone, types) values (:a, 'ana-reyes', 'America/New_York', jsonb_build_array(test.kind()));
select test.refused($$update public.booking_pages set is_on = true$$, array['23514'], 'a page goes on only after its emails were seen');
update public.booking_pages set emails_seen_at = now(), hours = '{"1":[["10:00","12:00"],["13:00","14:00"]]}';
update public.booking_pages set is_on = true;
select test.is((select is_on from public.booking_pages), true, 'and then it does');
select test.refused($$update public.booking_pages set hours = '{"1":[["10:00","12:00"],["11:00","14:00"]]}'$$, array['23514'], 'hours do not overlap');
select test.refused($$update public.booking_pages set types = jsonb_build_array(test.kind('{"where":"javascript:alert(1)"}'))$$, array['23514'], 'a video link is a web address');
select test.refused($$update public.booking_pages set slug = 'admin'$$, array['23514'], 'some names are kept');
select test.sign_in(:ben);
select test.is((select count(*) from public.booking_pages), 0::bigint, 'another workspace sees no page');
select test.refused($$insert into public.booking_pages (workspace_id, slug, time_zone) values ('bbbbbbbb-0000-0000-0000-000000000000', 'ana-reyes', 'UTC')$$, array['23505'], 'a name is taken once');
select test.is(test.touched($$update public.booking_pages set intro = 'x'$$), 0, 'and changes none');

-- Times ----------------------------------------------------------------------------------
reset role; set role anon;
select test.sign_in(null);
select test.is(public.booking_page('nobody'), null::jsonb, 'an unknown page says nothing');
select test.is(public.booking_page('ana-reyes') ->> 'person', 'Ana Reyes', 'a visitor sees the page');
select test.is(public.booking_page('ana-reyes')::text like '%meet.example%', false, 'but not the link of the meeting');
select test.is(test.free(), '10:00 10:30 11:00 11:30 13:00 13:30', 'times start every half hour and end in time');
select test.refused('select * from public.bookings', array['42501'], 'a visitor reads no table');
select test.refused('select * from public.booking_pages', array['42501'], 'nor the pages');

reset role;
insert into public.busy_times (id, workspace_id, account_id, starts_at, ends_at) values (gen_random_uuid(), :a, :ana, test.at('10:15'), test.at('10:45'));
select test.is(test.free(), '11:00 11:30 13:00 13:30', 'a busy time is not offered');
update public.booking_pages set days_off = jsonb_build_array(jsonb_build_object('from', test.at('0', 2)::date, 'to', test.at('0', 2)::date));
select test.is(test.free(2), null, 'nor is a day off');

-- Without a mail service: on the screen only ---------------------------------------------------
set role anon;
select test.is(test.book('11:00', 'sara@holt.example', '{"website":"x"}'), 'person', 'a machine that fills the hidden field is refused');
select test.is(test.book('11:00', 'not an email'), 'form', 'an address must be one');
select test.is(test.book('10:00', 'sara@holt.example'), 'taken', 'a busy time cannot be booked');
select test.is(test.book('11:00', 'Sara@Holt.example'), 'booked', 'a free one can');
select test.is(test.book('11:00', 'sara@holt.example'), 'booked', 'the same press twice makes one booking');
select test.is(test.all_bookings('confirmed'), 1::bigint, 'and it is one');
select test.is(test.free(), '13:00 13:30', 'with the gap after it, 11:30 is gone too');
select test.is(test.book('11:00', 'tom@other.example'), 'taken', 'nobody else gets the time');
select test.is(test.book('13:00', 'sara@holt.example'), 'most', 'one address holds one booking');
reset role;
select test.is((select source || ': ' || title from public.leads), 'booking: Intro call with Sara Holt', 'a booking makes a lead');
select test.is((select description from public.leads), E'What do you need?\nA new shop.', 'with the answers');
select test.is((select kind || ' ' || due_at::text || ' ' || next_step::text from public.tasks), 'booking 11:00:00 true', 'and a task at its time');
select test.is((select count(*) from public.notices where kind = 'booked'), 1::bigint, 'the person is told');
select test.is(test.mails('booked'), 0::bigint, 'no email goes without a mail service');
select test.refused(format($$insert into public.bookings (workspace_id, account_id, type_id, title, place, starts_at, ends_at, blocked, state, how, visitor_name, visitor_email, visitor_zone)
  values ('aaaaaaaa-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000001', 'x', 'x', 'later', %L, %L, tstzrange(%L, %L), 'confirmed', 'screen', 'x', 'x@x.example', 'UTC')$$,
  test.at('11:10'), test.at('11:20'), test.at('11:10'), test.at('11:20')), array['23P01'], 'the database refuses an overlap');

set role anon;
select test.fresh();
select test.is(public.booking_link('nothing') ->> 'state', 'unknown', 'a wrong link opens nothing');
select test.is(public.booking_link(test.key('sara@holt.example')) ->> 'where', 'https://meet.example/ana', 'the visitor finds the meeting link');
select test.is(public.booking_link(test.key('sara@holt.example'), 'move', test.at('10:00')) ->> 'result', 'taken', 'it moves only to a free time');
select test.is(public.booking_link(test.key('sara@holt.example'), 'move', test.at('13:30')) ->> 'result', 'ok', 'and moves to one');
select test.is(test.free(), '11:00 11:30', 'the old time is free again');
reset role;
select test.is((select due_at::text from public.tasks), '13:30:00', 'the task moves along');
set role authenticated;
select test.sign_in(:ben);
select test.is((select count(*) from public.bookings), 0::bigint, 'another workspace sees no booking');
select test.refused(format('select public.cancel_booking(%L)', (select id from public.bookings)), array['42501'], 'and cancels none');
select test.sign_in(:ana);
select test.is(public.cancel_booking((select id from public.bookings), 'I am ill'), true, 'the person cancels');
select test.is((select cancelled || ' ' || (done_at is not null)::text from public.tasks), 'booking true', 'which closes the task');
select test.is(public.cancel_booking((select id from public.bookings)), false, 'only once');
reset role; set role anon; select test.sign_in(null);
select test.is(public.booking_link(test.key('sara@holt.example')) ->> 'cancelled_by', 'member', 'the visitor sees who cancelled');

-- With a mail service: confirm first ------------------------------------------------------------
reset role;
insert into private.server_settings values ('mail_domain', 'send.example.com');
update public.booking_pages set days_off = '[]';
set role anon;
select test.is(test.book('10:00', 'lea@new.example', week => 2), 'sent', 'a new address has to confirm');
select test.is(test.all_bookings('held'), 1::bigint, 'the time is held');
select test.is(test.free(2), '11:00 11:30 13:00 13:30', 'and offered to nobody');
reset role;
select test.is((select count(*) from public.leads where client_email = 'lea@new.example'), 0::bigint, 'nothing is created yet');
set role authenticated; select test.sign_in(:ana);
select test.is((select count(*) from public.bookings where state = 'held'), 0::bigint, 'the person does not see it');
reset role; set role anon; select test.sign_in(null);
select test.is(test.book('11:00', 'lea@new.example', week => 2), 'sent', 'a second try moves the hold');
select test.is(test.mails('confirm'), 1::bigint, 'without a second email');
select test.is(public.booking_link(test.key('lea@new.example', 'confirm')) ->> 'held_moved', 'true', 'and the page says so');
select test.is(test.all_bookings('held'), 1::bigint, 'opening the link changes nothing');
select test.is(public.booking_link(test.key('lea@new.example', 'confirm'), 'confirm') ->> 'state', 'confirmed', 'the button confirms');
reset role;
select test.is((select how from public.bookings where visitor_email = 'lea@new.example'), 'link', 'by the link');
select test.is((select count(*) from public.leads where client_email = 'lea@new.example'), 1::bigint, 'now there is a lead');
create temp table work as select * from jsonb_array_elements(public.booking_mail_work());
select test.is((select string_agg(value ->> 'kind', ' ') from work), 'booked', 'the confirmation goes; the first email is no longer needed');
select public.booking_mail_done((select (value ->> 'id')::uuid from work), 'p1', null);
select test.is(jsonb_array_length(public.booking_mail_work(20, test.at('11:00', 2) - interval '23 hours')), 1, 'a day before, a reminder goes');
select test.is(jsonb_array_length(public.booking_mail_work(20, test.at('11:00', 2) - interval '22 hours 55 minutes')), 0, 'once');

-- "I did not book this" -----------------------------------------------------------------------------
set role anon;
select test.is(test.book('13:00', 'vic@tim.example', week => 2), 'sent', 'somebody types the address of another');
select test.is(public.booking_link(test.key('vic@tim.example', 'confirm'), 'notMe') ->> 'state', 'notMe', 'who says so');
select test.is(test.free(2), '10:00 13:00 13:30', 'the time is free');
select test.is(test.book('13:00', 'vic@tim.example', week => 2), 'sent', 'a new try looks the same');
select test.is(test.all_bookings('held'), 0::bigint, 'but holds nothing');
select test.is(public.booking_link(test.key('vic@tim.example', 'confirm'), 'undoNotMe') ->> 'state', 'lifted', 'it can be taken back');
reset role;
select test.is((select count(*) from public.suppressions where email = 'vic@tim.example' and deleted_at is null), 0::bigint, 'which lifts the block');
insert into private.booking_reports values (:a);
set role anon; select test.fresh();
select test.is(test.book('13:00', 'new@one.example', week => 3), 'booked', 'after two reports bookings are confirmed on the screen');
reset role;
select test.is((public.booking_mail_work(20, now()))::text, '[]', 'without an email');

-- Limits ------------------------------------------------------------------------------------------------
set role anon;
select test.fresh();
select count(test.book('13:00', 'x' || n || '@many.example', week => 3)) from generate_series(1, 10) n \g /dev/null
select test.is(test.book('10:00', 'late@many.example', week => 3), 'tries', 'ten tries an hour from one network');
reset role;
set role authenticated; select test.sign_in(:ana);
update public.booking_pages set slug = 'ana';
select test.is(public.booking_page('ana-reyes') ->> 'name', 'ana', 'the old name leads to the page');
update public.booking_pages set types = jsonb_build_array(test.kind('{"on":false}'));
select test.is((select is_on from public.booking_pages), false, 'without a meeting type the page goes off');
select test.is(public.booking_page('ana'), null::jsonb, 'and is not found');
select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(), 'op', 'insert', 'table', 'busy_times', 'id', gen_random_uuid(), 'workspace', :a,
  'fields', jsonb_build_object('starts_at', now(), 'ends_at', now() + interval '1 hour', 'label', 'Dentist'), 'seen', '{}'::jsonb))) \g /dev/null
select test.is((select label from public.busy_times where label <> ''), 'Dentist', 'a busy time comes in by sync');
reset role;
select test.is((select count(*) from pg_tables where schemaname = 'public' and not rowsecurity), 0::bigint, 'every table has row-level security');
