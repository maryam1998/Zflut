# 📘 درس 17: طراحی داده: درج یا به‌روزرسانی

## اصطلاحات
**INSERT:** افزودن سطر. **ON CONFLICT:** اگر تکراری بود کار دیگری کن (upsert). **?1:** جای امن مقدار.

## کد واقعی
`src/events.js`
```js
    "INSERT INTO usage_user_daily (day, feature, user_id, n, ok_n) VALUES (?1,?2,?3,?4,?4) " +
      "ON CONFLICT(day, feature, user_id) DO UPDATE SET n = n + ?4, ok_n = ok_n + ?4"
```
## توضیح خط‌به‌خط
- `INSERT INTO ... VALUES (?1,…)`: سطر روز، بخش و کاربر.
- `ON CONFLICT(day, feature, user_id)`: اگر هست.
- `DO UPDATE SET n = n + ?4`: فقط شمارنده زیاد شود.

## مثال مستقل
```sql
CREATE TABLE c(k TEXT PRIMARY KEY, n INT);
INSERT INTO c VALUES('a',1) ON CONFLICT(k) DO UPDATE SET n = n + 1;
-- دو بار اجرا کن
SELECT * FROM c;
```
## تمرین پروژه
کوئری بنویس که تعداد استفاده‌ی هر بخش را با `GROUP BY` جمع بزند.

## سؤال‌ها
1. چرا مقدار را مستقیم داخل متن SQL نمی‌چسبانیم؟
2. `GROUP BY` چیست؟

## منابع رسمی
- https://www.sqlite.org/lang_upsert.html
