// 📣 سیستمِ تبلیغات (D1: جدول ads). ادامه‌ی کارتِ تبلیغِ قبلی (promo.js)، نه جایگزینِ آن:
// /api/promo برای نسخه‌های فعلیِ اپ بدونِ تغییر کار می‌کند. مستقل از اشتراک و خرید.
import { audit } from "./admin_auth.js";

export const AD_CATEGORIES = ["app", "product", "service", "brand"];
export const AD_AUDIENCES = ["all", "free", "pro"];
const LINKS = ["link_web", "link_bazaar", "link_myket", "link_play"];
const LINK_RE = {
  link_web: /^https:\/\/\S+$/,
  link_bazaar: /^(https|bazaar):\/\/\S+$/,
  link_myket: /^(https|myket):\/\/\S+$/,
  link_play: /^(https|market):\/\/\S+$/,
};
// ستون‌های قابلِ ویرایش. id هرگز دوباره استفاده نمی‌شود (برای آمارِ بازدید/کلیک در آینده).
const FIELDS = ["title", "description", "image", ...LINKS, "category", "placements", "audience",
  "active", "sort", "start_date", "end_date", "advertiser", "contact", "contract", "amount", "currency"];

// 📊 بازدید و کلیکِ روزانه‌ی هر تبلیغ (فقط شمارنده؛ هیچ اطلاعاتی از کاربر ذخیره نمی‌شود)
const STATS_TABLE = "CREATE TABLE IF NOT EXISTS ad_stats (ad_id INTEGER NOT NULL, day TEXT NOT NULL, " +
  "views INTEGER NOT NULL DEFAULT 0, clicks INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (ad_id, day))";

async function ensureTables(env) {
  await env.TR_DB.batch([
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS ads (id INTEGER PRIMARY KEY AUTOINCREMENT, " +
      "title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '', image TEXT NOT NULL DEFAULT '', " +
      "link_web TEXT NOT NULL DEFAULT '', link_bazaar TEXT NOT NULL DEFAULT '', " +
      "link_myket TEXT NOT NULL DEFAULT '', link_play TEXT NOT NULL DEFAULT '', " +
      "category TEXT NOT NULL DEFAULT 'app', placements TEXT NOT NULL DEFAULT 'home_top', " +
      "audience TEXT NOT NULL DEFAULT 'all', active INTEGER NOT NULL DEFAULT 0, sort INTEGER NOT NULL DEFAULT 0, " +
      "start_date TEXT NOT NULL DEFAULT '', end_date TEXT NOT NULL DEFAULT '', " +
      "advertiser TEXT NOT NULL DEFAULT '', contact TEXT NOT NULL DEFAULT '', contract TEXT NOT NULL DEFAULT '', " +
      "amount INTEGER NOT NULL DEFAULT 0, currency TEXT NOT NULL DEFAULT 'IRT', " +
      "deleted INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)"
    ),
    env.TR_DB.prepare(STATS_TABLE),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_settings (k TEXT PRIMARY KEY, v TEXT NOT NULL)"),
  ]);
}

// کارتِ قبلی (admin_settings/promo) فقط یک بار به فهرست کپی می‌شود؛ خودِ آن دست نمی‌خورد.
async function importPromo(env) {
  const now = Date.now();
  await env.TR_DB.batch([
    env.TR_DB.prepare(
      "INSERT INTO ads (title, image, link_web, link_bazaar, link_myket, placements, active, created_at, updated_at) " +
      "SELECT json_extract(v,'$.title'), IFNULL(json_extract(v,'$.image'),''), " +
      "CASE WHEN json_extract(v,'$.link') LIKE 'https:%' THEN json_extract(v,'$.link') ELSE '' END, " +
      "CASE WHEN json_extract(v,'$.link') LIKE 'bazaar:%' THEN json_extract(v,'$.link') ELSE '' END, " +
      "CASE WHEN json_extract(v,'$.link') LIKE 'myket:%' THEN json_extract(v,'$.link') ELSE '' END, " +
      "'settings', IFNULL(json_extract(v,'$.on'),0), ?1, ?1 FROM admin_settings " +
      "WHERE k = 'promo' AND IFNULL(json_extract(v,'$.title'),'') <> '' " +
      "AND NOT EXISTS (SELECT 1 FROM admin_settings WHERE k = 'ads_imported')"
    ).bind(now),
    env.TR_DB.prepare("INSERT OR IGNORE INTO admin_settings (k, v) VALUES ('ads_imported', '1')"),
  ]);
}

