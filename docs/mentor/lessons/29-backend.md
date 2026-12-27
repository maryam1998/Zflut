# 📘 درس 29: بک‌اند — درخواست، مسیر و پاسخ

## در پروژه چه می‌کند؟
در ورودی سرور است. هر درخواست اپ اول به این تابع می‌رسد.

## اصطلاحات از صفر
- **درخواست (request):** پیام اپ به سرور. **پاسخ (response):** جواب.
- **مسیر:** بخش آخر آدرس، مثل `/health`.
- **روش:** `GET` گرفتن، `POST` فرستادن.
- **CORS:** اجازه‌ی مرورگر برای تماس نسخه‌ی وب با سرور.
- **async:** تابعی که می‌تواند منتظر کاری بماند.

## کد پروژه
📍 `src/index.js` — خط 31 تا 35
```js
  31 | const CORS_HEADERS = {
  32 |   "Access-Control-Allow-Origin": "*",
  33 |   "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  34 |   "Access-Control-Allow-Headers": "Content-Type, X-App-Token, Authorization, X-Feature, X-Use-Id, X-Ai-Kind, X-Device-Id, X-Device-Type, X-Device-Mode
  35 | };
```

### توضیح
- سرخط‌هایی که همراه پاسخ‌ها می‌روند: خط ۳۲ چه سایتی، خط ۳۳ چه روش‌هایی، خط ۳۴ چه سرخط‌هایی مجازند.

## کد پروژه
📍 `src/index.js` — خط 61 تا 81
```js
  61 |   async fetch(request, env, ctx) {
  62 |     const url = new URL(request.url);
  63 | 
  64 |     if (request.method === "OPTIONS") {
  65 |       return new Response(null, { headers: CORS_HEADERS });
  66 |     }
  67 | 
  68 |     if (url.pathname === "/" && request.method === "GET") {
  69 |       return json({ ok: true, message: "Phrasebook backend is running" });
  70 |     }
  71 | 
  72 |     if (url.pathname === "/health" && request.method === "GET") {
  73 |       return json({
  74 |         ok: true,
  75 |         providers: getProviderChain(env),
  76 |         hfTts: {
  77 |           fa: hfTtsConfigStatus(env, "fa"),
  78 |           ar: hfTtsConfigStatus(env, "ar"),
  79 |         },
  80 |       });
  81 |     }
```

### توضیح
- خط ۶۱: `fetch` با هر درخواست اجرا می‌شود؛ `env` تنظیمات و دیتابیس، `ctx` برای کارهای پشت صحنه.
- خط ۶۲: آدرس را به تکه‌ها تبدیل می‌کند.
- خط ۶۴ تا ۶۶: مرورگر اول می‌پرسد «اجازه دارم؟»؛ فقط سرخط‌ها را برمی‌گردانیم.
- خط ۶۸ تا ۷۰: صفحه‌ی اصلی: «سرور روشن است».
- خط ۷۲ تا ۸۱: `/health` وضعیت سرویس‌ها را می‌دهد. `===` یعنی «دقیقاً برابر»، `&&` یعنی «و».

## منابع رسمی
- https://developers.cloudflare.com/workers/runtime-apis/handlers/fetch/
- https://developer.mozilla.org/en-US/docs/Web/HTTP
