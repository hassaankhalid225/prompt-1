\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}'),
  ('c0000000-0000-0000-0000-000000000001', 'cy@northlight.example', '{"name":"Cy"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set cy '''c0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set chat '''11111111-0000-0000-0000-000000000001'''
\set m1 '''22222222-0000-0000-0000-000000000001'''
\set m2 '''22222222-0000-0000-0000-000000000002'''
\set m3 '''22222222-0000-0000-0000-000000000003'''
\set answer '''33333333-0000-0000-0000-000000000001'''
\set card '''44444444-0000-0000-0000-000000000001'''
\set lead '''55555555-0000-0000-0000-000000000001'''
\set lead2 '''55555555-0000-0000-0000-000000000002'''
grant execute on all functions in schema test to authenticated, anon;
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
insert into public.leads (id, workspace_id, title, source, client_email) values (:lead, :a, 'Site', 'typed', 'x@y.example');
insert into public.leads (id, workspace_id, title, source, description) values (:lead2, :a, 'App', 'typed', 'Please do not use AI for this.');
reset role;
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :cy, 'viewer', 'active');
set role authenticated;

-- Permission
select test.sign_in(:ana);
update public.workspaces set ai_help = false where id = :a;
select test.is(public.assistant_start(:a, :chat, :m1, 'Hello') ->> 'refused', 'off_workspace', 'off in the workspace');
update public.workspaces set ai_help = true where id = :a;
update public.accounts set ai_help = false;
select test.is(public.assistant_start(:a, :chat, :m1, 'Hello') ->> 'refused', 'off_person', 'off for the person');
update public.accounts set ai_help = true;
select test.is(public.assistant_start(:b, :chat, :m1, 'Hello') ->> 'refused', 'no_permission', 'not in another workspace');
select test.is(public.assistant_start(:a, :chat, :m1, repeat('x', 2001)) ->> 'refused', 'too_long', 'not longer than 2,000');

-- A message
select public.assistant_start(:a, :chat, :m1, '  What  is   due? ') as started \gset
select test.is((:'started'::jsonb ->> 'role') || (:'started'::jsonb ->> 'history'), 'owner[]', 'the server learns who asks');
select :'started'::jsonb ->> 'task' as task \gset
select test.is((select title from public.chats), 'What is due?', 'the conversation has the first words as its title');
select test.is((select used from public.ai_use where kind = 'messages'), 1, 'one message is counted');
select test.is(public.assistant_start(:a, :chat, :m2, 'More') ->> 'refused', 'busy', 'one answer at a time');
select test.refused($$select public.assistant_keep(gen_random_uuid(), '{}')$$, array['42501'], 'a person cannot write the work');
select test.refused($$select public.assistant_finish(gen_random_uuid(), '{}')$$, array['42501'], 'nor an answer');
reset role;
select public.assistant_keep(:'task', '{"step": 1}') \g /dev/null
select test.is(public.assistant_closed_leads(:'task', array[:lead, :lead2]::uuid[]), array[:lead2]::uuid[], 'a lead that asked for no AI is closed');
set role authenticated;
select test.sign_in(:ben);
select test.is(public.assistant_resume(:'task'), null::jsonb, 'nobody else goes on with it');
select test.is(public.assistant_target('lead', :lead), null::jsonb, 'nor finds the lead');
select test.sign_in(:ana);
select test.is(public.assistant_resume(:'task'), '{"step": 1}'::jsonb, 'the person goes on');
select test.is(public.assistant_resume(:'task'), null::jsonb, 'once');
select test.is(public.assistant_target('lead', :lead) ->> 'title', 'Site', 'a change finds its lead');
reset role;
select public.assistant_finish(:'task', jsonb_build_object('message', :answer, 'body', 'Two things.', 'used', '[]'::jsonb, 'cards',
  jsonb_build_array(jsonb_build_object('id', :card, 'kind', 'task', 'about', null, 'fields', '{"title": "Call"}'::jsonb)))) \g /dev/null
