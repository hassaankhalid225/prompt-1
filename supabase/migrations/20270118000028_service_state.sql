-- Whether the service runs, for a watcher outside of it (tool/watch.js), and a short history of the timers.

-- The timers of the server leave a mark once a minute. Without them nothing is sent and nothing becomes due.
create table private.heartbeat (only_one boolean primary key default true check (only_one), at timestamptz not null);
alter table private.heartbeat enable row level security;
create function private.beat() returns void language sql security definer set search_path = ''
as $$ insert into private.heartbeat values (true, now()) on conflict (only_one) do update set at = excluded.at $$;

-- Says only which part has a problem, never how much there is of anything.
create function public.service_state() returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare late timestamptz := now() - interval '20 minutes'; bad text[] := '{}';
begin
  if coalesce((select h.at from private.heartbeat h), '-infinity') < now() - interval '5 minutes' then bad := bad || 'timers'::text; end if;
  if exists (select 1 from private.letters l where l.sent_at is null and l.tries < 8 and l.send_at < late)
    or exists (select 1 from public.messages m where m.status = 'queued' and m.direction = 'out' and m.send_at < late and not private.is_suspended(m.workspace_id)) then bad := bad || 'mail'::text; end if;
  if exists (select 1 from private.runs r where r.state = 'running' and r.next_at < late and not private.is_suspended(r.workspace_id)) then bad := bad || 'automations'::text; end if;
  return jsonb_build_object('ok', bad = '{}', 'late', bad);
end $$;

-- pg_cron writes a row for every run and removes none; several timers run each 10 seconds.
do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('beat', '* * * * *', 'select private.beat()');
    perform cron.schedule('timers-tidy', '11 * * * *', 'delete from cron.job_run_details where end_time < now() - interval ''2 days''');
  end if;
end $$;

revoke execute on function private.beat() from public, anon, authenticated;
revoke execute on function public.service_state() from public;
grant execute on function public.service_state() to anon, authenticated, service_role;
