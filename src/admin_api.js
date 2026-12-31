// ---------------------------------------------------------------------------
// 📊 API پنلِ All Ling One Admin  (/admin/api/*)  — فقط‌خواندنی، فقط برای مدیرِ واردشده
//
//  همه‌ی اعداد از دیتابیسِ واقعی (D1) و Supabase Admin API می‌آیند؛ هیچ داده‌ی نمونه‌ای وجود ندارد.
//  اگر منبعی در دسترس نباشد (جدول هنوز ساخته نشده / کلیدِ Supabase ست نشده) همان منبع «available:false» با دلیل برمی‌گرداند.
//
//  Secretهای لازم:  SUPABASE_SERVICE_KEY  (فقط سمتِ Worker؛ هرگز به مرورگر/اپ نمی‌رود)
//  Varsِ اختیاری :  ADMIN_PANEL_EMAILS ، SKU_PRICES  (مثلاً {"pro_1m":{"price":150000,"currency":"IRT"}})
// ---------------------------------------------------------------------------
import { requireAdmin, handleLogin, handleLogout, audit } from "./admin_auth.js";
import { ensureEventTables } from "./events.js";
import { ensureMetricsTables, modelOf } from "./metrics.js";
import * as content from "./admin_content.js";
import { financeReport, saveFinance } from "./admin_finance.js";
import { aiConfigReport, saveAiConfig } from "./ai_config.js";
import { subReport, saveSub } from "./admin_subs.js";
import { readPromo, savePromo } from "./promo.js";
import { listAds, saveAd } from "./ads.js";
import { convReport } from "./conv_stats.js";
import { supabaseUsage } from "./admin_supabase.js";
import { cfUsageReport, cfAiRange } from "./cf_usage.js";
import { canManageMarkets, marketsReport, saveMarkets } from "./admin_markets.js";
import { storeReport, saveStore } from "./admin_store.js";
import { PANEL_HTML } from "./admin_panel.js";
import { imageReport, saveImageCharge } from "./admin_images.js";

const D = /^\d{4}-\d{2}-\d{2}$/;
const DAY_MS = 86400000;

function jr(obj, status = 200, extra) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", ...(extra || {}) },
  });
}

const todayStr = () => new Date().toISOString().slice(0, 10);
const shiftDay = (s, n) => new Date(Date.parse(s + "T00:00:00Z") + n * DAY_MS).toISOString().slice(0, 10);

function range(url) {
  const to = D.test(url.searchParams.get("to") || "") ? url.searchParams.get("to") : todayStr();
  let from = D.test(url.searchParams.get("from") || "") ? url.searchParams.get("from") : shiftDay(to, -6);
  if (from > to) from = to;
  if (Date.parse(to) - Date.parse(from) > 400 * DAY_MS) from = shiftDay(to, -400);
  return { from, to, fromMs: Date.parse(from + "T00:00:00Z"), toMs: Date.parse(to + "T00:00:00Z") + DAY_MS - 1 };
}

/** اجرای امنِ یک کوئری؛ خطا (مثلاً جدولِ هنوز-نساخته) → {rows:[], err} */
async function q(env, sql, args = []) {
  try {
    const r = await env.TR_DB.prepare(sql).bind(...args).all();
    return { rows: r.results || [], err: null };
  } catch (e) {
    return { rows: [], err: String(e && e.message ? e.message : e) };
  }
}
const one = async (env, sql, args) => ((await q(env, sql, args)).rows[0] || null);

// ───────────── Supabase Admin API (کاربران) ─────────────
let usersCache = { t: 0, list: null, err: null };
export async function supabaseUsers(env, force) {
  if (!env.SUPABASE_SERVICE_KEY || !env.SUPABASE_URL) return { available: false, reason: "SUPABASE_SERVICE_KEY تنظیم نشده", list: [] };
  if (!force && usersCache.list && Date.now() - usersCache.t < 5 * 60 * 1000) return { available: true, list: usersCache.list, at: usersCache.t };
  const base = String(env.SUPABASE_URL).trim().replace(/\/+$/, "");
  const key = String(env.SUPABASE_SERVICE_KEY).trim();
  const all = [];
  try {
    for (let page = 1; page <= 30; page++) {
      const r = await fetch(`${base}/auth/v1/admin/users?page=${page}&per_page=1000`, {
        headers: { apikey: key, Authorization: "Bearer " + key },
      });
      if (!r.ok) return { available: false, reason: "Supabase " + r.status, list: [] };
      const j = await r.json();
      const us = Array.isArray(j) ? j : j.users || [];
      for (const u of us) {
        all.push({
          id: u.id,
          email: u.email || "",
          created_at: u.created_at || null,
          last_sign_in_at: u.last_sign_in_at || null,
          provider: (u.app_metadata && u.app_metadata.provider) || "",
          confirmed: !!(u.email_confirmed_at || u.confirmed_at),
          banned: !!u.banned_until,
        });
      }
      if (us.length < 1000) break;
    }
  } catch (e) {
    return { available: false, reason: "Supabase unreachable", list: [] };
  }
  usersCache = { t: Date.now(), list: all, err: null };
  return { available: true, list: all, at: usersCache.t };
}

function skuPrices(env) {
  try {
    const j = env.SKU_PRICES ? JSON.parse(env.SKU_PRICES) : null;
    if (!j || typeof j !== "object") return null;
    const out = {};
    for (const [k, v] of Object.entries(j)) {
      const price = typeof v === "number" ? v : Number(v && v.price);
      if (Number.isFinite(price) && price >= 0) out[k] = { price, currency: (v && v.currency) || "" };
    }
    return Object.keys(out).length ? out : null;
  } catch {
    return null;
  }
}

