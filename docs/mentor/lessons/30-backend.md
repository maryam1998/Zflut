# 📘 درس 30: بک‌اند — کار زمان‌بندی‌شده

## در پروژه چه می‌کند؟
سرور هر روز و هر هفته داده‌های قدیمی را خودکار پاک می‌کند.

## اصطلاحات از صفر
- **cron:** ساعت‌بندی اجرای خودکار. `30 2 * * *` یعنی هر روز ۰۲:۳۰ UTC.
- **try/catch:** امتحان کن؛ اگر خطا شد، بگیر.
- **ctx.waitUntil:** تا تمام شدن این کار، سرور را نبند.

## کد پروژه
📍 `src/index.js` — خط 39 تا 59
```js
  39 |   async scheduled(event, env, ctx) {
  40 |     if (!env.TR_DB) return;
  41 |     // 🧾 روزانه: فقط پاک‌سازیِ لاگِ AI (با تستِ سلامت). پاک‌سازیِ کش مثل قبل هفتگی.
  42 |     if (event.cron === "30 2 * * *") {
  43 |       ctx.waitUntil(purgeAiLogs(env).catch((e) => console.error("[ai purge]", e && e.message)));
  44 |       ctx.waitUntil(purgeConvRows(env).catch((e) => console.error("[conv purge]", e && e.message)));
  45 |       return;
  46 |     }
  47 |     ctx.waitUntil(
  48 |       (async () => {
  49 |         try {
  50 |           await genCacheInit(env);
  51 |           await env.TR_DB.prepare("DELETE FROM gen_cache WHERE created < ?1 AND (provider IS NULL OR provider != 'user')")
  52 |             .bind(Date.now() - GEN_CACHE_PURGE_MS)
  53 |             .run();
  54 |         } catch (e) {
  55 |           console.error("[gen_cache purge]", e && e.message);
  56 |         }
  57 |       })()
  58 |     );
  59 |   },
```

### توضیح
- خط ۴۰: اگر دیتابیس وصل نیست، برگرد. `!` یعنی «نه».
- خط ۴۲ تا ۴۶: در اجرای روزانه، لاگ هوش مصنوعی و ردیف‌های مکالمه پاک می‌شوند.
- خط ۴۷ تا ۵۸: اجرای هفتگی، ردیف‌های قدیمی کش را پاک می‌کند. `await` یعنی صبر کن تا دیتابیس تمام کند.

## منابع رسمی
- https://developers.cloudflare.com/workers/configuration/cron-triggers/
