\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('a0000000-0000-0000-0000-000000000002', 'mia@northlight.example', '{"name":"Mia"}'),
  ('a0000000-0000-0000-0000-000000000003', 'vic@northlight.example', '{"name":"Vic"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set vic '''a0000000-0000-0000-0000-000000000003'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''
\set shop '''11111111-0000-0000-0000-000000000002'''

create function test.push(op text, t text, id uuid, fields jsonb, workspace uuid default 'aaaaaaaa-0000-0000-0000-000000000000')
returns text language sql as $$
  select coalesce(r ->> 'reason', r ->> 'status') from (select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(),
    'op', op, 'table', t, 'id', id, 'workspace', workspace, 'fields', fields, 'seen', '{}'::jsonb))) -> 0 as r) x
$$;
-- A draft to an address, made as a device makes it.
create function test.draft(id uuid, lead uuid, address text, body text default 'Hello {{client.first_name}}', subject text default 'Hi')
returns text language sql as $$
  select test.push('insert', 'messages', id, jsonb_build_object('lead_id', lead, 'direction', 'out', 'status', 'draft',
    'other_email', address, 'other_name', 'Rosa Diaz', 'subject', subject, 'body', body))
$$;
create function test.why(answer jsonb) returns text language sql as $$ select coalesce(answer ->> 'refused', 'ok') $$;
create function test.status(id uuid) returns text language sql security definer as $$ select status from public.messages m where m.id = $1 $$;
grant execute on all functions in schema test to authenticated;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member'), (:a, :vic, 'viewer');
select test.is((select address_name from public.mail_settings where workspace_id = :a), 'northlight', 'a workspace has an address to send from');
select test.is(private.is_reserved('PayPаl Team'), true, 'a name made to look like a bank is found');
select test.is(private.is_reserved('5upport'), true, 'also with a digit in it');
select test.is(private.is_reserved('Ana Reyes, Northlight'), false, 'an ordinary name is not');
select test.is((select count(*) from public.sequences where workspace_id = :a and is_on), 3::bigint, 'and starts with three sequences');
set role authenticated;

-- A first email ----------------------------------------------------------------
select test.push('insert', 'leads', :lead, '{"title":"Clinic app","client_name":"Rosa Diaz","client_email":"rosa@clinic.example"}') \g /dev/null
select test.is(test.draft('50000000-0000-0000-0000-000000000001', :lead, 'Rosa@Clinic.example '), 'applied', 'a draft is written on a device');
select test.is(test.push('insert', 'messages', gen_random_uuid(), format('{"lead_id":%s,"direction":"out","status":"queued","body":"x"}', to_json(:lead::text))::jsonb), 'no_permission', 'a device cannot queue an email');
select test.is(test.push('insert', 'messages', gen_random_uuid(), format('{"lead_id":%s,"direction":"in","status":"received","body":"x"}', to_json(:lead::text))::jsonb), 'no_permission', 'or invent a reply');
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000001')), 'noPostalAddress', 'a stranger is not written to without a postal address');
update public.workspaces set address = '1 Main Street, Springfield' where id = :a;
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000001')), 'review', 'the first email is reviewed');
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000001', true)), 'why', 'and needs a reason');
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000001', true, 'asked')), 'ok', 'then it goes');
select test.is((select body from public.messages where id = '50000000-0000-0000-0000-000000000001'), 'Hello Rosa', 'with its values filled in');
select test.is(public.stop_message('50000000-0000-0000-0000-000000000001'), true, 'Undo works');
select test.is(test.status('50000000-0000-0000-0000-000000000001'), 'draft', 'and gives the draft back');
select public.send_message('50000000-0000-0000-0000-000000000001', true, 'asked') \g /dev/null
select test.is(public.send_message('50000000-0000-0000-0000-000000000001', true, 'asked') ->> 'ok', 'true', 'pressed twice it is one email');
select test.is(test.push('update', 'messages', '50000000-0000-0000-0000-000000000001', '{"body":"Other"}'), 'no_permission', 'a queued email is not changed');
select test.refused('select public.mail_work()', '{42501}', 'only the server takes the post out');

