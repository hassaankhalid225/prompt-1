\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;

create schema test;
grant usage on schema test to authenticated, anon;
create function test.sign_in(person uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(person::text, ''), false); end $$;
create function test.is(got anyelement, want anyelement, what text) returns void language plpgsql as $$
begin
  if got is distinct from want then raise exception 'FAILED: % (got %, want %)', what, got, want; end if;
  raise notice 'ok: %', what;
end $$;
-- Runs a command that must be refused with one of the given error codes.
create function test.refused(command text, codes text[], what text) returns void language plpgsql as $$
begin
  begin
    execute command;
  exception when others then
    if sqlstate = any (codes) then raise notice 'ok: %', what; return; end if;
    raise exception 'FAILED: % (error % %)', what, sqlstate, sqlerrm;
  end;
  raise exception 'FAILED: % (it was allowed)', what;
end $$;
-- Runs a command and returns how many rows it touched.
create function test.touched(command text) returns integer language plpgsql as $$
declare n integer; begin execute command; get diagnostics n = row_count; return n; end $$;
grant execute on all functions in schema test to authenticated, anon;

-- Structure: these hold for every table of every later migration too.
select test.is((select count(*) from pg_class c where relnamespace = 'public'::regnamespace
  and relkind in ('r', 'p') and not relrowsecurity), 0::bigint, 'every table has row-level security');
select test.is((select count(*) from pg_class c where relnamespace = 'public'::regnamespace and relkind in ('r', 'v', 'p')
  and has_any_column_privilege('anon', c.oid, 'select, insert, update')), 0::bigint, 'signed out reads and writes nothing');
select test.is((select count(*) from pg_proc p where pronamespace in ('public'::regnamespace, 'private'::regnamespace)
  and has_function_privilege('anon', p.oid, 'execute')), 0::bigint, 'signed out calls nothing');
select test.is((select count(*) from pg_proc p where pronamespace in ('public'::regnamespace, 'private'::regnamespace)
  and not coalesce(proconfig::text like '%search_path=%', false)), 0::bigint, 'every function fixes its search path');
select test.is((select count(*) from pg_class c where relnamespace = 'public'::regnamespace and relkind = 'r'
  and has_table_privilege('authenticated', c.oid, 'delete, truncate')), 0::bigint, 'the app never deletes a row for good');

