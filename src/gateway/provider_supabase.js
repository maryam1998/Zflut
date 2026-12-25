// آداپتورِ Supabase (GoTrue + PostgREST). تنها فایلِ درگاه که Supabase را می‌شناسد.
// ℹ️ OAuth گوگل با redirect (وب / بدونِ Client ID) از اینجا رد نمی‌شود و اپ مستقیم انجامش می‌دهد.

const TABLE = "user_sync";

function config(env) {
  const base = String(env.SUPABASE_URL || "").trim().replace(/\/+$/, "");
  const anon = String(env.SUPABASE_ANON_KEY || "").trim();
  if (!base || !anon) throw fail(500, "not_configured", "auth is not configured on the server");
  return { base, anon };
}

function fail(status, code, message) {
  return Object.assign(new Error(message || code), { status, code });
}

async function send(url, init) {
  const r = await fetch(url, init);
  if (r.ok) return r;
  let j = {};
  try { j = await r.json(); } catch { /* بدنه‌ی غیر JSON */ }
  // خطای ۵xx سمتِ Supabase به کاربر به‌صورتِ ۵۰۲ عمومی برمی‌گردد
  const status = r.status >= 500 ? 502 : r.status;
  const code = j.error_code || (typeof j.code === "string" ? j.code : "") || j.error || "upstream_error";
  throw fail(status, code, j.msg || j.message || j.error_description || code);
}

// درخواست‌های ورود. اگر کلیدِ sb_secret_ تنظیم باشد، IP واقعیِ کاربر به Supabase داده می‌شود
// تا سقفِ نرخ روی IP مشترکِ Worker پر نشود. این کلید هرگز برای خواندن/نوشتنِ داده استفاده نمی‌شود.
async function authCall(env, path, body, ip) {
  const { base, anon } = config(env);
  const secret = String(env.SUPABASE_SERVICE_KEY || "").trim();
  const headers = { "Content-Type": "application/json", apikey: anon };
  if (ip && secret.startsWith("sb_secret_")) {
    headers.apikey = secret;
    headers["Sb-Forwarded-For"] = ip;
  }
  const r = await send(`${base}/auth/v1/${path}`, { method: "POST", headers, body: JSON.stringify(body) });
  return r.json();
}

function user(u) {
  if (!u || !u.id) return null;
  const meta = u.user_metadata || {};
  return {
    id: u.id,
    email: u.email || "",
    email_verified: !!(u.email_confirmed_at || u.confirmed_at),
    provider: (u.app_metadata && u.app_metadata.provider) || "email",
    user_metadata: meta,
    created_at: u.created_at || null,
  };
}

function session(j) {
  if (!j || !j.access_token) return { session: null, user: user(j && (j.user || j)) };
  return {
    session: {
      access_token: j.access_token,
      refresh_token: j.refresh_token,
      token_type: j.token_type || "bearer",
      expires_in: j.expires_in,
      expires_at: j.expires_at || Math.floor(Date.now() / 1000) + Number(j.expires_in || 3600),
    },
    user: user(j.user),
  };
}

// داده‌ی کاربر: همیشه با کلیدِ anon + توکنِ خودِ کاربر، تا RLS برقرار بماند.
function rest(env, token, path, init = {}) {
  const { base, anon } = config(env);
  return send(`${base}/rest/v1/${path}`, {
    ...init,
    headers: { apikey: anon, Authorization: `Bearer ${token}`, "Content-Type": "application/json", ...(init.headers || {}) },
  });
}

// فقط برای پر کردنِ user_id؛ اعتبارِ توکن و مالکیتِ ردیف را Supabase (RLS) بررسی می‌کند.
function subject(token) {
  try {
    const part = token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    const sub = JSON.parse(atob(part)).sub;
    if (/^[0-9a-f-]{36}$/i.test(sub)) return sub;
  } catch { /* توکنِ خراب */ }
  throw fail(401, "bad_token", "invalid login");
}

export const supabaseProvider = {
  async signUp(env, email, password, name, ip) {
    return session(await authCall(env, "signup", { email, password, data: name ? { name } : {} }, ip));
  },
  async password(env, email, password, ip) {
    return session(await authCall(env, "token?grant_type=password", { email, password }, ip));
  },
  async google(env, idToken, accessToken, ip) {
    return session(await authCall(env, "token?grant_type=id_token",
      { provider: "google", id_token: idToken, access_token: accessToken }, ip));
  },
  async refresh(env, refreshToken, ip) {
    return session(await authCall(env, "token?grant_type=refresh_token", { refresh_token: refreshToken }, ip));
  },
  async sendOtp(env, email, ip) {
    await authCall(env, "otp", { email, create_user: false }, ip);
  },
  async verifyOtp(env, email, code, ip) {
    return session(await authCall(env, "verify", { type: "email", email, token: code }, ip));
  },
  async recover(env, email, redirectTo, ip) {
    await authCall(env, `recover?redirect_to=${encodeURIComponent(redirectTo)}`, { email }, ip);
  },
  async getUser(env, token) {
    const { base, anon } = config(env);
    const r = await send(`${base}/auth/v1/user`, { headers: { apikey: anon, Authorization: `Bearer ${token}` } });
    return { user: user(await r.json()) };
  },
  async logout(env, token, scope) {
    const { base, anon } = config(env);
    await send(`${base}/auth/v1/logout?scope=${scope}`, {
      method: "POST", headers: { apikey: anon, Authorization: `Bearer ${token}` },
    });
  },

  // پاسخ‌ها بدونِ parse عبور می‌کنند (داده‌ی کاربر ممکن است بزرگ باشد و CPU محدود است).
  async syncHeads(env, token) {
    return (await rest(env, token, `${TABLE}?select=key,updated_at`)).body;
  },
  async syncGet(env, token, key) {
    return (await rest(env, token, `${TABLE}?select=key,value,device_id,updated_at&key=eq.${key}`)).body;
  },
  async syncPut(env, token, key, valueJson, deviceId, updatedAt) {
    const head = JSON.stringify({ user_id: subject(token), key, device_id: deviceId, updated_at: updatedAt });
    await rest(env, token, `${TABLE}?on_conflict=user_id,key`, {
      method: "POST",
      headers: { Prefer: "resolution=merge-duplicates,return=minimal" },
      body: `${head.slice(0, -1)},"value":${valueJson}}`,
    });
  },
  async syncBackup(env, token, deviceId) {
    const r = await rest(env, token, "rpc/backup_user_sync", { method: "POST", body: JSON.stringify({ p_device: deviceId }) });
    return (await r.json()) === true;
  },
};
