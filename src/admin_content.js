// مرحله ۳ پنل: داستان‌ها، محتوای اشتراکی، و آمارِ لغات/مکالمات. فقط SELECT.
import { FREE_WORDS } from "./admin_free_words.js";
import convIndex from "../assets/data/conversations_index.json";

const SIZE = 30;
const all = async (env, sql, ...a) => {
  try { return { rows: (await env.TR_DB.prepare(sql).bind(...a).all()).results || [] }; }
  catch (e) { console.log("admin content", String(e)); return { rows: [], err: "جدول در دسترس نیست" }; }
};
const P = (u, k) => (u.searchParams.get(k) || "").trim().slice(0, 100);
const json = (s) => { try { return JSON.parse(s); } catch { return null; } };

// kind="story" برای صفحه‌ی داستان‌ها؛ در غیر این صورت همه‌ی انواع
export async function community(env, url, emails, story) {
  const where = [], args = [];
  const add = (c, v) => { where.push(c); args.push(v); };
  if (story) add("kind = ?", "story"); else if (P(url, "kind")) add("kind = ?", P(url, "kind"));
  if (P(url, "lang")) add("lang = ?", P(url, "lang"));
  if (P(url, "level")) add("level = ?", P(url, "level"));
  const q = P(url, "q");
  // instr به‌جای LIKE: D1 الگوی LIKE بلندتر از ۵۰ بایت را نمی‌پذیرد
  if (q) { where.push("(instr(lower(title), lower(?)) > 0 OR instr(lower(COALESCE(author,'')), lower(?)) > 0)"); args.push(q, q); }
  const w = where.length ? " WHERE " + where.join(" AND ") : "";
  const p = Math.max(1, parseInt(P(url, "page"), 10) || 1);
  const count = await all(env, "SELECT COUNT(*) AS n FROM community_items" + w, ...args);
  if (count.err) return { available: false, reason: count.err };
  const list = await all(env, "SELECT * FROM community_items" + w + " ORDER BY created DESC LIMIT ? OFFSET ?", ...args, SIZE, (p - 1) * SIZE);
  const base = story ? " WHERE kind = 'story'" : "";
  const opt = async (c) => (await all(env, `SELECT DISTINCT ${c} AS v FROM community_items${base}`)).rows.map((r) => r.v).filter(Boolean).sort();
  return {
    available: true, page: p, size: SIZE, total: count.rows[0].n,
    langs: await opt("lang"), levels: await opt("level"), kinds: story ? [] : await opt("kind"),
    rows: list.rows.map(({ body, ...r }) => ({ ...r, email: emails.get(r.owner) || "" })),
  };
}

export async function communityItem(env, url, emails) {
  const r = (await all(env, "SELECT * FROM community_items WHERE id = ?", P(url, "id"))).rows[0];
  if (!r) return { error: "not_found" };
  return { ...r, body: json(r.body) ?? r.body, email: emails.get(r.owner) || "" };
}

// ───── آمارِ استفاده (فقط خواندن از usage_user_daily) ─────
export async function usage(env, r, features) {
  const marks = features.map(() => "?").join(",");
  const where = ` FROM usage_user_daily WHERE day >= ? AND day <= ? AND feature IN (${marks})`;
  const by = await all(env, "SELECT feature, SUM(n) AS uses, COUNT(DISTINCT user_id) AS users" + where + " GROUP BY feature ORDER BY uses DESC", r.from, r.to, ...features);
  if (by.err) return { available: false };
  const tot = await all(env, "SELECT COALESCE(SUM(n),0) AS uses, COUNT(DISTINCT user_id) AS users" + where, r.from, r.to, ...features);
  return { available: true, from: r.from, to: r.to, ...tot.rows[0], features: by.rows };
}

const tables = async (env, names) => {
  const t = await all(env, "SELECT name FROM sqlite_master WHERE type = 'table'");
  return new Set(t.rows.map((x) => x.name).filter((n) => names.includes(n)));
};

// ───── آمارِ کلیِ بانکِ لغات (بدونِ برگرداندنِ هیچ لغتی) ─────
export async function wordStats(env) {
  const have = await tables(env, ["paid_words", "paid_blob"]);
  const parts = ["SELECT 'free' AS src, j.value AS v FROM json_each(?1) j"];
  if (have.has("paid_words")) parts.push("SELECT 'paid', j.value FROM paid_words p, json_each(CASE WHEN json_valid(p.data) THEN p.data ELSE '[]' END) j");
  if (have.has("paid_blob")) parts.push(`SELECT 'paid', j.value
    FROM (SELECT key, group_concat(data,'') AS data FROM (SELECT key, data FROM paid_blob WHERE key GLOB 'primary-[a-c][12]' ORDER BY key, chunk) GROUP BY key) b,
    json_each(CASE WHEN json_valid(b.data) THEN b.data ELSE '{}' END, '$.topics') t, json_each(t.value, '$.words') j`);
  const cte = `WITH w AS (${parts.join(" UNION ALL ")}) `;
  const main = await all(env, cte + `SELECT src, json_extract(v,'$.level') AS level, COUNT(*) AS n,
    SUM(COALESCE(json_extract(v,'$.en'),'') <> '') AS en, SUM(COALESCE(json_extract(v,'$.fa'),'') <> '') AS fa FROM w GROUP BY 1, 2 ORDER BY 2`, FREE_WORDS);
  const other = await all(env, cte + `SELECT x.key AS lang, COUNT(*) AS n FROM w, json_each(w.v, '$.translations') x
    WHERE x.key NOT IN ('en','fa') AND x.value <> '' GROUP BY x.key ORDER BY n DESC`, FREE_WORDS);
  if (main.err || other.err) return { available: false, reason: "خواندن آمار لغات ممکن نشد" };
  const sum = (k, f) => main.rows.reduce((n, r) => n + (!f || f(r) ? r[k] || 0 : 0), 0);
  const levels = [...new Set(main.rows.map((r) => r.level || "نامشخص"))].map((l) => {
    const of = (src) => sum("n", (r) => (r.level || "نامشخص") === l && r.src === src);
    return { level: l, free: of("free"), paid: of("paid") };
  });
  return {
    missing: ["paid_words", "paid_blob"].filter((n) => !have.has(n)),
    total: sum("n"), free: sum("n", (r) => r.src === "free"), paid: sum("n", (r) => r.src === "paid"),
    languages: [{ lang: "en", n: sum("en") }, { lang: "fa", n: sum("fa") }, ...other.rows], levels,
  };
}

