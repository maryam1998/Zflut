// انتقالِ حساب‌ها و user_sync بین Supabase و Postgresِ خودمان. UUID و هشِ رمز عیناً حفظ می‌شوند.
//   node pg/transfer.mjs to-postgres [--replace]      Supabase → DATABASE_URL
//   node pg/transfer.mjs to-supabase                   DATABASE_URL → Supabase
// SUPABASE_DATABASE_URL = اتصالِ مستقیمِ Postgresِ Supabase. قبل از اجرا نوشتن روی مبدأ را متوقف کنید.
import { readFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
import { loadConfig } from "../config.mjs";
import { hashRefresh } from "./auth.mjs";
import { connect } from "./db.mjs";

const PAGE = 200;
/** همه‌ی ردیف‌ها با صفحه‌بندی (ترتیبِ ثابت داخلِ یک تراکنش) */
async function each(q, sql, fn) {
  let total = 0;
  for (let offset = 0; ; offset += PAGE) {
    const { rows } = await q.query(`${sql} LIMIT ${PAGE} OFFSET ${offset}`);
    for (const r of rows) await fn(r);
    total += rows.length;
    if (rows.length < PAGE) return total;
  }
}
// pgcrypto فقط $2a$ را می‌شناسد؛ برای رمزهای تا ۷۲ بایت با 2b/2y یکسان است
const bcrypt = (h) => (h ? h.replace(/^\$2[by]\$/, "$2a$") : null);

export async function toPostgres(source, target, { replace = false } = {}) {
  return target.tx(async (t) => {
    const have = (await t.query("SELECT COUNT(*) AS n FROM zauth.users")).rows[0];
    if (Number(have.n) && !replace) throw new Error("target already has users; use --replace to overwrite it");
    if (replace) await t.query("DELETE FROM zauth.users"); // بقیه‌ی جدول‌ها cascade می‌شوند
    const report = {};

    report.users = await each(source,
      `SELECT id, email, encrypted_password, email_confirmed_at::text AS email_confirmed_at, last_sign_in_at::text AS last_sign_in_at,
              banned_until::text AS banned_until, raw_app_meta_data::text AS app, raw_user_meta_data::text AS meta,
              created_at::text AS created_at, updated_at::text AS updated_at FROM auth.users ORDER BY id`,
      (u) => t.query(
        `INSERT INTO zauth.users (id,email,encrypted_password,email_confirmed_at,last_sign_in_at,banned_until,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7::jsonb,$8::jsonb,$9,$10)`,
        [u.id, u.email || null, bcrypt(u.encrypted_password), u.email_confirmed_at, u.last_sign_in_at, u.banned_until, u.app || "{}", u.meta || "{}",
          u.created_at || new Date().toISOString(), u.updated_at || u.created_at || new Date().toISOString()]));

    report.identities = await each(source,
      "SELECT provider, provider_id, user_id, identity_data::text AS data, created_at::text AS created_at FROM auth.identities ORDER BY id",
      (i) => t.query("INSERT INTO zauth.identities (provider,provider_id,user_id,identity_data,created_at) VALUES ($1,$2,$3,$4::jsonb,$5)",
        [i.provider, i.provider_id, i.user_id, i.data || "{}", i.created_at || new Date().toISOString()]));

    // نشست‌ها هم منتقل می‌شوند تا کاربر از حساب خارج نشود
    report.sessions = await each(source,
      `SELECT s.id, s.user_id, s.created_at::text AS created_at,
              COALESCE((SELECT json_agg(json_build_object('method', a.authentication_method, 'timestamp', floor(extract(epoch FROM a.created_at))))
                          FROM auth.mfa_amr_claims a WHERE a.session_id = s.id), '[]')::text AS amr
         FROM auth.sessions s ORDER BY s.id`,
      (s) => t.query("INSERT INTO zauth.sessions (id,user_id,amr,created_at) VALUES ($1,$2,$3::jsonb,$4)",
        [s.id, s.user_id, s.amr, s.created_at || new Date().toISOString()]));

    report.refresh_tokens = await each(source,
      "SELECT token, session_id, created_at::text AS created_at FROM auth.refresh_tokens WHERE revoked IS NOT TRUE AND session_id IS NOT NULL ORDER BY id",
      (r) => t.query("INSERT INTO zauth.refresh_tokens (token_hash,session_id,created_at) VALUES ($1,$2,$3)",
        [hashRefresh(r.token), r.session_id, r.created_at || new Date().toISOString()]));

    report.user_sync = await each(source,
      "SELECT user_id, key, value::text AS value, device_id, updated_at::text AS updated_at FROM public.user_sync ORDER BY user_id, key",
      (r) => t.query("INSERT INTO zauth.user_sync (user_id,key,value,device_id,updated_at) VALUES ($1,$2,$3::jsonb,$4,$5)",
        [r.user_id, r.key, r.value, r.device_id, r.updated_at]));
    return report;
  });
}

export async function toSupabase(source, target) {
  return target.tx(async (t) => {
    const report = { users: 0, identities: 0, user_sync: 0, skipped_email_conflicts: [] };
    const skipped = new Set();

    await each(source,
      `SELECT id, email, encrypted_password, email_confirmed_at::text AS email_confirmed_at, last_sign_in_at::text AS last_sign_in_at,
              banned_until::text AS banned_until, raw_app_meta_data::text AS app, raw_user_meta_data::text AS meta,
              created_at::text AS created_at, updated_at::text AS updated_at FROM zauth.users ORDER BY id`,
      async (u) => {
        // همین ایمیل با شناسه‌ی دیگر (مثلاً ثبت‌نام با اپِ قدیمی) → دست نمی‌زنیم و گزارش می‌کنیم
        const clash = u.email && (await t.query("SELECT id FROM auth.users WHERE lower(email) = lower($1) AND id <> $2", [u.email, u.id])).rows[0];
        if (clash) { skipped.add(u.id); report.skipped_email_conflicts.push({ email: u.email, ours: u.id, supabase: clash.id }); return; }
        // ستون‌های توکن باید '' باشند نه NULL، وگرنه ورود در Supabase خطا می‌دهد
        await t.query(
          `INSERT INTO auth.users (instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,last_sign_in_at,banned_until,
              raw_app_meta_data,raw_user_meta_data,created_at,updated_at,confirmation_token,recovery_token,email_change,email_change_token_new)
           VALUES ('00000000-0000-0000-0000-000000000000',$1,'authenticated','authenticated',$2,$3,$4,$5,$6,$7::jsonb,$8::jsonb,$9,$10,'','','','')
           ON CONFLICT (id) DO UPDATE SET encrypted_password = excluded.encrypted_password, email_confirmed_at = excluded.email_confirmed_at,
              last_sign_in_at = excluded.last_sign_in_at, banned_until = excluded.banned_until,
              raw_user_meta_data = excluded.raw_user_meta_data, updated_at = excluded.updated_at`,
          [u.id, u.email, u.encrypted_password || "", u.email_confirmed_at, u.last_sign_in_at, u.banned_until, u.app, u.meta, u.created_at, u.updated_at]);
        report.users++;
        // هویتِ «email» را Supabase برای ورود لازم دارد
        if (u.email) {
          await t.query(
            `INSERT INTO auth.identities (id,user_id,provider,provider_id,identity_data,created_at,updated_at)
             SELECT gen_random_uuid(), $1::uuid, 'email', $1::text, jsonb_build_object('sub', $1::text, 'email', $2::text), $3::timestamptz, $3::timestamptz
              WHERE NOT EXISTS (SELECT 1 FROM auth.identities WHERE user_id = $1::uuid AND provider = 'email')`,
            [u.id, u.email, u.created_at]);
        }
      });

    await each(source,
      "SELECT provider, provider_id, user_id, identity_data::text AS data, created_at::text AS created_at FROM zauth.identities WHERE provider <> 'email' ORDER BY provider, provider_id",
      async (i) => {
        if (skipped.has(i.user_id)) return;
        const r = await t.query(
          `INSERT INTO auth.identities (id,user_id,provider,provider_id,identity_data,created_at,updated_at)
           SELECT gen_random_uuid(), $1::uuid, $2::text, $3::text, $4::jsonb, $5::timestamptz, $5::timestamptz
            WHERE NOT EXISTS (SELECT 1 FROM auth.identities WHERE provider = $2::text AND provider_id = $3::text)`,
          [i.user_id, i.provider, i.provider_id, i.data, i.created_at]);
        report.identities += r.rowCount;
      });

    await each(source,
      "SELECT user_id, key, value::text AS value, device_id, updated_at::text AS updated_at FROM zauth.user_sync ORDER BY user_id, key",
      async (r) => {
        if (skipped.has(r.user_id)) return;
        // ردیفِ تازه‌ترِ Supabase (اپِ قدیمی) رونویسی نمی‌شود
        const w = await t.query(
          `INSERT INTO public.user_sync AS s (user_id,key,value,device_id,updated_at) VALUES ($1,$2,$3::jsonb,$4,$5)
           ON CONFLICT (user_id,key) DO UPDATE SET value = excluded.value, device_id = excluded.device_id, updated_at = excluded.updated_at
            WHERE excluded.updated_at >= s.updated_at`,
          [r.user_id, r.key, r.value, r.device_id, r.updated_at]);
        report.user_sync += w.rowCount;
      });
    return report;
  });
}

if (import.meta.url === pathToFileURL(process.argv[1] || "").href) {
  const direction = process.argv[2];
  if (!["to-postgres", "to-supabase"].includes(direction)) throw new Error("usage: node pg/transfer.mjs to-postgres|to-supabase [--replace]");
  const { env } = loadConfig();
  if (!env.SUPABASE_DATABASE_URL) throw new Error("SUPABASE_DATABASE_URL is not set");
  const supabase = await connect(env.SUPABASE_DATABASE_URL);
  const own = await connect(env.DATABASE_URL);
  try {
    await own.query(await readFile(new URL("./schema.sql", import.meta.url), "utf8"));
    console.log(direction === "to-postgres"
      ? await toPostgres(supabase, own, { replace: process.argv.includes("--replace") })
      : await toSupabase(own, supabase));
  } finally {
    await supabase.close();
    await own.close();
  }
}
