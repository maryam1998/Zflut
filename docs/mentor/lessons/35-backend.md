# 📘 درس 35: بک‌اند — دیتابیس D1

## در پروژه چه می‌کند؟
آمار در دیتابیس ذخیره و شمرده می‌شود.

## اصطلاحات از صفر
- **دیتابیس:** انبار منظم داده در جدول‌ها. **SQL:** زبان حرف زدن با آن.
- **prepare + bind:** دستور و مقدارها جدا داده می‌شوند تا کسی دستور جعلی تزریق نکند.
- **batch:** چند دستور با هم.

## کد پروژه
📍 `src/events.js` — خط 163 تا 171
```js
 163 |   try {
 164 |     await ensureEventTables(env);
 165 |     // سقفِ محافظتیِ روزانه برای هر کاربر
 166 |     const day = dayOf(now);
 167 |     const c = await env.TR_DB.prepare("SELECT COALESCE(SUM(n),0) AS n FROM usage_user_daily WHERE day = ?1 AND user_id = ?2")
 168 |       .bind(day, await anonId(env, String(sess.sub))).first();
 169 |     if (c && Number(c.n) >= MAX_PER_USER_DAY) return json({ ok: true, n: 0, capped: true });
 170 |     const n = await writeEvents(env, String(sess.sub), events);
 171 |     return json({ ok: true, n });
```

### توضیح
- خط ۱۶۴: اگر جدول‌ها نیستند بساز.
- خط ۱۶۷ و ۱۶۸: جمع استفاده‌ی امروز این کاربر را بخوان؛ `?1` و `?2` جای مقدارها هستند.
- خط ۱۶۹: سقف حفاظتی.
- خط ۱۷۰ و ۱۷۱: بنویس و تعداد را برگردان.

## کد پروژه
📍 `src/events.js` — خط 86 تا 101
```js
  86 |   const res = await env.TR_DB.batch(good.map((e) => ins.bind(e.ev.split(String(userId)).join(uid), today)));
  87 |   const agg = new Map();
  88 |   good.forEach((e, i) => {
  89 |     if (!(res[i] && res[i].meta && res[i].meta.changes)) return;
  90 |     const k = dayOf(e.ts) + "|" + e.feature;
  91 |     const a = agg.get(k) || { day: dayOf(e.ts), feature: e.feature, n: 0 };
  92 |     a.n += 1;
  93 |     agg.set(k, a);
  94 |   });
  95 |   if (!agg.size) return 0;
  96 |   const up = env.TR_DB.prepare(
  97 |     "INSERT INTO usage_user_daily (day, feature, user_id, n, ok_n) VALUES (?1,?2,?3,?4,?4) " +
  98 |       "ON CONFLICT(day, feature, user_id) DO UPDATE SET n = n + ?4, ok_n = ok_n + ?4"
  99 |   );
 100 |   await env.TR_DB.batch([...agg.values()].map((a) => up.bind(a.day, a.feature, uid, a.n)));
 101 |   return [...agg.values()].reduce((s, a) => s + a.n, 0);
```

### توضیح
- خط ۸۶: شناسه‌ی رویدادها را ثبت کن (تکراری نادیده گرفته می‌شود).
- خط ۸۷ تا ۹۴: رویدادهای تازه را بر اساس «روز و بخش» جمع بزن.
- خط ۹۶ تا ۹۹: اگر سطر هست عدد را زیاد کن، وگرنه بساز.
- خط ۱۰۰ و ۱۰۱: همه را بنویس؛ `reduce` جمع کل را حساب می‌کند.

## منابع رسمی
- https://developers.cloudflare.com/d1/worker-api/prepared-statements/
