// ---------------------------------------------------------------------------
// 🔐 ورودِ امنِ پنلِ All Ling One Admin
//
//  • ورود: ایمیل + رمزِ همان حسابِ Supabase (Worker از Supabase چک می‌کند؛ رمز هیچ‌جا ذخیره نمی‌شود).
//  • فقط ایمیل‌های مدیر: ADMIN_PANEL_EMAILS (اگر ست باشد) وگرنه VIP_EMAILS. هرکس دیگر → همان پیامِ «نادرست» (افشا نمی‌شود چه کسی مدیر است).
//  • نشست: توکنِ امضاشده (HMAC با SESSION_SECRET، پیشوندِ adm1 → توکنِ اپ هرگز به‌جای توکنِ پنل پذیرفته نمی‌شود و برعکس)،
//    در کوکیِ __Host-ladm با HttpOnly + Secure + SameSite=Strict، اعتبار ۸ ساعت.
//  • ضدِ CSRF: علاوه بر SameSite=Strict، هر درخواستِ API باید هدرِ X-Admin-Req: 1 داشته باشد.
//  • محدودیتِ تلاش: ۵ ورودِ ناموفق در ۱۵ دقیقه برای هر IP (و هر ایمیل) → ۴۲۹.
//  • ADMIN_SESSION_EPOCH (اختیاری): عددش را عوض کنی همه‌ی نشست‌های پنل فوراً باطل می‌شوند.
//  • دفترِ ممیزی (admin_audit): ورودِ موفق/ناموفق و (در مراحل بعد) هر عملِ نوشتنی.
// ---------------------------------------------------------------------------
import { isVipEmail } from "./usage.js";

const enc = new TextEncoder();
const COOKIE = "__Host-ladm";
const TTL_SEC = 8 * 3600;
const MAX_FAILS = 5;
const FAIL_WINDOW_MS = 15 * 60 * 1000;

function b64u(bytes) {
  let s = "";
  for (const b of new Uint8Array(bytes)) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
function b64uDec(str) {
  const p = str.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((str.length + 3) % 4);
  const bin = atob(p);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}
async function hkey(secret, usage) {
  return crypto.subtle.importKey("raw", enc.encode("admin-panel|" + secret), { name: "HMAC", hash: "SHA-256" }, false, usage);
}

export function adminEmails(env) {
  const raw = String(env.ADMIN_PANEL_EMAILS || "").trim();
  return raw.split(/[,\s;]+/).map((x) => x.trim().toLowerCase()).filter(Boolean);
}
export function isPanelAdmin(env, email) {
  const em = String(email || "").trim().toLowerCase();
  if (!em) return false;
  const list = adminEmails(env);
  if (list.length) return list.includes(em);
  return isVipEmail(env, em);
}

async function sign(env, email) {
  const exp = Math.floor(Date.now() / 1000) + TTL_SEC;
  const payload = b64u(enc.encode(JSON.stringify({ em: email, exp, ep: String(env.ADMIN_SESSION_EPOCH || "0") })));
  const sig = await crypto.subtle.sign("HMAC", await hkey(env.SESSION_SECRET, ["sign"]), enc.encode("adm1." + payload));
  return { token: "adm1." + payload + "." + b64u(sig), exp };
}

/** {email} یا null — از کوکیِ نشستِ پنل */
export async function requireAdmin(request, env) {
  try {
    if (!env.SESSION_SECRET) return null;
    const ck = request.headers.get("Cookie") || "";
    const m = ck.split(/;\s*/).find((c) => c.startsWith(COOKIE + "="));
    if (!m) return null;
    const parts = m.slice(COOKIE.length + 1).split(".");
    if (parts.length !== 3 || parts[0] !== "adm1") return null;
    const ok = await crypto.subtle.verify("HMAC", await hkey(env.SESSION_SECRET, ["verify"]), b64uDec(parts[2]), enc.encode("adm1." + parts[1]));
    if (!ok) return null;
    const p = JSON.parse(new TextDecoder().decode(b64uDec(parts[1])));
    if (!p || !p.em || !p.exp || p.exp < Math.floor(Date.now() / 1000)) return null;
    if (String(p.ep || "0") !== String(env.ADMIN_SESSION_EPOCH || "0")) return null;
    if (!isPanelAdmin(env, p.em)) return null; // اگر بعداً از فهرستِ مدیران حذف شد، نشستش بی‌اثر می‌شود
    return { email: p.em };
  } catch {
    return null;
  }
}

let ready = false;
async function ensureAuthTables(env) {
  if (ready || !env.TR_DB) return;
  await env.TR_DB.batch([
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_login_fail (ip TEXT NOT NULL, email TEXT NOT NULL DEFAULT '', ts INTEGER NOT NULL)"),
    env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_alf_ip_ts ON admin_login_fail (ip, ts)"),
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS admin_audit (id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER NOT NULL, " +
        "email TEXT NOT NULL, action TEXT NOT NULL, detail TEXT NOT NULL DEFAULT '', ip TEXT NOT NULL DEFAULT '')"
    ),
  ]);
  ready = true;
}

export async function audit(env, email, action, detail, request) {
  try {
    if (!env.TR_DB) return;
    await ensureAuthTables(env);
    const ip = request ? request.headers.get("CF-Connecting-IP") || "" : "";
    await env.TR_DB.prepare("INSERT INTO admin_audit (ts, email, action, detail, ip) VALUES (?1,?2,?3,?4,?5)")
      .bind(Date.now(), String(email || ""), String(action).slice(0, 40), String(detail || "").slice(0, 300), ip).run();
  } catch (e) {
    console.log("admin audit error", String(e));
  }
}

function jr(obj, status, extra) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", ...(extra || {}) },
  });
}

