// 📄 صفحه‌های حقوقی و 🗑️ حذفِ حساب.
// حذفِ حساب به Secretهای SUPABASE_URL و SUPABASE_SERVICE_KEY نیاز دارد.
// سوابقِ خرید (iap_purchases) برای حسابرسی و جلوگیری از تقلب نگه داشته می‌شود.

import { verifySessionToken } from "./auth.js";
import { isVipEmail, forgetPro } from "./usage.js";

// 💎 اشتراکِ حسابِ حذف‌شده با «اثرِ رمزشده‌ی ایمیل» نگه داشته می‌شود تا با ثبت‌نامِ دوباره برگردد.
async function emailHash(env, email) {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey("raw", enc.encode(String(env.SESSION_SECRET)),
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("HMAC", key, enc.encode("sub1|" + String(email).trim().toLowerCase()));
  return [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function ensureKept(env) {
  await env.TR_DB.prepare(
    "CREATE TABLE IF NOT EXISTS kept_subs (h TEXT PRIMARY KEY, old_user_id TEXT NOT NULL, plan TEXT NOT NULL, " +
    "pro_until INTEGER, source TEXT, note TEXT, updated INTEGER NOT NULL)"
  ).run();
}

/** اشتراکِ فعالِ فعلی یا null (pro_until خالی = دائمی). */
async function activeSub(env, uid) {
  let row = null;
  try {
    row = await env.TR_DB.prepare("SELECT plan, pro_until, source, note FROM entitlements WHERE user_id = ?").bind(uid).first();
  } catch (e) {
    if (!/no such table/i.test(String(e && e.message))) throw e;
  }
  return row && row.plan === "pro" && (!row.pro_until || row.pro_until > Date.now()) ? row : null;
}

/** در ورود (با ایمیلِ تأییدشده) صدا زده می‌شود. */
export async function restoreKeptSub(env, uid, email) {
  if (!env.TR_DB || !env.SESSION_SECRET || !email) return;
  await ensureKept(env);
  const h = await emailHash(env, email);
  const k = await env.TR_DB.prepare("SELECT * FROM kept_subs WHERE h = ?").bind(h).first();
  if (!k || k.old_user_id === uid) return;
  const stmts = [];
  if (!k.pro_until || k.pro_until > Date.now()) {
    // اگر حسابِ تازه خودش اشتراکِ طولانی‌تری دارد، دست نمی‌خورد
    const cur = await activeSub(env, uid);
    if (!cur || (cur.pro_until && (!k.pro_until || k.pro_until > cur.pro_until))) {
      stmts.push(env.TR_DB.prepare(
        "INSERT INTO entitlements (user_id, plan, pro_until, source, note, updated) VALUES (?1, ?2, ?3, ?4, ?5, ?6) " +
        "ON CONFLICT(user_id) DO UPDATE SET plan = ?2, pro_until = ?3, source = ?4, note = ?5, updated = ?6"
      ).bind(uid, k.plan, k.pro_until, k.source, k.note, Date.now()));
    }
  }
  stmts.push(env.TR_DB.prepare("DELETE FROM kept_subs WHERE h = ?").bind(h));
  await env.TR_DB.batch(stmts);
  try {
    await env.TR_DB.prepare("UPDATE iap_purchases SET user_id = ? WHERE user_id = ?").bind(uid, k.old_user_id).run();
  } catch { /* هنوز خریدی ثبت نشده */ }
  forgetPro(uid);
}

const EMAIL = "AllLingOne@gmail.com";

const PRIVACY = `
<h1>حریم خصوصی AllLingOne</h1>
<p>تماس: ${EMAIL} — آخرین به‌روزرسانی: ۲۷ دسامبر ۲۰۲۶</p>
<h2>چه داده‌ای</h2>
<ul><li>حساب: ایمیل و اطلاعات ورود (Supabase یا ورود با گوگل).</li>
<li>دستگاه: شناسه‌ی نصب، نوع و مدل (برای محدودیت دستگاه).</li>
<li>محتوای شما: لغات، داستان‌ها و تنظیمات برای همگام‌سازی، و مواردی که خودتان منتشر می‌کنید.</li>
<li>متن، تصویر یا صدایی که برای ترجمه، تشخیص گفتار یا گفت‌وگو با هوش مصنوعی می‌فرستید.</li>
<li>آمار استفاده و گزارش خطا. خرید: توکن و شناسه‌ی محصول؛ اطلاعات کارت دریافت نمی‌شود.</li></ul>
<h2>کجا پردازش می‌شود</h2>
<p>سرورهای Cloudflare و Supabase و سرویس‌دهنده‌های هوش مصنوعی. داده فروخته نمی‌شود.</p>
<h2>مجوزها</h2>
<ul><li>میکروفون: تمرین گفتار. دوربین: نمایش تصویر خودتان در تماس تمرینی.</li>
<li>نمایش روی برنامه‌ها و ضبط صفحه: فقط برای ترجمه‌ی حباب و ذره‌بین، با اجازه‌ی شما.</li>
<li>دسترسی اعلان‌ها: تشخیص ویدیوی در حال پخش برای زیرنویس.</li></ul>
<h2>حذف حساب</h2>
<p>در برنامه: تنظیمات ← حساب ← «حذف حساب». یا به ${EMAIL} ایمیل بزنید. اگر اشتراک فعال داشته باشید، فقط اثرِ رمزشده‌ی ایمیل و زمانِ پایانِ اشتراک نگه داشته می‌شود تا با ثبت‌نامِ دوباره برگردد.</p>
<hr><div dir="ltr">
<h1>AllLingOne Privacy Policy</h1>
<p>Contact: ${EMAIL} — Last updated: December 27, 2026</p>
<h2>Data we collect</h2>
<ul><li>Account: email and sign-in data (Supabase or Google sign-in).</li>
<li>Device: install ID, type and model (to limit devices per account).</li>
<li>Your content: words, stories and settings for sync, and anything you publish.</li>
<li>Text, images or audio you send for translation, speech recognition or AI conversation.</li>
<li>Usage statistics and error reports. Purchases: token and product ID; no card details.</li></ul>
<h2>Processing</h2>
<p>Cloudflare, Supabase and AI service providers. We do not sell your data.</p>
<h2>Permissions</h2>
<ul><li>Microphone: speaking practice. Camera: your own picture in practice calls.</li>
<li>Draw over apps and screen capture: only for the floating translator and magnifier, with your permission.</li>
<li>Notification access: detecting the playing video for subtitles.</li></ul>
<h2>Deleting your account</h2>
<p>In the app: Settings → Account → Delete account, or email ${EMAIL}. If you have an active subscription, only a keyed hash of your email and the end date are kept so it returns when you sign up again.</p></div>`;

const DELETE = `
<h1>حذف حساب AllLingOne</h1>
<p>در برنامه: تنظیمات ← حساب ← «حذف حساب». اگر برنامه را ندارید، از همان ایمیلِ حساب به ${EMAIL} پیام بدهید.</p>
<p>حساب و داده‌های همگام‌شده پاک می‌شوند؛ سوابق خرید برای الزامات حسابداری می‌ماند. اشتراکِ فعال با ثبت‌نامِ دوباره با همان ایمیل برمی‌گردد؛ برای این کار فقط اثرِ رمزشده‌ی ایمیل نگه داشته می‌شود.</p>
<hr><div dir="ltr"><h1>Delete your AllLingOne account</h1>
<p>In the app: Settings → Account → Delete account. Without the app, email ${EMAIL} from your account address.</p>
<p>Your account and synced data are deleted; purchase records are kept for accounting. An active subscription returns if you sign up again with the same email; only a keyed hash of the email is kept for this.</p></div>`;

export function handleLegalPage(path) {
  const html = `<!doctype html><html lang="fa" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>AllLingOne</title>
<style>body{font-family:sans-serif;max-width:720px;margin:auto;padding:20px;line-height:1.8}</style></head>
<body>${path === "/privacy" ? PRIVACY : DELETE}</body></html>`;
  return new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8" } });
}

// [جدول، ستونِ کاربر]
const USER_TABLES = [
  ["devices", "user_id"], ["device_events", "user_id"], ["entitlements", "user_id"],
  ["user_credits", "user_id"], ["user_credit_features", "user_id"], ["user_ai_daily", "user_id"],
  ["ai_slot", "user_id"], ["ai_rollup", "user_id"], ["ai_request_log", "user_id"], ["daily_stats", "user_id"], ["user_totals", "user_id"], ["user_daily", "user_id"],
  ["usage_events", "user_id"], ["usage_user_daily", "user_id"], ["feature_usage", "user_id"],
  ["feature_session", "user_id"], ["call_sentences", "user_id"], ["call_sentences_daily", "user_id"],
  ["conv_turns", "user_id"], ["conv_replies", "user_id"], ["ytsub_grant", "user_id"],
  ["story_daily", "user"], ["tr_votes", "user_id"], ["community_saves", "user_id"],
  ["community_reports", "user_id"], ["community_items", "owner"],
];

export async function handleAccountDelete(request, env, cors) {
  const jr = (body, status) => new Response(JSON.stringify(body), {
    status, headers: { "Content-Type": "application/json", ...cors } });
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess) return jr({ error: "login required" }, 401);
  // حسابِ مدیر از داخلِ برنامه حذف نمی‌شود (محتوای منتشرشده از بین نرود)
  if (isVipEmail(env, sess.em)) return jr({ error: "admin account", code: "admin" }, 403);
  const base = String(env.SUPABASE_URL || "").replace(/\/+$/, "");
  const key = env.SUPABASE_SERVICE_KEY;
  if (!base || !key) return jr({ error: "not configured", code: "not_ready" }, 503);
  const uid = String(sess.sub);

  // فقط پرسشِ وضعیتِ اشتراک، برای هشدارِ قبل از حذف
  const body = (await request.json().catch(() => null)) || {};
  const sub = env.TR_DB ? await activeSub(env, uid) : null;
  if (body.check === true) {
    return jr({ pro: !!sub, days: sub && sub.pro_until ? Math.ceil((sub.pro_until - Date.now()) / 86400000) : 0 }, 200);
  }
  // ۰) اشتراکِ فعال اول کنار گذاشته می‌شود؛ اگر نشد، حساب حذف نمی‌شود
  if (sub) {
    if (!sess.em) return jr({ error: "email not verified", code: "no_email" }, 409);
    await ensureKept(env);
    await env.TR_DB.prepare(
      "INSERT OR REPLACE INTO kept_subs (h, old_user_id, plan, pro_until, source, note, updated) VALUES (?, ?, ?, ?, ?, ?, ?)"
    ).bind(await emailHash(env, sess.em), uid, sub.plan, sub.pro_until, sub.source, sub.note, Date.now()).run();
  }

  // ۱) خودِ حساب (داده‌ی همگام‌سازی با on delete cascade پاک می‌شود)
  const r = await fetch(`${base}/auth/v1/admin/users/${encodeURIComponent(uid)}`, {
    method: "DELETE", headers: { apikey: key, Authorization: "Bearer " + key } });
  if (!r.ok && r.status !== 404) return jr({ error: "delete failed", code: "supabase_" + r.status }, 502);

  // ۲) ردیف‌های همین کاربر در D1 (جدولی که هنوز ساخته نشده رد می‌شود)
  if (env.TR_DB) {
    for (const [table, col] of USER_TABLES) {
      try { await env.TR_DB.prepare(`DELETE FROM ${table} WHERE "${col}" = ?`).bind(uid).run(); } catch { /* ignore */ }
    }
  }
  return jr({ ok: true }, 200);
}
