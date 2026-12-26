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
create function test.item(key text, title text, contract boolean default true, more jsonb default '{}') returns jsonb language sql as $$
  select jsonb_build_object('key', key, 'url', 'https://jobicy.com/jobs/' || key, 'apply_url', 'https://jobicy.com/jobs/' || key, 'title', title, 'company', 'Northwind', 'contract', contract, 'tags', '["Mobile"]'::jsonb,
    'description', 'We build things with C++ and Dart.', 'posted_at', now() - interval '1 hour', 'pay', '{"min_minor":4000,"max_minor":6000,"currency":"USD","per":"hour"}'::jsonb) || more $$;
-- Runs what is due and gives each listing the score in its key.
create function test.run(later interval default '0') returns integer language plpgsql as $$
declare w jsonb; n integer := 0;
begin
  loop
    w := public.search_work(now() + later); exit when w is null; n := n + 1;
    perform public.search_done((w ->> 'search')::uuid, (w ->> 'to')::timestamptz, (select coalesce(jsonb_agg(jsonb_build_object('listing', l ->> 'listing', 'score', right(l -> 'lead' ->> 'link', 2)::integer)), '[]') from jsonb_array_elements(w -> 'listings') l), now() + later);
  end loop;
  return n;
end $$;
create function test.state(of_key text, workspace uuid default 'aaaaaaaa-0000-0000-0000-000000000000') returns text language sql security definer as $$
  select g.state || coalesce(':' || g.why, '') from public.suggestions g join private.listings l on l.id = g.listing_id where l.key = of_key and g.workspace_id = workspace $$;
create function test.id(of_key text) returns uuid language sql security definer as $$ select id from private.listings where key = of_key $$;
create function test.lead(of_key text) returns jsonb language sql security definer as $$ select to_jsonb(d) from public.suggestions g join private.listings l on l.id = g.listing_id join public.leads d on d.id = g.lead_id where l.key = of_key and d.deleted_at is null $$;
grant execute on all functions in schema test to authenticated, anon;
set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :mia, 'member', 'active');

select test.is(jsonb_array_length(public.board_work('{jobicy}')), 1, 'a named board is asked');
select test.is(jsonb_array_length(public.board_work('{jobicy}')), 0, 'and not again in the same hour');
select test.is(jsonb_array_length(public.board_work('{jobicy}', now() + interval '1 hour')), 1, 'but in the next');
select test.is(private.board_slot(17::smallint, '2026-12-26 10:16Z'), '2026-12-26 09:17Z'::timestamptz, 'each at its own minute');
\set data '{"name":"Flutter work","boards":["jobicy"],"look_for":["Flutter","C++"],"leave_out":["Unpaid"],"contract_only":true,"every":"hour","at_time":"08:00","weekday":1,"add_strong":true,"line":60}'

set role authenticated;
select test.is(public.job_boards(:a) -> 'boards' -> 0 ->> 'on', 'false', 'a board is off at first');
select test.is(jsonb_array_length(public.job_boards(:a) -> 'boards'), 1, 'and a board that is not named does not exist');
select test.refused(format('select public.job_boards(%L)', :b), array['42501'], 'another workspace is closed');
select test.refused(format('select public.change_board(%L, %L, true)', :a, 'remoteok'), array['23514'], 'a board without a name is not switched on');
select public.change_board(:a, 'jobicy', true) \g /dev/null
select public.change_search(:a, 'new', null, :'data') -> 'search' ->> 'id' as search \gset
select test.is(public.change_search(:a, 'new', null, :'data'::jsonb || '{"look_for":[" "]}') ->> 'refused', 'words', 'a search needs a word');
select test.is(public.change_search(:a, 'new', null, :'data'::jsonb || '{"boards":[]}') ->> 'refused', 'boards', 'and a board');
select test.refused(format('select public.change_search(%L, %L, null, %L)', :b, 'new', :'data'), array['42501'], 'nobody makes a search elsewhere');
select test.sign_in(:mia);
select test.refused(format('select public.change_search(%L, %L, null, %L)', :a, 'new', :'data'), array['42501'], 'a member makes none');
select test.refused('select public.board_work(''{jobicy}'')', array['42501'], 'only the function asks the boards');
select test.refused('insert into public.job_searches (workspace_id, name, boards, look_for) values (''aaaaaaaa-0000-0000-0000-000000000000'', ''x'', ''{}'', ''{x}'')', array['42501'], 'a search is not written past the rules');
reset role;

select public.board_take('jobicy', jsonb_build_array(test.item('190', 'Flutter app'), test.item('170', 'flutter shop'), test.item('150', 'Flutter site'), test.item('188', 'Flutterby garden', true, '{"description":"x"}'),
  test.item('187', 'Flutter wage', false), test.item('186', 'Flutter, unpaid'), test.item('185', 'Old Flutter', true, jsonb_build_object('posted_at', now() - interval '40 days')))) as n \gset