/** POST /admin/api/login {email, password} */
export async function handleLogin(request, env) {
  if (!env.SESSION_SECRET || !env.SUPABASE_URL || !env.SUPABASE_ANON_KEY || !env.TR_DB) {
    return jr({ error: "server_not_configured" }, 503);
  }
  const ip = request.headers.get("CF-Connecting-IP") || "unknown";
  let body = {};
  try { body = await request.json(); } catch { return jr({ error: "bad_request" }, 400); }
  const email = String(body.email || "").trim().toLowerCase().slice(0, 200);
  const password = String(body.password || "").slice(0, 300);
  if (!email || !password) return jr({ error: "bad_request" }, 400);

  await ensureAuthTables(env);
  const since = Date.now() - FAIL_WINDOW_MS;
  const f = await env.TR_DB.prepare("SELECT COUNT(*) AS n FROM admin_login_fail WHERE ts > ?1 AND (ip = ?2 OR email = ?3)")
    .bind(since, ip, email).first();
  if (f && Number(f.n) >= MAX_FAILS) {
    await audit(env, email, "login_blocked", "too many attempts", request);
    return jr({ error: "too_many_attempts" }, 429, { "Retry-After": "900" });
  }

  const fail = async (why) => {
    await env.TR_DB.prepare("INSERT INTO admin_login_fail (ip, email, ts) VALUES (?1,?2,?3)").bind(ip, email, Date.now()).run();
    await env.TR_DB.prepare("DELETE FROM admin_login_fail WHERE ts < ?1").bind(Date.now() - 24 * 3600 * 1000).run();
    await audit(env, email, "login_fail", why, request);
    return jr({ error: "invalid_credentials" }, 401);
  };

  let user = null;
  try {
    const base = String(env.SUPABASE_URL).trim().replace(/\/+$/, "");
    const r = await fetch(base + "/auth/v1/token?grant_type=password", {
      method: "POST",
      headers: { apikey: String(env.SUPABASE_ANON_KEY).trim(), "Content-Type": "application/json" },
      body: JSON.stringify({ email, password }),
    });
    if (r.ok) {
      const j = await r.json();
      user = j && j.user ? j.user : null;
    }
  } catch {
    return jr({ error: "auth_unavailable" }, 503);
  }
  if (!user || String(user.email || "").toLowerCase() !== email) return fail("bad password");
  if (!isPanelAdmin(env, email)) return fail("not admin");

  const { token } = await sign(env, email);
  await audit(env, email, "login_ok", "", request);
  return jr({ ok: true, email }, 200, {
    "Set-Cookie": `${COOKIE}=${token}; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=${TTL_SEC}`,
  });
}

export function handleLogout() {
  return jr({ ok: true }, 200, { "Set-Cookie": `${COOKIE}=; Path=/; HttpOnly; Secure; SameSite=Strict; Max-Age=0` });
}
