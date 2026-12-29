// ---------------------------------------------------------------------------
// ☁️ مصرفِ Cloudflare برای پنلِ مدیریت (فقط‌خواندنی) — GET /admin/api/cf-usage
//
//  منبع: GraphQL Analytics API خودِ Cloudflare (کلِ اکانت، نه فقط همین Worker).
//  Secretهای لازم (همان‌هایی که برای Workers AI هستند؛ Secret جدید لازم نیست):
//    CF_ACCOUNT_ID
//    CF_API_TOKEN   ← باید دسترسیِ «Account → Account Analytics → Read» هم داشته باشد
//  اختیاری: CF_PLAN = "paid" اگر اکانت روی Workers Paid است (سقف‌ها ماهانه می‌شوند).
//
//  سقف‌ها از صفحه‌ی قیمت‌گذاریِ Cloudflare (دسامبر ۲۰۲۶) هستند؛ اگر عوض شدند همین‌جا ویرایش کن.
// ---------------------------------------------------------------------------
const GQL = "https://api.cloudflare.com/client/v4/graphql";
const DAY_MS = 86400000;
const GB = 1024 ** 3;
const MB = 1024 ** 2;

const LIMITS = {
  free: {
    requests: 100000, rowsRead: 5000000, rowsWritten: 100000, neurons: 10000,
    storage: 5 * GB, dbSize: 500 * MB, databases: 10, cpuMs: 10, envVars: 64, images: 5000,
  },
  paid: {
    requests: 10000000, rowsRead: 25000000000, rowsWritten: 50000000, neurons: 10000,
    storage: 5 * GB, dbSize: 10 * GB, databases: 50000, cpuMs: 30000, envVars: 128, images: 5000,
  },
};

const day = (ms) => new Date(ms).toISOString().slice(0, 10);

let cache = { t: 0, key: "", data: null };

async function gql(token, tag, node) {
  const query = `query($tag: string!) { viewer { accounts(filter: { accountTag: $tag }) { r: ${node} } } }`;
  try {
    const res = await fetch(GQL, {
      method: "POST",
      headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" },
      body: JSON.stringify({ query, variables: { tag } }),
    });
    const j = await res.json().catch(() => null);
    if (!res.ok || !j) return { rows: [], err: "HTTP " + res.status };
    if (j.errors && j.errors.length) return { rows: [], err: String(j.errors[0].message || "GraphQL error").slice(0, 300) };
    const acc = j.data && j.data.viewer && j.data.viewer.accounts && j.data.viewer.accounts[0];
    if (!acc) return { rows: [], err: "account not found" };
    return { rows: acc.r || [], err: null };
  } catch {
    return { rows: [], err: "Cloudflare unreachable" };
  }
}

