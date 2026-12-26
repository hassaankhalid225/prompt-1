-- API keys, the public API and outgoing webhooks. Section 4.10 of
-- docs/prd/01_start_account_settings.md; what differs is in docs/DECISIONS.md from 228. The Edge
-- Function "api" receives and sends; the rules are here.

create or replace function pg_temp.patch(fn regprocedure, was text, becomes text) returns void language plpgsql as $$
declare body text := pg_get_functiondef(fn);
begin
  if position(was in body) = 0 then raise exception 'patch does not fit %: %', fn, was; end if;
  execute replace(body, was, becomes);
end $$;

create table public.api_keys (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 50),
  starts text not null,
  may text[] not null check (may <@ array['read', 'leads', 'clients'] and cardinality(may) > 0),
  expires_at timestamptz,
  last_used_at timestamptz,
  limited_at timestamptz,
  revoked_at timestamptz,
  -- 'left': the person who made it lost access or is no longer an admin.
  revoked_for text check (revoked_for in ('person', 'left')),
  made_by text not null default '',
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null
);
create index api_keys_workspace on public.api_keys (workspace_id);
create table private.api_secrets (
  key_id uuid primary key references public.api_keys on delete cascade,
  hash text not null unique,
  minute timestamptz,
  used integer not null default 0
);
create table private.api_creates (
  key_id uuid not null references public.api_keys on delete cascade,
  route text not null,
  idempotency text not null,
  record_id uuid not null,
  at timestamptz not null default now(),
  primary key (key_id, route, idempotency)
);

create table public.endpoints (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces on delete cascade,
  address text not null check (char_length(address) <= 500),
  about text not null default '' check (char_length(about) <= 80),
  events text[] not null check (cardinality(events) between 1 and 20),
  -- 'failing': nothing got through for 3 days. 'check': the person who made it is gone.
  state text not null default 'on' check (state in ('on', 'off', 'failing', 'check')),
  good_at timestamptz,
  last_at timestamptz,
  last_result text,
  made_by text not null default '',
  created_at timestamptz not null default now(),
  created_by uuid references public.accounts on delete set null,
  unique (workspace_id, address)
);
create table private.endpoint_secrets (
  endpoint_id uuid primary key references public.endpoints on delete cascade,
  -- The secret is worked out from this and the server's own key, so it is stored nowhere.
  serial uuid not null default gen_random_uuid(),
  old_serial uuid,
  old_until timestamptz
);
create table private.deliveries (
  id uuid primary key default gen_random_uuid(),
  endpoint_id uuid not null references public.endpoints on delete cascade,
  event text not null,
  body jsonb not null,
  tries smallint not null default 0,
  state text not null default 'waiting' check (state in ('waiting', 'delivered', 'failed')),
  next_at timestamptz default now(),
  claimed_at timestamptz,
  code smallint,
  ms integer,
  reply text,
  problem text,
  tried jsonb not null default '[]',
  created_at timestamptz not null default now()
);
create index deliveries_due on private.deliveries (next_at) where state = 'waiting';
create index deliveries_endpoint on private.deliveries (endpoint_id, created_at desc);

