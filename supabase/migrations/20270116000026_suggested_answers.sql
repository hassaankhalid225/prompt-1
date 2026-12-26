-- A suggested answer to a message to support, written by AI from the help articles. Staff ask for it,
-- read it, change it and send it as their own (ADM-09). Nothing of a workspace goes to the AI: only
-- the topic, the words of the person and the articles.

alter table private.tickets
  add column suggestion jsonb,
  add column suggestions smallint not null default 0,
  add column suggesting_at timestamptz;

-- Starts as the member of staff. Answers {refused} or what the AI may see.
create function public.suggest_start(ticket uuid) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  t private.tickets;
  blocked text;
begin
  perform private.need_staff('support');
  select * into t from private.tickets x where x.id = ticket for update;
  if t.id is null then return '{"refused": "gone"}'; end if;
  if t.topic in ('abuse', 'account') then return '{"refused": "topic"}'; end if;
  if t.state = 'closed' then return '{"refused": "closed"}'; end if;
  if t.account_id is null or t.workspace_id is null
    or not coalesce((select a.ai_help from public.accounts a where a.id = t.account_id), false)
    or not coalesce((select w.ai_help from public.workspaces w where w.id = t.workspace_id), false) then return '{"refused": "off_person"}'; end if;
  -- One, and two more on request.
  if t.suggestions >= 3 then return '{"refused": "used"}'; end if;
  if t.suggesting_at > now() - interval '1 minute' then return '{"refused": "running"}'; end if;
  blocked := private.ai_blocked(t.workspace_id);
  if blocked is not null then return jsonb_build_object('refused', blocked); end if;
  update private.tickets set suggestions = suggestions + 1, suggesting_at = now() where id = t.id;
  return jsonb_build_object('topic', t.topic, 'words', t.words
    || coalesce((select string_agg(E'\n\n' || r.words, '' order by r.id) from private.ticket_replies r where r.ticket_id = t.id and r.staff is null), ''));
end $$;

-- What came of it: {text, articles, aimed} or {why}. The cost is ours, not the customer's.
create function public.suggest_done(ticket uuid, result jsonb, entry jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
declare cost bigint := coalesce((entry ->> 'cost_micros')::bigint, 0);
begin
  update private.tickets set suggesting_at = null, suggestion = result || jsonb_build_object('at', now()) where id = ticket;
  if entry ->> 'model' is null then return; end if;
  insert into private.ai_log (duration_ms, task, model, tokens_in, cache_read, cache_written, tokens_out, cost_micros, outcome, detail, instructions_version)
  values (coalesce((entry ->> 'duration_ms')::integer, 0), 'support', entry ->> 'model', coalesce((entry ->> 'tokens_in')::integer, 0), coalesce((entry ->> 'cache_read')::integer, 0),
    coalesce((entry ->> 'cache_written')::integer, 0), coalesce((entry ->> 'tokens_out')::integer, 0), cost, entry ->> 'outcome', left(entry ->> 'detail', 200), '');
  if cost > 0 then
    insert into private.ai_spend as s (month, workspace_id, micros) values (private.this_month(), null, cost)
    on conflict (month, workspace_id) do update set micros = s.micros + excluded.micros;
  end if;
end $$;

alter function private.staff_ticket(uuid) rename to staff_ticket_plain;
create function private.staff_ticket(ticket uuid) returns jsonb language sql stable security definer set search_path = ''
as $$
  select private.staff_ticket_plain(ticket) || jsonb_build_object('suggestion', t.suggestion, 'suggestions_left', 3 - t.suggestions) from private.tickets t where t.id = ticket
$$;

revoke execute on function private.staff_ticket(uuid), private.staff_ticket_plain(uuid), public.suggest_start(uuid), public.suggest_done(uuid, jsonb, jsonb) from public, anon, authenticated;
grant execute on function public.suggest_start(uuid) to authenticated;
grant execute on function public.suggest_done(uuid, jsonb, jsonb) to service_role;
