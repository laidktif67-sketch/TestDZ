-- Keep the exposed RPC invoker-only; the guarded SECURITY DEFINER implementation
-- remains in the unexposed private schema.
create or replace function rebuild_v2.request_developer_role(p_reason text default null)
returns uuid
language sql
security invoker
set search_path = ''
as $function$
  select rebuild_v2_private.request_developer_role(p_reason);
$function$;

grant usage on schema rebuild_v2_private to authenticated;
grant execute on function rebuild_v2_private.request_developer_role(text) to authenticated;
revoke all on function rebuild_v2.request_developer_role(text) from public, anon;
grant execute on function rebuild_v2.request_developer_role(text) to authenticated;
