// 📣 کارت تبلیغ اپ‌های دیگر (D1: admin_settings، کلید promo).
import { audit } from "./admin_auth.js";

const table = (env) => env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_settings (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();
const EMPTY = { on: false, title: "", image: "", link: "" };

export async function readPromo(env) {
  try {
    const r = await env.TR_DB.prepare("SELECT v FROM admin_settings WHERE k = 'promo'").first();
    return r ? { ...EMPTY, ...JSON.parse(r.v) } : EMPTY;
  } catch { return EMPTY; }
}

export async function savePromo(request, env, email) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  const p = { on: b.on === true, title: String(b.title || "").trim().slice(0, 80),
    image: String(b.image || "").trim().slice(0, 500), link: String(b.link || "").trim().slice(0, 500) };
  if (p.image && !/^https:\/\/\S+$/.test(p.image)) return { error: "bad_image" };
  if (p.link && !/^(https|bazaar|myket):\/\/\S+$/.test(p.link)) return { error: "bad_link" };
  if (p.on && (!p.title || !p.link)) return { error: "incomplete" };
  await table(env);
  await env.TR_DB.prepare("INSERT INTO admin_settings (k, v) VALUES ('promo', ?1) ON CONFLICT(k) DO UPDATE SET v = ?1").bind(JSON.stringify(p)).run();
  await audit(env, email, "promo", p.on ? p.title : "off", request);
  return { ok: true };
}
