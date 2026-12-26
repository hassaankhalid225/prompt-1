-- The assistant: conversations of one person, answers and prepared changes.
-- Rules: docs/prd/06_analytics_assistant_admin_platform.md, sections 3.2, 4.2 and 4.3, and
-- decisions 190 to 197.

-- Conversations --------------------------------------------------------------------------------

-- All three belong to one person in one workspace. Nobody else can read them.
create table public.chats (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  title text not null check (char_length(btrim(title)) between 1 and 80),
  last_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  unique (id, account_id, workspace_id)
);

create table public.chat_messages (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  chat_id uuid not null,
  role text not null check (role in ('person', 'assistant')),
  -- A record in the text is written [[kind:id|title]].
  body text not null default '' check (char_length(body) <= 20000),
  said_at timestamptz not null default now(),
  -- What the conversation was opened from: {"kind", "id", "title"}.
  about jsonb check (pg_column_size(about) <= 2000),
  -- The records the answer rests on.
  used jsonb not null default '[]' check (jsonb_typeof(used) = 'array' and pg_column_size(used) <= 30000),
  stopped boolean not null default false,
  -- Written by the sample assistant.
  sample boolean not null default false,
  rating smallint check (rating in (-1, 1)),
  rating_reasons text[] not null default '{}' check (rating_reasons <@ array['facts', 'records', 'misunderstood', 'long', 'untrue', 'unasked', 'other']),
  rating_words text not null default '' check (char_length(rating_words) <= 500),
  -- The person lets support read this question and answer.
  shared boolean not null default false,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (chat_id, account_id, workspace_id) references public.chats (id, account_id, workspace_id) on delete cascade
);
create index chat_messages_chat on public.chat_messages (chat_id, said_at);

-- A change the assistant prepared. Nothing happens before the person confirms it.
create table public.chat_cards (
  id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid not null default auth.uid() references public.accounts on delete cascade,
  chat_id uuid not null,
  message_id uuid not null references public.chat_messages on delete cascade,
  kind text not null check (kind in ('task', 'editTask', 'note', 'stage', 'snooze', 'email', 'copy', 'proposal', 'invoice', 'sequence', 'automation')),
  -- The record it is about: {"kind", "id", "title"}.
  about jsonb check (pg_column_size(about) <= 2000),
  fields jsonb not null default '{}' check (jsonb_typeof(fields) = 'object' and pg_column_size(fields) <= 30000),
  -- The values the record held when this was prepared.
  before jsonb not null default '{}' check (pg_column_size(before) <= 5000),
  -- "Prepared after reading text from ...". Set by the server.
  read_from text check (char_length(read_from) <= 300),
  links_removed smallint not null default 0,
  state text not null default 'waiting' check (state in ('waiting', 'done', 'cancelled', 'outdated')),
  edited boolean not null default false,
  result_id uuid,
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.accounts on delete set null,
  deleted_at timestamptz,
  version bigint not null default 1,
  versions jsonb not null default '{}',
  sync_id bigint not null default 0,
  foreign key (chat_id, account_id, workspace_id) references public.chats (id, account_id, workspace_id) on delete cascade
);
create index chat_cards_message on public.chat_cards (message_id);

do $$
declare
  t text;
  source text;
  changed text;
