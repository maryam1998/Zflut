// 💥 دریافت خطاهای اپ (POST /api/crash). شناسه‌ی کاربر ذخیره نمی‌شود.
import { verifySessionToken } from "./auth.js";

const MAX_ROWS_PER_DAY = 300;
let ready = false;

const clean = (v, max) => String(v || "")
  .replace(/[\w.+-]+@[\w-]+\.[\w.]+/g, "[email]")
  .replace(/eyJ[\w-]+\.[\w-]+\.[\w-]+/g, "[token]")
  .replace(/\?[^\s)]+/g, "?[query]")
  .slice(0, max);

export async function handleCrash(request, env, cors) {
  const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...cors } });
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess) return json({ error: "login required" }, 401);
  if (!env.TR_DB) return json({ ok: true });
  let body;
  try { body = await request.json(); } catch { return json({ error: "bad json" }, 400); }
  const list = Array.isArray(body?.errors) ? body.errors.slice(0, 10) : [];
  const now = Date.now();
  const day = new Date(now).toISOString().slice(0, 10);
  if (!ready) {
    await env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS client_errors (sig TEXT NOT NULL, day TEXT NOT NULL, platform TEXT NOT NULL, " +
      "message TEXT NOT NULL, stack TEXT NOT NULL, n INTEGER NOT NULL, last_ts INTEGER NOT NULL, " +
      "PRIMARY KEY (day, sig, platform))").run();
    await env.TR_DB.prepare("DELETE FROM client_errors WHERE day < ?1")
      .bind(new Date(now - 30 * 86400000).toISOString().slice(0, 10)).run();
    ready = true;
  }
  const count = await env.TR_DB.prepare("SELECT COUNT(*) AS c FROM client_errors WHERE day = ?1").bind(day).first();
  let rows = Number(count?.c || 0);
  for (const e of list) {
    const message = clean(e?.m, 300);
    if (!message) continue;
    const stack = clean(e?.s, 2000);
    const platform = /^[A-Za-z]{2,10}$/.test(e?.p) ? e.p : "other";
    const hash = await crypto.subtle.digest("SHA-1",
      new TextEncoder().encode(message.replace(/\d+/g, "0") + stack.split("\n").slice(0, 3).join("\n")));
    const sig = [...new Uint8Array(hash).slice(0, 8)].map((b) => b.toString(16).padStart(2, "0")).join("");
    const up = await env.TR_DB.prepare("UPDATE client_errors SET n = n + 1, last_ts = ?4 WHERE day = ?1 AND sig = ?2 AND platform = ?3")
      .bind(day, sig, platform, now).run();
    if (up.meta?.changes || rows >= MAX_ROWS_PER_DAY) continue;
    await env.TR_DB.prepare("INSERT OR IGNORE INTO client_errors (sig, day, platform, message, stack, n, last_ts) VALUES (?1,?2,?3,?4,?5,1,?6)")
      .bind(sig, day, platform, message, stack, now).run();
    rows++;
  }
  return json({ ok: true });
}
