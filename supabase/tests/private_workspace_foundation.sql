-- Run after applying the migration to a disposable test database.
-- No test data is retained.
begin;
do $$
declare
  browser_role text;
  relation_name text;
begin
  foreach browser_role in array array['anon', 'authenticated'] loop
    if browser_role = 'anon' and has_schema_privilege(browser_role, 'app_private', 'USAGE') then
      raise exception '% unexpectedly has schema access', browser_role;
    end if;
    foreach relation_name in array array['workspaces', 'workspace_memberships'] loop
      if has_table_privilege(browser_role, format('app_private.%I', relation_name), 'INSERT,UPDATE,DELETE') then
        raise exception '% unexpectedly has table privileges on %', browser_role, relation_name;
      end if;
    end loop;
  end loop;
  if (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
      where n.nspname = 'app_private' and c.relname in ('workspaces', 'workspace_memberships')
        and c.relrowsecurity) <> 2 then
    raise exception 'Both workspace tables must have row-level security enabled';
  end if;
end $$;

insert into app_private.workspaces (name) values ('Fictional test workspace');
do $$
begin
  begin
    insert into app_private.workspaces (name) values ('   ');
    raise exception 'Blank workspace name was accepted';
  exception when check_violation then null;
  end;
end $$;

-- Both browser roles must be unable to read or create workspaces, even when
-- they address the private schema directly. No application identities have
-- been provisioned yet, so these checks do not replace cross-user RLS tests.
set local role anon;
do $$
begin
  begin
    perform id from app_private.workspaces limit 1;
    raise exception 'Anonymous role could read private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into app_private.workspaces (name) values ('Unauthorized workspace');
    raise exception 'Anonymous role could create private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    perform user_id from app_private.workspace_memberships limit 1;
    raise exception 'Anonymous role could read memberships';
  exception when insufficient_privilege then null;
  end;
  begin
    update app_private.workspaces set name = 'Unauthorized';
    raise exception 'Anonymous role could update private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from app_private.workspaces;
    raise exception 'Anonymous role could delete private workspaces';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

set local role authenticated;
do $$
begin
  begin
    perform id from app_private.workspaces limit 1;
    raise exception 'Authenticated role could read private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into app_private.workspaces (name) values ('Unauthorized workspace');
    raise exception 'Authenticated role could create private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    if exists (select 1 from app_private.workspace_memberships) then
      raise exception 'Authenticated user without a membership read another member';
    end if;
  exception when insufficient_privilege then
    raise exception 'Authenticated role should have self-scoped membership access';
  end;
  begin
    update app_private.workspaces set name = 'Unauthorized';
    raise exception 'Authenticated role could update private workspaces';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from app_private.workspaces;
    raise exception 'Authenticated role could delete private workspaces';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
rollback;