// امروز به وقتِ تهران (UTC+3:30)
const today = () => new Date(Date.now() + 3.5 * 3600000).toISOString().slice(0, 10);

/** عمومی (اپ): فقط تبلیغ‌های فعال و در بازه‌ی تاریخ. اطلاعاتِ قرارداد هرگز برنمی‌گردد. */
export async function readAds(env) {
  try {
    const r = await env.TR_DB.prepare(
      "SELECT id, title, description, image, link_web, link_bazaar, link_myket, link_play, category, placements, audience " +
      "FROM ads WHERE deleted = 0 AND active = 1 AND (start_date = '' OR start_date <= ?1) " +
      "AND (end_date = '' OR end_date >= ?1) ORDER BY sort, id DESC LIMIT 50"
    ).bind(today()).all();
    return { ads: (r.results || []).map((a) => ({ ...a, placements: a.placements.split(",") })) };
  } catch {
    return { ads: [] };
  }
}

/** پنل: همه‌ی تبلیغ‌ها با اطلاعاتِ تبلیغ‌دهنده. */
export async function listAds(env) {
  await ensureTables(env);
  await importPromo(env);
  const day = today();
  const ago = (n) => new Date(Date.parse(day) - n * 86400000).toISOString().slice(0, 10);
  const sum = (col, from) => `IFNULL(SUM(CASE WHEN s.day >= ${from} THEN s.${col} END), 0)`;
  const r = await env.TR_DB.prepare(
    "SELECT a.*, " +
    ["views", "clicks"].map((c) =>
      `${sum(c, "?1")} AS ${c}_today, ${sum(c, "?2")} AS ${c}_7, ${sum(c, "?3")} AS ${c}_30, IFNULL(SUM(s.${c}), 0) AS ${c}_all`
    ).join(", ") +
    " FROM ads a LEFT JOIN ad_stats s ON s.ad_id = a.id WHERE a.deleted = 0 GROUP BY a.id ORDER BY a.sort, a.id DESC"
  ).bind(day, ago(6), ago(29)).all();
  const first = await env.TR_DB.prepare("SELECT MIN(day) AS d FROM ad_stats").first();
  return { today: day, stats_since: first?.d || "", ads: r.results || [] };
}

/** عمومی (اپ): { events: [{ id, type: "view"|"click", n }] } — تعدادِ هر درخواست سقف دارد. */
export async function recordAdEvents(request, env) {
  let list;
  try { list = (await request.json()).events; } catch { return { error: "bad_request" }; }
  if (!Array.isArray(list)) return { error: "bad_request" };
  const day = today();
  const stmts = [];
  for (const e of list.slice(0, 100)) {
    const id = Math.trunc(Number(e?.id));
    const n = Math.trunc(Number(e?.n) || 1);
    if (!(id > 0) || n < 1 || (e.type !== "view" && e.type !== "click")) continue;
    const views = e.type === "view" ? Math.min(n, 20) : 0;
    const clicks = e.type === "click" ? Math.min(n, 10) : 0;
    stmts.push(env.TR_DB.prepare(
      "INSERT INTO ad_stats (ad_id, day, views, clicks) SELECT id, ?2, ?3, ?4 FROM ads WHERE id = ?1 AND deleted = 0 " +
      "ON CONFLICT(ad_id, day) DO UPDATE SET views = views + ?3, clicks = clicks + ?4"
    ).bind(id, day, views, clicks));
  }
  if (!stmts.length) return { ok: true };
  try {
    await env.TR_DB.batch(stmts);
  } catch {
    // جدول هنوز ساخته نشده (پنل باز نشده)
    await ensureTables(env);
    await env.TR_DB.batch(stmts);
  }
  return { ok: true };
}

const validDate = (s) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const t = Date.parse(s + "T00:00:00Z");
  return !Number.isNaN(t) && new Date(t).toISOString().startsWith(s);
};

