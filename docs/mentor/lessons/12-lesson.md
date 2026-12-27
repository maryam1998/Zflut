# 📘 درس 12: تست با Node

## در پروژه چه می‌کند؟
امنیت پنل مدیریت را خودکار آزمایش می‌کند.

## اصطلاحات
**تست:** کدی که درستی کد را می‌سنجد. **assert.equal:** دو مقدار باید برابر باشند. **401/403:** وارد نشده / اجازه نداری.

## کد پروژه
📍 `test/worker/markets.test.mjs` — خط 36 تا 43
```js
  36 | test("دسترسی: فقط مدیر مشخص‌شده، با نشست و CSRF", async () => {
  37 |   assert.equal((await call("/admin/api/markets?market=myket")).status, 401);
  38 |   assert.equal((await call("/admin/api/markets?market=myket", { cookie: other })).status, 403);
  39 |   assert.equal((await post({ action: "add", name: "a", package: "a.b" }, other)).status, 403);
  40 |   assert.equal((await call("/admin/api/markets", { cookie: owner, body: {}, csrf: false })).status, 403);
  41 |   assert.equal((await call("/admin/api/markets", { cookie: owner, method: "DELETE" })).status, 405);
  42 |   assert.equal((await call("/admin/api/me", { cookie: owner })).json.markets, true);
  43 |   assert.equal((await call("/admin/api/me", { cookie: other })).json.markets, false);
```

## توضیح خط‌به‌خط
- `test("...", async () => {`: یک آزمون با عنوان.
- خط اول: بدون ورود باید 401 بیاید.
- خط‌های بعد: کاربر دیگر باید 403 بگیرد.
- `method: "DELETE"` → `405`: این روش مجاز نیست.
- دو خط آخر: فقط مالک مجوز `markets` دارد.

## منابع رسمی
- https://nodejs.org/api/test.html
