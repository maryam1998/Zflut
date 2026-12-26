// ---------------------------------------------------------------------------
// سهمیه‌ی «کل عمر» برای کاربرانِ رایگان + تشخیصِ کاربرِ Pro / VIP
//
// • هر بخش (feature) برای هر کاربر یک شمارنده‌ی دائمی در D1 دارد (جدول feature_usage) —
//   با پاک‌کردنِ اپ یا نصبِ دوباره ریست نمی‌شود، چون به user_id حساب گوگل وصل است.
// • وقتی شمارنده به سقف برسد: HTTP 402 + پیامِ فارسی.
// • Pro = (۱) ایمیل در VIP_EMAILS (Secret در Cloudflare)  یا  (۲) ردیفِ plan='pro' در جدول entitlements.
//   Pro/VIP بدونِ محدودیت است.
//
// Vars اختیاری (Secret در Cloudflare):
//   FREE_LIMIT            = "2"            سقفِ پیش‌فرضِ هر بخش
//   FREE_LIMIT_<FEATURE>  = "5"            سقفِ اختصاصیِ یک بخش (مثلاً FREE_LIMIT_STORY)
//   VIP_EMAILS            = "a@gmail.com, b@gmail.com"
//   PRO_EMAILS            = "c@gmail.com"   (Secret) Pro معمولی با محدودیت‌های Pro؛ VIP معاف از همه‌چیز است
//   DAILY_<FEATURE>       = "30"           سقفِ روزانه‌ی هر بخش — پیش‌فرض فقط برای کاربرِ رایگان
//   DAILY_APPLY_TO_PRO    = "1"            (اختیاری) سقفِ روزانه‌ی بالا برای Pro هم اعمال شود (VIP همیشه معاف)
//   PRO_DAILY_TRANSLATE   = "600"          سقفِ روزانه‌ی ترجمه‌ی کش‌نشده برای Pro (رایگان: DAILY_TRANSLATE؛ VIP: نامحدود)
//
// سیاستِ «کل عمر» (برای کاربرِ رایگان): جدول‌های feature_usage و feature_session کلیدشان
// (user_id, feature) است، بدونِ تاریخ ← یعنی FREE_LIMIT_VIDEOCALL = تعدادِ جلسه در «کل عمر».
// بعد از تمام‌شدنِ آن، جلسه‌ی تازه هیچ‌وقت مجاز نیست (۴۰۲)، چه ۳۰ دقیقه بگذرد چه یک ماه.
// سقفِ روزانه (feature_daily) جداست و کلیدش (user_id, feature, day) است.
// ---------------------------------------------------------------------------

import { markD1Error } from "./d1_state.js";

/**
 * window = دقیقه. 0 → هر درخواست/شروع یک بار حساب می‌شود.
 * window > 0 → «یک نشست»: تا وقتی بینِ درخواست‌ها کمتر از این فاصله باشد، همان یک بار حساب می‌شود
 * (برای چت/تماس/زیرنویس که یک استفاده چندین درخواست دارد).
 */
export const FEATURES = {
  example:   { window: 0 },   // مثال‌ساز (AI)
  grammar:   { window: 0 },   // گرامر (AI)
  story:     { window: 0 },   // داستان‌ساز (AI)
  chat:      { window: 30 },  // چت (AI)
  videocall: { window: 30 },  // ویدیوکال AI
  live:      { window: 0 },   // ترجمه‌ی زنده (هر بار شروع)
  magnifier: { window: 0 },   // ذره‌بین (هر بار شروع)
  ytsub:     { window: 60 },  // ترجمه‌ی یوتیوب (نشست)
  import:    { window: 0 },   // ایمپورتِ تبِ داستان‌ساز (PDF/عکس/SRT/لینک/متن) — هر بار شروع
};

// مسیرهایی که خودشان مشخص می‌کنند کدام بخش‌اند (بدونِ هدر؛ برای بخشِ بومیِ اندروید)
const PATH_FEATURE = {
  "/api/youtube-captions": "ytsub",
  "/api/translate-subtitles": "ytsub",
  "/api/youtube-resolve": "ytsub",
};

// 🆓 بخش‌هایی که سقفِ «کل عمر» ندارند (رایگانِ همیشگی)؛ فقط سقفِ روزانه‌ی سرور روشان اعمال می‌شود.
const LIFETIME_EXEMPT = new Set(); // ytsub دیگر معاف نیست: FREE_LIMIT_YTSUB (کل عمر)

