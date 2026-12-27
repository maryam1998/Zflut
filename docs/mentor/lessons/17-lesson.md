# 📘 درس 17: طراحی داده: درج یا به‌روزرسانی

## در پروژه چه می‌کند؟
شمارنده‌ی استفاده‌ی روزانه را زیاد می‌کند.

## اصطلاحات
**INSERT:** افزودن سطر. **ON CONFLICT:** اگر تکراری بود کار دیگری کن (upsert). **?1:** جای امن مقدار.

## کد پروژه
📍 `src/events.js` — خط 97 تا 98
```js
  97 |     "INSERT INTO usage_user_daily (day, feature, user_id, n, ok_n) VALUES (?1,?2,?3,?4,?4) " +
  98 |       "ON CONFLICT(day, feature, user_id) DO UPDATE SET n = n + ?4, ok_n = ok_n + ?4"
```

## توضیح خط‌به‌خط
- `INSERT INTO ... VALUES (?1,…)`: سطر روز، بخش و کاربر.
- `ON CONFLICT(day, feature, user_id)`: اگر هست.
- `DO UPDATE SET n = n + ?4`: فقط شمارنده زیاد شود.

## منابع رسمی
- https://www.sqlite.org/lang_upsert.html
