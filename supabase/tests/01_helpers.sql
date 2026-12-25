-- Small helpers for the tests.
create schema test;
grant usage on schema test to authenticated, anon;
create function test.sign_in(person uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(person::text, ''), false);
  perform set_config('request.jwt.claims', '', false);
end $$;
-- When the signed-in person last proved who they are.
create function test.signed_in_at(moment timestamptz) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', jsonb_build_object('amr', jsonb_build_array(
    jsonb_build_object('method', 'otp', 'timestamp', extract(epoch from moment)::bigint)))::text, false);
end $$;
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
