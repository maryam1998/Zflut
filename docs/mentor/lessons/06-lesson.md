# 📘 درس 6: GitHub Actions و CI

## در پروژه چه می‌کند؟
سرور را روی Cloudflare منتشر می‌کند.

## اصطلاحات
**Workflow:** دستورهای خودکار. **job:** یک کار. **step:** یک قدم. **CI:** بررسی خودکار هر تغییر.

## کد پروژه
📍 `.github/workflows/deploy-worker.yml` — خط 16 تا 31
```yaml
  16 | jobs:
  17 |   deploy:
  18 |     runs-on: ubuntu-latest
  19 |     timeout-minutes: 10
  20 |     steps:
  21 |       - name: Checkout
  22 |         uses: actions/checkout@v4
  23 | 
  24 |       - name: Deploy Worker
  25 |         uses: cloudflare/wrangler-action@v3
  26 |         with:
  27 |           apiToken: ${{ secrets.CLOUDFLARE_API_TOKEN }}
  28 |           accountId: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
  29 |           workingDirectory: .
  30 |           command: deploy
  31 | 
```

## توضیح خط‌به‌خط
- `runs-on`: کامپیوتر موقت لینوکسی.
- `timeout-minutes`: حداکثر زمان.
- `actions/checkout`: کد را دریافت کن.
- `wrangler-action`: سرور را منتشر کن.
- `secrets.…`: مقدار محرمانه از تنظیمات GitHub؛ در فایل نوشته نمی‌شود.

## منابع رسمی
- https://docs.github.com/en/actions
