# 📘 درس 10: پایه JavaScript

## اصطلاحات
**JavaScript:** زبان وب و سرور. **Date:** تاریخ. **slice:** بریدن بخشی از متن.

## کد واقعی
`src/events.js`
```js
function dayOf(ts) { return new Date(ts).toISOString().slice(0, 10); }
```
## توضیح خط‌به‌خط
- `function dayOf(ts)`: تابعی با ورودی زمان.
- `new Date(ts)`: تبدیل به تاریخ.
- `toISOString()`: متن مثل `2026-12-27T10:00:00Z`.
- `slice(0, 10)`: فقط ۱۰ حرف اول، یعنی روز.

## مثال مستقل
```js
const name = 'ALL LING ONE';
console.log(name.slice(0, 3));
console.log(new Date().toISOString());
```
## تمرین پروژه
تابع `monthOf(ts)` بنویس که فقط سال و ماه را بدهد (در کنسول مرورگر).

## سؤال‌ها
1. `const` چیست؟
2. خروجی `slice(0,4)` روی تاریخ؟

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide
