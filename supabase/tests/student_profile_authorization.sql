-- Run against a disposable Supabase project after the profile migrations.
-- This verifies grants and RLS entry points without creating Auth users or PII.
begin;

do $$
declare
  view_oid oid := 'public.current_workspace_context'::regclass;
  register_oid oid := 'public.register_invited_student(uuid,uuid,text,text,numeric,numeric,numeric,numeric,numeric)'::regprocedure;
begin
  if not (select relrowsecurity from pg_class where oid = 'public.student_profiles'::regclass) then
    raise exception 'Student profiles must have RLS enabled';
  end if;
  if not has_table_privilege('authenticated', 'public.student_profiles', 'SELECT') then
    raise exception 'Students and tutors need SELECT before RLS can scope their rows';
  end if;
  if not has_column_privilege('authenticated', 'public.student_profiles', 'target_overall', 'UPDATE') then
    raise exception 'Tutor target updates are missing';
  end if;
  if has_table_privilege('authenticated', 'public.student_profiles', 'INSERT,DELETE') then
    raise exception 'Browser roles must not create or delete student profiles';
  end if;
  if has_column_privilege('authenticated', 'public.student_profiles', 'user_id', 'UPDATE')
     or has_column_privilege('authenticated', 'public.student_profiles', 'workspace_id', 'UPDATE')
     or has_column_privilege('authenticated', 'public.student_profiles', 'email', 'UPDATE') then
    raise exception 'Browser roles must not reassign a profile or change its email';
  end if;
  if has_table_privilege('anon', 'public.student_profiles', 'SELECT,INSERT,UPDATE,DELETE') then
    raise exception 'Anonymous access to student profiles must be denied';
  end if;
  if not exists (
    select 1 from pg_class where oid = view_oid and relkind = 'v'
      and 'security_invoker=true' = any(coalesce(reloptions, array[]::text[]))
  ) then
    raise exception 'Workspace context must be a security-invoker view';
  end if;
  if not has_table_privilege('authenticated', view_oid, 'SELECT')
     or has_table_privilege('anon', view_oid, 'SELECT') then
    raise exception 'Workspace context must be visible only to signed-in users';
  end if;
  if not has_function_privilege('service_role', register_oid, 'EXECUTE')
     or has_function_privilege('authenticated', register_oid, 'EXECUTE')
     or has_function_privilege('anon', register_oid, 'EXECUTE') then
    raise exception 'Only the trusted service role may register invited accounts';
  end if;
end $$;

-- No JWT means the self-only view returns no workspace, and RLS exposes no rows.
set local role authenticated;
select set_config('request.jwt.claim.sub', '', true);
do $$
begin
  if exists (select 1 from public.current_workspace_context) then
    raise exception 'A user without an identity received a workspace';
  end if;
  if exists (select 1 from public.student_profiles) then
    raise exception 'A user without an identity received student profiles';
  end if;
  begin
    insert into public.student_profiles (user_id, workspace_id, email, full_name, target_overall)
    values (gen_random_uuid(), gen_random_uuid(), 'fake@example.invalid', 'Fictional', 6.5);
    raise exception 'Authenticated browser role inserted a student profile';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
rollback;
