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
\set client '''33333333-0000-0000-0000-000000000001'''

create function test.push(op text, t text, id uuid, fields jsonb, workspace uuid default 'aaaaaaaa-0000-0000-0000-000000000000')
returns jsonb language sql as $$
  select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(), 'op', op, 'table', t, 'id', id,
    'workspace', workspace, 'fields', fields, 'seen', '{}'::jsonb))) -> 0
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

-- A lead is won and becomes a client.
select test.push('insert', 'leads', :lead, '{"title":"Clinic app","link":"https://www.upwork.com/jobs/~01","marketplace":"Upwork","marketplace_from":"link","value_minor":600000,"value_currency":"USD"}') \g /dev/null
select test.is((select closed_at is null and stage_at is not null from public.leads), true, 'an open lead knows when it came into its stage');
select test.is(test.push('insert', 'clients', :client, format('{"name":"Clinic","won_from":%s}', to_json(:lead::text))::jsonb) ->> 'status', 'applied', 'a client made offline arrives');
select test.is((select marketplace from public.clients), 'Upwork', 'a client from a marketplace lead is a marketplace client');
select test.is(test.push('update', 'clients', :client, '{"marketplace":null}') ->> 'status', 'refused', 'and stays one');
select test.is(test.push('insert', 'contacts', '44444444-0000-0000-0000-000000000001', format('{"client_id":%s,"name":"Rosa","email":"rosa@clinic.example","is_primary":true}', to_json(:client::text))::jsonb) ->> 'status', 'applied', 'with a person');
select test.is(test.push('insert', 'contacts', gen_random_uuid(), format('{"client_id":%s,"name":"Bad","email":"Not An Address"}', to_json(:client::text))::jsonb) ->> 'reason', 'value_not_allowed', 'whose address must be one');
select test.is(test.push('update', 'leads', :lead, format('{"stage":"won","client_id":%s,"won_minor":550000,"won_currency":"USD","close_note":"Fast answer"}', to_json(:client::text))::jsonb) ->> 'status', 'applied', 'the lead is won');
select test.is((select closed_at is not null and won_minor = 550000 from public.leads), true, 'with its final value and the time');
select test.push('update', 'leads', :lead, '{"stage":"negotiating"}') \g /dev/null
select test.is((select closed_at is null and won_minor is null and close_note = '' from public.leads), true, 'an opened lead forgets how it ended');
select test.is((select count(*) from public.change_history where before ->> 'won_minor' = '550000'), 1::bigint, 'and the history does not');
select test.push('update', 'leads', :lead, '{"stage":"lost","lost_reason":"noReply"}') \g /dev/null
select test.is((select lost_reason from public.leads), 'noReply', 'a lost lead keeps its reason');

select test.push('update', 'leads', :lead, '{"stage_at":"2020-01-01T00:00:00Z"}') \g /dev/null
select test.is((select stage_at > now() - interval '1 hour' from public.leads), true, 'the time of a stage changes with the stage only');
select test.push('update', 'leads', :lead, '{"stage":"contacted","stage_at":"2026-12-01T00:00:00Z"}') \g /dev/null
select test.is((select stage_at from public.leads), '2026-12-01T00:00:00Z'::timestamptz, 'and can be the time it changed offline');
select test.is(test.push('update', 'clients', :client, '{"deleted_at":"2027-01-01T00:00:00Z"}') ->> 'status', 'refused', 'a client with leads is not deleted');

-- Tasks.
select test.push('insert', 'tasks', '55555555-0000-0000-0000-000000000001', format('{"title":"Call","lead_id":%s,"next_step":true,"due_on":"2027-01-04","due_at":"15:00","time_zone":"Europe/London"}', to_json(:lead::text))::jsonb) \g /dev/null
select test.push('insert', 'tasks', '55555555-0000-0000-0000-000000000002', format('{"title":"Write","lead_id":%s,"next_step":true}', to_json(:lead::text))::jsonb) \g /dev/null
select test.is((select string_agg(title, ',') from public.tasks where next_step), 'Write', 'a lead has one next step');
select test.push('update', 'tasks', '55555555-0000-0000-0000-000000000002', '{"done_at":"2027-01-03T10:00:00Z"}') \g /dev/null
select test.is((select done_by = :ana and not next_step from public.tasks where title = 'Write'), true, 'a finished task says who did it and is no next step');
select test.is(test.push('insert', 'tasks', gen_random_uuid(), '{"title":"x","due_at":"15:00"}') ->> 'reason', 'value_not_allowed', 'a time needs a day');
select test.is(test.push('insert', 'tasks', gen_random_uuid(), '{"title":"x","kind":"booking"}') ->> 'status', 'refused', 'a device makes ordinary tasks only');
select test.is(test.push('insert', 'notes', gen_random_uuid(), format('{"client_id":%s,"body":"Likes calls"}', to_json(:client::text))::jsonb) ->> 'status', 'applied', 'a note can be on a client');
select test.is(test.push('insert', 'notes', gen_random_uuid(), '{"body":"Nowhere"}') ->> 'reason', 'value_not_allowed', 'but not on nothing');

-- Roles.
update public.leads set client_id = null;
select test.sign_in(:mia);
select test.is(test.push('update', 'clients', :client, '{"name":"Clinic Ltd"}') ->> 'status', 'applied', 'a member changes a client');
select test.is(test.push('update', 'clients', :client, '{"deleted_at":"2027-01-01T00:00:00Z"}') ->> 'reason', 'no_permission', 'and does not delete one of somebody else');
select test.is(test.push('update', 'clients', :client, '{"do_not_contact_at":"2026-01-01T00:00:00Z"}') ->> 'status', 'applied', 'a member marks "do not contact"');
select test.is(test.push('update', 'clients', :client, '{"do_not_contact_at":null}') ->> 'reason', 'no_permission', 'only an owner or admin takes that back later');
select test.sign_in(:vic);
select test.is((select count(*) from public.clients) + (select count(*) from public.tasks), 3::bigint, 'a viewer reads');
select test.is(test.push('insert', 'tasks', gen_random_uuid(), '{"title":"x"}') ->> 'reason', 'no_permission', 'and writes nothing');

-- Other workspaces.
select test.sign_in(:ben);
select test.is((select count(*) from public.clients) + (select count(*) from public.contacts) + (select count(*) from public.tasks), 0::bigint, 'a stranger sees no client, person or task');
select test.is(test.push('update', 'clients', :client, '{"name":"Mine"}') ->> 'reason', 'no_permission', 'and changes none');
select test.is(test.push('insert', 'contacts', gen_random_uuid(), format('{"client_id":%s,"name":"Spy"}', to_json(:client::text))::jsonb, :b) ->> 'status', 'refused', 'and puts nobody at a client of another workspace');
select test.is(test.push('insert', 'tasks', gen_random_uuid(), format('{"title":"x","lead_id":%s}', to_json(:lead::text))::jsonb, :b) ->> 'status', 'refused', 'nor a task on a lead of another workspace');
select test.refused($$select public.pull_changes('aaaaaaaa-0000-0000-0000-000000000000', 'tasks', 0)$$, '{42501}', 'nor pulls them');