// ▶️ ویدیوهای انتخاب‌شده‌ی مدیر («پیشنهاد برای شما»): رایگان فقط برای همین‌ها اجازه‌ی زیرنویس/ترجمه دارد.
//    /api/youtube-captions آی‌دی ویدیو را دارد → اگر ویدیو انتخابِ مدیر باشد، یک «مجوزِ ۳ ساعته» برای کاربر ثبت می‌شود؛
//    /api/translate-subtitles آی‌دی ندارد → با داشتنِ مجوزِ معتبر اجازه می‌گیرد. بقیه‌ی ویدیوها همان قفلِ Pro (۴۰۲).
async function isFeaturedVideo(env, videoId) {
  if (!env.TR_DB || !/^[A-Za-z0-9_-]{5,32}$/.test(videoId || "")) return false;
  try {
    const r = await env.TR_DB.prepare(
      "SELECT 1 AS x FROM community_items WHERE kind = 'youtube' AND home_rank > 0 AND status = 'ok' " +
        "AND admin_hidden = 0 AND visibility = 'public' AND audience IN ('all','free') AND body LIKE ?1 LIMIT 1"
    ).bind(`%${videoId}%`).first();
    return !!r;
  } catch {
    return false; // جدولِ community هنوز ساخته نشده
  }
}

const GRANT_MS = 3 * 3600 * 1000;
async function ytsubFeaturedAllowed(env, userId, url) {
  if (!env.TR_DB) return false;
  try {
    await env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS ytsub_grant (user_id TEXT NOT NULL, video_id TEXT NOT NULL, exp INTEGER NOT NULL, PRIMARY KEY (user_id, video_id))"
    ).run();
    const now = Date.now();
    if (url.pathname === "/api/youtube-captions") {
      const vid = (url.searchParams.get("videoId") || "").trim();
      if (!(await isFeaturedVideo(env, vid))) return false;
      await env.TR_DB.prepare(
        "INSERT INTO ytsub_grant (user_id, video_id, exp) VALUES (?1, ?2, ?3) ON CONFLICT(user_id, video_id) DO UPDATE SET exp = ?3"
      ).bind(userId, vid, now + GRANT_MS).run();
      if (Math.random() < 0.02) await env.TR_DB.prepare("DELETE FROM ytsub_grant WHERE exp < ?1").bind(now).run();
      return true;
    }
    if (url.pathname === "/api/translate-subtitles") {
      const r = await env.TR_DB.prepare("SELECT 1 AS x FROM ytsub_grant WHERE user_id = ?1 AND exp > ?2 LIMIT 1")
        .bind(userId, now).first();
      return !!r;
    }
  } catch (e) {
    console.error("ytsubFeaturedAllowed error", String(e));
  }
  return false;
}

const MSG_FA = "سقف استفاده‌ی رایگان از این بخش تمام شده. برای استفاده‌ی نامحدود، نسخه‌ی Pro را بخرید.";

function jsonResp(data, status, cors) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...cors },
  });
}

export function limitOf(env, feature) {
  for (const k of [`FREE_LIMIT_${feature.toUpperCase()}`, "FREE_LIMIT"]) {
    const v = Number(env[k]);
    if (Number.isFinite(v) && v >= 0 && env[k] !== undefined && env[k] !== "") return Math.floor(v);
  }
  return 2;
}

function limitResponse(feature, limit, cors) {
  return jsonResp({ error: MSG_FA, code: "free_limit", feature, limit }, 402, cors);
}

// ───────────── ایمیل / VIP ─────────────
export function normEmail(e) {
  const s = String(e || "").trim().toLowerCase();
  const at = s.lastIndexOf("@");
  if (at < 1) return s;
  const local = s.slice(0, at), dom = s.slice(at + 1);
  if (dom === "gmail.com" || dom === "googlemail.com") {
    // جیمیل نقطه و بعد از + را نادیده می‌گیرد
    return local.split("+")[0].replace(/\./g, "") + "@gmail.com";
  }
  return s;
}

// 🛠️ مدیر = ایمیل‌های زیر + ADMIN_PANEL_EMAILS. مدیر مثلِ VIP بدونِ سقف است (به‌علاوه‌ی سقفِ داستان و دستگاه).
const BUILTIN_ADMIN_EMAILS = ["maryam.s.sharifiyan@gmail.com"];
export function isAdminEmail(env, email) {
  if (!email) return false;
  return [...BUILTIN_ADMIN_EMAILS, ...String(env.ADMIN_PANEL_EMAILS || "").split(/[,\s;]+/)]
    .map(normEmail)
    .filter(Boolean)
    .includes(normEmail(email));
}

export function isVipEmail(env, email) {
  if (!email) return false;
  if (isAdminEmail(env, email)) return true;
  const want = normEmail(email);
  return String(env.VIP_EMAILS || "")
    .split(/[,\s;]+/)
    .map(normEmail)
    .filter(Boolean)
    .includes(want);
}

/** 💎 ایمیل‌های «Pro معمولی» (با همه‌ی محدودیت‌های Pro، بدونِ معافیتِ VIP). Secret: PRO_EMAILS = "a@gmail.com, b@gmail.com".
 *  فقط ادمینِ Cloudflare می‌تواند این لیست را عوض کند؛ هیچ مسیری در Worker برایش وجود ندارد (با curl قابلِ افزودن نیست).
 *  اگر ایمیلی هم در VIP_EMAILS باشد VIP مقدم است. */
export function isProEmail(env, email) {
  if (!email) return false;
  const want = normEmail(email);
  return String(env.PRO_EMAILS || "")
    .split(/[,\s;]+/)
    .map(normEmail)
    .filter(Boolean)
    .includes(want);
}

