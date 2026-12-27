# 📘 درس 10: پایه JavaScript

## در پروژه چه می‌کند؟
تاریخ آمار استفاده را می‌سازد.

## اصطلاحات
**JavaScript:** زبان وب و سرور. **Date:** تاریخ. **slice:** بریدن بخشی از متن.

## کد پروژه
📍 `src/events.js` — خط 51 تا 51
```js
  51 | function dayOf(ts) { return new Date(ts).toISOString().slice(0, 10); }
```

## توضیح خط‌به‌خط
- `function dayOf(ts)`: تابعی با ورودی زمان.
- `new Date(ts)`: تبدیل به تاریخ.
- `toISOString()`: متن مثل `2026-12-27T10:00:00Z`.
- `slice(0, 10)`: فقط ۱۰ حرف اول، یعنی روز.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide
