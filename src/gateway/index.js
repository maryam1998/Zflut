// 🚪 درگاهِ مستقل از ارائه‌دهنده برای ورود و همگام‌سازی (/v1/*).
// اپ فقط این قرارداد را می‌شناسد؛ ارائه‌دهنده با DB_PROVIDER عوض می‌شود (پیش‌فرض: supabase).
// توضیح: docs/MIGRATION.md
import { supabaseProvider } from "./provider_supabase.js";
import { parseOverrides } from "../upstreams.js";

const PROVIDERS = { supabase: supabaseProvider }; // postgres در مرحله‌ی ۵ اضافه می‌شود

const MAX_AUTH_BODY = 16 * 1024;
const MAX_SYNC_BODY = 10 * 1024 * 1024;
const SYNC_KEYS = new Set(["data", "packs", "data_prev"]);

// [تعداد مجاز، طولِ پنجره به ثانیه]. سقفِ IP بالاست چون اپراتورهای موبایل IP مشترک دارند.
const IP_LIMIT = [100, 3600];
const EMAIL_LIMITS = { password: [10, 600], "otp/verify": [10, 600], otp: [5, 3600], recover: [5, 3600] };

class HttpError extends Error {
  constructor(status, code, message) { super(message || code); this.status = status; this.code = code; }
}

function reply(status, body, cors) {
  return new Response(body === null || body instanceof ReadableStream || typeof body === "string" ? body : JSON.stringify(body), {
    status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store", ...cors },
  });
}

async function readText(request, max) {
  if (Number(request.headers.get("Content-Length") || 0) > max) throw new HttpError(413, "too_large");
  const text = await request.text();
  if (text.length > max) throw new HttpError(413, "too_large");
  return text;
}

async function readJson(request) {
  const text = await readText(request, MAX_AUTH_BODY);
  try {
    const j = JSON.parse(text || "{}");
    if (j && typeof j === "object") return j;
  } catch { /* پایین خطا می‌دهیم */ }
  throw new HttpError(400, "bad_json");
}

function need(body, ...names) {
  for (const n of names) {
    if (typeof body[n] !== "string" || !body[n]) throw new HttpError(400, "missing_field", `${n} is required`);
  }
}

async function sha(text) {
  const h = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(h)].slice(0, 12).map((b) => b.toString(16).padStart(2, "0")).join("");
}

// از همان جدولِ rate_limit استفاده می‌کند؛ کلید باید با تاریخ شروع شود تا پاک‌سازیِ فعلی درست بماند.
async function hit(env, bucket, id, [max, windowSec]) {
  if (!env.TR_DB) return;
  let n = 0;
  try {
    await env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS rate_limit (k TEXT PRIMARY KEY, n INTEGER NOT NULL)").run();
    const k = `${new Date().toISOString().slice(0, 10)}:gw:${bucket}:${Math.floor(Date.now() / 1000 / windowSec)}:${await sha(id)}`;
    const row = await env.TR_DB.prepare(
      "INSERT INTO rate_limit (k, n) VALUES (?1, 1) ON CONFLICT(k) DO UPDATE SET n = n + 1 RETURNING n"
    ).bind(k).first();
    n = row ? row.n : 0;
  } catch (e) {
    console.error("[gateway] rate_limit error", String(e));
  }
  if (n > max) throw new HttpError(429, "over_request_rate_limit", "Too many requests, try again later");
}

function bearer(request) {
  const m = /^Bearer\s+([A-Za-z0-9._-]+)$/i.exec(request.headers.get("Authorization") || "");
  if (!m) throw new HttpError(401, "login_required", "login required");
  return m[1];
}

