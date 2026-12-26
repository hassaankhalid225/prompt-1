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
\set note '''22222222-0000-0000-0000-000000000001'''

-- Builds one change and sends it alone. Returns the answer.
create function test.push(op text, t text, id uuid, fields jsonb, seen jsonb default '{}',
  workspace uuid default 'aaaaaaaa-0000-0000-0000-000000000000', key uuid default gen_random_uuid())
returns jsonb language sql as $$
  select public.push_changes(jsonb_build_array(jsonb_build_object('key', key, 'op', op, 'table', t, 'id', id,
    'workspace', workspace, 'fields', fields, 'seen', seen))) -> 0
$$;
grant execute on all functions in schema test to authenticated;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member'), (:a, :vic, 'viewer');
set role authenticated;
select test.sign_in(:ana);

-- Making and changing.
select test.is(test.push('insert', 'leads', :lead, '{"title":"Bakery site"}', '{}', :a, 'cccccccc-0000-0000-0000-000000000001') ->> 'status', 'applied', 'a lead made offline arrives');
select test.is(test.push('insert', 'leads', :lead, '{"title":"Bakery site"}', '{}', :a, 'cccccccc-0000-0000-0000-000000000001') ->> 'status', 'applied', 'the same change again gets the same answer');
select test.is((select count(*) from public.leads), 1::bigint, 'and is applied once');
select test.is(test.push('update', 'leads', :lead, '{"title":"Bakery website"}', '{"title":1}') -> 'conflicts', '[]'::jsonb, 'a change that saw the present value is no conflict');
select test.is(test.push('insert', 'notes', :note, format('{"lead_id":"%s","body":"Called"}', '11111111-0000-0000-0000-000000000001')::jsonb) ->> 'status', 'applied', 'a note made offline arrives');