-- People: Ana owns A, Ben owns B. Mia is a member of A, Vic a viewer.
insert into auth.users (id, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', '{"name":"Ana"}'),
  ('b0000000-0000-0000-0000-000000000001', '{"name":"Ben"}'),
  ('a0000000-0000-0000-0000-000000000002', '{"name":"Mia"}'),
  ('a0000000-0000-0000-0000-000000000003', '{"name":"Vic"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set mia '''a0000000-0000-0000-0000-000000000002'''
\set vic '''a0000000-0000-0000-0000-000000000003'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''

set role authenticated;
select test.sign_in(:ana);
select test.is(public.create_workspace(:a, ' Northlight Studio ', 'America/Chicago', 'US'), :a::uuid, 'a workspace is made');
select test.is(public.create_workspace(:a, 'Again'), :a::uuid, 'a repeated call is answered');
select test.is((select name || paper_size from public.workspaces), 'Northlight Studioletter', 'name trimmed, letter paper in the US');
select test.is(public.current_plan(:a)::text, 'pro', 'the trial gives Pro');
select test.is((select trial_ends_at - now() between interval '503 hours' and interval '504 hours' from public.entitlements), true, 'the trial lasts 21 days');
select test.refused($$select public.create_workspace(gen_random_uuid(), 'x')$$, '{23514}', 'a name of one letter is refused');
select test.refused($$select public.create_workspace(gen_random_uuid(), 'Bad <b>')$$, '{23514}', 'a name with other signs is refused');
select test.refused($$select public.create_workspace(gen_random_uuid(), 'Zone', 'Mars/Base')$$, '{23514}', 'an unknown time zone is refused');
select test.is(public.create_workspace('aaaaaaaa-0000-0000-0000-000000000002', 'Студия 2') is not null, true, 'letters of any script are allowed');
select public.create_workspace('aaaaaaaa-0000-0000-0000-000000000003', 'Third') \g /dev/null
select test.refused($$select public.create_workspace(gen_random_uuid(), 'Fourth')$$, '{23514}', 'a person owns at most 3 workspaces');
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.refused($$select public.create_workspace('aaaaaaaa-0000-0000-0000-000000000000', 'Mine now')$$, '{23505}', 'an id in use cannot be taken over');
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member'), (:a, :vic, 'viewer');
select test.refused($$insert into public.memberships (workspace_id, account_id, role)
  values ('aaaaaaaa-0000-0000-0000-000000000000', 'b0000000-0000-0000-0000-000000000001', 'owner')$$, '{23505}', 'a workspace has one owner');

-- Each workspace gets a fact and a sample.
set role authenticated;
select test.sign_in(:ana);
insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values ('aaaaaaaa-1111-0000-0000-000000000000', :a, 'skill', '{"name":"Flutter"}', 'yes');
insert into public.writing_samples (id, workspace_id, name, body)
  values ('aaaaaaaa-2222-0000-0000-000000000000', :a, 'Short', repeat('a', 50));
select test.sign_in(:ben);
insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values ('bbbbbbbb-1111-0000-0000-000000000000', :b, 'skill', '{"name":"Rust"}', 'yes');

-- Ben tries everything on Ana's workspace, table by table.
do $$
declare t record; n bigint;
begin
  for t in
    select c.relname, case when exists (select 1 from pg_attribute where attrelid = c.oid and attname = 'workspace_id')
      then 'workspace_id' else 'id' end as key
    from pg_class c where relnamespace = 'public'::regnamespace and relkind = 'r' and relname <> 'accounts'
  loop
    execute format('select count(*) from public.%I where %I = %L', t.relname, t.key, 'aaaaaaaa-0000-0000-0000-000000000000') into n;
    perform test.is(n, 0::bigint, 'another workspace is not readable: ' || t.relname);
  end loop;
end $$;
select test.is((select count(*) from public.accounts), 1::bigint, 'a person reads only their own account');
select test.is((select string_agg(name, ',') from public.people), 'Ben', 'names of strangers are not readable');
select test.is(public.current_plan(:a)::text, null, 'the plan of another workspace is not readable');
select test.is(test.touched($$update public.workspaces set name = 'Stolen' where id = 'aaaaaaaa-0000-0000-0000-000000000000'$$), 0, 'another workspace is not writable');
select test.is(test.touched($$update public.goals set projects_per_month = 9 where workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000'$$), 0, 'goals of another workspace are not writable');
select test.is(test.touched($$update public.onboarding set rates = 'done' where workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000'$$), 0, 'onboarding of another workspace is not writable');
select test.is(test.touched($$update public.profile_facts set fields = '{}' where id = 'aaaaaaaa-1111-0000-0000-000000000000'$$), 0, 'facts of another workspace are not writable');
select test.is(test.touched($$update public.writing_samples set name = 'x' where id = 'aaaaaaaa-2222-0000-0000-000000000000'$$), 0, 'samples of another workspace are not writable');
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'skill', '{}', 'yes')$$, '{42501}', 'a fact cannot be put into another workspace');
select test.refused($$insert into public.writing_samples (id, workspace_id, name, body)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'x', repeat('a', 60))$$, '{42501}', 'a sample cannot be put into another workspace');
select test.refused($$update public.profile_facts set workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000'$$, '{42501}', 'a fact cannot be moved to another workspace');

-- What no role may write.
select test.refused($$update public.entitlements set paid_plan = 'team'$$, '{42501}', 'nobody gives themselves a plan');
select test.refused($$insert into public.memberships values ('aaaaaaaa-0000-0000-0000-000000000000', 'b0000000-0000-0000-0000-000000000001', 'admin')$$, '{42501}', 'nobody adds themselves to a workspace');
select test.refused($$update public.memberships set role = 'owner'$$, '{42501}', 'nobody changes a role directly');
select test.refused($$insert into public.change_history (workspace_id, record_table, record_id, before) values ('bbbbbbbb-0000-0000-0000-000000000000', 'x', gen_random_uuid(), '{}')$$, '{42501}', 'history cannot be written');
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals, source)
  values (gen_random_uuid(), 'bbbbbbbb-0000-0000-0000-000000000000', 'skill', '{}', 'yes', 'file')$$, '{42501}', 'the source of a fact is set by the server');

-- Roles inside one workspace.
select test.sign_in(:mia);
select test.is(test.touched($$update public.profile_facts set use_in_proposals = 'ask' where id = 'aaaaaaaa-1111-0000-0000-000000000000'$$), 1, 'a member changes the profile');
select test.is(test.touched($$update public.workspaces set currency = 'EUR'$$), 0, 'a member does not change the workspace');
select test.is(test.touched($$update public.goals set projects_per_month = 3$$), 0, 'a member does not change the goals');
select test.is((select string_agg(name, ',' order by name) from public.people), 'Ana,Mia,Vic', 'a member sees the names of the team');
select test.sign_in(:vic);
select test.is((select count(*) from public.profile_facts), 1::bigint, 'a viewer reads the profile');
select test.is(test.touched($$update public.profile_facts set use_in_proposals = 'yes'$$), 0, 'a viewer does not change the profile');
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'skill', '{}', 'yes')$$, '{42501}', 'a viewer does not add to the profile');

