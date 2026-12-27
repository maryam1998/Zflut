# 📘 درس 15: احراز هویت و توکن

## اصطلاحات
**توکن:** کارت ورود امضاشده. **HMAC:** امضا با کلید محرمانه. **exp:** زمان انقضا.

## کد واقعی
`src/auth.js`
```js
export async function verifySessionToken(env, token) {
  try {
    const parts = String(token || "").split(".");
    if (parts.length !== 3 || parts[0] !== "v1") return null;
    const key = await hmacKey(env.SESSION_SECRET, ["verify"]);
    const ok = await crypto.subtle.verify("HMAC", key, b64uDecode(parts[2]), enc.encode(`v1.${parts[1]}`));
    if (!ok) return null;
    const p = JSON.parse(new TextDecoder().decode(b64uDecode(parts[1])));
    if (!p || !p.sub || !p.exp || p.exp < Math.floor(Date.now() / 1000)) return null;
    // 🔒 دستگاه: خارج‌شده (یا توکنِ قدیمیِ بدونِ شناسه وقتی Legacy خاموش است) = نامعتبر
    if (deviceMode(env) === "on") {
      if (p.did) {
```
## توضیح خط‌به‌خط
- `split(".")`: توکن سه بخش دارد.
- `parts[0] !== "v1"`: قالب نادرست = رد.
- `crypto.subtle.verify`: امضا جعلی نباشد.
- `JSON.parse`: محتوای توکن.
- `p.exp < ...`: منقضی = رد.
- `deviceMode`: دستگاه هنوز مجاز باشد.

## مثال مستقل
```js
const t = { user: 'sara', exp: Date.now() / 1000 - 10 };
console.log(t.exp < Date.now() / 1000 ? 'expired' : 'ok');
```
## تمرین پروژه
سه دلیل رد شدن توکن را از کد پیدا کن.

## سؤال‌ها
1. چرا توکن واقعی را جایی نمی‌چسبانیم؟
2. امضا جلوی چه چیزی را می‌گیرد؟

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/API/SubtleCrypto/verify
- https://developers.cloudflare.com/workers/runtime-apis/web-crypto/
