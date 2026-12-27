# 📘 درس 16: جدول و SELECT (SQL)

## در پروژه چه می‌کند؟
جدول محتوای اشتراکی کاربران را می‌سازد.

## اصطلاحات
**جدول:** سطرها و ستون‌ها. **PRIMARY KEY:** شناسه‌ی یکتا. **NOT NULL:** خالی نباشد.

## کد پروژه
📍 `d1/community.sql` — خط 3 تا 10
```sql
   3 | CREATE TABLE IF NOT EXISTS community_items (
   4 |   id TEXT PRIMARY KEY, owner TEXT NOT NULL, client_id TEXT NOT NULL,
   5 |   kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, lang TEXT, level TEXT, category TEXT, author TEXT,
   6 |   visibility TEXT NOT NULL DEFAULT 'public', status TEXT NOT NULL DEFAULT 'ok',
   7 |   views INTEGER NOT NULL DEFAULT 0, saves INTEGER NOT NULL DEFAULT 0, reports INTEGER NOT NULL DEFAULT 0,
   8 |   created INTEGER NOT NULL, updated INTEGER NOT NULL, UNIQUE(owner, client_id)
   9 | );
  10 | CREATE INDEX IF NOT EXISTS idx_comm_list ON community_items (visibility, status, kind, created);
```

## توضیح خط‌به‌خط
- `CREATE TABLE IF NOT EXISTS`: اگر نیست بساز.
- `id TEXT PRIMARY KEY`: شناسه.
- `kind, title, body`: نوع، عنوان، متن.
- `visibility ... DEFAULT 'public'`: مقدار پیش‌فرض.
- `views INTEGER`: عدد بازدید.
- `UNIQUE(owner, client_id)`: هر کاربر مورد تکراری ندارد.

## منابع رسمی
- https://www.sqlite.org/lang.html
- https://developers.cloudflare.com/d1/
