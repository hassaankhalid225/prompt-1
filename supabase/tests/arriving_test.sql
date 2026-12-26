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
create function test.leads(way text) returns bigint language sql security definer as $$ select count(*) from public.leads where source = way and deleted_at is null $$;
create function test.lead(way text) returns jsonb language sql security definer as $$ select to_jsonb(l) from public.leads l where source = way order by created_at desc, id limit 1 $$;
create function test.later() returns void language sql security definer as $$ update private.form_entries set at = at - interval '11 minutes' $$;
create function test.enter(form text, answers jsonb, more jsonb default '{}', net text default 'net1', person text default 'none') returns jsonb language sql security definer as $$
  select public.form_entry(form, jsonb_build_object('seconds', 9, 'answers', answers) || more, net, person) $$;
grant execute on all functions in schema test to authenticated, anon;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :mia, 'member', 'active');
update public.entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id = :a;
select private.settle_plan(:a) \g /dev/null
insert into private.server_settings values ('intake_domain', 'in.example.com');
set role authenticated;

-- Forms
\set draft '{"heading":"Contact Northlight","button":"Send","thanks_title":"Thank you","fields":[{"id":"n","kind":"name","label":"Name","required":true},{"id":"e","kind":"email","label":"Email","required":true},{"id":"s","kind":"service","label":"Service","options":["Web site","Logo"]},{"id":"b","kind":"budget","label":"Budget","currency":"EUR","options":[{"label":"Up to 1,000","to":100000},{"label":"1,000 to 3,000","from":100000,"to":300000}]},{"id":"m","kind":"message","label":"Message","required":true}]}'
select test.sign_in(:mia);
select test.refused(format('select public.change_form(%L, %L)', :a, 'new'), array['42501'], 'a member makes no form');
select test.sign_in(:ana);
select public.change_form(:a, 'new', null, jsonb_build_object('name', 'Website', 'draft', :'draft'::jsonb || '{"fields":[]}')) -> 'form' ->> 'id' as form \gset
select key as key from public.lead_forms \gset
select test.is(public.change_form(:a, 'publish', :'form') ->> 'refused', 'name_and_email', 'a form asks for a name and an email');
select public.change_form(:a, 'save', :'form', jsonb_build_object('draft', :'draft'::jsonb, 'tags', '["site"]'::jsonb, 'by_email', true)) \g /dev/null
select test.is(public.change_form(:a, 'publish', :'form') ->> 'ok', 'true', 'and is published');
select test.is(public.change_form(:b, 'pause', :'form') ->> 'refused', null, 'x') where false;
select test.refused(format('select public.change_form(%L, %L, %L)', :b, 'pause', :'form'), array['42501'], 'another workspace does not touch it');
select test.refused(format('select public.form_entry(%L, %L, %L, %L)', :'key', '{}', 'x', 'passed'), array['42501'], 'only the function hands in an entry');
select test.refused('insert into public.lead_forms (workspace_id, name, draft) values (''aaaaaaaa-0000-0000-0000-000000000000'', ''x'', ''{}'')', array['42501'], 'a form is not written past the rules');
reset role;
select test.is(public.form_page(:'key') ->> 'business', 'Northlight', 'the page shows the business');
select test.is(public.form_page(:'key') ? 'workspace_id', false, 'and no more');
select test.is(public.form_page('nothing'), null, 'a wrong address shows nothing');
select test.is(test.enter(:'key', '{"n":"Sara","e":"nope","s":"Else","b":"7"}') -> 'wrong', '{"e":"email","s":"choice","b":"choice","m":"empty"}'::jsonb, 'each wrong field is named');
select test.is(test.enter(:'key', '{"n":"Sara","e":"Sara@holt.example","m":"Hi"}', '{"website2":"x"}') ->> 'state', 'thanks', 'a robot is thanked');
select test.is(test.leads('form'), 0::bigint, 'and nothing is stored');
select test.is(test.enter(:'key', '{"n":"Sara Holt","e":"Sara@Holt.example","s":"Web site","b":"1","m":"We need a site. See http://evil.example"}', '{"utm":{"campaign":"spring"}}') ->> 'state', 'thanks', 'a person is thanked');
select test.is(test.lead('form') ->> 'title', 'Web site for Sara Holt', 'the entry is a lead');
select test.is((test.lead('form') ->> 'value_minor') || '-' || (test.lead('form') ->> 'budget_max_minor') || (test.lead('form') ->> 'value_currency'), '100000-300000EUR', 'with its budget');
select test.is(test.lead('form') -> 'tags', '["site", "spring"]'::jsonb, 'and its tags');
select test.is((test.lead('form') ->> 'arrived') || (test.lead('form') ->> 'from_stranger') || (test.lead('form') ->> 'address_state'), 'truetruetyped', 'nobody proved the address');
select test.is((select count(*) from public.notices where account_id = :ana and kind = 'lead' and words = 'new:Web site for Sara Holt'), 1::bigint, 'the owner is told');
select test.is((select count(*) from private.letters where body::text like '%http://%' or body::text like '%evil.example%'), 0::bigint, 'the email about it has no link of the stranger');
select test.is(test.enter(:'key', '{"n":"Sara Holt","e":"sara@holt.example","m":"We need a site. See http://evil.example"}') ->> 'state', 'thanks', 'the same press again');
select test.is(test.leads('form'), 1::bigint, 'makes no second lead');
select test.enter(:'key', '{"n":"Bo","e":"bo@x.example","m":"One"}') \g /dev/null
select test.enter(:'key', '{"n":"Bo","e":"bo@x.example","m":"Two"}') \g /dev/null
select test.is(test.enter(:'key', '{"n":"Bo","e":"bo@x.example","m":"Three"}') ->> 'state', 'tries', 'the fourth in ten minutes is refused');
select test.enter(:'key', '{"n":"Zed","e":"zed@x.example","m":"http://a http://b http://c"}', '{}', 'net2') \g /dev/null
select test.is((select reason from public.held_items), 'spam', 'many links wait for a look');
set role authenticated; select test.sign_in(:ben);
select test.is((select count(*) from public.held_items), 0::bigint, 'another workspace sees no held item');
select test.refused(format('select public.take_held(%L, %L)', (select '00000000-0000-0000-0000-000000000000'), 'add'), array['42501'], 'nor takes one');
select test.sign_in(:mia);
select test.is(public.take_held((select id from public.held_items), 'add') ->> 'ok', 'true', 'a member adds it');
select test.is((select arrived::text || address_state from public.leads where client_name = 'Zed'), 'falsetyped', 'as by hand, and its address stays unproven');