begin
  foreach t in array array['chats', 'chat_messages', 'chat_cards'] loop
    execute format('create index %I on public.%I (workspace_id, sync_id, id)', t || '_sync', t);
    execute format('create trigger stamp before insert or update on public.%I for each row execute function private.stamp()', t);
    execute format('create trigger versions before insert or update on public.%I for each row execute function private.count_versions()', t);
    execute format('create trigger tell after insert or update on public.%I for each row execute function private.tell_devices()', t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('create policy read on public.%I for select to authenticated using (account_id = (select auth.uid()) and private.can_read(workspace_id))', t);
    execute format('create policy add on public.%I for insert to authenticated with check (account_id = (select auth.uid()) and private.can_read(workspace_id))', t);
    execute format('create policy change on public.%I for update to authenticated using (account_id = (select auth.uid()) and private.can_read(workspace_id)) with check (account_id = (select auth.uid()))', t);
  end loop;
  source := pg_get_functiondef('private.is_synced(text)'::regprocedure);
  changed := replace(source, '''costs'')', '''costs'', ''chats'', ''chat_messages'', ''chat_cards'')');
  if changed = source then raise exception 'is_synced has changed'; end if;
  execute changed;
  source := pg_get_functiondef('private.note_conflict(uuid,text,uuid,text,jsonb,uuid,timestamptz,jsonb)'::regprocedure);
  changed := replace(source, '''costs'')', '''costs'', ''chats'', ''chat_messages'', ''chat_cards'')');
  if changed = source then raise exception 'note_conflict has changed'; end if;
  execute changed;
end $$;

-- The sample assistant works on the device, so a device may add conversations. They are read by
-- their own person only, and a card does nothing by itself: a confirmed change passes the checks
-- of its own table.
grant insert (id, workspace_id, title, last_at) on public.chats to authenticated;
grant update (title, last_at, deleted_at) on public.chats to authenticated;
grant insert (id, workspace_id, chat_id, role, body, said_at, about, used, stopped, sample) on public.chat_messages to authenticated;
grant update (rating, rating_reasons, rating_words, shared) on public.chat_messages to authenticated;
grant insert (id, workspace_id, chat_id, message_id, kind, about, fields, before, read_from, links_removed) on public.chat_cards to authenticated;
grant update (fields, edited, state, result_id) on public.chat_cards to authenticated;

create function private.guard_card() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then return new; end if;
  -- "Undo" of a done card does not make it wait again.
  if old.state <> 'waiting' and new.state = 'waiting' then
    raise exception 'decided' using errcode = 'check_violation';
  end if;
  if old.state = 'waiting' and new.state = 'done' and old.created_at < now() - interval '24 hours' then
    raise exception 'expired' using errcode = 'check_violation';
  end if;
  return new;
end $$;
create trigger guard before update on public.chat_cards for each row execute function private.guard_card();

-- What a person lets support read: a copy, without the conversation around it.
create table private.shared_answers (
  message_id uuid primary key,
  workspace_id uuid not null references public.workspaces on delete cascade,
  account_id uuid references public.accounts on delete set null,
  question text not null,
  answer text not null,
  reasons text[] not null,
  words text not null,
  at timestamptz not null default now()
);
alter table private.shared_answers enable row level security;

create function private.share_answer() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if new.shared and new.rating = -1 then
    insert into private.shared_answers (message_id, workspace_id, account_id, question, answer, reasons, words)
    values (new.id, new.workspace_id, new.account_id,
      coalesce((select m.body from public.chat_messages m where m.chat_id = new.chat_id and m.role = 'person' and m.said_at <= new.said_at
        order by m.said_at desc limit 1), ''), new.body, new.rating_reasons, new.rating_words)
    on conflict (message_id) do update set reasons = excluded.reasons, words = excluded.words;
  else
    delete from private.shared_answers s where s.message_id = new.id;
  end if;
  return null;
end $$;
create trigger share after update of rating, rating_reasons, rating_words, shared on public.chat_messages
  for each row execute function private.share_answer();

-- Asking ----------------------------------------------------------------------------------------

alter table private.ai_tasks drop constraint ai_tasks_task_check;
alter table private.ai_tasks
  add constraint ai_tasks_task_check check (task in ('read', 'draft', 'change', 'check', 'assist')),
  add column chat_id uuid,
  -- The answer that is being worked on, between two requests. Emptied at the end.
  add column work jsonb;
create index ai_tasks_chat on private.ai_tasks (chat_id) where chat_id is not null;

-- Ends what never came to an end, so that its unit and its text do not stay.
create function private.tidy_assistant() returns void
language plpgsql security definer set search_path = ''
as $$
declare t record;
begin
  for t in select x.id from private.ai_tasks x where x.task = 'assist' and x.ended_at is null
    and x.started_at < now() - interval '5 minutes' loop
    perform private.end_task(t.id, 'lost');
    update private.ai_tasks x set work = null where x.id = t.id;
  end loop;
  -- An hour is long enough for "Undo". The words go first, so that they leave the devices too.
  update public.chat_messages m set body = '', used = '[]', about = null, rating_words = '', deleted_at = now()
  from public.chats c where c.id = m.chat_id and c.deleted_at < now() - interval '1 hour' and m.deleted_at is null;
  update public.chat_cards k set fields = '{}', before = '{}', about = null, read_from = null, deleted_at = now()
  from public.chats c where c.id = k.chat_id and c.deleted_at < now() - interval '1 hour' and k.deleted_at is null;
  update public.chats c set title = 'Deleted' where c.deleted_at < now() - interval '1 hour' and c.title <> 'Deleted';
  delete from public.chats c where c.deleted_at < now() - interval '90 days';
end $$;

-- Takes one message of the month and answers with what the assistant needs to know, or with
-- {"refused": reason}. Called with the sign-in of the person.
create function public.assistant_start(
  workspace uuid, chat uuid, message uuid, words text, about jsonb default null
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := auth.uid();
  w public.workspaces;
  most integer;
  blocked text;
  now_used integer;
  task_id uuid;
begin
  if me is null or not coalesce(private.can_read(workspace), false) then return '{"refused": "no_permission"}'; end if;
  words := btrim(words);
  if words is null or char_length(words) not between 1 and 2000 then return '{"refused": "too_long"}'; end if;
  select * into w from public.workspaces x where x.id = workspace;
  if not w.ai_help then return '{"refused": "off_workspace"}'; end if;
  if not coalesce((select a.ai_help from public.accounts a where a.id = me), false) then return '{"refused": "off_person"}'; end if;

  perform pg_advisory_xact_lock(hashtextextended('ai:' || workspace, 0));
  if exists (select 1 from public.chats c where c.id = chat and (c.account_id <> me or c.workspace_id <> workspace or c.deleted_at is not null)) then
    return '{"refused": "no_permission"}';
  end if;
  if (select count(*) from public.chat_messages m where m.chat_id = chat and m.id <> message) >= 40 then return '{"refused": "full"}'; end if;
  if exists (select 1 from private.ai_tasks t where t.chat_id = chat and t.ended_at is null and t.started_at > now() - interval '3 minutes') then
    return '{"refused": "busy"}';
  end if;
  if (select count(*) from private.ai_tasks t where t.account_id = me and t.started_at > now() - interval '1 minute' and t.task <> 'check')
      >= private.ai_setting('requests_a_minute')
    or (select count(*) from private.ai_tasks t where t.account_id = me and t.ended_at is null and t.started_at > now() - interval '2 minutes')
      >= private.ai_setting('running_at_once') then
    return '{"refused": "too_fast"}';
  end if;
  select p.most into most from public.plan_limits p where p.plan = public.current_plan(workspace) and p.kind = 'messages';
  select u.used into now_used from public.ai_use u where u.workspace_id = workspace and u.month = private.this_month() and u.kind = 'messages';
  if coalesce(now_used, 0) >= most then return jsonb_build_object('refused', 'limit', 'most', most); end if;
  blocked := private.ai_blocked(workspace);
  if blocked is not null then return jsonb_build_object('refused', blocked); end if;

  insert into public.chats (id, workspace_id, account_id, title) values (chat, workspace, me, left(regexp_replace(words, '\s+', ' ', 'g'), 60))
  on conflict (id) do update set last_at = now();
  -- "Try again" sends the same message once more.
  insert into public.chat_messages as m (id, workspace_id, account_id, chat_id, role, body, about)
  values (message, workspace, me, chat, 'person', words, about)
  on conflict (id) do nothing;
  if not exists (select 1 from public.chat_messages m where m.id = message and m.chat_id = chat and m.account_id = me and m.role = 'person') then
    raise exception 'message' using errcode = 'check_violation';
  end if;
  insert into private.ai_tasks (workspace_id, account_id, task, chat_id, counted, counted_in)
  values (workspace, me, 'assist', chat, 'messages', private.this_month()) returning id into task_id;
  insert into public.ai_use as u (workspace_id, month, kind, used) values (workspace, private.this_month(), 'messages', 1)
  on conflict (workspace_id, month, kind) do update set used = u.used + 1;

  return jsonb_build_object(
    'task', task_id,
    'role', private.my_role(workspace),
    'plan', public.current_plan(workspace),
    'zone', w.time_zone,
    'currency', w.currency,
    'facts', (select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'kind', f.kind, 'fields', f.fields, 'use', f.use_in_proposals)
      order by f.kind, f.position), '[]') from public.profile_facts f
      where f.workspace_id = workspace and f.deleted_at is null and f.state = 'confirmed' and f.use_in_proposals <> 'private'),
    'history', (select coalesce(jsonb_agg(jsonb_build_object('role', h.role, 'body', h.body) order by h.said_at), '[]') from (
      select m.role, m.body, m.said_at from public.chat_messages m where m.chat_id = chat and m.id <> message order by m.said_at desc limit 40) h));
