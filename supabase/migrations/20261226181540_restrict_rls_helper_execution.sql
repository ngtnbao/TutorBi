-- This dashboard-created event-trigger function is not an application API.
-- Keep the existing event trigger and function owner unchanged.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
