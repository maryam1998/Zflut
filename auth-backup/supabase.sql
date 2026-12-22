-- یک‌بار در Supabase → SQL Editor اجرا کن.
-- فقط service_role اجازه‌ی اجرای این تابع را دارد (نه anon و نه کاربرِ لاگین‌شده).
create or replace function public.backup_auth_users(after_id uuid, lim int)
returns table (
  id uuid, email text, encrypted_password text,
  created_at timestamptz, updated_at timestamptz, raw_user_meta_data jsonb
)
language sql security definer set search_path = ''
as $$
  select u.id, u.email::text, u.encrypted_password::text,
         u.created_at, u.updated_at, u.raw_user_meta_data
  from auth.users u
  where u.id > after_id
  order by u.id
  limit least(lim, 200);
$$;

revoke all on function public.backup_auth_users(uuid, int) from public, anon, authenticated;
grant execute on function public.backup_auth_users(uuid, int) to service_role;
