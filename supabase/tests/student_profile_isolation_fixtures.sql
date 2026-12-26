-- Disposable role-isolation fixture. All Auth identities and profiles are
-- synthetic and the final ROLLBACK removes every row created by this script.
begin;

insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values
  ('f0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'student-a@example.invalid', '', now(), '{}', '{}', now(), now()),
  ('f0000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated', 'student-b@example.invalid', '', now(), '{}', '{}', now(), now()),
  ('f0000000-0000-4000-8000-000000000003', 'authenticated', 'authenticated', 'tutor-a@example.invalid', '', now(), '{}', '{}', now(), now()),
  ('f0000000-0000-4000-8000-000000000004', 'authenticated', 'authenticated', 'student-c@example.invalid', '', now(), '{}', '{}', now(), now()),
  ('f0000000-0000-4000-8000-000000000005', 'authenticated', 'authenticated', 'tutor-b@example.invalid', '', now(), '{}', '{}', now(), now());

insert into app_private.workspaces (id, name) values
  ('f1000000-0000-4000-8000-000000000001', 'Fictional Workspace A'),
  ('f1000000-0000-4000-8000-000000000002', 'Fictional Workspace B');
insert into app_private.workspace_memberships (workspace_id, user_id, role) values
  ('f1000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000001', 'student'),
  ('f1000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000002', 'student'),
  ('f1000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000003', 'tutor'),
  ('f1000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000004', 'student'),
  ('f1000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000005', 'tutor');
insert into public.student_profiles (user_id, workspace_id, email, full_name, target_overall) values
  ('f0000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 'student-a@example.invalid', 'Fictional Student A', 6.5),
  ('f0000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 'student-b@example.invalid', 'Fictional Student B', 7.0),
  ('f0000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000000002', 'student-c@example.invalid', 'Fictional Student C', 6.0);

set local role authenticated;
select set_config('request.jwt.claim.sub', 'f0000000-0000-4000-8000-000000000001', true);
do $$
declare visible_count integer; changed_count integer;
begin
  select count(*) into visible_count from public.student_profiles;
  if visible_count <> 1 or not exists (select 1 from public.student_profiles where full_name = 'Fictional Student A') then
    raise exception 'Student A must see only their own profile';
  end if;
  select count(*) into visible_count from public.current_workspace_context where role = 'student';
  if visible_count <> 1 then raise exception 'Student A must see only their own role'; end if;
  update public.student_profiles set target_overall = 9.0 where user_id = 'f0000000-0000-4000-8000-000000000001';
  get diagnostics changed_count = row_count;
  if changed_count <> 0 then raise exception 'Student A changed their own target'; end if;
  update public.student_profiles set target_overall = 9.0 where user_id = 'f0000000-0000-4000-8000-000000000002';
  get diagnostics changed_count = row_count;
  if changed_count <> 0 then raise exception 'Student A changed Student B target'; end if;
end $$;

select set_config('request.jwt.claim.sub', 'f0000000-0000-4000-8000-000000000003', true);
do $$
declare visible_count integer; changed_count integer;
begin
  select count(*) into visible_count from public.student_profiles;
  if visible_count <> 2 then raise exception 'Tutor A must see both students in Workspace A only'; end if;
  if exists (select 1 from public.student_profiles where full_name = 'Fictional Student C') then
    raise exception 'Tutor A saw a student in another workspace';
  end if;
  update public.student_profiles set target_overall = 7.5 where user_id = 'f0000000-0000-4000-8000-000000000001';
  get diagnostics changed_count = row_count;
  if changed_count <> 1 then raise exception 'Tutor A could not change a same-workspace target'; end if;
  update public.student_profiles set target_overall = 8.0 where user_id = 'f0000000-0000-4000-8000-000000000004';
  get diagnostics changed_count = row_count;
  if changed_count <> 0 then raise exception 'Tutor A changed a target in another workspace'; end if;
  if exists (select 1 from public.current_workspace_context where role <> 'tutor') then
    raise exception 'Tutor A received an incorrect membership role';
  end if;
end $$;

reset role;
delete from app_private.workspace_memberships
where workspace_id = 'f1000000-0000-4000-8000-000000000001'
  and user_id = 'f0000000-0000-4000-8000-000000000001';
set local role authenticated;
select set_config('request.jwt.claim.sub', 'f0000000-0000-4000-8000-000000000001', true);
do $$
begin
  if exists (select 1 from public.student_profiles) then
    raise exception 'A revoked student membership still exposed its profile';
  end if;
end $$;
reset role;
rollback;