// ───────────── جدول‌ها ─────────────
let tablesReady = false;
export async function ensureTables(env) {
  if (tablesReady) return;
  await env.TR_DB.batch([
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS feature_usage (" +
        "user_id TEXT NOT NULL, feature TEXT NOT NULL, n INTEGER NOT NULL DEFAULT 0, " +
        "last_at INTEGER NOT NULL DEFAULT 0, last_use TEXT NOT NULL DEFAULT '', " +
        "PRIMARY KEY (user_id, feature))"
    ),
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS entitlements (" +
        "user_id TEXT PRIMARY KEY, plan TEXT NOT NULL, pro_until INTEGER, " +
        "source TEXT, note TEXT, updated INTEGER NOT NULL DEFAULT 0)"
    ),
  ]);
  await env.TR_DB.batch([
    // 📅 سقفِ روزانه‌ی هر بخش — سمتِ سرور (identity, feature, day, count)
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS feature_daily (" +
        "user_id TEXT NOT NULL, feature TEXT NOT NULL, day TEXT NOT NULL, n INTEGER NOT NULL DEFAULT 0, " +
        "last_at INTEGER NOT NULL DEFAULT 0, last_use TEXT NOT NULL DEFAULT '', " +
        "PRIMARY KEY (user_id, feature, day))"
    ),
    // 🔁 شناسه‌ی «استفاده» (X-Use-Id) برای تشخیصِ retry — تعدادِ retryِ رایگان محدود و زمان‌دار است
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS use_log (k TEXT PRIMARY KEY, ph TEXT NOT NULL DEFAULT '', n INTEGER NOT NULL, t INTEGER NOT NULL)"
    ),
    // ⏱️ شروعِ نشستِ رایگانِ تماس (برای محدودیتِ طولِ جلسه)
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS feature_session (" +
        "user_id TEXT NOT NULL, feature TEXT NOT NULL, start_at INTEGER NOT NULL, " +
        "PRIMARY KEY (user_id, feature))"
    ),
  ]);
  tablesReady = true;
}

// ───────────── Pro؟ ─────────────
const proCache = new Map(); // userId → {pro, t}
/** بعد از تغییرِ entitlements (مثلاً خریدِ موفق) کشِ ۶۰ثانیه‌ایِ Pro پاک می‌شود. */
export function forgetPro(userId) { proCache.delete(userId); }

export async function isPro(env, userId, email) {
  if (isVipEmail(env, email)) return true;
  if (isProEmail(env, email)) return true;
  if (!env.TR_DB) return false;
  const hit = proCache.get(userId);
  if (hit && Date.now() - hit.t < 60000) return hit.pro;
  let pro = false;
  try {
    await ensureTables(env);
    const row = await env.TR_DB.prepare(
      "SELECT plan, pro_until FROM entitlements WHERE user_id = ?1"
    ).bind(userId).first();
    pro = !!row && row.plan === "pro" && (!row.pro_until || row.pro_until > Date.now());
  } catch (e) {
    console.error("[FAIL-OPEN] isPro error", String(e));
  }
  proCache.set(userId, { pro, t: Date.now() });
  return pro;
}

// ───────────── retry (X-Use-Id) ─────────────
// قبلاً هر درخواستی که X-Use-Id آخرین استفاده را تکرار می‌کرد «retry» حساب می‌شد و بی‌نهایت رایگان بود
// (کافی بود با curl همیشه یک id ثابت بفرستند). حالا هر استفاده‌ی شمرده‌شده حداکثر RETRY_FREE_MAX
// تکرارِ رایگان، آن هم فقط تا RETRY_WINDOW_MS بعد از شمارش، دارد؛ بعدش دوباره شمرده می‌شود.
// 🔗 retry فقط وقتی رایگان است که «همان پرامپت» (هش) با همان X-Use-Id بیاید؛ پرامپتِ متفاوت با id تکراری
// یک استفاده‌ی جدید است و شمرده می‌شود. (جوابِ retry هم از کشِ مشترکِ پرامپت در D1 می‌آید، نه AI.)
// (کلاینتِ اپ حداکثر ۲ بار تلاشِ دوباره می‌زند و هر تلاش چند ثانیه فاصله دارد.)
const RETRY_FREE_MAX = 2;
const RETRY_WINDOW_MS = 300000;

function useKey(scope, userId, feature, useId) {
  return `${scope}|${userId}|${feature}|${useId}`;
}

/** true = این درخواست retryِ یک استفاده‌ی قبلاً شمرده‌شده است (اتمیک؛ شمارنده‌ی retry را زیاد می‌کند). */
async function isFreeRetry(env, scope, userId, feature, useId, ph, now) {
  if (!useId) return false;
  const r = await env.TR_DB.prepare(
    "UPDATE use_log SET n = n + 1 WHERE k = ?1 AND ph = ?2 AND t > ?3 AND n <= ?4 RETURNING n"
  ).bind(useKey(scope, userId, feature, useId), ph || "", now - RETRY_WINDOW_MS, RETRY_FREE_MAX).first();
  return !!r;
}