end $$;

-- The work of an answer that waits for lookups. Only for the person who asked.
create function public.assistant_resume(task_id uuid) returns jsonb
language sql security definer set search_path = ''
as $$
  update private.ai_tasks t set work = t.work || '{"taken": true}'
  where t.id = task_id and t.account_id = auth.uid() and t.task = 'assist' and t.ended_at is null and t.work is not null
    and not t.work ? 'taken' and t.started_at > now() - interval '3 minutes'
  returning t.work - 'taken'
$$;

create function public.assistant_keep(task_id uuid, work jsonb) returns void
language sql security definer set search_path = ''
as $$ update private.ai_tasks t set work = assistant_keep.work where t.id = task_id and t.ended_at is null $$;

-- Which of these leads the AI may not read: "Client asked for no AI", or a board that forbids it.
create function public.assistant_closed_leads(task_id uuid, leads uuid[]) returns uuid[]
language sql stable security definer set search_path = ''
as $$
  select coalesce(array_agg(l.id), '{}') from public.leads l join private.ai_tasks t on t.id = task_id and t.workspace_id = l.workspace_id
  where l.id = any (leads) and (coalesce(l.no_ai, private.asks_for_no_ai(l.title || E'\n' || l.captured_text || E'\n' || l.description))
    or not l.ai_reading_allowed)
