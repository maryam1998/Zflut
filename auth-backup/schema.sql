CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  email TEXT,
  encrypted_password TEXT,
  created_at TEXT,
  updated_at TEXT,
  raw_user_meta_data TEXT,
  backed_up_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS state (k TEXT PRIMARY KEY, v TEXT NOT NULL);
