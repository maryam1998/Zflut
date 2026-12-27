# 📘 درس 34: بک‌اند — دریافت و بررسی ورودی

## در پروژه چه می‌کند؟
اپ آمار «چه بخشی استفاده شد» را دسته‌ای می‌فرستد. سرور به هیچ ورودی اعتماد نمی‌کند.

## اصطلاحات از صفر
- **body:** محتوای اصلی درخواست.
- **حلقه `for`:** برای هر عضو فهرست تکرار کن. **continue:** این یکی را رد کن.
- **Set:** فهرست بدون تکرار.

## کد پروژه
📍 `src/events.js` — خط 123 تا 152
```js
 123 | export async function handleEvents(request, env, cors) {
 124 |   const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...cors } });
 125 |   const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
 126 |   if (!sess || !sess.sub) return json({ error: "login required" }, 401);
 127 |   if (!env.TR_DB) return json({ ok: true, n: 0 }); // بدونِ دیتابیس: بی‌صدا نادیده
 128 |   let body = {};
 129 |   try { body = await request.json(); } catch { return json({ error: "bad json" }, 400); }
 130 |   const raw = Array.isArray(body.events) ? body.events.slice(0, MAX_BATCH) : [];
 131 |   const now = Date.now();
 132 |   const events = [];
 133 |   const seen = new Set();
 134 |   const conv = []; // 💬 نوبت/پاسخِ مکالمه → جدول‌های جدا (نه usage_events / محبوبیت)
 135 |   for (const e of raw) {
 136 |     if (!e || typeof e !== "object") continue;
 137 |     if (e.op === "conv") {
 138 |       const c = parseConvEvent(e, now);
 139 |       if (c) conv.push(c);
 140 |       continue;
 141 |     }
 142 |     const id = String(e.id || "").slice(0, 40);
 143 |     const feature = String(e.f || "").toLowerCase();
 144 |     const op = String(e.op || "use").toLowerCase();
 145 |     if (!/^[A-Za-z0-9_-]{8,40}$/.test(id) || !FEATURE_RE.test(feature) || !OP_RE.test(op)) continue;
 146 |     if (seen.has(id)) continue;
 147 |     seen.add(id);
 148 |     let ts = Number(e.t);
 149 |     // ساعتِ گوشی غلط/دستکاری‌شده: فقط تا ±۲ روز پذیرفته می‌شود، وگرنه زمانِ سرور
 150 |     if (!Number.isFinite(ts) || Math.abs(ts - now) > 2 * 86400000) ts = now;
 151 |     events.push({ ev: "a:" + sess.sub + ":" + id, feature, op, ok: e.ok !== false && e.ok !== 0, ts });
 152 |   }
```

### توضیح
- خط ۱۲۴: تابع کوچک ساخت پاسخ.
- خط ۱۲۵ و ۱۲۶: بدون ورود = 401.
- خط ۱۲۸ و ۱۲۹: بدنه را بخوان؛ خراب بود = 400.
- خط ۱۳۰: تعداد را محدود کن.
- خط ۱۳۵ تا ۱۴۱: برای هر رویداد؛ مکالمه‌ها جدا جمع می‌شوند.
- خط ۱۴۲ تا ۱۴۷: پاک‌سازی، بررسی قالب و حذف تکراری.
- خط ۱۴۸ تا ۱۵۱: ساعت غلط گوشی را اصلاح و رویداد را اضافه کن.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Loops_and_iteration
