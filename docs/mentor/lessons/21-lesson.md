# 📘 درس 21: هزینه، کش و سقف

## اصطلاحات
**کش:** ذخیره‌ی جواب برای استفاده‌ی دوباره. **rate limit:** سقف تعداد درخواست.

## کد واقعی
`wrangler.toml`
```toml
USER_DAILY_AI = "150"
PRO_USER_DAILY_AI = "1000"
```
## توضیح خط‌به‌خط
- `USER_DAILY_AI`: سقف روزانه‌ی کاربر عادی.
- `PRO_USER_DAILY_AI`: سقف کاربر Pro.

## مثال مستقل
```js
const cache = new Map();
function tr(w) {
  if (!cache.has(w)) { console.log('AI!'); cache.set(w, w + '-fa'); }
  return cache.get(w);
}
tr('a'); tr('a');
```
## تمرین پروژه
به مثال بالا سقف ۳ درخواست جدید اضافه کن.

## سؤال‌ها
1. کش چطور هزینه را کم می‌کند؟
2. چرا سقف سمت سرور است نه اپ؟

## منابع رسمی
- https://developers.cloudflare.com/workers/platform/limits/
