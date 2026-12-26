\set ON_ERROR_STOP on
set client_min_messages = notice;
insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 'ana@northlight.example', '{"name":"Ana Reyes"}'),
  ('b0000000-0000-0000-0000-000000000001', 'ben@harbour.example', '{"name":"Ben"}');
insert into private.server_settings values ('site_url', 'https://app.example/');
\set ana '''a0000000-0000-0000-0000-000000000001'''
\set ben '''b0000000-0000-0000-0000-000000000001'''
\set a '''aaaaaaaa-0000-0000-0000-000000000000'''
\set b '''bbbbbbbb-0000-0000-0000-000000000000'''
\set lead '''11111111-0000-0000-0000-000000000001'''
\set cl '''cccccccc-0000-0000-0000-000000000001'''

-- Amounts: the cases of packages/paper ----------------------------------------------------
create temp table cases (doc jsonb);
\set cases `cat "$PAPER_CASES"`
insert into cases values (:'cases'::jsonb);
select test.is((select jsonb_object_agg(k, private.work_out(c -> 'content') -> k) from jsonb_object_keys(c -> 'expect') k), c -> 'expect', 'amounts: ' || (c ->> 'name')) from cases, jsonb_array_elements(doc) c;
select test.is(private.write_money(-1234567, 'KWD', 'pointComma'), U&'KWD\00A0-1.234,567', 'an amount with three decimals');
select test.is(private.write_money(5, 'JPY', 'commaPoint'), U&'JPY\00A05', 'and one without');
select test.is(private.write_money(150000, 'USD', 'apostrophePoint'), U&'USD\00A01''500.00', 'and with an apostrophe');
select test.is(private.next_run('2027-01-31', 'month', '2027-01-31'), '2027-02-28'::date, 'a month without that day ends on its last day');
select test.is(private.next_run('2027-01-31', 'month', '2027-02-28'), '2027-03-31'::date, 'and the next one is on the day again');
select test.is(private.fill_days('{month} {year}, before {previous_month}', '2027-01-31'), 'January 2027, before December', 'words that fill in');

create function test.key(paper uuid) returns text language sql security definer as $$ select k.key from private.paper_links k where k.paper_id = paper $$;
create function test.content(more jsonb default '{}') returns jsonb language sql as $$
  select '{"sections":[{"id":"1","title":"Approach","body":"We build it."}],"items":[{"id":"a","name":"Site","qty":1000,"price":100000},{"id":"b","name":"Care","qty":1000,"price":20000,"optional":true}],
    "taxes":[{"label":"VAT","rate":20000}],"deposit":{"percent":5000}}'::jsonb || more $$;
create function test.send(paper uuid, total bigint, more jsonb default '{}') returns jsonb language sql as $$
  select public.send_paper(paper, jsonb_build_object('how', 'email', 'email', 'Sara@Clinic.example', 'name', 'Sara Holt', 'subject', 'For you: {{paper.number}}', 'body', 'Here it is: {{paper.link}}',
    'site', 'https://app.example', 'total', total, 'confirmed', true, 'why', 'business') || more) $$;
create function test.fresh() returns void language sql security definer as $$ delete from private.paper_tries where true $$;
create function test.of(paper uuid, field text) returns text language sql security definer as $$ select to_jsonb(p) ->> field from public.papers p where p.id = paper $$;
create function test.made(kind text) returns uuid language sql security definer as $$ select p.id from public.papers p where p.kind = $1 and p.from_id is not null and p.deleted_at is null order by p.created_at desc limit 1 $$;
grant execute on all functions in schema test to authenticated, anon;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
update public.workspaces set address = '1 Long Street, Leeds';
insert into public.leads (id, workspace_id, title, source, client_name, client_company, client_email) values (:lead, :a, 'A site for the clinic', 'typed', 'Sara Holt', 'Clinic Ltd', 'sara@clinic.example');