/** بعد از هر «شمارشِ واقعی» صدا زده می‌شود تا retryهای بعدیِ همین id رایگان باشند (محدود). */
async function markUse(env, scope, userId, feature, useId, ph, now) {
  if (!useId) return;
  await env.TR_DB.prepare(
    "INSERT INTO use_log (k, ph, n, t) VALUES (?1, ?2, 1, ?3) ON CONFLICT(k) DO UPDATE SET ph = ?2, n = 1, t = ?3"
  ).bind(useKey(scope, userId, feature, useId), ph || "", now).run();
  if (Math.random() < 0.01) {
    await env.TR_DB.prepare("DELETE FROM use_log WHERE t < ?1").bind(now - 3600000).run();
  }
}

// ───────────── مصرفِ یک بار ─────────────
/** {ok, used, limit}. اگر D1 خراب/نبود → ok (نباید کاربر را الکی قفل کند). */
export async function consume(env, userId, feature, useId, ph = "") {
  const limit = limitOf(env, feature);
  if (!env.TR_DB) return { ok: true, used: 0, limit };
  try {
    // 🔒 سقفِ ۰ = این بخش برای رایگان کاملاً بسته است (فقط Pro)
    if (limit <= 0) return { ok: false, used: 0, limit };
    await ensureTables(env);
    const now = Date.now();
    const win = (FEATURES[feature]?.window || 0) * 60000;
    const row = await env.TR_DB.prepare(
      "SELECT n, last_at, last_use FROM feature_usage WHERE user_id = ?1 AND feature = ?2"
    ).bind(userId, feature).first();

    if (row) {
      // تلاشِ دوباره‌ی همان درخواست (retry) دوباره حساب نمی‌شود
      if (useId && (await isFreeRetry(env, "life", userId, feature, useId, ph, now))) {
        return { ok: true, used: row.n, limit, fresh: false, retry: true };
      }
      // ادامه‌ی همان نشست
      if (win > 0 && row.n > 0 && now - row.last_at < win) {
        await env.TR_DB.prepare(
          "UPDATE feature_usage SET last_at = ?3 WHERE user_id = ?1 AND feature = ?2"
        ).bind(userId, feature, now).run();
        return { ok: true, used: row.n, limit, fresh: false };
      }
    }
    if (limit <= 0) return { ok: false, used: row ? row.n : 0, limit };

    // شمارش اتمیک: فقط اگر هنوز زیر سقف باشد زیاد می‌شود
    const r = await env.TR_DB.prepare(
      "INSERT INTO feature_usage (user_id, feature, n, last_at, last_use) VALUES (?1, ?2, 1, ?3, ?4) " +
        "ON CONFLICT(user_id, feature) DO UPDATE SET n = n + 1, last_at = ?3, last_use = ?4 WHERE n < ?5 " +
        "RETURNING n"
    ).bind(userId, feature, now, useId || "", limit).first();
    if (!r) return { ok: false, used: row ? row.n : limit, limit };
    await markUse(env, "life", userId, feature, useId, ph, now);
    return { ok: true, used: r.n, limit, fresh: true };
  } catch (e) {
    console.error("[FAIL-OPEN] consume error — سقفِ کل‌عمر بی‌صدا خاموش شد", String(e));
    return { ok: true, used: 0, limit, d1Error: true };
  }
}

// فقط این بخش‌ها اجازه دارند با هدرِ X-Feature روی /api/generate بیایند (همه‌ی بخش‌های AI یک مسیر دارند،
// پس تشخیصِ بخش از روی مسیر ممکن نیست). بقیه (ytsub، live، magnifier) هرگز از هدر پذیرفته نمی‌شوند.
const HEADER_FEATURES = {
  "/api/generate": new Set(["example", "grammar", "story", "chat", "videocall"]),
};

/**
 * بخشِ یک درخواست. مسیر حاکم است:
 *  - مسیری که در PATH_FEATURE هست → همان بخش (هدر نادیده گرفته می‌شود)
 *  - مسیری که در HEADER_FEATURES هست → هدر فقط اگر جزو بخش‌های مجازِ همان مسیر باشد
 *  - هر مسیرِ دیگر → null (شمرده نمی‌شود)
 * این‌طور کاربرِ رایگان نمی‌تواند با X-Feature: ytsub (که سقفِ کل‌عمر ندارد) روی /api/generate
 * سقفِ مثال/گرامر/چت را دور بزند، و هدرِ اشتباه روی مسیرِ یوتیوب شمارنده‌ی بخشِ دیگر را مصرف نمی‌کند.
 */
export function featureOf(request, url) {
  const byPath = PATH_FEATURE[url.pathname];
  if (byPath) return byPath;
  const allowed = HEADER_FEATURES[url.pathname];
  if (!allowed) return null;
  const h = (request.headers.get("X-Feature") || "").trim().toLowerCase();
  return allowed.has(h) ? h : null;
}

