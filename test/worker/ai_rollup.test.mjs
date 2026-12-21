import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { setupRollup, checkHealth, purgeAiLogs } from "../../src/ai_rollup.js";

const db = new DatabaseSync(":memory:");
const stmt = (sql, a = []) => ({
  bind: (...x) => stmt(sql, x),
  first: async () => db.prepare(sql).get(...a) ?? null,
  run: async () => ({ meta: { changes: Number(db.prepare(sql).run(...a).changes) } }),
});
const env = { TR_DB: { prepare: (s) => stmt(s), batch: async (l) => {
  db.exec("BEGIN");
  try { for (const s of l) await s.run(); db.exec("COMMIT"); } catch (e) { db.exec("ROLLBACK"); throw e; }
} } };
db.exec("CREATE TABLE ai_request_log (id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER, day TEXT, user_id TEXT, email TEXT, " +
  "feature TEXT, provider TEXT, model TEXT, cached INTEGER, ok INTEGER, in_tok INTEGER, out_tok INTEGER, cost_micro INTEGER, ms INTEGER)");
const NOW = Date.parse("2026-12-21T12:00:00Z");
const add = (age, i, ok = i % 5 ? 1 : 0) => {
  const ts = NOW - age * 86400000;
  db.prepare("INSERT INTO ai_request_log (ts,day,user_id,email,feature,provider,model,cached,ok,in_tok,out_tok,cost_micro,ms) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)")
    .run(ts, new Date(ts).toISOString().slice(0, 10), "u" + (i % 3), "u" + (i % 3) + "@x.io", ["chat", "story"][i % 2],
      ["groq", "deepseek"][i % 2], "m" + (i % 4), i % 7 ? 0 : 1, ok, i, i * 2, i * 3, i % 4 ? 100 + i : 0);
};
const DIMS = ["day", "user_id", "email", "feature", "provider", "model", "cached", "ok"];
// همان آمار به تفکیکِ هر بُعد، از لاگ و از تجمیعی
const stats = (table) => {
  const n = table === "ai_rollup" ? "SUM(n)" : "COUNT(*)";
  const ms = table === "ai_rollup" ? "SUM(ms_sum), SUM(ms_n)" : "SUM(MAX(ms,0)), SUM(ms>0)";
  return DIMS.map((d) => db.prepare(`SELECT ${d} k, ${n} c, SUM(in_tok) i, SUM(out_tok) o, SUM(cost_micro) m, ${ms} FROM ${table} GROUP BY ${d} ORDER BY ${d}`).all().map((r) => Object.values(r)));
};
let before;
const count = () => db.prepare("SELECT COUNT(*) n FROM ai_request_log").get().n;

test("انتقال: آمارِ قبل و بعد یکسان؛ اجرای دوباره دوشماری ندارد", async () => {
  for (let i = 0; i < 3000; i++) add(i % 45, i);
  before = stats("ai_request_log");
  await setupRollup(env); await setupRollup(env);
  assert.deepEqual(stats("ai_rollup"), before);
  assert.equal(count(), 3000);
});
test("ردیفِ جدید خودکار جمع می‌شود؛ خطای تجمیع = ثبتِ لاگ هم برمی‌گردد", async () => {
  add(0, 11);
  before = stats("ai_request_log");
  assert.deepEqual(stats("ai_rollup"), before);
  db.exec("CREATE TRIGGER boom BEFORE INSERT ON ai_rollup BEGIN SELECT RAISE(ABORT,'boom'); END");
  assert.throws(() => add(0, 12));
  db.exec("DROP TRIGGER boom");
  assert.deepEqual(stats("ai_request_log"), before);
});
test("ناسازگاری → هیچ حذفی", async () => {
  db.exec("UPDATE ai_rollup SET in_tok=in_tok+1 WHERE rowid=1");
  for (let k = 0; k < 2; k++) assert.equal((await purgeAiLogs(env, NOW)).deleted, 0);
  assert.equal(count(), 3001);
  db.exec("UPDATE ai_rollup SET in_tok=in_tok-1 WHERE rowid=1");
});
test("اجرای اول فقط تأیید؛ بعد ۷/۳۰ روز؛ آمار دست‌نخورده", async () => {
  assert.equal((await purgeAiLogs(env, NOW)).deleted, 0);
  await purgeAiLogs(env, NOW);
  const old = db.prepare("SELECT COUNT(*) n FROM ai_request_log WHERE (ok=1 AND day<'2026-12-14') OR day<'2026-11-21'").get().n;
  assert.equal(old, 0);
  assert.ok(db.prepare("SELECT COUNT(*) n FROM ai_request_log WHERE ok=0 AND day<'2026-12-14'").get().n > 0);
  assert.ok(db.prepare("SELECT COUNT(*) n FROM ai_request_log WHERE ok=1 AND day='2026-12-14'").get().n > 0);
  assert.deepEqual(stats("ai_rollup"), before);
  assert.deepEqual(await checkHealth(env), { ok: true });
});
test("نبودِ Trigger → ناسالم", async () => {
  db.exec("DROP TRIGGER trg_airl_add");
  assert.equal((await checkHealth(env)).ok, false);
});
