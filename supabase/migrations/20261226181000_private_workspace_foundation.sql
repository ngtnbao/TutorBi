-- Initial internal-only workspace registry. No browser roles receive access.
-- Application-facing policies and bootstrap operations require a later migration.
begin;

create schema app_private;
revoke all on schema app_private from public, anon, authenticated;

create table app_private.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) between 1 and 120),
  created_at timestamptz not null default now()
);

create table app_private.workspace_memberships (
  workspace_id uuid not null references app_private.workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('tutor', 'student')),
  created_at timestamptz not null default now(),
  primary key (workspace_id, user_id)
);

alter table app_private.workspaces enable row level security;
alter table app_private.workspace_memberships enable row level security;
revoke all on all tables in schema app_private from public, anon, authenticated;

commit;
