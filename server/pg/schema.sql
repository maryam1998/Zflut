-- اجرا هنگامِ بالا آمدنِ سرور (تکرارپذیر). جدا از schemaی auth تا روی دیتابیسِ Supabase هم تداخلی نسازد.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS zauth;

CREATE TABLE IF NOT EXISTS zauth.users (
  id uuid PRIMARY KEY,
  email text,
  encrypted_password text,
  email_confirmed_at timestamptz,
  last_sign_in_at timestamptz,
  banned_until timestamptz,
  raw_app_meta_data jsonb NOT NULL DEFAULT '{}',
  raw_user_meta_data jsonb NOT NULL DEFAULT '{}',
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL
);
CREATE UNIQUE INDEX IF NOT EXISTS users_email_key ON zauth.users (lower(email)) WHERE email IS NOT NULL AND email <> '';

CREATE TABLE IF NOT EXISTS zauth.identities (
  provider text NOT NULL,
  provider_id text NOT NULL,
  user_id uuid NOT NULL REFERENCES zauth.users(id) ON DELETE CASCADE,
  identity_data jsonb NOT NULL DEFAULT '{}',
  created_at timestamptz NOT NULL,
  PRIMARY KEY (provider, provider_id)
);
CREATE TABLE IF NOT EXISTS zauth.sessions (
  id uuid PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES zauth.users(id) ON DELETE CASCADE,
  amr jsonb NOT NULL DEFAULT '[]',
  created_at timestamptz NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_user ON zauth.sessions (user_id);
CREATE TABLE IF NOT EXISTS zauth.refresh_tokens (
  token_hash text PRIMARY KEY,
  session_id uuid NOT NULL REFERENCES zauth.sessions(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL,
  revoked_at timestamptz,
  child_hash text
);
CREATE INDEX IF NOT EXISTS refresh_session ON zauth.refresh_tokens (session_id);
CREATE TABLE IF NOT EXISTS zauth.one_time_tokens (
  token_hash text PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES zauth.users(id) ON DELETE CASCADE,
  kind text NOT NULL,              -- otp | confirm | recovery
  password_hash text,              -- رمزِ ثبت‌نامِ تأییدنشده؛ فقط با همان لینک فعال می‌شود
  attempts integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL,
  expires_at timestamptz NOT NULL
);
CREATE INDEX IF NOT EXISTS ott_user ON zauth.one_time_tokens (user_id, kind);

CREATE TABLE IF NOT EXISTS zauth.user_sync (
  user_id uuid NOT NULL REFERENCES zauth.users(id) ON DELETE CASCADE,
  key text NOT NULL,
  value jsonb NOT NULL DEFAULT '{}',
  device_id text,
  updated_at timestamptz NOT NULL,
  PRIMARY KEY (user_id, key)
);
