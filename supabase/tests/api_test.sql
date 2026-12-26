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
create table test.kept (name text primary key, value text);
create function test.keep(n text, v text) returns void language sql security definer as $$ insert into test.kept values (n, v) on conflict (name) do update set value = excluded.value $$;
create function test.kept(n text) returns text language sql security definer as $$ select value from test.kept where name = n $$;
-- The function "api" is nobody in particular.
create function test.api(method text, path text, body jsonb default null, idem text default null, query jsonb default '{}', key text default 'key') returns jsonb language plpgsql security definer as $$
declare who text := current_setting('request.jwt.claim.sub', true); answer jsonb;
begin
  perform set_config('request.jwt.claim.sub', '', false);
  answer := public.api_call(test.kept(key), method, string_to_array(path, '/'), query, body, idem);
  perform set_config('request.jwt.claim.sub', who, false);
  return answer;
end $$;
create function test.events(what text) returns bigint language sql security definer as $$ select count(*) from private.deliveries where event = what $$;
create function test.last(what text) returns jsonb language sql security definer as $$ select body -> 'data' from private.deliveries where event = what order by created_at desc, id limit 1 $$;
grant execute on all functions in schema test to authenticated, anon;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
reset role;
insert into public.memberships (workspace_id, account_id, role, state) values (:a, :mia, 'admin', 'active');
update public.entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id in (:a, :b);
select private.settle_plan(:a), private.settle_plan(:b) \g /dev/null
insert into private.server_settings values ('hook_key', 'k') on conflict do nothing;
set role authenticated;

-- Keys
select test.refused(format('select public.change_key(%L, %L, null, %L)', :a, 'new', '{"name":"Zapier","may":["read"]}'), array['42501'], 'a key needs a fresh code');
select test.signed_in_at(now());
select test.refused(format('select public.change_key(%L, %L, null, %L)', :b, 'new', '{"name":"Zapier","may":["read"]}'), array['42501'], 'and only for my own workspace');
select public.change_key(:a, 'new', null, '{"name":"Zapier","may":["read","leads","clients"]}') as made \gset
select test.is(:'made'::jsonb ->> 'secret' ~ '^tap_live_[0-9a-f]{32}$', true, 'the key is shown once');
select test.keep('key', :'made'::jsonb ->> 'secret') \g /dev/null
select test.is(public.change_key(:a, 'new', null, '{"name":"zapier","may":["read"]}') ->> 'refused', 'name', 'two active keys cannot share a name');
select test.keep('reader', public.change_key(:a, 'new', null, '{"name":"Reader","may":["read"],"days":30}') ->> 'secret') \g /dev/null
select test.is((select count(*) from public.my_api(:a) m, jsonb_array_elements(m -> 'keys')), 2::bigint, 'both are listed');
select test.is(strpos(public.my_api(:a)::text, test.kept('key')), 0, 'without the key itself');
select test.refused('select * from private.api_secrets', array['42501'], 'the hashes are closed');
reset role;
select test.is((select count(*) from private.api_secrets where hash = test.kept('key')), 0::bigint, 'only a hash is stored');

