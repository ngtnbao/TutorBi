-- Support membership lookup and foreign-key checks by user.
create index workspace_memberships_user_id_idx
  on app_private.workspace_memberships (user_id);
