-- مایگریشنِ daily_stats و ایندکس‌ها (اجرای دوباره بی‌خطر است). درخواست‌های اخیر = ai_request_log
--   npx wrangler d1 execute phrasebook-tr-cache --remote --file=d1/daily_stats.sql
CREATE TABLE IF NOT EXISTS ai_stats_meta (k TEXT PRIMARY KEY, v TEXT NOT NULL);

CREATE TABLE IF NOT EXISTS daily_stats (
  user_id TEXT NOT NULL,
  date TEXT NOT NULL,
  service TEXT NOT NULL,
  feature TEXT NOT NULL,
  request_count INTEGER DEFAULT 0,
  success_count INTEGER DEFAULT 0,
  fail_count INTEGER DEFAULT 0,
  total_cost_usd REAL DEFAULT 0,
  cached_count INTEGER NOT NULL DEFAULT 0,
  in_tok INTEGER NOT NULL DEFAULT 0,
  out_tok INTEGER NOT NULL DEFAULT 0,
  ms_sum INTEGER NOT NULL DEFAULT 0,
  ms_n INTEGER NOT NULL DEFAULT 0,
  email TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (user_id, date, service, feature)
);

CREATE INDEX IF NOT EXISTS idx_daily_stats_date_user ON daily_stats (date, user_id);
CREATE INDEX IF NOT EXISTS idx_airl_ts ON ai_request_log (ts);
CREATE INDEX IF NOT EXISTS idx_airl_user_ts ON ai_request_log (user_id, ts);
CREATE INDEX IF NOT EXISTS idx_airl_ok_ts ON ai_request_log (ok, ts);

DROP TRIGGER IF EXISTS trg_airl_add;
DROP TRIGGER IF EXISTS trg_airl_del;

INSERT INTO daily_stats (user_id,date,service,feature,request_count,success_count,fail_count,total_cost_usd,cached_count,in_tok,out_tok,ms_sum,ms_n,email)
SELECT user_id,day,provider,feature,SUM(n),SUM(ok*n),SUM((1-ok)*n),SUM(cost_micro)/1000000.0,SUM(cached*n),SUM(in_tok),SUM(out_tok),SUM(ms_sum),SUM(ms_n),MAX(email)
FROM ai_rollup WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='daily_v1')
GROUP BY user_id,day,provider,feature
ON CONFLICT(user_id,date,service,feature) DO NOTHING;

INSERT INTO daily_stats (user_id,date,service,feature,request_count,success_count,fail_count,total_cost_usd,cached_count,in_tok,out_tok,ms_sum,ms_n,email)
SELECT user_id,day,provider,feature,SUM(calls),SUM(calls),0,SUM(cost_micro)/1000000.0,SUM(cached*calls),SUM(in_tok),SUM(out_tok),0,0,MAX(email)
FROM ai_usage_daily WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='daily_v1')
  AND day < COALESCE((SELECT MIN(day) FROM ai_rollup),'9999')
GROUP BY user_id,day,provider,feature
ON CONFLICT(user_id,date,service,feature) DO NOTHING;

INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('daily_v1','1');
