-- Student accounts are provisioned only by a trusted tutor invitation flow.
-- A signed-in student can read their own profile. Only an authorized tutor can
-- read or change student profiles and target bands in the same workspace.
begin;

create function app_private.is_workspace_tutor(_workspace_id uuid)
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
      and membership.role = 'tutor'
  );
$$;

revoke all on function app_private.is_workspace_tutor(uuid) from public, anon, authenticated;
grant usage on schema app_private to authenticated;
grant execute on function app_private.is_workspace_tutor(uuid) to authenticated;

create table public.student_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  workspace_id uuid not null references app_private.workspaces(id) on delete cascade,
  email text not null,
  full_name text not null check (length(btrim(full_name)) between 1 and 120),
  starting_overall numeric(2,1) check (
    starting_overall between 0 and 9 and starting_overall * 2 = trunc(starting_overall * 2)
  ),
  target_overall numeric(2,1) not null check (
    target_overall between 0 and 9 and target_overall * 2 = trunc(target_overall * 2)
  ),
  target_reading numeric(2,1) check (
    target_reading between 0 and 9 and target_reading * 2 = trunc(target_reading * 2)
  ),
  target_listening numeric(2,1) check (
    target_listening between 0 and 9 and target_listening * 2 = trunc(target_listening * 2)
  ),
  target_writing numeric(2,1) check (
    target_writing between 0 and 9 and target_writing * 2 = trunc(target_writing * 2)
  ),
  target_speaking numeric(2,1) check (
    target_speaking between 0 and 9 and target_speaking * 2 = trunc(target_speaking * 2)
  ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint student_profiles_workspace_email_unique unique (workspace_id, email),
  constraint student_profiles_email_lowercase check (email = lower(btrim(email)))
);

create index student_profiles_workspace_id_idx on public.student_profiles(workspace_id);
alter table public.student_profiles enable row level security;
revoke all on public.student_profiles from public, anon, authenticated;
grant select on public.student_profiles to authenticated;
grant update (
  full_name,
  starting_overall,
  target_overall,
  target_reading,
  target_listening,
  target_writing,
  target_speaking
) on public.student_profiles to authenticated;

create policy "Students read their own profile"
on public.student_profiles for select to authenticated
using (user_id = (select auth.uid()));

create policy "Tutors read workspace student profiles"
on public.student_profiles for select to authenticated
using ((select app_private.is_workspace_tutor(workspace_id)));

create policy "Tutors update workspace student targets"
on public.student_profiles for update to authenticated
using ((select app_private.is_workspace_tutor(workspace_id)))
with check ((select app_private.is_workspace_tutor(workspace_id)));

commit;