// ترجمه فقط در «گزارش مصرف هوش مصنوعی» می‌آید، نه در رتبه‌بندیِ محبوبیت.
// other = درخواستِ /api/generate بدونِ X-Feature (عمدتاً ترجمه/بازبینی)؛ امکانِ قابل‌مشاهده برای کاربر نیست.
const NOT_POPULAR = " AND feature NOT IN ('translate','other') AND user_id LIKE 'h:%'"; // h: = آمارِ بی‌نامِ حداکثر ۱۰۰ کاربر

// ───────────── Overview ─────────────
async function overview(env, url) {
  const r = range(url);
  const now = Date.now();
  await ensureEventTables(env).catch(() => {});
  await ensureMetricsTables(env).catch(() => {});

  const su = await supabaseUsers(env);
  let users = { available: su.available, reason: su.reason || null };
  if (su.available) {
    const l = su.list;
    users = {
      available: true,
      total: l.length,
      new_in_range: l.filter((u) => u.created_at && Date.parse(u.created_at) >= r.fromMs && Date.parse(u.created_at) <= r.toMs).length,
      signed_in_range: l.filter((u) => u.last_sign_in_at && Date.parse(u.last_sign_in_at) >= r.fromMs && Date.parse(u.last_sign_in_at) <= r.toMs).length,
    };
  }

  const today = todayStr();
  const act = async (from) => Number((await one(env, "SELECT COUNT(DISTINCT user_id) AS n FROM usage_user_daily WHERE day >= ?1 AND day <= ?2", [from, today])) ?.n || 0);
  const started = await one(env, "SELECT v FROM usage_meta WHERE k = 'events_started'");
  const activeRange = await one(env, "SELECT COUNT(DISTINCT user_id) AS n, COALESCE(SUM(n),0) AS uses FROM usage_user_daily WHERE day >= ?1 AND day <= ?2", [r.from, r.to]);
  const series = await q(env, "SELECT day, COUNT(DISTINCT user_id) AS users, SUM(n) AS uses FROM usage_user_daily WHERE day >= ?1 AND day <= ?2 GROUP BY day ORDER BY day", [r.from, r.to]);
  const top = await q(env, "SELECT feature, SUM(n) AS uses, COUNT(DISTINCT user_id) AS users FROM usage_user_daily WHERE day >= ?1 AND day <= ?2" + NOT_POPULAR + " GROUP BY feature ORDER BY uses DESC LIMIT 6", [r.from, r.to]);

  const rd = [r.from, r.to];
  await ensureMetricsTables(env).catch(() => {});
  const ai = await one(env, "SELECT COALESCE(SUM(request_count),0) AS requests, COALESCE(SUM(fail_count),0) AS failed, COALESCE(SUM(cached_count),0) AS cached, COALESCE(SUM(in_tok),0) AS in_tok, COALESCE(SUM(out_tok),0) AS out_tok, CAST(ROUND(COALESCE(SUM(total_cost_usd),0)*1000000) AS INTEGER) AS cost_micro FROM daily_stats WHERE date >= ?1 AND date <= ?2", rd);
  const aiStart = await one(env, "SELECT CAST(strftime('%s', MIN(date)) AS INTEGER)*1000 AS t FROM daily_stats");
  const aiSeries = await q(env, "SELECT date AS day, SUM(request_count) AS requests, SUM(fail_count) AS failed, CAST(ROUND(COALESCE(SUM(total_cost_usd),0)*1000000) AS INTEGER) AS cost_micro FROM daily_stats WHERE date >= ?1 AND date <= ?2 GROUP BY date ORDER BY date", rd);

  const pro = await one(env, "SELECT COUNT(*) AS n FROM entitlements WHERE plan = 'pro' AND (pro_until IS NULL OR pro_until > ?1)", [now]);
  const purch = await q(env, "SELECT sku, market, COUNT(*) AS n FROM iap_purchases WHERE granted = 1 AND created >= ?1 AND created <= ?2 GROUP BY sku, market", [r.fromMs, r.toMs]);
  const prices = skuPrices(env);
  let revenue = { configured: !!prices, purchases: purch.rows, total: null, currency: null, unpriced: [] };
  if (prices) {
    let total = 0; const cur = new Set();
    for (const p of purch.rows) {
      const pr = prices[p.sku];
      if (!pr) { revenue.unpriced.push(p.sku); continue; }
      total += pr.price * p.n;
      if (pr.currency) cur.add(pr.currency);
    }
    revenue.total = total;
    revenue.currency = [...cur].join("/");
  }

  return {
    range: r,
    users,
    active: {
      since: started ? started.v : null,
      today: await act(today),
      d7: await act(shiftDay(today, -6)),
      d30: await act(shiftDay(today, -29)),
      in_range: Number(activeRange ? activeRange.n : 0),
      uses_in_range: Number(activeRange ? activeRange.uses : 0),
      series: series.rows,
    },
    top_features: top.rows,
    ai: { ...(ai || {}), since: aiStart ? aiStart.t : null, series: aiSeries.rows },
    subscriptions: { pro_active: pro ? Number(pro.n) : 0 },
    revenue,
  };
}