export async function cfUsageReport(env, force) {
  const token = String(env.CF_ANALYTICS_TOKEN || env.CF_API_TOKEN || "").trim();
  const tag = String(env.CF_ACCOUNT_ID || "").trim();
  const missing = [];
  if (!tag) missing.push("CF_ACCOUNT_ID");
  if (!token) missing.push("CF_API_TOKEN");
  if (missing.length) return { available: false, missing };

  const plan = String(env.CF_PLAN || "").toLowerCase() === "paid" ? "paid" : "free";
  const now = Date.now();
  const today = day(now);
  const key = plan + today + tag;
  if (!force && cache.data && cache.key === key && now - cache.t < 5 * 60 * 1000) return cache.data;

  const weekStart = day(now - 6 * DAY_MS);
  const monthStart = today.slice(0, 8) + "01";
  // پلنِ پولی: سقف‌ها ماهانه‌اند، پس از اولِ ماه هم لازم است.
  const start = plan === "paid" && monthStart < weekStart ? monthStart : weekStart;
  const dt = `datetime_geq: "${start}T00:00:00Z", datetime_leq: "${new Date(now).toISOString()}"`;
  const dd = `date_geq: "${start}", date_leq: "${today}"`;

  const [workers, d1, d1Size, ai] = await Promise.all([
    gql(token, tag, `workersInvocationsAdaptive(limit: 10000, filter: { ${dt} }) { sum { requests errors } quantiles { cpuTimeP50 cpuTimeP99 } dimensions { date scriptName } }`),
    gql(token, tag, `d1AnalyticsAdaptiveGroups(limit: 10000, filter: { ${dd} }) { sum { rowsRead rowsWritten } dimensions { date databaseId } }`),
    gql(token, tag, `d1StorageAdaptiveGroups(limit: 10000, filter: { ${dd} }) { max { databaseSizeBytes } dimensions { date databaseId } }`),
    gql(token, tag, `aiInferenceAdaptiveGroups(limit: 10000, filter: { ${dt} }) { sum { totalNeurons } dimensions { date modelId } }`),
  ]);

  // مصرفِ دوره (امروز در رایگان / این ماه در پولی) + ریزِ ۷ روز
  const periodFrom = plan === "paid" ? monthStart : today;
  const days = [];
  for (let i = 6; i >= 0; i--) days.push(day(now - i * DAY_MS));
  const meter = (src, pick) => {
    if (src.err) return { used: null, series: [], err: src.err };
    let used = 0;
    const by = new Map(days.map((d) => [d, 0]));
    for (const r of src.rows) {
      const d = r.dimensions.date;
      const v = Number(pick(r) || 0);
      if (d >= periodFrom) used += v;
      if (by.has(d)) by.set(d, by.get(d) + v);
    }
    return { used, series: days.map((d) => ({ x: d, y: by.get(d) })), err: null };
  };

  const scripts = new Map();
  for (const r of workers.rows) {
    if (r.dimensions.date !== today) continue;
    const name = r.dimensions.scriptName || "—";
    const s = scripts.get(name) || { name, requests: 0, errors: 0, cpu50: 0, cpu99: 0 };
    s.requests += Number(r.sum.requests || 0);
    s.errors += Number(r.sum.errors || 0);
    s.cpu50 = Math.max(s.cpu50, Number(r.quantiles.cpuTimeP50 || 0) / 1000); // µs → ms
    s.cpu99 = Math.max(s.cpu99, Number(r.quantiles.cpuTimeP99 || 0) / 1000);
    scripts.set(name, s);
  }

  // آخرین حجمِ ثبت‌شده‌ی هر دیتابیس
  const dbs = new Map();
  for (const r of d1Size.rows) {
    const id = r.dimensions.databaseId;
    const cur = dbs.get(id);
    if (!cur || r.dimensions.date > cur.date) dbs.set(id, { id, date: r.dimensions.date, bytes: Number(r.max.databaseSizeBytes || 0) });
  }
  const databases = [...dbs.values()].sort((a, b) => b.bytes - a.bytes);

  const models = new Map();
  for (const r of ai.rows) {
    if (r.dimensions.date !== today) continue;
    const m = r.dimensions.modelId || "—";
    models.set(m, (models.get(m) || 0) + Number(r.sum.totalNeurons || 0));
  }

  const L = LIMITS[plan];
  const data = {
    available: true,
    plan,
    at: now,
    limits: L,
    meters: {
      requests: meter(workers, (r) => r.sum.requests),
      rowsRead: meter(d1, (r) => r.sum.rowsRead),
      rowsWritten: meter(d1, (r) => r.sum.rowsWritten),
      // سهمیه‌ی رایگانِ Workers AI در هر دو پلن «روزانه» است.
      neurons: (() => {
        const m = meter(ai, (r) => r.sum.totalNeurons);
        if (!m.err) m.used = m.series[m.series.length - 1].y;
        return m;
      })(),
      storage: { used: d1Size.err ? null : databases.reduce((s, x) => s + x.bytes, 0), err: d1Size.err },
      databases: { used: d1Size.err ? null : databases.length, err: d1Size.err },
      // تعدادِ متغیر + Secretهای همین Worker (مقادیر خوانده یا ارسال نمی‌شوند؛ فقط شمارش)
      envVars: { used: Object.values(env).filter((v) => typeof v === "string").length, err: null },
    },
    scripts: [...scripts.values()].sort((a, b) => b.requests - a.requests),
    databases,
    models: [...models].map(([model, neurons]) => ({ model, neurons })).sort((a, b) => b.neurons - a.neurons),
  };
  if (!workers.err && !d1.err && !d1Size.err && !ai.err) cache = { t: now, key, data };
  return data;
}

// ☁️ Workers AI در بازه‌ی «گزارش مصرف هوش مصنوعی» — کلِ اکانت، به تفکیکِ روز و مدل (شاملِ تماس‌هایی که در ai_request_log ثبت نمی‌شوند).
let aiCache = { t: 0, key: "", data: null };
export async function cfAiRange(env, from, to) {
  const token = String(env.CF_ANALYTICS_TOKEN || env.CF_API_TOKEN || "").trim();
  const tag = String(env.CF_ACCOUNT_ID || "").trim();
  const missing = [];
  if (!tag) missing.push("CF_ACCOUNT_ID");
  if (!token) missing.push("CF_API_TOKEN");
  if (missing.length) return { available: false, missing };

  const key = tag + from + to;
  if (aiCache.data && aiCache.key === key && Date.now() - aiCache.t < 5 * 60 * 1000) return aiCache.data;

  const filter = `filter: { datetime_geq: "${from}T00:00:00Z", datetime_leq: "${to}T23:59:59Z" }`;
  const node = (extra) => `aiInferenceAdaptiveGroups(limit: 10000, ${filter}) { ${extra} sum { totalNeurons } dimensions { date modelId } }`;
  let res = await gql(token, tag, node("count"));
  if (res.err) res = await gql(token, tag, node("")); // اگر تعدادِ درخواست در دسترس نبود، فقط نورون
  if (res.err) return { available: true, err: res.err };

  const models = new Map();
  const days = new Map();
  let neurons = 0;
  for (const r of res.rows) {
    const id = r.dimensions.modelId || "—";
    const v = Number((r.sum && r.sum.totalNeurons) || 0);
    const m = models.get(id) || { model: id, requests: r.count == null ? null : 0, neurons: 0 };
    if (r.count != null) m.requests = (m.requests || 0) + Number(r.count);
    m.neurons += v;
    models.set(id, m);
    days.set(r.dimensions.date, (days.get(r.dimensions.date) || 0) + v);
    neurons += v;
  }
  const data = {
    available: true,
    err: null,
    neurons,
    daily_limit: LIMITS.free.neurons,
    models: [...models.values()].sort((a, b) => b.neurons - a.neurons),
    days: [...days].sort((a, b) => (a[0] < b[0] ? -1 : 1)).map(([day, n]) => ({ day, neurons: n })),
  };
  aiCache = { t: Date.now(), key, data };
  return data;
}
