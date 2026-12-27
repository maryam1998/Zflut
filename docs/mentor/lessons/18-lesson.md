# 📘 درس 18: ایندکس و امنیت سطر (D1 و Supabase)

## در پروژه چه می‌کند؟
داده‌ی همگام‌سازی هر کاربر را نگه می‌دارد.

## اصطلاحات
**ایندکس:** فهرست برای جستجوی سریع. **RLS:** هر کاربر فقط سطر خودش. **migration:** تغییر ساختار دیتابیس.

## کد پروژه
📍 `supabase/user_sync.sql` — خط 3 تا 13
```sql
   3 | create table if not exists public.user_sync (
   4 |   user_id    uuid        not null references auth.users(id) on delete cascade,
   5 |   key        text        not null,                 -- 'data' | 'packs'
   6 |   value      jsonb       not null default '{}'::jsonb,
   7 |   device_id  text,
   8 |   updated_at timestamptz not null default now(),
   9 |   primary key (user_id, key)
  10 | );
  11 | 
  12 | alter table public.user_sync enable row level security;
  13 | 
```

## توضیح خط‌به‌خط
- `user_id ... references auth.users`: وصل به کاربر؛ با حذف کاربر پاک می‌شود.
- `key, value jsonb`: نوع داده و خود داده.
- `primary key (user_id, key)`: یک سطر برای هر جفت.
- `enable row level security`: قفل سطرها روشن.

## منابع رسمی
- https://supabase.com/docs/guides/database/postgres/row-level-security
- https://www.sqlite.org/queryplanner.html
