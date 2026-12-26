\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''
\set cost '''22222222-0000-0000-0000-000000000001'''
grant execute on all functions in schema test to authenticated, anon;
select '''' || (now() - interval '2 hours')::text || '''::timestamptz' as t2, '''' || (now() - interval '1 hour')::text || '''::timestamptz' as t1 \gset
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null

-- What a lead has been through
insert into public.leads (id, workspace_id, title, source) values (:lead, :a, 'Site', 'typed');
select test.is((select furthest || coalesce(contacted_at::text, '') from public.leads), 'fresh', 'a new lead has been nowhere');
update public.leads set stage = 'contacted', stage_at = :t2;
select test.is((select contacted_at from public.leads), :t2, 'the first contact is when it left New');
update public.leads set stage = 'negotiating', stage_at = :t1;
select test.is((select replied_at from public.leads), :t1, 'who negotiates has answered');
update public.leads set stage = 'lost', lost_reason = 'price';
select test.is((select furthest from public.leads), 'negotiating', 'a lost lead keeps how far it came');
select test.is((select contacted_at from public.leads), :t2, 'and when it was contacted');
select test.refused($$update public.leads set furthest = 'won'$$, array['42501'], 'a device cannot write it');
update public.leads set stage = 'fresh';
select test.is((select furthest || coalesce(contacted_at::text, '') || coalesce(replied_at::text, '') from public.leads), 'fresh', 'back in New it starts again');

-- Costs
insert into public.costs (id, workspace_id, minor, currency, spent_on, origin, note) values (:cost, :a, 6000, 'USD', current_date, 'Upwork', 'Bidding credits');
select test.is((select count(*) from public.costs), 1::bigint, 'a cost is kept');
select test.refused($$insert into public.costs (id, workspace_id, minor, currency, spent_on) values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 0, 'USD', current_date)$$, array['23514'], 'nothing is no cost');
select test.is(jsonb_array_length(public.pull_changes(:a, 'costs', 0, public.sync_horizon(), null, null, 10) -> 'rows'), 1, 'devices get it');
select test.sign_in(:ben);
select test.is((select count(*) from public.costs), 0::bigint, 'another workspace does not see it');
select test.refused($$insert into public.costs (id, workspace_id, minor, currency, spent_on) values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 5, 'USD', current_date)$$, array['42501'], 'nor add to it');
with changed as (update public.costs set minor = 1 where id = :cost returning 1) select test.is(count(*), 0::bigint, 'nor change it') from changed;
reset role;
