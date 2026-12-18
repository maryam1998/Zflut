// ---------------------------------------------------------------------------
// 💎 قیمت پلن‌ها + Early Bird (۵۰ نفر اول) — همه‌چیز سمتِ سرور
//
//   GET /api/plans   (نیازمندِ X-App-Token)
//   → { plans:[{id,price,discount?,monthly?,original_price?}], early_bird:{active,price,original_price,label,capacity,sku} }
//
// • قیمت‌ها فقط همین‌جا (PLANS) هستند. اگر خواستی بدونِ deploy عوض کنی: Secret/Var به نامِ PLANS_JSON
//   (آرایه‌ای با همین شکل) و EARLY_BIRD_JSON (آبجکت). (در wrangler.toml نگذار: سقفِ ۶۴ متغیر.)
// • شمارنده‌ی Early Bird در D1 است (جدول early_bird_claims) و هرگز به کاربر نشان داده نمی‌شود
//   (فقط active=true/false و capacity ثابت برمی‌گردد، نه تعدادِ باقی‌مانده).
// • جریان: /api/iap/start با SKUِ Early Bird یک «جا» رزرو می‌کند (۳۰ دقیقه) ← /api/iap/verify بعد از
//   تأییدِ مارکت جا را «paid» می‌کند. پر شد ← active=false و قیمت خودکار برمی‌گردد به قیمتِ عادی.
// ---------------------------------------------------------------------------

const DEFAULT_PLANS = [
  { id: "1m", price: 299000 },
  { id: "3m", price: 799000, discount: "11%", monthly: 266333 },
  { id: "6m", price: 1499000, discount: "16%", monthly: 249833 },
  { id: "12m", price: 2890000, discount: "19%", monthly: 240833, original_price: 3588000 },
];

const DEFAULT_EARLY_BIRD = {
  enabled: true,
  plan: "12m",
  sku: "pro_12m_eb",
  price: 1990000,
  original_price: 2890000,
  label: "فقط ۵۰ نفر اول",
  capacity: 50,
};

export const EB_PROMO = "early_bird_12m";
const RESERVE_TTL_MS = 30 * 60 * 1000; // رزرو اگر ۳۰ دقیقه پرداخت نشد، آزاد می‌شود

function jsonResp(data, status, cors, extra) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...(extra || {}), ...cors },
  });
}

function parseJson(raw, fallback) {
  if (!raw) return fallback;
  try { return JSON.parse(raw); } catch { return fallback; }
}

export function getPlans(env) {
  const p = parseJson(env.PLANS_JSON, null);
  return Array.isArray(p) && p.length ? p : DEFAULT_PLANS;
}

export function getEarlyBirdConfig(env) {
  const o = parseJson(env.EARLY_BIRD_JSON, null);
  const cfg = { ...DEFAULT_EARLY_BIRD, ...(o && typeof o === "object" ? o : {}) };
  cfg.capacity = Math.max(0, Number(cfg.capacity) || 0);
  cfg.price = Number(cfg.price) || 0;
  return cfg;
}

export function isEarlyBirdSku(env, sku) {
  return sku === getEarlyBirdConfig(env).sku;
}

let ebReady = false;
async function ensureEbTable(env) {
  if (ebReady) return;
  await env.TR_DB.prepare(
    "CREATE TABLE IF NOT EXISTS early_bird_claims (" +
      "user_id TEXT NOT NULL, promo TEXT NOT NULL, state TEXT NOT NULL, ts INTEGER NOT NULL, " +
      "PRIMARY KEY (user_id, promo))"
  ).run();
  ebReady = true;
}

/** جاهای اشغال‌شده = پرداخت‌شده + رزروهای تازه (بدونِ نمایش به کاربر) */
async function usedSlots(env, now) {
  const r = await env.TR_DB.prepare(
    "SELECT COUNT(*) AS n FROM early_bird_claims WHERE promo = ?1 AND (state = 'paid' OR ts > ?2)"
  ).bind(EB_PROMO, now - RESERVE_TTL_MS).first();
  return (r && r.n) || 0;
}

