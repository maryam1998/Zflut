// 💰 گزارش مالی پنل: خریدها، اشتراک‌ها، هزینه‌ی AI به تومان. نرخ دلار و قیمت‌ها در D1 (admin_settings).
import { audit } from "./admin_auth.js";
import { ensureMetricsTables } from "./metrics.js";

const all = async (env, sql, ...a) => {
  try { return (await env.TR_DB.prepare(sql).bind(...a).all()).results || []; }
  catch (e) { if (String(e).includes("no such table")) return []; throw e; }
};
const table = (env) => env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_settings (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();

function envPrices(env) {
  const out = {};
  try {
    for (const [k, v] of Object.entries(JSON.parse(env.SKU_PRICES || "{}"))) {
      const n = Number(typeof v === "number" ? v : v && v.price), c = String((v && v.currency) || "IRT").toUpperCase();
      if (n >= 0 && (c === "IRT" || c === "IRR")) out[k] = c === "IRR" ? n / 10 : n;
    }
  } catch { /* تنظیمِ نامعتبر */ }
  return out;
}

async function settings(env) {
  await table(env);
  const m = Object.fromEntries((await all(env, "SELECT k, v FROM admin_settings")).map((r) => [r.k, r.v]));
  let saved = {};
  try { saved = JSON.parse(m.sku_prices || "{}"); } catch { /* */ }
  return { rate: Number(m.usd_toman) || 0, prices: { ...envPrices(env), ...saved } };
}

/** {usd_toman} و/یا {sku, price} (تومان؛ price خالی = حذفِ قیمتِ ذخیره‌شده) */
export async function saveFinance(request, env, email) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  await table(env);
  const put = (k, v) => env.TR_DB.prepare("INSERT INTO admin_settings (k, v) VALUES (?1, ?2) ON CONFLICT(k) DO UPDATE SET v = ?2").bind(k, v).run();
  if (b.usd_toman !== undefined) {
    const n = Number(b.usd_toman);
    if (!(n > 0 && n < 1e9)) return { error: "bad_request" };
    await put("usd_toman", String(n));
  } else {
    const sku = String(b.sku || ""), n = Number(b.price);
    if (!/^[A-Za-z0-9_.-]{1,40}$/.test(sku) || (b.price !== "" && !(n >= 0 && n < 1e12))) return { error: "bad_request" };
    const r = await all(env, "SELECT v FROM admin_settings WHERE k = 'sku_prices'");
    const p = r[0] ? JSON.parse(r[0].v) : {};
    if (b.price === "") delete p[sku]; else p[sku] = n;
    await put("sku_prices", JSON.stringify(p));
  }
  await audit(env, email, "finance_set", JSON.stringify(b), request);
  return { ok: true };
}

export async function financeReport(env, r) {
  const { rate, prices } = await settings(env);
  const buys = await all(env, "SELECT date(created/1000,'unixepoch') AS day, market, sku, COUNT(*) AS n FROM iap_purchases WHERE granted = 1 GROUP BY day, market, sku");
  await ensureMetricsTables(env).catch(() => {});
  const costs = await all(env, "SELECT date AS day, service AS provider, CAST(ROUND(SUM(total_cost_usd)*1000000) AS INTEGER) AS micro FROM daily_stats GROUP BY date, service");
  const sub = (await all(env, "SELECT SUM(pro_until IS NULL OR pro_until > ?1) AS active, SUM(pro_until <= ?1) AS expired FROM entitlements WHERE plan = 'pro'", Date.now()))[0] || {};
  const zero = () => ({ count: 0, revenue: 0, unpriced: 0, usd: 0 });
  const total = zero(), range = zero(), days = {}, months = {}, markets = {}, providers = {}, skus = {};
  const inRange = (d) => d >= r.from && d <= r.to;
  const buckets = (d) => [total, ...(inRange(d) ? [range, (days[d] ||= zero())] : []), (months[d.slice(0, 7)] ||= zero())];
  for (const x of buys) {
    const known = prices[x.sku] !== undefined, sum = known ? prices[x.sku] * x.n : 0;
    skus[x.sku] = known ? prices[x.sku] : null;
    const m = (markets[x.market] ||= { total: zero(), range: zero() });
    for (const t of [...buckets(x.day), m.total, ...(inRange(x.day) ? [m.range] : [])]) {
      t.count += x.n; t.revenue += sum; if (!known) t.unpriced += x.n;
    }
  }
  for (const x of costs) {
    const usd = (x.micro || 0) / 1e6;
    for (const t of buckets(x.day)) t.usd += usd;
    if (!usd) continue;
    const p = (providers[x.provider || "—"] ||= { total: 0, range: 0 });
    p.total += usd; if (inRange(x.day)) p.range += usd;
  }
  for (const k of Object.keys(prices)) skus[k] = prices[k];
  return { range_dates: { from: r.from, to: r.to }, rate, total, range, days, months, markets, providers, skus,
    subs: { active: sub.active || 0, expired: sub.expired || 0 } };
}
