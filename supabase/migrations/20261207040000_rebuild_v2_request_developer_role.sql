-- Route Developer account selections into the audited V2 role-request workflow.
-- New accounts remain Tester by default; Developer access is granted only after Admin approval.

create or replace function rebuild_v2.request_developer_role(p_reason text default null)
returns uuid
language sql
security definer
set search_path = ''
set row_security = off
as $function$
  select rebuild_v2_private.request_developer_role(p_reason);
$function$;

revoke all on function rebuild_v2.request_developer_role(text) from public, anon;
grant execute on function rebuild_v2.request_developer_role(text) to authenticated;
