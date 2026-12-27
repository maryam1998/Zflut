# 📘 درس 26: بکاپ و بازیابی

## اصطلاحات
**بکاپ:** نسخه‌ی پشتیبان. **بازیابی:** برگرداندن داده. بکاپِ آزمایش‌نشده قابل اعتماد نیست.

## کد واقعی
`scripts/backup/backup.sh`
```bash
echo "== D1 verify (restore into temporary SQLite)"
command -v sqlite3 >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq sqlite3; }
sqlite3 -bail "$WORK/check.db" < "$OUT/d1.sql" >/dev/null
[ "$(sqlite3 "$WORK/check.db" 'PRAGMA integrity_check;')" = "ok" ] || { echo "::error::D1 integrity_check"; exit 1; }
D1_TABLES="$(sqlite3 "$WORK/check.db" "SELECT count(*) FROM sqlite_master WHERE type='table';")"
[ "$D1_TABLES" -gt 0 ] || { echo "::error::خروجی D1 خالی است"; exit 1; }
```
## توضیح خط‌به‌خط
- `echo`: عنوان مرحله.
- `command -v sqlite3 || ...`: اگر ابزار نیست نصب کن.
- `sqlite3 ... < d1.sql`: در دیتابیس موقت بازیابی کن.
- `integrity_check`: سالم باشد.
- `D1_TABLES`: خالی نباشد.

## مثال مستقل
```bash
echo "CREATE TABLE t(x);" > b.sql
sqlite3 test.db < b.sql
sqlite3 test.db ".tables"
```
## تمرین پروژه
مراحل `docs/BACKUP.md` را روی کاغذ مرور کن (روی دیتابیس اصلی چیزی اجرا نکن).

## سؤال‌ها
1. چرا در دیتابیس موقت آزمایش می‌کنیم؟
2. بکاپ چرا رمز می‌شود؟

## منابع رسمی
- https://developers.cloudflare.com/d1/best-practices/import-export-data/
