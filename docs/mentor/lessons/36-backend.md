# 📘 درس 36: بک‌اند — ترجمه و کش

## در پروژه چه می‌کند؟
وقتی کاربر متنی را لمس می‌کند، این تابع ترجمه‌اش را آماده می‌کند.

## اصطلاحات از صفر
- **اعتبارسنجی:** بررسی درستی ورودی.
- **کش:** جواب ذخیره‌شده تا دوباره هزینه ندهیم.
- **`?.` و `??`:** «اگر وجود داشت» و «اگر خالی بود».

## کد پروژه
📍 `src/index.js` — خط 514 تا 545
```js
 514 | async function handleTranslateText(request, env, ctx) {
 515 |   let body;
 516 |   try {
 517 |     body = await request.json();
 518 |   } catch {
 519 |     return json({ error: "Invalid JSON body" }, 400);
 520 |   }
 521 |   const text = String(body?.text ?? "").trim();
 522 |   const target = String(body?.target_lang_code ?? "").toLowerCase();
 523 |   const source = String(body?.source_lang_code ?? "auto").toLowerCase() || "auto";
 524 |   const native = nativeLang(body); // زبانِ بومیِ کاربر (اختیاری) — برای نمایش‌ندادنِ رومی‌سازیِ زبانِ خودش
 525 |   if (!text) return json({ error: "text is required" }, 400);
 526 |   if (text.length > 300) return json({ error: "text too long" }, 400);
 527 |   // 🕵️ پیش‌نویسِ مشکوکِ رایگان (ML Kit/مترجمِ آنلاین) از اپ: اگر باشد، AI «بازبینی/اصلاح» می‌کند نه ترجمه از صفر
 528 |   const draft = String(body?.draft ?? "").trim().slice(0, 600);
 529 |   if (!TT_LANGS[target]) return json({ error: "unsupported target language" }, 400);
 530 |   if (source !== "auto" && !TT_LANGS[source]) return json({ error: "unsupported source language" }, 400);
 531 | 
 532 |   const cacheKey = await trCacheKey(env, source, target, text);
 533 |   const level = parseLevel(body?.level);
 534 |   const context = cleanCtx(body?.context);
 535 |   const nextLine = cleanCtx(body?.next);
 536 |   // 🔁 ↻ کاربر: ترجمه‌ی ردشده (reject) را به مدل می‌گوییم و کش را دور می‌زنیم. سقفِ بازتولید برای هر متن (TR_REJECT_MAX در ۲۴ ساعت،
 537 |   //    برای همه‌ی کاربرها) تا هزینه بالا نرود؛ بعد از سقف همان ترجمه‌ی کش برمی‌گردد (confirmed). نتیجه‌ی تازه جای ردیفِ قدیمیِ کش می‌نشیند.
 538 |   const reject = String(body?.reject ?? "").trim().slice(0, 600);
 539 |   if (reject) {
 540 |     const cur = await genCacheGet(env, cacheKey);
 541 |     if (cur && cur.trim() !== reject) {
 542 |       // کسی قبلاً اصلاحش کرده؛ همان را بده (بدونِ AI)
 543 |       return json({ text: cur, provider: "cache", cached: true, ...(await romanField(env, target, native, cur)) });
 544 |     }
 545 |     if (cur && !(await rejectBudget(env, cacheKey))) {
```

### توضیح
- خط ۵۱۵ تا ۵۲۰: بدنه را بخوان؛ خراب = 400.
- خط ۵۲۱ تا ۵۲۴: متن و زبان مبدأ و مقصد.
- خط ۵۲۵ تا ۵۳۰: متن خالی، خیلی بلند یا زبان ناشناخته رد می‌شود.
- خط ۵۳۲ تا ۵۳۵: کلید کش و اطلاعات کمکی.
- خط ۵۳۸ تا ۵۴۵: اگر کاربر «دوباره ترجمه کن» زد و اصلاح‌شده‌ای در کش هست، همان را بده.

## منابع رسمی
- https://developers.cloudflare.com/d1/
