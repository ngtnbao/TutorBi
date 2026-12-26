# One-time tutor bootstrap for development

The development database has no workspace, users, or profiles. The first tutor account is created directly by the project owner; student self-signup stays disabled.

1. In the TutorBi Development project, open **Authentication → Users → Add user** and create your own tutor account. Confirm the email as needed and use a password you do not share in chat or Git.
2. Copy that account's UUID from the Auth users list.
3. In **SQL Editor**, run the block below after replacing only `PASTE_TUTOR_AUTH_USER_UUID`. It creates one workspace and grants its tutor role to that existing Auth user. It stops if a workspace already exists or the Auth UUID is invalid.
4. Sign in to the local `web/` app with that account. The Edge Function will allow invitations only after the tutor membership is present.

```sql
begin;
do $bootstrap$
declare
  initial_tutor_id uuid := 'PASTE_TUTOR_AUTH_USER_UUID';
  new_workspace_id uuid;
begin
  if exists (select 1 from app_private.workspaces) then
    raise exception 'A workspace already exists; stop and review the current setup';
  end if;
  if not exists (select 1 from auth.users where id = initial_tutor_id) then
    raise exception 'The Auth user UUID does not exist';
  end if;

  insert into app_private.workspaces (name)
  values ('Tutor Bi')
  returning id into new_workspace_id;

  insert into app_private.workspace_memberships (workspace_id, user_id, role)
  values (new_workspace_id, initial_tutor_id, 'tutor');
end
$bootstrap$;
commit;
```

Do not use this block to add student accounts. Students must be invited through the tutor flow, which registers Auth and profile records together. If the block stops because a workspace already exists, inspect the development project before making another change.
