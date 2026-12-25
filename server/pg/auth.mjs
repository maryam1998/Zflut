// Auth و user_sync روی Postgres، با همان شکلِ APIِ Supabase که src/ صدا می‌زند
// (/auth/v1 و /rest/v1). پس هیچ کدی در src/ یا اپ عوض نمی‌شود.
import { createHash, createHmac, randomBytes, randomInt, randomUUID, timingSafeEqual } from "node:crypto";

const ACCESS_TTL = 3600;
const OTP_TTL = 3600 * 1000;
const COOLDOWN = 60 * 1000;
const MAX_OTP_ATTEMPTS = 5;
const SYNC_KEYS = new Set(["data", "packs", "data_prev"]);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const fail = (status, code, msg) => Object.assign(new Error(msg || code), { status, code });
const sha = (s) => createHash("sha256").update(s).digest("hex");
export const hashRefresh = sha;
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const parse = (v) => (typeof v === "string" ? JSON.parse(v) : v);
const iso = (v) => (v == null ? null : v instanceof Date ? v.toISOString() : String(v).replace(" ", "T").replace(/\+00$/, "+00:00"));
const now = () => new Date().toISOString();
const json = (body, status = 200) => new Response(typeof body === "string" ? body : JSON.stringify(body), {
  status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
});

export function deriveKeys(secret) {
  const k = (label) => createHmac("sha256", secret).update(label).digest("hex");
  return { anon: `sb_publishable_${k("anon")}`, service: `sb_secret_${k("service")}` };
}