// ───────────── AI report ─────────────
function csvCell(v) {
  const s = String(v ?? "");
  return /[",\n]/.test(s) || /^[=+\-@]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
}

async function aiReport(env, url) {
  await ensureMetricsTables(env).catch(() => {});
  const r = range(url);
  const feature = (url.searchParams.get("feature") || "").toLowerCase();
  const provider = (url.searchParams.get("provider") || "").toLowerCase();
  const okf = url.searchParams.get("ok");
  const qs = (url.searchParams.get("q") || "").trim().toLowerCase().slice(0, 100);
  const where = ["day >= ?1", "day <= ?2"]; // بازه همیشه روزِ کاملِ UTC است
  const args = [r.from, r.to];
  // لاگِ ریز: فقط ناموفق‌های ۷ روزِ اخیر
  const rWhere = ["ok = 0", "ts >= ?1"];
  const rArgs = [Date.now() - 7 * DAY_MS];
  const addTo = (w, a, cond, v) => { a.push(v); w.push(cond.replaceAll("?", "?" + a.length)); };
  const add = (cond, v) => { addTo(where, args, cond, v); addTo(rWhere, rArgs, cond, v); };
  if (/^[a-z0-9_]{1,32}$/.test(feature)) add("feature = ?", feature);
  if (/^([a-z0-9_]{1,24}|n\/a)$/.test(provider)) add("provider = ?", provider);
  if (qs) add("(lower(email) LIKE ? OR user_id LIKE ?)", "%" + qs.replace(/[%_]/g, "") + "%");
  // daily_stats با همان نامِ ستون‌ها؛ فیلترِ موفق/ناموفق روی شمارنده‌ها اعمال می‌شود
  const n = okf === "1" ? "success_count" : okf === "0" ? "fail_count" : "request_count";
  const T = `(SELECT date AS day, user_id, email, feature, service AS provider, ${n} AS n, ` +
    `${okf === "1" ? "0" : "fail_count"} AS failed, ${okf === "0" ? "0" : "cached_count"} AS cached, ` +
    `${okf === "0" ? "0" : "in_tok"} AS in_tok, ${okf === "0" ? "0" : "out_tok"} AS out_tok, ` +
    `${okf === "0" ? "0" : "total_cost_usd"} AS cost, ms_sum, ms_n FROM daily_stats)`;
  const W = where.join(" AND ") + " AND n > 0";
  const base = args.slice();

  if (url.searchParams.get("format") === "csv") {
    const rows = (await q(env, `SELECT datetime(ts/1000,'unixepoch') AS time_utc, email, user_id, feature, provider, model, cached, ok, in_tok, out_tok, cost_micro, ms FROM ai_request_log WHERE ${["day >= ?1", "day <= ?2", "ok = 0", ...rWhere.slice(2).map((c) => c.replace(/\?(\d+)/g, (_, i) => "?" + (Number(i) + 1)))].join(" AND ")} ORDER BY ts DESC, id DESC LIMIT 5000`, [r.from, r.to, ...rArgs.slice(1)])).rows;
    const head = ["time_utc", "email", "user_id", "feature", "provider", "model", "cached", "ok", "in_tok", "out_tok", "cost_usd", "ms"];
    const lines = [head.join(",")].concat(rows.map((x) => [x.time_utc, x.email, x.user_id, x.feature, x.provider, x.model, x.cached, x.ok, x.in_tok, x.out_tok, (x.cost_micro / 1e6).toFixed(6), x.ms].map(csvCell).join(",")));
    return new Response("\ufeff" + lines.join("\n"), { headers: { "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": `attachment; filename="ai-${r.from}_${r.to}.csv"`, "Cache-Control": "no-store" } });
  }

  const page = Math.max(1, Math.min(1000, Number(url.searchParams.get("page")) || 1));
  const limit = 50;
  const SUMS = "SUM(n) AS requests, SUM(failed) AS failed, SUM(cached) AS cached, SUM(in_tok) AS in_tok, SUM(out_tok) AS out_tok, CAST(ROUND(COALESCE(SUM(cost),0)*1000000) AS INTEGER) AS cost_micro";
  const AVG = "COALESCE(SUM(ms_sum)*1.0/NULLIF(SUM(ms_n),0),0) AS avg_ms";
  const totals = await one(env, `SELECT ${SUMS}, ${AVG} FROM ${T} WHERE ${W}`, base);
  if (totals) for (const k of ["requests", "failed", "cached", "in_tok", "out_tok"]) totals[k] = Number(totals[k] || 0);
  const byFeature = await q(env, `SELECT feature, ${SUMS}, ${AVG} FROM ${T} WHERE ${W} GROUP BY feature ORDER BY requests DESC`, base);
  const byModel = await q(env, `SELECT provider, ${SUMS} FROM ${T} WHERE ${W} GROUP BY provider ORDER BY requests DESC`, base);
  for (const m of byModel.rows) m.model = modelOf(env, m.provider);
  const byDay = await q(env, `SELECT day, ${SUMS} FROM ${T} WHERE ${W} GROUP BY day ORDER BY day`, base);
  const byUser = await q(env, `SELECT user_id, MAX(email) AS email, SUM(n) AS requests, CAST(ROUND(SUM(cost)*1000000) AS INTEGER) AS cost_micro FROM ${T} WHERE ${W} GROUP BY user_id ORDER BY SUM(cost) DESC, requests DESC LIMIT 10`, base);
  const recent = await q(env, `SELECT ts, email, user_id, feature, provider, model, cached, ok, in_tok, out_tok, cost_micro, ms FROM ai_request_log WHERE ${rWhere.join(" AND ")} ORDER BY ts DESC LIMIT ${limit} OFFSET ${(page - 1) * limit}`, rArgs);
  const first = await one(env, "SELECT CAST(strftime('%s', MIN(date)) AS INTEGER)*1000 AS t FROM daily_stats");
  // ☁️ Cloudflare: مستقل از فیلترها؛ خطای آن نباید بقیه‌ی گزارش را خراب کند
  const cloudflare = await cfAiRange(env, r.from, r.to).catch((e) => ({ available: true, err: String((e && e.message) || e) }));
  const cfChain = await one(env, "SELECT COALESCE(SUM(request_count),0) AS n FROM daily_stats WHERE date >= ?1 AND date <= ?2 AND service = 'cloudflareai'", [r.from, r.to]);
  cloudflare.chain_calls = cfChain ? Number(cfChain.n) : 0;
  return { cloudflare, range: r, since: first ? first.t : null, page, page_size: limit, totals, by_feature: byFeature.rows, by_model: byModel.rows, by_day: byDay.rows, top_users: byUser.rows, recent: recent.rows, table_missing: !totals };
}

// ───────────── پرمصرف‌ها ─────────────
async function heavyUsers(env, url) {
  await ensureMetricsTables(env).catch(() => {});
  const all = url.searchParams.get("mode") !== "range";
  const r = range(url);
  const email = (t) => `(SELECT email FROM daily_stats d WHERE d.user_id = ${t}.user_id AND d.email != '' LIMIT 1) AS email`;
  const res = all
    ? await q(env, `SELECT user_id, ${email("t")}, total_requests AS requests, total_cost_usd AS cost_usd, last_request_at FROM user_totals t ORDER BY total_cost_usd DESC LIMIT 50`)
    : await q(env, `SELECT user_id, ${email("t")}, SUM(requests) AS requests, SUM(cost_usd) AS cost_usd FROM user_daily t WHERE date >= ?1 AND date <= ?2 GROUP BY user_id ORDER BY SUM(cost_usd) DESC, SUM(requests) DESC LIMIT 50`, [r.from, r.to]);
  return { mode: all ? "all" : "range", range: r, users: res.rows, error: res.err };
}

// ───────────── Popularity ─────────────
function kindClause(kind) {
  if (kind === "tabs") return " AND feature LIKE 'tab\\_%' ESCAPE '\\'";
  if (kind === "ai") return " AND feature NOT LIKE 'tab\\_%' ESCAPE '\\'";
  return "";
}

async function popularity(env, url) {
  await ensureEventTables(env).catch(() => {});
  const r = range(url);
  const kind = url.searchParams.get("kind") || "all";
  const KC = NOT_POPULAR + kindClause(kind);
  const started = await one(env, "SELECT v FROM usage_meta WHERE k = 'events_started'");
  const rows = await q(env, `SELECT feature, SUM(n) AS uses, SUM(ok_n) AS ok_uses, COUNT(DISTINCT user_id) AS users FROM usage_user_daily WHERE day >= ?1 AND day <= ?2${KC} GROUP BY feature ORDER BY uses DESC`, [r.from, r.to]);
  const total = rows.rows.reduce((s, x) => s + Number(x.uses), 0);
  const tu = await one(env, `SELECT COUNT(DISTINCT user_id) AS n FROM usage_user_daily WHERE day >= ?1 AND day <= ?2${KC}`, [r.from, r.to]);
  const ranking = rows.rows.map((x, i) => ({ rank: i + 1, feature: x.feature, uses: Number(x.uses), ok_uses: Number(x.ok_uses), users: Number(x.users), pct: total ? (Number(x.uses) * 100) / total : 0 }));
  return { range: r, kind, since: started ? started.v : null, total_uses: total, total_users: tu ? Number(tu.n) : 0, ranking, error: rows.err };
}

async function popularityDetail(env, url) {
  await ensureEventTables(env).catch(() => {});
  const r = range(url);
  const feature = (url.searchParams.get("feature") || "").toLowerCase();
  if (!/^[a-z0-9_]{1,32}$/.test(feature)) return { error: "bad_feature" };
  const byDay = await q(env, "SELECT day, SUM(n) AS uses, SUM(ok_n) AS ok_uses, COUNT(DISTINCT user_id) AS users FROM usage_user_daily WHERE feature = ?1 AND day >= ?2 AND day <= ?3 AND user_id LIKE 'h:%' GROUP BY day ORDER BY day", [feature, r.from, r.to]);
  const ops = await q(env, "SELECT op, COUNT(*) AS n, SUM(ok) AS ok_n, src FROM usage_events WHERE feature = ?1 AND day >= ?2 AND day <= ?3 GROUP BY op, src ORDER BY n DESC", [feature, r.from, r.to]);
  return { range: r, feature, by_day: byDay.rows, ops: ops.rows, top_users: [] }; // آمار بی‌نام است
}


// ═════════════════════════════ مرحله ۲: کاربران، اشتراک‌ها، پرداخت‌ها، اعتبارها ═════════════════════════════
// همه فقط‌خواندنی. منبع: Supabase Admin API (کاربران) + D1 (entitlements, iap_purchases, user_credits, devices, …).
const UUID_RE = /^[0-9a-f-]{36}$/i;
const PAGE = 50;

function proStatus(e, now) {
  if (!e || e.plan !== "pro") return "free";
  return !e.pro_until || e.pro_until > now ? "pro" : "expired";
}
async function emailMapOf(env) {
  const su = await supabaseUsers(env);
  return { su, map: new Map((su.list || []).map((u) => [u.id, u.email])) };
}
function idsMatching(list, qs) {
  const t = qs.toLowerCase();
  return list.filter((u) => (u.email || "").toLowerCase().includes(t) || u.id === qs || u.id.startsWith(t)).slice(0, 300).map((u) => u.id);
}
async function ensureCreditTables(env) {
  await env.TR_DB.batch([
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS user_credits (user_id TEXT NOT NULL, month TEXT NOT NULL, used INTEGER NOT NULL DEFAULT 0, capped_at INTEGER, PRIMARY KEY (user_id, month))"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS user_credit_features (user_id TEXT NOT NULL, month TEXT NOT NULL, feature TEXT NOT NULL, credits INTEGER NOT NULL DEFAULT 0, calls INTEGER NOT NULL DEFAULT 0, free_calls INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (user_id, month, feature))"),
  ]).catch(() => {});
}
const creditCap = (env) => (Number(env.PRO_MONTHLY_CREDITS) > 0 ? Math.floor(Number(env.PRO_MONTHLY_CREDITS)) : 9000);

