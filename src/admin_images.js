// ---------------------------------------------------------------------------
// 🎨 گزارشِ سرویس‌های تصویرساز برای پنلِ مدیریت
//    GET  /admin/api/images[?refresh=1]  → مصرف، باقی‌مانده، موجودی و تعدادِ عکس
//    POST /admin/api/images              → ثبت/حذفِ شارژ (دستی)  {amount} یا {undo:true}
//  اختیاری: POLLINATIONS_IMAGE_COST = قیمتِ هر عکس به Pollen (پیش‌فرض ۰٫۰۰۲ = flux schnell)
// ---------------------------------------------------------------------------
import { TOPICS } from "./topic_images.js";
import { cfUsageReport } from "./cf_usage.js";
import { audit } from "./admin_auth.js";

// ⚠️ باید با CAPS در src/topic_images.js یکی باشد.
const CAPS = { cloudflare: 30, pollinations: 50, horde: 100 };
const NEURONS_PER_IMAGE = 58; // تخمینِ flux-1-schnell با ۴ step
const DEFAULT_COST = 0.002;
const DAY_MS = 86400000;

const all = async (env, sql, ...args) => {
  try { return (await env.TR_DB.prepare(sql).bind(...args).all()).results || []; }
  catch (e) { if (/no such table/i.test(String(e))) return []; throw e; }
};

async function getJson(url, headers) {
  try {
    const r = await fetch(url, { headers, signal: AbortSignal.timeout(8000) });
    if (!r.ok) return { err: "HTTP " + r.status, status: r.status };
    return { data: await r.json() };
  } catch { return { err: "در دسترس نیست" }; }
}

async function pollinationsBalance(env) {
  if (!env.POLLINATIONS_API_KEY) return { configured: false };
  const r = await getJson("https://gen.pollinations.ai/account/balance", { Authorization: "Bearer " + env.POLLINATIONS_API_KEY });
  if (r.err) return { configured: true, balance: null, err: r.status === 403 ? "no_permission" : r.err };
  const b = Number(r.data?.balance);
  return { configured: true, balance: Number.isFinite(b) ? b : null, account: r.data?.accountBalance || null };
}

async function hordeAccount(env) {
  if (!env.AI_HORDE_API_KEY) return { configured: false };
  const r = await getJson("https://aihorde.net/api/v2/find_user", { apikey: env.AI_HORDE_API_KEY, "Client-Agent": "all-ling-one:1.0:topic-images" });
  if (r.err) return { configured: true, kudos: null, err: r.err };
  return { configured: true, kudos: Number(r.data?.kudos ?? 0), username: r.data?.username || "" };
}

async function readCharges(env) {
  const rows = await all(env, "SELECT v FROM admin_settings WHERE k = 'image_charges'");
  try { const l = JSON.parse(rows[0]?.v || "[]"); return Array.isArray(l) ? l : []; } catch { return []; }
}

export async function saveImageCharge(request, env, email) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  await env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_settings (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();
  const list = await readCharges(env);
  let note;
  if (b.undo === true) {
    if (!list.length) return { error: "empty" };
    note = "undo " + list.pop().amount;
  } else {
    const amount = Number(b.amount);
    if (!(amount > 0 && amount <= 100000)) return { error: "bad_amount" };
    list.push({ at: Date.now(), amount });
    note = "add " + amount;
  }
  await env.TR_DB.prepare("INSERT INTO admin_settings (k, v) VALUES ('image_charges', ?1) ON CONFLICT(k) DO UPDATE SET v = ?1")
    .bind(JSON.stringify(list.slice(-200))).run();
  await audit(env, email, "image_charge", note, request);
  return { ok: true };
}

