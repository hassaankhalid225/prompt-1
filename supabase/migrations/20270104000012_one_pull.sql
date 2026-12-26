-- One request brings what changed in every table. Asking for each table by itself took a device
-- twenty-five requests for every sync.

-- "wanted" is a list of {"table", "since", "until", "after_sync", "after_id"}; the answer is a list
-- of pages in the same order, each as public.pull_changes gives it.
create function public.pull_all(workspace uuid, wanted jsonb) returns jsonb
language plpgsql stable set search_path = ''
as $$
declare
  horizon bigint := public.sync_horizon();
begin
  if jsonb_typeof(wanted) is distinct from 'array' or jsonb_array_length(wanted) > 50 then
    raise exception 'bad_request' using errcode = 'check_violation';
  end if;
  return (
    select coalesce(jsonb_agg(public.pull_changes(workspace, w ->> 'table', (w ->> 'since')::bigint,
      coalesce((w ->> 'until')::bigint, horizon), (w ->> 'after_sync')::bigint, (w ->> 'after_id')::uuid, 300) order by n), '[]')
    from jsonb_array_elements(wanted) with ordinality x (w, n));
end $$;

revoke execute on function public.pull_all(uuid, jsonb) from public, anon;
grant execute on function public.pull_all(uuid, jsonb) to authenticated, service_role;
