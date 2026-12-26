\set ON_ERROR_STOP on
set client_min_messages = notice;

insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}'),
  ('d0000000-0000-0000-0000-000000000001', 'dana@tapish.example', '{"name":"Dana"}'),
  ('d0000000-0000-0000-0000-000000000002', 'omar@tapish.example', '{"name":"Omar"}'),
  ('d0000000-0000-0000-0000-000000000003', 'sue@tapish.example', '{"name":"Sue"}');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set dana '''d0000000-0000-0000-0000-000000000001'''
\set omar '''d0000000-0000-0000-0000-000000000002'''
\set sue '''d0000000-0000-0000-0000-000000000003'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''

-- Signs a member of staff in, with or without the second step.
create function test.staff(person uuid, proved timestamptz default now(), visit text default null) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', person::text, false);
  perform set_config('request.jwt.claims', jsonb_build_object('aal', case when proved is null then 'aal1' else 'aal2' end, 'session_id', coalesce(visit, person::text),
    'amr', case when proved is null then '[]'::jsonb else jsonb_build_array(jsonb_build_object('method', 'totp', 'timestamp', extract(epoch from proved)::bigint)) end)::text, false);
end $$;
create function test.letters(like_this text) returns bigint language sql security definer as $$ select count(*) from private.letters where subject like like_this $$;
create function test.scalar(query text) returns text language plpgsql security definer as $$ declare x text; begin execute query into x; return x; end $$;
create function test.clock(moment timestamptz default now()) returns integer language sql security definer as $$ select private.run_staff(moment) $$;
grant execute on all functions in schema test to authenticated, anon;

select test.is(private.first_staff('dana@tapish.example', 'Dana Cole'), 'Sign in at /admin within 48 hours.', 'the first person is added in the database');

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
insert into public.leads (id, workspace_id, title, captured_text) values ('a1000000-0000-0000-0000-000000000001', :a, 'Secret clinic app', 'The secret text of a lead') \g /dev/null

-- The door --------------------------------------------------------------------------------------
select test.is(public.staff_me() ->> 'no', 'not_staff', 'a customer is not staff');
select test.refused($$select public.staff_read('overview')$$, array['42501'], 'and reads nothing');
select test.refused($$select public.staff_change('set_ai', 'paused', '{"most":1}', 'just because I can')$$, array['42501'], 'and changes nothing');
select test.refused($$select private.staff_overview()$$, array['42501'], 'the inner functions are closed');
select test.refused($$select private.run_staff()$$, array['42501'], 'the job too');
select test.refused($$select * from private.staff$$, array['42501'], 'and the tables');
select test.staff(:dana, null);
select test.is(public.staff_me() ->> 'no', 'second_step', 'the code by email alone is not enough');
select test.refused($$select public.staff_read('overview')$$, array['42501'], 'nothing opens before the second step');
select test.staff(:dana, now() - interval '13 hours');
select test.is(public.staff_me() ->> 'no', 'signed_out', 'a session ends after 12 hours');
select test.staff(:dana);
select test.is(public.staff_me() ->> 'role', 'super', 'with both steps the door opens');
select test.is(public.staff_me() ->> 'number', 'S-001', 'staff have a number');
reset role; update private.staff_visits set last_at = now() - interval '31 minutes'; set role authenticated;
select test.is(public.staff_me() ->> 'no', 'signed_out', 'and after 30 minutes without use');
reset role; delete from private.staff_visits; set role authenticated;
select test.refused(format('select public.create_workspace(%L, %L)', 'dddddddd-0000-0000-0000-000000000000', 'Mine'), array['23514'], 'staff cannot be a customer too');

-- Roles -----------------------------------------------------------------------------------------
select test.refused($$select public.staff_change('staff_add', 'ana@northlight.example', '{"name":"Ana","role":"support"}', 'she would like to help')$$, array['23514'], 'a customer cannot become staff');
select public.staff_change('staff_add', 'omar@tapish.example', '{"name":"Omar Said","role":"support"}', 'helps with messages') \g /dev/null
select public.staff_change('staff_add', 'Sue@tapish.example', '{"name":"Sue Park","role":"operator"}', 'runs the servers') \g /dev/null
select test.is(test.letters('You were added to the staff%'), 2::bigint, 'both get an email');
select test.staff(:omar);
select test.is(public.staff_me() ->> 'role', 'support', 'the invited person signs in');
select test.refused($$select public.staff_read('staff')$$, array['42501'], 'Support does not see the staff list');
select test.refused(format($$select public.staff_change('give_plan', %L, '{"plan":"pro","until":"2030-01-01"}', 'a nice person asked')$$, :a), array['42501'], 'and gives no plan');
select test.refused(format($$select public.staff_change('suspend', %L, '{}', 'I do not like them')$$, :a), array['42501'], 'and suspends nobody');
select test.staff(:sue);
select test.is(public.staff_me() ->> 'role', 'operator', 'an operator signs in');
select test.refused($$select public.staff_change('set_ai', 'paused', '{"most":1}', 'to see what happens')$$, array['42501'], 'an operator does not change the AI');
select test.refused($$select public.staff_change('drop_everything', '', '{}', 'a reason that is long')$$, array['23514'], 'an unknown action is refused');

-- Reading: facts and never content ------------------------------------------------------------------
select test.is((public.staff_read('overview') -> 'workspaces' ->> 3)::integer, 2, 'the overview counts workspaces');
select test.is((public.staff_read('overview') -> 'accounts' ->> 3)::integer, 2, 'and accounts without staff');
select test.is(jsonb_array_length(public.staff_read('overview') -> 'days'), 30, 'with 30 days');
select test.is((public.staff_read('workspaces') ->> 'count')::integer, 2, 'the list has both');
select test.is(public.staff_read('workspaces', '{"words":"ana@northlight.example"}') #>> '{rows,0,name}', 'Northlight', 'found by the whole address');
select test.is((public.staff_read('workspaces', '{"words":"ana@"}') ->> 'count')::integer, 0, 'a part of an address finds nobody');
select test.is((public.staff_read('workspaces', '{"words":"north"}') ->> 'count')::integer, 1, 'a part of the name does');
select test.is((public.staff_read('workspaces', '{"plan":"trial","state":"trial"}') ->> 'count')::integer, 2, 'both are in the trial');
select test.is(public.staff_read('workspace', jsonb_build_object('id', :a)) #>> '{counts,Leads}', '1', 'a workspace shows counts');
select test.is(position('ecret' in public.staff_read('workspace', jsonb_build_object('id', :a))::text), 0, 'and no content');
select test.is((public.staff_read('accounts') ->> 'count')::integer, 2, 'the list of accounts leaves out staff');
select test.is(public.staff_read('account', jsonb_build_object('id', :ana)) ->> 'email', 'ana@northlight.example', 'an account opens');
select test.is(jsonb_typeof(public.staff_read(what)), kind, what || ' loads') from (values ('subscriptions', 'object'), ('flags', 'array'), ('ai', 'object'), ('problems', 'object'), ('deliveries', 'object'), ('automation', 'object'), ('blocked', 'object'), ('deletions', 'array'), ('tickets', 'object'), ('log', 'object')) x (what, kind);
select test.is(position('sue@tapish.example' in (public.staff_read('deliveries') -> 'rows')::text), 0, 'addresses in the log of emails are masked');

-- Limits, plans, trial ----------------------------------------------------------------------------------
select test.refused(format($$select public.staff_change('limit', %L, '{"kind":"drafts","most":90}', 'short')$$, :a), array['23514'], 'a change needs a reason');
select test.refused(format($$select public.staff_change('limit', %L, '{"kind":"drafts","most":90,"until":"2090-01-01"}', 'for a big month of work')$$, :a), array['23514'], 'and an end within a year');
select test.refused(format($$select public.staff_change('limit', %L, jsonb_build_object('kind','drafts','most',3,'until',now()+interval '5 days'), 'to slow them down')$$, :a), array['23514'], 'below the plan is not for an operator');
select public.staff_change('limit', :a, jsonb_build_object('kind', 'drafts', 'most', 90, 'until', now() + interval '10 days'), 'for a big month of work') \g /dev/null
select test.sign_in(:ana);
select test.is(public.billing_state(:a) #>> '{limits,drafts}', '90', 'the owner sees the new limit');
select test.is(public.billing_state(:a) #>> '{given,0,kind}', 'drafts', 'and that it was given');
select test.is(public.ai_state(:a) #>> '{limits,drafts}', '90', 'it counts for the AI');
select test.is((select count(*) from public.notices where kind = 'support' and words like 'did:%90%'), 1::bigint, 'and was told');
select test.sign_in(:ben);
select test.is(public.ai_state(:b) #>> '{limits,drafts}', '40', 'another workspace keeps its own');
select test.clock() \g /dev/null
select test.is(test.letters('A change by Tapish support ends%'), 0::bigint, 'nothing ends soon');
select test.clock(now() + interval '8 days') \g /dev/null
select test.clock(now() + interval '8 days') \g /dev/null
select test.is(test.letters('A change by Tapish support ends%'), 1::bigint, 'three days before the end the owner is told once');
select test.clock(now() + interval '11 days') \g /dev/null
select test.sign_in(:ana);
select test.is(public.ai_state(:a) #>> '{limits,drafts}', '40', 'after its end the plan counts again');
select test.staff(:sue);
select public.staff_change('give_plan', :a, jsonb_build_object('plan', 'team', 'until', now() + interval '20 days', 'category', 'tester'), 'tests the team features') \g /dev/null
select test.is(public.staff_read('workspace', jsonb_build_object('id', :a)) #>> '{plan,plan}', 'team', 'a plan can be given for a time');
select public.staff_change('end_limit', :a, '{"kind":"plan"}', 'the test is finished') \g /dev/null
select test.is(public.staff_read('workspace', jsonb_build_object('id', :a)) #>> '{plan,plan}', 'trial', 'and taken back');
select public.staff_change('extend_trial', :a, '{"days":10}', 'was ill for a week') \g /dev/null
select test.is(test.scalar($$select (trial_ends_at > now() + interval '30 days')::text from public.entitlements where workspace_id = 'aaaaaaaa-0000-0000-0000-000000000000'$$), 'true', 'the trial gets longer');

-- Switches ------------------------------------------------------------------------------------------------
select test.sign_in(:ana);
select test.is(public.workspace_state(:a) #>> '{flags,assistant}', 'true', 'every feature is on at the start');
select test.refused(format('select public.workspace_state(%L)', :b), array['42501'], 'only for the own workspace');
select test.staff(:sue);
select public.staff_change('set_flag', 'assistant', '{"state":"off"}', 'it answers wrongly today') \g /dev/null
select test.sign_in(:ana);
select test.is(public.workspace_state(:a) #>> '{flags,assistant}', 'false', 'a switch turns it off');
select test.is(public.assistant_start(:a, gen_random_uuid(), gen_random_uuid(), 'Hello there') ->> 'refused', 'not_available', 'on the server too');
select test.staff(:sue);
select public.staff_change('set_flag', 'assistant', '{"state":"listed"}', 'only for two testers') \g /dev/null
select public.staff_change('flag_room', :a, '{"key":"assistant","on":true}', 'one of the testers') \g /dev/null
select test.sign_in(:ana);
select test.is(public.workspace_state(:a) #>> '{flags,assistant}', 'true', 'on for a listed workspace');
select test.sign_in(:ben);
select test.is(public.workspace_state(:b) #>> '{flags,assistant}', 'false', 'and off for the others');
select test.staff(:sue);
select public.staff_change('set_flag', 'assistant', '{"state":"share","share":100,"least_version":"1.4.0"}', 'the new version for all') \g /dev/null
select test.sign_in(:ben);
select test.is(public.workspace_state(:b, '1.3.9+12') #>> '{flags,assistant}', 'false', 'an old app does not get it');
select test.is(public.workspace_state(:b, '1.10.0') #>> '{flags,assistant}', 'true', 'a newer one does');
select test.staff(:sue);
select public.staff_change('set_flag', 'purchases', '{"state":"off"}', 'the payment service is down') \g /dev/null
select test.sign_in(:ben);
select test.refused(format('select public.billing_person(%L)', :b), array['23514'], 'buying can be switched off');

-- Messages to a person ----------------------------------------------------------------------------------------
select test.sign_in(:ana);
select test.refused($$select public.ask_support('problem', 'short')$$, array['23514'], 'a message needs some words');
select test.is(public.ask_support('problem', 'My invoice shows the wrong total.', null, :a, '{"version":"1.0.0","secret":"x"}'), 'T-1001', 'a message gets a reference');
select test.is(test.letters('We have your message%'), 1::bigint, 'and a copy by email');
select public.ask_support('idea', 'Please add a darker theme.', 'someone@else.example', :b) \g /dev/null
select test.is(test.letters('We have your message%'), 1::bigint, 'no copy goes to an address of somebody else');
select test.is(test.scalar('select workspace_id::text from private.tickets where no = 1002'), null, 'nor is the workspace of others noted');
select test.staff(:omar);
select test.is((public.staff_read('tickets', '{"state":"new"}') ->> 'count')::integer, 2, 'staff see it');
select set_config('test.ticket', public.staff_read('tickets', '{"topic":"problem"}') #>> '{rows,0,id}', false) \g /dev/null
select test.is(public.staff_read('ticket', jsonb_build_object('id', current_setting('test.ticket'))) -> 'about', '{"version": "1.0.0"}'::jsonb, 'only the known details are kept');
-- A suggested answer.
select test.is(public.suggest_start(current_setting('test.ticket')::uuid) ->> 'refused', 'off_person', 'no suggestion for who has not turned on AI help');
reset role;
update public.accounts set ai_help = true where id = :ana;
update public.workspaces set ai_help = true where id = :a;
set role authenticated;
select test.staff(:omar);
select test.is(public.suggest_start(current_setting('test.ticket')::uuid), '{"topic": "problem", "words": "My invoice shows the wrong total."}'::jsonb, 'the AI sees the topic and the words only');
select test.is(public.suggest_start(current_setting('test.ticket')::uuid) ->> 'refused', 'running', 'one at a time');
select test.refused(format($$select public.suggest_done(%L, '{"text":"x"}', '{}')$$, current_setting('test.ticket')), array['42501'], 'staff cannot write a suggestion themselves');
reset role;
select public.suggest_done(current_setting('test.ticket')::uuid, '{"text":"Look at the lines.","articles":["tax-lines"]}', '{"model":"m","cost_micros":700,"outcome":"ok"}') \g /dev/null
select test.is((select micros from private.ai_spend where workspace_id is null and month = private.this_month()) >= 700 and not exists (select 1 from private.ai_spend where workspace_id = :a and micros = 700), true, 'its cost is ours, not theirs');
set role authenticated;
select test.staff(:omar);
select test.is(public.staff_read('ticket', jsonb_build_object('id', current_setting('test.ticket'))) #>> '{suggestion,text}', 'Look at the lines.', 'staff read the suggestion');
select test.sign_in(:ana);
select test.is(public.my_tickets()::text like '%Look at the lines%', false, 'the person does not');
select test.refused(format('select public.suggest_start(%L)', current_setting('test.ticket')), array['42501'], 'and cannot ask for one');
select test.staff(:omar);
select test.refused(format($$select public.staff_change('ticket_reply', %L, '{"words":"Hello Ana","seen":3}')$$, current_setting('test.ticket')), array['23514'], 'a reply to a changed conversation is stopped');
select public.staff_change('ticket_reply', current_setting('test.ticket'), '{"words":"Hello Ana, please load the page again.","seen":0}') \g /dev/null
select test.is(test.letters('Re: your message to Tapish (T-1001)'), 1::bigint, 'the reply goes by email');
select test.sign_in(:ana);
select test.is(public.my_tickets() #>> '{1,replies,0,words}' is not null or public.my_tickets() #>> '{0,replies,0,words}' is not null, true, 'and stands in the app');
select test.is(public.my_tickets()::text like '%S-00%', false, 'without the number of the person');
select public.answer_ticket(current_setting('test.ticket')::uuid, 'It works, thank you') \g /dev/null
select test.is((select x ->> 'state' from jsonb_array_elements(public.my_tickets()) x where x ->> 'ref' = 'T-1001'), 'new', 'an answer opens it again');
select test.sign_in(:ben);
select test.refused(format('select public.answer_ticket(%L, %L)', current_setting('test.ticket'), 'Me too'), array['42501'], 'nobody writes in the message of another');
select test.is(public.my_tickets(), '[]'::jsonb, 'or reads it');
set role anon;
select test.sign_in(null);
select test.refused($$select public.ask_support('account', 'I cannot sign in any more.')$$, array['23514'], 'without an account an address is needed');
select public.ask_support('account', 'I cannot sign in any more.', 'ana@northlight.example') \g /dev/null
select public.ask_support('account', 'I cannot sign in any more.', 'ana@northlight.example') \g /dev/null
select public.ask_support('account', 'I cannot sign in any more.', 'ana@northlight.example') \g /dev/null
select test.refused($$select public.ask_support('account', 'I cannot sign in any more.', 'ana@northlight.example')$$, array['23514'], 'three messages a day from one network');
select test.refused($$select public.report_abuse('email', 'nothing', 'This is spam')$$, array['23514'], 'a report needs a link that exists');
select test.refused($$select public.staff_me()$$, array['42501'], 'the staff functions are closed without an account');
select public.report_problem('TypeError', 'package:tapish/main.dart:12', 'web', '1.0.0', '/today') \g /dev/null
reset role;
insert into private.stop_links (key, workspace_id, email, kind, sender_name) values ('stop-1', :a, 'lee@example.com', 'all', 'Ana') \g /dev/null
set role anon;
select public.report_abuse('email', 'stop-1', 'I never asked for this email') \g /dev/null
set role authenticated;
select test.staff(:omar);
select test.is(public.staff_read('tickets', '{"topic":"abuse"}') #>> '{rows,0,workspace}', 'Northlight', 'a report names the workspace');

-- Errors -------------------------------------------------------------------------------------------------------
select test.sign_in(:ana);
select public.report_problem('StateError', 'package:tapish/x.dart:5', 'server', '1.2.0', '/leads', :a) \g /dev/null
select public.report_problem('Bad: ana@northlight.example said "hello"', 'what?? a secret', 'web', '1.2.0', '/leads/a1000000-0000', :b) \g /dev/null
select test.staff(:sue);
select test.is(position('ana@' in public.staff_read('problems')::text), 0, 'words that do not look like an error are not kept');
select test.is((select x ->> 'platform' from jsonb_array_elements(public.staff_read('problems') -> 'rows') x where x ->> 'kind' = 'StateError'), 'other', 'the app cannot speak for the server');
select set_config('test.problem', (select x ->> 'id' from jsonb_array_elements(public.staff_read('problems') -> 'rows') x where x ->> 'kind' = 'StateError'), false) \g /dev/null
select public.staff_change('problem', current_setting('test.problem'), '{"state":"fixed","fixed_in":"1.3.0"}', 'fixed in the next version') \g /dev/null
select test.sign_in(:ana);
select public.report_problem('StateError', 'package:tapish/x.dart:5', 'other', '1.2.0', '/leads', :a) \g /dev/null
select test.staff(:sue);
select test.is(public.staff_read('problem', jsonb_build_object('id', current_setting('test.problem'))) ->> 'state', 'fixed', 'an old version may still have it');
select test.sign_in(:ana);
select public.report_problem('StateError', 'package:tapish/x.dart:5', 'other', '1.3.0', '/leads', :a) \g /dev/null
select test.staff(:sue);
select test.is(public.staff_read('problem', jsonb_build_object('id', current_setting('test.problem'))) ->> 'state', 'back', 'in the fixed version it came back');
select test.refused($$select public.server_problem('X', 'y')$$, array['42501'], 'only the server reports for the server');

-- Support access --------------------------------------------------------------------------------------------------
select test.refused(format($$select public.staff_read('view', '{"id":"%s","kind":"leads"}')$$, :a), array['23514'], 'nobody looks without the owner');
select public.staff_change('ask_access', :a, '{}', 'Invoice shows the wrong total') \g /dev/null
select test.refused(format($$select public.staff_read('view', '{"id":"%s","kind":"leads"}')$$, :a), array['23514'], 'asking opens nothing');
select test.sign_in(:ben);
select test.refused(format('select public.set_support_access(%L, 24)', :a), array['42501'], 'only the owner allows it');
select test.sign_in(:ana);
select test.is(public.support_access(:a) #>> '{asked,why}', 'Invoice shows the wrong total', 'the owner reads why');
select test.refused(format('select public.set_support_access(%L, 1000)', :a), array['23514'], 'at most a week');
select public.set_support_access(:a, 24) \g /dev/null
select test.staff(:omar);
select test.is(public.staff_read('view', jsonb_build_object('id', :a, 'kind', 'leads')) #>> '{rows,0,title}', 'Secret clinic app', 'now staff can look');
select test.is(public.staff_read('view', jsonb_build_object('id', :a, 'kind', 'leads', 'record', 'a1000000-0000-0000-0000-000000000001')) #>> '{record,captured_text}', 'The secret text of a lead', 'and open a record');
select test.refused(format($$select public.staff_read('view', '{"id":"%s","kind":"chat_messages"}')$$, :a), array['23514'], 'never the talks with the assistant');
select test.refused(format($$select public.staff_read('view', '{"id":"%s","kind":"leads"}')$$, :b), array['23514'], 'never another workspace');
select test.is(test.touched($$update public.leads set title = 'Changed'$$), 0, 'and changes nothing');
select test.sign_in(:ana);
select test.is(jsonb_array_length(public.support_access(:a) -> 'looks'), 2, 'the owner sees each look');
select test.is(public.support_access(:a) #>> '{looks,0,staff}', 'Omar (S-002)', 'with who it was');
select public.set_support_access(:a, null) \g /dev/null
select test.staff(:omar);
select test.refused(format($$select public.staff_read('view', '{"id":"%s","kind":"leads"}')$$, :a), array['23514'], 'the owner ends it at once');

-- Suspension ---------------------------------------------------------------------------------------------------------
select test.staff(:dana);
select public.staff_change('suspend', :a, '{}', 'sends unwanted emails') \g /dev/null
select test.sign_in(:ana);
select test.is(public.workspace_state(:a) ->> 'suspended', 'sends unwanted emails', 'the workspace learns why');
select test.is((select count(*) from public.leads), 1::bigint, 'reading still works');
select test.refused(format($$insert into public.leads (id, workspace_id, title) values (gen_random_uuid(), %L, 'New')$$, :a), array['42501'], 'writing does not');
select test.is(public.assistant_start(:a, gen_random_uuid(), gen_random_uuid(), 'Hello there') ->> 'refused', 'no_permission', 'nor the assistant');
select test.staff(:dana);
select public.staff_change('restore', :a, '{}', 'the list was cleaned') \g /dev/null
select test.sign_in(:ana);
insert into public.leads (id, workspace_id, title) values (gen_random_uuid(), :a, 'New') \g /dev/null
select test.is((select count(*) from public.leads), 2::bigint, 'after the return it works again');

-- Sending, the list for all, accounts -----------------------------------------------------------------------------------
select test.staff(:omar);
select public.staff_change('pause_sending', :a, '{"days":3}', 'many complaints today') \g /dev/null
select test.refused(format($$select public.staff_change('resume_sending', %L, '{}', 'they said sorry')$$, :a), array['42501'], 'Support pauses but does not end a pause');
select test.staff(:sue);
select test.is(jsonb_array_length(public.staff_read('automation') -> 'paused'), 1, 'the pause is listed');
select public.staff_change('resume_sending', :a, '{}', 'they cleaned the list') \g /dev/null
select public.staff_change('block', 'Lee@Example.com', '{"reason":"asked"}', 'asked by email on Monday') \g /dev/null
select test.is(public.staff_read('blocked', '{"words":"lee@example.com"}') #>> '{found,reason}', 'asked', 'an address is on the list for all');
select test.is(position('lee@' in public.staff_read('blocked')::text), 0, 'only a mask is shown');
select test.is(test.scalar(format('select private.blocked_for(%L, %L)', :b, 'lee@example.com')), 'complained', 'no workspace writes to it');
select test.refused($$select public.staff_change('unblock', 'lee@example.com', '{}', 'they want it back now')$$, array['23514'], 'only the person can ask to come off');
select public.staff_change('unblock', 'lee@example.com', '{"owner_asked":true}', 'asked in T-1005 by the owner') \g /dev/null
select test.is(test.scalar(format('select private.blocked_for(%L, %L)', :b, 'lee@example.com')), null, 'then it is off');
reset role; insert into auth.sessions (user_id) values (:ana); set role authenticated;
select public.staff_change('sign_out', :ana, '{}', 'lost the laptop today') \g /dev/null
select test.is(test.scalar($$select count(*)::text from auth.sessions$$), '0', 'a person is signed out everywhere');
select test.staff(:dana);
select public.staff_change('account_suspend', :ana, '{}', 'used for a scam page') \g /dev/null
select test.is(public.staff_read('account', jsonb_build_object('id', :ana)) ->> 'state', 'suspended', 'an account can be suspended');
select public.staff_change('account_restore', :ana, '{}', 'it was a mistake of ours') \g /dev/null
select test.refused(format($$select public.staff_change('account_suspend', %L, '{}', 'a fight in the office')$$, :sue), array['23514'], 'staff are not in this list');
select public.staff_change('set_ai', 'budget_product', '{"most":300}', 'less money this month') \g /dev/null
select test.is(public.staff_read('ai') #>> '{settings,budget_product}', '300', 'the budget changes');
select public.staff_change('set_plan_limit', 'pro:drafts', '{"most":50}', 'a better offer for all') \g /dev/null
select test.sign_in(:ben);
select test.is(public.ai_state(:b) #>> '{limits,drafts}', '50', 'and the limits of a plan');

-- The last Super admin and the log ------------------------------------------------------------------------------------------
select test.staff(:dana);
select set_config('test.dana', (select x ->> 'id' from jsonb_array_elements(public.staff_read('staff')) x where x ->> 'me' = 'true'), false), set_config('test.sue', (select x ->> 'id' from jsonb_array_elements(public.staff_read('staff')) x where x ->> 'name' = 'Sue Park'), false) \g /dev/null
select test.refused(format($$select public.staff_change('staff_role', %L, '{"role":"support"}', 'I need a holiday')$$, current_setting('test.dana')), array['23514'], 'nobody changes their own role');
select public.staff_change('staff_role', current_setting('test.sue'), '{"role":"super"}', 'a second one is needed') \g /dev/null
select test.staff(:sue);
select public.staff_change('staff_suspend', current_setting('test.dana'), '{}', 'left the company today') \g /dev/null
select test.staff(:dana);
select test.is(public.staff_me() ->> 'no', 'suspended', 'a suspended person is out');
select test.staff(:sue);
select test.is((public.staff_read('log') ->> 'count')::integer > 20, true, 'every change is in the log');
select test.is(public.staff_read('log', '{"action":"suspend"}') #>> '{rows,0,reason}', 'sends unwanted emails', 'with its reason');
select test.staff(:omar);
select test.is((select count(*) from jsonb_array_elements(public.staff_read('log') -> 'rows') x where x ->> 'staff_name' <> 'Omar Said'), 0::bigint, 'others see their own lines only');
reset role;
select test.refused($$update private.staff_log set reason = 'nothing happened'$$, array['42501'], 'nobody rewrites the log');
select test.refused($$delete from private.staff_log$$, array['42501'], 'or deletes from it');

-- Alerts ----------------------------------------------------------------------------------------------------------------------
delete from private.ai_spend where workspace_id is null; insert into private.ai_spend (month, workspace_id, micros) values (private.this_month(), null, 250000000) \g /dev/null
select private.run_staff() \g /dev/null
select private.run_staff() \g /dev/null
select test.is((select count(*) from private.letters where subject = 'Urgent: AI has used 83% of the monthly budget of $300.'), 1::bigint, 'an alert goes out once a day');