async function usersList(env, url) {
  await ensureEventTables(env).catch(() => {});
  const su = await supabaseUsers(env, url.searchParams.get("refresh") === "1");
  if (!su.available) return { available: false, reason: su.reason };
  const now = Date.now();
  const ent = await q(env, "SELECT user_id, plan, pro_until, source FROM entitlements");
  const entMap = new Map(ent.rows.map((e) => [e.user_id, e]));
  const act = await q(env, "SELECT user_id, MAX(day) AS last_day, SUM(n) AS uses FROM usage_user_daily GROUP BY user_id");
  const actMap = new Map(act.rows.map((a) => [a.user_id, a]));
  let rows = su.list.map((u) => {
    const e = entMap.get(u.id);
    const a = actMap.get(u.id);
    return { id: u.id, email: u.email, provider: u.provider, created_at: u.created_at, last_sign_in_at: u.last_sign_in_at, banned: u.banned,
      status: proStatus(e, now), pro_until: e ? e.pro_until : null, source: e ? e.source : null,
      last_day: a ? a.last_day : null, uses: a ? Number(a.uses) : 0 };
  });
  const summary = { total: rows.length, pro: rows.filter((x) => x.status === "pro").length, expired: rows.filter((x) => x.status === "expired").length, free: rows.filter((x) => x.status === "free").length };
  const qs = (url.searchParams.get("q") || "").trim().slice(0, 100);
  if (qs) { const t = qs.toLowerCase(); rows = rows.filter((x) => (x.email || "").toLowerCase().includes(t) || x.id === qs || x.id.startsWith(t)); }
  const st = url.searchParams.get("status") || "all";
  if (["pro", "expired", "free"].includes(st)) rows = rows.filter((x) => x.status === st);
  const sort = url.searchParams.get("sort") || "joined";
  const ts = (x) => (x ? Date.parse(x) || 0 : 0);
  if (sort === "signin") rows.sort((a, b) => ts(b.last_sign_in_at) - ts(a.last_sign_in_at));
  else if (sort === "uses") rows.sort((a, b) => b.uses - a.uses);
  else rows.sort((a, b) => ts(b.created_at) - ts(a.created_at));
  const page = Math.max(1, Math.min(2000, Number(url.searchParams.get("page")) || 1));
  return { available: true, cached_at: su.at, summary, matching: rows.length, page, page_size: PAGE, rows: rows.slice((page - 1) * PAGE, page * PAGE) };
}

