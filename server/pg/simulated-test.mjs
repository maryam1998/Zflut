// آزمایشِ منطقِ DB_PROVIDER=postgres با Postgresِ «شبیه‌سازی‌شده» روی SQLite (بدونِ سرور و اینترنت).
// ⚠️ خودِ SQL را روی Postgresِ واقعی آزمایش نمی‌کند.
import assert from "node:assert/strict";
import { createHash, randomBytes } from "node:crypto";
import { readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { DatabaseSync } from "node:sqlite";
import { createApp } from "../app.mjs";
import { loadConfig } from "../config.mjs";
import { exportD1 } from "../export-d1.mjs";

const sqlite = new DatabaseSync(":memory:");
sqlite.function("gen_salt", { varargs: true }, () => randomBytes(8).toString("hex"));
sqlite.function("crypt", (pw, salt) => `${salt.split("$")[0]}$${createHash("sha256").update(salt.split("$")[0] + pw).digest("hex")}`);
sqlite.exec("ATTACH ':memory:' AS zauth");
sqlite.exec(readFileSync(new URL("./schema.sql", import.meta.url), "utf8")
  .replace(/CREATE (EXTENSION|SCHEMA)[^;]*;/g, "").replace(/REFERENCES zauth\./g, "REFERENCES ")
  .replace(/INDEX IF NOT EXISTS (\w+) ON zauth\./g, "INDEX IF NOT EXISTS zauth.$1 ON ").replace(/WHERE email IS NOT NULL.*?;/, ";"));
sqlite.exec("PRAGMA foreign_keys = ON");
const query = async (sql, params = []) => {
  const rows = sqlite.prepare(sql.replace(/::\w+/g, "").replace(/\$(\d+)/g, "?$1")).all(...params).map((r) => ({ ...r }));
  return { rows, rowCount: rows.length };
};
const pgDb = { query, tx: (fn) => fn({ query }), close: async () => {} };

const mails = [];
const realFetch = globalThis.fetch;
globalThis.fetch = async (input, init) => {
  const url = String(input?.url ?? input);
  if (url.startsWith("http://127.0.0.1")) return realFetch(input, init);
  if (url.startsWith("https://api.resend.com/")) { mails.push(JSON.parse(init.body)); return Response.json({}); }
  throw new Error(`unexpected network call: ${url}`);
};

const file = `${tmpdir()}/zflut-pg-${process.pid}.sqlite`;
const { env: base } = loadConfig();
const env = { ...base, SQLITE_PATH: file, DB_PROVIDER: "postgres", PUBLIC_URL: "https://api.test", AUTH_JWT_SECRET: "j".repeat(40),
  SESSION_SECRET: "s".repeat(40), MAIL_FROM: "a@api.test", RESEND_API_KEY: "r", SMTP_URL: "", ADMIN_PANEL_EMAILS: "a@b.com", VIP_EMAILS: "" };
const app = await createApp(env, [], { pgDb });
await new Promise((r) => app.server.listen(0, "127.0.0.1", r));
const url = `http://127.0.0.1:${app.server.address().port}`;
const call = async (method, path, body, token, headers = {}) => {
  const r = await realFetch(url + path, { method, headers: { "Content-Type": "application/json", ...(token && { Authorization: `Bearer ${token}` }), ...headers }, body: body && JSON.stringify(body) });
  const text = await r.text();
  let j = null;
  try { j = JSON.parse(text); } catch {}
  return { status: r.status, j, text, headers: r.headers };
};

try {
  assert.equal((await call("GET", "/v1/status")).j.provider, "postgres");

  // ثبت‌نام → لینکِ تأیید → ورود
  let r = await call("POST", "/v1/auth/signup", { email: "A@b.com", password: "secret123", name: "A" });
  assert.equal(r.status, 200, r.text);
  assert.equal(r.j.session, null);
  r = await call("POST", "/v1/auth/password", { email: "a@b.com", password: "secret123" });
  assert.equal(r.j.error.code, "email_not_confirmed");
  const token = mails.at(-1).html.match(/token=([\w-]+)/)[1];
  assert.equal((await call("GET", `/auth/v1/confirm?token=${token}`)).status, 200);
  await call("POST", `/auth/v1/confirm?token=${token}`);
  r = await call("POST", "/v1/auth/password", { email: "a@b.com", password: "secret123" });
  assert.equal(r.status, 200, r.text);
  const { access_token, refresh_token } = r.j.session;
  assert.equal((await call("POST", "/v1/auth/password", { email: "a@b.com", password: "wrong-pass" })).j.error.code, "invalid_credentials");
  assert.equal((await call("GET", "/v1/auth/user", null, access_token)).j.user.email, "a@b.com");

  // تمدید، تکرارِ درخواست، و توکنِ دزدیده‌شده
  const second = (await call("POST", "/v1/auth/refresh", { refresh_token })).j.session;
  assert.ok(second.refresh_token);
  assert.equal((await call("POST", "/v1/auth/refresh", { refresh_token })).status, 200);

  // همگام‌سازی
  const value = { big: "x".repeat(600), n: 1 };
  r = await call("POST", "/v1/sync/data?device_id=d1&updated_at=2026-12-25T08:00:00.000Z", value, access_token);
  assert.equal(r.status, 200, r.text);
  r = await call("GET", "/v1/sync/data", null, access_token);
  assert.deepEqual(r.j[0].value, value);
  assert.equal((await call("GET", "/v1/sync", null, access_token)).j[0].key, "data");
  assert.equal((await call("GET", "/v1/sync", null, "a.b.c")).status, 401);

  // نشستِ اپ و مسیرهای Worker
  r = await call("POST", "/api/session", {}, access_token, { "X-Device-Id": "dev-12345678", "X-Device-Type": "phone" });
  assert.equal(r.status, 200, r.text);

  // کدِ ایمیل
  await call("POST", "/v1/auth/otp", { email: "a@b.com" });
  const code = mails.at(-1).html.match(/>\s*(\d{6})\s*</)[1];
  const key = env.SUPABASE_ANON_KEY;
  assert.equal((await call("POST", "/auth/v1/verify", { type: "email", email: "a@b.com", token: code }, null, { apikey: key })).status, 404);
  r = await call("POST", "/v1/auth/otp/verify", { email: "a@b.com", code });
  assert.equal(r.status, 200, r.text);
  assert.equal((await call("POST", "/v1/auth/otp/verify", { email: "a@b.com", code })).j.error.code, "otp_expired");

  // بازیابیِ رمز، همان مسیری که صفحه‌ی /reset-password می‌رود
  assert.equal((await call("GET", "/reset-password")).status, 200);
  await call("POST", "/v1/auth/recover", { email: "a@b.com" });
  const hash = mails.at(-1).html.match(/token_hash=([\w-]+)/)[1];
  assert.ok(mails.at(-1).html.includes("https://api.test/reset-password"));
  r = await call("POST", "/auth/v1/verify", { type: "recovery", token_hash: hash }, null, { apikey: key });
  assert.equal(r.status, 200, r.text);
  assert.equal((await call("PUT", "/auth/v1/user", { password: "newsecret1" }, r.j.access_token, { apikey: key })).status, 200);
  assert.equal((await call("POST", "/v1/auth/password", { email: "a@b.com", password: "newsecret1" })).status, 200);
  assert.equal((await call("GET", "/v1/auth/user", null, access_token)).status, 401); // نشستِ قبلی باطل شد
  assert.equal((await call("GET", "/auth/v1/admin/users", null, null, { apikey: key })).status, 404);

  // پنلِ مدیر
  r = await call("POST", "/admin/api/login", { email: "a@b.com", password: "newsecret1" }, null, { "X-Admin-Req": "1" });
  assert.equal(r.status, 200, r.text);
  const cookie = r.headers.getSetCookie()[0].split(";")[0];
  r = await call("GET", "/admin/api/users", null, null, { Cookie: cookie, "X-Admin-Req": "1" });
  assert.ok(r.text.includes("a@b.com"), r.text);

  // خروجی برای D1: داده‌ی بزرگ، Trigger و ایندکس
  await env.TR_DB.exec("CREATE TABLE big (id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT); CREATE TABLE audit (n INTEGER); CREATE TRIGGER t AFTER INSERT ON big BEGIN INSERT INTO audit VALUES (1); END;");
  const big = "پ'🙂".repeat(30000);
  await env.TR_DB.prepare("INSERT INTO big (data) VALUES (?1)").bind(big).run();
  exportD1(file, `${file}.sql`);
  const sql = readFileSync(`${file}.sql`, "utf8");
  assert.ok(sql.split(";\n").every((s) => Buffer.byteLength(s) < 100000));
  const copy = new DatabaseSync(":memory:");
  copy.exec(sql);
  assert.equal(copy.prepare("SELECT data FROM big").get().data, big);
  assert.equal(copy.prepare("SELECT COUNT(*) AS n FROM audit").get().n, 1);
  console.log("postgres (simulated) OK");
} finally {
  await app.close();
  for (const s of ["", "-wal", "-shm", ".sql"]) rmSync(file + s, { force: true });
}
