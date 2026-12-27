# 📘 درس 16: جدول و SELECT (SQL)

## اصطلاحات
**جدول:** سطرها و ستون‌ها. **PRIMARY KEY:** شناسه‌ی یکتا. **NOT NULL:** خالی نباشد.

## کد واقعی
`d1/community.sql`
```sql
CREATE TABLE IF NOT EXISTS community_items (
  id TEXT PRIMARY KEY, owner TEXT NOT NULL, client_id TEXT NOT NULL,
  kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, lang TEXT, level TEXT, category TEXT, author TEXT,
  visibility TEXT NOT NULL DEFAULT 'public', status TEXT NOT NULL DEFAULT 'ok',
  views INTEGER NOT NULL DEFAULT 0, saves INTEGER NOT NULL DEFAULT 0, reports INTEGER NOT NULL DEFAULT 0,
  created INTEGER NOT NULL, updated INTEGER NOT NULL, UNIQUE(owner, client_id)
);
CREATE INDEX IF NOT EXISTS idx_comm_list ON community_items (visibility, status, kind, created);
```
## توضیح خط‌به‌خط
- `CREATE TABLE IF NOT EXISTS`: اگر نیست بساز.
- `id TEXT PRIMARY KEY`: شناسه.
- `kind, title, body`: نوع، عنوان، متن.
- `visibility ... DEFAULT 'public'`: مقدار پیش‌فرض.
- `views INTEGER`: عدد بازدید.
- `UNIQUE(owner, client_id)`: هر کاربر مورد تکراری ندارد.

## مثال مستقل
```sql
CREATE TABLE words(id INTEGER PRIMARY KEY, word TEXT NOT NULL);
INSERT INTO words(word) VALUES ('book');
SELECT * FROM words WHERE word = 'book';
```
## تمرین پروژه
در https://sqlite.org/fiddle جدول «درس‌های من» بساز و درس‌های تمام‌شده را بخوان.

## سؤال‌ها
1. `WHERE` چه می‌کند؟
2. چرا کلید یکتا لازم است؟

## منابع رسمی
- https://www.sqlite.org/lang.html
- https://developers.cloudflare.com/d1/
