-- A client who answers a proposal, a contract or an invoice has contacted the workspace, as one who
-- writes an email has. The next email to them is no first email to a stranger.
create function private.client_answered() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into private.addresses (workspace_id, email, wrote_at)
  select p.workspace_id, p.to_email, new.at from public.papers p where p.id = new.paper_id and p.to_email is not null
  on conflict (workspace_id, email) do update set wrote_at = coalesce(private.addresses.wrote_at, excluded.wrote_at);
  return null;
end $$;
revoke execute on function private.client_answered() from public, anon, authenticated;

create trigger answered after insert on public.paper_events for each row
  when (new.what in ('accepted', 'declined', 'asked', 'signed', 'saysPaid')) execute function private.client_answered();

-- Automations run once a minute. A lead that has moved on by then, because the client accepted at
-- once, is not asked about any more.
do $$
declare
  source text := pg_get_functiondef('private.run_automations(timestamptz)'::regprocedure);
  changed text := replace(source, 'if r.position = 0 and not private.meets(a.conditions, l, c) then',
    'if r.position = 0 and (not private.meets(a.conditions, l, c)
      or a."trigger" ->> ''kind'' = ''stageChanged'' and l.stage is distinct from coalesce(a."trigger" ->> ''to'', l.stage)) then');
begin
  if changed = source then raise exception 'run_automations has changed'; end if;
  execute changed;
end $$;
