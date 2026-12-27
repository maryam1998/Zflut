# 📘 درس 6: GitHub Actions و CI

## اصطلاحات
**Workflow:** دستورهای خودکار. **job:** یک کار. **step:** یک قدم. **CI:** بررسی خودکار هر تغییر.

## کد واقعی
`.github/workflows/deploy-worker.yml`
```yaml
jobs:
  deploy:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Deploy Worker
        uses: cloudflare/wrangler-action@v3
        with:
          apiToken: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          accountId: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
          workingDirectory: .
          command: deploy
```
## توضیح خط‌به‌خط
- `runs-on`: کامپیوتر موقت لینوکسی.
- `timeout-minutes`: حداکثر زمان.
- `actions/checkout`: کد را دریافت کن.
- `wrangler-action`: سرور را منتشر کن.
- `secrets.…`: مقدار محرمانه از تنظیمات GitHub؛ در فایل نوشته نمی‌شود.

## مثال مستقل
```yaml
on: workflow_dispatch
jobs:
  hello:
    runs-on: ubuntu-latest
    steps:
      - run: echo "Hello"
```
## تمرین پروژه
در یک ریپوی تمرینی خصوصی، مثال بالا را اجرا کن و لاگش را بخوان.

## سؤال‌ها
1. فرق job و step؟
2. چرا توکن را در فایل نمی‌نویسیم؟

## منابع رسمی
- https://docs.github.com/en/actions