async function userDetail(env, url, admin, request) {
  const id = url.searchParams.get("id") || "";
  if (!UUID_RE.test(id)) return { error: "bad_id" };
  await ensureEventTables(env).catch(() => {});
  await ensureMetricsTables(env).catch(() => {});
  await ensureCreditTables(env);
  const now = Date.now();
  // پروفایلِ تازه از Supabase (اگر در دسترس نبود، از کشِ فهرست)
  let profile = null, pReason = null;
  if (env.SUPABASE_SERVICE_KEY && env.SUPABASE_URL) {
    try {
      const base = String(env.SUPABASE_URL).trim().replace(/\/+$/, "");
      const key = String(env.SUPABASE_SERVICE_KEY).trim();
      const r = await fetch(`${base}/auth/v1/admin/users/${id}`, { headers: { apikey: key, Authorization: "Bearer " + key } });
      if (r.ok) {
        const u = await r.json();
        profile = { id: u.id, email: u.email || "", phone: u.phone || "", created_at: u.created_at || null, last_sign_in_at: u.last_sign_in_at || null,
          provider: (u.app_metadata && u.app_metadata.provider) || "", providers: (u.app_metadata && u.app_metadata.providers) || [],
          confirmed: !!(u.email_confirmed_at || u.confirmed_at), banned: !!u.banned_until };
      } else pReason = "Supabase " + r.status;
    } catch { pReason = "Supabase unreachable"; }
  } else pReason = "SUPABASE_SERVICE_KEY تنظیم نشده";
  const ent = await one(env, "SELECT plan, pro_until, source, note, updated FROM entitlements WHERE user_id = ?1", [id]);
  const purchases = await q(env, "SELECT k, market, sku, months, purchase_time, granted, pro_until, created FROM iap_purchases WHERE user_id = ?1 ORDER BY created DESC LIMIT 100", [id]);
  const months = await q(env, "SELECT month, used, capped_at FROM user_credits WHERE user_id = ?1 ORDER BY month DESC LIMIT 6", [id]);
  const lastMonth = months.rows[0] ? months.rows[0].month : null;
  const cfeat = lastMonth ? await q(env, "SELECT feature, credits, calls, free_calls FROM user_credit_features WHERE user_id = ?1 AND month = ?2 ORDER BY credits DESC", [id, lastMonth]) : { rows: [] };
  const d30 = shiftDay(todayStr(), -29);
  const usage = await q(env, "SELECT feature, SUM(n) AS uses, MAX(day) AS last_day FROM usage_user_daily WHERE user_id = ?1 AND day >= ?2 GROUP BY feature ORDER BY uses DESC", [id, d30]);
  const tot = await one(env, "SELECT MAX(day) AS last_day, SUM(n) AS uses, MIN(day) AS first_day FROM usage_user_daily WHERE user_id = ?1", [id]);
  await ensureMetricsTables(env).catch(() => {});
  const ai = await q(env, "SELECT feature, SUM(request_count) AS requests, SUM(fail_count) AS failed, CAST(ROUND(COALESCE(SUM(total_cost_usd),0)*1000000) AS INTEGER) AS cost_micro FROM daily_stats WHERE user_id = ?1 GROUP BY feature ORDER BY requests DESC", [id]);
  const devices = await q(env, "SELECT type, model, created, last_seen, revoked FROM devices WHERE user_id = ?1 ORDER BY last_seen DESC LIMIT 10", [id]);
  const community = await q(env, "SELECT kind, visibility, status, COUNT(*) AS n FROM community_items WHERE owner = ?1 GROUP BY kind, visibility, status", [id]);
  const events = await q(env, "SELECT ts, feature, op, ok, src FROM usage_events WHERE user_id = ?1 ORDER BY ts DESC LIMIT 20", [id]);
  if (!profile && !ent && !purchases.rows.length && !tot && !months.rows.length) return { error: "not_found", reason: pReason };
  await audit(env, admin.email, "view_user", id, request);
  return {
    id, profile, profile_reason: pReason,
    subscription: { status: proStatus(ent, now), plan: ent ? ent.plan : null, pro_until: ent ? ent.pro_until : null, source: ent ? ent.source : null, note: ent ? ent.note : null, updated: ent ? ent.updated : null },
    purchases: purchases.rows.map((p) => ({ ...p, k: String(p.k).slice(0, 10) + "…" })),
    credits: { cap: creditCap(env), months: months.rows, features: cfeat.rows, features_month: lastMonth },
    activity: { first_day: tot ? tot.first_day : null, last_day: tot ? tot.last_day : null, uses: tot ? Number(tot.uses || 0) : 0, by_feature_30d: usage.rows, recent: events.rows },
    ai: ai.rows, devices: devices.rows, community: community.rows,
  };
}