do $$ declare t text; begin
  foreach t in array array['api_keys', 'endpoints'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('create policy "admins read" on public.%I for select to authenticated using (private.can_manage(workspace_id))', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  foreach t in array array['api_secrets', 'api_creates', 'endpoint_secrets', 'deliveries'] loop
    execute format('alter table private.%I enable row level security', t);
  end loop;
end $$;

insert into private.mail_limits (key, value) values ('api_minute', 60), ('api_leads_day', 2000), ('api_keys', 10), ('endpoints', 5);

-- A person or client that a program added gets no automatic email before it wrote (Rule C7).
alter table public.clients add column origin text not null default 'app' check (origin in ('app', 'api'));
alter table public.contacts add column origin text not null default 'app' check (origin in ('app', 'api'));
create function private.added_by_hand(workspace uuid, address text) returns boolean language sql stable security definer set search_path = ''
as $$
  select address is null
    or not exists (select 1 from public.contacts k where k.workspace_id = workspace and k.email = lower(address) and k.origin = 'api' and k.deleted_at is null)
    or exists (select 1 from public.contacts k where k.workspace_id = workspace and k.email = lower(address) and k.origin = 'app' and k.deleted_at is null)
    or exists (select 1 from private.addresses a where a.workspace_id = workspace and a.email = lower(address) and a.wrote_at is not null)
$$;
select pg_temp.patch('private.run_automations(timestamptz)'::regprocedure, $q$private.may_write_alone(l.id, address) and$q$, $q$private.may_write_alone(l.id, address) and private.added_by_hand(r.workspace_id, address) and$q$);

-- A change of stage by a key starts no automation, and the audit log names the key.
create function private.by_key() returns text language sql stable set search_path = '' as $$ select nullif(current_setting('tapish.key', true), '') $$;
select pg_temp.patch('private.lead_moved()'::regprocedure, $q$    perform private.fire('stageChanged', new.workspace_id, new.id, new.client_id, null, new.id || ':' || new.stage || ':' || new.version,
      jsonb_build_object('from', old.stage, 'to', new.stage));$q$, $q$    if private.by_key() is null then
      perform private.fire('stageChanged', new.workspace_id, new.id, new.client_id, null, new.id || ':' || new.stage || ':' || new.version,
        jsonb_build_object('from', old.stage, 'to', new.stage));
    end if;$q$);
select pg_temp.patch('private.audit_change()'::regprocedure, $q$if me is null and tg_table_name not in$q$, $q$if me is null and private.by_key() is null and tg_table_name not in$q$);
select pg_temp.patch('private.audit_change()'::regprocedure, $q$coalesce(private.name_of(me), 'Tapish')$q$, $q$coalesce(private.name_of(me), 'API key: ' || private.by_key(), 'Tapish')$q$);

-- The records as the API and the webhooks show them ------------------------------------

create function private.amount_text(minor bigint, currency text) returns text language sql immutable set search_path = ''
as $$ select round(minor / power(10::numeric, private.decimals(currency)), private.decimals(currency))::text $$;
create function private.time_text(moment text) returns text language sql stable set search_path = ''
as $$ select to_char(moment::timestamptz at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"') $$;
create function private.snake(word text) returns text language sql immutable set search_path = ''
as $$ select lower(regexp_replace(word, '([a-z])([A-Z])', '\1_\2', 'g')) $$;
create function private.stage_word(stage text) returns text language sql immutable set search_path = ''
as $$ select case stage when 'fresh' then 'New' when 'contacted' then 'Contacted' when 'proposalSent' then 'Proposal sent' when 'negotiating' then 'Negotiating' when 'won' then 'Won' when 'lost' then 'Lost' when 'dismissed' then 'Dismissed' end $$;

create function private.api_view(kind text, r jsonb) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
  v jsonb;
  money text;
  client text;
begin
  if r ? 'client_id' and kind in ('proposal', 'contract', 'invoice') then
    client := coalesce((select c.name from public.clients c where c.id = (r ->> 'client_id')::uuid), nullif(r ->> 'to_name', ''));
  end if;
  case kind
  when 'lead' then
    money := r ->> 'value_currency';
    -- The words of a listing belong to its board and do not leave through a program.
    v := jsonb_build_object('title', case when r ->> 'source' = 'jobBoard' then 'Lead from ' || (r ->> 'via') else r ->> 'title' end,
      'description', case when r ->> 'source' = 'jobBoard' then null else nullif(r ->> 'description', '') end,
      'link', r -> 'link', 'budget_kind', r -> 'budget_kind', 'budget_min', private.amount_text((r ->> 'value_minor')::bigint, money), 'budget_max', private.amount_text(coalesce(r ->> 'budget_max_minor', r ->> 'value_minor')::bigint, money),
      'currency', case when r ->> 'value_minor' is not null then money end, 'deadline', r -> 'deadline', 'skills_asked', r -> 'skills', 'tags', r -> 'tags', 'client_name', r -> 'client_name', 'client_company', r -> 'client_company',
      'client_email', r -> 'client_email', 'client_phone', r -> 'client_phone', 'client_country', r -> 'client_country', 'contact_kind', private.snake(nullif(r ->> 'relationship', 'notSure')), 'stage', private.stage_word(r ->> 'stage'),
      'score', r -> 'score', 'band', r -> 'band', 'source', case r ->> 'source' when 'form' then 'web_form' else private.snake(r ->> 'source') end, 'marketplace', r -> 'marketplace', 'enquiry', r -> 'enquiry',
      'possible_duplicate_of', r -> 'looks_like', 'client_id', r -> 'client_id', 'assigned_to', private.name_of((r ->> 'assigned_to')::uuid), 'snoozed_until', private.time_text(r ->> 'snoozed_until'));
  when 'note' then v := jsonb_build_object('text', r -> 'body', 'lead_id', r -> 'lead_id', 'author', private.name_of((r ->> 'created_by')::uuid));
  when 'task' then v := jsonb_build_object('title', r -> 'title', 'due_date', r -> 'due_on', 'due_time', left(r ->> 'due_at', 5), 'done', r ->> 'done_at' is not null, 'lead_id', r -> 'lead_id', 'assigned_to', private.name_of((r ->> 'assigned_to')::uuid), 'done_at', private.time_text(r ->> 'done_at'));
  when 'client' then v := jsonb_build_object('name', r -> 'name', 'type', r -> 'kind', 'company_name', nullif(r ->> 'company', ''), 'country', r -> 'country', 'time_zone', r -> 'time_zone', 'currency', r -> 'currency', 'billing_address', nullif(r ->> 'address', ''), 'tax_id', r -> 'tax_id', 'tags', r -> 'tags',
      'origin', r -> 'origin', 'marketplace', r -> 'marketplace', 'do_not_contact', r ->> 'do_not_contact_at' is not null, 'won_from_lead_id', r -> 'won_from', 'archived_at', private.time_text(r ->> 'archived_at'));
  when 'person' then v := jsonb_build_object('name', r -> 'name', 'role', nullif(r ->> 'role', ''), 'email', r -> 'email', 'phone', r -> 'phone', 'client_id', r -> 'client_id', 'origin', r -> 'origin', 'primary', r -> 'is_primary');
  when 'proposal', 'contract', 'invoice' then
    money := r ->> 'currency';
    v := jsonb_build_object('number', r -> 'number', 'title', r -> 'title', 'lead_id', r -> 'lead_id', 'client_id', r -> 'client_id', 'client_name', client,
      'state', case r ->> 'status' when 'partial' then 'partially_paid' when 'signed' then 'signed_by_client' when 'complete' then 'fully_signed' else r ->> 'status' end, 'total', private.amount_text((r ->> 'total_minor')::bigint, money), 'currency', money, 'sent_at', private.time_text(r ->> 'first_sent_at'));
    if kind = 'invoice' then
      v := v - 'lead_id' - 'title' || jsonb_build_object('project_id', r -> 'project_id', 'issue_date', r -> 'issued_on', 'due_date', r -> 'ends_on', 'amount_paid', private.amount_text((r ->> 'paid_minor')::bigint, money), 'amount_due', private.amount_text(greatest((r ->> 'due_minor')::bigint - (r ->> 'paid_minor')::bigint, 0), money));
    elsif kind = 'proposal' then
      v := v || jsonb_build_object('valid_until', r -> 'ends_on', 'first_viewed_at', private.time_text(r ->> 'viewed_at'), 'accepted_at', case when r ->> 'status' = 'accepted' then private.time_text(r ->> 'answered_at') end, 'declined_at', case when r ->> 'status' = 'declined' then private.time_text(r ->> 'answered_at') end);
    else v := v || jsonb_build_object('proposal_id', r -> 'from_id', 'signed_by_client_at', private.time_text(r ->> 'answered_at')); end if;
  when 'payment' then
    select p.currency into money from public.papers p where p.id = (r ->> 'paper_id')::uuid;
    v := jsonb_build_object('invoice_id', r -> 'paper_id', 'kind', private.snake(r ->> 'kind'), 'amount', private.amount_text((r ->> 'minor')::bigint, money), 'currency', money, 'paid_on', r -> 'paid_on', 'method', r -> 'method', 'note', nullif(r ->> 'note', ''));
  when 'project' then v := jsonb_build_object('name', r -> 'name', 'client_id', r -> 'client_id', 'lead_id', r -> 'lead_id', 'state', private.snake(r ->> 'status'), 'start_date', r -> 'starts_on', 'due_date', r -> 'ends_on');
  when 'time_entry' then v := jsonb_build_object('project_id', r -> 'project_id', 'member', private.name_of((r ->> 'account_id')::uuid), 'date', r -> 'day', 'minutes', case when r ->> 'ended_at' is not null then round(extract(epoch from (r ->> 'ended_at')::timestamptz - (r ->> 'started_at')::timestamptz) / 60) end, 'billable', r -> 'billable', 'note', nullif(r ->> 'note', ''), 'invoice_id', r -> 'paper_id');
  when 'booking' then v := jsonb_build_object('starts_at', private.time_text(r ->> 'starts_at'), 'ends_at', private.time_text(r ->> 'ends_at'), 'lead_id', r -> 'lead_id', 'client_id', r -> 'client_id');
  end case;
  return jsonb_build_object('id', r -> 'id') || v || jsonb_build_object('created_at', private.time_text(r ->> 'created_at'), 'updated_at', private.time_text(r ->> 'updated_at'));
end $$;

-- The keys --------------------------------------------------------------------------------

-- new and revoke. The full key is in the answer to "new" only.
create function public.change_key(workspace uuid, action text, key uuid default null, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  k public.api_keys;
  secret text;
begin
  perform private.need_manager(workspace);
  if action = 'revoke' then
    update public.api_keys x set revoked_at = now(), revoked_for = 'person' where x.id = key and x.workspace_id = workspace and x.revoked_at is null returning * into k;
    if k.id is null then return '{"refused":"gone"}'; end if;
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'deleted', 'api_keys', k.id, k.name, '{}');
    perform private.tell_one(workspace, private.owner_of(workspace), 'team', 'keyGone:' || k.name);
    return '{"ok":true}';
  elsif action <> 'new' then return '{"refused":"action"}'; end if;
  perform private.need_code();
  if coalesce(public.current_plan(workspace), 'free') = 'free' then return '{"refused":"plan"}'; end if;
  perform pg_advisory_xact_lock(hashtextextended('keys:' || workspace, 0));
  if (select count(*) from public.api_keys x where x.workspace_id = workspace and x.revoked_at is null and coalesce(x.expires_at, 'infinity') > now()) >= private.mail_limit('api_keys') then return '{"refused":"most"}'; end if;
  if exists (select 1 from public.api_keys x where x.workspace_id = workspace and x.revoked_at is null and coalesce(x.expires_at, 'infinity') > now() and lower(x.name) = lower(btrim(data ->> 'name'))) then return '{"refused":"name"}'; end if;
  -- 32 letters and digits from two random numbers.
  secret := 'tap_live_' || left(encode(sha256((gen_random_uuid()::text || gen_random_uuid()::text)::bytea), 'hex'), 32);
  insert into public.api_keys (workspace_id, name, starts, may, expires_at, made_by, created_by)
  values (workspace, btrim(data ->> 'name'), left(secret, 13), array(select jsonb_array_elements_text(data -> 'may')), now() + make_interval(days => (data ->> 'days')::integer), private.name_of(auth.uid()), auth.uid()) returning * into k;
  insert into private.api_secrets (key_id, hash) values (k.id, encode(sha256(secret::bytea), 'hex'));
  perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'created', 'api_keys', k.id, k.name, '{}');
  perform private.tell_one(workspace, private.owner_of(workspace), 'team', 'keyMade:' || k.name);
  return jsonb_build_object('ok', true, 'key', k.id, 'secret', secret);
end $$;

-- The API ----------------------------------------------------------------------------------

-- The fields a key may write: the type and its limit.
create function private.api_fields(kind text) returns jsonb language sql immutable set search_path = ''
as $$ select case kind
  when 'lead' then '{"title":["text",200],"description":["text",20000],"link":["link",2000],"budget_kind":["one","fixed","hourly"],"budget_min":["amount"],"budget_max":["amount"],"currency":["currency"],"deadline":["date"],"skills_asked":["words",30,50],"tags":["words",20,30],"client_name":["text",120],"client_company":["text",120],"client_email":["email"],"client_phone":["text",40],"client_country":["country"],"contact_kind":["one","past_client","referral","contacted_me","invited","public_post"],"stage":["one","New","Contacted","Proposal sent","Negotiating"]}'::jsonb
  when 'note' then '{"text":["text",5000]}'
  when 'task' then '{"title":["text",200],"due_date":["date"],"due_time":["time"],"done":["bool"]}'
  when 'client' then '{"name":["text",120],"type":["one","company","individual"],"company_name":["text",120],"country":["country"],"time_zone":["zone"],"currency":["currency"],"billing_address":["text",500],"tax_id":["text",40],"tags":["words",20,30]}'
  when 'person' then '{"name":["text",120],"role":["text",60],"email":["email"],"phone":["text",40],"client_id":["id"]}' else '{}' end $$;

create function private.api_problem(rule jsonb, v jsonb) returns text language plpgsql stable set search_path = ''
as $$
declare w text := v #>> '{}';
begin
  if v = 'null' then return null; end if;
  if (rule ->> 0) = 'bool' then return case when jsonb_typeof(v) <> 'boolean' then 'must be true or false' end; end if;
  if (rule ->> 0) = 'words' then
    return case when jsonb_typeof(v) <> 'array' then 'must be a list of texts'
      when jsonb_array_length(v) > (rule ->> 1)::integer or exists (select 1 from jsonb_array_elements(v) x where jsonb_typeof(x) <> 'string' or char_length(btrim(x #>> '{}')) not between 1 and (rule ->> 2)::integer) then format('must be up to %s texts of up to %s characters', rule ->> 1, rule ->> 2) end;
  end if;
  if (rule ->> 0) = 'amount' and jsonb_typeof(v) = 'number' then null; elsif jsonb_typeof(v) <> 'string' then return 'must be a text'; end if;
  return case rule ->> 0
    when 'text' then case when char_length(w) > (rule ->> 1)::integer then format('must be at most %s characters', rule ->> 1) end
    when 'link' then case when char_length(w) > 2000 or w !~* '^https?://[^\s"<>]+$' then 'must be a web address' end
    when 'one' then case when not (rule - 0) ? w then 'must be one of: ' || (select string_agg(x, ', ') from jsonb_array_elements_text(rule - 0) x) end
    when 'amount' then case when w !~ '^\d{1,9}(\.\d{1,3})?$' then 'must be an amount such as "1500.00"' end
    when 'currency' then case when w !~ '^[A-Z]{3}$' then 'must be a currency code such as USD' end
    when 'country' then case when w !~ '^[A-Z]{2}$' then 'must be a country code such as DE' end
    when 'email' then case when not private.is_email(w) or char_length(w) > 254 then 'must be an email address' end
    when 'date' then case when w !~ '^\d{4}-\d{2}-\d{2}$' or not pg_input_is_valid(w, 'date') then 'must be a date such as 2027-01-07' end
    when 'time' then case when w !~ '^([01]\d|2[0-3]):[0-5]\d$' then 'must be a time such as 09:30' end
    when 'zone' then case when not private.is_time_zone(w) then 'must be a time zone such as Europe/Paris' end
    when 'id' then case when not pg_input_is_valid(w, 'uuid') then 'must be an id' end end;
end $$;

create function private.api_no(code integer, error text, message text, more jsonb default '{}') returns jsonb language sql immutable set search_path = ''
as $$ select jsonb_build_object('code', code, 'body', jsonb_build_object('error', error, 'message', message) || more) $$;

create function public.api_call(token text, method text, path text[], query jsonb default '{}', body jsonb default null, idempotency text default null) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  k public.api_keys;
  s private.api_secrets;
  moment timestamptz := now();
  kinds constant jsonb := '{"leads":["lead","leads"],"clients":["client","clients"],"people":["person","contacts"],"proposals":["proposal","papers"],"contracts":["contract","papers"],"invoices":["invoice","papers"],"payments":["payment","payments"],"projects":["project","projects"],"time-entries":["time_entry","time_entries"],"notes":["note","notes"],"tasks":["task","tasks"]}';
  kind text; tbl text; parent uuid; record uuid; how text; need text;
  f jsonb; v jsonb; bad jsonb := '[]'; r jsonb; rows_ jsonb; name text; note text;
  n integer; most integer; money text; after_at timestamptz; after_id uuid; cursor_ text;
  zone text; lowest bigint; highest bigint; made boolean := false; room uuid;
begin
  if coalesce(token, '') = '' then return private.api_no(401, 'key_missing', 'Send your key in the header Authorization: Bearer.'); end if;
  select * into s from private.api_secrets x where x.hash = encode(sha256(token::bytea), 'hex') for update;
  if s.key_id is null then return private.api_no(401, 'key_unknown', 'This key is not known.'); end if;
  select * into k from public.api_keys x where x.id = s.key_id;
  room := k.workspace_id;
  if k.revoked_at is not null then return private.api_no(401, 'key_revoked', 'This key was revoked.'); end if;
  if k.expires_at <= moment then return private.api_no(401, 'key_expired', 'This key has expired.'); end if;
  if s.minute = date_trunc('minute', moment) and s.used >= private.mail_limit('api_minute') then
    update public.api_keys x set limited_at = moment where x.id = k.id;
    return private.api_no(429, 'rate_limited', 'Too many requests in this minute.', jsonb_build_object('retry_after_seconds', 60 - extract(second from moment)::integer));
  end if;
  update private.api_secrets x set minute = date_trunc('minute', moment), used = case when x.minute = date_trunc('minute', moment) then x.used + 1 else 1 end where x.key_id = k.id;
  if k.last_used_at is null or k.last_used_at < moment - interval '1 minute' then update public.api_keys x set last_used_at = moment where x.id = k.id; end if;
  if coalesce(public.current_plan(room), 'free') = 'free' then return private.api_no(403, 'plan_required', 'The plan of this workspace does not include the API.'); end if;
  if private.is_suspended(room) then return private.api_no(403, 'plan_required', 'This workspace is suspended.'); end if;

  -- Which route it is.
  n := cardinality(path);
  if n between 1 and 2 and kinds ? path[1] and (n = 2 or path[1] not in ('notes', 'tasks')) then
    kind := kinds -> path[1] ->> 0; tbl := kinds -> path[1] ->> 1;
    if n = 2 then record := case when pg_input_is_valid(path[2], 'uuid') then path[2]::uuid else gen_random_uuid() end; end if;
  elsif n = 3 and path[1] = 'leads' and path[3] in ('notes', 'tasks') then
    kind := kinds -> path[3] ->> 0; tbl := path[3];
    parent := case when pg_input_is_valid(path[2], 'uuid') then path[2]::uuid else gen_random_uuid() end;
  end if;
  how := case when kind is null then null when method = 'GET' and not (kind in ('note', 'task') and record is not null) then 'read'
    when kind in ('lead', 'note', 'task', 'client', 'person') and (method = 'POST' and record is null or method = 'PATCH' and record is not null) then 'write' end;
  if how is null then return private.api_no(404, 'not_found', 'There is nothing at this address.'); end if;
  need := case when how = 'read' then 'read' when kind in ('client', 'person') then 'clients' else 'leads' end;
  if not need = any (k.may) then return private.api_no(403, 'not_allowed_for_key', 'This key may not do that.'); end if;
  if parent is not null and not exists (select 1 from public.leads l where l.id = parent and l.workspace_id = room and l.deleted_at is null) then return private.api_no(404, 'not_found', 'There is no such lead.'); end if;

  if how = 'read' and record is null then
    if coalesce(query ->> 'limit', '50') !~ '^([1-9]\d?|100)$' then return private.api_no(400, 'bad_request', 'limit must be 1 to 100.'); end if;
    most := coalesce(query ->> 'limit', '50')::integer;
    if query ? 'after' then
      begin
        cursor_ := convert_from(decode(translate(query ->> 'after', '-_', '+/'), 'base64'), 'UTF8');
        if split_part(cursor_, '|', 3)::timestamptz < moment - interval '1 day' then raise exception 'old'; end if;
        after_at := split_part(cursor_, '|', 1)::timestamptz; after_id := split_part(cursor_, '|', 2)::uuid;
      exception when others then return private.api_no(400, 'bad_request', 'The cursor is not valid or older than a day.');
      end;
    end if;
    execute format($q$select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc, x.id desc), '[]') from (select * from public.%I t where t.workspace_id = $1 and t.deleted_at is null
      and ($2 is null or (t.created_at, t.id) < ($2, $3)) and ($4 is null or (to_jsonb(t) ->> 'lead_id')::uuid = $4) %s order by t.created_at desc, t.id desc limit $5) x$q$, tbl, case when tbl = 'papers' then format('and t.kind = %L', kind) else '' end)
    into rows_ using room, after_at, after_id, parent, most + 1;
    r := rows_ -> (most - 1);
    return jsonb_build_object('code', 200, 'body', jsonb_build_object('data', (select coalesce(jsonb_agg(private.api_view(kind, x) order by o), '[]') from jsonb_array_elements(rows_) with ordinality y (x, o) where o <= most),
      'has_more', jsonb_array_length(rows_) > most, 'next_cursor', case when jsonb_array_length(rows_) > most then translate(replace(encode(convert_to(concat_ws('|', r ->> 'created_at', r ->> 'id', moment::text), 'UTF8'), 'base64'), E'\n', ''), '+/', '-_') end));
  end if;

  if how = 'write' then
    if body is null or jsonb_typeof(body) <> 'object' then return private.api_no(400, 'bad_request', 'The body is not a JSON object.'); end if;
    -- What the automatic work trusts is never set by a program.
    select x into name from jsonb_object_keys(body) x where x in ('marketplace', 'enquiry', 'do_not_contact', 'origin', 'primary', 'source', 'direct_work_allowed') limit 1;
    if name is not null then return private.api_no(403, 'not_allowed_for_key', format('A key may not set %s.', name)); end if;
    f := private.api_fields(kind);
    if method = 'POST' then f := f - 'stage' - 'done'; else f := f - 'client_id'; end if;
    for name, v in select * from jsonb_each(body) loop
      note := case when not f ? name then 'is not a field that can be sent here' else private.api_problem(f -> name, v) end;
      if note is not null then bad := bad || jsonb_build_object('field', name, 'problem', note); end if;
    end loop;
    if method = 'POST' then
      note := case kind when 'note' then 'text' when 'lead' then case when body ->> 'description' is null then 'title' end else case when kind = 'person' and body ->> 'email' is not null then null when kind in ('task', 'client') then case kind when 'task' then 'title' else 'name' end else 'name' end end;
      if note is not null and coalesce(btrim(body ->> note), '') = '' then bad := bad || jsonb_build_object('field', note, 'problem', 'is needed'); end if;
      if kind = 'person' and body ->> 'client_id' is null then bad := bad || '{"field":"client_id","problem":"is needed"}'; end if;
    elsif kind <> 'lead' or body ? 'title' then
      note := case kind when 'note' then 'text' when 'client' then 'name' when 'person' then 'name' else 'title' end;
      if body ? note and coalesce(btrim(body ->> note), '') = '' then bad := bad || jsonb_build_object('field', note, 'problem', 'cannot be empty'); end if;
    end if;
    if (body ->> 'budget_min' is not null or body ->> 'budget_max' is not null) and body ->> 'currency' is null then bad := bad || '{"field":"currency","problem":"is needed with an amount"}'; end if;
    if kind = 'lead' and method = 'PATCH' and body ? 'currency' and not (body ? 'budget_min' or body ? 'budget_max') then bad := bad || '{"field":"budget_min","problem":"is needed with a currency"}'; end if;
    if bad <> '[]' then return private.api_no(422, 'invalid', 'Some fields are not right.', jsonb_build_object('fields', bad)); end if;
    money := body ->> 'currency';
    if kind = 'lead' and money is not null then
      lowest := (coalesce(body ->> 'budget_min', body ->> 'budget_max')::numeric * power(10::numeric, private.decimals(money)))::bigint;
      highest := (coalesce(body ->> 'budget_max', body ->> 'budget_min')::numeric * power(10::numeric, private.decimals(money)))::bigint;
      if highest < lowest then return private.api_no(422, 'invalid', 'Some fields are not right.', '{"fields":[{"field":"budget_max","problem":"is less than budget_min"}]}'); end if;
    end if;
  end if;

  if method = 'POST' then
    if coalesce(char_length(idempotency), 0) not between 1 and 100 then return private.api_no(400, 'bad_request', 'Send a header Idempotency-Key of 1 to 100 characters.'); end if;
    select c.record_id into record from private.api_creates c where c.key_id = k.id and c.route = array_to_string(path, '/') and c.idempotency = api_call.idempotency and c.at > moment - interval '1 day';
    if record is null then
      made := true; record := gen_random_uuid();
      perform set_config('tapish.key', k.name, true);
      if kind = 'lead' then
        select w.time_zone into zone from public.workspaces w where w.id = room;
        if (select count(*) from private.api_creates c where c.key_id = k.id and c.route = 'leads' and c.at >= date_trunc('day', moment at time zone zone) at time zone zone) >= private.mail_limit('api_leads_day') then
          return private.api_no(429, 'rate_limited', 'This key made 2,000 leads today.', jsonb_build_object('retry_after_seconds', extract(epoch from (date_trunc('day', moment at time zone zone) + interval '1 day') at time zone zone - moment)::integer));
        end if;
        record := private.arrive(room, 'api', jsonb_strip_nulls(jsonb_build_object('title', coalesce(nullif(btrim(body ->> 'title'), ''), split_part(btrim(body ->> 'description'), E'\n', 1)), 'description', body -> 'description', 'link', body -> 'link',
          'budget_kind', body -> 'budget_kind', 'value_minor', lowest, 'budget_max_minor', case when highest > lowest then highest end, 'value_currency', case when lowest is not null then money end, 'deadline', body -> 'deadline', 'skills', body -> 'skills_asked', 'tags', body -> 'tags',
          'client_name', body -> 'client_name', 'client_company', body -> 'client_company', 'client_email', body -> 'client_email', 'client_phone', body -> 'client_phone', 'client_country', body -> 'client_country',
          'relationship', case body ->> 'contact_kind' when 'past_client' then 'pastClient' when 'contacted_me' then 'contactedMe' when 'invited' then 'invitedMe' when 'public_post' then 'publicPost' else body ->> 'contact_kind' end)),
          jsonb_build_object('arrived', true, 'via', k.name));
        perform private.tell(room, 'lead', 'new:' || (select l.title from public.leads l where l.id = record), record, null);
      elsif kind = 'note' then insert into public.notes (id, workspace_id, lead_id, body) values (record, room, parent, body ->> 'text');
      elsif kind = 'task' then
        if body ->> 'due_time' is not null and body ->> 'due_date' is null then return private.api_no(422, 'invalid', 'Some fields are not right.', '{"fields":[{"field":"due_date","problem":"is needed with a time"}]}'); end if;
        insert into public.tasks (id, workspace_id, title, lead_id, due_on, due_at, time_zone) select record, room, btrim(body ->> 'title'), parent, (body ->> 'due_date')::date, (body ->> 'due_time')::time, case when body ->> 'due_time' is not null then w.time_zone end from public.workspaces w where w.id = room;
      elsif kind = 'client' then
        insert into public.clients (id, workspace_id, name, kind, company, country, time_zone, currency, address, tax_id, tags, origin)
        values (record, room, btrim(body ->> 'name'), coalesce(body ->> 'type', 'company'), coalesce(body ->> 'company_name', ''), body ->> 'country', body ->> 'time_zone', money, coalesce(body ->> 'billing_address', ''), body ->> 'tax_id', array(select btrim(x) from jsonb_array_elements_text(coalesce(nullif(body -> 'tags', 'null'), '[]')) x), 'api');
      else
        if not exists (select 1 from public.clients c where c.id = (body ->> 'client_id')::uuid and c.workspace_id = room and c.deleted_at is null) then return private.api_no(422, 'invalid', 'Some fields are not right.', '{"fields":[{"field":"client_id","problem":"is not a client here"}]}'); end if;
        select to_jsonb(p) into r from public.contacts p where p.client_id = (body ->> 'client_id')::uuid and p.email = lower(btrim(body ->> 'email')) and p.deleted_at is null limit 1;
        if r is not null then return private.api_no(409, 'duplicate', 'This client has a person with this address.', jsonb_build_object('existing_id', r -> 'id')); end if;
        insert into public.contacts (id, workspace_id, client_id, name, role, email, phone, origin)
        values (record, room, (body ->> 'client_id')::uuid, coalesce(nullif(btrim(body ->> 'name'), ''), split_part(body ->> 'email', '@', 1)), coalesce(body ->> 'role', ''), lower(btrim(body ->> 'email')), body ->> 'phone', 'api');
      end if;
      insert into private.api_creates (key_id, route, idempotency, record_id) values (k.id, array_to_string(path, '/'), idempotency, record) on conflict on constraint api_creates_pkey do update set record_id = excluded.record_id, at = now();
    end if;
  elsif method = 'PATCH' then
    execute format('select to_jsonb(t) from public.%I t where t.id = $1 and t.workspace_id = $2 and t.deleted_at is null for update', tbl) into r using record, room;
    if r is null or kind in ('note', 'task') and r ->> 'lead_id' is null then return private.api_no(404, 'not_found', 'There is no such record.'); end if;
    if kind = 'lead' and body ? 'stage' and r ->> 'stage' in ('won', 'lost', 'dismissed') then return private.api_no(422, 'invalid', 'Some fields are not right.', '{"fields":[{"field":"stage","problem":"cannot be changed after the lead is closed"}]}'); end if;
    perform set_config('tapish.key', k.name, true);
    if kind = 'lead' then
      update public.leads l set title = coalesce(nullif(btrim(body ->> 'title'), ''), l.title), description = case when body ? 'description' then coalesce(body ->> 'description', '') else l.description end, link = case when body ? 'link' then body ->> 'link' else l.link end,
        budget_kind = case when body ? 'budget_kind' then body ->> 'budget_kind' else l.budget_kind end,
        value_minor = case when body ? 'budget_min' or body ? 'budget_max' then lowest else l.value_minor end, budget_max_minor = case when body ? 'budget_min' or body ? 'budget_max' then case when highest > lowest then highest end else l.budget_max_minor end,
        value_currency = case when lowest is not null then money else l.value_currency end, deadline = case when body ? 'deadline' then (body ->> 'deadline')::date else l.deadline end,
        skills = case when body ? 'skills_asked' then array(select btrim(x) from jsonb_array_elements_text(coalesce(nullif(body -> 'skills_asked', 'null'), '[]')) x) else l.skills end, tags = case when body ? 'tags' then array(select btrim(x) from jsonb_array_elements_text(coalesce(nullif(body -> 'tags', 'null'), '[]')) x) else l.tags end,
        client_name = case when body ? 'client_name' then nullif(btrim(body ->> 'client_name'), '') else l.client_name end, client_company = case when body ? 'client_company' then nullif(btrim(body ->> 'client_company'), '') else l.client_company end,
        client_email = case when body ? 'client_email' then lower(btrim(body ->> 'client_email')) else l.client_email end, address_state = case when body ? 'client_email' and lower(btrim(body ->> 'client_email')) is distinct from l.client_email then 'typed' else l.address_state end,
        client_phone = case when body ? 'client_phone' then body ->> 'client_phone' else l.client_phone end, client_country = case when body ? 'client_country' then body ->> 'client_country' else l.client_country end,
        relationship = case when body ? 'contact_kind' then case body ->> 'contact_kind' when 'past_client' then 'pastClient' when 'contacted_me' then 'contactedMe' when 'invited' then 'invitedMe' when 'public_post' then 'publicPost' else body ->> 'contact_kind' end else l.relationship end,
        stage = coalesce(case body ->> 'stage' when 'New' then 'fresh' when 'Contacted' then 'contacted' when 'Proposal sent' then 'proposalSent' when 'Negotiating' then 'negotiating' end, l.stage) where l.id = record;
      -- Read and scored again, like a new one.
      if body - 'stage' - 'tags' <> '{}' then insert into private.unread (lead_id, workspace_id) values (record, room) on conflict do nothing; end if;
    elsif kind = 'note' then update public.notes t set body = api_call.body ->> 'text' where t.id = record;
    elsif kind = 'task' then
      if coalesce(case when body ? 'due_time' then body ->> 'due_time' else r ->> 'due_at' end, '') <> '' and coalesce(case when body ? 'due_date' then body ->> 'due_date' else r ->> 'due_on' end, '') = '' then return private.api_no(422, 'invalid', 'Some fields are not right.', '{"fields":[{"field":"due_date","problem":"is needed with a time"}]}'); end if;
      update public.tasks t set title = coalesce(nullif(btrim(body ->> 'title'), ''), t.title), due_on = case when body ? 'due_date' then (body ->> 'due_date')::date else t.due_on end, due_at = case when body ? 'due_time' then (body ->> 'due_time')::time else t.due_at end,
        time_zone = case when body ->> 'due_time' is not null then coalesce(t.time_zone, (select w.time_zone from public.workspaces w where w.id = room)) else t.time_zone end,
        done_at = case when body ->> 'done' = 'true' then coalesce(t.done_at, moment) when body ->> 'done' = 'false' then null else t.done_at end where t.id = record;
    elsif kind = 'client' then
      update public.clients c set name = coalesce(nullif(btrim(body ->> 'name'), ''), c.name), kind = coalesce(body ->> 'type', c.kind), company = case when body ? 'company_name' then coalesce(body ->> 'company_name', '') else c.company end, country = case when body ? 'country' then body ->> 'country' else c.country end,
        time_zone = case when body ? 'time_zone' then body ->> 'time_zone' else c.time_zone end, currency = case when body ? 'currency' then body ->> 'currency' else c.currency end, address = case when body ? 'billing_address' then coalesce(body ->> 'billing_address', '') else c.address end,
        tax_id = case when body ? 'tax_id' then body ->> 'tax_id' else c.tax_id end, tags = case when body ? 'tags' then array(select btrim(x) from jsonb_array_elements_text(coalesce(nullif(body -> 'tags', 'null'), '[]')) x) else c.tags end where c.id = record;
    else
      if body ->> 'email' is not null and exists (select 1 from public.contacts p where p.client_id = (r ->> 'client_id')::uuid and p.email = lower(btrim(body ->> 'email')) and p.id <> record and p.deleted_at is null) then return private.api_no(409, 'duplicate', 'This client has a person with this address.'); end if;
      -- An address that a program wrote is not one that a person confirmed.
      update public.contacts p set name = coalesce(nullif(btrim(body ->> 'name'), ''), p.name), role = case when body ? 'role' then coalesce(body ->> 'role', '') else p.role end, email = case when body ? 'email' then lower(btrim(body ->> 'email')) else p.email end,
        phone = case when body ? 'phone' then body ->> 'phone' else p.phone end, origin = case when body ? 'email' and lower(btrim(body ->> 'email')) is distinct from p.email then 'api' else p.origin end where p.id = record;
    end if;
  end if;
  perform set_config('tapish.key', '', true);
  execute format('select to_jsonb(t) from public.%I t where t.id = $1 and t.workspace_id = $2 and t.deleted_at is null %s', tbl, case when tbl = 'papers' then format('and t.kind = %L', kind) else '' end) into r using record, room;
  if r is null then return private.api_no(404, 'not_found', 'There is no such record.'); end if;
  return jsonb_build_object('code', case when made then 201 else 200 end, 'body', private.api_view(kind, r), 'lead', made and kind = 'lead');
end $$;

-- Events -----------------------------------------------------------------------------------

create function private.event_names() returns text[] language sql immutable set search_path = ''
as $$ select array['lead.created', 'lead.scored', 'lead.stage_changed', 'proposal.sent', 'proposal.viewed', 'proposal.accepted', 'proposal.declined', 'contract.signed', 'invoice.sent', 'invoice.viewed', 'invoice.paid', 'invoice.overdue', 'payment.recorded', 'booking.created', 'client.created', 'automation.ran'] $$;

-- [only]: to this endpoint, whatever it asked for.
create function private.emit(workspace uuid, event text, data jsonb, by_itself boolean default false, only_ uuid default null) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  e record;
  made uuid;
begin
  for e in select x.id from public.endpoints x where x.workspace_id = workspace and x.state = 'on' and case when only_ is null then event = any (x.events) else x.id = only_ end loop
    if coalesce(public.current_plan(workspace), 'free') = 'free' or private.is_suspended(workspace) then return; end if;
    made := gen_random_uuid();
    insert into private.deliveries (id, endpoint_id, event, body) values (made, e.id, event, jsonb_build_object('id', made, 'event', event, 'created_at', private.time_text(now()::text), 'workspace_id', workspace, 'automatic', by_itself, 'data', data));
  end loop;
end $$;

create function private.event_view(kind text, r jsonb) returns jsonb language sql stable security definer set search_path = ''
as $$
  select jsonb_object_agg(x.key, case when kind = 'lead' and x.key = 'title' and r ->> 'marketplace' is not null then to_jsonb('Lead from ' || (r ->> 'marketplace')) else x.value end)
  from jsonb_each(private.api_view(kind, r)) x where x.key = 'id' or x.key = any (case kind
    when 'lead' then array['title', 'score', 'band', 'stage', 'source', 'currency', 'budget_min', 'budget_max'] when 'payment' then array['invoice_id', 'amount', 'currency', 'paid_on']
    when 'booking' then array['starts_at', 'lead_id'] when 'client' then array['name', 'origin'] else array['number', 'client_name', 'state', 'total', 'currency'] end)
$$;

create function private.notice_events() returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  now_ jsonb := to_jsonb(new);
  was jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}' end;
  kind text := case tg_table_name when 'leads' then 'lead' when 'payments' then 'payment' when 'bookings' then 'booking' when 'clients' then 'client' else now_ ->> 'kind' end;
  what text[] := '{}';
  w text;
  alone boolean := auth.uid() is null and private.by_key() is null;
begin
  if now_ ->> 'deleted_at' is not null or not exists (select 1 from public.endpoints e where e.workspace_id = new.workspace_id and e.state = 'on') then return null; end if;
  if kind = 'lead' then
    if tg_op = 'INSERT' and now_ ->> 'source' <> 'import' then what := array['lead.created'];
    elsif tg_op = 'UPDATE' then
      if now_ -> 'score' is distinct from was -> 'score' and now_ ->> 'score' is not null and now_ ->> 'source' <> 'import' then what := what || 'lead.scored'::text; end if;
      if now_ -> 'stage' is distinct from was -> 'stage' then what := what || 'lead.stage_changed'::text; end if;
    end if;
  elsif kind = 'payment' then if tg_op = 'INSERT' and now_ ->> 'kind' = 'payment' then what := array['payment.recorded']; end if;
  elsif kind = 'client' then if tg_op = 'INSERT' then what := array['client.created']; end if;
  elsif kind = 'booking' then if now_ ->> 'state' = 'confirmed' and was ->> 'state' is distinct from 'confirmed' then what := array['booking.created']; end if; alone := false;
  elsif tg_op = 'UPDATE' then
    if now_ ->> 'first_sent_at' is not null and was ->> 'first_sent_at' is null and kind <> 'contract' then what := what || (kind || '.sent'); end if;
    if now_ ->> 'viewed_at' is not null and was ->> 'viewed_at' is null and kind <> 'contract' then what := what || (kind || '.viewed'); alone := false; end if;
    if now_ -> 'status' is distinct from was -> 'status' then
      if now_ ->> 'status' in ('accepted', 'declined', 'paid', 'overdue') then what := what || (kind || '.' || (now_ ->> 'status')); alone := alone and now_ ->> 'status' = 'overdue'; end if;
      if now_ ->> 'status' in ('signed', 'complete') and was ->> 'status' not in ('signed', 'complete') then what := what || 'contract.signed'::text; alone := false; end if;
    end if;
  end if;
  foreach w in array what loop perform private.emit(new.workspace_id, w, private.event_view(kind, now_), alone); end loop;
  return null;
end $$;
create trigger events after insert or update on public.leads for each row execute function private.notice_events();
create trigger events after insert or update on public.papers for each row execute function private.notice_events();
create trigger events after insert on public.payments for each row execute function private.notice_events();
create trigger events after insert or update on public.bookings for each row execute function private.notice_events();
create trigger events after insert on public.clients for each row execute function private.notice_events();

-- The step "Tell another program" of an automation: once for each record and endpoint in a day.
select pg_temp.patch('private.good_automation(jsonb, jsonb, jsonb)'::regprocedure, $q$when 'dismiss' then true$q$, $q$when 'webhook' then (s ->> 'endpoint')::uuid is not null
      when 'dismiss' then true$q$);
select pg_temp.patch('private.run_automations(timestamptz)'::regprocedure, $q$        when 'dismiss' then
$q$, $q$        when 'webhook' then
          perform private.emit(r.workspace_id, 'automation.ran', jsonb_build_object('automation', a.name, 'run_id', r.id, 'lead', case when l.id is not null then private.event_view('lead', to_jsonb(l)) end, 'client', case when c.id is not null then private.event_view('client', to_jsonb(c)) end), true, e.id)
          from public.endpoints e where e.id = (step ->> 'endpoint')::uuid and e.workspace_id = r.workspace_id and not exists (select 1 from private.deliveries d where d.endpoint_id = e.id and d.event = 'automation.ran' and d.created_at > moment - interval '1 day'
            and d.body -> 'data' ->> 'automation' = a.name and d.body #>> '{data,lead,id}' is not distinct from l.id::text and d.body #>> '{data,client,id}' is not distinct from c.id::text);
        when 'dismiss' then
$q$);

-- What an address must be before anything is looked up. The function looks up and checks it again
-- each time it sends.
create function private.good_address(address text) returns text language sql immutable set search_path = ''
as $$ select case when address !~* '^https://' then 'https' when address ~* '^https://[^/?#]*@' or address ~ '[\s"<>\\]' then 'address' when address ~* '^https://(\[[^]]*\]|[^/?#:]*):(?!443([/?#]|$))' then 'port'
  when address !~* '^https://(\[[0-9a-f:.]+\]|[^/?#:.]+(\.[^/?#:.]+)+)(:443)?([/?#]|$)' then 'address' end $$;

-- new, save, on, off, keep, secret, test, delete.
create function public.change_endpoint(workspace uuid, action text, endpoint uuid default null, data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  e public.endpoints;
  s private.endpoint_secrets;
  wanted text := btrim(data ->> 'address');
  wants text[];
  no text;
  made uuid := gen_random_uuid();
begin
  perform private.need_manager(workspace);
  if action not in ('delete', 'off') and coalesce(public.current_plan(workspace), 'free') = 'free' then return '{"refused":"plan"}'; end if;
  if action <> 'new' then
    select * into e from public.endpoints x where x.id = endpoint and x.workspace_id = workspace for update;
    if e.id is null then return '{"refused":"gone"}'; end if;
  end if;
  if action in ('new', 'save') then
    no := private.good_address(coalesce(wanted, ''));
    if no is not null then return jsonb_build_object('refused', no); end if;
    wants := array(select jsonb_array_elements_text(data -> 'events'));
    if cardinality(wants) = 0 or not wants <@ private.event_names() then return '{"refused":"events"}'; end if;
    if exists (select 1 from public.endpoints x where x.workspace_id = workspace and x.address = wanted and x.id is distinct from endpoint) then return '{"refused":"same"}'; end if;
    -- Where the data goes, and which.
    if action = 'new' or e.address <> wanted or not (e.events @> wants and wants @> e.events) then perform private.need_code(); end if;
  end if;
  case action
  when 'new' then
    perform pg_advisory_xact_lock(hashtextextended('endpoints:' || workspace, 0));
    if (select count(*) from public.endpoints x where x.workspace_id = workspace) >= private.mail_limit('endpoints') then return '{"refused":"most"}'; end if;
    insert into public.endpoints (workspace_id, address, about, events, made_by, created_by) values (workspace, wanted, left(coalesce(data ->> 'about', ''), 80), wants, private.name_of(auth.uid()), auth.uid()) returning * into e;
    insert into private.endpoint_secrets (endpoint_id, serial) values (e.id, made);
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'created', 'endpoints', e.id, e.address, '{}');
    return jsonb_build_object('ok', true, 'endpoint', e.id, 'secret', private.hook_secret(made));
  when 'save' then
    update public.endpoints x set address = wanted, about = left(coalesce(data ->> 'about', ''), 80), events = wants where x.id = e.id;
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'changed', 'endpoints', e.id, wanted, '{}');
  when 'on' then
    if e.state = 'check' then return '{"refused":"check"}'; end if;
    update public.endpoints x set state = 'on', good_at = now() where x.id = e.id;
  when 'off' then
    update public.endpoints x set state = 'off' where x.id = e.id;
    update private.deliveries d set state = 'failed', next_at = null, problem = 'off' where d.endpoint_id = e.id and d.state = 'waiting';
  when 'keep' then
    perform private.need_code();
    update public.endpoints x set state = 'on', good_at = now(), made_by = private.name_of(auth.uid()), created_by = auth.uid() where x.id = e.id;
    update private.endpoint_secrets x set serial = made, old_serial = null, old_until = null where x.endpoint_id = e.id;
    return jsonb_build_object('ok', true, 'endpoint', e.id, 'secret', private.hook_secret(made));
  when 'secret' then
    perform private.need_code();
    update private.endpoint_secrets x set old_serial = x.serial, old_until = now() + interval '1 day', serial = made where x.endpoint_id = e.id;
    return jsonb_build_object('ok', true, 'endpoint', e.id, 'secret', private.hook_secret(made));
  when 'test' then
    if e.state <> 'on' then return '{"refused":"off"}'; end if;
    if (select count(*) from private.deliveries d where d.endpoint_id = e.id and d.event = 'test.ping' and d.created_at > now() - interval '1 minute') >= 5 then return '{"refused":"busy"}'; end if;
    perform private.emit(workspace, 'test.ping', '{"message":"A test from Tapish."}', false, e.id);
    perform private.wake_hooks();
  when 'delete' then
    delete from public.endpoints x where x.id = e.id;
    perform private.note_audit(workspace, 'member', private.name_of(auth.uid()), 'deleted', 'endpoints', e.id, e.address, '{}');
  else return '{"refused":"action"}';
  end case;
  return '{"ok":true}';
end $$;

create function public.delivery_log(endpoint uuid) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
begin
  if not exists (select 1 from public.endpoints e where e.id = endpoint and private.can_manage(e.workspace_id)) then raise exception 'no_permission' using errcode = 'insufficient_privilege'; end if;
  return coalesce((select jsonb_agg(to_jsonb(d) - 'endpoint_id' - 'claimed_at' order by d.created_at desc) from (select * from private.deliveries x where x.endpoint_id = endpoint order by x.created_at desc limit 100) d), '[]');
end $$;

create function public.send_again(delivery uuid) returns boolean language plpgsql security definer set search_path = ''
as $$
begin
  update private.deliveries d set state = 'waiting', next_at = now(), claimed_at = null, tries = greatest(d.tries, 7) from public.endpoints e
  where d.id = delivery and e.id = d.endpoint_id and private.can_manage(e.workspace_id) and e.state = 'on' and d.state <> 'waiting';
  if not found then return false; end if;
  perform private.wake_hooks();
  return true;
end $$;

create function public.my_api(workspace uuid) returns jsonb language plpgsql stable security definer set search_path = ''
as $$
begin
  perform private.need_manager(workspace);
  return jsonb_build_object('plan', coalesce(public.current_plan(workspace), 'free'),
    'keys', coalesce((select jsonb_agg(to_jsonb(k) - 'workspace_id' - 'created_by' order by k.revoked_at is not null, k.created_at desc) from public.api_keys k where k.workspace_id = workspace), '[]'),
    'endpoints', coalesce((select jsonb_agg(to_jsonb(e) - 'workspace_id' - 'created_by' order by e.created_at) from public.endpoints e where e.workspace_id = workspace), '[]'));
end $$;

-- Sending ------------------------------------------------------------------------------------

create function public.hook_work(moment timestamptz default now()) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare answer jsonb;
begin
  with due as (
    select d.id from private.deliveries d join public.endpoints e on e.id = d.endpoint_id where d.state = 'waiting' and d.next_at <= moment and (d.claimed_at is null or d.claimed_at < moment - interval '1 minute') and e.state = 'on'
    order by d.next_at limit 20 for update of d skip locked
  ), mine as (update private.deliveries d set claimed_at = moment from due where d.id = due.id returning d.*)
  select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'address', e.address, 'body', m.body, 'secrets', jsonb_build_array(private.hook_secret(s.serial)) || case when s.old_until > moment then jsonb_build_array(private.hook_secret(s.old_serial)) else '[]' end)), '[]') into answer
  from mine m join public.endpoints e on e.id = m.endpoint_id join private.endpoint_secrets s on s.endpoint_id = e.id;
  return answer;