export async function earlyBirdActive(env) {
  const cfg = getEarlyBirdConfig(env);
  if (!cfg.enabled || cfg.price <= 0 || cfg.capacity <= 0 || !env.TR_DB) return false;
  try {
    await ensureEbTable(env);
    return (await usedSlots(env, Date.now())) < cfg.capacity;
  } catch (e) {
    console.error("[early_bird]", e && e.message);
    return false; // خطا ⇒ قیمتِ عادی (امن‌تر)
  }
}

/** رزروِ یک جا برای کاربر. {ok:true} | {ok:false, code:'early_bird_full'|'early_bird_used'} */
export async function reserveEarlyBird(env, userId) {
  const cfg = getEarlyBirdConfig(env);
  if (!cfg.enabled || cfg.capacity <= 0) return { ok: false, code: "early_bird_full" };
  await ensureEbTable(env);
  const now = Date.now();

  const own = await env.TR_DB.prepare(
    "SELECT state, ts FROM early_bird_claims WHERE user_id = ?1 AND promo = ?2"
  ).bind(userId, EB_PROMO).first();
  if (own && own.state === "paid") return { ok: false, code: "early_bird_used" };
  if (own && own.state === "reserved" && own.ts > now - RESERVE_TTL_MS) {
    await env.TR_DB.prepare(
      "UPDATE early_bird_claims SET ts = ?3 WHERE user_id = ?1 AND promo = ?2 AND state = 'reserved'"
    ).bind(userId, EB_PROMO, now).run();
    return { ok: true };
  }

  // اتمیک: فقط اگر هنوز جا هست درج/تمدید می‌شود (یک دستورِ واحد در D1)
  await env.TR_DB.prepare(
    "INSERT INTO early_bird_claims (user_id, promo, state, ts) " +
      "SELECT ?1, ?2, 'reserved', ?3 " +
      "WHERE (SELECT COUNT(*) FROM early_bird_claims WHERE promo = ?2 AND (state = 'paid' OR ts > ?4)) < ?5 " +
      "ON CONFLICT(user_id, promo) DO UPDATE SET state = 'reserved', ts = ?3 WHERE state = 'reserved'"
  ).bind(userId, EB_PROMO, now, now - RESERVE_TTL_MS, cfg.capacity).run();

  const mine = await env.TR_DB.prepare(
    "SELECT state, ts FROM early_bird_claims WHERE user_id = ?1 AND promo = ?2"
  ).bind(userId, EB_PROMO).first();
  if (mine && mine.state === "reserved" && mine.ts >= now) return { ok: true };
  return { ok: false, code: mine && mine.state === "paid" ? "early_bird_used" : "early_bird_full" };
}

/** بعد از تأییدِ مارکت: جا «پرداخت‌شده» می‌شود (حتی اگر رزرو منقضی شده بود، کاربر پول داده و محروم نمی‌شود). */
export async function markEarlyBirdPaid(env, userId) {
  await ensureEbTable(env);
  await env.TR_DB.prepare(
    "INSERT INTO early_bird_claims (user_id, promo, state, ts) VALUES (?1, ?2, 'paid', ?3) " +
      "ON CONFLICT(user_id, promo) DO UPDATE SET state = 'paid', ts = ?3"
  ).bind(userId, EB_PROMO, Date.now()).run();
}

/** GET /api/plans */
export async function handlePlans(request, env, url, cors) {
  const cfg = getEarlyBirdConfig(env);
  const active = await earlyBirdActive(env);
  return jsonResp(
    {
      plans: getPlans(env),
      early_bird: {
        active,
        price: cfg.price,
        original_price: Number(cfg.original_price) || 0,
        label: cfg.label,
        capacity: cfg.capacity,
        sku: cfg.sku,
      },
    },
    200,
    cors,
    { "Cache-Control": "private, no-store" } // کشِ ۵ دقیقه‌ای سمتِ اپ است؛ سرور همیشه تازه جواب می‌دهد
  );
}
