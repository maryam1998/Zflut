# 📘 درس 37: بک‌اند — زنجیره‌ی هوش مصنوعی

## در پروژه چه می‌کند؟
اگر یک سرویس خراب یا کند بود، سرور بعدی را امتحان می‌کند.

## اصطلاحات از صفر
- **fallback:** جایگزین هنگام خطا.
- **timeout:** حداکثر زمان انتظار.
- **throw:** خطا بده تا `catch` بگیرد.

## کد پروژه
📍 `src/index.js` — خط 383 تا 398
```js
 383 |         const perProviderMs = Math.min(45000, 4000 + capped * 10);
 384 |         // 📄 رفرشِ ترجمه‌ی PDF/SRT: هرگز DeepSeek یا سرویسِ پولی (حتی اگر در پنل نوشته شده باشد)
 385 |         const noPaid = body.free_only === true ? sec.chain.filter((p) => !PAID_PROVIDERS.includes(p)) : null;
 386 |         const genChain = !noPaid ? sec.chain : noPaid.length ? noPaid : getFreeChainFor(env, feat, freeOnly);
 387 |         for (const provider of genChain) {
 388 |           try {
 389 |             const raw = await withTimeout(callProvider(provider, prompt, capped, sec.env), perProviderMs, provider);
 390 |             // خروجیِ «فکرکردن»/«گارد (User Safety: safe)»/پرامپتِ برگشتی جواب نیست؛
 391 |             // به‌جای فرستادنش به اپ، همین‌جا رد می‌شود و پرووایدرِ بعدی امتحان می‌شود.
 392 |             const text = sanitizeAiText(raw);
 393 |             const bad = badAiOutputReason(text, prompt);
 394 |             if (bad) throw new Error(`unusable output (${bad})`);
 395 |             // خروجیِ مدلِ رایگان در کشِ مشترکِ همه‌ی کاربرها نوشته نمی‌شود (کیفیتِ کمتر نباید به بقیه برسد)
 396 |             if (cacheKey && !degraded) ctx.waitUntil(genCachePut(env, cacheKey, text, provider));
 397 |             ctx.waitUntil(recordUsage(env, request, { feature: "other", provider, cached: false, prompt, text, ms: Date.now() - genT0 }));
 398 |             if (storySlot) storySlot.done = true; // ساخت موفق بود؛ از سقفِ روزانه کم نمی‌شود
```

### توضیح
- خط ۳۸۳: مهلت هر سرویس بر اساس طول جواب، حداکثر ۴۵ ثانیه.
- خط ۳۸۵ و ۳۸۶: در حالت رایگان، سرویس‌های پولی حذف می‌شوند.
- خط ۳۸۷ تا ۳۸۹: تک‌تک امتحان کن.
- خط ۳۹۲ تا ۳۹۴: جواب بی‌کیفیت = خطا، برو بعدی.
- خط ۳۹۶ و ۳۹۷: در کش بنویس و مصرف را ثبت کن، پشت صحنه.

## منابع رسمی
- https://developers.cloudflare.com/workers/runtime-apis/context/
