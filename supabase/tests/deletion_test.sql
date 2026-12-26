\set ON_ERROR_STOP on
\set QUIET on
set client_min_messages = notice;
insert into auth.users (id, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', '{"name":"Ana"}'),
  ('b0000000-0000-0000-0000-000000000001', '{"name":"Ben"}'),
  ('c0000000-0000-0000-0000-000000000001', '{"name":"Cem"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set cem '''c0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
set role authenticated;
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
insert into public.leads (id, workspace_id, title) values ('aaaaaaaa-1111-0000-0000-000000000000', :a, 'Clinic app');
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role) values (:b, :cem, 'member'), (:b, :ana, 'member');
set role authenticated;

select test.sign_in(:ana);
select test.refused('select public.request_account_deletion()', '{42501}', 'a deletion needs a sign-in of the last 10 minutes');
select test.signed_in_at(now() - interval '11 minutes');
select test.refused('select public.request_account_deletion()', '{42501}', 'eleven minutes ago is too long');
select test.refused('update public.accounts set deletion_requested_at = now()', '{42501}', 'the column cannot be written directly');
select test.signed_in_at(now() - interval '2 minutes');
select test.is(public.request_account_deletion() > now() + interval '29 days', true, 'the person has 30 days');
select test.is(public.request_account_deletion() > now() + interval '29 days', true, 'asking again is answered');
select test.is((select count(*) from public.workspaces), 0::bigint, 'their workspace is closed, also to them');
select test.is((select count(*) from public.leads), 0::bigint, 'and so are its leads');
select test.is((select count(*) from public.accounts where deletion_requested_at is not null), 1::bigint, 'the account says so');
select public.keep_account();
select test.is((select count(*) from public.leads), 1::bigint, 'keeping the account brings everything back');
select test.is((select count(*) from public.memberships where workspace_id = :b), 0::bigint, 'but not the places in workspaces of others');

select test.sign_in(:ben);
select test.signed_in_at(now());
select test.refused('select public.request_account_deletion()', '{23514}', 'an owner with other people decides about them first');
select test.refused('select private.remove_deleted()', '{42501}', 'nobody can start the final removal');

select test.sign_in(:ana);
select test.signed_in_at(now());
select public.request_account_deletion() \g /dev/null
reset role;
select test.is(private.remove_deleted(), 0, 'nothing is removed before 30 days');
update public.accounts set deletion_requested_at = now() - interval '31 days' where id = :ana;
update public.workspaces set deletion_requested_at = now() - interval '31 days' where id = :a;
-- The clock runs without a signed-in person.
select test.sign_in(null);
select test.is(private.remove_deleted(), 1, 'after 30 days it is');
select test.is((select count(*) from auth.users where id = :ana), 0::bigint, 'the sign-in is gone');
select test.is((select count(*) from public.leads), 0::bigint, 'the leads are gone');
select test.is((select count(*) from public.workspaces), 1::bigint, 'other workspaces are untouched');
