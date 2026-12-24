// node --test test/worker/topic_images.test.mjs  (Node 22+؛ SQLite محلی، سرویس‌ها ساختگی)
import { test } from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const dir = fs.mkdtempSync(path.join(os.tmpdir(), "art-"));
fs.copyFileSync(root + "/src/topic_images.js", dir + "/t.mjs");
const { handleTopicImage, TOPICS } = await import(pathToFileURL(dir + "/t.mjs").href);

const db = new DatabaseSync(":memory:");
const stmt = (sql, a = []) => ({ bind: (...x) => stmt(sql, x), first: async () => db.prepare(sql).get(...a) ?? null,
  run: async () => ({ meta: { changes: db.prepare(sql).run(...a).changes } }) });
const TR_DB = { prepare: (s) => stmt(s), batch: async (l) => { for (const s of l) await s.run(); } };
const JPG = Buffer.from([0xff, 0xd8, 1, 2, 3]);
let calls = [], cfError = null;
const env = { TR_DB, POLLINATIONS_API_KEY: "test", AI: { run: async () => { calls.push("cf"); if (cfError) throw new Error(cfError); return { image: JPG.toString("base64") }; } } };
let polli = 200;
globalThis.fetch = async (u) => {
  u = String(u);
  if (u.includes("pollinations")) { calls.push("poll"); return new Response(polli === 200 ? JPG : "no", { status: polli }); }
  if (u.endsWith("/async")) { calls.push("horde"); return Response.json({ id: "job1" }, { status: 202 }); }
  if (u.includes("/check/")) return Response.json({ done: true });
  if (u.includes("/status/")) return Response.json({ generations: [{ img: "https://r2.test/a.webp" }] });
  return new Response(Buffer.from("RIFF0000WEBPxx"));
};
const get = async (key) => {
  const jobs = [], url = new URL("https://x/api/topic-image?key=" + encodeURIComponent(key));
  const r = await handleTopicImage(null, env, { waitUntil: (p) => jobs.push(p) }, url, {}, { sub: "u1" });
  await Promise.all(jobs);
  return r;
};

test("اول ۲۰۲، بعد تصویر از کش؛ دوباره ساخته نمی‌شود", async () => {
  calls = [];
  assert.equal((await get("health")).status, 202);
  const r = await get("health");
  assert.deepEqual([r.status, r.headers.get("content-type")], [200, "image/jpeg"]);
  await get("health");
  assert.deepEqual(calls, ["cf"]);
});
test("کلیدِ گرامر جدا از داستان است", async () => {
  calls = [];
  assert.equal((await get("gr:have")).status, 202);
  assert.equal((await get("gr:have")).status, 200);
  assert.equal((await get("have")).status, 404);
  assert.deepEqual(calls, ["cf"]);
});
test("سهمیه‌ی Cloudflare تمام → Pollinations؛ Cloudflare تا فردا امتحان نمی‌شود", async () => {
  calls = []; cfError = "4006: daily free allocation of neurons";
  await get("food"); await get("travel");
  assert.deepEqual(calls, ["cf", "poll", "poll"]);
});
test("Pollinations هم تمام → AI Horde (دو مرحله‌ای، WebP)", async () => {
  calls = []; polli = 402;
  await get("work");
  assert.deepEqual(calls, ["poll", "horde"]);
  db.exec("UPDATE topic_images SET lock_until = 0");
  await get("work");
  assert.equal((await get("work")).headers.get("content-type"), "image/webp");
});
test("موضوعِ کاربر هرگز به سرویسِ بیرونی نمی‌رود؛ کلیدِ نامعتبر ۴۰۴", async () => {
  calls = [];
  assert.equal((await get("c:my secret")).status, 202);
  assert.deepEqual(calls, []); // Cloudflare در استراحت است
  assert.equal((await get("src:pdf")).status, 404);
  assert.equal((await get("toString")).status, 404);
  assert.ok(Object.keys(TOPICS).length >= 20);
});
test("موضوعِ کاربر: اول تحلیل، بعد صحنه + سبک؛ تحلیلِ ناموفق تصویرِ عمومی نمی‌سازد", async () => {
  db.exec("DELETE FROM topic_img_limits");
  const orig = env.AI.run;
  let reply = "a calm person practicing slow breathing.", prompts = [];
  env.AI.run = async (model, input) => {
    if (input.messages) return { response: reply };
    prompts.push(input.prompt);
    return { image: JPG.toString("base64") };
  };
  await get("c:مدیریت استرس");
  assert.equal(prompts.length, 1);
  assert.ok(prompts[0].startsWith("a calm person practicing slow breathing, flat vector illustration"));
  assert.ok(prompts[0].includes("one clear centered scene"));
  reply = "";
  await get("c:music");
  assert.equal(prompts.length, 1);
  env.AI.run = orig;
});
test("تصویرِ گرامر از روی جمله + پرسش، فقط Cloudflare و جدا از کش", async () => {
  db.exec("DELETE FROM topic_img_limits");
  const orig = env.AI.run;
  let input = "";
  env.AI.run = async (model, i) => {
    if (i.messages) { input = i.messages[1].content; assert.match(i.messages[0].content, /language-learning card/); return { response: "a child in a warm coat standing by a snowy door" }; }
    return { image: JPG.toString("base64") };
  };
  calls = [];
  const key = "q:Wear your coat | فرق take your coat و wear your coat چیست";
  assert.equal((await get(key)).status, 202);
  assert.equal((await get(key)).status, 200);
  assert.ok(input.includes("wear your coat |"));
  assert.deepEqual(calls, []);
  assert.equal((await get("q:" + "x".repeat(201))).status, 404);
  env.AI.run = orig;
});
