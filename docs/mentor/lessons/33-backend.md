# 📘 درس 33: بک‌اند — ساخت و بررسی توکن

## در پروژه چه می‌کند؟
مثل مهر روی کارت: سرور توکن را امضا می‌کند و بعداً امضا را می‌سنجد.

## اصطلاحات از صفر
- **امضا (HMAC):** عددی که فقط با کلید محرمانه ساخته می‌شود.
- **base64:** نوشتن داده به شکل متن؛ رمزنگاری نیست.
- **exp:** زمان انقضا.

## کد پروژه
📍 `src/auth.js` — خط 48 تا 59
```js
  48 | async function hmacKey(secret, usages) {
  49 |   return crypto.subtle.importKey("raw", enc.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, usages);
  50 | }
  51 | 
  52 | async function issueSessionToken(env, userId, email, deviceId) {
  53 |   const exp = Math.floor(Date.now() / 1000) + SESSION_TTL_SEC;
  54 |   // em = ایمیلِ کاربر (برای تشخیصِ VIP بدونِ رفتن سراغِ Supabase)
  55 |   const payload = b64uEncode(enc.encode(JSON.stringify({ sub: userId, exp, em: String(email || "").toLowerCase(), ...(deviceId ? { did: deviceId } : {
  56 |   const key = await hmacKey(env.SESSION_SECRET, ["sign"]);
  57 |   const sig = await crypto.subtle.sign("HMAC", key, enc.encode("v1." + payload));
  58 |   return { token: `v1.${payload}.${b64uEncode(sig)}`, exp };
  59 | }
```

### توضیح
- خط ۴۸ تا ۵۰: کلید محرمانه را برای امضا آماده می‌کند.
- خط ۵۳: زمان انقضا = الان + مدت اعتبار.
- خط ۵۵: محتوای توکن: کاربر، انقضا، ایمیل و دستگاه.
- خط ۵۶ و ۵۷: امضا.
- خط ۵۸: توکن سه تکه دارد: `v1.محتوا.امضا`.

## کد پروژه
📍 `src/auth.js` — خط 62 تا 79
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
  74 |         if (!(await deviceActive(env, p.sub, p.did))) return null;
  75 |       } else if (!legacyAllowed(env)) {
  76 |         return null;
  77 |       }
  78 |     }
  79 |     return p;
```

### توضیح
- خط ۶۴ و ۶۵: سه تکه و نسخه‌ی درست؟
- خط ۶۶ تا ۶۸: امضا جعلی نیست؟
- خط ۶۹ و ۷۰: محتوا را بخوان؛ منقضی نباشد.
- خط ۷۲ تا ۷۸: دستگاه هنوز فعال است؟
- خط ۷۹: اطلاعات کاربر را برگردان.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/API/SubtleCrypto/sign
