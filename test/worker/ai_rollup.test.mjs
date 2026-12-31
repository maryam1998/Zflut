import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { setupDailyStats, purgeAiLogs, purgeUserDaily } from "../../src/ai_rollup.js";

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
db.exec("CREATE TABLE ai_request_log (id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER, day TEXT, user_id TEXT, ok INTEGER)");
db.exec("CREATE TABLE ai_rollup (day TEXT, user_id TEXT, email TEXT, feature TEXT, provider TEXT, model TEXT, cached INTEGER, ok INTEGER, " +
  "n INTEGER, in_tok INTEGER, out_tok INTEGER, cost_micro INTEGER, ms_sum INTEGER, ms_n INTEGER)");
const roll = db.prepare("INSERT INTO ai_rollup VALUES ('2026-12-01','u1','a@x.io','chat','deepseek',?,0,?,?,10,20,?,5,1)");
roll.run("m1", 1, 3, 1500000);
roll.run("m2", 0, 2, 0);
const NOW = Date.parse("2026-12-31T12:00:00Z");
const add = (hours, ok) => db.prepare("INSERT INTO ai_request_log (ts,day,user_id,ok) VALUES (?,'d','u1',?)").run(NOW - hours * 3600000, ok);
const count = (w = "1") => db.prepare(`SELECT COUNT(*) n FROM ai_request_log WHERE ${w}`).get().n;

test("انتقالِ ai_rollup به daily_stats، بدونِ دوشماری", async () => {
  await setupDailyStats(env);
  await setupDailyStats(env);
  const r = db.prepare("SELECT request_count, success_count, fail_count, total_cost_usd FROM daily_stats").all();
  assert.deepEqual(r.map((x) => ({ ...x })), [{ request_count: 5, success_count: 3, fail_count: 2, total_cost_usd: 1.5 }]);
});

test("پاک‌سازی: فقط ناموفق‌ها، ۷ روز و ۲۰۰ ردیف", async () => {
  for (let i = 0; i < 20; i++) add(1, 1);
  for (let i = 0; i < 210; i++) add(2, 0);
  add(8 * 24, 0);
  await purgeAiLogs(env, NOW);
  assert.equal(count("ok=1"), 0);
  assert.equal(count("ok=0"), 200);
});

test("user_daily فقط ۳۰ روز؛ user_totals می‌ماند", async () => {
  db.exec("INSERT INTO user_daily VALUES ('u9','2026-11-01',1,0), ('u9','2026-12-31',1,0)");
  const totals = () => db.prepare("SELECT COUNT(*) n FROM user_totals").get().n;
  const before = totals();
  await purgeUserDaily(env, NOW);
  assert.equal(db.prepare("SELECT COUNT(*) n FROM user_daily WHERE date < '2026-12-02'").get().n, 0);
  assert.ok(db.prepare("SELECT COUNT(*) n FROM user_daily").get().n >= 1);
  assert.equal(totals(), before);
});
