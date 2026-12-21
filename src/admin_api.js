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
import { ensureMetricsTables } from "./metrics.js";
import { PANEL_HTML } from "./admin_panel.js";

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
  const top = await q(env, "SELECT feature, SUM(n) AS uses, COUNT(DISTINCT user_id) AS users FROM usage_user_daily WHERE day >= ?1 AND day <= ?2 GROUP BY feature ORDER BY uses DESC LIMIT 6", [r.from, r.to]);

  const ai = await one(env,
    "SELECT COUNT(*) AS requests, COALESCE(SUM(1-ok),0) AS failed, COALESCE(SUM(cached),0) AS cached, " +
      "COALESCE(SUM(in_tok),0) AS in_tok, COALESCE(SUM(out_tok),0) AS out_tok, COALESCE(SUM(cost_micro),0) AS cost_micro " +
      "FROM ai_request_log WHERE ts >= ?1 AND ts <= ?2", [r.fromMs, r.toMs]);
  const aiStart = await one(env, "SELECT MIN(ts) AS t FROM ai_request_log");
  const aiSeries = await q(env, "SELECT day, COUNT(*) AS requests, SUM(1-ok) AS failed, SUM(cost_micro) AS cost_micro FROM ai_request_log WHERE ts >= ?1 AND ts <= ?2 GROUP BY day ORDER BY day", [r.fromMs, r.toMs]);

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
  const where = ["ts >= ?1", "ts <= ?2"];
  const args = [r.fromMs, r.toMs];
  const add = (cond, v) => { args.push(v); where.push(cond.replace("?", "?" + args.length)); };
  if (/^[a-z0-9_]{1,32}$/.test(feature)) add("feature = ?", feature);
  if (/^[a-z0-9_]{1,24}$/.test(provider)) add("provider = ?", provider);
  if (okf === "1" || okf === "0") add("ok = ?", Number(okf));
  if (qs) { args.push("%" + qs.replace(/[%_]/g, "") + "%"); where.push(`(lower(email) LIKE ?${args.length} OR user_id LIKE ?${args.length})`); }
  const W = where.join(" AND ");
  const base = args.slice();

  if (url.searchParams.get("format") === "csv") {
    const rows = (await q(env, `SELECT datetime(ts/1000,'unixepoch') AS time_utc, email, user_id, feature, provider, model, cached, ok, in_tok, out_tok, cost_micro, ms FROM ai_request_log WHERE ${W} ORDER BY ts DESC LIMIT 5000`, base)).rows;
    const head = ["time_utc", "email", "user_id", "feature", "provider", "model", "cached", "ok", "in_tok", "out_tok", "cost_usd", "ms"];
    const lines = [head.join(",")].concat(rows.map((x) => [x.time_utc, x.email, x.user_id, x.feature, x.provider, x.model, x.cached, x.ok, x.in_tok, x.out_tok, (x.cost_micro / 1e6).toFixed(6), x.ms].map(csvCell).join(",")));
    return new Response("\ufeff" + lines.join("\n"), { headers: { "Content-Type": "text/csv; charset=utf-8", "Content-Disposition": `attachment; filename="ai-${r.from}_${r.to}.csv"`, "Cache-Control": "no-store" } });
  }

  const page = Math.max(1, Math.min(1000, Number(url.searchParams.get("page")) || 1));
  const limit = 50;
  const totals = await one(env, `SELECT COUNT(*) AS requests, COALESCE(SUM(1-ok),0) AS failed, COALESCE(SUM(cached),0) AS cached, COALESCE(SUM(in_tok),0) AS in_tok, COALESCE(SUM(out_tok),0) AS out_tok, COALESCE(SUM(cost_micro),0) AS cost_micro, COALESCE(AVG(CASE WHEN ms>0 THEN ms END),0) AS avg_ms FROM ai_request_log WHERE ${W}`, base);
  const byFeature = await q(env, `SELECT feature, COUNT(*) AS requests, SUM(1-ok) AS failed, SUM(cached) AS cached, SUM(in_tok) AS in_tok, SUM(out_tok) AS out_tok, SUM(cost_micro) AS cost_micro, COALESCE(AVG(CASE WHEN ms>0 THEN ms END),0) AS avg_ms FROM ai_request_log WHERE ${W} GROUP BY feature ORDER BY requests DESC`, base);
  const byModel = await q(env, `SELECT provider, model, COUNT(*) AS requests, SUM(1-ok) AS failed, SUM(in_tok) AS in_tok, SUM(out_tok) AS out_tok, SUM(cost_micro) AS cost_micro FROM ai_request_log WHERE ${W} GROUP BY provider, model ORDER BY requests DESC`, base);
  const byDay = await q(env, `SELECT day, COUNT(*) AS requests, SUM(1-ok) AS failed, SUM(cost_micro) AS cost_micro FROM ai_request_log WHERE ${W} GROUP BY day ORDER BY day`, base);
  const byUser = await q(env, `SELECT user_id, MAX(email) AS email, COUNT(*) AS requests, SUM(cost_micro) AS cost_micro FROM ai_request_log WHERE ${W} GROUP BY user_id ORDER BY cost_micro DESC, requests DESC LIMIT 10`, base);
  const recent = await q(env, `SELECT ts, email, user_id, feature, provider, model, cached, ok, in_tok, out_tok, cost_micro, ms FROM ai_request_log WHERE ${W} ORDER BY ts DESC LIMIT ${limit} OFFSET ${(page - 1) * limit}`, base);
  const first = await one(env, "SELECT MIN(ts) AS t FROM ai_request_log");
  return { range: r, since: first ? first.t : null, page, page_size: limit, totals, by_feature: byFeature.rows, by_model: byModel.rows, by_day: byDay.rows, top_users: byUser.rows, recent: recent.rows, table_missing: !totals };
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
  const KC = kindClause(kind);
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
  const byDay = await q(env, "SELECT day, SUM(n) AS uses, SUM(ok_n) AS ok_uses, COUNT(DISTINCT user_id) AS users FROM usage_user_daily WHERE feature = ?1 AND day >= ?2 AND day <= ?3 GROUP BY day ORDER BY day", [feature, r.from, r.to]);
  const topUsers = await q(env, "SELECT user_id, SUM(n) AS uses FROM usage_user_daily WHERE feature = ?1 AND day >= ?2 AND day <= ?3 GROUP BY user_id ORDER BY uses DESC LIMIT 15", [feature, r.from, r.to]);
  const ops = await q(env, "SELECT op, COUNT(*) AS n, SUM(ok) AS ok_n, src FROM usage_events WHERE feature = ?1 AND day >= ?2 AND day <= ?3 GROUP BY op, src ORDER BY n DESC", [feature, r.from, r.to]);
  const su = await supabaseUsers(env);
  const emails = new Map((su.list || []).map((u) => [u.id, u.email]));
  return {
    range: r, feature, by_day: byDay.rows, ops: ops.rows,
    top_users: topUsers.rows.map((x) => ({ user_id: x.user_id, email: emails.get(x.user_id) || "", uses: Number(x.uses) })),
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
  if (request.method !== "GET") return jr({ error: "method_not_allowed" }, 405);

  try {
    if (path === "me") return jr({ email: admin.email, users_api: !!env.SUPABASE_SERVICE_KEY });
    if (path === "overview") return jr(await overview(env, url));
    if (path === "ai") {
      const res = await aiReport(env, url);
      if (res instanceof Response) { await audit(env, admin.email, "export_csv", "ai", request); return res; }
      return jr(res);
    }
    if (path === "popularity") return jr(await popularity(env, url));
    if (path === "popularity/detail") return jr(await popularityDetail(env, url));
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
