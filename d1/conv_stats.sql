-- جدول‌های آمار مکالمه‌ی AI. Worker خودش می‌سازد؛ این فایل فقط برای ساخت دستی است:
--   npx wrangler d1 execute phrasebook-tr-cache --remote --file=d1/conv_stats.sql
CREATE TABLE IF NOT EXISTS conv_turns (user_id TEXT NOT NULL, turn_id TEXT NOT NULL, session_id TEXT NOT NULL, mode TEXT NOT NULL, ts INTEGER NOT NULL, day TEXT NOT NULL, PRIMARY KEY (user_id, turn_id));
CREATE INDEX IF NOT EXISTS idx_conv_turns_ts ON conv_turns (ts);
CREATE TABLE IF NOT EXISTS conv_replies (user_id TEXT NOT NULL, reply_id TEXT NOT NULL, session_id TEXT NOT NULL, turn_id TEXT NOT NULL, mode TEXT NOT NULL, ts INTEGER NOT NULL, day TEXT NOT NULL, PRIMARY KEY (user_id, reply_id));
CREATE INDEX IF NOT EXISTS idx_conv_replies_ts ON conv_replies (ts);
CREATE TABLE IF NOT EXISTS ai_call_kinds (id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER NOT NULL, user_id TEXT NOT NULL, mode TEXT NOT NULL, kind TEXT NOT NULL, ok INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS idx_ai_call_kinds_ts ON ai_call_kinds (ts);
