# 📘 درس 15: احراز هویت و توکن

## در پروژه چه می‌کند؟
بررسی می‌کند درخواست‌دهنده واقعاً وارد شده.

## اصطلاحات
**توکن:** کارت ورود امضاشده. **HMAC:** امضا با کلید محرمانه. **exp:** زمان انقضا.

## کد پروژه
📍 `src/auth.js` — خط 62 تا 73
```js
  62 | export async function verifySessionToken(env, token) {
  63 |   try {
  64 |     const parts = String(token || "").split(".");
  65 |     if (parts.length !== 3 || parts[0] !== "v1") return null;
  66 |     const key = await hmacKey(env.SESSION_SECRET, ["verify"]);
  67 |     const ok = await crypto.subtle.verify("HMAC", key, b64uDecode(parts[2]), enc.encode(`v1.${parts[1]}`));
  68 |     if (!ok) return null;
  69 |     const p = JSON.parse(new TextDecoder().decode(b64uDecode(parts[1])));
  70 |     if (!p || !p.sub || !p.exp || p.exp < Math.floor(Date.now() / 1000)) return null;
  71 |     // 🔒 دستگاه: خارج‌شده (یا توکنِ قدیمیِ بدونِ شناسه وقتی Legacy خاموش است) = نامعتبر
  72 |     if (deviceMode(env) === "on") {
  73 |       if (p.did) {
```

## توضیح خط‌به‌خط
- `split(".")`: توکن سه بخش دارد.
- `parts[0] !== "v1"`: قالب نادرست = رد.
- `crypto.subtle.verify`: امضا جعلی نباشد.
- `JSON.parse`: محتوای توکن.
- `p.exp < ...`: منقضی = رد.
- `deviceMode`: دستگاه هنوز مجاز باشد.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/API/SubtleCrypto/verify
- https://developers.cloudflare.com/workers/runtime-apis/web-crypto/