/** سقفِ روزانه‌ی یک بخش. DAILY_<FEATURE> در wrangler.toml؛ نبود/۰ = بدونِ سقف. */
export function dailyLimitOf(env, feature) {
  const v = Number(env[`DAILY_${feature.toUpperCase()}`]);
  return Number.isFinite(v) && v > 0 ? Math.floor(v) : 0;
}

/** {ok, used, limit}. هر «استفاده‌ی جدید» یک بار حساب می‌شود (retry و ادامه‌ی نشست حساب نمی‌شود). سمتِ سرور و اتمیک. */
export async function consumeDaily(env, userId, feature, useId, ph = "", limitOverride = 0) {
  const limit = limitOverride > 0 ? limitOverride : dailyLimitOf(env, feature);
  if (!limit || !env.TR_DB) return { ok: true, used: 0, limit };
  try {
    await ensureTables(env);
    const now = Date.now();
    const day = new Date(now).toISOString().slice(0, 10);
    const win = (FEATURES[feature]?.window || 0) * 60000;
    const row = await env.TR_DB.prepare(
      "SELECT n, last_at, last_use FROM feature_daily WHERE user_id = ?1 AND feature = ?2 AND day = ?3"
    ).bind(userId, feature, day).first();
    if (row) {
      if (useId && (await isFreeRetry(env, "day", userId, feature, useId, ph, now))) {
        return { ok: true, used: row.n, limit };
      }
      if (win > 0 && row.n > 0 && now - row.last_at < win) {
        await env.TR_DB.prepare(
          "UPDATE feature_daily SET last_at = ?4 WHERE user_id = ?1 AND feature = ?2 AND day = ?3"
        ).bind(userId, feature, day, now).run();
        return { ok: true, used: row.n, limit };
      }
    }
    const r = await env.TR_DB.prepare(
      "INSERT INTO feature_daily (user_id, feature, day, n, last_at, last_use) VALUES (?1, ?2, ?3, 1, ?4, ?5) " +
        "ON CONFLICT(user_id, feature, day) DO UPDATE SET n = n + 1, last_at = ?4, last_use = ?5 WHERE n < ?6 " +
        "RETURNING n"
    ).bind(userId, feature, day, now, useId || "", limit).first();
    if (!r) return { ok: false, used: row ? row.n : limit, limit };
    await markUse(env, "day", userId, feature, useId, ph, now);
    if (Math.random() < 0.01) {
      const old = new Date(now - 7 * 86400000).toISOString().slice(0, 10);
      await env.TR_DB.prepare("DELETE FROM feature_daily WHERE day < ?1").bind(old).run();
    }
    return { ok: true, used: r.n, limit };
  } catch (e) {
    console.error("[FAIL-OPEN] consumeDaily error — سقفِ روزانه بی‌صدا خاموش شد", String(e));
    return { ok: true, used: 0, limit, d1Error: true };
  }
}

/** سقفِ روزانه‌ی اختصاصیِ Pro/VIP برای یک بخش. PRO_DAILY_<FEATURE> در wrangler.toml؛ نبود/۰ = بدونِ سقف. */
export function proDailyLimitOf(env, feature) {
  const v = Number(env[`PRO_DAILY_${feature.toUpperCase()}`]);
  return Number.isFinite(v) && v > 0 ? Math.floor(v) : 0;
}

/**
 * پیش‌فرض: سقفِ روزانه‌ی هر بخش فقط برای کاربرِ رایگان است؛ Pro/VIP فقط سقفِ کلیِ روزانه‌ی auth.js
 * (LIMIT_AI / LIMIT_TTS / LIMIT_MISC) را دارند. با DAILY_APPLY_TO_PRO="1" به Pro/VIP هم اعمال می‌شود.
 */
function dailyAppliesToPro(env) {
  return ["1", "true", "on", "yes"].includes(String(env.DAILY_APPLY_TO_PRO || "").trim().toLowerCase());
}

/**
 * 🌐 سقفِ روزانه برای «درخواست‌های بدونِ بخش» (ترجمه و هر درخواستِ /api/generate بدونِ X-Feature معتبر)
 * و /api/translate-text. فقط وقتی صدا زده می‌شود که کش (D1) جواب نداشته و واقعاً به AI می‌رود؛
 * پس ترجمه‌های کش‌شده هیچ سهمیه‌ای مصرف نمی‌کنند. برای همه‌ی کاربران (رایگان/Pro/VIP).
 * DAILY_TRANSLATE در wrangler.toml؛ نبود/۰ = بدونِ سقف. null = اجازه، وگرنه Response ۴۲۹.
 */
export async function aiMissGate(env, userId, cors, email = "", request = null) {
  // 👑 VIP (ایمیلِ داخلِ VIP_EMAILS): بدونِ سقفِ روزانه‌ی ترجمه
  if (isVipEmail(env, email)) return null;
  // 💎 Pro: سقفِ بالاترِ PRO_DAILY_TRANSLATE (اگر ست باشد)؛ رایگان: DAILY_TRANSLATE
  let override = 0;
  if (await isPro(env, userId, email)) override = proDailyLimitOf(env, "translate");
  const d = await consumeDaily(env, userId, "translate", "", "", override);
  if (d.d1Error) markD1Error(request);
  if (d.ok) return null;
  console.warn(`[LIMIT] daily_feature_limit user=${userId} feature=translate limit=${d.limit}`);
  return dailyResponse("translate", d.limit, cors);
}