async function paymentsList(env, url) {
  const r = range(url);
  const where = ["created >= ?1", "created <= ?2"];
  const args = [r.fromMs, r.toMs];
  const add = (cond, v) => { args.push(v); where.push(cond.replace("?", "?" + args.length)); };
  const market = url.searchParams.get("market") || "";
  if (market === "bazaar" || market === "myket") add("market = ?", market);
  const sku = url.searchParams.get("sku") || "";
  if (/^[A-Za-z0-9_.-]{1,40}$/.test(sku)) add("sku = ?", sku);
  const st = url.searchParams.get("status");
  if (st === "1" || st === "0") add("granted = ?", Number(st));
  const { su, map } = await emailMapOf(env);
  const qs = (url.searchParams.get("q") || "").trim().slice(0, 100);
  if (qs) {
    const ids = UUID_RE.test(qs) ? [qs] : idsMatching(su.list || [], qs);
    if (!ids.length) return { range: r, page: 1, page_size: PAGE, totals: { count: 0, granted: 0, pending: 0 }, by_sku: [], rows: [], revenue: { configured: !!skuPrices(env) }, users_available: su.available };
    const ph = ids.map((x) => { args.push(x); return "?" + args.length; }).join(",");
    where.push(`user_id IN (${ph})`);
  }
  const W = where.join(" AND ");
  const base = args.slice();
  const tot = await one(env, `SELECT COUNT(*) AS count, COALESCE(SUM(granted),0) AS granted FROM iap_purchases WHERE ${W}`, base);
  const bySku = await q(env, `SELECT sku, market, COUNT(*) AS n, SUM(granted) AS granted, MAX(months) AS months FROM iap_purchases WHERE ${W} GROUP BY sku, market ORDER BY n DESC`, base);
  const prices = skuPrices(env);
  const revenue = { configured: !!prices, total: null, currency: "", unpriced: [] };
  if (prices) {
    let t = 0; const cur = new Set();
    for (const x of bySku.rows) { const pr = prices[x.sku]; if (!pr) { if (!revenue.unpriced.includes(x.sku)) revenue.unpriced.push(x.sku); continue; } t += pr.price * Number(x.granted); if (pr.currency) cur.add(pr.currency); }
    revenue.total = t; revenue.currency = [...cur].join("/");
  }
  const sel = "k, user_id, market, sku, months, purchase_time, granted, pro_until, created";
  if (url.searchParams.get("format") === "csv") {
    const rows = (await q(env, `SELECT ${sel} FROM iap_purchases WHERE ${W} ORDER BY created DESC LIMIT 5000`, base)).rows;
    const head = ["created_utc", "email", "user_id", "market", "sku", "months", "purchase_time_utc", "granted", "pro_until_utc"];
    const iso = (ms) => (ms ? new Date(Number(ms)).toISOString() : "");
    const lines = [head.join(",")].concat(rows.map((x) => [iso(x.created), map.get(x.user_id) || "", x.user_id, x.market, x.sku, x.months, iso(x.purchase_time), x.granted, iso(x.pro_until)].map(csvCell).join(",")));
    return new Response("\ufeff" + lines.join("\n"), { headers: { "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": `attachment; filename="payments-${r.from}_${r.to}.csv"`, "Cache-Control": "no-store" } });
  }
  const page = Math.max(1, Math.min(1000, Number(url.searchParams.get("page")) || 1));
  const rows = await q(env, `SELECT ${sel} FROM iap_purchases WHERE ${W} ORDER BY created DESC LIMIT ${PAGE} OFFSET ${(page - 1) * PAGE}`, base);
  return {
    range: r, page, page_size: PAGE, users_available: su.available,
    totals: { count: tot ? Number(tot.count) : 0, granted: tot ? Number(tot.granted) : 0, pending: tot ? Number(tot.count) - Number(tot.granted) : 0 },
    by_sku: bySku.rows, revenue,
    rows: rows.rows.map((x) => ({ ...x, k: String(x.k).slice(0, 10) + "…", email: map.get(x.user_id) || "" })),
  };
}

