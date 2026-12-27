# 📘 درس 5: شاخه و راه‌انداز (Git)

## اصطلاحات
**branch:** مسیر جداگانه‌ی کار. `main` مسیر اصلی است. **Pull Request:** درخواست بررسی و ادغام شاخه.

## کد واقعی
`.github/workflows/deploy-worker.yml`
```yaml
on:
  push:
    branches: [ main ]
    paths:
      - 'wrangler.toml'
      - 'src/**'
      - '.github/workflows/deploy-worker.yml'
  workflow_dispatch:
```
## توضیح خط‌به‌خط
- `on:`: چه وقت اجرا شود.
- `push` به `branches: [ main ]`: وقتی کد به main برسد.
- `paths`: فقط اگر این فایل‌ها عوض شده باشند.
- `workflow_dispatch`: دکمه‌ی اجرای دستی.

## مثال مستقل
```bash
git switch -c my-test
echo test >> a.txt
git commit -am "test"
git switch main
```
## تمرین پروژه
در GitHub یک شاخه‌ی تمرینی بساز، فقط `README.md` را تغییر بده و Pull Request باز کن (ادغام نکن).

## سؤال‌ها
1. چرا مستقیم روی main کار نکنیم؟
2. تغییر `src/` چه چیزی را راه می‌اندازد؟

## منابع رسمی
- https://docs.github.com/en/pull-requests