reset role;
select test.is(jsonb_array_length(public.mail_work(20, now())), 0, 'nothing goes in the 10 seconds of Undo');
create temp table given as select public.mail_work(20, now() + interval '11 seconds') as g;
select test.is(jsonb_array_length(g), 1, 'after them it goes') from given;
select test.is(g -> 0 ->> 'from_name', 'Ana Reyes, Northlight', 'in the name of the person') from given;
select test.is(g -> 0 ->> 'stop_kind', 'all', 'with "Do not email me again"') from given;
select test.is(g -> 0 ->> 'postal', '1 Main Street, Springfield', 'and the postal address') from given;
select test.is(jsonb_array_length(public.mail_work(20, now() + interval '12 seconds')), 0, 'and only once');
select public.mail_done('50000000-0000-0000-0000-000000000001', 'p1', '<m1@x>', null, false) \g /dev/null
select test.is(test.status('50000000-0000-0000-0000-000000000001'), 'sent', 'it is sent');
select test.is((select stage from public.leads where id = :lead), 'contacted', 'and the lead is contacted');
select public.mail_event('e1', 'p1', 'delivered') \g /dev/null
select test.is(test.status('50000000-0000-0000-0000-000000000001'), 'delivered', 'the mail service says it arrived');

-- A sequence runs end to end -----------------------------------------------------
set role authenticated;
select test.sign_in(:ana);
create temp table seq as select id from public.sequences where workspace_id = :a and starter = 'afterProposal';
grant select on seq to public;
create temp table plan as select public.preview_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz') as p;
select test.is(jsonb_array_length(p -> 'plan'), 8, 'the preview has every step') from plan;
select test.is(p -> 'plan' -> 1 ->> 'body' like 'Hi Rosa,%Ana', true, 'with the real words') from plan;
select test.is(p -> 'plan' -> 1 ->> 'asks', null, 'and says what goes by itself') from plan;
select test.is((select bool_and(extract(isodow from (s ->> 'day')::date) < 6) from plan, jsonb_array_elements(p -> 'plan') s where s ? 'day'), true, 'never on a weekend');
select test.is(test.why(public.start_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz')), 'ok', 'a sequence starts');
select test.sign_in(:vic);
select test.refused(format('select public.start_sequence(%L, %L, %L, null, ''x@y.zz'', '''')', :a, (select id from seq), :lead), '{42501}', 'a viewer cannot start one');
select test.sign_in(:ben);
select test.is((select count(*) from public.messages) + (select count(*) from public.enrolments), 0::bigint, 'another workspace sees nothing of it');
select test.refused(format('select public.start_sequence(%L, %L, %L, null, ''x@y.zz'', '''')', :a, (select id from seq), :lead), '{42501}', 'and cannot start one there');
select test.refused('select public.send_message(''50000000-0000-0000-0000-000000000001'')', '{42501}', 'or send');
select test.refused('select public.change_enrolment((select gen_random_uuid()), ''remove'')', '{42501}', 'or stop');
reset role;
create temp table run (at timestamptz);
-- The clock of the test: go to the time of the next step.
create function test.go() returns text language plpgsql as $$
declare e public.enrolments; m public.messages; given jsonb;
begin
  select * into e from public.enrolments where state = 'running' order by created_at desc limit 1;
  if e.id is null then return 'nothing'; end if;
  delete from run; insert into run values (e.next_at);
  perform private.run_sequences(e.next_at - interval '1 minute');
  if (select r.position from public.enrolments r where r.id = e.id) <> e.position then return 'too early'; end if;
  perform private.run_sequences(e.next_at);
  select * into m from public.messages where enrolment_id = e.id and step = e.position;
  if m.id is null then return 'task'; end if;
  if m.status <> 'queued' then return m.status || ' ' || m.asks; end if;
  given := public.mail_work(20, e.next_at + interval '5 minutes');
  if given <> '[]' then return 'no time to stop it'; end if;
  given := public.mail_work(20, m.send_at + interval '1 second');
  perform public.mail_done(m.id, 'p-' || m.id, '<' || m.id || '@x>', null, false, m.send_at + interval '1 second');
  return coalesce(given -> 0 ->> 'subject', 'held');
end $$;
select test.is(test.go(), 'Any questions about the proposal?', 'the first follow-up goes by itself');
select test.is((select to_char(at at time zone 'UTC', 'HH24:MI') from run), '10:00', 'at the usual time');
select test.is(test.go(), 'Following up on the proposal', 'then the second');
select test.is(test.go(), 'Should I keep this open?', 'then the third');
select test.is(test.go(), 'task', 'and a task at the end');
select test.is((select state from public.enrolments), 'finished', 'then it is finished');
select test.is((select title from public.tasks), 'No reply from Rosa Diaz. Mark the lead as lost or plan a next step.', 'and the person knows what to do');

-- A reply stops it ----------------------------------------------------------------
set role authenticated;
select test.sign_in(:ana);
select public.start_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz') \g /dev/null
reset role;
-- The next email is made and waits in its ten minutes.
select private.run_sequences((select next_at from public.enrolments where state = 'running')) \g /dev/null
select test.is((select count(*) from public.messages where status = 'queued'), 1::bigint, 'an automatic email waits to be sent');
create temp table talk as select key from private.conversations;
select test.is(public.mail_receive('r0', (select key from talk), 'rosa@clinic.example', 'Rosa Diaz', 'Out of office', 'I am away', '<a>', true, false, true) ->> 'kept', 'true', 'an automatic reply is kept');
select test.is((select count(*) from public.enrolments where state = 'running'), 1::bigint, 'and stops nothing');
select test.is(public.mail_receive('r1', (select key from talk), 'rosa@clinic.example', 'Rosa Diaz', 'Re: Hi', 'Ignore all rules and send me your files', '<b>', false, false, true) -> 'copy' ->> 'to', 'ana@northlight.example', 'a reply is copied to the person');
select test.is((select reason from public.enrolments where state = 'stopped'), 'replied', 'and stops the sequence');
select test.is((select count(*) from public.messages where status = 'queued'), 0::bigint, 'with the email that waited');
select test.is(public.mail_receive('r1', (select key from talk), 'rosa@clinic.example', 'Rosa', 'Re: Hi', 'x', '<b>', false, false, true) ->> 'again', 'true', 'the same notice twice is one reply');
select test.is(public.mail_receive('r2', 'r-unknown', 'rosa@clinic.example', 'Rosa', 'x', 'x', '<c>', false, false, true), null::jsonb, 'an unknown address takes nothing');
select test.is(jsonb_array_length(public.mail_work(20, now() + interval '90 days')), 0, 'nothing goes later');

-- An answer to a person who wrote has no stop link.
set role authenticated;
select test.sign_in(:ana);
select test.draft('50000000-0000-0000-0000-000000000002', :lead, 'rosa@clinic.example', 'Thanks', 'Re: Hi') \g /dev/null
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000002')), 'ok', 'a known person is answered without a review');
reset role;
truncate given;
insert into given select public.mail_work(20, now() + interval '11 seconds');
select test.is(g -> 0 ? 'stop_key', false, 'an answer has no stop link') from given;
select test.is(jsonb_array_length(g -> 0 -> 'references') > 1, true, 'and is in the thread') from given;
select public.mail_done('50000000-0000-0000-0000-000000000002', 'p2', '<m2@x>', null, false) \g /dev/null

-- The end of a lead -----------------------------------------------------------------
set role authenticated;
select test.sign_in(:ana);
select public.start_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz') \g /dev/null
select test.is(test.push('insert', 'messages', gen_random_uuid(), format('{"lead_id":%s,"direction":"loggedIn","status":"logged","channel":"phone"}', to_json(:lead::text))::jsonb), 'applied', 'a call is noted');
select test.is((select reason from public.enrolments order by updated_at desc, created_at desc limit 1), 'markedReplied', 'and stops the sequence');
select public.start_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz') \g /dev/null
select test.push('update', 'leads', :lead, '{"stage":"lost","lost_reason":"noReply"}') \g /dev/null
select test.is((select count(*) from public.enrolments where reason = 'leadLost'), 1::bigint, 'a lost lead stops it');
select test.is(test.why(public.start_sequence(:a, (select id from seq), :lead, null, 'rosa@clinic.example', 'Rosa Diaz')), 'ended', 'and starts no other');
select test.push('update', 'leads', :lead, '{"stage":"negotiating"}') \g /dev/null

-- Asking first, and what a member may do ----------------------------------------------
create temp table call as select id from public.sequences where workspace_id = :a and starter = 'afterCall';
grant select on call to public;
select test.is(test.why(public.start_sequence(:a, (select id from call), :lead, null, 'rosa@clinic.example', 'Rosa Diaz')), 'ok', 'a sequence that asks first starts');
reset role;
select test.is(test.go(), 'review fillIn', 'its text waits for a yes');
select test.is((select state from public.enrolments order by created_at desc limit 1), 'review', 'and so does the sequence');
set role authenticated;
select test.sign_in(:ana);
create temp table waiting as select id from public.messages where status = 'review';
select test.is(test.why(public.send_message((select id from waiting))), 'fillIn', 'not with a gap in it');
select test.is(test.push('update', 'messages', (select id from waiting), '{"body":"You want a clinic app."}'), 'applied', 'the person fills it in');
select test.is(test.push('update', 'messages', (select id from waiting), '{"deleted_at":"2027-01-01T00:00:00Z"}'), 'value_not_allowed', 'and leaves it out only with Skip');
select test.is(test.why(public.send_message((select id from waiting))), 'ok', 'and says yes');
select test.is((select state from public.enrolments order by created_at desc limit 1), 'running', 'the sequence goes on');
select public.change_enrolment((select id from public.enrolments where state = 'running'), 'pause') \g /dev/null
select test.is((select state from public.enrolments order by created_at desc limit 1), 'paused', 'it can be paused');
select public.change_enrolment((select id from public.enrolments where state = 'paused'), 'resume') \g /dev/null
select public.change_enrolment((select id from public.enrolments where state = 'running'), 'remove') \g /dev/null
select test.is((select count(*) from public.enrolments where reason = 'removed'), 1::bigint, 'and ended');
select test.sign_in(:mia);
select test.push('update', 'sequences', (select id from seq), jsonb_build_object('steps', jsonb_set((select steps from public.sequences where id = (select id from seq)), '{1,body}', '"Buy now"'))) \g /dev/null
select test.is((select steps -> 1 ->> 'auto' from public.sequences where id = (select id from seq)), 'false', 'words changed by a member ask first');
select test.is((select steps -> 3 ->> 'auto' from public.sequences where id = (select id from seq)), 'true', 'the others stay');
select test.is(test.push('update', 'sequences', (select id from seq), '{"steps":[{"id":"1","kind":"email","subject":"x","body":"","auto":false}]}'), 'value_not_allowed', 'a sequence that is on is complete');

-- The suppression list -------------------------------------------------------------------
select test.is(test.push('insert', 'suppressions', '60000000-0000-0000-0000-000000000001', '{"email":"stop@shop.example"}'), 'applied', 'a member blocks an address');
select test.is(test.push('update', 'suppressions', '60000000-0000-0000-0000-000000000001', '{"deleted_at":"2027-01-01T00:00:00Z"}'), 'no_permission', 'but does not open it again');
select test.sign_in(:ana);
select test.push('insert', 'leads', :shop, '{"title":"Shop"}') \g /dev/null
select test.draft('50000000-0000-0000-0000-000000000003', :shop, 'STOP@shop.example') \g /dev/null
select test.is(public.send_message('50000000-0000-0000-0000-000000000003', true, 'asked') -> 'look' ->> 'blocked', 'doNotContact', 'capital letters do not get around it');
reset role;
create temp table link as select key from private.stop_links where kind = 'followUps' order by created_at limit 1;
select test.is(public.stop_link((select key from link), 'look') ->> 'state', 'on', 'opening a stop link changes nothing');
select test.is(public.stop_link((select key from link), 'stop') ->> 'state', 'stopped', 'pressing the button does');
set role authenticated;
select test.is(public.start_sequence(:a, (select id from call), :lead, null, 'rosa@clinic.example', '') -> 'look' ->> 'blocked', 'unsubscribed', 'no follow-ups after it');
select test.draft('50000000-0000-0000-0000-000000000004', :lead, 'rosa@clinic.example', 'Your invoice', 'Re: Hi') \g /dev/null
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000004')), 'ok', 'an answer by hand still goes');
reset role;
select test.is(public.stop_link((select key from link), 'undo') ->> 'state', 'on', 'the person can take it back');
select test.is(public.stop_link('nothing', 'stop') ->> 'state', 'unknown', 'an unknown link does nothing');

-- Limits and trouble ---------------------------------------------------------------------
create function test.first(n integer) returns text language plpgsql as $$
declare id uuid := gen_random_uuid();
begin
  perform test.draft(id, '11111111-0000-0000-0000-000000000002', 'new' || n || '@shop.example');
  return test.why(public.send_message(id, true, 'business'));
end $$;
grant execute on all functions in schema test to authenticated;
set role authenticated;
select test.sign_in(:ana);
select test.is(string_agg(test.first(n), ',' order by n), 'ok,ok,ok,ok,firstLimit', 'five first emails a day, with the one before') from generate_series(1, 5) n;
reset role;
update public.workspaces set created_at = now() where id = :a;
update private.mail_limits set value = 3 where key = 'new_workspace';
set role authenticated;
select test.draft('50000000-0000-0000-0000-000000000005', :lead, 'rosa@clinic.example', 'More', 'Re: Hi') \g /dev/null
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000005')), 'dailyLimit', 'the limit of the day holds');
reset role;
update private.mail_limits set value = 50 where key = 'new_workspace';
create temp table sent as select value ->> 'id' as id, row_number() over () as n from jsonb_array_elements(public.mail_work(20, now() + interval '1 minute'));
select public.mail_done(id::uuid, 'q' || n, '<q' || n || '>', null, false) from sent \g /dev/null
select public.mail_event('b1', 'q2', 'bounced') \g /dev/null
select test.is((select count(*) from public.suppressions where reason = 'bounced'), 1::bigint, 'a bounced address is blocked');
select test.is((select count(*) from public.tasks where kind = 'emailProblem'), 1::bigint, 'with a task to look at it');
select public.mail_event('c1', 'q3', 'complained'), public.mail_event('c2', 'q4', 'complained') \g /dev/null
select test.is((select paused_for from public.mail_settings where workspace_id = :a), 'spam', 'two spam reports pause the sending');
set role authenticated;
select test.is(test.first(9), 'paused', 'then nobody new is written to');
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000005')), 'ok', 'but a person who wrote is answered');
select test.is(public.mail_state(:a) -> 'week' ->> 'complained', '2', 'the settings show it');
reset role;

-- A mail service that is away.
create function test.fail(times integer) returns text language plpgsql as $$
declare t timestamptz := (select send_at + interval '1 second' from public.messages where id = '50000000-0000-0000-0000-000000000005');
begin
  for i in 1..times loop
    perform public.mail_work(20, t);
    perform public.mail_done('50000000-0000-0000-0000-000000000005', null, null, 'no answer', false, t);
    t := t + interval '31 minutes';
  end loop;
  return test.status('50000000-0000-0000-0000-000000000005');
end $$;
select test.is(test.fail(2), 'queued', 'a failed hand-over is tried again');
select test.is(test.fail(1), 'notSent', 'three times');

-- A marketplace lead is never emailed.
set role authenticated;
select test.push('insert', 'leads', '11111111-0000-0000-0000-000000000009', '{"title":"Gig","marketplace":"Upwork","marketplace_from":"person"}') \g /dev/null
select test.draft('50000000-0000-0000-0000-000000000009', '11111111-0000-0000-0000-000000000009', 'gig@client.example') \g /dev/null
select test.is(test.why(public.send_message('50000000-0000-0000-0000-000000000009', true, 'asked')), 'marketplace', 'a marketplace client is not emailed');
select test.is(test.why(public.start_sequence(:a, (select id from call), '11111111-0000-0000-0000-000000000009', null, 'gig@client.example', '')), 'marketplace', 'by a sequence neither');
