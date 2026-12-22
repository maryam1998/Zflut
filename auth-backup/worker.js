// بکاپِ auth.users در D1 جدا. هر کاربر یک ردیف (upsert).
const PAGE = 200;
const MAX_PAGES = 40; // سقفِ پلنِ رایگان: ۵۰ درخواستِ بیرونی در هر اجرا
const START = '00000000-0000-0000-0000-000000000000';

const UPSERT = `
INSERT INTO users (id,email,encrypted_password,created_at,updated_at,raw_user_meta_data,backed_up_at)
SELECT json_extract(value,'$.id'), json_extract(value,'$.email'),
       json_extract(value,'$.encrypted_password'), json_extract(value,'$.created_at'),
       json_extract(value,'$.updated_at'), json_extract(value,'$.raw_user_meta_data'), ?2
FROM json_each(?1) WHERE true
ON CONFLICT(id) DO UPDATE SET
  email=excluded.email, encrypted_password=excluded.encrypted_password,
  created_at=excluded.created_at, updated_at=excluded.updated_at,
  raw_user_meta_data=excluded.raw_user_meta_data, backed_up_at=excluded.backed_up_at
WHERE users.updated_at IS NOT excluded.updated_at`;

export async function backup(env) {
  const saved = await env.DB.prepare("SELECT v FROM state WHERE k='cursor'").first();
  let after = saved ? saved.v : START;
  const setCursor = (v) => env.DB.prepare(
    "INSERT INTO state (k,v) VALUES ('cursor',?1) ON CONFLICT(k) DO UPDATE SET v=?1").bind(v).run();

  for (let i = 0; i < MAX_PAGES; i++) {
    const headers = { apikey: env.SUPABASE_SERVICE_KEY, 'Content-Type': 'application/json' };
    // کلیدهای قدیمی (JWT) هدرِ Authorization هم می‌خواهند
    if (env.SUPABASE_SERVICE_KEY.startsWith('eyJ')) headers.Authorization = `Bearer ${env.SUPABASE_SERVICE_KEY}`;
    const res = await fetch(`${env.SUPABASE_URL.replace(/\/$/, '')}/rest/v1/rpc/backup_auth_users`, {
      method: 'POST', headers, body: JSON.stringify({ after_id: after, lim: PAGE }),
    });
    if (!res.ok) throw new Error(`Supabase ${res.status}: ${await res.text()}`);
    const rows = await res.json();
    if (rows.length) await env.DB.prepare(UPSERT).bind(JSON.stringify(rows), new Date().toISOString()).run();
    if (rows.length < PAGE) { await setCursor(START); return; } // دور کامل شد
    after = rows[rows.length - 1].id;
    await setCursor(after); // اگر کاربران زیاد بودند، اجرای بعدی از اینجا ادامه می‌دهد
  }
}

export default {
  async scheduled(_event, env) { await backup(env); },
};
