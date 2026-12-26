\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('a0000000-0000-0000-0000-000000000002', 'mia@northlight.example', '{"name":"Mia"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''a1000000-0000-0000-0000-000000000001'''

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
insert into public.leads (id, workspace_id, title, description) values (:lead, :a, 'Clinic app', repeat('Long words. ', 20)) \g /dev/null
update public.leads set stage = 'contacted' where id = :lead;
update public.leads set description = repeat('Other words. ', 20) where id = :lead;
update public.leads set deleted_at = now() where id = :lead;
update public.leads set deleted_at = null where id = :lead;
select test.refused(format('select public.audit_log(%L)', :a), array['23514'], 'the log is part of the Team plan');
reset role;
update public.entitlements set granted_plan = 'team', granted_until = now() + interval '30 days' where workspace_id = :a;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member');
select test.sign_in(null);
update public.leads set tags = '{x}' where id = :lead;
select test.sign_in(:ana);
set role authenticated;

create temp table seen as select x from jsonb_array_elements(public.audit_log(:a, '{"kind":"leads"}') -> 'rows') with ordinality r (x, n) order by n desc;
select test.is((select count(*) from seen), 5::bigint, 'each step of a person is there and nothing of the system');
select test.is((select x -> 'changes' from seen where x -> 'changes' ? 'stage'), '{"stage": ["fresh", "contacted"]}'::jsonb, 'a short value stands with before and after');
select test.is((select x -> 'changes' from seen where x -> 'changes' ? 'description'), '{"description": null}'::jsonb, 'a long text only with its name');
select test.is((select string_agg(x ->> 'what', ' ') from seen), 'created changed changed deleted restored', 'in the right order');
select test.is((select distinct x ->> 'who' from seen), 'Ana Reyes', 'with the name of the person');
select test.is(jsonb_array_length(public.audit_log(:a, '{"words":"clinic"}') -> 'rows'), 5, 'found by its title');
select test.is(jsonb_array_length(public.audit_log(:a, jsonb_build_object('person', :mia)) -> 'rows'), 0, 'and by person');
select test.refused(format($$select public.audit_log(%L, '{"from":"2020-01-01"}')$$, :a), array['23514'], 'at most a year at once');
select test.is(jsonb_array_length(public.audit_log(:a, '{"export":true}') -> 'rows') > 5, true, 'the file has all rows');
select test.is(public.audit_log(:a) #>> '{rows,0,what}', 'exported', 'and stands in the log itself');
select test.refused('select * from private.audit', array['42501'], 'the table is closed');
select test.sign_in(:mia);
select test.refused(format('select public.audit_log(%L)', :a), array['42501'], 'a member does not read it');
select test.refused(format('select public.audit_all(%L)', :a), array['42501'], 'nor all of it');
select test.sign_in(:ben);
select test.refused(format('select public.audit_log(%L)', :a), array['42501'], 'another workspace is closed');
select test.is(jsonb_array_length(public.audit_all(:b)) > 0, true, 'the owner exports it on every plan');
reset role;
select test.refused($$update private.audit set who = 'Nobody'$$, array['42501'], 'nobody rewrites it');
select test.refused($$delete from private.audit$$, array['42501'], 'or deletes from it');
select test.is((select count(*) from private.audit where workspace_id = :a and until > now() + interval '20 months') > 0, true, 'on Team it stays 24 months');
select test.is((select count(*) from private.audit where workspace_id = :b and until > now() + interval '91 days'), 0::bigint, 'and 90 days on the others');
delete from public.workspaces where id = :a;
select test.is((select count(*) from private.audit where workspace_id = :a), 0::bigint, 'it goes with its workspace');
select test.sign_in(null);
delete from auth.users where id = :ben;
select test.is((select count(*) from private.audit where person = :ben), 0::bigint, 'a person who left is no longer linked');
