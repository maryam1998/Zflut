// 🏪 مدیریت مارکت‌ها — مرحله ۱: فقط ثبت دستی و نمایش.
// هیچ درخواستی به بازار/مایکت/Google Play فرستاده نمی‌شود؛ فقط D1 خوانده و نوشته می‌شود.
// از Secretها فقط «ست شده یا نه» بررسی می‌شود؛ مقدارشان هرگز برگردانده نمی‌شود.
import { audit } from "./admin_auth.js";

// مالکِ مارکت‌ها = «اولین» ایمیلِ Secretِ ADMIN_PANEL_EMAILS (اگر ست نبود: اولین ایمیلِ VIP_EMAILS).
export const canManageMarkets = (env, email) => {
  const first = (v) => String(v || "").split(/[,\s;]+/).filter(Boolean)[0] || "";
  const owner = (first(env.ADMIN_PANEL_EMAILS) || first(env.VIP_EMAILS)).toLowerCase();
  return !!owner && String(email || "").trim().toLowerCase() === owner;
};

const MARKETS = {
  bazaar: { panel: "https://pishkhan.cafebazaar.ir/", hosts: ["cafebazaar.ir"],
    iap: (e) => !!(e.BAZAAR_CLIENT_ID && e.BAZAAR_CLIENT_SECRET && e.BAZAAR_REFRESH_TOKEN) },
  myket: { panel: "https://developer.myket.ir/", hosts: ["myket.ir"], iap: (e) => !!e.MYKET_ACCESS_TOKEN },
  play: { panel: "https://play.google.com/console/", hosts: ["play.google.com"], iap: null },
};
const PKG = /^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$/;
const text = (v, max) => String(v ?? "").trim().slice(0, max);

export async function ensureTables(env) {
  await env.TR_DB.batch([
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS market_apps (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, package TEXT NOT NULL UNIQUE, created INTEGER NOT NULL)"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS market_listings (app_id INTEGER NOT NULL, market TEXT NOT NULL, live_version TEXT NOT NULL DEFAULT '', review_version TEXT NOT NULL DEFAULT '', panel_url TEXT NOT NULL DEFAULT '', updated INTEGER NOT NULL, PRIMARY KEY (app_id, market))"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS market_pages (app_id INTEGER NOT NULL, market TEXT NOT NULL, title TEXT NOT NULL, short TEXT NOT NULL, full TEXT NOT NULL, PRIMARY KEY (app_id, market))"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS market_images (app_id INTEGER NOT NULL, market TEXT NOT NULL, slot TEXT NOT NULL, data TEXT NOT NULL, PRIMARY KEY (app_id, market, slot))"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS market_stats (app_id INTEGER NOT NULL, market TEXT NOT NULL, version TEXT NOT NULL, installs INTEGER, sales INTEGER, crashes INTEGER, rating REAL, updated INTEGER NOT NULL, PRIMARY KEY (app_id, market, version))"),
  ]);
}

function panelUrlOk(value, market) {
  try {
    const u = new URL(value);
    return u.protocol === "https:" && !u.username && !u.password &&
      MARKETS[market].hosts.some((h) => u.hostname === h || u.hostname.endsWith("." + h));
  } catch { return false; }
}

export async function marketsReport(env, market) {
  if (!Object.hasOwn(MARKETS, market)) return { error: "bad_market" };
  await ensureTables(env);
  const m = MARKETS[market];
  const r = await env.TR_DB.prepare(
    "SELECT a.id, a.name, a.package, l.live_version, l.review_version, l.panel_url, l.updated FROM market_apps a " +
    "LEFT JOIN market_listings l ON l.app_id = a.id AND l.market = ?1 ORDER BY a.id"
  ).bind(market).all();
  return {
    market,
    connection: { mode: "manual", connected: false, iap_configured: m.iap ? m.iap(env) : null },
    default_panel: m.panel,
    apps: (r.results || []).map((a) => ({ ...a, live_version: a.live_version || "", review_version: a.review_version || "", panel_url: a.panel_url || "", updated: a.updated || null })),
  };
}

export async function saveMarkets(request, env, email) {
  let b;
  try { b = await request.json(); } catch { return { error: "bad_request" }; }
  if (!b || typeof b !== "object") return { error: "bad_request" };
  await ensureTables(env);
  const db = env.TR_DB;
  const id = Number(b.id);
  const exists = async () => Number.isInteger(id) && !!(await db.prepare("SELECT id FROM market_apps WHERE id = ?1").bind(id).first());

  if (b.action === "add" || b.action === "edit") {
    const name = text(b.name, 80), pkg = text(b.package, 150);
    if (!name) return { error: "bad_name" };
    if (!PKG.test(pkg)) return { error: "bad_package" };
    if (b.action === "edit" && !(await exists())) return { error: "not_found" };
    const dup = await db.prepare("SELECT id FROM market_apps WHERE package = ?1").bind(pkg).first();
    if (dup && (b.action === "add" || dup.id !== id)) return { error: "duplicate" };
    if (b.action === "add") await db.prepare("INSERT INTO market_apps (name, package, created) VALUES (?1,?2,?3)").bind(name, pkg, Date.now()).run();
    else await db.prepare("UPDATE market_apps SET name = ?1, package = ?2 WHERE id = ?3").bind(name, pkg, id).run();
    await audit(env, email, "market_app_" + b.action, pkg, request);
    return { ok: true };
  }
  if (b.action === "listing") {
    if (!Object.hasOwn(MARKETS, b.market)) return { error: "bad_market" };
    const url = text(b.panel_url, 500);
    if (url && !panelUrlOk(url, b.market)) return { error: "bad_link" };
    if (!(await exists())) return { error: "not_found" };
    await db.prepare(
      "INSERT INTO market_listings (app_id, market, live_version, review_version, panel_url, updated) VALUES (?1,?2,?3,?4,?5,?6) " +
      "ON CONFLICT(app_id, market) DO UPDATE SET live_version = ?3, review_version = ?4, panel_url = ?5, updated = ?6"
    ).bind(id, b.market, text(b.live_version, 40), text(b.review_version, 40), url, Date.now()).run();
    await audit(env, email, "market_listing", b.market + " #" + id, request);
    return { ok: true };
  }
  if (b.action === "delete") {
    if (!(await exists())) return { error: "not_found" };
    await db.batch([
      db.prepare("DELETE FROM market_listings WHERE app_id = ?1").bind(id),
      ...["market_pages", "market_images", "market_stats"].map((t) => db.prepare(`DELETE FROM ${t} WHERE app_id = ?1`).bind(id)),
      db.prepare("DELETE FROM market_apps WHERE id = ?1").bind(id),
    ]);
    await audit(env, email, "market_app_delete", "#" + id, request);
    return { ok: true };
  }
  return { error: "bad_action" };
}
