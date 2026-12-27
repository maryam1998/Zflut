# 📘 درس 26: بکاپ و بازیابی

## در پروژه چه می‌کند؟
مطمئن می‌شود بکاپ قابل بازیابی است.

## اصطلاحات
**بکاپ:** نسخه‌ی پشتیبان. **بازیابی:** برگرداندن داده. بکاپِ آزمایش‌نشده قابل اعتماد نیست.

## کد پروژه
📍 `scripts/backup/backup.sh` — خط 19 تا 24
```bash
  19 | echo "== D1 verify (restore into temporary SQLite)"
  20 | command -v sqlite3 >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq sqlite3; }
  21 | sqlite3 -bail "$WORK/check.db" < "$OUT/d1.sql" >/dev/null
  22 | [ "$(sqlite3 "$WORK/check.db" 'PRAGMA integrity_check;')" = "ok" ] || { echo "::error::D1 integrity_check"; exit 1; }
  23 | D1_TABLES="$(sqlite3 "$WORK/check.db" "SELECT count(*) FROM sqlite_master WHERE type='table';")"
  24 | [ "$D1_TABLES" -gt 0 ] || { echo "::error::خروجی D1 خالی است"; exit 1; }
```

## توضیح خط‌به‌خط
- `echo`: عنوان مرحله.
- `command -v sqlite3 || ...`: اگر ابزار نیست نصب کن.
- `sqlite3 ... < d1.sql`: در دیتابیس موقت بازیابی کن.
- `integrity_check`: سالم باشد.
- `D1_TABLES`: خالی نباشد.

## منابع رسمی
- https://developers.cloudflare.com/d1/best-practices/import-export-data/
