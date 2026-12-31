-- اول d1/daily_stats.sql را اجرا کن، بعد این را (اجرای دوباره بی‌خطر است):
--   npx wrangler d1 execute phrasebook-tr-cache --remote --file=d1/user_stats.sql
CREATE TABLE IF NOT EXISTS user_totals (user_id TEXT PRIMARY KEY, total_requests INTEGER, total_cost_usd REAL, first_request_at INTEGER, last_request_at INTEGER);
CREATE TABLE IF NOT EXISTS user_daily (user_id TEXT, date TEXT, requests INTEGER, cost_usd REAL, PRIMARY KEY (user_id, date));
CREATE INDEX IF NOT EXISTS idx_user_totals_cost ON user_totals (total_cost_usd DESC);
CREATE INDEX IF NOT EXISTS idx_user_daily_date_cost ON user_daily (date, cost_usd DESC);
CREATE INDEX IF NOT EXISTS idx_user_daily_user_date ON user_daily (user_id, date);
INSERT INTO user_totals (user_id,total_requests,total_cost_usd,first_request_at,last_request_at) SELECT user_id,SUM(request_count-cached_count),SUM(total_cost_usd),CAST(strftime('%s',MIN(date)) AS INTEGER)*1000,CAST(strftime('%s',MAX(date)) AS INTEGER)*1000 FROM daily_stats WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='users_v1') GROUP BY user_id HAVING SUM(request_count-cached_count)>0 ON CONFLICT(user_id) DO NOTHING;
INSERT INTO user_daily (user_id,date,requests,cost_usd) SELECT user_id,date,SUM(request_count-cached_count),SUM(total_cost_usd) FROM daily_stats WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='users_v1') AND date >= date('now','-29 days') GROUP BY user_id,date HAVING SUM(request_count-cached_count)>0 ON CONFLICT(user_id,date) DO NOTHING;
INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('users_v1','1');