// ───── جلسه‌های مکالمه‌ی هوشمند (چت/ویدیوکال) — تخمینی از ai_request_log ─────
// سرور هنوز شناسه‌ی جلسه دریافت نمی‌کند (X-Use-Id شناسه‌ی هر «نوبت» است)، پس فاصله‌ی بیش از ۳۰ دقیقه = جلسه‌ی تازه.
// فقط درخواست‌های موفق؛ جلسه به روزِ «شروعِ» آن تعلق دارد (UTC). ترجمه و ورود به تب هرگز جلسه نیستند.
const GAP_MS = 30 * 60 * 1000;
const DAY_MS = 86400000;
const AI_SESSION_FEATURES = ["videocall", "chat"];
export async function aiSessions(env, r) {
  const day = (ms) => new Date(ms).toISOString().slice(0, 10);
  const lo = r.fromMs - GAP_MS, hi = r.toMs + DAY_MS; // حاشیه: جلسه‌ای که از قبل شروع شده / بعد از بازه ادامه دارد
  const res = await all(env, `
    WITH x AS (
      SELECT id, user_id, feature, ts, LAG(ts) OVER (PARTITION BY user_id, feature ORDER BY ts, id) AS prev
      FROM ai_request_log
      WHERE day >= ?1 AND day <= ?2 AND feature IN ('videocall','chat') AND ok = 1 AND ts >= ?3 AND ts <= ?4),
    y AS (
      SELECT user_id, feature, ts, SUM(prev IS NULL OR ts - prev > ?5) OVER (PARTITION BY user_id, feature ORDER BY ts, id) AS s
      FROM x),
    z AS (
      SELECT user_id, feature, MIN(ts) AS st, MAX(ts) AS en, COUNT(*) AS turns FROM y GROUP BY user_id, feature, s),
    w AS (SELECT * FROM z WHERE st >= ?6 AND st <= ?7)
    SELECT feature, COUNT(*) AS sessions, COUNT(DISTINCT user_id) AS users, SUM(en - st) AS ms, SUM(turns) AS requests FROM w GROUP BY feature
    UNION ALL
    SELECT '*', COUNT(*), COUNT(DISTINCT user_id), SUM(en - st), SUM(turns) FROM w`,
    day(lo), day(hi), lo, hi, GAP_MS, r.fromMs, r.toMs);
  if (res.err) return { available: false };
  const first = await all(env, "SELECT MIN(ts) AS t FROM ai_request_log WHERE feature IN ('videocall','chat') AND ok = 1");
  const pick = (f) => {
    const x = res.rows.find((v) => v.feature === f) || {};
    return { sessions: Number(x.sessions || 0), users: Number(x.users || 0), ms: Number(x.ms || 0), requests: Number(x.requests || 0) };
  };
  return {
    available: true, from: r.from, to: r.to, estimated: true, gap_min: GAP_MS / 60000,
    since: first.rows[0] ? first.rows[0].t : null,
    total: pick("*"), features: AI_SESSION_FEATURES.map((f) => ({ feature: f, ...pick(f) })),
  };
}

// ───── آمارِ کلیِ مکالمات: فقط شمارشِ موضوع‌ها؛ متنِ مکالمه خوانده نمی‌شود ─────
export async function convStats(env) {
  const free = JSON.stringify(convIndex.freeTopics || []);
  const r = await all(env, `SELECT kind, CASE WHEN kind = 'primary' THEN upper(substr(id,3,2)) END AS level, COUNT(*) AS n,
    SUM(kind = 'daily' AND topic IN (SELECT value FROM json_each(?1))) AS free FROM paid_conv_topics GROUP BY 1, 2 ORDER BY 1, 2`, free);
  if (r.err) return { available: false, reason: "جدول مکالمات در دسترس نیست" };
  const total = r.rows.reduce((n, x) => n + x.n, 0), f = r.rows.reduce((n, x) => n + x.free, 0);
  return { total, free: f, paid: total - f, groups: r.rows };
}
