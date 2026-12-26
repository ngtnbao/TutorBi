-- Run after applying the migration to a disposable test database.
-- No test data is retained.
begin;
do $$
declare
  browser_role text;
  relation_name text;
begin
  foreach browser_role in array array['anon', 'authenticated'] loop
    if has_schema_privilege(browser_role, 'app_private', 'USAGE') then
      raise exception '% unexpectedly has schema access', browser_role;
    end if;
    foreach relation_name in array array['workspaces', 'workspace_memberships'] loop
      if has_table_privilege(browser_role, format('app_private.%I', relation_name), 'SELECT,INSERT,UPDATE,DELETE') then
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
rollback;
