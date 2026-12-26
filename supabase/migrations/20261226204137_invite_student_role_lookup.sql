-- Authenticated users can learn only their own workspace membership. The
-- invitation registration RPC is reserved for the trusted Edge Function.
begin;

create function public.current_workspace_context()
returns table (workspace_id uuid, role text)
language sql
stable
security definer
set search_path = ''
as $$
  select membership.workspace_id, membership.role
  from app_private.workspace_memberships as membership
  where membership.user_id = (select auth.uid());
$$;
revoke all on function public.current_workspace_context() from public, anon;
grant execute on function public.current_workspace_context() to authenticated;

create function public.register_invited_student(
  _workspace_id uuid,
  _user_id uuid,
  _email text,
  _full_name text,
  _target_overall numeric,
  _target_reading numeric default null,
  _target_listening numeric default null,
  _target_writing numeric default null,
  _target_speaking numeric default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from app_private.workspaces as workspace
    where workspace.id = _workspace_id
  ) then
    raise exception 'Workspace does not exist';
  end if;

  insert into app_private.workspace_memberships (workspace_id, user_id, role)
  values (_workspace_id, _user_id, 'student');

  insert into public.student_profiles (
    user_id, workspace_id, email, full_name, target_overall,
    target_reading, target_listening, target_writing, target_speaking
  ) values (
    _user_id, _workspace_id, lower(btrim(_email)), btrim(_full_name), _target_overall,
    _target_reading, _target_listening, _target_writing, _target_speaking
  );
end;
$$;
revoke all on function public.register_invited_student(uuid, uuid, text, text, numeric, numeric, numeric, numeric, numeric)
  from public, anon, authenticated;
grant execute on function public.register_invited_student(uuid, uuid, text, text, numeric, numeric, numeric, numeric, numeric)
  to service_role;

create function app_private.touch_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
revoke all on function app_private.touch_updated_at() from public, anon, authenticated;
create trigger student_profiles_touch_updated_at
before update on public.student_profiles
for each row execute function app_private.touch_updated_at();

commit;
