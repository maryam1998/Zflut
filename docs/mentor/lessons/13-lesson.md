# 📘 درس 13: درخواست و پاسخ (API)

## در پروژه چه می‌کند؟
نشان می‌دهد سرور روشن است.

## اصطلاحات
**API:** راه حرف زدن دو برنامه. **GET:** گرفتن. **JSON:** متن ساخت‌یافته. **کد 200:** موفق.

## کد پروژه
📍 `src/index.js` — خط 72 تا 75
```js
  72 |     if (url.pathname === "/health" && request.method === "GET") {
  73 |       return json({
  74 |         ok: true,
  75 |         providers: getProviderChain(env),
```

## توضیح خط‌به‌خط
- `url.pathname === "/health"`: آدرس درخواستی.
- `request.method === "GET"`: نوع درخواست.
- `return json({`: پاسخ JSON.
- `ok: true`: سرور زنده است.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/HTTP
