# 📘 درس 38: بک‌اند — انتشار سرور

## در پروژه چه می‌کند؟
فایل تنظیمات می‌گوید سرور چیست و به چه دیتابیسی وصل است؛ GitHub آن را منتشر می‌کند.

## اصطلاحات از صفر
- **deploy:** فرستادن کد به سرور واقعی.
- **binding:** اسمی که کد با آن به دیتابیس دسترسی دارد (`env.TR_DB`).
- **secret:** کلید محرمانه که در کد نوشته نمی‌شود.

## کد پروژه
📍 `wrangler.toml` — خط 187 تا 190
```toml
 187 | [[d1_databases]]
 188 | binding = "TR_DB"
 189 | database_name = "phrasebook-tr-cache"
 190 | database_id = "…"
```

### توضیح
- خط 188: نام دسترسی در کد (`env.TR_DB`).
- خط 189 و 190: نام و شناسه‌ی دیتابیس.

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

### توضیح
- با تغییر `src/` یا `wrangler.toml` در شاخه‌ی `main`، سرور خودکار منتشر می‌شود.

## منابع رسمی
- https://developers.cloudflare.com/workers/wrangler/configuration/