export async function imageReport(env, force) {
  const now = Date.now();
  const today = new Date(now).toISOString().slice(0, 10);
  const month = Date.parse(today.slice(0, 8) + "01T00:00:00Z");
  const from = new Date(now - 13 * DAY_MS).toISOString().slice(0, 10);
  const names = Object.keys(CAPS);

  const [limits, built, daily, topics, pending, charges, poll, horde, cf] = await Promise.all([
    all(env, "SELECT k, day, n, until FROM topic_img_limits WHERE day >= ?1 AND k IN ('cloudflare','pollinations','horde')", from),
    all(env, "SELECT provider, COUNT(*) AS total, SUM(updated >= ?1) AS month, SUM(updated >= ?2) AS today, SUM(LENGTH(data)) AS size FROM topic_images WHERE data IS NOT NULL GROUP BY provider", month, Date.parse(today + "T00:00:00Z")),
    all(env, "SELECT strftime('%Y-%m-%d', updated / 1000, 'unixepoch') AS day, provider, COUNT(*) AS n FROM topic_images WHERE data IS NOT NULL AND updated >= ?1 GROUP BY day, provider", Date.parse(from + "T00:00:00Z")),
    all(env, "SELECT k FROM topic_images WHERE data IS NOT NULL AND k NOT LIKE 'v1:s:%' AND k NOT LIKE 'v1:c:%'"),
    all(env, "SELECT COUNT(*) AS n, SUM(fails > 0) AS failed FROM topic_images WHERE data IS NULL"),
    readCharges(env),
    pollinationsBalance(env),
    hordeAccount(env),
    cfUsageReport(env, force).catch(() => ({ available: false })),
  ]);

  const price = Number(env.POLLINATIONS_IMAGE_COST) > 0 ? Number(env.POLLINATIONS_IMAGE_COST) : DEFAULT_COST;
  const neuronsUsed = cf.available ? cf.meters.neurons.used : null;
  const neuronsMax = cf.available ? cf.limits.neurons : 10000;
  const enabled = { cloudflare: !!env.AI, pollinations: !!env.POLLINATIONS_API_KEY, horde: true };

  const providers = names.map((name) => {
    const t = limits.find((r) => r.k === name && r.day === today);
    const b = built.find((r) => r.provider === name) || {};
    const tried = t?.n || 0;
    const resting = t && t.until > now ? t.until : 0;
    let left = Math.max(0, CAPS[name] - tried);
    if (name === "cloudflare" && neuronsUsed != null) left = Math.min(left, Math.max(0, Math.floor((neuronsMax - neuronsUsed) / NEURONS_PER_IMAGE)));
    if (name === "pollinations" && poll.balance != null) left = Math.min(left, Math.max(0, Math.floor(poll.balance / price)));
    if (!enabled[name] || resting) left = 0;
    return { name, enabled: enabled[name], cap: CAPS[name], tried, left, resting,
      today: b.today || 0, month: b.month || 0, total: b.total || 0 };
  });

  const done = new Set(topics.map((r) => r.k));
  const fixedTotal = Object.keys(TOPICS).length;
  const fixedDone = Object.keys(TOPICS).filter((k) => done.has("v1:" + k)).length;
  const days = [];
  for (let i = 0; i < 14; i++) {
    const d = new Date(now - i * DAY_MS).toISOString().slice(0, 10);
    days.push({ day: d, rows: names.map((p) => ({
      name: p,
      made: daily.find((r) => r.day === d && r.provider === p)?.n || 0,
      tried: limits.find((r) => r.day === d && r.k === p)?.n || 0,
    })) });
  }
  const made = (k) => built.reduce((s, r) => s + (r[k] || 0), 0);

  return {
    at: now,
    providers,
    totals: { today: made("today"), month: made("month"), total: made("total"), bytes: Math.round(made("size") * 0.75) },
    fixed: { total: fixedTotal, done: fixedDone, left: fixedTotal - fixedDone },
    pending: { n: pending[0]?.n || 0, failed: pending[0]?.failed || 0 },
    pollinations: { ...poll, price,
      images_left: poll.balance != null ? Math.max(0, Math.floor(poll.balance / price)) : null,
      spent_est: (providers.find((p) => p.name === "pollinations").total) * price },
    horde,
    cloudflare: { neurons_used: neuronsUsed, neurons_max: neuronsMax,
      images_left_neurons: neuronsUsed == null ? null : Math.max(0, Math.floor((neuronsMax - neuronsUsed) / NEURONS_PER_IMAGE)) },
    charges: { list: charges.slice(-20).reverse(), total: charges.reduce((s, c) => s + (Number(c.amount) || 0), 0) },
    days,
  };
}