// 🙈 کاربرِ Pro که به سقفِ روزانه‌ی یک بخش (مثلاً ۳ داستان) رسیده: پیامِ «محدودیت» نمی‌بیند.
const MSG_PRO_BUSY = "سرور موقتاً شلوغ است. لطفاً کمی بعد دوباره تلاش کنید.";
function proBusyResponse(cors) {
  return jsonResp({ error: MSG_PRO_BUSY, code: "server_busy" }, 503, cors);
}

function dailyResponse(feature, limit, cors) {
  return jsonResp({ error: "daily limit reached, try again tomorrow", code: "daily_feature_limit", feature, limit }, 429, cors);
}

// ⏱️ طولِ جلسه‌ی رایگانِ تماس (ثانیه). FREE_CALL_SECONDS در wrangler.toml؛ ۰/نبود = بدونِ محدودیتِ طول.
const SESSION_LIMITED = new Set(["videocall"]);
function freeSessionSeconds(env) {
  const v = Number(env.FREE_CALL_SECONDS);
  return Number.isFinite(v) && v > 0 ? Math.floor(v) : 0;
}

/** برای کاربرِ رایگان: true = هنوز در سقفِ زمانیِ جلسه. fresh=true یعنی جلسه‌ی تازه شروع شده. */
async function sessionTimeOk(env, userId, feature, fresh, request) {
  const secs = freeSessionSeconds(env);
  if (!secs || !SESSION_LIMITED.has(feature) || !env.TR_DB) return true;
  try {
    await ensureTables(env);
    const now = Date.now();
    if (fresh) {
      await env.TR_DB.prepare(
        "INSERT INTO feature_session (user_id, feature, start_at) VALUES (?1, ?2, ?3) " +
          "ON CONFLICT(user_id, feature) DO UPDATE SET start_at = ?3"
      ).bind(userId, feature, now).run();
      return true;
    }
    const row = await env.TR_DB.prepare(
      "SELECT start_at FROM feature_session WHERE user_id = ?1 AND feature = ?2"
    ).bind(userId, feature).first();
    if (!row) return true;
    return now - row.start_at <= secs * 1000;
  } catch (e) {
    console.error("[FAIL-OPEN] sessionTimeOk error — سقفِ طولِ جلسه خاموش شد", String(e));
    markD1Error(request);
    return true;
  }
}

/**
 * 💬 سقفِ «جمله» در تماسِ رایگان (FREE_CALL_SENTENCES؛ ۰/نبود = بدونِ سقف). هر درخواستِ ویدیوکال = یک نوبت =
 * جمله‌ی کاربر + جوابِ AI = ۲ جمله. با ۶ → سه نوبت؛ نوبتِ چهارم رد می‌شود (حتی اگر ۱۸۰ ثانیه نشده باشد).
 * جلسه‌ی تازه شمارنده را صفر می‌کند. خطای دیتابیس → اجازه (fail-open).
 */
let callSentTableReady = false;
async function callSentencesOk(env, userId, fresh, request) {
  const max = Number(env.FREE_CALL_SENTENCES);
  if (!Number.isFinite(max) || max <= 0 || !env.TR_DB) return true;
  try {
    if (!callSentTableReady) {
      await env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS call_sentences (user_id TEXT PRIMARY KEY, n INTEGER NOT NULL DEFAULT 0, t INTEGER NOT NULL DEFAULT 0)"
      ).run();
      callSentTableReady = true;
    }
    const now = Date.now();
    if (fresh) {
      await env.TR_DB.prepare(
        "INSERT INTO call_sentences (user_id, n, t) VALUES (?1, 0, ?2) ON CONFLICT(user_id) DO UPDATE SET n = 0, t = ?2"
      ).bind(userId, now).run();
    } else {
      await env.TR_DB.prepare("INSERT OR IGNORE INTO call_sentences (user_id, n, t) VALUES (?1, 0, ?2)").bind(userId, now).run();
    }
    const r = await env.TR_DB.prepare(
      "UPDATE call_sentences SET n = n + 2, t = ?3 WHERE user_id = ?1 AND n + 2 <= ?2 RETURNING n"
    ).bind(userId, Math.floor(max), now).first();
    return !!r;
  } catch (e) {
    console.error("[FAIL-OPEN] callSentencesOk error", String(e));
    markD1Error(request);
    return true;
  }
}