end $$;

create function public.hook_sent(delivery uuid, code integer, ms integer, reply text default null, problem text default null, moment timestamptz default now()) returns void language plpgsql security definer set search_path = ''
as $$
declare
  d private.deliveries;
  e public.endpoints;
  ok boolean := coalesce(code between 200 and 299, false);
  waits constant interval[] := array['1 minute', '5 minutes', '30 minutes', '2 hours', '6 hours', '12 hours', '24 hours']::interval[];
begin
  select * into d from private.deliveries x where x.id = delivery for update;
  if d.id is null or d.state <> 'waiting' then return; end if;
  d.tries := d.tries + 1;
  d.state := case when ok then 'delivered' when d.tries >= 8 or d.event = 'test.ping' then 'failed' else 'waiting' end;
  d.next_at := case when d.state = 'waiting' then moment + waits[d.tries] end;
  update private.deliveries x set tries = d.tries, state = d.state, next_at = d.next_at, claimed_at = null, code = hook_sent.code, ms = hook_sent.ms, reply = left(hook_sent.reply, 2000), problem = left(hook_sent.problem, 40),
    tried = x.tried || jsonb_build_object('at', moment, 'code', hook_sent.code, 'problem', hook_sent.problem) where x.id = d.id;
  update public.endpoints x set last_at = moment, last_result = case when ok then 'delivered' else 'failed' end, good_at = case when ok and d.event <> 'test.ping' then moment else x.good_at end where x.id = d.endpoint_id returning * into e;
  if not ok and d.event <> 'test.ping' and e.state = 'on' and coalesce(e.good_at, e.created_at) < moment - interval '3 days'
    and (select count(*) from private.deliveries x where x.endpoint_id = e.id and x.event <> 'test.ping' and x.tries > 0 and x.state <> 'delivered' and x.created_at > moment - interval '4 days') >= 20 then
    update public.endpoints x set state = 'failing' where x.id = e.id;
    update private.deliveries x set state = 'failed', next_at = null where x.endpoint_id = e.id and x.state = 'waiting';
    perform private.tell_managers(e.workspace_id, 'team', 'hookStopped:' || e.address);
  end if;
