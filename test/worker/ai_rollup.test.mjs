import test from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { setupDailyStats, purgeAiLogs } from "../../src/ai_rollup.js";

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

test("پاک‌سازی: موفق ۲۴ ساعت و آخرین ۲۰۰، ناموفق ۲ روز", async () => {
  for (let i = 0; i < 250; i++) add(1, 1);
  add(25, 1);
  add(47, 0);
  add(49, 0);
  await purgeAiLogs(env, NOW);
  assert.equal(count("ok=0"), 1);
  assert.equal(count("ok=1"), 200);
});