select test.is(:n, 6, 'fresh listings are kept, old ones are not');
select test.is(test.run(), 1, 'the search runs');
select test.is(test.state('190') || ' ' || test.state('170') || ' ' || test.state('150'), 'added added suggested:line', 'strong matches go to the inbox, the rest waits');
select test.is(coalesce(test.state('188'), test.state('187'), test.state('186')), null, 'half words, wages and blocked words do not match');
select test.is((test.lead('190') ->> 'source') || (test.lead('190') ->> 'via') || (test.lead('190') ->> 'arrived') || (test.lead('190') ->> 'relationship') || (test.lead('190') ->> 'band'), 'jobBoardJobicytruepublicPosthot', 'the lead says where it is from');
select test.is((test.lead('190') ->> 'value_minor') || (test.lead('190') ->> 'budget_kind') || (test.lead('190') ->> 'ai_reading_allowed'), '4000hourlytrue', 'with its hourly pay');
select test.is((select count(*) from public.notices where kind = 'lead' and account_id = :ana), 1::bigint, 'only a hot one is told');
select test.is(private.next_search('week', '08:00', 1::smallint, 'Australia/Sydney', '2026-12-26 10:00Z'), '2026-12-27 21:00Z'::timestamptz, 'a week follows the clock of the workspace');
select test.is(private.next_search('day', '08:00', 1::smallint, 'Europe/London', '2027-03-27 09:00Z'), '2027-03-28 07:00Z'::timestamptz, 'also when the clocks change');
select test.is(private.has_word('we need c++ and node.js', 'C++') and private.has_word('we need c++ and node.js', 'node.js') and not private.has_word('we need c++', 'c'), true, 'c++ is a word and c is not in it');
select test.is(test.run(), 0, 'and rests until the next hour');

set role authenticated;
select test.is(public.job_boards(:a) -> 'suggestions' -> 0 ->> 'title', 'Flutter site', 'a member reads the suggestions');
select public.change_suggestion(:a, test.id('150'), 'save') ->> 'lead' as lead \gset
select test.is(test.state('150') || (test.lead('150') ->> 'arrived') || (test.lead('150') ->> 'assigned_to'), 'saved:linefalse' || :mia, 'and saves one as their own');
select public.change_suggestion(:a, test.id('150'), 'back') \g /dev/null
select test.is(test.state('150') || coalesce(test.lead('150') ->> 'id', ''), 'suggested:line', 'taken back');
select public.change_suggestion(:a, test.id('150'), 'hide') \g /dev/null
select test.is(jsonb_array_length(public.job_boards(:a) -> 'suggestions'), 0, 'hidden for everybody');
select test.refused(format('select public.change_suggestion(%L, %L, %L)', :b, test.id('150'), 'save'), array['42501'], 'not from another workspace');
select test.sign_in(:ana);
select test.is((public.preview_search(:a, :'data') ->> 'count')::integer, 3, 'the preview counts');
select public.change_search(:a, 'run', :'search') \g /dev/null
reset role;
select test.run() \g /dev/null
select test.is(test.state('150'), 'hidden:line', 'a listing is handled once');

-- The limit of a day
select public.board_take('jobicy', (select jsonb_agg(test.item((1000 + n) || '75', 'Flutter ' || n)) from generate_series(1, 40) n)) \g /dev/null
select test.run() \g /dev/null
select test.is((select count(*) from public.suggestions where state = 'added'), 30::bigint, 'no more than 30 a day');
select test.is((select count(*) from public.suggestions where why = 'limit'), 12::bigint, 'the others wait');

-- A listing closes
update public.leads set title = 'My shop' where link like '%/170';
select public.board_take('jobicy', '[]', '{190,170,100375}') \g /dev/null
select test.is((test.lead('190') ->> 'title') || (test.lead('190') ->> 'description') || coalesce(test.lead('190') ->> 'value_minor', '-'), 'Closed listing on Jobicy-', 'the words of the board leave the lead');
select test.is(test.lead('170') ->> 'title', 'My shop', 'what the user wrote stays');
select test.is(test.lead('190') ->> 'listing_closed_at' is not null, true, 'and the lead says so');

-- A board loses its name
select public.board_work('{}') \g /dev/null
select test.is((select count(*) from private.listings l where not exists (select 1 from public.suggestions s where s.listing_id = l.id)), 0::bigint, 'its listings go');
set role authenticated;
select test.is(jsonb_array_length(public.job_boards(:a) -> 'boards') + jsonb_array_length(public.job_boards(:a) -> 'suggestions'), 0, 'and it is nowhere in the app');
select test.sign_in(:ben);
select test.is((select count(*) from public.job_searches), 0::bigint, 'nobody sees the searches of another workspace');
select test.is((select count(*) from public.suggestions), 0::bigint, 'or its suggestions');
reset role;