end $$;

create function private.wake_hooks() returns void language plpgsql security definer set search_path = ''
as $$
declare url text := (select value from private.server_settings where key = 'api_worker_url');
begin
  if url is null or not exists (select 1 from private.deliveries d where d.state = 'waiting' and d.next_at <= now() and (d.claimed_at is null or d.claimed_at < now() - interval '1 minute')) then return; end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3)'
  using url, jsonb_build_object('content-type', 'application/json', 'x-worker-secret', (select value from private.server_settings where key = 'mail_worker_secret')), '{}'::jsonb;
end $$;

create function private.tidy_api() returns void language sql security definer set search_path = ''
as $$
  delete from private.deliveries where created_at < now() - interval '30 days';
  delete from private.api_creates where at < now() - interval '2 days';
  delete from public.api_keys where coalesce(revoked_at, expires_at) < now() - interval '90 days';
$$;

-- Rule 7a: what an admin set up stops when that person is one no more.
create function private.admin_ends() returns trigger language plpgsql security definer set search_path = ''
as $$
declare n integer; m integer;
begin
  if old.role in ('owner', 'admin') and old.state = 'active' and not (new.role in ('owner', 'admin') and new.state = 'active') then
    update public.api_keys k set revoked_at = now(), revoked_for = 'left' where k.workspace_id = new.workspace_id and k.created_by = new.account_id and k.revoked_at is null;
    get diagnostics n = row_count;
    update public.endpoints e set state = 'check' where e.workspace_id = new.workspace_id and e.created_by = new.account_id and e.state <> 'check';
    get diagnostics m = row_count;
    if n + m > 0 then perform private.tell_managers(new.workspace_id, 'team', 'setupLeft:' || private.name_of(new.account_id)); end if;
  end if;
  return null;
