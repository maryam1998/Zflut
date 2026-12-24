// node --test test/worker/markets.test.mjs  (Node 22.15+؛ SQLite محلی، Supabase ساختگی)
import { test } from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import fs from "node:fs";
import { registerHooks } from "node:module";

// wrangler فایل‌های JSON را بدون import attribute می‌خواند؛ برای Node همان رفتار را می‌سازیم
registerHooks({ load: (url, ctx, next) => url.endsWith(".json")
  ? { format: "module", shortCircuit: true, source: "export default " + fs.readFileSync(new URL(url), "utf8") }
  : next(url, ctx) });
const { handleAdmin } = await import("../../src/admin_api.js");

const db = new DatabaseSync(":memory:");
const stmt = (sql, a = []) => ({ bind: (...x) => stmt(sql, x), first: async () => db.prepare(sql).get(...a) ?? null,
  all: async () => ({ results: db.prepare(sql).all(...a) }), run: async () => db.prepare(sql).run(...a) });
const OWNER = "maryam.s.sharifiyan@gmail.com", OTHER = "other@example.com";
const env = { TR_DB: { prepare: (s) => stmt(s), batch: async (l) => { for (const s of l) await s.run(); } },
  SESSION_SECRET: "test", SUPABASE_URL: "https://supa.test", SUPABASE_ANON_KEY: "anon",
  ADMIN_PANEL_EMAILS: OWNER + "," + OTHER, MYKET_ACCESS_TOKEN: "secret-value" };
const outbound = [];
globalThis.fetch = async (u, o) => { outbound.push(String(u)); return Response.json({ user: { email: JSON.parse(o.body).email } }); };

const call = async (path, { cookie, body, method, csrf = true } = {}) => {
  const url = new URL("https://x" + path);
  const headers = { ...(csrf ? { "X-Admin-Req": "1" } : {}), ...(cookie ? { Cookie: cookie } : {}) };
  const r = await handleAdmin(new Request(url, { method: method || (body ? "POST" : "GET"), headers, body: body && JSON.stringify(body) }), env, url);
  const t = await r.text();
  return { status: r.status, text: t, json: t.startsWith("{") ? JSON.parse(t) : null, headers: r.headers };
};
const login = async (email) => (await call("/admin/api/login", { body: { email, password: "p" } })).headers.get("Set-Cookie").split(";")[0];
const owner = await login(OWNER), other = await login(OTHER);
const post = (body, cookie = owner) => call("/admin/api/markets", { cookie, body });
const get = (m) => call("/admin/api/markets?market=" + m, { cookie: owner });

test("دسترسی: فقط مدیر مشخص‌شده، با نشست و CSRF", async () => {
  assert.equal((await call("/admin/api/markets?market=myket")).status, 401);
  assert.equal((await call("/admin/api/markets?market=myket", { cookie: other })).status, 403);
  assert.equal((await post({ action: "add", name: "a", package: "a.b" }, other)).status, 403);
  assert.equal((await call("/admin/api/markets", { cookie: owner, body: {}, csrf: false })).status, 403);
  assert.equal((await call("/admin/api/markets", { cookie: owner, method: "DELETE" })).status, 405);
  assert.equal((await call("/admin/api/me", { cookie: owner })).json.markets, true);
  assert.equal((await call("/admin/api/me", { cookie: other })).json.markets, false);
});

test("ثبت، نمایش جدا در هر مارکت، ویرایش و حذف", async () => {
  assert.equal((await post({ action: "add", name: "All Ling One", package: "com.linglearn.app" })).status, 200);
  assert.equal((await post({ action: "add", name: "x", package: "com.linglearn.app" })).json.error, "duplicate");
  assert.equal((await post({ action: "add", name: "x", package: "bad" })).json.error, "bad_package");
  const id = (await get("bazaar")).json.apps[0].id;
  assert.equal((await post({ action: "listing", id, market: "bazaar", live_version: "1.0.0", review_version: "1.1.0" })).status, 200);
  assert.equal((await get("bazaar")).json.apps[0].review_version, "1.1.0");
  assert.equal((await get("myket")).json.apps[0].live_version, "");
  assert.equal((await post({ action: "edit", id, name: "New", package: "com.linglearn.app" })).status, 200);
  assert.equal((await get("play")).json.apps[0].name, "New");
  assert.equal((await post({ action: "delete", id })).status, 200);
  assert.equal((await get("bazaar")).json.apps.length, 0);
});

test("لینک نامعتبر رد می‌شود", async () => {
  await post({ action: "add", name: "A", package: "a.b" });
  const id = (await get("myket")).json.apps[0].id;
  for (const panel_url of ["javascript:alert(1)", "http://developer.myket.ir/", "https://evil.com/", "https://myket.ir.evil.com/"])
    assert.equal((await post({ action: "listing", id, market: "myket", panel_url })).json.error, "bad_link", panel_url);
  assert.equal((await post({ action: "listing", id, market: "myket", panel_url: "https://developer.myket.ir/x" })).status, 200);
  assert.equal((await get("nope")).status, 400);
});

test("Secret برنمی‌گردد و درخواستی به مارکت‌ها نمی‌رود", async () => {
  const r = await get("myket");
  assert.equal(r.json.connection.iap_configured, true);
  assert.ok(!r.text.includes("secret-value"));
  assert.ok(outbound.every((u) => u.startsWith("https://supa.test/")));
});

test("اسکریپت پنل نحو درستی دارد", async () => {
  const html = (await call("/admin")).text;
  new Function(html.split(/<script nonce="[0-9a-f]+">/)[1].split("</script>")[0]);
  for (const v of ["mk_bazaar", "mk_myket", "mk_play"]) assert.ok(html.includes(`data-v="${v}"`));
});

test("صفحه فروشگاه و گزارش‌ها", async () => {
  await post({ action: "add", name: "S", package: "s.app" });
  const id = (await get("play")).json.apps.at(-1).id;
  const store = (body) => call("/admin/api/store", { cookie: owner, body: { id, market: "play", ...body } });
  const read = async (view = "") => (await call(`/admin/api/store?market=play&id=${id}&view=${view}`, { cookie: owner })).json;
  assert.equal((await call(`/admin/api/store?market=play&id=${id}`, { cookie: other })).status, 403);
  assert.equal((await store({ action: "page", title: "T", full: "F" })).status, 200);
  assert.equal((await store({ action: "image", slot: "icon", data: "data:image/png;base64,iVBORw0KGgo=" })).status, 200);
  assert.equal((await store({ action: "image", slot: "icon", data: "data:image/svg+xml;base64,AAAA" })).json.error, "bad_image");
  assert.equal((await store({ action: "stats", version: "1.0", installs: "5", rating: "4.5" })).status, 200);
  assert.equal((await store({ action: "stats", version: "1.0", rating: "9" })).json.error, "bad_number");
  assert.equal((await read()).page.title, "T");
  assert.equal((await read()).images.length, 1);
  assert.equal((await read("stats")).stats[0].installs, 5);
  await post({ action: "delete", id });
  assert.equal(db.prepare("SELECT COUNT(*) AS n FROM market_images").get().n, 0);
});
