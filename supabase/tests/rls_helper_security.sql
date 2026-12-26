-- Run only against a disposable development database, after the migration.
-- The probe table is created and removed by the rollback.
begin;

do $$
begin
  if has_function_privilege('anon', 'public.rls_auto_enable()', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.rls_auto_enable()', 'EXECUTE') then
    raise exception 'A browser role can execute the RLS helper';
  end if;
  if not exists (select 1 from pg_event_trigger
                 where evtname = 'ensure_rls' and evtenabled in ('O', 'A')
                   and evtfoid = 'public.rls_auto_enable()'::regprocedure) then
    raise exception 'The automatic RLS event trigger is missing or disabled';
  end if;
end $$;

create table public.tutorbi_rls_security_probe (id integer);
do $$
begin
  if not (select relrowsecurity from pg_class
          where oid = 'public.tutorbi_rls_security_probe'::regclass) then
    raise exception 'The event trigger did not enable RLS on a new public table';
  end if;
end $$;

rollback;