async function subsList(env, url) {
  const now = Date.now();
  const { su, map } = await emailMapOf(env);
  const st = url.searchParams.get("status") || "active";
  let cond = "plan = 'pro'";
  const args = [];
  if (st === "active") { args.push(now); cond += " AND (pro_until IS NULL OR pro_until > ?1)"; }
  else if (st === "expired") { args.push(now); cond += " AND pro_until IS NOT NULL AND pro_until <= ?1"; }
  const qs = (url.searchParams.get("q") || "").trim().slice(0, 100);
  if (qs) {
    const ids = UUID_RE.test(qs) ? [qs] : idsMatching(su.list || [], qs);
    if (!ids.length) return { users_available: su.available, page: 1, page_size: PAGE, total: 0, sources: [], rows: [] };
    const ph = ids.map((x) => { args.push(x); return "?" + args.length; }).join(",");
    cond += ` AND user_id IN (${ph})`;
  }
  const total = await one(env, `SELECT COUNT(*) AS n FROM entitlements WHERE ${cond}`, args);
  const sources = await q(env, `SELECT COALESCE(source,'') AS source, COUNT(*) AS n FROM entitlements WHERE ${cond} GROUP BY source ORDER BY n DESC`, args);
  const page = Math.max(1, Math.min(1000, Number(url.searchParams.get("page")) || 1));
  const rows = await q(env, `SELECT user_id, plan, pro_until, source, note, updated FROM entitlements WHERE ${cond} ORDER BY updated DESC LIMIT ${PAGE} OFFSET ${(page - 1) * PAGE}`, args);
  return { users_available: su.available, status: st, page, page_size: PAGE, total: total ? Number(total.n) : 0, sources: sources.rows, rows: rows.rows.map((x) => ({ ...x, email: map.get(x.user_id) || "" })) };
}

async function creditsList(env, url) {
  await ensureCreditTables(env);
  const month = /^\d{4}-\d{2}$/.test(url.searchParams.get("month") || "") ? url.searchParams.get("month") : new Date().toISOString().slice(0, 7);
  const cap = creditCap(env);
  const { su, map } = await emailMapOf(env);
  const sort = url.searchParams.get("sort") || "used";
  const order = sort === "capped" ? "capped_at IS NULL, capped_at ASC" : "used DESC";
  const args = [month];
  let cond = "month = ?1";
  const qs = (url.searchParams.get("q") || "").trim().slice(0, 100);
  if (qs) {
    const ids = UUID_RE.test(qs) ? [qs] : idsMatching(su.list || [], qs);
    if (!ids.length) return { month, cap, users_available: su.available, page: 1, page_size: PAGE, total: 0, rows: [], totals: {}, feature_totals: [] };
    const ph = ids.map((x) => { args.push(x); return "?" + args.length; }).join(",");
    cond += ` AND user_id IN (${ph})`;
  }
  const tot = await one(env, `SELECT COUNT(*) AS users, COALESCE(SUM(used),0) AS used, COALESCE(SUM(capped_at IS NOT NULL),0) AS capped FROM user_credits WHERE ${cond}`, args);
  const page = Math.max(1, Math.min(1000, Number(url.searchParams.get("page")) || 1));
  const rows = await q(env, `SELECT user_id, used, capped_at FROM user_credits WHERE ${cond} ORDER BY ${order} LIMIT ${PAGE} OFFSET ${(page - 1) * PAGE}`, args);
  const ids = rows.rows.map((x) => x.user_id);
  let feats = [];
  if (ids.length) feats = (await q(env, `SELECT user_id, feature, credits, calls, free_calls FROM user_credit_features WHERE month = ?1 AND user_id IN (${ids.map((_, i) => "?" + (i + 2)).join(",")})`, [month, ...ids])).rows;
  const byUser = new Map();
  for (const f of feats) { if (!byUser.has(f.user_id)) byUser.set(f.user_id, []); byUser.get(f.user_id).push(f); }
  const ft = await q(env, "SELECT feature, SUM(credits) AS credits, SUM(calls) AS calls, SUM(free_calls) AS free_calls FROM user_credit_features WHERE month = ?1 GROUP BY feature ORDER BY credits DESC", [month]);
  return {
    month, cap, users_available: su.available, page, page_size: PAGE, total: tot ? Number(tot.users) : 0,
    totals: { used: tot ? Number(tot.used) : 0, capped: tot ? Number(tot.capped) : 0 },
    feature_totals: ft.rows,
    rows: rows.rows.map((x) => ({ user_id: x.user_id, email: map.get(x.user_id) || "", used: x.used, pct: Math.round((x.used / cap) * 100), capped_at: x.capped_at,
      features: (byUser.get(x.user_id) || []).sort((a, b) => b.credits - a.credits) })),
  };
}

