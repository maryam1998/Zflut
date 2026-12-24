-- یک‌بار در Supabase → SQL Editor اجرا کن.
-- نسخه‌ی پشتیبان (data_prev) را داخلِ خودِ دیتابیس می‌سازد تا گوشی برای این کار
-- کلِ داده را دانلود نکند (کاهشِ ترافیکِ خروجی). چیزی حذف یا تغییرِ ساختار داده نمی‌شود.
-- هر کاربر فقط ردیفِ خودش (RLS برقرار است).
create or replace function public.backup_user_sync(p_device text)
returns boolean
language sql
security invoker
set search_path = public
as $$
  insert into public.user_sync (user_id, key, value, device_id, updated_at)
  select user_id, 'data_prev', value, p_device, now()
    from public.user_sync
   where user_id = auth.uid()
     and key = 'data'
     and jsonb_typeof(value) = 'object'
     and length(value::text) >= 500
  on conflict (user_id, key) do update
    set value = excluded.value,
        device_id = excluded.device_id,
        updated_at = excluded.updated_at
  returning true;
$$;

revoke all on function public.backup_user_sync(text) from public, anon;
grant execute on function public.backup_user_sync(text) to authenticated;