-- The reader
reset role;
select test.is(jsonb_array_length(public.intake_work(50)), 4, 'the reader gets what is new');
select test.is(jsonb_array_length(public.intake_work(50)), 0, 'once');
select test.is(private.plain_link('https://www.X.com/a/?utm_source=b&id=4&ref=z#top'), 'x.com/a/?id=4', 'links are compared without their tails');
select id as lead from public.leads where client_name = 'Zed' \gset
select public.intake_done(:'lead', '{"value_minor":5000,"value_currency":"USD","skills":["Logo design"],"field_sources":{"value":"rules"}}', 12) \g /dev/null
select test.is((select value_minor || band || skills[1] from public.leads where id = :'lead'), '5000coldLogo design', 'and writes what it found');
select id as lead2 from public.leads where client_name = 'Sara Holt' \gset
select public.intake_done(:'lead2', '{"value_minor":5,"value_currency":"USD"}', 70) \g /dev/null
select test.is((select value_minor from public.leads where id = :'lead2'), 100000::bigint, 'but never over what the visitor chose');
select test.is(private.may_write_alone(:'lead2', 'sara@holt.example'), false, 'nothing goes to that address by itself');
insert into private.addresses (workspace_id, email, wrote_at) values (:a, 'sara@holt.example', now());
select test.is(private.may_write_alone(:'lead2', 'sara@holt.example'), true, 'until the person answered from it');
set role authenticated;
select test.refused(format('update public.leads set address_state = ''sender'' where id = %L', :'lead2'), array['23514'], 'a device cannot say that an address is proven');
select test.is(test.touched(format('update public.leads set address_state = null where id = %L', :'lead2')), 1, 'a person may say that it is right');