export function createAuth({ db, secret, publicUrl, googleClientIds = [], sendMail, fetchImpl = fetch }) {
  if (!secret || secret.length < 32) throw new Error("AUTH_JWT_SECRET must be at least 32 characters");
  const keys = deriveKeys(secret);
  const one = async (q, sql, p) => (await q.query(sql, p)).rows[0] || null;
  const byEmail = (email) => one(db, "SELECT * FROM zauth.users WHERE lower(email) = $1", [email]);
  const byId = (id) => one(db, "SELECT * FROM zauth.users WHERE id = $1", [id]);
  const banned = (u) => u.banned_until && new Date(u.banned_until) > new Date();

  function publicUser(u) {
    return {
      id: u.id, aud: "authenticated", role: "authenticated", email: u.email || "",
      email_confirmed_at: iso(u.email_confirmed_at), last_sign_in_at: iso(u.last_sign_in_at),
      banned_until: iso(u.banned_until), created_at: iso(u.created_at), updated_at: iso(u.updated_at),
      app_metadata: parse(u.raw_app_meta_data) || {}, user_metadata: parse(u.raw_user_meta_data) || {},
    };
  }

  // ───── توکن‌ها ─────
  function sign(claims) {
    const data = `${b64({ alg: "HS256", typ: "JWT" })}.${b64(claims)}`;
    return `${data}.${createHmac("sha256", secret).update(data).digest("base64url")}`;
  }
  async function authenticate(request, { allowExpired = false } = {}) {
    const token = (request.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    const [h, p, s, extra] = token.split(".");
    const bad = () => fail(401, "bad_jwt", "invalid login");
    if (!s || extra !== undefined || h !== b64({ alg: "HS256", typ: "JWT" })) throw bad();
    const good = createHmac("sha256", secret).update(`${h}.${p}`).digest("base64url");
    if (good.length !== s.length || !timingSafeEqual(Buffer.from(good), Buffer.from(s))) throw bad();
    const c = JSON.parse(Buffer.from(p, "base64url").toString());
    if (!allowExpired && c.exp < Date.now() / 1000) throw bad();
    const row = await one(db, "SELECT id FROM zauth.sessions WHERE id = $1 AND user_id = $2", [c.session_id, c.sub]);
    if (!row) throw fail(401, "session_not_found", "session not found");
    const user = await byId(c.sub);
    if (!user || banned(user)) throw fail(401, "user_banned", "user not allowed");
    return { user, claims: c };
  }

  async function tokens(q, user, sessionId, amr, parentHash) {
    const refresh = randomBytes(24).toString("base64url");
    await q.query("INSERT INTO zauth.refresh_tokens (token_hash, session_id, created_at) VALUES ($1, $2, $3)", [sha(refresh), sessionId, now()]);
    if (parentHash) await q.query("UPDATE zauth.refresh_tokens SET child_hash = $2 WHERE token_hash = $1", [parentHash, sha(refresh)]);
    const iat = Math.floor(Date.now() / 1000);
    return {
      access_token: sign({ iss: `${publicUrl}/auth/v1`, aud: "authenticated", role: "authenticated", sub: user.id, email: user.email, session_id: sessionId, amr, iat, exp: iat + ACCESS_TTL }),
      refresh_token: refresh, token_type: "bearer", expires_in: ACCESS_TTL, expires_at: iat + ACCESS_TTL,
      user: publicUser(user),
    };
  }

  async function newSession(userId, method) {
    const user = await byId(userId);
    if (banned(user)) throw fail(403, "user_banned", "user is banned");
    const id = randomUUID();
    const amr = [{ method, timestamp: Math.floor(Date.now() / 1000) }];
    return db.tx(async (q) => {
      await q.query("INSERT INTO zauth.sessions (id, user_id, amr, created_at) VALUES ($1, $2, $3::jsonb, $4)", [id, userId, JSON.stringify(amr), now()]);
      await q.query("UPDATE zauth.users SET last_sign_in_at = $2 WHERE id = $1", [userId, now()]);
      return tokens(q, user, id, amr);
    });
  }

  async function refresh(token) {
    const hash = sha(String(token || ""));
    const row = await one(db,
      "SELECT r.*, s.user_id, s.amr FROM zauth.refresh_tokens r JOIN zauth.sessions s ON s.id = r.session_id WHERE r.token_hash = $1", [hash]);
    if (!row) throw fail(400, "refresh_token_not_found", "Invalid Refresh Token: Refresh Token Not Found");
    const user = await byId(row.user_id);
    if (banned(user)) throw fail(400, "user_banned", "user is banned");
    const out = await db.tx(async (q) => {
      const won = await one(q, "UPDATE zauth.refresh_tokens SET revoked_at = $2 WHERE token_hash = $1 AND revoked_at IS NULL RETURNING token_hash", [hash, now()]);
      if (!won) {
        // پاسخِ قبلی به گوشی نرسیده: تا وقتی توکنِ جانشین استفاده نشده، دوباره می‌دهیم
        const old = await one(q, "SELECT revoked_at, child_hash FROM zauth.refresh_tokens WHERE token_hash = $1", [hash]);
        const child = old.child_hash && await one(q, "UPDATE zauth.refresh_tokens SET revoked_at = $2 WHERE token_hash = $1 AND revoked_at IS NULL RETURNING token_hash", [old.child_hash, now()]);
        if (!child && Date.now() - new Date(old.revoked_at).getTime() > 10000) {
          await q.query("DELETE FROM zauth.sessions WHERE id = $1", [row.session_id]); // استفاده‌ی مجدد از توکنِ سوخته
          return null;
        }
      }
      return tokens(q, user, row.session_id, parse(row.amr), hash);
    });
    if (!out) throw fail(400, "refresh_token_already_used", "Invalid Refresh Token: Already Used");
    return out;
  }

  // ───── کاربر و رمز ─────
  const hashPassword = async (pw) => (await one(db, "SELECT crypt($1, gen_salt('bf', 10)) AS h", [pw])).h;
  const passwordOk = async (pw, hash) => !!(await one(db, "SELECT crypt($1, $2) = $2 AS ok", [pw, hash]))?.ok;
  function checkPassword(pw) {
    if (typeof pw !== "string" || pw.length < 6 || Buffer.byteLength(pw) > 72) throw fail(422, "weak_password", "Password should be 6 to 72 characters");
  }

  async function createUser(email, { provider, meta = {}, confirmed = false }) {
    const id = randomUUID();
    await db.query(
      "INSERT INTO zauth.users (id, email, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at) VALUES ($1,$2,$3,$4::jsonb,$5::jsonb,$6,$6) ON CONFLICT DO NOTHING",
      [id, email, confirmed ? now() : null, JSON.stringify({ provider, providers: [provider] }), JSON.stringify(meta), now()]);
    return byEmail(email);
  }

  /** مالکیتِ ایمیل ثابت شد. رمزی که روی حسابِ تأییدنشده بوده قابلِ اعتماد نیست. */
  async function confirmEmail(userId, passwordHash = null) {
    await db.query(
      "UPDATE zauth.users SET encrypted_password = $2, email_confirmed_at = $3, updated_at = $3 WHERE id = $1 AND email_confirmed_at IS NULL",
      [userId, passwordHash, now()]);
  }

  // ───── کدها و لینک‌های یک‌بارمصرف ─────
  async function issue(user, kind, passwordHash = null) {
    const recent = await one(db, "SELECT token_hash FROM zauth.one_time_tokens WHERE user_id = $1 AND kind = $2 AND created_at > $3",
      [user.id, kind, new Date(Date.now() - COOLDOWN).toISOString()]);
    if (recent) throw fail(429, "over_email_send_rate_limit", "Please wait a minute before requesting another email");
    const code = kind === "otp" ? String(randomInt(0, 1000000)).padStart(6, "0") : null;
    const tokenHash = randomBytes(24).toString("base64url");
    const stored = sha(code ? `${user.id}:${code}` : tokenHash);
    await db.query("DELETE FROM zauth.one_time_tokens WHERE user_id = $1 AND kind = $2", [user.id, kind]);
    await db.query("INSERT INTO zauth.one_time_tokens (token_hash, user_id, kind, password_hash, created_at, expires_at) VALUES ($1,$2,$3,$4,$5,$6)",
      [stored, user.id, kind, passwordHash, now(), new Date(Date.now() + OTP_TTL).toISOString()]);
    try {
      await sendMail(user.email, kind, { code, tokenHash, publicUrl });
    } catch (e) {
      await db.query("DELETE FROM zauth.one_time_tokens WHERE token_hash = $1", [stored]);
      console.error("[auth] mail failed:", e.message);
      throw fail(502, "email_send_failed", "could not send email");
    }
  }
  const expired = () => fail(403, "otp_expired", "Token has expired or is invalid");
  /** اتمیک و یک‌بارمصرف */
  const consume = (hash, kind) => one(db,
    "DELETE FROM zauth.one_time_tokens WHERE token_hash = $1 AND kind = $2 AND expires_at > $3 RETURNING user_id, password_hash", [hash, kind, now()]);

  async function verifyCode(email, code) {
    const u = await byEmail(email);
    if (!u) throw expired();
    const tried = await db.query("UPDATE zauth.one_time_tokens SET attempts = attempts + 1 WHERE user_id = $1 AND kind = 'otp' AND attempts < $2 RETURNING user_id", [u.id, MAX_OTP_ATTEMPTS]);
    if (!tried.rows.length || !(await consume(sha(`${u.id}:${code}`), "otp"))) throw expired();
    await confirmEmail(u.id);
    return newSession(u.id, "otp");
  }

  // ───── گوگل ─────
  let certs = { at: 0, keys: [] };
  async function verifyGoogle(idToken) {
    const bad = () => fail(400, "invalid_grant", "invalid Google token");
    const [h, p, s] = String(idToken).split(".");
    if (!s) throw bad();
    let head, c;
    try { head = JSON.parse(Buffer.from(h, "base64url")); c = JSON.parse(Buffer.from(p, "base64url")); } catch { throw bad(); }
    if (head.alg !== "RS256") throw bad();
    if (Date.now() - certs.at > 3600000 || !certs.keys.some((k) => k.kid === head.kid)) {
      const r = await fetchImpl("https://www.googleapis.com/oauth2/v3/certs", { signal: AbortSignal.timeout(10000) });
      if (!r.ok) throw fail(502, "upstream_error", "cannot reach Google");
      certs = { at: Date.now(), keys: (await r.json()).keys };
    }
    const jwk = certs.keys.find((k) => k.kid === head.kid);
    if (!jwk) throw bad();
    const alg = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
    const key = await crypto.subtle.importKey("jwk", jwk, alg, false, ["verify"]);
    if (!(await crypto.subtle.verify(alg, key, Buffer.from(s, "base64url"), Buffer.from(`${h}.${p}`)))) throw bad();
    if (!["accounts.google.com", "https://accounts.google.com"].includes(c.iss) || !googleClientIds.includes(c.aud) ||
      !(c.exp > Date.now() / 1000) || !c.sub || !c.email || String(c.email_verified) !== "true") throw bad();
    return c;
  }

  async function googleSignIn(idToken) {
    const g = await verifyGoogle(idToken);
    const email = g.email.toLowerCase();
    const linked = await one(db, "SELECT user_id FROM zauth.identities WHERE provider = 'google' AND provider_id = $1", [g.sub]);
    let u = linked ? await byId(linked.user_id) : await byEmail(email);
    if (!u) u = await createUser(email, { provider: "google", confirmed: true, meta: { name: g.name, full_name: g.name, avatar_url: g.picture } });
    await confirmEmail(u.id);
    if (!linked) {
      await db.query("INSERT INTO zauth.identities (provider, provider_id, user_id, identity_data, created_at) VALUES ('google',$1,$2,$3::jsonb,$4) ON CONFLICT DO NOTHING",
        [g.sub, u.id, JSON.stringify({ sub: g.sub, email }), now()]);
    }
    return newSession(u.id, "oauth");
  }

  // ───── مسیرها ─────
  async function signup(b) {
    const email = String(b.email || "").trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw fail(400, "validation_failed", "invalid email");
    checkPassword(b.password);
    const hash = await hashPassword(b.password);
    const existing = await byEmail(email);
    // برای حسابِ تأییدشده همان پاسخِ ظاهری، تا وجودِ ایمیل لو نرود
    if (existing?.email_confirmed_at) return { id: randomUUID(), email, user_metadata: {}, app_metadata: { provider: "email" }, created_at: now() };
    const u = existing || await createUser(email, { provider: "email", meta: b.data || {} });
    await issue(u, "confirm", hash);
    return publicUser(u);
  }

  async function passwordLogin(b) {
    const u = await byEmail(String(b.email || "").trim().toLowerCase());
    const pw = String(b.password || "");
    if (!u?.encrypted_password) {
      await hashPassword(pw); // زمانِ پاسخِ یکسان
      if (u && !u.email_confirmed_at) {
        // ثبت‌نامِ تأییدنشده: رمز هنوز روی لینک است
        const pending = await one(db, "SELECT password_hash FROM zauth.one_time_tokens WHERE user_id = $1 AND kind = 'confirm'", [u.id]);
        if (pending && await passwordOk(pw, pending.password_hash)) throw fail(400, "email_not_confirmed", "Email not confirmed");
      }
      throw fail(400, "invalid_credentials", "Invalid login credentials");
    }
    if (!(await passwordOk(pw, u.encrypted_password))) throw fail(400, "invalid_credentials", "Invalid login credentials");
    if (!u.email_confirmed_at) throw fail(400, "email_not_confirmed", "Email not confirmed");
    return newSession(u.id, "password");
  }

  async function changePassword(request, b) {
    const { user, claims } = await authenticate(request);
    // فقط نشستِ لینکِ بازیابی (صفحه‌ی /reset-password)
    if (!claims.amr?.some((a) => a.method === "recovery" && a.timestamp > Date.now() / 1000 - 3600)) throw fail(403, "reauthentication_needed", "not allowed");
    checkPassword(b.password);
    if (user.encrypted_password && await passwordOk(b.password, user.encrypted_password)) throw fail(422, "same_password", "New password should be different");
    await db.query("UPDATE zauth.users SET encrypted_password = $2, updated_at = $3 WHERE id = $1", [user.id, await hashPassword(b.password), now()]);
    await db.query("DELETE FROM zauth.sessions WHERE user_id = $1 AND id <> $2", [user.id, claims.session_id]);
    return publicUser(user);
  }

  async function sync(request, url, body) {
    const { user } = await authenticate(request);
    if (url.pathname.endsWith("/backup_user_sync")) {
      const r = await db.query(
        `INSERT INTO zauth.user_sync (user_id, key, value, device_id, updated_at)
         SELECT user_id, 'data_prev', value, $2::text, $3::timestamptz FROM zauth.user_sync
          WHERE user_id = $1 AND key = 'data' AND jsonb_typeof(value) = 'object' AND length(value::text) >= 500
         ON CONFLICT (user_id, key) DO UPDATE SET value = excluded.value, device_id = excluded.device_id, updated_at = excluded.updated_at
         RETURNING true AS done`, [user.id, JSON.parse(body).p_device, now()]);
      return json(r.rows.length ? "true" : "null");
    }
    if (request.method === "POST") {
      const head = JSON.parse(body);
      // متنِ خامِ value نگه داشته می‌شود تا عددهای بزرگ دقتشان را از دست ندهند
      const at = body.indexOf(',"value":');
      if (at < 0 || !SYNC_KEYS.has(head.key)) throw fail(400, "bad_json");
      const value = body.slice(at + 9, -1);
      JSON.parse(value);
      await db.query(
        `INSERT INTO zauth.user_sync (user_id, key, value, device_id, updated_at) VALUES ($1,$2,$3::jsonb,$4,$5)
         ON CONFLICT (user_id, key) DO UPDATE SET value = excluded.value, device_id = excluded.device_id, updated_at = excluded.updated_at`,
        [user.id, head.key, value, head.device_id, head.updated_at]);
      return new Response(null, { status: 201 });
    }
    const key = url.searchParams.get("key")?.replace(/^eq\./, "");
    if (!key) {
      const { rows } = await db.query("SELECT key, updated_at::text AS updated_at FROM zauth.user_sync WHERE user_id = $1", [user.id]);
      return json(rows.map((r) => ({ key: r.key, updated_at: iso(r.updated_at) })));
    }
    const { rows } = await db.query("SELECT key, value::text AS value, device_id, updated_at::text AS updated_at FROM zauth.user_sync WHERE user_id = $1 AND key = $2", [user.id, key]);
    return json(`[${rows.map((r) => `{"key":${JSON.stringify(r.key)},"value":${r.value},"device_id":${JSON.stringify(r.device_id)},"updated_at":${JSON.stringify(iso(r.updated_at))}}`).join(",")}]`);
  }

  async function stats() {
    const month = new Date(Date.UTC(new Date().getUTCFullYear(), new Date().getUTCMonth(), 1)).toISOString();
    const s = await one(db,
      `SELECT pg_database_size(current_database()) AS db_bytes,
        (SELECT COUNT(*) FROM zauth.users) AS users_total,
        (SELECT COUNT(*) FROM zauth.users WHERE last_sign_in_at >= $1) AS mau,
        (SELECT COUNT(*) FROM pg_stat_activity) AS connections,
        current_setting('max_connections') AS max_connections`, [month]);
    return { db_bytes: Number(s.db_bytes), users_total: Number(s.users_total), mau: Number(s.mau), connections: Number(s.connections), max_connections: Number(s.max_connections), storage_bytes: 0, storage_files: 0, tables: [] };
  }

  async function route(request, external) {
    const url = new URL(request.url);
    const path = url.pathname;
    const m = request.method;
    const apikey = request.headers.get("apikey");
    if (apikey !== keys.anon && apikey !== keys.service) throw fail(401, "no_api_key", "invalid api key");
    const service = () => { if (apikey !== keys.service) throw fail(403, "not_admin", "forbidden"); };
    const body = m === "GET" || m === "HEAD" ? "" : await request.text();
    const b = () => JSON.parse(body || "{}");

    if (path === "/rest/v1/rpc/admin_usage_stats") { service(); return json(await stats()); }
    if (path === "/rest/v1/user_sync" || path === "/rest/v1/rpc/backup_user_sync") return sync(request, url, body);

    if (path === "/auth/v1/signup" && m === "POST") return json(await signup(b()));
    if (path === "/auth/v1/token" && m === "POST") {
      const grant = url.searchParams.get("grant_type");
      if (grant === "password") return json(await passwordLogin(b()));
      if (grant === "refresh_token") return json(await refresh(b().refresh_token));
      if (grant === "id_token" && b().provider === "google") return json(await googleSignIn(b().id_token));
    }
    if (path === "/auth/v1/otp" && m === "POST") {
      const u = await byEmail(String(b().email || "").toLowerCase());
      if (u) await issue(u, "otp");
      return json({});
    }
    if (path === "/auth/v1/recover" && m === "POST") {
      const u = await byEmail(String(b().email || "").toLowerCase());
      if (u) await issue(u, "recovery");
      return json({});
    }
    if (path === "/auth/v1/verify" && m === "POST") {
      const v = b();
      // کدِ ۶رقمی فقط از /v1 (که سقفِ نرخ دارد)، نه مستقیم از اینترنت
      if (v.type === "email" && !external) return json(await verifyCode(String(v.email || "").toLowerCase(), String(v.token || "")));
      if (v.type === "recovery") {
        const t = await consume(sha(String(v.token_hash || "")), "recovery");
        if (!t) throw expired();
        await confirmEmail(t.user_id);
        return json(await newSession(t.user_id, "recovery"));
      }
    }
    if (path === "/auth/v1/user") {
      if (m === "GET") return json(publicUser((await authenticate(request)).user));
      if (m === "PUT") return json(await changePassword(request, b()));
    }
    if (path === "/auth/v1/logout" && m === "POST") {
      const { user, claims } = await authenticate(request, { allowExpired: true });
      const scope = url.searchParams.get("scope") || "global";
      const sql = scope === "local" ? "id = $2" : scope === "others" ? "id <> $2" : "$2::text IS NOT NULL";
      await db.query(`DELETE FROM zauth.sessions WHERE user_id = $1 AND ${sql}`, [user.id, claims.session_id]);
      return new Response(null, { status: 204 });
    }
    if (path === "/auth/v1/admin/users" && m === "GET") {
      service();
      const size = Math.min(Number(url.searchParams.get("per_page")) || 50, 1000);
      const skip = (Math.max(Number(url.searchParams.get("page")) || 1, 1) - 1) * size;
      const { rows } = await db.query("SELECT * FROM zauth.users ORDER BY created_at, id LIMIT $1 OFFSET $2", [size, skip]);
      return json({ users: rows.map(publicUser) });
    }
    if (path.startsWith("/auth/v1/admin/users/") && m === "GET") {
      service();
      const id = path.slice(21);
      const u = UUID.test(id) && await byId(id);
      if (!u) throw fail(404, "user_not_found");
      return json(publicUser(u));
    }
    throw fail(404, "not_found");
  }

  function page(text, form = "") {
    return new Response(`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>AllLingOne</title><body style="font-family:sans-serif;text-align:center;padding:48px 16px"><p>${text}</p>${form}`, {
      headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer", "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'" },
    });
  }
  /** لینکِ تأییدِ ثبت‌نام. GET فقط دکمه نشان می‌دهد تا اسکنرِ ایمیل توکن را نسوزاند. */
  async function confirmPage(request) {
    const token = new URL(request.url).searchParams.get("token") || "";
    if (!/^[A-Za-z0-9_-]{32}$/.test(token)) return page("This link is invalid.");
    if (request.method !== "POST") return page("Confirm your email", `<form method="post" action="?token=${token}"><button style="padding:12px 28px">Confirm</button></form>`);
    const t = await consume(sha(token), "confirm");
    if (!t) return page("This link has expired or was already used.");
    await confirmEmail(t.user_id, t.password_hash);
    return page("Email confirmed. Go back to the app and sign in.");
  }

  return {
    keys,
    /** فراخوانیِ داخلیِ Worker؛ درخواستِ مستقیم از اینترنت با external: true */
    async handle(request, { external = false } = {}) {
      try {
        if (new URL(request.url).pathname === "/auth/v1/confirm") return await confirmPage(request);
        return await route(request, external);
      } catch (e) {
        if (!e.status) console.error("[auth]", e.stack || e.message);
        const status = e.status || (e instanceof SyntaxError ? 400 : 500);
        return json({ error_code: e.status ? e.code : "unexpected_failure", msg: e.status ? e.message : "request failed" }, status);
      }
    },
  };
}

/** تنها مسیرهایی که از اینترنت باز می‌شوند (صفحه‌ی تأیید و صفحه‌ی بازیابیِ رمز). */
export function isPublicAuthRoute(method, path) {
  if (path === "/auth/v1/confirm") return method === "GET" || method === "POST";
  return (method === "POST" && (path === "/auth/v1/verify" || path === "/auth/v1/logout")) || (method === "PUT" && path === "/auth/v1/user");
}
