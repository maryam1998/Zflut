# 📘 درس 18: ایندکس و امنیت سطر (D1 و Supabase)

## اصطلاحات
**ایندکس:** فهرست برای جستجوی سریع. **RLS:** هر کاربر فقط سطر خودش. **migration:** تغییر ساختار دیتابیس.

## کد واقعی
`supabase/user_sync.sql`
```sql
create table if not exists public.user_sync (
  user_id    uuid        not null references auth.users(id) on delete cascade,
  key        text        not null,                 -- 'data' | 'packs'
  value      jsonb       not null default '{}'::jsonb,
  device_id  text,
  updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

alter table public.user_sync enable row level security;
```
## توضیح خط‌به‌خط
- `user_id ... references auth.users`: وصل به کاربر؛ با حذف کاربر پاک می‌شود.
- `key, value jsonb`: نوع داده و خود داده.
- `primary key (user_id, key)`: یک سطر برای هر جفت.
- `enable row level security`: قفل سطرها روشن.

## مثال مستقل
```sql
CREATE TABLE e(day TEXT, f TEXT);
CREATE INDEX idx_day ON e(day);
EXPLAIN QUERY PLAN SELECT * FROM e WHERE day = 'x';
```
## تمرین پروژه
در `src/events.js` دو ایندکس پیدا کن و بگو کدام جستجو را سریع می‌کنند.

## سؤال‌ها
1. بدون RLS چه خطری هست؟
2. ایندکس زیاد چه هزینه‌ای دارد؟

## منابع رسمی
- https://supabase.com/docs/guides/database/postgres/row-level-security
- https://www.sqlite.org/queryplanner.html
