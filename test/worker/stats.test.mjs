// اجرا از ریشه‌ی مخزن (Node 22+):  node --test test/worker/stats.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath, pathToFileURL } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stats-"));
fs.cpSync(path.join(ROOT, "src"), dir + "/src", { recursive: true });
fs.cpSync(path.join(ROOT, "assets/data"), dir + "/assets/data", { recursive: true });
fs.writeFileSync(dir + "/package.json", '{"type":"module"}');
// فقط احراز هویت جایگزین می‌شود؛ هیچ کلیدی لازم نیست
fs.writeFileSync(dir + "/src/auth.js", "export const verifySessionToken=async(e,t)=>t?{sub:t,em:t+'@x'}:null;");
fs.writeFileSync(dir + "/src/admin_auth.js", "export const requireAdmin=async()=>({email:'a'});export const handleLogin=()=>{};export const handleLogout=()=>{};export const audit=async()=>{};");
for (const f of ["admin_content.js", "admin_free_words.js"]) {
  const p = `${dir}/src/${f}`;
  fs.writeFileSync(p, fs.readFileSync(p, "utf8").replace(/(\.json["']);/g, '$1 with { type: "json" };'));
}
const mod = (f) => import(pathToFileURL(`${dir}/src/${f}`).href);
const api = await mod("admin_api.js"), events = await mod("events.js"), metrics = await mod("metrics.js");

const db = new DatabaseSync(":memory:");
let failWrites = false;
const stmt = (sql, a = []) => ({
  bind: (...x) => stmt(sql, x),
  all: async () => ({ results: db.prepare(sql).all(...a) }),
  first: async () => db.prepare(sql).get(...a) ?? null,
  run: async () => {
    if (failWrites && sql.includes("conv_")) throw new Error("boom");
    return { meta: { changes: db.prepare(sql).run(...a).changes } };
  },
});
const env = { TR_DB: { prepare: (s) => stmt(s), batch: async (l) => { const r = []; for (const s of l) r.push(await s.run()); return r; } } };

const post = async (list, user = "u1") => {
  const r = await events.handleEvents(new Request("https://x/api/events", { method: "POST", headers: { "X-App-Token": user }, body: JSON.stringify({ events: list }) }), env, {});
  return { status: r.status, ...(await r.json()) };
};
const get = async (p) => {
  const url = new URL("https://x/admin/api/" + p);
  const r = await api.handleAdminApi(new Request(url, { headers: { "X-Admin-Req": "1" } }), env, url);
  assert.equal(r.status, 200);
  return r.json();
};
const today = new Date().toISOString().slice(0, 10);
const Q = `from=${today}&to=${today}`;
const report = async () => (await get("conversations?" + Q)).ai_sessions;
let k = 0;
const ev = (s, u, mode = "chat", n = 1, id = "reply-" + String(++k).padStart(6, "0")) =>
  ({ id, f: mode, op: "conv", s, u, n, t: Date.now() });
const ai = (kind, feature = "chat", ok = true, user = "u1") =>
  metrics.recordUsage(env, new Request("https://x/api/generate", { headers: { "X-App-Token": user, "X-Feature": feature, ...(kind ? { "X-Ai-Kind": kind } : {}) } }),
    { provider: "groq", prompt: "hello there", text: "hi", ok });

test("خالی: صفر، بدون داده‌ی ساختگی", async () => {
  await get("overview?" + Q);
  const s = await report();
  assert.equal(s.available, true);
  assert.equal(s.since, null);
  assert.deepEqual([s.total.sessions, s.total.turns, s.total.replies], [0, 0, 0]);
});

test("چت و ویدیوکال؛ ارسال تکراریِ صف دوبار شمرده نمی‌شود", async () => {
  const batch = [ev("s1", "t1"), ev("s1", "t2", "videocall"), ev("s2", "t3", "videocall")];
  await post(batch); await post(batch);
  const s = await report();
  assert.deepEqual([s.total.sessions, s.total.turns, s.total.replies, s.total.users], [2, 3, 3, 1]);
  assert.deepEqual(s.features.map((f) => [f.feature, f.sessions, f.turns]), [["videocall", 2, 2], ["chat", 1, 1]]);
});

test("پاسخ دوباره و ویرایش: پاسخ بله، نوبت نه؛ turnId تکراری با n=1 هم", async () => {
  await post([ev("s1", "t1", "chat", 0), ev("s1", "t1", "chat", 0), ev("s1", "t1", "chat", 1)]);
  const s = await report();
  assert.deepEqual([s.total.turns, s.total.replies], [3, 6]);
});

test("کاربر دیگر با همان شناسه جلسه‌ی جداست", async () => {
  await post([ev("s1", "t1")], "u2");
  const s = await report();
  assert.deepEqual([s.total.sessions, s.total.users, s.total.turns], [3, 2, 4]);
});

test("رویداد نامعتبر نادیده؛ رویداد مکالمه وارد محبوبیت نمی‌شود", async () => {
  await post([{ ...ev("s1", "t9"), f: "translate" }, { ...ev("s1", "t9"), s: "" }]);
  assert.equal((await report()).total.turns, 4);
  assert.equal((await get("popularity?" + Q)).total_uses, 0);
});

test("خطای D1: وضعیت ۵۰۳ (در صف می‌ماند) و تلاش بعدی یک‌بار ثبت می‌کند", async () => {
  const batch = [ev("s3", "t10")];
  failWrites = true;
  assert.equal((await post(batch)).status, 503);
  failWrites = false;
  assert.equal((await post(batch)).status, 200);
  assert.equal((await report()).total.turns, 5);
});

test("برچسب‌ها جدا ثبت می‌شوند، نوبت نمی‌سازند و گزارش مصرف کامل می‌ماند", async () => {
  const before = await report();
  for (const kind of ["hint", "translate", "opener", "regen", "fix"]) await ai(kind);
  await ai("reply", "videocall", false); // خطای AI
  await ai(null); await ai("bogus"); // اپ قدیمی / برچسب ناشناخته
  const s = await report(), usage = await get("ai?" + Q);
  assert.equal(s.total.turns, before.total.turns);
  assert.equal(usage.totals.requests, 8);
  assert.equal(usage.totals.failed, 1);
  assert.ok(usage.totals.in_tok > 0);
  assert.equal(s.kinds.length, 6);
  assert.deepEqual(s.kinds.filter((x) => x.mode === "videocall").map((x) => [x.kind, x.n, x.ok_n]), [["reply", 1, 0]]);
  const sum = async () => JSON.stringify((await get("ai?" + Q)).totals);
  const a = await sum(); await post([ev("s4", "t11")]);
  assert.equal(await sum(), a); // رویداد نوبت گزارش مصرف را عوض نمی‌کند
});

test("CORS هدر جدید را اجازه می‌دهد", () => {
  assert.match(fs.readFileSync(ROOT + "/src/index.js", "utf8"), /Allow-Headers.*X-Ai-Kind/);
});

test("رندر صفحه‌ی پنل", async () => {
  const d = await get("conversations?" + Q);
  const js = fs.readFileSync(ROOT + "/admin-panel/panel.html", "utf8").match(/<script[^>]*>([\s\S]*)<\/script>/)[1];
  const el = new Proxy(function () {}, { get: (_, p) => (p === Symbol.toPrimitive ? () => "" : el), apply: () => el, set: () => true });
  const ctx = vm.createContext({ document: el, location: { hash: "" }, window: el, Intl, fetch: () => new Promise(() => {}) });
  vm.runInContext(js.replace(/\}\)\(\);\s*$/, "globalThis.render=function(d){cur='convs';return view3(d)};})();"), ctx);
  const h = ctx.render(d);
  assert.ok(h.includes("نوبت رفت‌وبرگشت") && h.includes("راهنمای مکالمه") && !/undefined|NaN/.test(h));
  assert.ok(ctx.render({ ...d, ai_sessions: { available: false } }).includes("در دسترس نیست"));
});

test("ترجمه‌ی AI برچسب می‌خورد ولی نوبت نمی‌سازد؛ پاسخ کش برچسب AI نیست", async () => {
  const count = async () => (await report()).kinds.filter((x) => x.mode === "translate").reduce((s, x) => s + x.n, 0);
  const turns = (await report()).total.turns, req = (await get("ai?" + Q)).totals.requests;
  const tr = (cached) => metrics.recordUsage(env,
    new Request("https://x/api/translate-text", { headers: { "X-App-Token": "u1", "X-Ai-Kind": "translate" } }),
    { feature: "translate", provider: cached ? "cache" : "groq", cached, prompt: "salam", text: "hi" });
  await tr(false); await tr(true);
  assert.equal(await count(), 1);
  assert.equal((await report()).total.turns, turns);
  assert.equal((await get("ai?" + Q)).totals.requests, req + 2); // گزارش مصرف هر دو را مثل قبل دارد
});

test("ویدیوکال: تلاش دوباره، پاسخ دوباره و ارسال دوباره‌ی صف فقط یک نوبت", async () => {
  const base = (await report()).features.find((f) => f.feature === "videocall");
  const first = ev("call-9", "turn-9", "videocall"), regen = ev("call-9", "turn-9", "videocall", 0);
  await post([first]); await post([first, regen]); await post([regen]);
  const now = (await report()).features.find((f) => f.feature === "videocall");
  assert.deepEqual([now.turns - base.turns, now.replies - base.replies, now.sessions - base.sessions], [1, 2, 1]);
});
