# 📘 درس 11: async در JavaScript

## اصطلاحات
**await:** منتظر نتیجه. **hash:** اثرانگشت برگشت‌ناپذیر متن.

## کد واقعی
`src/events.js`
```js
async function anonId(env, userId) {
  const data = new TextEncoder().encode("pop|" + (env.STATS_SALT || env.SESSION_SECRET || "") + "|" + userId);
  const h = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  return "h:" + [...h.slice(0, 12)].map((b) => b.toString(16).padStart(2, "0")).join("");
}
```
## توضیح خط‌به‌خط
- `async function`: تابعی که می‌تواند منتظر بماند.
- `TextEncoder().encode`: متن را به بایت تبدیل کن.
- `crypto.subtle.digest("SHA-256")`: اثرانگشت بساز.
- `map(...).join("")`: ۱۲ بایت اول را متن کن؛ آمار بدون شناسه‌ی واقعی.

## مثال مستقل
```js
const wait = (ms) => new Promise(r => setTimeout(r, ms));
(async () => { await wait(1000); console.log('ok'); })();
```
## تمرین پروژه
تابعی async بنویس که بعد از ۲ ثانیه نامت را چاپ کند.

## سؤال‌ها
1. چرا شناسه را hash می‌کنند؟
2. بدون `await` چه می‌شود؟

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Using_promises
