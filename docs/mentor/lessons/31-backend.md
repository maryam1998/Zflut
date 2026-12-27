# 📘 درس 31: بک‌اند — دروازه‌ی محافظت

## در پروژه چه می‌کند؟
قبل از کارهای اصلی بررسی می‌کند کاربر وارد شده و از سقف نگذشته.

## اصطلاحات از صفر
- **احراز هویت:** «تو کیستی؟». **مجوز:** «اجازه داری؟».
- **کد 401:** وارد نشده‌ای. **500:** خطای سرور.
- **null:** هیچ. اینجا یعنی «مشکلی نیست، ادامه بده».

## کد پروژه
📍 `src/index.js` — خط 221 تا 225
```js
 221 |     // 🔐 همه‌ی بقیه‌ی /api/* نیاز به توکنِ نشست + سهمیه‌ی روزانه‌ی هر کاربر دارند
 222 |     if (url.pathname.startsWith("/api/")) {
 223 |       const denied = await authGate(request, env, url, CORS_HEADERS);
 224 |       if (denied) return denied;
 225 |     }
```

### توضیح
- خط ۲۲۲: همه‌ی مسیرهایی که با `/api/` شروع می‌شوند.
- خط ۲۲۳ و ۲۲۴: اگر دروازه پاسخ رد داد، همان را برگردان.

## کد پروژه
📍 `src/auth.js` — خط 201 تا 230
```js
 201 | export async function authGate(request, env, url, cors) {
 202 |   const mode = String(env.AUTH_MODE || "on").toLowerCase();
 203 |   if (mode === "off") return null;
 204 |   const enforce = mode !== "log";
 205 | 
 206 |   if (!env.SESSION_SECRET) {
 207 |     if (enforce) return jsonResp({ error: "auth is not configured on the server" }, 500, cors);
 208 |     return null;
 209 |   }
 210 |   const p = await verifySessionToken(env, request.headers.get("X-App-Token"));
 211 |   if (!p) {
 212 |     if (!enforce) { console.log("auth(log): missing/invalid token", url.pathname); return null; }
 213 |     return jsonResp({ error: "login required" }, 401, cors);
 214 |   }
 215 |   const bucket = bucketOf(url.pathname);
 216 |   // 👑 VIP (ایمیلِ داخلِ VIP_EMAILS) هیچ سقفِ روزانه‌ای ندارد؛ Pro سقفِ کلیِ LIMIT_* را دارد
 217 |   const vip = isVipEmail(env, p.em);
 218 |   if (!vip && !(await underLimit(env, p.sub, bucket, request))) {
 219 |     console.warn(`[LIMIT] daily_limit user=${p.sub} bucket=${bucket}`);
 220 |     if (!enforce) { console.log("auth(log): over limit", bucket); return null; }
 221 |     return jsonResp({ error: "daily limit reached, try again tomorrow", code: "daily_limit", bucket }, 429, cors);
 222 |   }
 223 |   // 💎 سقفِ «کل عمر» برای هر بخشِ نسخه‌ی رایگان (۴۰۲ اگر تمام شده)
 224 |   const gated = await featureGate(request, env, url, p, cors);
 225 |   if (gated) {
 226 |     if (!enforce) { console.log("auth(log): free limit", url.pathname); return null; }
 227 |     return gated;
 228 |   }
 229 |   return null;
 230 | }
```

### توضیح
- خط 201 تا 209: حالت احراز (`on`، `log` فقط ثبت، `off`) و بودن کلید امضا.
- خط 210 تا 214: توکن سرخط `X-App-Token` را بررسی کن؛ نامعتبر = 401.
- خط 215 تا 222: سقف روزانه؛ VIP استثناست.
- خط 223 تا 230: سقف نسخه‌ی رایگان؛ اگر همه رد شد `null`.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/HTTP/Status
