# 📘 درس 11: async در JavaScript

## در پروژه چه می‌کند؟
شناسه‌ی کاربر را برای آمار بی‌نام می‌کند.

## اصطلاحات
**await:** منتظر نتیجه. **hash:** اثرانگشت برگشت‌ناپذیر متن.

## کد پروژه
📍 `src/events.js` — خط 54 تا 58
```js
  54 | async function anonId(env, userId) {
  55 |   const data = new TextEncoder().encode("pop|" + (env.STATS_SALT || env.SESSION_SECRET || "") + "|" + userId);
  56 |   const h = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  57 |   return "h:" + [...h.slice(0, 12)].map((b) => b.toString(16).padStart(2, "0")).join("");
  58 | }
```

## توضیح خط‌به‌خط
- `async function`: تابعی که می‌تواند منتظر بماند.
- `TextEncoder().encode`: متن را به بایت تبدیل کن.
- `crypto.subtle.digest("SHA-256")`: اثرانگشت بساز.
- `map(...).join("")`: ۱۲ بایت اول را متن کن؛ آمار بدون شناسه‌ی واقعی.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Using_promises
