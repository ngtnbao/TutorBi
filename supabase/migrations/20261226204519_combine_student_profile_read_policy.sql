begin;

drop policy "Students read their own profile" on public.student_profiles;
drop policy "Tutors read workspace student profiles" on public.student_profiles;

create policy "Students and tutors read permitted profiles"
on public.student_profiles for select to authenticated
using (
  user_id = (select auth.uid())
  or (select app_private.is_workspace_tutor(workspace_id))
);

commit;