/**
 * 💬 سقفِ «جمله‌ی تماس در روز» برای Pro/VIP (PRO_CALL_SENTENCES در wrangler.toml؛ ۰/نبود = بدونِ سقف).
 * هر درخواستِ ویدیوکال = یک نوبت = جمله‌ی کاربر + جوابِ AI = ۲ جمله (۳۰۰ جمله = ۱۵۰ نوبت).
 * retryِ همان درخواست (همان X-Use-Id) دوباره شمرده نمی‌شود. روز بر اساس UTC صفر می‌شود.
 * خطای دیتابیس → اجازه (fail-open) تا تماس بی‌دلیل قطع نشود.
 */
let callTableReady = false;
export async function proCallSentencesGate(env, userId, useId) {
  const max = Math.floor(Number(env.PRO_CALL_SENTENCES));
  if (!Number.isFinite(max) || max <= 0 || !env.TR_DB) return { ok: true, limit: 0 };
  try {
    if (!callTableReady) {
      await env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS call_sentences_daily (" +
          "user_id TEXT NOT NULL, day TEXT NOT NULL, n INTEGER NOT NULL DEFAULT 0, " +
          "last_use TEXT NOT NULL DEFAULT '', PRIMARY KEY (user_id, day))"
      ).run();
      callTableReady = true;
    }
    const day = new Date().toISOString().slice(0, 10);
    const uid = String(useId || "");
    if (uid) {
      const same = await env.TR_DB.prepare(
        "SELECT n FROM call_sentences_daily WHERE user_id = ?1 AND day = ?2 AND last_use = ?3"
      ).bind(userId, day, uid).first();
      if (same) return { ok: true, limit: max }; // retry
    }
    await env.TR_DB.prepare(
      "INSERT OR IGNORE INTO call_sentences_daily (user_id, day, n, last_use) VALUES (?1, ?2, 0, '')"
    ).bind(userId, day).run();
    const r = await env.TR_DB.prepare(
      "UPDATE call_sentences_daily SET n = n + 2, last_use = ?4 WHERE user_id = ?1 AND day = ?2 AND n + 2 <= ?3 RETURNING n"
    ).bind(userId, day, max, uid).first();
    return { ok: !!r, limit: max };
  } catch (e) {
    console.error("[FAIL-OPEN] proCallSentencesGate error", String(e));
    return { ok: true, limit: 0, d1Error: true };
  }
}

/** هشِ (prompt + maxTokens) بدنه‌ی /api/generate؛ اگر بدنه خراب بود "" (بدونِ اینکه بدنه‌ی اصلی مصرف شود). */
async function promptHash(request) {
  try {
    const b = await request.clone().json();
    const data = new TextEncoder().encode(JSON.stringify([String(b?.prompt ?? ""), Number(b?.maxTokens) || 0]));
    const dg = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
    return [...dg.slice(0, 12)].map((x) => x.toString(16).padStart(2, "0")).join("");
  } catch {
    return "";
  }
}

