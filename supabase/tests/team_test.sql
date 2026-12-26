\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, email, raw_user_meta_data)
select ('a0000000-0000-0000-0000-00000000000' || n)::uuid, name || '@example.com', jsonb_build_object('name', initcap(name))
from (values (1, 'ana'), (2, 'mia'), (3, 'leo'), (4, 'ben'), (5, 'eva')) x (n, name);
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set leo '''a0000000-0000-0000-0000-000000000003'''
\set ben '''a0000000-0000-0000-0000-000000000004'''
\set eva '''a0000000-0000-0000-0000-000000000005'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
create function test.invitation(address text) returns uuid language sql security definer as $$ select id from private.invitations where email = address order by created_at desc limit 1 $$;
create function test.key(address text) returns text language sql security definer as $$ select key from private.invitations where email = address order by created_at desc limit 1 $$;
create function test.letters(like_this text) returns bigint language sql security definer as $$ select count(*) from private.letters where subject like like_this $$;
create function test.told(person uuid, like_this text) returns bigint language sql security definer as $$ select count(*) from public.notices where account_id = person and kind = 'team' and words like like_this $$;
create function test.role(person uuid) returns text language sql security definer as $$ select role || ' ' || state from public.memberships where account_id = person and workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000' $$;
create function test.older(more interval) returns void language sql security definer as $$ update private.invitations set sent_at = sent_at - more, ends_at = ends_at - more $$;
grant execute on all functions in schema test to authenticated, anon;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null

-- The plan
select test.refused(format('select public.invite_people(%L, array[%L], %L)', :a, 'mia@example.com', 'member'), array['23514'], 'without the Team plan nobody is invited');
reset role;
update public.entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id = :a;
select private.settle_plan(:a) \g /dev/null
set role authenticated;
select test.refused(format('select public.team_state(%L)', :b), array['42501'], 'the team of another workspace is closed');
select test.refused(format('select public.invite_people(%L, array[%L], %L)', :b, 'x@example.com', 'member'), array['42501'], 'and nobody is invited to it');

-- Inviting
select test.is(public.invite_people(:a, array['MIA@example.com ', 'mia@example.com', 'nonsense', 'ana@example.com'], 'member', 'Hello. See https://x.example'),
  '{"mia@example.com": "sent", "nonsense": "not_an_address", "ana@example.com": "yours"}'::jsonb, 'each address gets its answer, a double one goes once');
select test.is(test.letters('Ana invited you to Northlight on Tapish'), 1::bigint, 'one email goes');
select test.is(public.invite_people(:a, array['mia@example.com'], 'member'), '{"mia@example.com": "invited"}'::jsonb, 'nobody is invited twice');
select test.is((public.team_state(:a) ->> 'used')::int, 2, 'an invitation holds a seat');
select test.is((public.billing_state(:a) -> 'used' ->> 'people')::int, 2, 'on the plan screen too');
select test.refused(format('select public.invite_people(%L, array[%L], %L)', :a, 'leo@example.com', 'admin'), array['42501'], 'an Admin needs a fresh sign-in');
select test.refused(format('select public.invite_people(%L, array[%L], %L)', :a, 'leo@example.com', 'owner'), array['23514'], 'nobody is invited as an owner');
select test.refused(format('select public.invite_people(%L, array[%L,%L,%L,%L], %L)', :a, 'a@x.io', 'b@x.io', 'c@x.io', 'd@x.io', 'member'), array['23514'], 'not more people than seats');
select test.refused(format('select public.change_invitation(%L, %L)', test.invitation('mia@example.com'), 'again'), array['23514'], 'sent again only after an hour');
select test.older('2 hours') \g /dev/null
select public.change_invitation(test.invitation('mia@example.com'), 'again') \g /dev/null
select test.is(test.letters('Ana invited you to Northlight on Tapish'), 2::bigint, 'then it goes again');
select test.refused('select * from private.invitations', array['42501'], 'the keys cannot be read');

-- The invited person
reset role; set role anon; select test.sign_in(null);
select test.is(public.see_invitation(test.key('mia@example.com')) ->> 'workspace', 'Northlight', 'the page opens without an account');
select test.is(public.see_invitation('no') ->> 'state', 'broken', 'a wrong key shows nothing');
select test.refused(format('select public.team_state(%L)', :a), array['42501'], 'a stranger sees no team');
reset role; set role authenticated;
select test.sign_in(:ben);
select test.is(public.see_invitation(test.key('mia@example.com')) ->> 'email', 'm***@example.com', 'somebody else sees a hidden address');
select test.is(public.see_invitation(test.key('mia@example.com')) ->> 'workspace_id', null, 'and no id');
select test.refused(format('select public.answer_invitation(%L, true)', test.invitation('mia@example.com')), array['42501'], 'and cannot join with it');
select test.refused(format('select public.change_invitation(%L, %L)', test.invitation('mia@example.com'), 'cancel'), array['42501'], 'or cancel it');
select test.sign_in(:mia);
select test.is(jsonb_array_length(public.my_invitations()), 1, 'the invited person finds it in the app');
select test.older('8 days') \g /dev/null
select test.refused(format('select public.answer_invitation(%L, true)', test.invitation('mia@example.com')), array['23514'], 'after 7 days it is over');
select test.older('-8 days') \g /dev/null
select test.is(public.answer_invitation(test.invitation('mia@example.com'), true), :a::uuid, 'joining brings the workspace');
select test.refused(format('select public.answer_invitation(%L, true)', test.invitation('mia@example.com')), array['23514'], 'it works once');
select test.is(test.role(:mia), 'member active', 'with the invited role');
select test.is(test.told(:ana, 'joined:Mia'), 1::bigint, 'the inviter is told once');
select test.is(public.team_state(:a) -> 'welcome' ->> 'by', 'Ana', 'a welcome waits');
select public.close_welcome(:a) \g /dev/null
select test.is(public.team_state(:a) ->> 'welcome', null, 'until it is closed');
select test.is(public.team_state(:a) -> 'people' -> 0 ->> 'email', null, 'a Member sees no addresses');
select test.is(public.team_state(:a) -> 'invitations', '[]'::jsonb, 'and no invitations');
select test.is(jsonb_array_length(public.my_workspaces()), 1, 'the list of workspaces has it');

-- What a Member may not do
select test.refused(format('select public.invite_people(%L, array[%L], %L)', :a, 'x@example.com', 'member'), array['42501'], 'a Member invites nobody');
select test.refused(format('select public.change_role(%L, %L, %L)', :a, :mia, 'admin'), array['42501'], 'or raises their role');
select test.refused(format('select public.remove_person(%L, %L)', :a, :ana), array['42501'], 'or removes the owner');
select test.refused(format('select public.ask_ownership(%L, %L)', :a, :mia), array['42501'], 'or takes the workspace');
select test.refused($$update public.memberships set role = 'owner'$$, array['42501'], 'the record itself is closed');

-- Stopping invitations
select test.sign_in(:ana);
select public.invite_people(:a, array['eva@example.com'], 'member') \g /dev/null
reset role; set role anon; select test.sign_in(null);
select test.is(public.stop_invitations(test.key('eva@example.com'), false), true, 'the link stops invitations without signing in');
reset role; set role authenticated; select test.sign_in(:ana);
select test.is(public.invite_people(:a, array['eva@example.com'], 'member'), '{"eva@example.com": "stopped"}'::jsonb, 'then no email goes');
select test.is((public.team_state(:a) ->> 'used')::int, 2, 'and the seat is free');

-- Who a lead belongs to
insert into public.leads (id, workspace_id, title, assigned_to) values ('11111111-0000-0000-0000-000000000001', :a, 'Shop app', :mia), ('11111111-0000-0000-0000-000000000002', :a, 'Site', null);
insert into public.tasks (id, workspace_id, title, assigned_to) values ('22222222-0000-0000-0000-000000000001', :a, 'Call', :mia);
select test.is(test.told(:mia, 'lead:Shop app'), 1::bigint, 'a person hears about their lead');
select test.is(test.told(:mia, 'task:Call'), 1::bigint, 'and their task');
select test.refused(format('update public.leads set assigned_to = %L', :ben), array['23514'], 'nobody from outside gets a lead');
reset role;
select private.tell(:a, 'replied', 'Hi', '11111111-0000-0000-0000-000000000001', null) \g /dev/null
select private.tell(:a, 'replied', 'Hi', '11111111-0000-0000-0000-000000000002', null) \g /dev/null
select test.is((select count(*) from public.notices where kind = 'replied' and account_id = :ana), 1::bigint, 'the owner hears about free leads only');
select test.is((select count(*) from public.notices where kind = 'replied' and account_id = :mia), 2::bigint, 'the person about theirs and free ones');
set session_replication_role = replica;
insert into public.booking_pages (workspace_id, account_id, slug, is_on, time_zone) values (:a, :mia, 'mia-calls', true, 'UTC');
set session_replication_role = origin;
insert into public.senders (workspace_id, account_id) values (:a, :mia);
insert into public.enrolments (id, workspace_id, name, lead_id, email, person, sender_id, steps, base_day, time_zone, send_at)
  values ('33333333-0000-0000-0000-000000000001', :a, 'After a call', '11111111-0000-0000-0000-000000000001', 'x@y.example', 'X', :mia, '[]', current_date, 'UTC', '09:00');
set role authenticated;

-- Roles
select test.refused(format('select public.change_role(%L, %L, %L)', :a, :mia, 'admin'), array['42501'], 'making an Admin needs a fresh sign-in');
select test.signed_in_at(now()) \g /dev/null
select public.change_role(:a, :mia, 'admin') \g /dev/null
select test.is(test.role(:mia), 'admin active', 'then it works');
select test.is(test.told(:mia, 'role:admin'), 1::bigint, 'and the person is told');
select test.refused(format('select public.change_role(%L, %L, %L)', :a, :ana, 'member'), array['23514'], 'the role of the owner stays');

-- A new owner
select public.ask_ownership(:a, :mia) \g /dev/null
select test.refused(format('select public.ask_ownership(%L, %L)', :a, :mia), array['23514'], 'one at a time');
select test.is(public.team_state(:a) -> 'owner_ask' ->> 'to', :mia, 'it waits');
select test.sign_in(:mia);
select public.answer_ownership(:a, false) \g /dev/null
select test.is(test.role(:ana), 'owner active', 'a no changes nothing');
select test.sign_in(:ana); select test.signed_in_at(now()) \g /dev/null
select public.ask_ownership(:a, :mia) \g /dev/null
select test.refused(format('select public.answer_ownership(%L, true)', :a), array['42501'], 'only the asked person answers');
select test.sign_in(:mia);
select public.answer_ownership(:a, true) \g /dev/null
select test.is(test.role(:mia), 'owner active', 'a yes makes the owner');
select test.is(test.role(:ana), 'admin active', 'and the old one an Admin');
select test.is(test.letters('Northlight has a new owner'), 2::bigint, 'both get an email');
select test.refused(format('select public.leave_workspace(%L)', :a), array['42501'], 'the owner cannot leave');
select test.signed_in_at(now()) \g /dev/null
select public.ask_ownership(:a, :ana) \g /dev/null
select test.sign_in(:ana);
select public.answer_ownership(:a, true) \g /dev/null

-- Removing
select test.refused(format('select public.remove_person(%L, %L, %L)', :a, :mia, :ben), array['23514'], 'work goes to people of the workspace only');
select public.remove_person(:a, :mia, :ana) \g /dev/null
select test.is(test.role(:mia), 'admin removed', 'the person is out');
select test.is((select assigned_to from public.leads where title = 'Shop app'), :ana::uuid, 'the open lead has a new person');
select test.is((select assigned_to from public.tasks where title = 'Call'), :ana::uuid, 'the open task too');
select test.is((select state || ' ' || (sender_id = :ana) from public.enrolments), 'paused true', 'the sequence waits for a look');
select test.is(test.letters('You were removed from Northlight'), 1::bigint, 'the person gets an email');
select test.is(public.team_state(:a) -> 'former' ->> :mia, 'Mia', 'the name stays for old records');
reset role;
select test.is((select is_on from public.booking_pages), false, 'the booking page is off');
select test.is((select count(*) from public.senders), 0::bigint, 'the signature is gone');
set role authenticated;
select test.sign_in(:mia);
select test.is((select count(*) from public.leads), 0::bigint, 'nothing can be read any more');
select test.refused(format('select public.pull_changes(%L, %L, 0)', :a, 'leads'), array['42501'], 'and nothing is synced');

-- Leaving, and the end of the plan
select test.sign_in(:ana);
select public.invite_people(:a, array['leo@example.com', 'mia@example.com'], 'member') \g /dev/null
select test.sign_in(:leo); select public.answer_invitation(test.invitation('leo@example.com'), true) \g /dev/null
update public.leads set assigned_to = :leo where title = 'Site';
select public.leave_workspace(:a) \g /dev/null
select test.sign_in(:ana);
select test.is((select assigned_to from public.leads where title = 'Site'), :ana::uuid, 'who leaves hands over to the owner');
select test.is(test.told(:ana, 'left:Leo'), 1::bigint, 'the owner is told');
reset role;
update public.entitlements set paid_plan = 'pro' where workspace_id = :a;
select private.settle_plan(:a) \g /dev/null
set role authenticated;
select test.is(public.team_state(:a) -> 'invitations', '[]'::jsonb, 'off the Team plan the invitations end');
reset role; set role anon; select test.sign_in(null);
select test.is(public.see_invitation(test.key('mia@example.com')) ->> 'state', 'cancelled', 'and the page says so');
reset role;
