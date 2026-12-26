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

create function test.clock(moment timestamptz default now()) returns integer language sql security definer as $$ select private.run_billing(moment) $$;
create function test.plan() returns text language sql security definer as $$ select public.current_plan('aaaaaaaa-0000-0000-0000-000000000000')::text $$;
create function test.letters(like_this text) returns bigint language sql security definer as $$ select count(*) from private.letters where subject like like_this $$;
create function test.bill(more jsonb) returns jsonb language sql security definer as $$
  select public.apply_billing('{"provider":"paddle","workspace":"aaaaaaaa-0000-0000-0000-000000000000","subscription":"sub_1","customer":"ctm_1","plan":"pro","period":"month","state":"active","channel":"web","price_minor":1500,"currency":"USD","payer":"a0000000-0000-0000-0000-000000000001"}'::jsonb
    || jsonb_build_object('id', gen_random_uuid(), 'at', now(), 'until', now() + interval '30 days') || more) $$;
create function test.member() returns text language sql security definer as $$ select state from public.memberships where account_id = 'a0000000-0000-0000-0000-000000000002' $$;
grant execute on all functions in schema test to authenticated;

set role authenticated;
select test.sign_in(:ben);
select public.create_workspace(:b, 'Harbour') \g /dev/null
select test.sign_in(:ana);
select public.create_workspace(:a, 'Northlight') \g /dev/null
select test.is(public.billing_state(:a) ->> 'plan', 'pro', 'a new workspace has the trial');
select test.refused(format('select public.billing_state(%L)', :b), array['42501'], 'another workspace is closed');
select test.refused(format('select public.billing_person(%L)', :b), array['42501'], 'and nobody buys for it');
select test.refused($$select public.apply_billing('{}')$$, array['42501'], 'the app cannot change a plan');
select test.refused($$select public.billing_refs('aaaaaaaa-0000-0000-0000-000000000000')$$, array['42501'], 'or read the ids of the payment service');
select test.refused($$update public.entitlements set paid_plan = 'team'$$, array['42501'], 'or write the record');
update public.autopilot set level = 'autopilot' where workspace_id = :a;

-- The trial ends ----------------------------------------------------------------------
select test.clock() \g /dev/null
select test.is(test.letters('%trial%'), 0::bigint, 'a new trial brings no email');
reset role; update public.entitlements set trial_ends_at = now() + interval '6 days' where workspace_id = :a; set role authenticated;
select test.clock() \g /dev/null
select test.clock() \g /dev/null
select test.is(test.letters('Your Tapish trial ends on %'), 1::bigint, 'one email 7 days before');
reset role; update public.entitlements set trial_ends_at = now() + interval '1 day' where workspace_id = :a; set role authenticated;
select test.clock() \g /dev/null
select test.is(test.letters('Your Tapish trial ends on %'), 2::bigint, 'one 2 days before');
reset role; update public.entitlements set trial_ends_at = now() - interval '1 minute' where workspace_id = :a; set role authenticated;
select test.clock() \g /dev/null
select test.is(test.letters('Your Tapish trial has ended'), 1::bigint, 'and one at the end');
select test.is(test.plan(), 'free', 'then the workspace is on Free');
select test.is((select level from public.autopilot), 'assisted', 'Autopilot goes back to Assisted');
select test.is(public.billing_state(:a) -> 'paused' ->> 'level', '1', 'and the plan screen says so');
select test.refused($$update public.autopilot set level = 'autopilot'$$, array['23514'], 'on Free it cannot be chosen');
select test.is(public.billing_state(:a) -> 'limits' ->> 'papers', '3', 'Free sends three documents a month');

-- Buying -----------------------------------------------------------------------------
select test.is(test.bill('{}') ->> 'ok', 'true', 'a signed message starts the plan');
select test.is(test.plan(), 'pro', 'Pro is in force');
select test.is((select level from public.autopilot), 'assisted', 'nothing starts to send by itself because a payment came');
update public.autopilot set level = 'autopilot';
select test.is(public.billing_state(:a) -> 'paused' ->> 'level', null, 'choosing the level again clears the line');
select test.is(public.billing_state(:a) ->> 'price_minor', '1500', 'the price of the purchase is kept');
select test.is((select count(*) from public.notices where kind = 'plan' and words = 'bought:pro'), 1::bigint, 'the managers are told');
select test.is(test.bill('{"id":"one"}') ->> 'again', null, 'a message counts');
select test.is(test.bill('{"id":"one","state":"none"}') ->> 'again', 'true', 'once');
select test.is(test.bill(jsonb_build_object('at', now() - interval '1 hour', 'state', 'none')) ->> 'late', 'true', 'an older message that comes late changes nothing');
select test.is(test.bill('{"subscription":"sub_2"}') ->> 'second', 'true', 'a second payment for the same workspace is given back');
select test.is(test.bill('{"subscription":"sub_2","state":"none"}') ->> 'ok', 'true', 'its end');
select test.is(test.plan(), 'pro', 'does not end the first one');

