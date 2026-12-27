# 📘 درس 32: بک‌اند — ورود کاربر

## در پروژه چه می‌کند؟
بعد از ورود با گوگل یا ایمیل، اپ توکن ورود را می‌دهد و توکن مخصوص سرور شما را می‌گیرد.

## اصطلاحات از صفر
- **توکن:** کارت عبور دیجیتال.
- **header:** اطلاعات همراه درخواست. `Bearer X` یعنی «دارنده‌ی X هستم».
- **regex** مثل `/^Bearer\s+(.+)$/`: الگوی جستجو در متن.

## کد پروژه
📍 `src/auth.js` — خط 158 تا 198
```js
 158 | export async function handleSession(request, env, cors) {
 159 |   if (!env.SESSION_SECRET || !env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) {
 160 |     return jsonResp({ error: "auth is not configured on the server" }, 500, cors);
 161 |   }
 162 |   const m = /^Bearer\s+(.+)$/i.exec(request.headers.get("Authorization") || "");
 163 |   if (!m) return jsonResp({ error: "login required" }, 401, cors);
 164 |   let user = null;
 165 |   try { user = await verifySupabaseUser(env, m[1]); } catch (e) { console.log("session: verify error", String(e)); }
 166 |   if (!user) return jsonResp({ error: "invalid login" }, 401, cors);
 167 |   // 🔒 ایمیلِ تأییدنشده نباید VIP/Pro بدهد (کسی با ایمیلِ VIP ثبت‌نام کند). گوگل همیشه تأییدشده است.
 168 |   const verified = !!(user.email_confirmed_at || user.confirmed_at) ||
 169 |     String(user.app_metadata?.provider || "").toLowerCase() === "google";
 170 |   const email = verified ? user.email : "";
 171 |   if (!verified && user.email) console.warn("[SECURITY] session: unverified email, VIP/Pro by email disabled", user.id);
 172 |   // 🔒 دستگاه: اپ‌های جدید X-Device-Id می‌فرستند؛ بدونِ آن = اپِ قدیمی (Legacy)
 173 |   const deviceId = cleanDeviceId(request.headers.get("X-Device-Id"));
 174 |   let evicted = [];
 175 |   let suspicious = [];
 176 |   if (deviceId) {
 177 |     const reg = await registerDevice(env, user.id, email, deviceId, {
 178 |       type: request.headers.get("X-Device-Type"),
 179 |       model: request.headers.get("X-Device-Model"),
 180 |     });
 181 |     if (reg.revoked) {
 182 |       // این دستگاه قبلاً خارج شده؛ باید دوباره لاگین کند (با شناسه‌ی تازه)
 183 |       return jsonResp({ error: "device signed out", code: "device_revoked" }, 401, cors);
 184 |     }
 185 |     if (reg.blocked) {
 186 |       // 🔒 حسابِ Pro روی دستگاهِ دیگری فعال است: ورودِ دستگاهِ جدید رد می‌شود
 187 |       return jsonResp({ error: "sign out of your other device first", code: "device_limit" }, 409, cors);
 188 |     }
 189 |     evicted = reg.evicted;
 190 |     suspicious = reg.suspicious;
 191 |   } else if (deviceMode(env) === "on" && !legacyAllowed(env)) {
 192 |     return jsonResp({ error: "please update the app", code: "update_required" }, 426, cors);
 193 |   }
 194 |   const { token, exp } = await issueSessionToken(env, user.id, email, deviceId);
 195 |   let pro = false;
 196 |   try { pro = await isPro(env, user.id, email); } catch { /* ignore */ }
 197 |   return jsonResp({ token, exp, pro, suspicious }, 200, cors);
 198 | }
```

### توضیح
- خط 159 تا 161: تنظیمات سرور کامل است؟
- خط 162 تا 166: توکن را از سرخط بردار و از Supabase بپرس معتبر است.
- خط 167 تا 171: فقط ایمیل تأییدشده حساب می‌شود.
- خط 172 تا 193: دستگاه ثبت می‌شود؛ دستگاه خارج‌شده یا دوم رد می‌شود.
- خط 194 تا آخر: توکن تازه بساز و همراه وضعیت Pro برگردان.

## منابع رسمی
- https://supabase.com/docs/guides/auth/jwts