select test.is((select work from private.ai_tasks where id = :'task'), null::jsonb, 'the work is emptied');
set role authenticated;
select test.is((select count(*) from public.chat_messages), 2::bigint, 'question and answer are kept');
select test.is((select state from public.chat_cards), 'waiting', 'and the card waits');

-- Failing gives the message back
select public.assistant_start(:a, :chat, :m2, 'Again') ->> 'task' as task \gset
reset role;
select public.assistant_fail(:'task', 'provider_error') \g /dev/null
set role authenticated;
select test.is((select used from public.ai_use where kind = 'messages'), 1, 'a failure is not counted');
select public.assistant_start(:a, :chat, :m2, 'Again') as started \gset
select test.is(jsonb_array_length(:'started'::jsonb -> 'history'), 2, 'trying again does not repeat the message');
select test.is((select count(*) from public.chat_messages where id = :m2), 1::bigint, 'and it is there once');
reset role;
update private.ai_tasks set started_at = now() - interval '6 minutes', work = '{"text": "x"}' where ended_at is null;
select private.tidy_assistant();
select test.is((select count(*) from private.ai_tasks where ended_at is null or work is not null), 0::bigint, 'what was left lying is ended');
select test.is((select used from public.ai_use where kind = 'messages'), 1, 'and given back');

-- The limit
update public.ai_use set used = 80 where kind = 'messages';
set role authenticated;
select test.is(public.assistant_start(:a, :chat, :m3, 'More') ->> 'refused', 'limit', 'the month has an end');

-- Cards and ratings
update public.chat_cards set state = 'done' where id = :card;
select test.refused($$update public.chat_cards set state = 'waiting'$$, array['23514'], 'a decided card does not wait again');
select test.refused($$update public.chat_messages set body = 'Other'$$, array['42501'], 'nobody rewrites an answer');
update public.chat_messages set rating = -1, rating_reasons = '{facts}', shared = false where id = :answer;
reset role;
select test.is((select count(*) from private.shared_answers), 0::bigint, 'support does not see an answer');
set role authenticated;
update public.chat_messages set shared = true where id = :answer;
reset role;
select test.is((select question || '|' || answer from private.shared_answers), 'What  is   due?|Two things.', 'unless the person shares it');
set role authenticated;

-- Only the person themselves
select test.sign_in(:cy);
select test.is((select count(*) from public.chats) + (select count(*) from public.chat_messages) + (select count(*) from public.chat_cards), 0::bigint, 'a teammate sees nothing');
select test.is(jsonb_array_length(public.pull_changes(:a, 'chat_messages', 0, public.sync_horizon(), null, null, 10) -> 'rows'), 0, 'also not by sync');
select test.is(public.assistant_target('lead', :lead), null::jsonb, 'a viewer prepares no change');
select test.refused($$insert into public.chat_messages (id, workspace_id, chat_id, role, body) values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', '11111111-0000-0000-0000-000000000001', 'person', 'x')$$, array['23503', '42501'], 'nor writes into another conversation');
select test.sign_in(:ben);
select test.is((select count(*) from public.chats), 0::bigint, 'nor does another workspace');

-- Deleting
select test.sign_in(:ana);
select test.is(jsonb_array_length(public.pull_changes(:a, 'chat_messages', 0, public.sync_horizon(), null, null, 10) -> 'rows'), 3, 'the person gets it on every device');
update public.chats set deleted_at = now();
reset role;
select private.tidy_assistant();
select test.is((select count(*) from public.chat_messages where body <> ''), 3::bigint, 'for an hour it can come back');
alter table public.chats disable trigger stamp;
update public.chats set deleted_at = now() - interval '2 hours';
select private.tidy_assistant();
select test.is((select count(*) from public.chat_messages where body <> ''), 0::bigint, 'after that the words are gone');