-- Team, and back ----------------------------------------------------------------------
select test.bill('{"plan":"team","price_minor":3900}') \g /dev/null
select test.is(test.plan(), 'team', 'an upgrade starts at once');
reset role; insert into public.memberships (workspace_id, account_id, role) values (:a, :mia, 'member'); set role authenticated;
select test.sign_in(:mia);
select test.is(public.billing_state(:a) ->> 'price_minor', null, 'a member sees no price');
select test.is((select count(*) from public.plan_payments), 0::bigint, 'and no payments');
select test.sign_in(:ana);
select test.bill('{"plan":"team","next_plan":"pro","next_period":"month"}') \g /dev/null
select test.is(public.billing_state(:a) ->> 'next_plan', 'pro', 'a downgrade waits for the end of the period');
select test.is(test.plan(), 'team', 'until then the plan stays');
select test.bill('{"plan":"pro"}') \g /dev/null
select test.is(test.member(), 'paused', 'without Team the others are paused');
select test.sign_in(:mia);
select test.is((select count(*) from public.leads), 0::bigint, 'and read nothing');
select test.refused(format('select public.billing_state(%L)', :a), array['42501'], 'not even the plan');
select test.sign_in(:ana);
select test.bill('{"plan":"team"}') \g /dev/null
select test.is(test.member(), 'active', 'with Team again they are back');

-- A failed renewal ----------------------------------------------------------------------
select test.bill('{"plan":"team","state":"problem","until":null}') \g /dev/null
select test.is((public.billing_state(:a) ->> 'until')::timestamptz between now() + interval '6 days 23 hours' and now() + interval '7 days 1 hour', true, 'seven days to put it right');
select test.is(test.plan(), 'team', 'in which the plan works');
select test.clock() \g /dev/null
select test.clock() \g /dev/null
select test.is(test.letters('We could not take%'), 1::bigint, 'one email on the day');
select test.clock(now() + interval '3 days 1 hour') \g /dev/null
select test.clock(now() + interval '6 days 1 hour') \g /dev/null
select test.is(test.letters('We could not take%'), 3::bigint, 'one after 3 and after 6 days');
select test.bill('{"plan":"team"}') \g /dev/null
select test.is(public.billing_state(:a) ->> 'state', 'active', 'a payment puts it right');

-- Cancelling ---------------------------------------------------------------------------
select test.bill('{"plan":"team","state":"cancelled"}') \g /dev/null
select test.is(test.plan(), 'team', 'a cancelled plan stays to the end of the period');
select test.is(test.letters('Your Tapish Team plan is cancelled'), 1::bigint, 'and an email says until when');
reset role; update public.entitlements set access_until = now() - interval '1 second' where workspace_id = :a; set role authenticated;
select test.is(test.plan(), 'free', 'then it is over');
select test.clock() \g /dev/null
select test.is(test.member(), 'paused', 'and its effects follow');
reset role; update public.entitlements set granted_plan = 'team', granted_until = now() + interval '5 days' where workspace_id = :a; set role authenticated;
select test.is(test.plan(), 'team', 'staff can give a plan for a time');

-- A yearly plan --------------------------------------------------------------------------
select test.bill(jsonb_build_object('period', 'year', 'price_minor', 14400, 'until', now() + interval '6 days')) \g /dev/null
select test.clock() \g /dev/null
select test.clock() \g /dev/null
select test.is(test.letters('Your Tapish Pro plan renews on%'), 1::bigint, 'a yearly plan is announced once before it renews');

-- Payments and letters -----------------------------------------------------------------------
select test.is(test.bill('{"what":"payment","payment":"txn_1","amount":1500,"result":"paid"}') ->> 'ok', 'true', 'a payment is listed');
select test.bill('{"what":"payment","payment":"txn_1","amount":1500,"result":"refunded"}') \g /dev/null
select test.bill('{"what":"payment","payment":"txn_1","amount":1500,"result":"paid"}') \g /dev/null
select test.is((select string_agg(state, ',') from public.plan_payments), 'refunded', 'once, and a refund stays');
select test.sign_in(:ben);
select test.is((select count(*) from public.plan_payments), 0::bigint, 'nobody else reads it');
reset role;
select test.is(jsonb_array_length(public.letter_work(2)), 2, 'letters are given out');
select test.is(jsonb_array_length(public.letter_work(100)) + 2, (select count(*)::integer from private.letters), 'each once');