end $$;
create trigger admin_ends after update on public.memberships for each row execute function private.admin_ends();

do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('hooks', '10 seconds', 'select private.wake_hooks()');
    perform cron.schedule('api-tidy', '47 * * * *', 'select private.tidy_api()');
  end if;
end $$;

revoke execute on all functions in schema private from public, anon;
revoke execute on function private.emit(uuid, text, jsonb, boolean, uuid), private.wake_hooks(), private.tidy_api(), private.api_view(text, jsonb), private.event_view(text, jsonb) from authenticated;
revoke execute on function public.api_call(text, text, text[], jsonb, jsonb, text), public.hook_work(timestamptz), public.hook_sent(uuid, integer, integer, text, text, timestamptz) from public, anon, authenticated;
grant execute on function public.api_call(text, text, text[], jsonb, jsonb, text), public.hook_work(timestamptz), public.hook_sent(uuid, integer, integer, text, text, timestamptz) to service_role;
revoke execute on function public.change_key(uuid, text, uuid, jsonb), public.change_endpoint(uuid, text, uuid, jsonb), public.delivery_log(uuid), public.send_again(uuid), public.my_api(uuid) from public, anon;
grant execute on function public.change_key(uuid, text, uuid, jsonb), public.change_endpoint(uuid, text, uuid, jsonb), public.delivery_log(uuid), public.send_again(uuid), public.my_api(uuid) to authenticated, service_role;
