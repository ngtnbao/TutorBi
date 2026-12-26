begin;

create function app_private.is_workspace_member(_workspace_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.workspace_memberships as membership
    where membership.workspace_id = _workspace_id
      and membership.user_id = (select auth.uid())
  );
$$;
revoke all on function app_private.is_workspace_member(uuid) from public, anon, authenticated;
grant execute on function app_private.is_workspace_member(uuid) to authenticated;

drop policy "Students and tutors read permitted profiles" on public.student_profiles;
create policy "Active members read permitted profiles"
on public.student_profiles for select to authenticated
using (
  (user_id = (select auth.uid()) and (select app_private.is_workspace_member(workspace_id)))
  or (select app_private.is_workspace_tutor(workspace_id))
);

commit;
