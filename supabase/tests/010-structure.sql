-- Structural guarantees: RLS everywhere, nothing open to anon, definer functions pinned.
begin;
select * from no_plan();

select is(
  (select array_agg(tablename::text order by tablename) from pg_tables
   where schemaname = 'public' and not rowsecurity),
  null,
  'Every table in public has row level security enabled');

select is(
  (select count(*)::int from information_schema.role_table_grants
   where grantee = 'anon' and table_schema = 'public'),
  0,
  'anon has no privileges on any table or view');

select results_eq(
  $$ select p.proname::text collate "default" from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute') order by 1 $$,
  $$ values ('shared_itinerary'::text) $$,
  'anon can execute only shared_itinerary');

select ok(not has_schema_privilege('anon', 'app', 'usage'), 'anon cannot use the private app schema');

select is(
  (select array_agg(n.nspname || '.' || p.proname order by 1)
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname in ('public', 'app') and p.prosecdef
     and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')),
  null,
  'Every SECURITY DEFINER function pins its search_path');

select ok(
  (select coalesce('security_invoker=true' = any (c.reloptions), false)
   from pg_class c where c.oid = 'public.request_queue'::regclass),
  'request_queue applies the caller''s RLS (security_invoker)');

select ok(not has_table_privilege('authenticated', 'public.audit_log', 'insert'), 'Nobody signed in can write the audit log directly');
select ok(not has_table_privilege('authenticated', 'public.stripe_events', 'select'), 'Stripe events are server-only');
select ok(not has_column_privilege('authenticated', 'public.profiles', 'email', 'update'), 'Emails cannot be changed through the API');
select ok(not has_column_privilege('authenticated', 'public.members', 'stripe_customer_id', 'update'), 'Stripe IDs cannot be changed through the API');
select ok(not has_column_privilege('authenticated', 'public.members', 'member_number', 'update'), 'Member numbers cannot be changed through the API');

select app.log_audit('test.event', null, null, null);
select throws_ok(
  $$ update public.audit_log set action = 'test.changed' $$,
  '42501', 'The audit log is append-only',
  'The audit log cannot be edited, even by the table owner');
select throws_ok(
  $$ delete from public.audit_log $$,
  '42501', 'The audit log is append-only',
  'The audit log cannot be deleted from');

select * from finish();
rollback;
