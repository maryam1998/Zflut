// 🟢 مصرفِ Supabase برای پنلِ مدیریت (فقط‌خواندنی).
//  منبع‌ها: ۱) تابعِ SQL «admin_usage_stats» (supabase/admin_usage.sql): حجم دیتابیس، فایل‌ها، کاربر فعال ماه، اتصال‌ها
//          ۲) Metrics API خودِ Supabase (در همه‌ی پلن‌ها): رم، بارِ CPU، دیسک
//  فقط از SUPABASE_URL و SUPABASE_SERVICE_KEY استفاده می‌کند؛ کلید هرگز به مرورگر نمی‌رود.

let cache = { t: 0, data: null };

async function rpcStats(base, key) {
  try {
    const r = await fetch(`${base}/rest/v1/rpc/admin_usage_stats`, {
      method: "POST",
      headers: { apikey: key, Authorization: "Bearer " + key, "Content-Type": "application/json" },
      body: "{}",
    });
    if (r.status === 404) return { available: false, reason: "no_sql" };
    if (!r.ok) return { available: false, reason: "Supabase " + r.status };
    return { available: true, ...(await r.json()) };
  } catch {
    return { available: false, reason: "Supabase unreachable" };
  }
}

/** متنِ Prometheus → { name: [{labels, v}] } فقط برای سری‌های لازم */
function parseProm(text) {
  const want = /^(node_memory_MemTotal_bytes|node_memory_MemAvailable_bytes|node_filesystem_size_bytes|node_filesystem_avail_bytes|node_load5|node_cpu_seconds_total|pg_database_size_bytes|pg_database_size_mb)(?:\{(.*)\})?\s+(\S+)/;
  const out = {};
  for (const line of text.split("\n")) {
    const m = want.exec(line);
    if (!m) continue;
    const v = Number(m[3]);
    if (Number.isFinite(v)) (out[m[1]] || (out[m[1]] = [])).push({ labels: m[2] || "", v });
  }
  return out;
}

async function metrics(base, key) {
  try {
    const r = await fetch(`${base}/customer/v1/privileged/metrics`, {
      headers: { Authorization: "Basic " + btoa("service_role:" + key) },
    });
    if (!r.ok) return { available: false, reason: "Metrics " + r.status };
    const m = parseProm(await r.text());
    const first = (n) => (m[n] && m[n][0] ? m[n][0].v : null);

    // دیسکِ داده (mountpoint=/data) و اگر نبود، ریشه
    const mount = (mp) => (l) => l.labels.includes(`mountpoint="${mp}"`);
    const mp = (m.node_filesystem_size_bytes || []).some(mount("/data")) ? "/data" : "/";
    const size = (m.node_filesystem_size_bytes || []).find(mount(mp));
    const avail = (m.node_filesystem_avail_bytes || []).find(mount(mp));

    const cpus = new Set();
    for (const s of m.node_cpu_seconds_total || []) {
      const c = /cpu="([^"]+)"/.exec(s.labels);
      if (c) cpus.add(c[1]);
    }
    const sum = (n, k) => (m[n] ? m[n].reduce((a, s) => a + s.v, 0) * k : null);

    return {
      available: true,
      mem_total: first("node_memory_MemTotal_bytes"),
      mem_available: first("node_memory_MemAvailable_bytes"),
      disk_total: size ? size.v : null,
      disk_available: avail ? avail.v : null,
      load5: first("node_load5"),
      cpus: cpus.size || null,
      db_bytes: sum("pg_database_size_bytes", 1) ?? sum("pg_database_size_mb", 1024 * 1024),
    };
  } catch {
    return { available: false, reason: "Metrics unreachable" };
  }
}

export async function supabaseUsage(env, su, force) {
  if (!env.SUPABASE_SERVICE_KEY || !env.SUPABASE_URL) return { available: false, reason: "SUPABASE_SERVICE_KEY تنظیم نشده" };
  if (!force && cache.data && Date.now() - cache.t < 60 * 1000) return cache.data;
  const base = String(env.SUPABASE_URL).trim().replace(/\/+$/, "");
  const key = String(env.SUPABASE_SERVICE_KEY).trim();
  const [sql, met] = await Promise.all([rpcStats(base, key), metrics(base, key)]);

  const monthStart = Date.UTC(new Date().getUTCFullYear(), new Date().getUTCMonth(), 1);
  const users = su.available
    ? { total: su.list.length, signed_in_month: su.list.filter((u) => u.last_sign_in_at && Date.parse(u.last_sign_in_at) >= monthStart).length }
    : null;

  const ref = /^https?:\/\/([a-z0-9]+)\.supabase\.co/i.exec(base);
  const data = { available: true, at: Date.now(), ref: ref ? ref[1] : "", sql, metrics: met, users };
  cache = { t: Date.now(), data };
  return data;
}
