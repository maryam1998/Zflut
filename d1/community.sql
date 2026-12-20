-- «محتوای اشتراکیِ کاربران» — جدول‌ها خودکار هم ساخته می‌شوند (src/community.js)؛
-- اگر خواستی دستی بسازی:  npx wrangler d1 execute phrasebook-tr-cache --remote --file=d1/community.sql
CREATE TABLE IF NOT EXISTS community_items (
  id TEXT PRIMARY KEY, owner TEXT NOT NULL, client_id TEXT NOT NULL,
  kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, lang TEXT, level TEXT, category TEXT, author TEXT,
  visibility TEXT NOT NULL DEFAULT 'public', status TEXT NOT NULL DEFAULT 'ok',
  views INTEGER NOT NULL DEFAULT 0, saves INTEGER NOT NULL DEFAULT 0, reports INTEGER NOT NULL DEFAULT 0,
  created INTEGER NOT NULL, updated INTEGER NOT NULL, UNIQUE(owner, client_id)
);
CREATE INDEX IF NOT EXISTS idx_comm_list ON community_items (visibility, status, kind, created);
CREATE INDEX IF NOT EXISTS idx_comm_owner ON community_items (owner, updated);
CREATE TABLE IF NOT EXISTS community_saves (item_id TEXT NOT NULL, user_id TEXT NOT NULL, ts INTEGER NOT NULL, PRIMARY KEY (item_id, user_id));
CREATE TABLE IF NOT EXISTS community_reports (item_id TEXT NOT NULL, user_id TEXT NOT NULL, reason TEXT, note TEXT, ts INTEGER NOT NULL, PRIMARY KEY (item_id, user_id));

-- اگر جدول از قبل (بدونِ ستونِ category) ساخته شده بود، یک‌بار این را اجرا کن (Worker هم خودکار انجامش می‌دهد):
-- ALTER TABLE community_items ADD COLUMN category TEXT;
CREATE INDEX IF NOT EXISTS idx_comm_filter ON community_items (kind, lang, level, category);
