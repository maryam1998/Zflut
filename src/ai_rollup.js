// 📦 جمع‌بندیِ روزانه‌ی آمار AI (daily_stats) + پاک‌سازیِ لاگِ ریز (ai_request_log). هیچ متن/محتوایی ذخیره نمی‌شود.
//  • daily_stats برای همیشه می‌ماند؛ هر درخواست = یک UPSERT (metrics.js).
//  • ai_request_log فقط ناموفق‌ها را دارد (۷ روز، حداکثر ۲۰۰).
//  • user_totals (همیشگی) و user_daily (۳۰ روز) برای «پرمصرف‌ها».
//  • ai_rollup قدیمی فقط یک‌بار به daily_stats منتقل می‌شود؛ Triggerهایش حذف می‌شوند.
const HOUR_MS = 3600000;
const FAIL_HOURS = 7 * 24;
const KEEP_LAST = 200; // حداکثر ردیفِ لاگِ ناموفق
const DAILY_DAYS = 30; // عمرِ user_daily (user_totals همیشگی است)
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

/** جدول‌های «پرمصرف‌ها» + انتقالِ یک‌باره از daily_stats. */
export async function setupUserStats(env) {
  await setupDailyStats(env);
  const db = env.TR_DB, q = (s) => db.prepare(s);
  if (await q("SELECT v FROM ai_stats_meta WHERE k='users_v1'").first()) return;
  await db.batch([
    q("CREATE TABLE IF NOT EXISTS user_totals (user_id TEXT PRIMARY KEY, total_requests INTEGER, total_cost_usd REAL, first_request_at INTEGER, last_request_at INTEGER)"),
    q("CREATE TABLE IF NOT EXISTS user_daily (user_id TEXT, date TEXT, requests INTEGER, cost_usd REAL, PRIMARY KEY (user_id, date))"),
    q("CREATE INDEX IF NOT EXISTS idx_user_totals_cost ON user_totals (total_cost_usd DESC)"),
    q("CREATE INDEX IF NOT EXISTS idx_user_daily_date_cost ON user_daily (date, cost_usd DESC)"),
    q("CREATE INDEX IF NOT EXISTS idx_user_daily_user_date ON user_daily (user_id, date)"),
    q("INSERT INTO user_totals (user_id,total_requests,total_cost_usd,first_request_at,last_request_at) SELECT user_id,SUM(request_count-cached_count),SUM(total_cost_usd),CAST(strftime('%s',MIN(date)) AS INTEGER)*1000,CAST(strftime('%s',MAX(date)) AS INTEGER)*1000 FROM daily_stats WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='users_v1') GROUP BY user_id HAVING SUM(request_count-cached_count)>0 ON CONFLICT(user_id) DO NOTHING"),
    q("INSERT INTO user_daily (user_id,date,requests,cost_usd) SELECT user_id,date,SUM(request_count-cached_count),SUM(total_cost_usd) FROM daily_stats WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='users_v1') AND date >= date('now','-29 days') GROUP BY user_id,date HAVING SUM(request_count-cached_count)>0 ON CONFLICT(user_id,date) DO NOTHING"),
    q("INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('users_v1','1')"),
  ]);
}

/** اجرای ساعتی: فقط ناموفق‌ها، حداکثر ۷ روز و ۲۰۰ ردیف (موفق‌های قبلی هم حذف می‌شوند). */
export async function purgeAiLogs(env, now = Date.now()) {
  await setupUserStats(env);
  const r = await env.TR_DB.prepare(
    "DELETE FROM ai_request_log WHERE id IN (SELECT id FROM ai_request_log WHERE ok = 1 OR ts < ?1 OR " +
      `id NOT IN (SELECT id FROM ai_request_log WHERE ok = 0 ORDER BY ts DESC LIMIT ${KEEP_LAST}) LIMIT ?2)`
  ).bind(now - FAIL_HOURS * HOUR_MS, PURGE_LIMIT).run();
  return { deleted: r.meta.changes };
}

/** اجرای روزانه: ردیف‌های قدیمی‌تر از ۳۰ روزِ user_daily. */
export async function purgeUserDaily(env, now = Date.now()) {
  await setupUserStats(env);
  const cutDay = new Date(now - (DAILY_DAYS - 1) * 24 * HOUR_MS).toISOString().slice(0, 10);
  const r = await env.TR_DB.prepare(
    "DELETE FROM user_daily WHERE rowid IN (SELECT rowid FROM user_daily WHERE date < ?1 LIMIT 5000)"
  ).bind(cutDay).run();
  return { deleted: r.meta.changes };
}