-- Webhooks
select test.refused(format('select public.change_hook(%L, %L, null, %L)', :a, 'new', 'Chat'), array['42501'], 'a member makes no endpoint');
select test.sign_in(:ana);
select public.change_hook(:a, 'new', null, 'Chat') as made \gset
select :'made'::jsonb ->> 'hook' as hook, :'made'::jsonb ->> 'token' as token, :'made'::jsonb ->> 'secret' as secret \gset
select test.is((select count(*) from public.lead_hooks where to_jsonb(lead_hooks)::text like '%' || :'token' || '%'), 0::bigint, 'the token is not in the table');
select test.refused('select * from private.hook_keys', array['42501'], 'and its hash cannot be read');
reset role;
select test.is(public.hook_open(:'hook', 'wrong'), null, 'a wrong token opens nothing');
select test.is(public.hook_open(:'hook', :'token'), jsonb_build_object('signed', true, 'secret', :'secret', 'state', 'open'), 'the right one gives what a signature needs');
select test.is(public.hook_take(:'hook', 'k1', null, '{"title":"Shop"}') ->> 'error', 'unauthorized', 'without a signature nothing comes in');
select test.is(public.hook_take(:'hook', 'k1', 's1', '{"title":"Shop","client_email":"lena@example.com"}') ->> 'status', 'created', 'a lead comes in');
select test.is(public.hook_take(:'hook', 'k1', 's1', '{"title":"Shop"}') ->> 'error', 'signature_reused', 'a copied request is refused');
select test.is(public.hook_take(:'hook', 'k1', 's2', '{"title":"Shop"}') ->> 'status', 'duplicate_request', 'the same key adds nothing');
select test.is(public.hook_take(:'hook', 'k2', 's3', null) ->> 'status', 'test_ok', 'a test adds nothing');
select test.is(test.leads('webhook'), 1::bigint, 'so there is one');
select test.is((test.lead('webhook') ->> 'from_stranger') || (test.lead('webhook') ->> 'via'), 'falseChat', 'from a tool of the workspace');
set role authenticated;
select test.is(jsonb_array_length(public.hook_log(:'hook')), 4, 'every request is listed');
select test.sign_in(:ben);
select test.refused(format('select public.hook_log(%L)', :'hook'), array['42501'], 'not for others');
select test.sign_in(:ana);
select public.change_hook(:a, 'renew', :'hook') \g /dev/null
reset role;
select test.is(public.hook_open(:'hook', :'token'), null, 'a new token ends the old one');

-- Email
set role authenticated;
select public.change_intake(:a, 'look') ->> 'address' as address \gset
select split_part(split_part(:'address', '@', 1), '-', 2) as box \gset
select test.is(:'address' like 'leads-%@in.example.com', true, 'the workspace has an address');
reset role;
select test.is(public.intake_mail('nobody', '{"id":"1"}'), null, 'an unknown address takes nothing');
select test.is(public.intake_mail(:'box', '{"id":"1","sender":"tom@new.example","name":"Tom","subject":"A shop","text":"Can you build one?","proven":true}') ->> 'result', 'held', 'a stranger waits');
select test.is(public.intake_mail(:'box', '{"id":"1","sender":"tom@new.example","subject":"A shop","text":"Can you build one?"}') ->> 'again', 'true', 'the same email comes once');
select test.is(public.intake_mail(:'box', '{"id":"2","sender":"ana@example.com","subject":"Fwd: Logo","text":"Need a logo","proven":true,"first":{"email":"kim@k.example","name":"Kim"}}') ->> 'result', 'added', 'an email forwarded by a member is a lead');
select test.is((test.lead('email') ->> 'title') || (test.lead('email') ->> 'client_email') || (test.lead('email') ->> 'address_state') || (test.lead('email') ->> 'arrived'), 'Logokim@k.examplereadfalse', 'of the person who wrote first');
select test.is(public.intake_mail(:'box', '{"id":"3","sender":"ana@example.com","subject":"Fake","text":"x"}') ->> 'result', 'held', 'a forged member waits');
set role authenticated;
select public.take_held((select id from public.held_items where sender = 'tom@new.example' and deleted_at is null), 'allow') \g /dev/null
reset role;
select test.is(public.intake_mail(:'box', '{"id":"4","sender":"tom@new.example","subject":"Another","text":"One more","proven":true}') ->> 'result', 'added', 'an allowed sender comes in');
select test.is(public.intake_mail(:'box', '{"id":"5","sender":"jobs@upwork.example","subject":"Job","text":"x","proven":true,"marketplace":"Upwork"}') ->> 'result', 'held', 'an alert of a marketplace waits');
select public.change_intake(:a, 'look') \g /dev/null
set role authenticated; select public.change_intake(:a, 'open') \g /dev/null
reset role;
select test.is(public.intake_mail(:'box', '{"id":"6","sender":"new@any.example","name":"New","subject":"Hello","text":"I need help","proven":true}') ->> 'result', 'added', 'an open address takes everybody');
select test.is((test.lead('email') ->> 'from_stranger') || (test.lead('email') ->> 'enquiry') || (test.lead('email') ->> 'address_state'), 'truetruesender', 'as an enquiry of a proven stranger');
select test.is(public.intake_mail(:'box', '{"id":"7","sender":"up@upwork.example","subject":"Job","text":"x","proven":true,"marketplace":"Upwork"}') ->> 'result', 'held', 'a marketplace still waits');
select test.is(public.intake_mail(:'box', '{"id":"8","sender":"a@any.example","subject":"Away","text":"x","automatic":true}') ->> 'result', 'automatic', 'an automatic reply is no lead');
select test.is(public.intake_mail(:'box', '{"id":"9","sender":"forwarding-noreply@google.com","subject":"Gmail Forwarding Confirmation","text":"code 123","proven":true}') ->> 'result', 'held', 'the confirmation of Gmail is kept to read');

