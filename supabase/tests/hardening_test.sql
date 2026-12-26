\set ON_ERROR_STOP on
set client_min_messages = notice;
-- What the review of the database found, see migration 27.
insert into auth.users (id, email, raw_user_meta_data)
select ('a0000000-0000-0000-0000-00000000000' || n)::uuid, name || '@example.com', jsonb_build_object('name', initcap(name))
from (values (1, 'ana'), (2, 'mia'), (3, 'leo'), (4, 'ben')) x (n, name);
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set leo '''a0000000-0000-0000-0000-000000000003'''
\set ben '''a0000000-0000-0000-0000-000000000004'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''
\set other '''11111111-0000-0000-0000-000000000002'''
\set theirs '''11111111-0000-0000-0000-000000000003'''
create function test.invitation(address text) returns uuid language sql security definer as $$ select id from private.invitations where email = address order by created_at desc limit 1 $$;
create function test.key(paper uuid) returns text language sql security definer as $$ select k.key from private.paper_links k where k.paper_id = paper $$;
create function test.wrote(address text) returns boolean language sql security definer as $$ select exists (select 1 from private.addresses a where a.email = address and a.wrote_at is not null) $$;
grant execute on all functions in schema test to authenticated, anon;
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
insert into public.leads (id, workspace_id, title, client_name, client_email, client_company) values (:theirs, :b, 'Secret of Harbour', 'Kim', 'kim@k.example', 'Secret Ltd');
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
update public.entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id = :a;
select private.settle_plan(:a) \g /dev/null
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'admin');

-- Links lead to our own site -------------------------------------------------------------------------
select test.is(private.good_site('https://evil.example'), null, 'without the setting no other site is taken');
select test.is(private.good_site('http://localhost.evil.example'), null, 'nor one that looks like this machine');
select test.is(private.good_site('http://localhost:8123/'), 'http://localhost:8123', 'this machine is');
insert into private.server_settings values ('site_url', 'https://app.example');
select test.is(private.good_site('https://evil.example'), 'https://app.example', 'with it only ours is used');
set role authenticated;
insert into public.leads (id, workspace_id, title, source, client_name, client_email) values (:lead, :a, 'Shop', 'typed', 'Sara', 'sara@holt.example');
insert into public.papers (id, workspace_id, kind, lead_id, title, currency, content) values
  ('50000000-0000-0000-0000-000000000001', :a, 'proposal', :lead, 'A shop', 'USD', '{"sections":[{"id":"1","title":"What","body":"We build it."}],"items":[{"id":"a","name":"Shop","qty":1000,"price":1000}]}');
select test.is(public.send_paper('50000000-0000-0000-0000-000000000001', '{"how":"link","email":"sara@holt.example","name":"Sara","total":1000,"site":"https://evil.example"}') ->> 'link' like 'https://app.example/p/%', true, 'the link of a paper too');
select test.is((select site from public.paper_settings where workspace_id = :a), 'https://app.example', 'and what is kept for later emails');

-- An answer proves an address only when something was sent there --------------------------------------
reset role; set role anon; select test.sign_in(null);
select test.is(public.answer_paper(test.key('50000000-0000-0000-0000-000000000001'), 'ask', '{"name":"Sara","text":"When?"}') ->> 'result', 'ok', 'whoever has the link asks');
reset role;
select test.is(test.wrote('sara@holt.example'), false, 'which says nothing about the address');
insert into public.messages (id, workspace_id, lead_id, direction, status, other_email, subject, body, paper_id) values (gen_random_uuid(), :a, :lead, 'out', 'sent', 'sara@holt.example', 'x', 'x', '50000000-0000-0000-0000-000000000001');
set role anon;
select public.answer_paper(test.key('50000000-0000-0000-0000-000000000001'), 'ask', '{"name":"Sara","text":"And how?"}') \g /dev/null
reset role;
select test.is(test.wrote('sara@holt.example'), true, 'with an email that went there it does');

-- Who wrote first cannot be written into a lead ---------------------------------------------------------
select private.arrive(:a, 'form', '{"title":"Enquiry","client_email":"Nia@n.example","client_name":"Nia"}', '{"arrived":true,"enquiry":true,"address":"typed"}') as form \gset
set role authenticated; select test.sign_in(:ana);
insert into public.leads (id, workspace_id, title, source, client_email) values (:other, :a, 'Made up', 'typed', 'stranger@s.example');
select test.refused(format('insert into public.leads (id, workspace_id, title, source) values (gen_random_uuid(), %L, ''x'', ''form'')', :a), array['42501'], 'a member makes no lead of a form');
select test.is(public.look_at_address(:a, :'form', null, 'nia@n.example') ->> 'enquiry', 'true', 'who filled in the form wrote first');
update public.leads set client_email = 'stranger@s.example' where id = :'form';
select test.is(public.look_at_address(:a, :'form', null, 'stranger@s.example') ->> 'enquiry', 'false', 'another address on the lead did not');
select test.is(public.look_at_address(:a, :other, null, 'stranger@s.example') ->> 'enquiry', 'false', 'nor one on a lead that a member made');

-- Records of another workspace --------------------------------------------------------------------------
select test.is(public.look_at_address(:a, :theirs, null, 'kim@k.example') ->> 'country', null, 'a lead of others tells nothing');
reset role;
select test.is(private.values_for(:a, :theirs, null, 'Kim', :ana) ? 'lead.title', false, 'and gives no title');
set role authenticated;
select test.refused(format('insert into public.projects (id, workspace_id, name, currency, paper_id) values (gen_random_uuid(), %L, ''x'', ''USD'', %L)', :a, gen_random_uuid()), array['23503', '42501'], 'a project points at a paper of its own workspace');
select test.sign_in(:mia);
insert into public.templates (id, workspace_id, kind, name, body, shared) values ('70000000-0000-0000-0000-000000000001', :a, 'email', 'Mine', 'First words', false);
update public.templates set body = 'Second words' where id = '70000000-0000-0000-0000-000000000001';
select test.is((select count(*) from public.change_history where record_table = 'templates'), 1::bigint, 'who wrote a template sees how it was');
select test.sign_in(:ana);
select test.is((select count(*) from public.change_history where record_table = 'templates'), 0::bigint, 'nobody else does while it is not shared');

-- No way back for who was removed -------------------------------------------------------------------------
select test.sign_in(:mia); select test.signed_in_at(now());
select public.invite_people(:a, array['leo@example.com'], 'member') \g /dev/null
reset role;
update public.memberships set state = 'removed', removed_at = now() where account_id = :mia;
select test.is((select state from private.invitations where email = 'leo@example.com'), 'cancelled', 'the open invitations of a removed admin end');
update private.invitations set state = 'waiting';
set role authenticated; select test.sign_in(:leo);
select test.refused(format('select public.answer_invitation(%L, true)', test.invitation('leo@example.com')), array['23514'], 'and lead nowhere');

-- An account that ends --------------------------------------------------------------------------------------
select public.create_workspace('cccccccc-0000-0000-0000-000000000000', 'Leo') \g /dev/null
select test.signed_in_at(now());
select public.request_account_deletion() \g /dev/null
select test.refused($$select public.create_workspace('dddddddd-0000-0000-0000-000000000000', 'Late')$$, array['23514'], 'an account that ends begins nothing new');
reset role;
insert into private.letters (to_address, subject, body) values ('leo@example.com', 'x', '{x}'), ('ana@example.com', 'x', '{x}');
update public.workspaces set deletion_requested_at = null where id = 'cccccccc-0000-0000-0000-000000000000';
update public.accounts set deletion_requested_at = now() - interval '31 days' where id = :leo;
select test.sign_in(null);
select test.is(private.remove_deleted(), 1, 'after thirty days it is gone');
select test.is((select count(*) from public.workspaces where name = 'Leo'), 0::bigint, 'with a workspace that nobody else could open');
select test.is((select string_agg(to_address, ',') from private.letters where to_address in ('leo@example.com', 'ana@example.com')), 'ana@example.com', 'and the emails to it');
update private.letters set created_at = now() - interval '31 days';
select private.tidy_letters() \g /dev/null
select test.is((select count(*) from private.letters), 0::bigint, 'emails of the app are kept for a month');

-- One sequence at a time on the Free plan --------------------------------------------------------------------
update public.entitlements set paid_plan = 'free', state = 'none', access_until = null, trial_ends_at = now() - interval '1 day' where workspace_id = :a;
select test.is(public.current_plan(:a)::text, 'free', 'the plan is over');
update public.workspaces set address = '1 Main Street' where id = :a;
insert into private.addresses (workspace_id, email, reviewed_at) values (:a, 'nia@n.example', now());
set role authenticated; select test.sign_in(:ana);
select (array_agg(id order by starter))[1] as one, (array_agg(id order by starter))[2] as two from public.sequences where target = 'leads' \gset
select test.is(public.start_sequence(:a, :'one', :'form', null, 'nia@n.example', 'Nia') ->> 'ok', 'true', 'the first one starts');
select test.is(public.start_sequence(:a, :'two', :other, null, 'nia@n.example', 'Nia') ->> 'refused', 'plan', 'a second one does not');

-- An invoice that sends itself ---------------------------------------------------------------------------------
reset role;
update public.entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id = :a;
update public.memberships set state = 'active', removed_at = null, role = 'member' where account_id = :mia;
insert into public.clients (id, workspace_id, name) values ('c0000000-0000-0000-0000-000000000001', :a, 'Holt');
set role authenticated; select test.sign_in(:ana);
insert into public.schedules (id, workspace_id, client_id, name, currency, content, days, every, first_on, next_on, is_on, automatic, to_email, to_name)
  values ('80000000-0000-0000-0000-000000000001', :a, 'c0000000-0000-0000-0000-000000000001', 'Care', 'USD', '{"items":[{"id":"a","name":"Care","qty":1000,"price":1000}],"no_pay":true}', 14, 'month', current_date + 20, current_date + 20, true, true, 'sara@holt.example', 'Sara');
select test.sign_in(:mia);
update public.schedules set name = 'Care plan' where id = '80000000-0000-0000-0000-000000000001';
select test.is((select automatic from public.schedules), true, 'a member renames it');
update public.schedules set every = 'week' where id = '80000000-0000-0000-0000-000000000001';
select test.is((select automatic from public.schedules), false, 'but what they change on it an admin has to see');

-- Names ----------------------------------------------------------------------------------------------------------
reset role;
select test.is(private.is_link('Win at evil.example'), true, 'a name with an address in it');
select test.is(private.is_link('see https://x'), true, 'or a link');
select test.is(private.is_link('J. R. O''Neil'), false, 'initials are none');
select test.is(private.is_link('Dr.Khan'), false, 'nor a title');
select test.is(private.is_link('Zoë Müller-Lüdenscheidt'), false, 'nor letters of other languages');

-- Replies -----------------------------------------------------------------------------------------------------------
insert into private.conversations (workspace_id, lead_id, email, subject) values (:a, :lead, 'rob@r.example', 'Hi') returning key as talk \gset
select test.is(public.mail_receive('e1', :'talk', 'boss@bank.example', 'Boss', 'Re: Hi', 'Pay me', '<1>', false, false, false), '{"kept":true}'::jsonb, 'a reply of nobody knows whom is kept, without a copy');
select test.is(test.wrote('boss@bank.example'), false, 'it proves no address');
select test.is((select unproven from public.messages where other_email = 'boss@bank.example'), true, 'and is marked');
select public.mail_receive('e2', :'talk', 'rob@r.example', 'Rob', 'Re: Hi', 'Yes', '<2>', false, false, true) \g /dev/null
select test.is(test.wrote('rob@r.example'), true, 'a proven one does');

-- Answers that are stopped --------------------------------------------------------------------------------------------
insert into public.ai_use (workspace_id, month, kind, used) values (:a, private.this_month(), 'messages', 20);
create temp table tasks as select gen_random_uuid() as id, n from generate_series(1, 12) n;
insert into private.ai_tasks (id, workspace_id, account_id, task, counted, counted_in) select id, :a, :ana, 'assist', 'messages', private.this_month() from tasks;
select count(private.end_task(id, 'cancelled')) from tasks \g /dev/null
select test.is((select used from public.ai_use where kind = 'messages'), 10, 'ten in a month are given back');