function clean(b) {
  const str = (k, n) => String(b[k] ?? "").trim().slice(0, n);
  const places = (Array.isArray(b.placements) ? b.placements : String(b.placements ?? "").split(","))
    .map((s) => String(s).trim()).filter(Boolean);
  const a = {
    title: str("title", 80), description: str("description", 300), image: str("image", 500),
    link_web: str("link_web", 500), link_bazaar: str("link_bazaar", 500),
    link_myket: str("link_myket", 500), link_play: str("link_play", 500),
    category: str("category", 20) || "app",
    placements: [...new Set(places)].join(",") || "home_top",
    audience: str("audience", 10) || "all",
    active: b.active === true || b.active === 1 ? 1 : 0,
    sort: Math.trunc(Number(b.sort) || 0),
    start_date: str("start_date", 10), end_date: str("end_date", 10),
    advertiser: str("advertiser", 120), contact: str("contact", 200), contract: str("contract", 1000),
    amount: Math.max(0, Math.trunc(Number(b.amount) || 0)),
    currency: str("currency", 8) || "IRT",
  };
  if (!a.title) return { error: "incomplete" };
  if (a.image && !/^https:\/\/\S+$/.test(a.image)) return { error: "bad_image" };
  for (const k of LINKS) if (a[k] && !LINK_RE[k].test(a[k])) return { error: "bad_" + k };
  if (a.active && !LINKS.some((k) => a[k])) return { error: "incomplete" };
  if (!AD_CATEGORIES.includes(a.category)) return { error: "bad_category" };
  if (!AD_AUDIENCES.includes(a.audience)) return { error: "bad_audience" };
  // محل‌های تازه در آینده بدونِ تغییرِ سرور پذیرفته می‌شوند (home_top، settings، …)
  if (!a.placements.split(",").every((p) => /^[a-z0-9_]{1,30}$/.test(p))) return { error: "bad_placement" };
  for (const k of ["start_date", "end_date"]) if (a[k] && !validDate(a[k])) return { error: "bad_date" };
  if (a.start_date && a.end_date && a.end_date < a.start_date) return { error: "bad_date" };
  return { ad: a };
}

/**
 * پنل: { action: "save", id?, ...فیلدها } | { action: "active", id, active } |
 *      { action: "sort", id, sort } | { action: "delete", id }
 * در save همه‌ی فیلدها باید فرستاده شوند. حذف نرم است (سابقه‌ی قرارداد و آمار می‌ماند).
 */
export async function saveAd(request, env, email) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  await ensureTables(env);
  const id = Number(b.id) || 0;
  const now = Date.now();

  if (b.action === "save") {
    const { ad, error } = clean(b);
    if (error) return { error };
    const vals = FIELDS.map((k) => ad[k]);
    if (id) {
      const r = await env.TR_DB.prepare(
        "UPDATE ads SET " + FIELDS.map((k, i) => `${k} = ?${i + 1}`).join(", ") +
        `, updated_at = ?${FIELDS.length + 1} WHERE id = ?${FIELDS.length + 2} AND deleted = 0`
      ).bind(...vals, now, id).run();
      if (!r.meta.changes) return { error: "not_found" };
      await audit(env, email, "ad_update", `#${id} ${ad.title}`, request);
      return { ok: true, id };
    }
    const r = await env.TR_DB.prepare(
      `INSERT INTO ads (${FIELDS.join(", ")}, created_at, updated_at) VALUES (` +
      FIELDS.map((_, i) => `?${i + 1}`).join(", ") + `, ?${FIELDS.length + 1}, ?${FIELDS.length + 1})`
    ).bind(...vals, now).run();
    await audit(env, email, "ad_create", `#${r.meta.last_row_id} ${ad.title}`, request);
    return { ok: true, id: r.meta.last_row_id };
  }

  let sql, val;
  if (b.action === "active") {
    val = b.active === true ? 1 : 0;
    // تبلیغِ بدونِ لینک فعال نمی‌شود
    sql = "UPDATE ads SET active = ?1, updated_at = ?2 WHERE id = ?3 AND deleted = 0 " +
      "AND (?1 = 0 OR link_web || link_bazaar || link_myket || link_play <> '')";
  } else if (b.action === "sort") {
    val = Math.trunc(Number(b.sort) || 0);
    sql = "UPDATE ads SET sort = ?1, updated_at = ?2 WHERE id = ?3 AND deleted = 0";
  } else if (b.action === "delete") {
    val = 1;
    sql = "UPDATE ads SET deleted = ?1, updated_at = ?2 WHERE id = ?3 AND deleted = 0";
  } else {
    return { error: "bad_action" };
  }
  const r = await env.TR_DB.prepare(sql).bind(val, now, id).run();
  if (!r.meta.changes) return { error: "not_found" };
  await audit(env, email, "ad_" + b.action, `#${id} ${val}`, request);
  return { ok: true };
}
