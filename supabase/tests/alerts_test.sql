\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email, raw_user_meta_data)
select ('a0000000-0000-0000-0000-00000000000' || n)::uuid, name || '@example.com', jsonb_build_object('name', initcap(name))
from (values (1, 'ana'), (2, 'mia'), (4, 'ben')) x (n, name);
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set ben '''a0000000-0000-0000-0000-000000000004'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''cccccccc-0000-0000-0000-000000000001'''
create table test.kept (name text primary key, value text);
create function test.keep(n text, v text) returns void language sql security definer as $$ insert into test.kept values (n, v) on conflict (name) do update set value = excluded.value $$;
create function test.kept(n text) returns text language sql security definer as $$ select value from test.kept where name = n $$;
create function test.alerts(person uuid, ch text) returns bigint language sql security definer as $$ select count(*) from private.alerts where account_id = person and channel = ch $$;
grant execute on all functions in schema test to authenticated, anon;
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
update public.workspaces set time_zone = 'UTC';
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :mia, 'member', 'active');
delete from private.alerts; delete from public.notices; delete from private.letters;

-- What may be stored
set role authenticated;
select test.sign_in(:ana);
update public.accounts set alerts = '{"push":{"lead":false},"quiet":{"on":false,"from":"22:00","to":"07:00","days":[1,2],"still":["hot"]},"digest":{"on":true,"at":"09:30","weekdays":true},"weekly":true}' where id = :ana;
select test.is((select alerts #>> '{digest,at}' from public.accounts where id = :ana), '09:30', 'a person stores their choices');
select test.refused(format('update public.accounts set alerts = %L where id = %L', '{"quiet":{"from":"07:00","to":"07:00"}}', :ana), array['23514'], 'quiet hours need a start and another end');
select test.refused(format('update public.accounts set alerts = %L where id = %L', '{"push":{"lead":"yes"}}', :ana), array['23514'], 'a choice is on or off');
select test.refused(format('update public.accounts set alerts = %L where id = %L', '{"else":1}', :ana), array['23514'], 'nothing else is stored');
update public.accounts set alerts = '{}' where id = :ana;

-- Devices
select test.is(public.change_alerts('device', null, '{"kind":"web","address":"https://169.254.169.254/x","p256dh":"k","auth":"a"}') ->> 'refused', 'address', 'only the push service of a browser');
select test.is(public.change_alerts('device', null, '{"kind":"web","address":"https://fcm.googleapis.com@evil.example/x","p256dh":"k","auth":"a"}') ->> 'refused', 'address', 'not a name in front of another');
select test.is(public.change_alerts('device', null, '{"kind":"web","address":"https://evil.example/fcm.googleapis.com/","p256dh":"k","auth":"a"}') ->> 'refused', 'address', 'nor behind it');
select test.keep('device', public.change_alerts('device', null, '{"kind":"web","address":"https://fcm.googleapis.com/fcm/send/1","p256dh":"k","auth":"a","name":"Chrome"}') ->> 'id');
select test.is(jsonb_array_length(public.my_alerts(:a) -> 'devices'), 1, 'the device is listed');
select test.is(public.my_alerts(:a) #> '{devices,0}' ? 'address', false, 'without its address');
select test.sign_in(:ben);
select test.is(jsonb_array_length(public.my_alerts(:a) -> 'devices'), 0, 'nobody else sees it');
select public.change_alerts('forget', test.kept('device')::uuid) \g /dev/null
select public.change_alerts('details', test.kept('device')::uuid, '{"on":true}') \g /dev/null
select test.sign_in(:ana);
select test.is(public.my_alerts(:a) #>> '{devices,0,details}', 'false', 'nor changes it');
select test.is(public.change_alerts('code', null, jsonb_build_object('workspace', :b, 'channel', 'slack')) ->> 'refused', 'role', 'no chat for a foreign workspace');
select test.keep('code', public.change_alerts('code', null, jsonb_build_object('workspace', :a, 'channel', 'slack')) ->> 'code');
select test.is(public.take_chat_code(test.kept('code')), true, 'the code is hers');
select test.sign_in(:ben);
select test.is(public.take_chat_code(test.kept('code')), false, 'and nobody else can use it');
select test.refused($$select public.connect_chat('x', 'slack', 'y', 'z')$$, array['42501'], 'only the server connects a chat');
select test.refused($$select public.alert_work()$$, array['42501'], 'only the server takes alerts');
select test.refused($$select public.mail_choice('x')$$, array['42501'], 'only the server reads a link');
select test.refused($$select * from private.push_devices$$, array['42501'], 'devices are not readable');
reset role;
select test.is(public.connect_chat(test.kept('code'), 'slack', 'https://hooks.slack.com/services/T/B/x', '#leads'), 'ok', 'the chat is connected');
select test.is(public.connect_chat(test.kept('code'), 'slack', 'https://hooks.slack.com/services/T/B/x', '#leads'), 'unknown', 'a code works once');
select test.is((select count(*) from private.alerts), 0::bigint, 'and nothing was sent yet');

-- One event on every channel
insert into public.leads (id, workspace_id, title, stage) values (:lead, :a, 'Shop for Dana', 'fresh');
select private.tell_one(:a, :ana, 'replied', 'Dana Ortiz', :lead);
select test.is(array[test.alerts(:ana, 'push'), test.alerts(:ana, 'slack'), test.alerts(:ana, 'email'), test.alerts(:mia, 'push')], array[1, 1, 1, 0]::bigint[], 'a reply goes to push, chat and email');
select test.keep('work', public.alert_work()::text);
select test.is(jsonb_array_length(test.kept('work')::jsonb), 2, 'the server gets push and chat');
select test.is(test.kept('work') like '%Dana%', false, 'without the name of the client');
select test.is(test.kept('work')::jsonb #>> '{0,path}', '/leads/cccccccc-0000-0000-0000-000000000001', 'with the way to the lead');
select test.is((select subject || '|' || body[1] from private.letters order by created_at desc limit 1), 'A client replied|Dana Ortiz replied', 'the subject of the email is private, its text is not');
select test.is((select footer #>> '{0,path}' from private.letters limit 1) like '/emails/%', true, 'and it can be stopped');
select test.is(jsonb_array_length(public.alert_work()), 0, 'work is given out once');
select public.alert_done((test.kept('work')::jsonb #>> '{0,id}')::uuid);
select public.alert_done((test.kept('work')::jsonb #>> '{1,id}')::uuid, 'status 500');
select test.is(jsonb_array_length(public.alert_work(50, now() + interval '2 minutes')), 1, 'what failed is tried again');
select test.is(jsonb_array_length(public.alert_work(50, now() + interval '10 minutes')), 1, 'three times');
select test.is(jsonb_array_length(public.alert_work(50, now() + interval '30 minutes')), 0, 'and no more');

-- Details, when wanted
update private.push_devices set details = true;
delete from private.alerts;
select private.tell_one(:a, :ana, 'replied', 'Dana Ortiz', :lead);
select test.is((select string_agg(x ->> 'text', '|' order by x ->> 'channel') from jsonb_array_elements(public.alert_work()) x), 'Dana Ortiz replied|A client replied', 'a device shows names only when its owner wants that');

update private.push_devices set details = false;

-- Choices
delete from private.alerts;
update public.accounts set alerts = '{"push":{"replied":false,"opened":true},"chat":{"replied":false},"email":{"replied":false}}' where id = :ana;
select private.tell_one(:a, :ana, 'replied', 'Dana', :lead);
select test.is((select count(*) from private.alerts), 0::bigint, 'what is off is not sent');
select test.is((select count(*) from public.notices where account_id = :ana and kind = 'replied'), 3::bigint, 'the list in the app has it all the same');
select private.tell_one(:a, :ana, 'document', 'Opened: PRO-1 Dana', :lead);
select test.is((select string_agg(channel || short, ',') from private.alerts), 'pushA document was opened', 'what is on is sent');
update public.accounts set alerts = '{"push":{"security":false},"email":{"security":false}}' where id = :ana;
delete from private.alerts;
select private.tell_one(:a, :ana, 'team', 'keyMade:Zapier');
select test.is((select count(*) from private.alerts), 2::bigint, 'security cannot be switched off');

-- Bursts
update public.accounts set alerts = '{}' where id = :ana;
delete from private.alerts;
select private.tell_one(:a, :ana, 'bounced', 'x' || n) from generate_series(1, 7) n;
select test.is((select count(*) from private.alerts), 4::bigint, 'three come alone, the rest as one');
select test.is(jsonb_array_length(public.alert_work()), 3, 'the rest waits');
update private.alerts set sent_at = now() where tries > 0;
select test.is(public.alert_work(50, now() + interval '11 minutes') -> 0 ->> 'text', '4 emails that did not arrive in the last minutes', 'and has their number');

-- Quiet hours
select test.is(private.quiet_until('{"quiet":{"on":true}}', 'UTC', '2027-01-04 23:00+00'), '2027-01-05 07:00+00'::timestamptz, 'quiet in the evening');
select test.is(private.quiet_until('{"quiet":{"on":true}}', 'UTC', '2027-01-05 06:59+00'), '2027-01-05 07:00+00'::timestamptz, 'and in the morning');
select test.is(private.quiet_until('{"quiet":{"on":true}}', 'UTC', '2027-01-05 07:00+00'), null, 'not at the end');
select test.is(private.quiet_until('{"quiet":{"on":true}}', 'Asia/Karachi', '2027-01-04 18:00+00'), '2027-01-05 02:00+00'::timestamptz, 'in the zone of the person');
select test.is(private.quiet_until('{"quiet":{"on":true,"days":[1]}}', 'UTC', '2027-01-05 06:00+00'), '2027-01-05 07:00+00'::timestamptz, 'the night of Monday ends on Tuesday');
select test.is(private.quiet_until('{"quiet":{"on":true,"days":[1]}}', 'UTC', '2027-01-05 23:00+00'), null, 'the night of Tuesday is not quiet');
select test.is(private.quiet_until('{"quiet":{"on":true,"from":"12:00","to":"13:00"}}', 'UTC', '2027-01-05 12:30+00'), '2027-01-05 13:00+00'::timestamptz, 'quiet at noon');
select test.is(private.quiet_until('{}', 'UTC', '2027-01-05 23:00+00'), null, 'off at the start');
delete from private.alerts; delete from public.notices; delete from private.letters;
update public.accounts set time_zone = 'UTC', alerts = jsonb_build_object('quiet', jsonb_build_object('on', true, 'from', to_char(now() at time zone 'UTC' - interval '1 hour', 'HH24:MI'), 'to', to_char(now() at time zone 'UTC' + interval '2 hours', 'HH24:MI'), 'still', '["bounced"]'::jsonb)) where id = :ana;
select private.tell_one(:a, :ana, 'lead', 'board:One', :lead), private.tell_one(:a, :ana, 'lead', 'board:Two', :lead), private.tell_one(:a, :ana, 'replied', 'Dana', :lead);
select private.tell_one(:a, :ana, 'bounced', 'Dana', :lead);
select test.is((select string_agg(x ->> 'kind', ',') from jsonb_array_elements(public.alert_work()) x), 'bounced', 'only what may still be told comes through');
select test.is((select count(*) from private.letters), 1::bigint, 'emails do not wait');
update private.alerts set sent_at = now() where tries > 0;
select test.is((select string_agg(x ->> 'text', '|' order by x ->> 'channel') from jsonb_array_elements(public.alert_work(50, now() + interval '3 hours')) x where x ->> 'channel' = 'push'), 'While quiet hours were on: 2 new leads, 1 client reply.', 'one summary at the end');

-- Hot leads
update public.accounts set alerts = '{}' where id = :ana;
delete from private.alerts; delete from public.notices;
update public.leads set arrived = true where id = :lead;
insert into private.unread (lead_id, workspace_id) values (:lead, :a);
select private.tell(:a, 'lead', 'new:Shop for Dana', :lead, null);
select test.is(jsonb_array_length(public.alert_work()), 0, 'a new lead waits until it is read');
select public.intake_done(:lead, '{}', 85);
select test.is((select string_agg(distinct x ->> 'text', '|') from jsonb_array_elements(public.alert_work()) x), 'A hot lead just arrived', 'and is told once, as hot');
select test.is((select count(*) from public.notices where account_id = :ana), 1::bigint, 'with one line in the list');

-- Two people, one channel in Slack
delete from private.alerts; delete from public.notices;
insert into private.chats (workspace_id, account_id, channel, address, name) values (:a, :mia, 'slack', 'https://hooks.slack.com/services/T/B/x', '#leads');
select private.tell(:a, 'replied', 'Dana', :lead, null);
select test.is((select count(*) from private.alerts where channel = 'slack'), 1::bigint, 'one channel gets one post');

-- A chat that is gone
select test.keep('slack', (select id::text from private.alerts where channel = 'slack'));
update private.alerts set tries = 1 where id = test.kept('slack')::uuid;
select public.alert_done(test.kept('slack')::uuid, 'no_service', true);
select test.is((select count(*) from private.chats where problem is null), 1::bigint, 'a chat that is gone is marked');
select test.is((select count(*) from public.notices where words = 'chatStopped:Slack'), 1::bigint, 'and its owner is told');
update public.memberships set state = 'removed' where account_id = :mia;
select test.is((select count(*) from private.chats where account_id = :mia), 0::bigint, 'who leaves gets no more alerts');

-- The digest
delete from private.alerts; delete from private.letters; delete from private.digests;
update public.accounts set time_zone = 'UTC' where id in (:ana, :ben);
insert into public.tasks (id, workspace_id, title, due_on) values (gen_random_uuid(), :a, 'Call Dana', '2027-03-02');
select test.is(private.run_digests('2027-03-02 07:59+00'), 0, 'not before its time');
select test.is(private.run_digests('2027-03-02 08:01+00'), 1, 'one digest, and none for a person with nothing to do');
select test.is((select subject from private.letters), 'Your Tapish day, 2 March 2027', 'with the day');
select test.is((select body[1] from private.letters), 'Follow-ups and tasks due (1): Call Dana', 'and what is due');
select test.is(private.run_digests('2027-03-02 08:06+00'), 0, 'once a day');
select test.is(private.run_digests('2027-03-03 12:00+00'), 0, 'not hours too late');
update public.accounts set alerts = '{"digest":{"weekdays":true}}' where id = :ana;
select test.is(private.run_digests('2027-03-06 08:01+00'), 0, 'not on a Saturday, when asked');
update public.accounts set alerts = '{"digest":{"on":false}}' where id = :ana;
select test.is(private.run_digests('2027-03-09 08:01+00'), 0, 'not when it is off');

-- The weekly summary
delete from private.letters;
update public.leads set created_at = '2027-03-10' where id = :lead;
select test.is(private.run_digests('2027-03-15 08:01+00'), 1, 'on Monday there is a summary');
select test.is((select body[2] from private.letters), 'New leads: 1', 'of the week before');
select test.is(private.run_digests('2027-03-15 08:06+00'), 0, 'once');

-- The link in an email
select test.keep('link', (select choice from private.letters));
select test.is(public.mail_choice('nothing') ->> 'state', 'unknown', 'a made-up link does nothing');
select test.is(public.mail_choice(test.kept('link')) ->> 'address', 'a•••@example.com', 'the address is hidden');
select test.is(public.mail_choice(test.kept('link'), '{"kind":false}') ->> 'on', 'false', 'the weekly summary stops');
select test.is((select alerts ->> 'weekly' from public.accounts where id = :ana), 'false', 'as in the settings');
select public.mail_choice(test.kept('link'), '{"all":false}') \g /dev/null
select test.is(private.wants_alert((select alerts from public.accounts where id = :ana), 'replied', 'email'), false, 'all optional emails stop');
select test.is(private.wants_alert((select alerts from public.accounts where id = :ana), 'security', 'email'), true, 'the ones about security do not');
select test.is(public.mail_choice(test.kept('link'), '{"all":true}') ->> 'all', 'true', 'and they come back');
update private.mail_choices set created_at = now() - interval '61 days';
select test.is(public.mail_choice(test.kept('link'), '{"all":false}') ->> 'state', 'expired', 'an old link does nothing');

-- A test
set role authenticated;
select test.sign_in(:ana);
reset role;
delete from private.alerts;
select public.change_alerts('test', null, jsonb_build_object('workspace', :a)) \g /dev/null
select test.is((select string_agg(channel, ',' order by channel) from private.alerts), 'email,push', 'a test goes to what is connected');
select public.change_alerts('test', null, jsonb_build_object('workspace', :a)) \g /dev/null
select test.is((select count(*) from private.alerts), 2::bigint, 'not twice at once');
