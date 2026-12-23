// 💎 مدیریت دستی اشتراک: نمایش، تمدید، نامحدود و لغو Pro (جدول entitlements). همه در admin_audit ثبت می‌شود.
import { audit } from "./admin_auth.js";

const table = (env) => env.TR_DB.prepare(
  "CREATE TABLE IF NOT EXISTS entitlements (user_id TEXT PRIMARY KEY, plan TEXT NOT NULL, pro_until INTEGER, source TEXT, note TEXT, updated INTEGER NOT NULL DEFAULT 0)").run();
const row = (env, id) => env.TR_DB.prepare("SELECT plan, pro_until, source, updated FROM entitlements WHERE user_id = ?1").bind(id).first();

/** q = ایمیل کامل یا شناسه‌ی کاربر */
export async function subReport(env, q, users) {
  const t = String(q || "").trim().toLowerCase();
  if (!t) return { found: false };
  const u = (users || []).find((x) => x.id === t || String(x.email || "").toLowerCase() === t);
  if (!u) return { found: false };
  await table(env);
  return { found: true, user_id: u.id, email: u.email || "", ent: (await row(env, u.id)) || null, now: Date.now() };
}

export async function saveSub(request, env, email, users) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  const id = String(b.user_id || ""), action = String(b.action || "");
  if (!(users || []).some((x) => x.id === id)) return { error: "not_found" };
  await table(env);
  const cur = await row(env, id), now = Date.now();
  let plan = "pro", until = null;
  const months = { m1: 1, m3: 3, m12: 12 }[action];
  if (months) {
    if (cur && cur.plan === "pro" && !cur.pro_until) return { error: "already_lifetime" }; // کوتاه نشود
    const d = new Date(cur && cur.plan === "pro" && cur.pro_until > now ? cur.pro_until : now);
    d.setUTCMonth(d.getUTCMonth() + months);
    until = d.getTime();
  } else if (action === "revoke") plan = "free";
  else if (action !== "lifetime") return { error: "bad_request" };
  await env.TR_DB.prepare(
    "INSERT INTO entitlements (user_id, plan, pro_until, source, note, updated) VALUES (?1, ?2, ?3, 'admin', ?4, ?5) " +
    "ON CONFLICT(user_id) DO UPDATE SET plan = ?2, pro_until = ?3, source = 'admin', note = ?4, updated = ?5")
    .bind(id, plan, until, "panel:" + action, now).run();
  await audit(env, email, "subscription", `${id} ${action} (was ${cur ? cur.plan + " " + cur.pro_until : "none"})`, request);
  return { ok: true };
}