async function handleAuth(request, env, url, action, provider) {
  const method = request.method;
  if (action === "user" && method === "GET") return [200, await provider.getUser(env, bearer(request))];
  if (method !== "POST") throw new HttpError(404, "not_found");
  if (action === "logout") {
    const b = await readJson(request);
    const scope = ["local", "global", "others"].includes(b.scope) ? b.scope : "local";
    await provider.logout(env, bearer(request), scope);
    return [200, { ok: true }];
  }

  const ip = request.headers.get("CF-Connecting-IP") || "";
  const b = await readJson(request);
  if (action === "refresh") {
    need(b, "refresh_token");
    return [200, await provider.refresh(env, b.refresh_token, ip)];
  }
  if (!["signup", "password", "google", "otp", "otp/verify", "recover"].includes(action)) {
    throw new HttpError(404, "not_found");
  }
  if (ip) await hit(env, "ip", ip, IP_LIMIT);
  if (action === "google") {
    need(b, "id_token");
    return [200, await provider.google(env, b.id_token, b.access_token, ip)];
  }
  need(b, "email");
  const email = b.email.trim().toLowerCase();
  if (EMAIL_LIMITS[action]) await hit(env, action, email, EMAIL_LIMITS[action]);

  switch (action) {
    case "signup":
      need(b, "password");
      return [200, await provider.signUp(env, email, b.password, typeof b.name === "string" ? b.name : "", ip)];
    case "password":
      need(b, "password");
      return [200, await provider.password(env, email, b.password, ip)];
    case "otp":
      await provider.sendOtp(env, email, ip);
      return [200, { ok: true }];
    case "otp/verify":
      need(b, "code");
      return [200, await provider.verifyOtp(env, email, b.code, ip)];
    default: // recover
      await provider.recover(env, email, `${url.origin}/reset-password`, ip);
      return [200, { ok: true }];
  }
}

async function handleSync(request, env, url, rest, provider) {
  const token = bearer(request);
  if (rest === "" && request.method === "GET") return [200, await provider.syncHeads(env, token)];
  if (rest === "backup" && request.method === "POST") {
    const b = await readJson(request);
    need(b, "device_id");
    return [200, { done: await provider.syncBackup(env, token, b.device_id) }];
  }
  if (!SYNC_KEYS.has(rest)) throw new HttpError(404, "not_found");
  if (request.method === "GET") return [200, await provider.syncGet(env, token, rest)];
  if (request.method === "POST") {
    const deviceId = (url.searchParams.get("device_id") || "").slice(0, 200);
    const updatedAt = url.searchParams.get("updated_at") || "";
    if (!deviceId || !Number.isFinite(Date.parse(updatedAt))) {
      throw new HttpError(400, "missing_field", "device_id and updated_at are required");
    }
    const value = (await readText(request, MAX_SYNC_BODY)).trim();
    if (!value.startsWith("{")) throw new HttpError(400, "bad_json");
    await provider.syncPut(env, token, rest, value, deviceId, updatedAt);
    return [200, { ok: true }];
  }
  throw new HttpError(404, "not_found");
}

export async function handleGateway(request, env, cors) {
  const url = new URL(request.url);
  try {
    // تنظیماتِ عمومیِ اپ (بدونِ ورود)؛ مستقل از ارائه‌دهنده‌ی دیتابیس
    if (url.pathname === "/v1/config" && request.method === "GET") {
      return reply(200, { model_mirrors: Object.fromEntries(parseOverrides(env.MODEL_URL_OVERRIDES)) }, cors);
    }
    const name = String(env.DB_PROVIDER || "supabase").trim().toLowerCase();
    const provider = PROVIDERS[name];
    if (!provider) throw new HttpError(501, "provider_unavailable", `DB_PROVIDER "${name}" is not implemented`);
    const path = url.pathname.replace(/\/+$/, "");
    // برای بررسیِ تنظیمات: آیا IP واقعیِ کاربر (Sb-Forwarded-For) فرستاده می‌شود؟
    if (path === "/v1/status" && request.method === "GET") {
      return reply(200, {
        provider: name,
        ip_forwarding_key: String(env.SUPABASE_SERVICE_KEY || "").trim().startsWith("sb_secret_"),
        ai_url_overrides: parseOverrides(env.AI_URL_OVERRIDES).length,
        model_mirrors: parseOverrides(env.MODEL_URL_OVERRIDES).length,
      }, cors);
    }
    if (path.startsWith("/v1/auth/")) {
      return reply(...(await handleAuth(request, env, url, path.slice(9), provider)), cors);
    }
    if (path === "/v1/sync" || path.startsWith("/v1/sync/")) {
      return reply(...(await handleSync(request, env, url, path.slice(9), provider)), cors);
    }
    throw new HttpError(404, "not_found");
  } catch (e) {
    const status = Number(e && e.status) || 502;
    if (status >= 500) console.error("[gateway]", url.pathname, String(e && e.message));
    const message = status === 502 ? "upstream error" : e.message;
    return reply(status, { error: { code: (e && e.code) || "upstream_error", message } }, cors);
  }
}
