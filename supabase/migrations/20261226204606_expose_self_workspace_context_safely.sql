begin;

drop function public.current_workspace_context();

create policy "Users read their own workspace membership"
on app_private.workspace_memberships for select to authenticated
using (user_id = (select auth.uid()));
grant select on app_private.workspace_memberships to authenticated;

create view public.current_workspace_context
with (security_invoker = true)
as
select membership.workspace_id, membership.role
from app_private.workspace_memberships as membership
where membership.user_id = (select auth.uid());
grant select on public.current_workspace_context to authenticated;

commit;
