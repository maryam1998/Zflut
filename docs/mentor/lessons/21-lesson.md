# 📘 درس 21: هزینه، کش و سقف

## در پروژه چه می‌کند؟
جلوی مصرف بیش از حد هوش مصنوعی را می‌گیرد.

## اصطلاحات
**کش:** ذخیره‌ی جواب برای استفاده‌ی دوباره. **rate limit:** سقف تعداد درخواست.

## کد پروژه
📍 `wrangler.toml` — خط 129 تا 130
```toml
 129 | USER_DAILY_AI = "150"
 130 | PRO_USER_DAILY_AI = "1000"
```

## توضیح خط‌به‌خط
- `USER_DAILY_AI`: سقف روزانه‌ی کاربر عادی.
- `PRO_USER_DAILY_AI`: سقف کاربر Pro.

## منابع رسمی
- https://developers.cloudflare.com/workers/platform/limits/
