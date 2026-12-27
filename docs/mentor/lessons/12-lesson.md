# 📘 درس 12: تست با Node

## اصطلاحات
**تست:** کدی که درستی کد را می‌سنجد. **assert.equal:** دو مقدار باید برابر باشند. **401/403:** وارد نشده / اجازه نداری.

## کد واقعی
`test/worker/markets.test.mjs`
```js
test("دسترسی: فقط مدیر مشخص‌شده، با نشست و CSRF", async () => {
  assert.equal((await call("/admin/api/markets?market=myket")).status, 401);
  assert.equal((await call("/admin/api/markets?market=myket", { cookie: other })).status, 403);
  assert.equal((await post({ action: "add", name: "a", package: "a.b" }, other)).status, 403);
  assert.equal((await call("/admin/api/markets", { cookie: owner, body: {}, csrf: false })).status, 403);
  assert.equal((await call("/admin/api/markets", { cookie: owner, method: "DELETE" })).status, 405);
  assert.equal((await call("/admin/api/me", { cookie: owner })).json.markets, true);
  assert.equal((await call("/admin/api/me", { cookie: other })).json.markets, false);
```
## توضیح خط‌به‌خط
- `test("...", async () => {`: یک آزمون با عنوان.
- خط اول: بدون ورود باید 401 بیاید.
- خط‌های بعد: کاربر دیگر باید 403 بگیرد.
- `method: "DELETE"` → `405`: این روش مجاز نیست.
- دو خط آخر: فقط مالک مجوز `markets` دارد.

## مثال مستقل
```js
import test from 'node:test';
import assert from 'node:assert/strict';
test('add', () => assert.equal(1 + 1, 2));
```
## تمرین پروژه
برای تابع `monthOf` درس ۱۰ یک تست بنویس.

## سؤال‌ها
1. تست شکست‌خورده چه می‌گوید؟
2. فرق 401 و 403؟

## منابع رسمی
- https://nodejs.org/api/test.html