-- A proposal ------------------------------------------------------------------------------------
\set p '''50000000-0000-0000-0000-000000000001'''
insert into public.papers (id, workspace_id, kind, lead_id, title, currency, content, ends_on) values (:p, :a, 'proposal', :lead, 'A site for the clinic', 'GBP', test.content(), current_date + 14);
select test.is(test.of(:p, 'total_minor'), '120000', 'the sum is worked out by the database');
select test.refused($$insert into public.papers (id, workspace_id, kind, title, currency, number) values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'invoice', '', 'GBP', 'X')$$, array['42501'], 'a device gives no number');
select test.refused($$update public.papers set status = 'accepted'$$, array['42501'], 'and no status');
select test.refused($$update public.papers set content = '{"items":[{"price":1.5}]}'$$, array['23514'], 'half a cent is refused');
select test.refused($$update public.papers set content = '{"pay":{"link":"javascript:alert(1)"}}'$$, array['23514'], 'a payment link is a web address');
select test.is(test.send(:p, 1) ->> 'refused', 'total', 'another sum than the one on the screen is not sent');
select test.is(test.send(:p, 120000, '{"confirmed":false}') ->> 'refused', 'review', 'the first email to an address is looked at');
select test.is(test.of(:p, 'number'), null, 'and nothing has happened');
select test.is(test.send(:p, 120000) ->> 'number', 'P-0001', 'then it is sent');
select test.is((select body from public.messages where paper_id = :p), 'Here it is: https://app.example/p/' || test.key(:p), 'the email has the link');
select test.is((select subject from public.messages where paper_id = :p), 'For you: P-0001', 'and the number');
select test.is((select stage from public.leads where id = :lead), 'proposalSent', 'the lead moves on');
select test.is(test.send(:p, 120000) ->> 'refused', 'sent', 'pressed twice it goes once');
select test.refused($$update public.papers set content = '{}'$$, array['23514'], 'what was sent does not change');
select test.sign_in(:ben);
select test.is((select count(*) from public.papers), 0::bigint, 'another workspace sees no paper');
select test.is((select count(*) from public.paper_events), 0::bigint, 'nor what happened to it');
select test.refused($$select public.send_paper('50000000-0000-0000-0000-000000000001', '{}')$$, array['42501'], 'and sends none');
select test.refused($$select public.change_paper('50000000-0000-0000-0000-000000000001', 'link')$$, array['42501'], 'nor gets its link');
reset role; set role anon; select test.sign_in(null);
select test.refused('select * from public.papers', array['42501'], 'a visitor reads no table');
select test.refused($$select public.paper_job('x', 'sent')$$, array['42501'], 'nor asks for the job of the printer');
reset role; update public.messages set status = 'sent' where paper_id = :p; set role anon;
select test.is(public.open_paper('nothing') ->> 'state', 'unknown', 'an unknown link says nothing');
select test.is(public.open_paper(test.key(:p)) -> 'paper' ->> 'title', 'A site for the clinic', 'the client reads it');
select test.is(public.open_paper(test.key(:p))::text like '%sara@clinic%', true, 'with the address it was written to');
select test.is(test.of(:p, 'status'), 'sent', 'opening the link alone counts nothing');
select public.answer_paper(test.key(:p), 'seen') \g /dev/null
select public.answer_paper(test.key(:p), 'seen') \g /dev/null
select test.is(test.of(:p, 'status') || test.of(:p, 'views'), 'viewed1', 'the page does, once in half an hour');
select test.is((public.paper_total(test.key(:p), '["b"]') ->> 'total'), '144000', 'an option changes the sum');
select test.is(public.answer_paper(test.key(:p), 'ask', '{"name":"Sara","text":"Can we start in May?"}') ->> 'result', 'ok', 'a question arrives');
select test.is(public.answer_paper(test.key(:p), 'accept', '{"version":1,"name":"Sara Holt","agree":true,"picks":["b"],"total":120000}') ->> 'result', 'changed', 'the sum that is accepted is the one that was shown');
select test.is(public.answer_paper(test.key(:p), 'accept', '{"version":1,"name":"Sara Holt","agree":false,"picks":["b"],"total":144000}') ->> 'result', 'form', 'and has to be agreed to');
select test.is(public.answer_paper(test.key(:p), 'accept', '{"version":1,"name":"Sara Holt","agree":true,"picks":["b"],"total":144000}') ->> 'status', 'accepted', 'accepted');
reset role; select test.is((select count(*) from private.addresses where email = 'sara@clinic.example' and wrote_at is not null), 1::bigint, 'who answered is no stranger any more'); set role anon;
select test.is(public.answer_paper(test.key(:p), 'accept', '{"version":1,"name":"X Y","agree":true,"picks":[],"total":120000}') ->> 'result', 'state', 'once');
reset role; set role authenticated; select test.sign_in(:ana);
select test.is((select stage || won_minor from public.leads where id = :lead), 'won144000', 'the lead is won');
select test.is((select name from public.clients), 'Clinic Ltd', 'and there is a client');
select test.is((select email from public.contacts), 'sara@clinic.example', 'with the person');
select test.is((select string_agg(what, ' ' order by at) from public.paper_events), 'sent opened asked accepted', 'all of it is on record');
select test.refused('update public.paper_events set who = ''''', array['42501'], 'that nobody changes');
select test.is((select kind from public.approvals where state = 'waiting'), 'contract', 'a contract is ready to be checked');

-- The contract -------------------------------------------------------------------------------------
select test.made('contract') as c \gset
select test.is((select (content #>> '{items,1,name}') || coalesce(content #>> '{items,1,optional}', '') from public.papers where id = :'c'), 'Care', 'with the option that was taken as a part of it');
select test.is(test.send(:'c', 144000) ->> 'refused', 'noText', 'a contract without a text is not sent');
update public.papers set content = content || '{"sections":[{"id":"1","title":"Services","body":"The work."}]}' where id = :'c';
select test.is(test.send(:'c', 144000, '{"signature":{"name":"Ana Reyes","typed":"Ana Reyes"}}') ->> 'number', 'C-0001', 'we sign and send it');
select test.is((select state from public.approvals where subject_id = :'c'), 'done', 'which answers the approval');
reset role; set role anon; select test.sign_in(null); select test.fresh();
select test.is(public.open_paper(test.key(:'c')) -> 'signed' -> 0 ->> 'name', 'Ana Reyes', 'the client sees our signature');
\set good '{"version":1,"name":"Sara Holt","agree":true,"read":true,"signature":{"typed":"Sara Holt"}}'
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good') ->> 'result', 'who', 'without the address nobody signs');
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good'::jsonb || '{"email":"other@x.example"}') ->> 'result', 'who', 'nor with another one');
select test.is(public.answer_paper(test.key(:'c'), 'decline', '{"version":1}') ->> 'result', 'who', 'nor declines');
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good'::jsonb || '{"email":"sara@clinic.example","read":false}') ->> 'result', 'form', 'it has to be read');
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good'::jsonb || '{"email":"sara@clinic.example","signature":{"strokes":[[1,2,3,4]]}}') ->> 'result', 'signature', 'a dot is no signature');
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good'::jsonb || '{"email":"sara@clinic.example"}') ->> 'status', 'complete', 'signed by both');
select test.is(public.answer_paper(test.key(:'c'), 'sign', :'good'::jsonb || '{"email":"sara@clinic.example"}') ->> 'result', 'state', 'once');
reset role;
select test.is(jsonb_array_length(public.paper_job(test.key(:'c'), 'signed') -> 'record' -> 'signatures'), 2, 'the printer gets both signatures');
select test.is(public.keep_paper_file(test.key(:'c'), 'signed', 1, 'YWJj'), 'YWJj', 'the file is kept');
select test.is(public.keep_paper_file(test.key(:'c'), 'signed', 1, 'eHl6'), 'YWJj', 'the first one stays');
select test.is(public.open_paper(test.key(:'c')) -> 'files' -> 0 ->> 'hash', encode(sha256('abc'), 'hex'), 'and can be checked');
set role authenticated; select test.sign_in(:ana);
select test.is((select name from public.projects), 'A site for the clinic', 'a project begins');

-- The invoice --------------------------------------------------------------------------------------
select test.made('invoice') as i \gset
select test.is(test.of(:'i', 'due_minor'), '72000', 'the first invoice asks for the deposit');
select test.is(test.send(:'i', 72000) ->> 'refused', 'noPay', 'an invoice says how to pay');
update public.papers set content = content || '{"pay":{"name":"Bank","lines":[{"label":"IBAN","value":"GB00 1"}],"link":"https://pay.example/ana"}}' where id = :'i';
select test.is(test.send(:'i', 72000, '{"reminders":true}') ->> 'number', 'INV-0001', 'sent');
select test.refused(format('insert into public.payments (id, workspace_id, paper_id, kind, minor, paid_on) values (gen_random_uuid(), %L, %L, ''refund'', 1, current_date)', :a, :'i'), array['23514'], 'nothing to give back yet');
\set pay '''60000000-0000-0000-0000-000000000001'''
select public.push_changes(jsonb_build_array(jsonb_build_object('key', gen_random_uuid(), 'op', 'insert', 'table', 'payments', 'id', :pay, 'workspace', :a,
  'fields', jsonb_build_object('paper_id', :'i', 'minor', 30000, 'paid_on', current_date), 'seen', '{}'::jsonb))) \g /dev/null
select test.is(test.of(:'i', 'status') || test.of(:'i', 'paid_minor'), 'partial30000', 'a part is paid');
select test.is(public.change_paper(:'i', 'void') ->> 'refused', 'state', 'an invoice with money on it is not voided');
insert into public.payments (id, workspace_id, paper_id, minor, paid_on) values (gen_random_uuid(), :a, :'i', 42000, current_date);
select test.is(test.of(:'i', 'status'), 'paid', 'all is paid');
update public.payments set deleted_at = now() where id = :pay;
select test.is(test.of(:'i', 'status') || coalesce(test.of(:'i', 'paid_on'), '-'), 'partial-', 'a payment that is taken away is owed again');
select test.sign_in(:ben);
select test.is((select count(*) from public.payments) + (select count(*) from public.projects), 0::bigint, 'another workspace sees no money');
reset role;

-- Time passes ----------------------------------------------------------------------------------------
insert into private.server_settings values ('mail_domain', 'send.example.com') on conflict do nothing;
select test.is((select private.run_papers(now() + interval '5 days')), 0, 'five days before it nothing happens');
-- The mail service took the first email.
insert into private.addresses (workspace_id, email, reviewed_at) values (:a, 'sara@clinic.example', now()) on conflict (workspace_id, email) do update set reviewed_at = now();
select private.run_papers(now() + interval '11 days') \g /dev/null
select test.is((select count(*) from public.messages where paper_id = :'i' and how = 'sequence'), 1::bigint, 'three days before it is due a reminder is written');
select private.run_papers(now() + interval '11 days') \g /dev/null
select test.is((select count(*) from public.messages where paper_id = :'i' and how = 'sequence'), 1::bigint, 'once');
select test.is((select subject from public.messages where paper_id = :'i' and how = 'sequence') like 'Invoice INV-0001: GBP_300.00 due %', true, 'with what is still owed');
select private.run_papers(now() + interval '15 days') \g /dev/null
select test.is(test.of(:'i', 'status'), 'overdue', 'a day after the date it is overdue');
select test.is((select count(*) from public.messages where paper_id = :'i' and how = 'sequence'), 2::bigint, 'and there is the next reminder');
set role anon; select test.sign_in(null); select test.fresh();
select public.answer_paper(test.key(:'i'), 'paid', '{"text":"Sent today"}') \g /dev/null
reset role;
select private.run_papers(now() + interval '21 days') \g /dev/null
select test.is((select count(*) from public.messages where paper_id = :'i' and how = 'sequence'), 3::bigint, 'a word of the client holds them for five days only');
set role authenticated; select test.sign_in(:ana);
insert into public.payments (id, workspace_id, paper_id, minor, paid_on) values (gen_random_uuid(), :a, :'i', 30000, current_date);
select test.is((select count(*) from public.messages where paper_id = :'i' and how = 'sequence' and status = 'queued'), 0::bigint, 'when it is paid what still waits is dropped');

-- The second invoice takes the deposit off -------------------------------------------------------------
\set r '''50000000-0000-0000-0000-000000000009'''
insert into public.papers (id, workspace_id, kind, client_id, title, currency, content) select :r, :a, 'invoice', c.id, 'Rest', 'GBP', jsonb_build_object('no_pay', true,
  'items', '[{"id":"1","name":"Site","qty":1000,"price":144000}]'::jsonb, 'deducts', jsonb_build_array(jsonb_build_object('id', :'i', 'number', 'INV-0001', 'minor', 72001))) from public.clients c;
select test.is(test.send(:r, 71999) ->> 'refused', 'deposit', 'not more than was paid');
update public.papers set content = jsonb_set(content, '{deducts,0,minor}', '72000') where id = :r;
select test.is(test.send(:r, 72000) ->> 'number', 'INV-0002', 'numbers have no gaps');
select test.refused($$update public.papers set deleted_at = now() where number = 'INV-0002'$$, array['23514'], 'a sent invoice is not deleted');
select test.is(public.change_paper(:r, 'void', '{"reason":"Wrong text"}') ->> 'ok', 'true', 'it is voided');
reset role; set role anon; select test.sign_in(null); select test.fresh();
select test.is(public.open_paper(test.key(:r)) ->> 'state', 'void', 'and the client sees that');
select test.is(public.open_paper(test.key(:r)) ? 'paper', false, 'without the paper');
reset role; set role authenticated; select test.sign_in(:ana);

-- Time -------------------------------------------------------------------------------------------------
select id as project from public.projects limit 1 \gset
insert into public.time_entries (id, workspace_id, project_id, started_at, day) values ('70000000-0000-0000-0000-000000000001', :a, :'project', now() - interval '2 hours', current_date);
insert into public.time_entries (id, workspace_id, project_id, started_at, day) values ('70000000-0000-0000-0000-000000000002', :a, :'project', now() - interval '1 hour', current_date);
select test.is((select count(*) from public.time_entries where ended_at is null), 1::bigint, 'one timer runs');
select test.is((select extract(epoch from ended_at - started_at)::integer from public.time_entries where id = '70000000-0000-0000-0000-000000000001'), 3600, 'the first one ended when the second began');
insert into public.time_entries (id, workspace_id, project_id, started_at, day) values ('70000000-0000-0000-0000-000000000003', :a, :'project', now() - interval '3 hours', current_date);
select test.is((select extract(epoch from ended_at - started_at)::integer from public.time_entries where id = '70000000-0000-0000-0000-000000000003'), 7200, 'one that comes late from another device ends where the running one began');
select test.refused($$insert into public.time_entries (id, workspace_id, account_id, started_at, day) values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000000', 'b0000000-0000-0000-0000-000000000001', now(), current_date)$$, array['42501'], 'nobody writes the time of another');
\set t '''50000000-0000-0000-0000-000000000010'''
insert into public.papers (id, workspace_id, kind, client_id, title, currency, content) select :t, :a, 'invoice', c.id, 'Hours', 'GBP', '{"no_pay":true,"items":[{"id":"1","name":"Work","minutes":60,"price":5000}]}' from public.clients c;
update public.time_entries set paper_id = :t where id = '70000000-0000-0000-0000-000000000001';
select test.is(test.send(:t, 5000) ->> 'number', 'INV-0003', 'an invoice for time');
select test.refused($$update public.time_entries set note = 'x' where id = '70000000-0000-0000-0000-000000000001'$$, array['23514'], 'time on an invoice is locked');
select public.change_paper(:t, 'void') \g /dev/null
select test.is((select paper_id from public.time_entries where id = '70000000-0000-0000-0000-000000000001'), null::uuid, 'and free again when that is voided');
select test.refused($$update public.projects set deleted_at = now()$$, array['23514'], 'a project with time on it is not deleted');
update public.projects set status = 'completed';
select test.is((select count(*) from public.time_entries where ended_at is null), 0::bigint, 'a project that closes stops its timer');

-- Again and again --------------------------------------------------------------------------------------
insert into public.schedules (id, workspace_id, client_id, name, currency, content, every, first_on, next_on, automatic, to_email, to_name)
select '80000000-0000-0000-0000-000000000001', :a, c.id, 'Care plan', 'GBP', '{"no_pay":true,"items":[{"id":"1","name":"Care in {month}","qty":1000,"price":9900}]}', 'month', current_date, current_date, true, 'sara@clinic.example', 'Sara Holt' from public.clients c;
update public.schedules set content = jsonb_set(content, '{items,0,price}', '9900'), days = 7;
select test.is((select automatic from public.schedules), true, 'an owner lets it go by itself');
reset role;
select private.run_papers(current_date + interval '34 hours') \g /dev/null
select test.is((select number || ' ' || (content -> 'items' -> 0 ->> 'name') from public.papers where schedule_id is not null), 'INV-0004 Care in ' || trim(to_char(current_date, 'Month')), 'an invoice is made and numbered');
select test.is((select status || how from public.messages where paper_id = (select id from public.papers where schedule_id is not null)), 'queuedsequence', 'and waits its cancel time');
select private.run_papers(current_date + interval '35 hours') \g /dev/null
select test.is((select count(*) from public.papers where schedule_id is not null), 1::bigint, 'once a month');
update public.schedules set to_email = 'new@clinic.example';
select private.run_papers(current_date + interval '1 month 34 hours') \g /dev/null
select test.is((select status from public.papers where schedule_id is not null order by created_at desc, number nulls first limit 1), 'draft', 'to an address that never had one it waits for a yes');

-- The portal --------------------------------------------------------------------------------------------
set role authenticated; select test.sign_in(:ana);
select public.client_portal((select id from public.clients), 'on') ->> 'key' as portal \gset
select test.sign_in(:ben);
select test.refused(format('select public.client_portal(%L, ''look'')', (select c.id from public.clients c)), array['42501'], 'only the workspace opens a portal');
reset role; set role anon; select test.sign_in(null); select test.fresh();
select test.is(jsonb_array_length(public.open_portal(:'portal') -> 'papers'), 4, 'the client finds what was sent, and nothing that is void or a draft');
select test.is(public.open_portal(:'portal') -> 'projects' -> 0 ->> 'progress', '100', 'and how far the work is');
reset role; set role authenticated; select test.sign_in(:ana);
select public.client_portal((select id from public.clients), 'reset') \g /dev/null
reset role; set role anon; select test.sign_in(null);
select test.is(public.open_portal(:'portal') ->> 'state', 'unknown', 'an old link stops at once');

-- With a mail service the address is checked by a code ---------------------------------------------------
reset role;
insert into private.server_settings values ('mail_domain', 'send.example.com') on conflict do nothing;
set role authenticated; select test.sign_in(:ana);
\set k '''50000000-0000-0000-0000-000000000011'''
insert into public.papers (id, workspace_id, kind, client_id, title, currency, content) select :k, :a, 'contract', c.id, 'Care', 'GBP', '{"sections":[{"id":"1","title":"Services","body":"Care."}]}' from public.clients c;
select test.is(test.send(:k, 0) ->> 'number', 'C-0002', 'a contract without a price');
reset role; set role anon; select test.sign_in(null); select test.fresh();
select test.is(public.answer_paper(test.key(:k), 'sign', :'good'::jsonb || '{"email":"sara@clinic.example"}') ->> 'result', 'who', 'the address alone is not enough');
select test.is(public.answer_paper(test.key(:k), 'code', '{"version":1}') ->> 'result', 'ok', 'a code goes out');
select test.is(public.answer_paper(test.key(:k), 'code', '{"version":1}') ->> 'result', 'tooOften', 'one a minute');
select test.is(public.answer_paper(test.key(:k), 'check', '{"version":1,"code":"12"}') ->> 'result', 'codeWrong', 'a wrong one');
reset role;
select public.paper_code_work() -> 0 ->> 'code' as code \gset
set role anon;
select public.answer_paper(test.key(:k), 'check', jsonb_build_object('version', 1, 'code', :'code')) ->> 'proof' as proof \gset
select test.is(public.answer_paper(test.key(:k), 'sign', :'good'::jsonb || jsonb_build_object('proof', :'proof')) ->> 'status', 'signed', 'signed by the client');
reset role; set role authenticated; select test.sign_in(:ana);
select test.is((select count(*) from public.projects where paper_id = :k), 0::bigint, 'nothing begins before we signed');
select test.is(public.change_paper(:k, 'sign', '{"typed":"Ana Reyes"}') ->> 'ok', 'true', 'we sign last');
select test.is(test.of(:k, 'status'), 'complete', 'and all have signed');
reset role;
select test.is((select count(*) from public.paper_events e where e.paper_id = :k and e.seal <> encode(sha256(convert_to(concat_ws('|', coalesce((select x.seal from public.paper_events x where x.paper_id = e.paper_id and x.at < e.at order by x.at desc limit 1), ''),
  e.paper_id, e.what, e.who, e.facts::text, e.sent_version, extract(epoch from e.at)), 'UTF8')), 'hex')), 0::bigint, 'each line seals the one before');
select count(public.open_paper('x')) from generate_series(1, 40) \g /dev/null
select test.is(public.open_paper('x') ->> 'state', 'tooOften', 'a network that asks too often waits');

-- The free plan ---------------------------------------------------------------------------------------------
update public.entitlements set trial_ends_at = now() - interval '1 day' where workspace_id = :a;
set role authenticated; select test.sign_in(:ana);
insert into public.papers (id, workspace_id, kind, client_id, title, currency, content) select '50000000-0000-0000-0000-000000000012', :a, 'invoice', c.id, 'One more', 'GBP', '{"no_pay":true,"items":[{"id":"1","name":"Work","price":5000}]}' from public.clients c;
select test.is(test.send('50000000-0000-0000-0000-000000000012', 5000) ->> 'refused', 'plan', 'three papers a month');
reset role;
select test.is((select count(*) from pg_tables where schemaname in ('public', 'private') and not rowsecurity), 0::bigint, 'every table has row-level security');
