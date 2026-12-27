# 📘 درس 5: شاخه و راه‌انداز (Git)

## در پروژه چه می‌کند؟
می‌گوید سرور چه وقت دوباره منتشر شود.

## اصطلاحات
**branch:** مسیر جداگانه‌ی کار. `main` مسیر اصلی است. **Pull Request:** درخواست بررسی و ادغام شاخه.

## کد پروژه
📍 `.github/workflows/deploy-worker.yml` — خط 3 تا 10
```yaml
   3 | on:
   4 |   push:
   5 |     branches: [ main ]
   6 |     paths:
   7 |       - 'wrangler.toml'
   8 |       - 'src/**'
   9 |       - '.github/workflows/deploy-worker.yml'
  10 |   workflow_dispatch:
```

## توضیح خط‌به‌خط
- `on:`: چه وقت اجرا شود.
- `push` به `branches: [ main ]`: وقتی کد به main برسد.
- `paths`: فقط اگر این فایل‌ها عوض شده باشند.
- `workflow_dispatch`: دکمه‌ی اجرای دستی.

## منابع رسمی
- https://docs.github.com/en/pull-requests
