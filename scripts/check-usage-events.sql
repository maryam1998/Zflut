-- ✅ بررسیِ ثبتِ رویدادها و مصرفِ AI (مرحله‌ی ۲ پنل)
-- اجرا:  npx wrangler d1 execute phrasebook-tr-cache --remote --file=scripts/check-usage-events.sql
-- اگر «no such table» دیدی یعنی هنوز هیچ درخواستی بعد از deploy نیامده؛ چند تب را در اپ باز کن و دوباره اجرا کن.

-- 1) تاریخِ شروعِ ثبتِ رویدادها (آمارِ قبل از این تاریخ وجود ندارد)
SELECT k, v FROM usage_meta WHERE k = 'events_started';

-- 2) ۲۰ رویدادِ آخر (feature: نامِ بخش، op: نوعِ عملیات، ok: ۱=موفق ۰=ناموفق، src: app یا server)
SELECT datetime(ts/1000,'unixepoch') AS time_utc, substr(user_id,1,8) AS user, feature, op, ok, src
FROM usage_events ORDER BY ts DESC LIMIT 20;

-- 3) شمارشِ امروز به تفکیکِ بخش (تعدادِ استفاده + کاربرانِ منحصربه‌فرد)
SELECT feature, SUM(n) AS uses, SUM(ok_n) AS ok_uses, COUNT(DISTINCT user_id) AS users
FROM usage_user_daily WHERE day = date('now') GROUP BY feature ORDER BY uses DESC;

-- 4) تستِ «بدونِ ثبتِ تکراری»: این دو عدد باید برای هر بخش برابر باشند (ستونِ diff باید ۰ باشد)
SELECT a.feature, a.uses AS aggregated, COALESCE(r.raw,0) AS raw_events, a.uses - COALESCE(r.raw,0) AS diff
FROM (SELECT feature, SUM(n) AS uses FROM usage_user_daily WHERE day = date('now') GROUP BY feature) a
LEFT JOIN (SELECT feature, COUNT(*) AS raw FROM usage_events WHERE day = date('now') GROUP BY feature) r
  ON r.feature = a.feature;

-- 5) ۲۰ درخواستِ آخرِ AI (provider/model/توکن/هزینه‌ی تخمینیِ دلار/زمانِ پاسخِ میلی‌ثانیه/کش/موفق)
SELECT datetime(ts/1000,'unixepoch') AS time_utc, substr(user_id,1,8) AS user, feature, provider, model,
       cached, ok, in_tok, out_tok, round(cost_micro/1000000.0,6) AS usd, ms
FROM ai_request_log ORDER BY ts DESC LIMIT 20;

-- 6) خلاصه‌ی امروزِ AI به تفکیکِ بخش
SELECT feature, COUNT(*) AS requests, SUM(cached) AS from_cache, SUM(1-ok) AS failed,
       SUM(in_tok) AS in_tok, SUM(out_tok) AS out_tok, round(SUM(cost_micro)/1000000.0,6) AS usd
FROM ai_request_log WHERE day = date('now') GROUP BY feature ORDER BY requests DESC;
