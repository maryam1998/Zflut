# 📘 درس 14: ساخت API و خطاها (Worker)

## در پروژه چه می‌کند؟
آمار استفاده را از اپ دریافت می‌کند.

## اصطلاحات
**Worker:** کدی که روی سرور Cloudflare به درخواست‌ها جواب می‌دهد. **header:** اطلاعات همراه درخواست.

## کد پروژه
📍 `src/events.js` — خط 123 تا 126
```js
 123 | export async function handleEvents(request, env, cors) {
 124 |   const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...cors } });
 125 |   const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
 126 |   if (!sess || !sess.sub) return json({ error: "login required" }, 401);
```

## توضیح خط‌به‌خط
- `export`: فایل‌های دیگر می‌توانند استفاده کنند.
- `const json = (o, s = 200) =>`: سازنده‌ی پاسخ.
- `verifySessionToken(...)`: هویت را از header بررسی کن.
- `if (!sess ...) return ... 401`: اگر وارد نشده، رد کن.

## منابع رسمی
- https://developers.cloudflare.com/workers/
