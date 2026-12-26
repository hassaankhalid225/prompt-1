\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', '{"name":"Ana"}'),
  ('a0000000-0000-0000-0000-000000000002', '{"name":"Mia"}'),
  ('a0000000-0000-0000-0000-000000000003', '{"name":"Vic"}'),
  ('b0000000-0000-0000-0000-000000000001', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set vic '''a0000000-0000-0000-0000-000000000003'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''

create function test.push(op text, t text, id uuid, fields jsonb, seen jsonb default '{}') returns jsonb language sql as $$
  select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(), 'op', op, 'table', t,
    'id', id, 'workspace', 'aaaaaaaa-0000-0000-0000-000000000000', 'fields', fields, 'seen', seen))) -> 0
$$;
create function test.lead(id uuid, words text, more jsonb default '{}') returns text language sql as $$
  select test.push('insert', 'leads', id, jsonb_build_object('title', 'Booking app', 'source', 'pasted', 'captured_text', words) || more) ->> 'status'
$$;
-- Starts a task and gives its id, or the reason why not.
create function test.start(task text, lead uuid, sample boolean default false, use_draft boolean default false) returns text language sql as $$
  select coalesce(r ->> 'refused', r ->> 'task') from public.ai_start(task, lead, null, sample, use_draft) r
$$;
create table test.kept (name text primary key, value text);
grant all on test.kept to authenticated, service_role;
grant usage on schema test to service_role;
grant execute on all functions in schema test to authenticated, service_role;
create function test.drafts_left() returns integer language sql as $$
  select (s -> 'limits' ->> 'drafts')::integer - coalesce((s -> 'used' ->> 'drafts')::integer, 0) from public.ai_state('aaaaaaaa-0000-0000-0000-000000000000') s
$$;
grant execute on function test.drafts_left() to authenticated;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member'), (:a, :vic, 'viewer');
update public.entitlements set trial_ends_at = now() - interval '1 day' where workspace_id = :a;
set role authenticated;
select test.sign_in(:ana);

-- The starter set.
select test.is((select count(*) from public.templates where kind <> 'email'), 9::bigint, 'a new workspace has the starter texts, and only its own are seen');
select test.is(test.push('update', 'templates', (select id from public.templates where starter = 'short'), '{"name":"Mine"}') ->> 'status', 'applied', 'the owner changes a starter text');
select public.restore_starters(:a);
select test.is((select count(*) from public.templates where starter = 'short'), 2::bigint, 'restoring adds a fresh copy and keeps the changed one');
select test.sign_in(:mia);
select test.is(test.push('update', 'templates', (select id from public.templates where starter = 'standard'), '{"name":"Mine"}') ->> 'reason', 'no_permission', 'a member does not change a starter text');
select test.is(test.push('insert', 'templates', '22222222-0000-0000-0000-000000000001', '{"kind":"snippet","name":"Mine","body":"Hello","shared":false}') ->> 'status', 'applied', 'a member adds a text of their own');
select test.refused($$select public.restore_starters('aaaaaaaa-0000-0000-0000-000000000000')$$, '{42501}', 'and does not restore the starter set');
select test.sign_in(:ana);
select test.is((select count(*) from public.templates where id = '22222222-0000-0000-0000-000000000001'), 0::bigint, 'a private text is not even seen by the owner');

-- Before anything is sent, in this order.
select test.is(test.lead(:lead, 'We need a booking system for a dental clinic with reminders.'), 'applied', 'a lead');
select test.is(test.start('draft', :lead), 'off_workspace', 'AI is off until the workspace allows it');
select test.sign_in(:mia);
select test.is(test.touched($$update public.workspaces set ai_help = true$$), 0, 'a member cannot allow it');
select test.sign_in(:ana);
update public.workspaces set ai_help = true;
select test.is(test.start('draft', :lead), 'off_person', 'and until the person agrees');
update public.accounts set ai_help = true, ai_notice_version = 1;
select test.is(test.start('draft', :lead), 'profile', 'a draft needs a skill or a service');
insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals) values
  (gen_random_uuid(), :a, 'skill', '{"name":"Flutter"}', 'yes'), (gen_random_uuid(), :a, 'capacity', '{"hours":30}', 'private');
select test.is(test.lead('11111111-0000-0000-0000-000000000002', 'Too short'), 'applied', 'a short lead');
select test.is(test.start('draft', '11111111-0000-0000-0000-000000000002'), 'lead_short', 'a draft needs something to answer');
select test.is(test.lead('11111111-0000-0000-0000-000000000003', 'We need a logo for our bakery. Please, no AI in your reply.'), 'applied', 'a lead that wants no AI');
select test.is(test.start('draft', '11111111-0000-0000-0000-000000000003'), 'no_ai', 'gets no AI');
select test.is((select no_ai from public.leads where id = '11111111-0000-0000-0000-000000000003'), true, 'and is marked');
select test.is(test.start('read', '11111111-0000-0000-0000-000000000003'), 'no_ai', 'and is not read by it');
select test.sign_in(:vic);
select test.is(test.start('draft', :lead), 'no_permission', 'a viewer starts nothing');
select test.sign_in(:ben);
select test.is(test.start('draft', :lead), 'no_permission', 'a stranger neither');

-- One draft.
select test.sign_in(:ana);
select test.is(test.drafts_left(), 5, 'Free has 5 drafts a month');
insert into test.kept select 'answer', public.ai_start('draft', :lead, '{"length":"short"}')::text;
select test.is((select value::jsonb -> 'facts' from test.kept where name = 'answer') @> '[{"kind":"capacity"}]', false, 'a private fact is not given to the AI');
select test.is((select (value::jsonb -> 'lead') ? 'client_email' from test.kept where name = 'answer'), false, 'nor is the address of the client');
select test.is(test.drafts_left(), 4, 'a unit is taken before the provider is asked');
select test.is(test.start('draft', :lead), 'running', 'one draft at a time for a lead');
select test.is(test.push('update', 'drafts', :lead, '{"claims":[]}') ->> 'reason', 'no_permission', 'a device cannot write claims');
select test.is(test.push('update', 'drafts', :lead, '{"changes_left":9}') ->> 'reason', 'no_permission', 'nor give itself changes');
select test.refused($$select public.ai_save_draft(gen_random_uuid(), '{}')$$, '{42501}', 'nor save a draft as the AI');
select test.refused($$select public.ai_fail(gen_random_uuid(), 'x')$$, '{42501}', 'nor end a task');
select test.refused($$select * from private.ai_log$$, '{42501}', 'nor read the log');
set role service_role;
select public.ai_log_request((select (value::jsonb ->> 'task')::uuid from test.kept where name = 'answer'), '{"model":"m","tokens_in":10,"cost_micros":1500000,"outcome":"ok"}');
select public.ai_save_draft((select (value::jsonb ->> 'task')::uuid from test.kept where name = 'answer'),
  '{"made":"ai","paragraphs":[{"id":"p1","part":"problem","text":"You need a booking system.","ai":true,"checked":false},{"id":"p2","part":"next","text":"Shall we talk?","ai":true,"checked":true}],"openings":{"question":"One question"},"claims":[],"lead_version":1}');
set role authenticated;
select test.is((select made || ' ' || changes_left || ' ' || (writing is null) from public.drafts), 'ai 5 true', 'a finished draft brings 5 changes');
select test.is((select created_by from public.draft_versions), :ana::uuid, 'its version is by the person who asked');

-- The mark "written by the AI and not checked" cannot be taken off.
select test.is(test.push('update', 'drafts', :lead, '{"made":"person","paragraphs":[{"id":"p1","text":"Changed by hand","ai":false,"checked":true},{"id":"n1","text":"My own","ai":true}]}', '{"paragraphs":99,"made":99}') ->> 'status', 'applied', 'a person edits the draft');
select test.is((select paragraphs -> 0 ->> 'ai' || (paragraphs -> 0 ->> 'checked') || (paragraphs -> 1 ->> 'ai') from public.drafts), 'truefalsefalse', 'and the marks stay what the server knows');
select test.is(test.push('update', 'drafts', :lead, '{"paragraphs":[]}', '{"paragraphs":99}') ->> 'status', 'applied', 'the text is removed');
select test.is(test.push('update', 'drafts', :lead, '{"paragraphs":[{"id":"p1","text":"Back again","ai":false}]}', '{"paragraphs":99}') ->> 'status', 'applied', 'and comes back');
select test.is((select paragraphs -> 0 ->> 'ai' from public.drafts), 'true', 'as text of the AI');
select test.is(test.push('insert', 'draft_versions', gen_random_uuid(), jsonb_build_object('draft_id', :lead, 'made', 'ai', 'paragraphs', '[]'::jsonb)) ->> 'reason', 'no_permission', 'a device cannot make an AI version');
select test.is(test.push('insert', 'draft_versions', gen_random_uuid(), jsonb_build_object('draft_id', :lead, 'made', 'person', 'paragraphs', '[{"id":"p1","text":"one two three","ai":false}]'::jsonb)) ->> 'status', 'applied', 'it keeps a version of an edit');
select test.is((select number || ' ' || words || ' ' || (paragraphs -> 0 ->> 'ai') from public.draft_versions where made = 'person'), '2 3 true', 'numbered, counted and marked by the server');

-- Two people: the later text wins and the other is kept.
select test.sign_in(:mia);
select test.is(test.push('update', 'drafts', :lead, '{"paragraphs":[{"id":"m1","text":"By Mia"}]}', '{"paragraphs":1}') -> 'conflicts', '["paragraphs"]'::jsonb, 'an edit over a text that was not seen');
select test.is((select paragraphs -> 0 ->> 'text' from public.draft_versions where made = 'kept'), 'Back again', 'keeps that text as a version');
select test.is((select count(*) from public.conflicts), 0::bigint, 'without a notice');
select test.is(test.push('update', 'drafts', :lead, '{"decisions":{"c1":{"state":"dismissed","by":"nobody"}}}') ->> 'status', 'applied', 'a flag is dismissed');
select test.is((select decisions -> 'c1' ->> 'name' from public.drafts), 'Mia', 'in the name of the person');
select test.is(test.push('insert', 'drafts', :lead, '{"made":"person","paragraphs":[]}') ->> 'status', 'applied', 'starting the draft on another device changes the one there is');

-- Failing gives back.
select test.sign_in(:ana);
insert into test.kept select 'fail', test.start('draft', :lead);
select test.is(test.drafts_left(), 3, 'a second draft takes a unit');
set role service_role;
select public.ai_fail((select value::uuid from test.kept where name = 'fail'), 'refused');
set role authenticated;
select test.is(test.drafts_left(), 4, 'and gives it back when it fails');
select test.is((select writing from public.drafts), null::uuid, 'and the draft is free again');

-- Changes.
reset role;
update private.ai_tasks set started_at = now() - interval '1 hour', ended_at = now();
update public.drafts set changes_left = 1;
set role authenticated;
insert into test.kept select 'change', test.start('change', :lead);
select test.is((select changes_left::integer from public.drafts), 0, 'a change is taken');
select test.is(test.drafts_left(), 4, 'and no draft');
set role service_role;
select public.ai_save_draft((select value::uuid from test.kept where name = 'change'), '{"made":"aiChange","paragraphs":[{"id":"q1","part":"problem","text":"New","ai":true,"checked":true}],"claims":[]}');
set role authenticated;
select test.is((select openings ->> 'question' from public.drafts), 'One question', 'the other openings stay');
select test.is((public.ai_start('change', :lead)) - 'task', '{"refused":"changes_used","left":4}', 'the sixth change asks first');
insert into test.kept select 'more', test.start('change', :lead, false, true);
select test.is(test.drafts_left(), 3, 'and then takes a draft');
select test.is((select changes_left::integer from public.drafts), 4, 'which brings 5 changes, this one among them');
set role service_role;
select public.ai_fail((select value::uuid from test.kept where name = 'more'), 'provider_error');
set role authenticated;
select test.is(test.drafts_left() || ' ' || (select changes_left from public.drafts), '4 0', 'and both come back when it fails');

-- Without a key nothing is counted.
insert into test.kept select 'sample', test.start('draft', :lead, true);
select test.is(test.drafts_left(), 4, 'a sample draft counts nothing');
select test.is(test.start('check', :lead, true), 'not_available', 'and claims cannot be checked without a key');
set role service_role;
select public.ai_fail((select value::uuid from test.kept where name = 'sample'), 'x');

-- Limits.
reset role;
update public.ai_use set used = 5;
update private.ai_tasks set started_at = now() - interval '1 hour';
set role authenticated;
select test.is(public.ai_start('draft', :lead), '{"refused":"limit","most":5}', 'the limit of the month');
reset role;
update public.ai_use set used = 0;
update private.ai_spend set micros = 2000000 where workspace_id is not null;
set role authenticated;
select test.is(test.start('draft', :lead), 'budget', 'the safety limit of the workspace');
select test.is(public.ai_state(:a) ->> 'blocked', 'budget', 'is shown');
reset role;
update private.ai_spend set micros = 0 where workspace_id is not null;
update private.ai_spend set micros = 400000000 where workspace_id is null;
set role authenticated;
select test.is(test.start('draft', :lead), 'product_budget', 'the limit of the product');
reset role;
delete from private.ai_spend;
insert into private.ai_log (task, model, outcome) select 'draft', 'm', 'provider_error' from generate_series(1, 5);
set role authenticated;
select test.is(test.start('draft', :lead), 'outage', 'five failures in a row stop requests');
reset role;
update private.ai_log set at = now() - interval '3 minutes';
insert into private.ai_tasks (workspace_id, account_id, task, ended_at) select :a, :ana, 'draft', now() from generate_series(1, 6);
set role authenticated;
select test.is(test.start('draft', :lead), 'too_fast', 'six requests a minute');

-- A check says something only about the text that was checked.
insert into test.kept select 'check', test.start('check', :lead);
select test.push('update', 'drafts', :lead, '{"paragraphs":[{"id":"q1","text":"Changed meanwhile"},{"id":"q2","text":"Mine"}]}', '{"paragraphs":99}') \g /dev/null
set role service_role;
select public.ai_save_claims((select value::uuid from test.kept where name = 'check'), '{"text":"New","claims":[{"id":"c"}],"checked":[{"id":"q2","text":"Mine"},{"id":"q1","text":"New"}]}') \g /dev/null
set role authenticated;
select test.is((select paragraphs -> 1 ->> 'checked' from public.drafts), 'true', 'a paragraph with the checked text is checked');

-- Reading.
reset role;
update private.ai_tasks set started_at = now() - interval '1 hour', ended_at = now();
set role authenticated;
select test.push('update', 'leads', :lead, '{"client_name":"Typed by me"}', '{"client_name":9}') \g /dev/null
insert into test.kept select 'read', test.start('read', :lead);
set role service_role;
select public.ai_save_reading((select value::uuid from test.kept where name = 'read'),
  '{"groups":{"client_name":{"client_name":"By the AI"},"value":{"value_minor":90000,"value_currency":"USD","budget_kind":"fixed"},"stage":{"stage":"won"},"client_email":{"client_email":"a@b.co"}},"flags":{"freeWork":"free test"}}') \g /dev/null
set role authenticated;
select test.is((select client_name || ' ' || value_minor || ' ' || (field_sources ->> 'value') || ' ' || stage || ' ' || (flags ->> 'freeWork') from public.leads where id = :lead),
  'Typed by me 90000 ai fresh free test', 'a reading fills what is empty and nothing else');
select test.is((public.ai_state(:a) -> 'used' ->> 'readings'), '1', 'and is counted');
select test.is(test.push('update', 'leads', :lead, '{"value_minor":80000}', '{}') -> 'conflicts', '["value_minor"]'::jsonb, 'a person changes what the AI read');
select test.is((select count(*) from public.conflicts), 0::bigint, 'without a notice about the AI');

-- Versions.
reset role;
insert into public.draft_versions (id, workspace_id, draft_id, made, paragraphs) select gen_random_uuid(), :a, :lead, 'sample', '[]' from generate_series(1, 60);
select test.is((select count(*) from public.draft_versions where deleted_at is null), 50::bigint, 'the 50 newest versions are kept');

-- Other workspaces.
set role authenticated;
select test.sign_in(:ben);
select test.is((select count(*) from public.drafts) + (select count(*) from public.draft_versions) + (select count(*) from public.ai_use), 0::bigint, 'a stranger reads no draft, version or count');
select test.is((select count(*) from public.templates where kind <> 'email'), 9::bigint, 'and only their own texts');
select test.refused($$select public.ai_state('aaaaaaaa-0000-0000-0000-000000000000')$$, '{42501}', 'nor the state');
select test.is(test.push('insert', 'drafts', gen_random_uuid(), '{"made":"person"}') ->> 'status', 'refused', 'and starts no draft');
select test.refused($$insert into public.draft_reports (workspace_id, draft_id, reason) values ('aaaaaaaa-0000-0000-0000-000000000000', gen_random_uuid(), 'other')$$, '{42501}', 'nor a report');
select test.refused($$select * from public.draft_reports$$, '{42501}', 'reports are for staff only');
