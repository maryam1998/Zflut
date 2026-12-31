// 📦 جمع‌بندیِ روزانه‌ی آمار AI (daily_stats) + پاک‌سازیِ لاگِ ریز (ai_request_log). هیچ متن/محتوایی ذخیره نمی‌شود.
//  • daily_stats برای همیشه می‌ماند؛ هر درخواست = یک UPSERT (metrics.js).
//  • ai_request_log فقط ناموفق‌ها + نمونه‌ای از موفق‌ها را دارد و کوتاه‌مدت است.
//  • ai_rollup قدیمی فقط یک‌بار به daily_stats منتقل می‌شود؛ Triggerهایش حذف می‌شوند.
const HOUR_MS = 3600000;
const OK_HOURS = 24, FAIL_HOURS = 48;
const KEEP_LAST = 200; // از موفق‌ها فقط آن‌هایی که جزوِ آخرین ۲۰۰ درخواست‌اند
const PURGE_LIMIT = 300; // سقفِ حذف در هر اجرا (حذف هم «ردیفِ نوشتن» حساب می‌شود)

const COLS = "user_id,date,service,feature,request_count,success_count,fail_count,total_cost_usd,cached_count,in_tok,out_tok,ms_sum,ms_n,email";
const NOT_DONE = "NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='daily_v1')";

export async function setupDailyStats(env) {
  const db = env.TR_DB, q = (s) => db.prepare(s);
  await q("CREATE TABLE IF NOT EXISTS ai_stats_meta (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();
  if (await q("SELECT v FROM ai_stats_meta WHERE k='daily_v1'").first()) return;
  const has = async (t) => !!(await q(`SELECT name FROM sqlite_master WHERE type='table' AND name='${t}'`).first());
  const rollup = await has("ai_rollup");
  const usage = await has("ai_usage_daily");
  const num = "INTEGER NOT NULL DEFAULT 0";
  const stmts = [
    q("CREATE TABLE IF NOT EXISTS daily_stats (user_id TEXT NOT NULL, date TEXT NOT NULL, service TEXT NOT NULL, feature TEXT NOT NULL, " +
      "request_count INTEGER DEFAULT 0, success_count INTEGER DEFAULT 0, fail_count INTEGER DEFAULT 0, total_cost_usd REAL DEFAULT 0, " +
      `cached_count ${num}, in_tok ${num}, out_tok ${num}, ms_sum ${num}, ms_n ${num}, email TEXT NOT NULL DEFAULT '', ` +
      "PRIMARY KEY (user_id, date, service, feature))"),
    q("CREATE INDEX IF NOT EXISTS idx_daily_stats_date_user ON daily_stats (date, user_id)"),
    q("CREATE INDEX IF NOT EXISTS idx_airl_ts ON ai_request_log (ts)"),
    q("CREATE INDEX IF NOT EXISTS idx_airl_ok_ts ON ai_request_log (ok, ts)"),
    q("DROP TRIGGER IF EXISTS trg_airl_add"),
    q("DROP TRIGGER IF EXISTS trg_airl_del"),
  ];
  if (rollup) {
    stmts.push(q(`INSERT INTO daily_stats (${COLS}) SELECT user_id,day,provider,feature,SUM(n),SUM(ok*n),SUM((1-ok)*n),` +
      "SUM(cost_micro)/1000000.0,SUM(cached*n),SUM(in_tok),SUM(out_tok),SUM(ms_sum),SUM(ms_n),MAX(email) " +
      `FROM ai_rollup WHERE ${NOT_DONE} GROUP BY user_id,day,provider,feature ON CONFLICT(user_id,date,service,feature) DO NOTHING`));
  }
  if (usage) {
    // روزهای قدیمی‌تر از شروعِ ai_rollup (فقط در ai_usage_daily هستند)
    const before = rollup ? "AND day < COALESCE((SELECT MIN(day) FROM ai_rollup),'9999') " : "";
    stmts.push(q(`INSERT INTO daily_stats (${COLS}) SELECT user_id,day,provider,feature,SUM(calls),SUM(calls),0,` +
      "SUM(cost_micro)/1000000.0,SUM(cached*calls),SUM(in_tok),SUM(out_tok),0,0,MAX(email) " +
      `FROM ai_usage_daily WHERE ${NOT_DONE} ${before}GROUP BY user_id,day,provider,feature ON CONFLICT(user_id,date,service,feature) DO NOTHING`));
  }
  stmts.push(q("INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('daily_v1','1')"));
  await db.batch(stmts); // یک تراکنش
}

/** اجرای ساعتی: موفق‌ها ۲۴ ساعت (و فقط تا آخرین ۲۰۰)، ناموفق‌ها ۲ روز. */
export async function purgeAiLogs(env, now = Date.now()) {
  await setupDailyStats(env);
  const r = await env.TR_DB.prepare(
    "DELETE FROM ai_request_log WHERE id IN (SELECT id FROM ai_request_log WHERE " +
      "(ok = 1 AND ts < ?1) OR (ok = 0 AND ts < ?2) OR " +
      `(ok = 1 AND id NOT IN (SELECT id FROM ai_request_log ORDER BY ts DESC LIMIT ${KEEP_LAST})) LIMIT ?3)`
  ).bind(now - OK_HOURS * HOUR_MS, now - FAIL_HOURS * HOUR_MS, PURGE_LIMIT).run();
  return { deleted: r.meta.changes };
}