-- Spreadsheets
set role authenticated; select test.sign_in(:mia);
\set imp '''cccccccc-0000-0000-0000-000000000001'''
select public.start_import(:a, :imp, 'old.csv', 3, 'Imported', 'fresh', 'I have the right to contact the people in this file.') \g /dev/null
select test.is(public.import_rows(:imp, '[{"n":1,"fields":{"title":"One"}},{"n":2,"skip":true}]') ->> 'last', '2', 'rows come in groups');
select test.is(public.import_rows(:imp, '[{"n":1,"fields":{"title":"One"}},{"n":3,"fields":{"title":"Three","client_email":"c@c.example"}}]') ->> 'last', '3', 'and never twice');
select test.is(test.leads('import'), 2::bigint, 'two leads');
select test.is((select added || '/' || skipped from public.imports), '2/1', 'counted');
select test.sign_in(:ben);
select test.refused(format('select public.import_rows(%L, %L)', :imp, '[]'), array['42501'], 'nobody else adds to it');
select test.refused(format('select public.undo_import(%L)', :imp), array['42501'], 'nor undoes it');
select test.sign_in(:mia);
update public.leads set stage = 'contacted' where title = 'Three' \g /dev/null
select test.is(public.undo_import(:imp), '{"ok":true,"removed":1,"kept":1}'::jsonb, 'undo keeps what was worked on');
select test.is(public.undo_import(:imp, true) ->> 'ok', 'true', 'and can be undone');
select test.is(test.leads('import'), 2::bigint, 'both are back');

select test.is(jsonb_array_length(public.lead_ways(:a) -> 'imports'), 1, 'all ways in one answer');
select test.is(public.lead_ways(:a) -> 'forms' -> 0 ->> 'entries', '4', 'with the entries of a form');
select test.is(public.lead_ways(:a) -> 'hooks', '[]'::jsonb, 'a member sees no endpoint');
select test.sign_in(:ben);
select test.refused(format('select public.lead_ways(%L)', :a), array['42501'], 'nor does another workspace see anything');
select public.report_abuse('form', :'key', 'This is not them') \g /dev/null

-- In turn
select test.sign_in(:ana);
select public.set_handout(:a, 'turns', array[:ana, :mia]::uuid[]) \g /dev/null
reset role;
select public.hook_take(:'hook', 'k3', 's4', '{"title":"T1"}') \g /dev/null
select public.hook_take(:'hook', 'k4', 's5', '{"title":"T2"}') \g /dev/null
select test.is((select count(distinct assigned_to) from public.leads where title in ('T1', 'T2')), 2::bigint, 'leads go to each in turn');

-- The end of a plan
update public.entitlements set paid_plan = 'free', state = 'none', access_until = null, trial_ends_at = now() - interval '1 day' where workspace_id = :a;
select private.settle_plan(:a) \g /dev/null
select test.is((select state from public.lead_forms), 'live', 'one form stays');
set role authenticated;
select test.is(public.change_form(:a, 'copy', :'form') ->> 'refused', 'plan', 'a second needs a plan');
select test.is(public.change_hook(:a, 'new', null, 'X') ->> 'refused', 'plan', 'a webhook too');