-- Reading and writing
select test.is(test.api('GET', 'leads', key => 'none') #>> '{body,error}', 'key_missing', 'no key');
select test.keep('wrong', 'tap_live_x') \g /dev/null
select test.is(test.api('GET', 'leads', key => 'wrong') #>> '{body,error}', 'key_unknown', 'a wrong key');
select test.is(test.api('POST', 'leads', '{"title":"X"}', 'r', key => 'reader') #>> '{body,error}', 'not_allowed_for_key', 'a reading key does not write');
select test.api('POST', 'leads', '{"title":"Shop","description":"A shop.","client_email":"dana@example.org","budget_min":"3000","budget_max":4500.5,"currency":"USD","deadline":"2027-03-01","skills_asked":["Flutter"]}', 'one') as made \gset
select test.is((:'made'::jsonb ->> 'code')::integer, 201, 'a lead is made');
select test.is(:'made'::jsonb #>> '{body,budget_max}', '4500.50', 'amounts are texts');
select test.is(:'made'::jsonb #>> '{body,source}', 'api', 'its source is the API');
select test.is(:'made'::jsonb #>> '{body,stage}', 'New', 'in the first stage');
select :'made'::jsonb #>> '{body,id}' as lead \gset
select test.is(test.api('POST', 'leads', '{"title":"Shop"}', 'one') #>> '{body,id}', :'lead', 'the same idempotency key gives the same lead');
select test.is((test.api('POST', 'leads', '{"title":"Shop"}', 'one') ->> 'code')::integer, 200, 'with 200');
select test.is(test.api('POST', 'leads', '{"title":"Shop"}') #>> '{body,error}', 'bad_request', 'an idempotency key is needed');
select test.is(test.api('POST', 'leads', '{"title":"Shop","enquiry":true}', 'e') #>> '{body,error}', 'not_allowed_for_key', 'a key never says that a person agreed to emails');
select test.is(test.api('POST', 'leads', '{"title":"","budget_min":"x","deadline":"2027-02-31","colour":"red","client_country":"Germany"}', 'bad') #> '{body,fields}' @> '[{"field":"title"},{"field":"budget_min"},{"field":"deadline"},{"field":"colour"},{"field":"client_country"}]', true, 'each wrong field is named');
select test.is(test.api('PATCH', 'leads/' || :'lead', '{"stage":"Contacted","tags":["web"]}') #>> '{body,stage}', 'Contacted', 'the stage moves');
select test.is(test.api('PATCH', 'leads/' || :'lead', '{"stage":"Won"}') #>> '{body,error}', 'invalid', 'but not to Won');
select test.is((select who from private.audit where workspace_id = :a and record_id = :'lead'::uuid order by id desc limit 1), 'API key: Zapier', 'the audit log names the key');
select test.is((test.api('POST', 'leads/' || :'lead' || '/notes', '{"text":"Called."}', 'n') ->> 'code')::integer, 201, 'a note');
select test.is((test.api('POST', 'leads/' || :'lead' || '/tasks', '{"title":"Call","due_date":"2027-01-08","due_time":"09:30"}', 't') #>> '{body,due_time}'), '09:30', 'a task');
select test.is(jsonb_array_length(test.api('GET', 'leads/' || :'lead' || '/tasks') #> '{body,data}'), 1, 'and the list of them');
select test.api('GET', 'leads/' || :'lead' || '/tasks') #>> '{body,data,0,id}' as task \gset
select test.is(test.api('PATCH', 'tasks/' || :'task', '{"done":true}') #>> '{body,done}', 'true', 'done');
select test.api('POST', 'clients', '{"name":"Orchard","type":"company","currency":"EUR","country":"DE"}', 'c') #>> '{body,id}' as client \gset
select test.is(test.api('GET', 'clients/' || :'client') #>> '{body,origin}', 'api', 'a client remembers where it came from');
select test.is((test.api('POST', 'people', jsonb_build_object('name', 'Lee', 'email', 'Lee@example.org', 'client_id', :'client'), 'p') ->> 'code')::integer, 201, 'a person');
select test.is(test.api('POST', 'people', jsonb_build_object('name', 'Lee', 'email', 'lee@example.org', 'client_id', :'client'), 'p2') #>> '{body,error}', 'duplicate', 'not twice');
select test.is(private.added_by_hand(:a, 'lee@example.org'), false, 'gets no automatic email');
select test.is(test.api('POST', 'people', jsonb_build_object('name', 'Lee', 'email', 'lee@example.org', 'client_id', gen_random_uuid()), 'p3') #>> '{body,fields,0,field}', 'client_id', 'and needs a client of this workspace');
select test.is((test.api('GET', 'leads/' || gen_random_uuid()) ->> 'code')::integer, 404, 'an unknown lead');
select test.is((test.api('GET', 'leads/not-an-id') ->> 'code')::integer, 404, 'a wrong id');
select test.is((test.api('DELETE', 'leads/' || :'lead') ->> 'code')::integer, 404, 'nothing is deleted through the API');
select test.is((test.api('POST', 'invoices', '{}', 'i') ->> 'code')::integer, 404, 'an invoice is only read');
select test.is((test.api('GET', p) ->> 'code')::integer, 200, p) from unnest(array['proposals', 'contracts', 'invoices', 'payments', 'projects', 'time-entries', 'people', 'clients']) p;
update private.api_secrets set used = 0;

-- Pages of a list
select test.api('POST', 'leads', jsonb_build_object('title', 'Lead ' || n), 'l' || n) from generate_series(1, 5) n \g /dev/null
select test.api('GET', 'leads', query => '{"limit":"4"}') as page \gset
select test.is(jsonb_array_length(:'page'::jsonb #> '{body,data}'), 4, 'a page');
select test.is(:'page'::jsonb #>> '{body,has_more}', 'true', 'and more');
select test.api('GET', 'leads', query => jsonb_build_object('limit', '4', 'after', :'page'::jsonb #>> '{body,next_cursor}')) as next \gset
select test.is(jsonb_array_length(:'next'::jsonb #> '{body,data}'), 2, 'the rest');
select test.is(:'next'::jsonb #>> '{body,has_more}', 'false', 'and no more');
select test.is((select count(distinct x ->> 'id') from (select jsonb_array_elements(:'page'::jsonb #> '{body,data}') x union all select jsonb_array_elements(:'next'::jsonb #> '{body,data}')) y), 6::bigint, 'each once');
select test.is(test.api('GET', 'leads', query => '{"after":"zzz"}') #>> '{body,error}', 'bad_request', 'a wrong cursor');
select test.is(test.api('GET', 'leads', query => '{"limit":"101"}') #>> '{body,error}', 'bad_request', 'at most 100');

-- Another workspace
set role authenticated;
select test.sign_in(:ben); select test.signed_in_at(now());
select test.keep('ben', public.change_key(:b, 'new', null, '{"name":"Ben","may":["read","leads","clients"]}') ->> 'secret') \g /dev/null
reset role;
select test.is((test.api('GET', 'leads/' || :'lead', key => 'ben') ->> 'code')::integer, 404, 'a key sees only its own workspace');
select test.is(jsonb_array_length(test.api('GET', 'leads', key => 'ben') #> '{body,data}'), 0, 'in lists too');
select test.is((test.api('PATCH', 'leads/' || :'lead', '{"title":"Mine"}', key => 'ben') ->> 'code')::integer, 404, 'and in changes');
select test.is((test.api('POST', 'leads/' || :'lead' || '/notes', '{"text":"x"}', 'n', key => 'ben') ->> 'code')::integer, 404, 'and in notes');
set role authenticated;
select test.is((select count(*) from public.api_keys where workspace_id = :a) + (select count(*) from public.endpoints where workspace_id = :a), 0::bigint, 'keys and addresses of others are closed');
reset role;

-- Limits
update private.api_secrets set used = 60, minute = date_trunc('minute', now());
select test.is(test.api('GET', 'leads') #>> '{body,error}', 'rate_limited', '60 requests in a minute');
update private.api_secrets set used = 0;
update public.api_keys set expires_at = now() where name = 'Reader';
select test.is(test.api('GET', 'leads', key => 'reader') #>> '{body,error}', 'key_expired', 'an expired key');
update public.entitlements set paid_plan = 'free' where workspace_id = :b; select private.settle_plan(:b) \g /dev/null
update public.workspaces set created_at = now() - interval '60 days' where id = :b;
update public.entitlements set trial_ends_at = now() - interval '1 day' where workspace_id = :b;
select private.settle_plan(:b) \g /dev/null
select test.is(test.api('GET', 'leads', key => 'ben') #>> '{body,error}', 'plan_required', 'the plan must include it');

-- Endpoints
select test.is(private.good_address(x.a), x.want, x.a) from (values ('https://hooks.example.com/a?b=1', null), ('http://example.com', 'https'), ('https://example.com:8443/', 'port'), ('https://example.com:443/x', null), ('https://u:p@example.com/', 'address'), ('https://localhost/', 'address'), ('https://example.com:4430/', 'port'), ('https://exa mple.com', 'address')) x (a, want);
set role authenticated;
select test.sign_in(:mia); select test.signed_in_at(now());
select public.change_endpoint(:a, 'new', null, '{"address":"https://hooks.example.com/t","about":"Zapier","events":["lead.created","lead.stage_changed","invoice.paid","client.created"]}') as made \gset
select :'made'::jsonb ->> 'endpoint' as endpoint \gset
select test.is(:'made'::jsonb ->> 'secret' like 'whsec_%', true, 'the secret is shown once');
select test.is(public.change_endpoint(:a, 'new', null, '{"address":"https://hooks.example.com/t","events":["lead.created"]}') ->> 'refused', 'same', 'one address once');
select test.is(public.change_endpoint(:a, 'new', null, '{"address":"https://x.example.com/t","events":["lead.gone"]}') ->> 'refused', 'events', 'only events that exist');
reset role;
select test.is(test.events('lead.created'), 0::bigint, 'nothing from before');
select test.api('POST', 'leads', '{"title":"From a program"}', 'ev') #>> '{body,id}' as lead2 \gset
select test.is(test.events('lead.created'), 1::bigint, 'a new lead is told');
select test.is(test.last('lead.created') ->> 'title', 'From a program', 'with its title');
select test.is(test.last('lead.created') ? 'client_email', false, 'and without the address of a person');
select test.api('PATCH', 'leads/' || :'lead2', '{"stage":"Negotiating"}') \g /dev/null
select test.is(test.last('lead.stage_changed') ->> 'stage', 'Negotiating', 'a stage is told');
select test.is(test.events('client.created'), 0::bigint, 'no client yet');
select test.api('POST', 'clients', '{"name":"Quiet"}', 'c2') \g /dev/null
select test.is(test.events('client.created'), 1::bigint, 'a client is told');

-- Sending
select public.hook_work() as work \gset
select test.is(jsonb_array_length(:'work'::jsonb), 3, 'what is due');
select test.is(jsonb_array_length(public.hook_work()), 0, 'is taken once');
select :'work'::jsonb #>> '{0,id}' as d \gset
select public.hook_sent(:'d', 500, 12, 'no', null) \g /dev/null
select test.is((select next_at > now() + interval '50 seconds' and next_at < now() + interval '70 seconds' and tries = 1 from private.deliveries where id = :'d'), true, 'again in a minute');
select public.hook_sent(:'d', 200, 12, 'yes', null) \g /dev/null
select test.is((select state from private.deliveries where id = :'d'), 'delivered', 'then delivered');
update public.endpoints set good_at = now() - interval '4 days', created_at = now() - interval '5 days' where id = :'endpoint';
insert into private.deliveries (endpoint_id, event, body, tries, state, next_at) select :'endpoint', 'lead.created', '{}', 1, 'failed', null from generate_series(1, 20);
select public.hook_sent((:'work'::jsonb #>> '{1,id}')::uuid, null, 10000, null, 'timeout') \g /dev/null
select test.is((select state from public.endpoints where id = :'endpoint'), 'failing', 'after three days without one success it stops');
select test.is((select count(*) from public.notices where words like 'hookStopped:%' and workspace_id = :a), 2::bigint, 'and the managers are told');
set role authenticated;
select test.is(public.change_endpoint(:a, 'on', :'endpoint') ->> 'ok', 'true', 'it is switched on again');
select test.is(public.change_endpoint(:a, 'test', :'endpoint') ->> 'ok', 'true', 'a test is sent');
select test.is(jsonb_array_length(public.delivery_log(:'endpoint')), 24, 'the log');
select test.is(public.send_again(:'d'), true, 'one is sent again');
select test.sign_in(:ben);
select test.refused(format('select public.delivery_log(%L)', :'endpoint'), array['42501'], 'the log is closed to others');
select test.is(public.send_again(:'d'), false, 'and sending again too');
reset role;

-- A step of an automation tells an endpoint
update private.deliveries set state = 'failed', next_at = null;
insert into public.automations (id, workspace_id, name, trigger, conditions, steps, is_on) values ('cccccccc-0000-0000-0000-000000000001', :a, 'Tell', '{"kind":"leadCaptured"}', '[]', jsonb_build_array(jsonb_build_object('kind', 'webhook', 'endpoint', :'endpoint')), true);
select test.api('POST', 'leads', '{"title":"Automatic"}', 'au') \g /dev/null
select private.run_automations(now() + interval '1 hour') \g /dev/null
select test.is(test.last('automation.ran') #>> '{lead,title}', 'Automatic', 'the step tells the address');

-- The person who made them leaves
update public.memberships set role = 'member' where workspace_id = :a and account_id = :mia;
select test.is((select state from public.endpoints where id = :'endpoint'), 'check', 'the address waits for another admin');
select test.is((select count(*) from public.api_keys where revoked_for = 'left'), 0::bigint, 'keys of others stay');
set role authenticated;
select test.sign_in(:ana); select test.signed_in_at(now());
select test.is(public.change_endpoint(:a, 'on', :'endpoint') ->> 'refused', 'check', 'not without taking it over');
select test.is(public.change_endpoint(:a, 'keep', :'endpoint') ->> 'secret' like 'whsec_%', true, 'who takes it over gets a new secret');
select test.is(public.change_key(:a, 'revoke', (select id from public.api_keys where name = 'Zapier')) ->> 'ok', 'true', 'a key is revoked');
select test.is(test.api('GET', 'leads') #>> '{body,error}', 'key_revoked', 'and does nothing any more');
