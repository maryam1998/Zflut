// 🖼 پیش‌نویس صفحه فروشگاه و گزارش‌ها — فقط در D1 پنل؛ هیچ چیزی به مارکت‌ها ارسال نمی‌شود.
import { audit } from "./admin_auth.js";
import { ensureTables } from "./admin_markets.js";

const MARKETS = ["bazaar", "myket", "play"];
const SLOT = /^(icon|feature|shot[1-8])$/;
const IMG = /^data:image\/(png;base64,iVBOR|jpeg;base64,\/9j\/|webp;base64,UklGR)[A-Za-z0-9+\/]*={0,2}$/;
const MAX_IMG = 950000; // حدود ۷۰۰ کیلوبایت فایل
const OWN_PACKAGE = "com.linglearn.app"; // خریدهای iap_purchases فقط مال همین برنامه است

const findApp = async (env, id) => Number.isInteger(id) ? env.TR_DB.prepare("SELECT id, name, package FROM market_apps WHERE id = ?1").bind(id).first() : null;

export async function storeReport(env, url) {
  const market = url.searchParams.get("market");
  if (!MARKETS.includes(market)) return { error: "bad_market" };
  await ensureTables(env);
  const app = await findApp(env, Number(url.searchParams.get("id")));
  if (!app) return { error: "not_found" };
  const all = async (sql) => (await env.TR_DB.prepare(sql).bind(app.id, market).all()).results;
  const where = " WHERE app_id = ?1 AND market = ?2";
  if (url.searchParams.get("view") === "stats") {
    let purchases = null;
    if (app.package === OWN_PACKAGE && market !== "play") {
      try {
        purchases = (await env.TR_DB.prepare("SELECT sku, COUNT(*) AS n FROM iap_purchases WHERE market = ?1 AND granted = 1 GROUP BY sku").bind(market).all()).results;
      } catch { purchases = null; }
    }
    return { app, market, purchases, stats: await all("SELECT version, installs, sales, crashes, rating, updated FROM market_stats" + where + " ORDER BY updated DESC") };
  }
  const page = (await all("SELECT title, short, full FROM market_pages" + where))[0] || { title: "", short: "", full: "" };
  return { app, market, page, images: await all("SELECT slot, data FROM market_images" + where + " ORDER BY slot") };
}

export async function saveStore(request, env, email) {
  let b;
  try { b = await request.json(); } catch { return { error: "bad_request" }; }
  if (!b || !MARKETS.includes(b.market)) return { error: "bad_market" };
  await ensureTables(env);
  const app = await findApp(env, Number(b.id));
  if (!app) return { error: "not_found" };
  const run = (sql, ...a) => env.TR_DB.prepare(sql).bind(app.id, b.market, ...a).run();
  const text = (v, max) => String(v ?? "").trim().slice(0, max);
  if (b.action === "page") {
    await run("INSERT OR REPLACE INTO market_pages (app_id, market, title, short, full) VALUES (?1,?2,?3,?4,?5)", text(b.title, 80), text(b.short, 200), text(b.full, 4000));
  } else if (b.action === "image" || b.action === "image_delete") {
    if (!SLOT.test(String(b.slot))) return { error: "bad_slot" };
    if (b.action === "image_delete") await run("DELETE FROM market_images WHERE app_id = ?1 AND market = ?2 AND slot = ?3", b.slot);
    else {
      const data = String(b.data || "");
      if (data.length > MAX_IMG || !IMG.test(data)) return { error: "bad_image" };
      await run("INSERT OR REPLACE INTO market_images (app_id, market, slot, data) VALUES (?1,?2,?3,?4)", b.slot, data);
    }
  } else if (b.action === "stats") {
    const version = text(b.version, 40);
    if (!version) return { error: "bad_version" };
    const values = [];
    for (const [k, max] of [["installs", 1e12], ["sales", 1e15], ["crashes", 1e12], ["rating", 5]]) {
      const raw = text(b[k], 20);
      const n = raw === "" ? null : Number(raw);
      if (n !== null && !(n >= 0 && n <= max && (k === "rating" || Number.isInteger(n)))) return { error: "bad_number" };
      values.push(n);
    }
    await run("INSERT OR REPLACE INTO market_stats (app_id, market, version, installs, sales, crashes, rating, updated) VALUES (?1,?2,?3,?4,?5,?6,?7,?8)", version, ...values, Date.now());
  } else return { error: "bad_action" };
  await audit(env, email, "market_" + b.action, b.market + " #" + app.id, request);
  return { ok: true };
}
