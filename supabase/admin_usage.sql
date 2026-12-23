-- یک‌بار در Supabase → SQL Editor اجرا کن.
-- آمارِ مصرف برای پنلِ مدیریت. فقط service_role (یعنی Worker) می‌تواند صدایش بزند. هیچ داده‌ای را تغییر نمی‌دهد.
create or replace function public.admin_usage_stats()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'db_bytes', (select coalesce(sum(pg_catalog.pg_database_size(datname)), 0) from pg_catalog.pg_database),
    'storage_bytes', (select coalesce(sum((metadata->>'size')::bigint), 0) from storage.objects),
    'storage_files', (select count(*) from storage.objects),
    'mau', (select count(*) from (
              select id from auth.users where last_sign_in_at >= date_trunc('month', now())
              union
              select user_id from auth.sessions
               where coalesce(refreshed_at, updated_at, created_at) >= date_trunc('month', now())
            ) t),
    'users_total', (select count(*) from auth.users),
    'connections', (select count(*) from pg_catalog.pg_stat_activity),
    'max_connections', current_setting('max_connections')::int,
    'tables', (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
                 select n.nspname || '.' || c.relname as name, pg_catalog.pg_total_relation_size(c.oid) as bytes
                   from pg_catalog.pg_class c join pg_catalog.pg_namespace n on n.oid = c.relnamespace
                  where c.relkind = 'r' and n.nspname not in ('pg_catalog', 'information_schema')
                  order by 2 desc limit 8) x)
  );
$$;

revoke all on function public.admin_usage_stats() from public, anon, authenticated;
grant execute on function public.admin_usage_stats() to service_role;