/** داخلِ authGate صدا زده می‌شود. null = اجازه، وگرنه Response (402 رایگان / 429 سقفِ روزانه). */
export async function featureGate(request, env, url, session, cors) {
  const feature = featureOf(request, url);
  if (!feature) {
    // 🔒 /api/generate بدونِ X-Feature معتبر (هدرِ خالی، نامعتبر یا بخشی مثل ytsub) = دورزدنِ سقفِ بخش‌ها با curl.
    // فقط Pro/VIP اجازه دارند بدونِ بخش بزنند (مثلاً خلاصه‌ی چت)؛ رایگان باید بخشِ معتبر بفرستد، و آن بخش سقفِ خودش را دارد.
    if (url.pathname === "/api/generate" && request.method === "POST") {
      if (!(await isPro(env, session.sub, session.em))) {
        console.warn(`[LIMIT] generate_without_feature user=${session.sub}`);
        return jsonResp({ error: "This feature requires Pro.", code: "pro_required" }, 403, cors);
      }
    }
    return null;
  }
  const useId = (request.headers.get("X-Use-Id") || "").slice(0, 64);
  // 🔗 هشِ پرامپت (فقط برای /api/generate): retry باید «همان پرامپت» باشد
  let ph = "";
  if (useId && url.pathname === "/api/generate") {
    const len = Number(request.headers.get("Content-Length") || 0);
    if (len > 250000) {
      return jsonResp({ error: "prompt too long", code: "prompt_too_long" }, 413, cors);
    }
    ph = await promptHash(request);
  }
  const pro = await isPro(env, session.sub, session.em);

  // 👑 VIP (ایمیلِ داخلِ VIP_EMAILS) هیچ سقفِ روزانه‌ای ندارد؛ Pro فقط سقف‌های اختصاصیِ Pro را دارد
  const vip = isVipEmail(env, session.em);

  // 💬 Pro: سقفِ جمله‌ی ویدیوکال در روز (VIP معاف)
  if (pro && !vip && feature === "videocall") {
    const cg = await proCallSentencesGate(env, session.sub, useId);
    if (cg.d1Error) markD1Error(request);
    if (!cg.ok) {
      console.warn(`[LIMIT] pro_call_sentences user=${session.sub} limit=${cg.limit}`);
      return dailyResponse(feature, cg.limit, cors);
    }
  }

  // ▶️ رایگان + ویدیوی انتخابِ مدیر → بدونِ شمارش و بدونِ قفل
  if (!pro && feature === "ytsub" && (await ytsubFeaturedAllowed(env, session.sub, url))) return null;

  if (!pro && !LIFETIME_EXEMPT.has(feature)) {
    // سقفِ «کل عمر» + سقفِ طولِ جلسه (رایگان)
    const r = await consume(env, session.sub, feature, useId, ph);
    if (r.d1Error) markD1Error(request);
    if (!r.ok) {
      console.warn(`[LIMIT] free_limit user=${session.sub} feature=${feature} limit=${r.limit} used=${r.used}`);
      return limitResponse(feature, r.limit, cors);
    }
    if (!(await sessionTimeOk(env, session.sub, feature, r.fresh === true, request))) {
      console.warn(`[LIMIT] free_session_over user=${session.sub} feature=${feature}`);
      return jsonResp({ error: MSG_FA, code: "free_session_over", feature }, 402, cors);
    }
    // 💬 سقفِ جمله‌ی تماسِ رایگان (retryِ همان درخواست دوباره شمرده نمی‌شود)
    if (feature === "videocall" && !r.retry && !(await callSentencesOk(env, session.sub, r.fresh === true, request))) {
      console.warn(`[LIMIT] free_call_sentences user=${session.sub}`);
      return jsonResp({ error: MSG_FA, code: "free_session_over", feature }, 402, cors);
    }
  }
  // 📅 سقفِ روزانه‌ی هر بخش — سمتِ سرور؛ پیش‌فرض فقط رایگان (Pro فقط با DAILY_APPLY_TO_PRO)؛ VIP هیچ‌وقت
  if (vip) return null;
  if (!pro || dailyAppliesToPro(env)) {
    const d = await consumeDaily(env, session.sub, feature, useId, ph);
    if (d.d1Error) markD1Error(request);
    if (!d.ok) {
      console.warn(`[LIMIT] daily_feature_limit user=${session.sub} feature=${feature} limit=${d.limit}`);
      return dailyResponse(feature, d.limit, cors);
    }
  } else {
    // 💎 سقفِ روزانه‌ی اختصاصیِ Pro/VIP (فقط بخش‌هایی که PRO_DAILY_<FEATURE> دارند، مثلاً PRO_DAILY_STORY)
    const pl = proDailyLimitOf(env, feature);
    if (pl > 0) {
      const d = await consumeDaily(env, session.sub, feature, useId, ph, pl);
      if (d.d1Error) markD1Error(request);
      if (!d.ok) {
        console.warn(`[LIMIT] pro_daily_feature_limit user=${session.sub} feature=${feature} limit=${d.limit}`);
        // 🙈 به کاربرِ Pro هرگز «سقف/محدودیت» نگو؛ شبیهِ شلوغیِ موقتِ سرور (۵۰۳) جواب بده
        return proBusyResponse(cors);
      }
    }
  }
  return null;
}

/**
 * GET  /api/usage → {pro, features:{x:{used,limit}}}
 * POST /api/use   → {feature, id?} — شروعِ یک استفاده (برای بخش‌هایی که درخواستِ AI ندارند: ذره‌بین، ترجمه‌ی زنده)
 * session = payload توکنِ نشست (از index.js).
 */
export async function handleUsage(request, env, url, cors, session) {
  const pro = await isPro(env, session.sub, session.em);

  if (url.pathname === "/api/usage" && request.method === "GET") {
    const features = {};
    for (const f of Object.keys(FEATURES)) features[f] = { used: 0, limit: limitOf(env, f) };
    if (env.TR_DB) {
      try {
        await ensureTables(env);
        const { results } = await env.TR_DB.prepare(
          "SELECT feature, n FROM feature_usage WHERE user_id = ?1"
        ).bind(session.sub).all();
        for (const r of results || []) if (features[r.feature]) features[r.feature].used = r.n;
      } catch (e) {
        console.log("usage error", String(e));
      }
    }
    return jsonResp({ pro, features }, 200, cors);
  }

  if (url.pathname === "/api/use" && request.method === "POST") {
    let body = {};
    try { body = await request.json(); } catch { /* خالی */ }
    const feature = String(body.feature || "").toLowerCase();
    if (!FEATURES[feature]) return jsonResp({ error: "unknown feature" }, 400, cors);
    const bid = String(body.id || "").slice(0, 64);
    if (isVipEmail(env, session.em)) return jsonResp({ ok: true, pro: true }, 200, cors);
    if (!pro || dailyAppliesToPro(env)) {
      const dd = await consumeDaily(env, session.sub, feature, bid);
      if (!dd.ok) return dailyResponse(feature, dd.limit, cors);
    }
    if (pro) return jsonResp({ ok: true, pro: true }, 200, cors);
    const r = await consume(env, session.sub, feature, bid);
    if (!r.ok) return limitResponse(feature, r.limit, cors);
    return jsonResp({ ok: true, used: r.used, limit: r.limit }, 200, cors);
  }

  return jsonResp({ error: "not found" }, 404, cors);
}