-- Two people, one record.
select test.sign_in(:mia);
select test.is(test.push('update', 'leads', :lead, '{"stage":"contacted"}', '{"stage":1}') -> 'conflicts', '[]'::jsonb, 'another field of the same record is no conflict');
select test.is(test.push('update', 'leads', :lead, '{"title":"Bakery shop"}', '{"title":1}') -> 'conflicts', '["title"]'::jsonb, 'the same field without seeing the present value is a conflict');
select test.is((select title || '/' || stage from public.leads), 'Bakery shop/contacted', 'the later change wins and other fields stay');
select test.is((select lost_value #>> '{}' from public.conflicts), 'Bakery website', 'the person who won sees the notice with the lost value');
select test.is((select before ->> 'title' from public.change_history where before ? 'title' order by id desc limit 1), 'Bakery website', 'the lost value is in the history');
select test.is(test.push('update', 'leads', :lead, '{"stage":"contacted"}', '{"stage":1}') -> 'conflicts', '[]'::jsonb, 'the same value twice is no conflict');
select test.sign_in(:ana);
select test.is((select count(*) from public.conflicts), 1::bigint, 'the person who lost sees the notice');
select test.is((select kept_value #>> '{}' from public.conflicts where lost_by = :ana and kept_by = :mia and lost_at is not null), 'Bakery shop', 'with the kept value, both people and the time');
select id as notice from public.conflicts \gset
select test.is(test.push('update', 'conflicts', :'notice', '{"closed_at":"2026-12-25T10:00:00Z"}') ->> 'status', 'applied', 'a notice can be closed');
select test.is(test.push('update', 'conflicts', :'notice', '{"lost_value":"x"}') ->> 'reason', 'no_permission', 'and not changed');
select test.is(test.push('insert', 'conflicts', gen_random_uuid(), '{"field":"title"}') ->> 'reason', 'no_permission', 'nobody writes a notice');
select test.is(jsonb_array_length(public.pull_changes(:a, 'conflicts', 0) -> 'rows'), 1, 'a person pulls their own notices only');
select test.sign_in(:mia);
select test.is((select count(*) from public.conflicts where closed_at is null), 1::bigint, 'closing it leaves the notice of the other person open');
select test.is(test.push('update', 'conflicts', :'notice', '{"closed_at":null}') ->> 'reason', 'no_permission', 'the notice of another person cannot be touched');
select test.sign_in(:vic);
select test.is((select count(*) from public.conflicts), 0::bigint, 'nobody else gets the notice');

-- Refusals. Each has a reason and leaves the record as it was.
select test.is(test.push('update', 'leads', :lead, '{"title":"Mine"}') ->> 'reason', 'no_permission', 'a viewer changes nothing');
select test.is(test.push('insert', 'leads', gen_random_uuid(), '{"title":"Mine"}') ->> 'reason', 'no_permission', 'a viewer adds nothing');
select test.sign_in(:mia);
select test.is(test.push('update', 'notes', :note, '{"body":"Changed"}') ->> 'reason', 'no_permission', 'a note is changed only by its writer');
select test.sign_in(:ben);
select test.is(test.push('update', 'leads', :lead, '{"title":"Stolen"}') ->> 'reason', 'no_permission', 'a stranger changes nothing');
select test.is(test.push('update', 'leads', :lead, '{"title":"Stolen"}', '{}', :b) ->> 'reason', 'no_permission', 'naming their own workspace does not help');
select test.is(test.push('insert', 'leads', gen_random_uuid(), '{"title":"Spam"}') ->> 'reason', 'no_permission', 'a stranger adds nothing');
select test.is(test.push('insert', 'leads', :lead, '{"title":"Taken"}', '{}', :b) ->> 'reason', 'value_not_allowed', 'an id in use cannot be taken over');
select test.is(test.push('insert', 'notes', gen_random_uuid(), '{"lead_id":"11111111-0000-0000-0000-000000000001","body":"x"}', '{}', :b) ->> 'reason', 'value_not_allowed', 'a note cannot point into another workspace');
select test.refused($$select public.pull_changes('aaaaaaaa-0000-0000-0000-000000000000', 'leads', 0)$$, '{42501}', 'a stranger cannot pull');
select test.refused($$select public.pull_all('aaaaaaaa-0000-0000-0000-000000000000', '[{"table":"leads","since":0}]')$$, '{42501}', 'nor pull many tables at once');
select test.is((select count(*) from public.leads) + (select count(*) from public.notes) + (select count(*) from public.conflicts), 0::bigint, 'a stranger reads no lead, note or notice');
select test.sign_in(:ana);
select test.is(test.push('update', 'leads', :lead, '{"title":""}') ->> 'reason', 'value_not_allowed', 'an empty title is refused');
select test.is(test.push('update', 'leads', :lead, '{"value_minor":"many"}') ->> 'reason', 'value_not_allowed', 'a wrong kind of value is refused');
select test.is(test.push('update', 'leads', :lead, '{"nonsense":1}') ->> 'reason', 'value_not_allowed', 'an unknown field is refused');
select test.is(test.push('update', 'leads', :lead, '{"source":"email"}') ->> 'reason', 'no_permission', 'the source is set by the server');
select test.is(test.push('update', 'leads', :lead, '{"workspace_id":"bbbbbbbb-0000-0000-0000-000000000000"}') ->> 'reason', 'value_not_allowed', 'a record cannot be moved');
select test.is(test.push('update', 'memberships', :a, '{"role":"owner"}') ->> 'reason', 'value_not_allowed', 'other tables cannot be reached');
select test.is(test.push('update', 'leads', :lead, '{"title = title; drop table public.notes; --":1}') ->> 'reason', 'value_not_allowed', 'a field name is never run as a command');
select test.is((select title from public.leads), 'Bakery shop', 'refused changes left the record alone');

-- One refused change does not stop the others of the same call.
select test.is((select string_agg(x ->> 'status', ',') from jsonb_array_elements(public.push_changes(jsonb_build_array(
  jsonb_build_object('key', gen_random_uuid(), 'op', 'update', 'table', 'leads', 'workspace', :a, 'id', :lead, 'fields', '{"title":""}'::jsonb),
  jsonb_build_object('key', gen_random_uuid(), 'op', 'update', 'table', 'leads', 'workspace', :a, 'id', :lead, 'fields', '{"client_name":"Rosa"}'::jsonb)))) x),
  'refused,applied', 'each change stands alone');

-- Deleted records.
select test.is(test.push('update', 'leads', :lead, '{"deleted_at":"2026-12-25T10:00:00Z"}') ->> 'status', 'applied', 'a lead is deleted');
select test.sign_in(:mia);
select test.is(test.push('update', 'leads', :lead, '{"title":"Late edit"}') ->> 'reason', 'record_deleted', 'an edit to a deleted record is refused');
select test.is((select refused_edit ->> 'title' from public.change_history where refused_edit is not null), 'Late edit', 'and kept in its history');
select test.is(test.push('update', 'leads', :lead, '{"deleted_at":null}') ->> 'status', 'applied', 'a deleted lead can be restored');

-- Pulling, in pages.
select test.sign_in(:ana);
select test.push('insert', 'leads', gen_random_uuid(), jsonb_build_object('title', 'Lead ' || n)) from generate_series(1, 5) n \g /dev/null
select public.pull_changes(:a, 'leads', 0, null, null, null, 4) as page \gset
select test.is(jsonb_array_length(:'page'::jsonb -> 'rows'), 4, 'the first page is full');
select test.is(jsonb_array_length(public.pull_changes(:a, 'leads', 0, (:'page'::jsonb ->> 'until')::bigint,
  (:'page'::jsonb #>> '{rows,3,sync_id}')::bigint, (:'page'::jsonb #>> '{rows,3,id}')::uuid, 4) -> 'rows'), 2, 'the second page has the rest');
select test.is(jsonb_array_length(public.pull_changes(:a, 'leads', (:'page'::jsonb ->> 'until')::bigint) -> 'rows'), 0, 'nothing is new after a complete sync');
select test.is((select array_agg(jsonb_array_length(p -> 'rows') > 0) from jsonb_array_elements(public.pull_all(:a, '[{"table":"tasks","since":0},{"table":"leads","since":0}]')) p), array[false, true], 'one request brings a page of each table, in order');
select test.push('update', 'leads', :lead, '{"title":"Newest"}') \g /dev/null
select test.is(public.pull_changes(:a, 'leads', (:'page'::jsonb ->> 'until')::bigint) #>> '{rows,0,title}', 'Newest', 'a later change comes with the next sync');

-- One person on two devices, and an amount with its currency.
select test.push('update', 'leads', :lead, '{"value_minor":100,"value_currency":"USD"}', '{"value_minor":1,"value_currency":1}') \g /dev/null
select test.push('update', 'leads', :lead, '{"value_minor":200,"value_currency":"EUR"}', '{"value_minor":1,"value_currency":1}') \g /dev/null
select test.is((select jsonb_agg(jsonb_build_array(lost_value, kept_value)) from public.conflicts where field = 'value'),
  '[[{"minor":100,"currency":"USD"},{"minor":200,"currency":"EUR"}]]'::jsonb, 'one notice for the person and for the amount with its currency');

-- The sign to other devices.
select set_config('realtime.topic', 'workspace:aaaaaaaa-0000-0000-0000-000000000000', false) \g /dev/null
select test.is((select count(*) > 0 from realtime.messages), true, 'a member hears the workspace');
select test.is((select bool_and(payload = '{}' and private) from realtime.messages), true, 'the sign carries no data');
select test.sign_in(:ben);
select test.is((select count(*) from realtime.messages), 0::bigint, 'a stranger does not');
select set_config('realtime.topic', 'something else', false) \g /dev/null
select test.is((select count(*) from realtime.messages), 0::bigint, 'another topic is closed to everyone');
select test.sign_in(null);
select test.refused($$select public.push_changes('[]')$$, '{42501}', 'nobody pushes without signing in');
