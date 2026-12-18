// ---------------------------------------------------------------------------
// 🛒 پرداخت درون‌برنامه‌ای بازار و مایکت — فقط «خریدِ تکیِ مصرفی»، بدونِ اشتراک و تمدیدِ خودکار
//
// • سرور مرجعِ نهاییِ Pro است. هر خرید با «market|purchaseToken» یکتا ثبت می‌شود و فقط یک‌بار مدت اضافه می‌کند.
// • مدتِ هر SKU فقط اینجاست (IAP_SKUS)؛ قیمت اصلاً در سرور نیست (قیمت = پنلِ هر مارکت).
// • مدتِ جدید به انتهای اعتبارِ فعلی اضافه می‌شود: max(الان، pro_until) + ماه‌ها. pro_until خالی = نامحدود (دست نمی‌خورد).
//
// مسیرها (هر دو نیازمندِ X-App-Token):
//   POST /api/iap/start   {sku}                              → {payload}   (قبل از باز کردنِ صفحه‌ی پرداختِ مارکت)
//   POST /api/iap/verify  {market, sku, token, payload}      → {ok, pro, pro_until, already}
//
// Secrets:
//   MYKET_ACCESS_TOKEN                                   (پنل مایکت ← تنظیمات)
//   BAZAAR_CLIENT_ID / BAZAAR_CLIENT_SECRET / BAZAAR_REFRESH_TOKEN   (پیشخان بازار ← API توسعه‌دهندگان)
// Vars اختیاری: IAP_PACKAGE (پیش‌فرض com.linglearn.app) ، IAP_SKUS (JSON، مثلاً {"pro_1m":1,"pro_3m":3})
// ---------------------------------------------------------------------------

import { ensureTables, forgetPro } from "./usage.js";
import { isEarlyBirdSku, reserveEarlyBird, markEarlyBirdPaid } from "./plans.js";

const DEFAULT_SKUS = { pro_1m: 1, pro_3m: 3, pro_6m: 6, pro_12m: 12 }; // pro_12m_eb: در plans.js (Early Bird)
const enc = new TextEncoder();

function jsonResp(data, status, cors) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...cors },
  });
}

export function skuMonths(env, sku) {
  let map = DEFAULT_SKUS;
  if (env.IAP_SKUS) {
    try { map = JSON.parse(env.IAP_SKUS); } catch { /* پیش‌فرض */ }
  }
  let m = Number(map[sku]);
  // 🐦 SKUِ Early Bird (۱۲ ماهه با قیمتِ ویژه) حتی اگر IAP_SKUS دستی ست شده باشد معتبر است
  if (!m && isEarlyBirdSku(env, sku)) m = 12;
  return Number.isInteger(m) && m > 0 && m <= 60 ? m : 0;
}

/** افزودنِ ماهِ تقویمی (روزِ ۳۱ → آخرِ ماهِ کوتاه‌تر) */
export function addMonths(ms, n) {
  const d = new Date(ms);
  const day = d.getUTCDate();
  d.setUTCDate(1);
  d.setUTCMonth(d.getUTCMonth() + n);
  const last = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 0)).getUTCDate();
  d.setUTCDate(Math.min(day, last));
  return d.getTime();
}