$$;

-- What a prepared change needs to know of its record. Runs as the person, so it finds only what
-- that person may read; null for somebody who may not change it.
create function public.assistant_target(kind text, id uuid) returns jsonb
language sql stable set search_path = ''
as $$
  select case assistant_target.kind
    when 'lead' then (select jsonb_build_object('title', l.title, 'stage', l.stage, 'snoozed_until', l.snoozed_until,
      'marketplace', l.marketplace is not null,
      'email', l.client_email is not null, 'closed_to_ai', coalesce(l.no_ai, false) or not l.ai_reading_allowed,
      'name', l.client_name, 'company', l.client_company,
      'words', left(l.captured_text || E'\n' || l.description, 20000))
      from public.leads l where l.id = assistant_target.id and l.deleted_at is null and private.can_edit(l.workspace_id))
    when 'client' then (select jsonb_build_object('title', c.name,
      'email', exists (select 1 from public.contacts p where p.client_id = c.id and p.email is not null and p.deleted_at is null))
      from public.clients c where c.id = assistant_target.id and c.deleted_at is null and private.can_edit(c.workspace_id))
    when 'project' then (select jsonb_build_object('title', p.name, 'client_id', p.client_id)
      from public.projects p where p.id = assistant_target.id and p.deleted_at is null and private.can_edit(p.workspace_id))
    when 'task' then (select jsonb_build_object('title', t.title, 'due_on', t.due_on, 'done', t.done_at is not null,
      'lead_id', t.lead_id, 'client_id', t.client_id)
      from public.tasks t where t.id = assistant_target.id and t.deleted_at is null and private.can_edit(t.workspace_id))
    when 'sequence' then (select jsonb_build_object('title', s.name)
      from public.sequences s where s.id = assistant_target.id and s.deleted_at is null and private.can_edit(s.workspace_id))
  end
$$;

-- The finished answer: {"message", "body", "used", "stopped", "cards": [...]}.
create function public.assistant_finish(task_id uuid, result jsonb) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t private.ai_tasks;
begin
  t := private.end_task(task_id, case when coalesce((result ->> 'stopped')::boolean, false) then 'stopped' else 'done' end);
  update private.ai_tasks x set work = null where x.id = task_id;
  -- Deleted while the answer was being written.
  if not exists (select 1 from public.chats c where c.id = t.chat_id and c.deleted_at is null) then return; end if;
  insert into public.chat_messages (id, workspace_id, account_id, chat_id, role, body, used, stopped)
  values ((result ->> 'message')::uuid, t.workspace_id, t.account_id, t.chat_id, 'assistant', left(result ->> 'body', 20000),
    coalesce(result -> 'used', '[]'), coalesce((result ->> 'stopped')::boolean, false));
  insert into public.chat_cards (id, workspace_id, account_id, chat_id, message_id, kind, about, fields, before, read_from, links_removed)
  select (c ->> 'id')::uuid, t.workspace_id, t.account_id, t.chat_id, (result ->> 'message')::uuid, c ->> 'kind', nullif(c -> 'about', 'null'),
    c -> 'fields', coalesce(c -> 'before', '{}'), left(c ->> 'read_from', 300), coalesce((c ->> 'links_removed')::smallint, 0::smallint)
  from jsonb_array_elements(coalesce(result -> 'cards', '[]')) c limit 5;
  update public.chats c set last_at = now() where c.id = t.chat_id;
end $$;

create function public.assistant_fail(task_id uuid, reason text) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.end_task(task_id, left(reason, 40));
  update private.ai_tasks x set work = null where x.id = task_id;
end $$;

-- The app asks the running answer of a conversation to end.
create function public.assistant_stop(chat uuid) returns void
language sql security definer set search_path = ''
as $$ update private.ai_tasks t set outcome = 'stopping' where t.chat_id = chat and t.account_id = auth.uid() and t.ended_at is null $$;

revoke execute on function public.assistant_start(uuid, uuid, uuid, text, jsonb), public.assistant_resume(uuid), public.assistant_keep(uuid, jsonb),
  public.assistant_closed_leads(uuid, uuid[]), public.assistant_target(text, uuid), public.assistant_finish(uuid, jsonb),
  public.assistant_fail(uuid, text), public.assistant_stop(uuid) from public, anon, authenticated;
grant execute on function public.assistant_start(uuid, uuid, uuid, text, jsonb), public.assistant_resume(uuid), public.assistant_target(text, uuid),
  public.assistant_stop(uuid) to authenticated;
grant execute on function public.assistant_keep(uuid, jsonb), public.assistant_closed_leads(uuid, uuid[]), public.assistant_finish(uuid, jsonb),
  public.assistant_fail(uuid, text) to service_role;

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('assistant', '*/5 * * * *', 'select private.tidy_assistant()');
  end if;
end $$;
