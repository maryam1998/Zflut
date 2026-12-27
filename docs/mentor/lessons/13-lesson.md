# 📘 درس 13: درخواست و پاسخ (API)

## اصطلاحات
**API:** راه حرف زدن دو برنامه. **GET:** گرفتن. **JSON:** متن ساخت‌یافته. **کد 200:** موفق.

## کد واقعی
`src/index.js`
```js
    if (url.pathname === "/health" && request.method === "GET") {
      return json({
        ok: true,
        providers: getProviderChain(env),
```
## توضیح خط‌به‌خط
- `url.pathname === "/health"`: آدرس درخواستی.
- `request.method === "GET"`: نوع درخواست.
- `return json({`: پاسخ JSON.
- `ok: true`: سرور زنده است.

## مثال مستقل
```js
const r = await fetch('https://api.github.com/zen');
console.log(r.status, await r.text());
```
## تمرین پروژه
آدرس `/health` سرور خودت را در مرورگر باز کن و سه فیلدش را توضیح بده (کلیدی کپی نکن).

## سؤال‌ها
1. GET با POST چه فرقی دارد؟
2. 404 یعنی چه؟

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/HTTP