-- Access ends at once.
reset role;
update public.memberships set state = 'removed' where account_id = :vic;
update public.memberships set state = 'paused' where account_id = :mia;
set role authenticated;
select test.is((select count(*) from public.workspaces), 0::bigint, 'a removed person reads nothing');
select test.sign_in(:mia);
select test.is((select count(*) from public.workspaces), 0::bigint, 'a paused person reads nothing');
select test.sign_in(null);
select test.is((select count(*) from public.workspaces), 0::bigint, 'a session without a person reads nothing');
select test.refused($$select public.create_workspace(gen_random_uuid(), 'Ghost')$$, '{42501}', 'a session without a person makes nothing');

-- History, limits and rules of the data.
select test.sign_in(:ana);
select test.is((select before ->> 'use_in_proposals' from public.change_history where record_id = 'aaaaaaaa-1111-0000-0000-000000000000'), 'yes', 'history keeps the value before');
select test.is((select changed_by from public.change_history where record_id = 'aaaaaaaa-1111-0000-0000-000000000000'), :mia::uuid, 'history keeps who changed it');
select test.is((select created_by from public.profile_facts where id = 'aaaaaaaa-1111-0000-0000-000000000000'), :ana::uuid, 'a fact keeps who added it');
insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  select gen_random_uuid(), :a, 'language', '{}', 'yes' from generate_series(1, 10);
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'language', '{}', 'yes')$$, '{23514}', 'at most 10 languages');
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'capacity', '{}', 'yes')$$, '{23514}', 'weekly capacity is private');
insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals) values (gen_random_uuid(), :a, 'role', '{}', 'yes');
select test.refused($$insert into public.profile_facts (id, workspace_id, kind, fields, use_in_proposals)
  values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'role', '{}', 'yes')$$, '{23514,23505}', 'one role only');
select test.refused($$update public.goals set income_minor = 500 where workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000'$$, '{23514}', 'an amount needs a currency');

-- The trial ends by itself; a paid plan counts until its last day.
reset role;
update public.entitlements set trial_ends_at = now() - interval '1 second' where workspace_id = :a;
select test.is(public.current_plan(:a)::text, 'free', 'after the trial the plan is Free');
update public.entitlements set paid_plan = 'team', access_until = now() + interval '1 day' where workspace_id = :a;
select test.is(public.current_plan(:a)::text, 'team', 'a paid plan is in force');
update public.entitlements set access_until = now() - interval '1 day' where workspace_id = :a;
select test.is(public.current_plan(:a)::text, 'free', 'an ended paid plan is Free');

-- Sync: a row of this transaction is not below the horizon until it commits.
begin;
update public.goals set projects_per_month = 4 where workspace_id = :b;
select test.is((select sync_id >= public.sync_horizon() from public.goals where workspace_id = :b), true, 'an open change is above the horizon');
commit;
select test.is((select sync_id < public.sync_horizon() from public.goals where workspace_id = :b), true, 'a finished change is below the horizon');

-- Deleting a person removes their account; what they wrote stays without a name.
delete from auth.users where id = :mia;
select test.is((select count(*) from public.accounts where id = :mia), 0::bigint, 'a deleted person has no account');
select test.is((select count(*) from public.change_history where changed_by is null and record_table = 'profile_facts') > 0, true, 'their changes stay without a name');
