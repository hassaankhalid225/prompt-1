\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', '{"name":"Ana"}'),
  ('a0000000-0000-0000-0000-000000000002', '{"name":"Mia"}'),
  ('b0000000-0000-0000-0000-000000000001', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''

create function test.push(op text, id uuid, fields jsonb, seen jsonb default '{}') returns jsonb language sql as $$
  select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(), 'op', op, 'table', 'leads',
    'id', id, 'workspace', 'aaaaaaaa-0000-0000-0000-000000000000', 'fields', fields, 'seen', seen))) -> 0
$$;
create function test.rules(budget text, skills text default '25') returns jsonb language sql as $$
  select format('{"currency":"USD","weights":{"budget":%s,"skills":%s,"client":20,"clarity":10,"timing":10,"relationship":10}}', budget, skills)::jsonb
$$;
grant execute on all functions in schema test to authenticated;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member');
set role authenticated;
select test.sign_in(:mia);

-- A captured lead.
select test.is(test.push('insert', :lead, '{"title":"App","source":"pasted","captured_text":"An app for 900 USD","marketplace":"Upwork",
  "marketplace_from":"link","skills":["Flutter"],"client_signals":{"hires":3},"flags":{"freeWork":"an unpaid test"},
  "field_sources":{"title":"rules"},"budget_kind":"fixed","value_minor":90000,"value_currency":"USD"}') ->> 'status', 'applied', 'a pasted lead arrives with what was read');
select test.is((select client_signals -> 'hires' from public.leads), '3'::jsonb, 'and keeps it');
select test.is(test.push('update', :lead, '{"captured_text":"Something else"}') ->> 'reason', 'no_permission', 'the captured text is never changed');
select test.is(test.push('update', :lead, '{"flags":{}}') ->> 'reason', 'no_permission', 'a flag is cleared, not removed');
select test.is(test.push('update', :lead, '{"cleared_flags":["freeWork"]}') ->> 'status', 'applied', 'which works');
select test.is(test.push('update', :lead, '{"marketplace":null,"marketplace_from":null}') ->> 'reason', 'value_not_allowed', 'a tag from the link stays');
select test.is(test.push('update', :lead, '{"budget_max_minor":100}') ->> 'reason', 'value_not_allowed', 'a range does not end below its start');
select test.is(test.push('insert', gen_random_uuid(), '{"title":"App","source":"email"}') ->> 'reason', 'no_permission', 'a device cannot pretend that an email came in');
select test.is(test.push('insert', gen_random_uuid(), '{"title":"App","marketplace":"Upwork"}') ->> 'reason', 'value_not_allowed', 'a tag says where it is from');
select test.is(test.push('insert', gen_random_uuid(), jsonb_build_object('title', 'App', 'captured_text', repeat('x', 20001))) ->> 'reason', 'value_not_allowed', 'a text has at most 20,000 characters');

-- Fields that no person writes make no notice.
select test.push('update', :lead, '{"field_sources":{}}', '{}') \g /dev/null
select test.sign_in(:ana);
select test.push('update', :lead, '{"field_sources":{"title":"ai"}}', '{}') \g /dev/null
select test.is((select count(*) from public.conflicts), 0::bigint, 'bookkeeping makes no notice');

-- Rules.
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 1, test.rules('30'))$$, '{23514}', 'weights add up to 100');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 1, test.rules('60', '-10'))$$, '{23514}', 'and none is below zero');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 1, '{}')$$, '{23514}', 'and they are there');
insert into public.scoring_rules (workspace_id, version, rules) values (:a, 1, test.rules('25'));
select test.is((select created_by from public.scoring_rules), :ana::uuid, 'the owner saves rules under their name');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 1, test.rules('25'))$$, '{23505}', 'the same version twice is a collision');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 9, test.rules('25'))$$, '{23514}', 'versions follow each other');
select test.refused($$update public.scoring_rules set rules = '{}'$$, '{42501}', 'a saved version is never changed');
insert into public.scoring_rules (workspace_id, version, rules) select :a, n, test.rules('25') from generate_series(2, 25) n;
select test.is((select min(version) || '-' || max(version) from public.scoring_rules), '6-25', 'the last 20 versions are kept');
select test.sign_in(:mia);
select test.is((select count(*) from public.scoring_rules), 20::bigint, 'a member reads the rules');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 26, test.rules('25'))$$, '{42501}', 'and does not change them');
select test.sign_in(:ben);
select test.is((select count(*) from public.scoring_rules), 0::bigint, 'a stranger reads none');
select test.refused($$insert into public.scoring_rules (workspace_id, version, rules) values ('aaaaaaaa-0000-0000-0000-000000000000', 26, test.rules('25'))$$, '{42501}', 'and adds none');
