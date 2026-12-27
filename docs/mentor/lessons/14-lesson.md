# 📘 درس 14: ساخت API و خطاها (Worker)

## اصطلاحات
**Worker:** کدی که روی سرور Cloudflare به درخواست‌ها جواب می‌دهد. **header:** اطلاعات همراه درخواست.

## کد واقعی
`src/events.js`
```js
export async function handleEvents(request, env, cors) {
  const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...cors } });
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess || !sess.sub) return json({ error: "login required" }, 401);
```
## توضیح خط‌به‌خط
- `export`: فایل‌های دیگر می‌توانند استفاده کنند.
- `const json = (o, s = 200) =>`: سازنده‌ی پاسخ.
- `verifySessionToken(...)`: هویت را از header بررسی کن.
- `if (!sess ...) return ... 401`: اگر وارد نشده، رد کن.

## مثال مستقل
```js
export default {
  fetch(req) {
    if (req.method !== 'GET') return new Response('no', { status: 405 });
    return Response.json({ hello: true });
  }
};
```
## تمرین پروژه
روی کاغذ یک API برای «ذخیره‌ی لغت» طراحی کن: آدرس، روش، ورودی، خطاها.

## سؤال‌ها
1. چرا اول هویت را بررسی می‌کنیم؟
2. `s = 200` یعنی چه؟

## منابع رسمی
- https://developers.cloudflare.com/workers/