// ───────────── Router ─────────────
export async function handleAdminApi(request, env, url) {
  const path = url.pathname.replace(/^\/admin\/api\//, "");
  if (path === "login" && request.method === "POST") {
    if (request.headers.get("X-Admin-Req") !== "1") return jr({ error: "forbidden" }, 403);
    return handleLogin(request, env);
  }
  if (path === "logout" && request.method === "POST") return handleLogout();

  if (request.headers.get("X-Admin-Req") !== "1") return jr({ error: "forbidden" }, 403); // ضدِ CSRF
  const admin = await requireAdmin(request, env);
  if (!admin) return jr({ error: "unauthorized" }, 401);
  if (!env.TR_DB) return jr({ error: "D1 not configured" }, 500);
  if (path === "markets" || path === "store") {
    if (!canManageMarkets(env, admin.email)) return jr({ error: "forbidden" }, 403);
    if (request.method !== "GET" && request.method !== "POST") return jr({ error: "method_not_allowed" }, 405);
    try {
      const d = path === "store"
        ? (request.method === "POST" ? await saveStore(request, env, admin.email) : await storeReport(env, url))
        : (request.method === "POST" ? await saveMarkets(request, env, admin.email) : await marketsReport(env, url.searchParams.get("market")));
      return jr(d, d.error ? 400 : 200);
    } catch (e) {
      console.log("admin api error", path, String(e));
      return jr({ error: "server_error" }, 500);
    }
  }
  if (path === "finance" && request.method === "POST") {
    const d = await saveFinance(request, env, admin.email);
    return jr(d, d.error ? 400 : 200);
  }
  if (path === "ai-config" && request.method === "POST") {
    const d = await saveAiConfig(request, env, admin.email);
    return jr(d, d.error ? 400 : 200);
  }
  if (path === "user-sub" && request.method === "POST") {
    const d = await saveSub(request, env, admin.email, (await supabaseUsers(env)).list);
    return jr(d, d.error ? 400 : 200);
  }
  if (path === "promo" && request.method === "POST") {
    const d = await savePromo(request, env, admin.email);
    return jr(d, d.error ? 400 : 200);
  }
  if (path === "ads" && request.method === "POST") {
    const d = await saveAd(request, env, admin.email);
    return jr(d, d.error ? 400 : 200);
  }
  if (path === "images" && request.method === "POST") {
    const d = await saveImageCharge(request, env, admin.email);
    return jr(d, d.error ? 400 : 200);
  }
  if (request.method !== "GET") return jr({ error: "method_not_allowed" }, 405);

  try {
    if (path === "me") return jr({ email: admin.email, users_api: !!env.SUPABASE_SERVICE_KEY, markets: canManageMarkets(env, admin.email) });
    if (path === "ai-config") return jr(await aiConfigReport(env));
    if (path === "cf-usage") return jr(await cfUsageReport(env, url.searchParams.get("refresh") === "1"));
    if (path === "images") return jr(await imageReport(env, url.searchParams.get("refresh") === "1"));
    if (path === "user-sub") {
      const su = await supabaseUsers(env);
      return jr({ users_available: su.available, ...(await subReport(env, url.searchParams.get("q"), su.list)) });
    }
    if (path === "promo") return jr(await readPromo(env));
    if (path === "ads") return jr(await listAds(env));
    if (path === "supabase") return jr(await supabaseUsage(env, await supabaseUsers(env), url.searchParams.get("refresh") === "1"));
    if (path === "finance") return jr(await financeReport(env, range(url)));
    if (path === "overview") return jr(await overview(env, url));
    if (path === "ai") {
      const res = await aiReport(env, url);
      if (res instanceof Response) { await audit(env, admin.email, "export_csv", "ai", request); return res; }
      return jr(res);
    }
    if (path === "heavy") return jr(await heavyUsers(env, url));
    if (path === "users") return jr(await usersList(env, url));
    if (path === "user") { const d = await userDetail(env, url, admin, request); return jr(d, d.error === "bad_id" ? 400 : d.error === "not_found" ? 404 : 200); }
    if (path === "payments") {
      const res = await paymentsList(env, url);
      if (res instanceof Response) { await audit(env, admin.email, "export_csv", "payments", request); return res; }
      return jr(res);
    }
    if (path === "subscriptions") return jr(await subsList(env, url));
    if (path === "credits") return jr(await creditsList(env, url));
    if (path === "popularity") return jr(await popularity(env, url));
    if (path === "popularity/detail") return jr(await popularityDetail(env, url));
    const CONTENT = { stories: ["tab_story", "story"], shared: ["tab_community"], words: ["tab_words", "tab_vocab_in_use", "tab_slang"], conversations: ["tab_conversations"] };
    if (Object.hasOwn(CONTENT, path)) {
      const extra = {};
      if (path === "conversations") {
        extra.ai_sessions = await convReport(env, range(url));
      }
      const d = path === "words" ? await content.wordStats(env)
        : path === "conversations" ? await content.convStats(env)
        : await content.community(env, url, (await emailMapOf(env)).map, path === "stories");
      return jr({ ...d, ...extra, usage: await content.usage(env, range(url), CONTENT[path]) });
    }
    if (path === "shared/item") {
      const d = await content.communityItem(env, url, (await emailMapOf(env)).map);
      if (!d.error) await audit(env, admin.email, "view_content", url.searchParams.get("id") || "", request);
      return jr(d, d.error ? 404 : 200);
    }
    return jr({ error: "not_found" }, 404);
  } catch (e) {
    console.log("admin api error", path, String(e));
    return jr({ error: "server_error" }, 500);
  }
}

/** GET /admin → صفحه‌ی پنل (فقط رابط؛ بدونِ داده)  |  /admin/api/* → API */
export async function handleAdmin(request, env, url) {
  if (url.pathname.startsWith("/admin/api/")) return handleAdminApi(request, env, url);
  if ((url.pathname === "/admin" || url.pathname === "/admin/") && request.method === "GET") {
    const nb = crypto.getRandomValues(new Uint8Array(16));
    let nonce = "";
    for (const b of nb) nonce += b.toString(16).padStart(2, "0");
    const html = PANEL_HTML.split("__NONCE__").join(nonce);
    return new Response(html, {
      headers: {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "no-store",
        "Content-Security-Policy":
          `default-src 'none'; script-src 'nonce-${nonce}'; style-src 'nonce-${nonce}'; img-src 'self' data:; connect-src 'self'; ` +
          "form-action 'none'; base-uri 'none'; frame-ancestors 'none'",
        "X-Frame-Options": "DENY",
        "X-Content-Type-Options": "nosniff",
        "Referrer-Policy": "no-referrer",
        "X-Robots-Tag": "noindex, nofollow",
      },
    });
  }
  return new Response("not found", { status: 404 });
}