// ───────────── payload (بستنِ خرید به کاربر) ─────────────
function b64u(buf) {
  let s = "";
  for (const b of new Uint8Array(buf)) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
async function hmac(env, text) {
  const key = await crypto.subtle.importKey("raw", enc.encode(String(env.SESSION_SECRET)),
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return b64u(await crypto.subtle.sign("HMAC", key, enc.encode(text)));
}
async function makePayload(env, userId, sku) {
  const rnd = b64u(crypto.getRandomValues(new Uint8Array(9)));
  const body = `${userId}|${sku}|${rnd}`;
  return `${rnd}.${(await hmac(env, "iap1|" + body)).slice(0, 32)}`;
}
async function payloadOk(env, userId, sku, payload) {
  const [rnd, sig] = String(payload || "").split(".");
  if (!rnd || !sig) return false;
  const want = (await hmac(env, `iap1|${userId}|${sku}|${rnd}`)).slice(0, 32);
  return want === sig;
}

// ───────────── جدول‌ها ─────────────
let iapReady = false;
async function ensureIapTables(env) {
  await ensureTables(env);
  if (iapReady) return;
  await env.TR_DB.batch([
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS iap_purchases (" +
        "k TEXT PRIMARY KEY, user_id TEXT NOT NULL, market TEXT NOT NULL, sku TEXT NOT NULL, " +
        "months INTEGER NOT NULL, purchase_time INTEGER, granted INTEGER NOT NULL DEFAULT 0, " +
        "pro_until INTEGER, created INTEGER NOT NULL)"
    ),
    env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS iap_user ON iap_purchases (user_id)"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS iap_kv (k TEXT PRIMARY KEY, v TEXT NOT NULL, t INTEGER NOT NULL)"),
  ]);
  iapReady = true;
}

// ───────────── مارکت‌ها ─────────────
/** {ok:true, time, payload} | {ok:false, code:'not_paid'|'unavailable'|'config', msg} */
async function checkMyket(env, pkg, sku, token) {
  if (!env.MYKET_ACCESS_TOKEN) return { ok: false, code: "config", msg: "myket not configured" };
  const url = `https://developer.myket.ir/api/applications/${encodeURIComponent(pkg)}/purchases/products/${encodeURIComponent(sku)}/tokens/${encodeURIComponent(token)}`;
  let r;
  try { r = await fetch(url, { headers: { "X-Access-Token": env.MYKET_ACCESS_TOKEN } }); }
  catch { return { ok: false, code: "unavailable", msg: "myket unreachable" }; }
  if (r.status === 404 || r.status === 400) return { ok: false, code: "not_paid", msg: "purchase not found" };
  if (!r.ok) return { ok: false, code: "unavailable", msg: `myket ${r.status}` };
  const j = await r.json().catch(() => null);
  if (!j || j.purchaseState !== 0) return { ok: false, code: "not_paid", msg: "purchase not completed" };
  return { ok: true, time: Number(j.purchaseTime) || 0, payload: String(j.developerPayload || "") };
}

async function kvGet(env, k) {
  const r = await env.TR_DB.prepare("SELECT v, t FROM iap_kv WHERE k = ?1").bind(k).first();
  return r || null;
}
async function kvSet(env, k, v) {
  await env.TR_DB.prepare(
    "INSERT INTO iap_kv (k, v, t) VALUES (?1, ?2, ?3) ON CONFLICT(k) DO UPDATE SET v = ?2, t = ?3"
  ).bind(k, v, Date.now()).run();
}

let bazaarTok = { v: "", exp: 0 };
async function bazaarAccessToken(env, force) {
  if (!force && bazaarTok.v && bazaarTok.exp > Date.now() + 60000) return bazaarTok.v;
  if (!env.BAZAAR_CLIENT_ID || !env.BAZAAR_CLIENT_SECRET) return "";
  const kvRt = await kvGet(env, "bazaar_refresh");
  const refresh = (kvRt && kvRt.v) || env.BAZAAR_REFRESH_TOKEN;
  if (!refresh) return "";
  const body = new URLSearchParams({
    grant_type: "refresh_token",
    client_id: env.BAZAAR_CLIENT_ID,
    client_secret: env.BAZAAR_CLIENT_SECRET,
    refresh_token: refresh,
  });
  const r = await fetch("https://pardakht.cafebazaar.ir/devapi/v2/auth/token/", { method: "POST", body });
  if (!r.ok) return "";
  const j = await r.json().catch(() => null);
  if (!j || !j.access_token) return "";
  bazaarTok = { v: j.access_token, exp: Date.now() + (Number(j.expires_in) || 3600) * 1000 };
  // اگر بازار refresh_token را عوض کرد، نسخه‌ی تازه نگه داشته شود
  if (j.refresh_token && j.refresh_token !== refresh) await kvSet(env, "bazaar_refresh", j.refresh_token);
  return bazaarTok.v;
}

async function checkBazaar(env, pkg, sku, token) {
  if (!env.BAZAAR_CLIENT_ID || !env.BAZAAR_CLIENT_SECRET || !(env.BAZAAR_REFRESH_TOKEN)) {
    return { ok: false, code: "config", msg: "bazaar not configured" };
  }
  const call = async (at) => fetch(
    `https://pardakht.cafebazaar.ir/devapi/v2/api/validate/${encodeURIComponent(pkg)}/inapp/${encodeURIComponent(sku)}/purchases/${encodeURIComponent(token)}/?access_token=${encodeURIComponent(at)}`,
    { headers: { Authorization: `Bearer ${at}` } }
  );
  let at = await bazaarAccessToken(env, false);
  if (!at) return { ok: false, code: "unavailable", msg: "bazaar auth failed" };
  let r;
  try {
    r = await call(at);
    if (r.status === 401 || r.status === 403) {
      at = await bazaarAccessToken(env, true);
      if (!at) return { ok: false, code: "unavailable", msg: "bazaar auth failed" };
      r = await call(at);
    }
  } catch { return { ok: false, code: "unavailable", msg: "bazaar unreachable" }; }
  if (r.status === 404) return { ok: false, code: "not_paid", msg: "purchase not found" };
  if (!r.ok) return { ok: false, code: "unavailable", msg: `bazaar ${r.status}` };
  const j = await r.json().catch(() => null);
  if (!j || j.purchaseState !== 0) return { ok: false, code: "not_paid", msg: "purchase not completed" };
  return { ok: true, time: Number(j.purchaseTime) || 0, payload: String(j.developerPayload || "") };
}

// ───────────── وضعیتِ فعلی ─────────────
async function currentUntil(env, userId) {
  const row = await env.TR_DB.prepare("SELECT plan, pro_until FROM entitlements WHERE user_id = ?1").bind(userId).first();
  return row || null;
}

// ───────────── handler ─────────────
export async function handleIap(request, env, url, cors, sess) {
  if (!env.TR_DB) return jsonResp({ error: "storage unavailable" }, 500, cors);
  let body = {};
  try { body = await request.json(); } catch { /* خالی */ }
  const userId = sess.sub;

  // 1) payload
  if (url.pathname === "/api/iap/start") {
    const sku = String(body.sku || "");
    if (!skuMonths(env, sku)) return jsonResp({ error: "unknown sku", code: "bad_sku" }, 400, cors);
    // 🐦 Early Bird: قبل از باز شدنِ صفحه‌ی پرداخت یک «جا» برای این کاربر رزرو می‌شود (شمارنده سمتِ سرور)
    if (isEarlyBirdSku(env, sku)) {
      const r = await reserveEarlyBird(env, userId);
      if (!r.ok) return jsonResp({ error: "early bird unavailable", code: r.code }, 409, cors);
    }
    return jsonResp({ payload: await makePayload(env, userId, sku) }, 200, cors);
  }

  // 2) verify + grant
  const market = String(body.market || "");
  const sku = String(body.sku || "");
  const token = String(body.token || "").trim();
  const payload = String(body.payload || "");
  const months = skuMonths(env, sku);
  if ((market !== "bazaar" && market !== "myket") || !months || !token || token.length > 512) {
    return jsonResp({ error: "bad request", code: "bad_request" }, 400, cors);
  }
  if (!(await payloadOk(env, userId, sku, payload))) {
    return jsonResp({ error: "payload mismatch", code: "bad_payload" }, 400, cors);
  }

  await ensureIapTables(env);
  const k = `${market}|${token}`;
  const pkg = String(env.IAP_PACKAGE || "com.linglearn.app");

  const done = async (already) => {
    forgetPro(userId);
    const e = await currentUntil(env, userId);
    return jsonResp({ ok: true, pro: !!e && e.plan === "pro" && (!e.pro_until || e.pro_until > Date.now()),
      pro_until: e ? e.pro_until : null, already }, 200, cors);
  };

  let row = await env.TR_DB.prepare("SELECT user_id, granted FROM iap_purchases WHERE k = ?1").bind(k).first();
  if (row && row.user_id !== userId) return jsonResp({ error: "purchase belongs to another account", code: "token_owned" }, 409, cors);
  if (row && row.granted === 1) return done(true);

  // تأیید با مارکت (فقط اگر هنوز ثبت/اعطا نشده)
  const chk = market === "myket" ? await checkMyket(env, pkg, sku, token) : await checkBazaar(env, pkg, sku, token);
  if (!chk.ok) {
    const status = chk.code === "not_paid" ? 403 : chk.code === "config" ? 500 : 502;
    console.warn("[IAP] verify failed", market, chk.code, chk.msg);
    return jsonResp({ error: chk.msg, code: chk.code }, status, cors);
  }
  if (chk.payload !== payload) {
    return jsonResp({ error: "payload mismatch", code: "bad_payload" }, 400, cors);
  }

  const now = Date.now();
  // ثبتِ یکتا (اگر هم‌زمان کسی ثبت کرده باشد، تغییری نمی‌دهد)
  await env.TR_DB.prepare(
    "INSERT INTO iap_purchases (k, user_id, market, sku, months, purchase_time, granted, created) VALUES (?1, ?2, ?3, ?4, ?5, ?6, 0, ?7) " +
      "ON CONFLICT(k) DO NOTHING"
  ).bind(k, userId, market, sku, months, chk.time, now).run();
  row = await env.TR_DB.prepare("SELECT user_id, granted FROM iap_purchases WHERE k = ?1").bind(k).first();
  if (!row || row.user_id !== userId) return jsonResp({ error: "purchase belongs to another account", code: "token_owned" }, 409, cors);
  if (row.granted === 1) return done(true);

  // محاسبه‌ی مدتِ جدید
  const cur = await currentUntil(env, userId);
  const lifetime = !!cur && cur.plan === "pro" && !cur.pro_until;
  let until = null;
  const stmts = [];
  if (!lifetime) {
    const base = cur && cur.plan === "pro" && cur.pro_until > now ? cur.pro_until : now;
    until = addMonths(base, months);
    // فقط اگر این خرید هنوز granted=0 باشد (اتمیک با علامت‌گذاری)
    stmts.push(env.TR_DB.prepare(
      "INSERT INTO entitlements (user_id, plan, pro_until, source, note, updated) " +
        "SELECT ?1, 'pro', ?2, ?3, ?4, ?5 WHERE EXISTS (SELECT 1 FROM iap_purchases WHERE k = ?6 AND granted = 0) " +
        "ON CONFLICT(user_id) DO UPDATE SET plan = 'pro', pro_until = ?2, source = ?3, note = ?4, updated = ?5"
    ).bind(userId, until, market, sku, now, k));
  }
  stmts.push(env.TR_DB.prepare("UPDATE iap_purchases SET granted = 1, pro_until = ?2 WHERE k = ?1 AND granted = 0").bind(k, until));
  await env.TR_DB.batch(stmts);
  if (isEarlyBirdSku(env, sku)) {
    try { await markEarlyBirdPaid(env, userId); } catch (e) { console.error("[early_bird paid]", e && e.message); }
  }
  console.log("[IAP] granted", market, sku, "user", userId);
  return done(false);
}
