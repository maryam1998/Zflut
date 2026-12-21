// ---------------------------------------------------------------------------
// 📈 ثبتِ رویدادهای استفاده از امکانات اپ (برای پنلِ All Ling One Admin)
//
//  • فقط «ثبت»؛ هیچ سقف/کش/زنجیره‌ی AI یا رفتارِ فعلیِ اپ را تغییر نمی‌دهد.
//  • usage_events      : رویدادِ خام (یک ردیف برای هر استفاده). کلیدِ ev یکتاست → ثبتِ تکراری (retry) نادیده گرفته می‌شود.
//  • usage_user_daily  : تجمیعِ روز × بخش × کاربر (تعدادِ استفاده + موفق/ناموفق). «کاربران منحصربه‌فرد» = تعدادِ ردیف‌ها،
//                        «تعدادِ استفاده» = جمعِ n. پنل برای نمودارها فقط همین جدولِ کوچک را می‌خواند.
//  • فقط از لحظه‌ی راه‌اندازیِ این فایل ثبت می‌شود (آمارِ قبلی وجود ندارد و با جدید ترکیب نمی‌شود): جدولِ usage_meta
//    تاریخِ شروعِ ثبت (events_started) را نگه می‌دارد تا پنل صریح اعلام کند.
//  • هر خطا فقط لاگ می‌شود؛ هرگز پاسخِ اپ را خراب یا کند نمی‌کند (ctx.waitUntil).
// ---------------------------------------------------------------------------
import { verifySessionToken } from "./auth.js";
import { parseConvEvent, writeConvEvents } from "./conv_stats.js";

const MAX_BATCH = 50;
const MAX_PER_USER_DAY = 3000; // سقفِ محافظتی در برابر اسپم (بیشتر از این در همان روز نادیده گرفته می‌شود)
const FEATURE_RE = /^[a-z0-9_]{1,32}$/;
const OP_RE = /^[a-z0-9_]{1,24}$/;

let ready = false;
export async function ensureEventTables(env) {
  if (ready || !env.TR_DB) return;
  await env.TR_DB.batch([
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS usage_events (" +
        "ev TEXT PRIMARY KEY, user_id TEXT NOT NULL, feature TEXT NOT NULL, op TEXT NOT NULL, " +
        "ok INTEGER NOT NULL DEFAULT 1, ts INTEGER NOT NULL, day TEXT NOT NULL, src TEXT NOT NULL DEFAULT 'app')"
    ),
    env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_uev_day_feat ON usage_events (day, feature)"),
    env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_uev_user_ts ON usage_events (user_id, ts)"),
    env.TR_DB.prepare(
      "CREATE TABLE IF NOT EXISTS usage_user_daily (" +
        "day TEXT NOT NULL, feature TEXT NOT NULL, user_id TEXT NOT NULL, " +
        "n INTEGER NOT NULL DEFAULT 0, ok_n INTEGER NOT NULL DEFAULT 0, " +
        "PRIMARY KEY (day, feature, user_id))"
    ),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS usage_meta (k TEXT PRIMARY KEY, v TEXT NOT NULL)"),
  ]);
  // تاریخِ شروعِ ثبت (یک‌بار؛ بعد از آن عوض نمی‌شود)
  await env.TR_DB.prepare("INSERT OR IGNORE INTO usage_meta (k, v) VALUES ('events_started', ?1)")
    .bind(new Date().toISOString()).run();
  ready = true;
}

function dayOf(ts) { return new Date(ts).toISOString().slice(0, 10); }

/**
 * رویدادها را (idempotent) می‌نویسد. فقط رویدادهای «واقعاً تازه» در تجمیع شمرده می‌شوند.
 * events: [{ ev, feature, op, ok, ts }]
 */
export async function writeEvents(env, userId, events, src) {
  if (!env.TR_DB || !userId || !events.length) return 0;
  await ensureEventTables(env);
  const ins = env.TR_DB.prepare(
    "INSERT OR IGNORE INTO usage_events (ev, user_id, feature, op, ok, ts, day, src) VALUES (?1,?2,?3,?4,?5,?6,?7,?8)"
  );
  const res = await env.TR_DB.batch(
    events.map((e) => ins.bind(e.ev, userId, e.feature, e.op, e.ok ? 1 : 0, e.ts, dayOf(e.ts), src))
  );
  // فقط ردیف‌هایی که واقعاً درج شدند (meta.changes = 1) در تجمیع حساب می‌شوند → ثبتِ تکراری شمرده نمی‌شود
  const agg = new Map();
  events.forEach((e, i) => {
    const ch = res[i] && res[i].meta ? res[i].meta.changes : 0;
    if (!ch) return;
    const k = dayOf(e.ts) + "|" + e.feature;
    const a = agg.get(k) || { day: dayOf(e.ts), feature: e.feature, n: 0, ok: 0 };
    a.n += 1;
    if (e.ok) a.ok += 1;
    agg.set(k, a);
  });
  if (!agg.size) return 0;
  const up = env.TR_DB.prepare(
    "INSERT INTO usage_user_daily (day, feature, user_id, n, ok_n) VALUES (?1,?2,?3,?4,?5) " +
      "ON CONFLICT(day, feature, user_id) DO UPDATE SET n = n + ?4, ok_n = ok_n + ?5"
  );
  await env.TR_DB.batch([...agg.values()].map((a) => up.bind(a.day, a.feature, userId, a.n, a.ok)));
  return [...agg.values()].reduce((s, a) => s + a.n, 0);
}

function rid() {
  const b = crypto.getRandomValues(new Uint8Array(9));
  let s = "";
  for (const x of b) s += x.toString(16).padStart(2, "0");
  return s;
}

/** ثبتِ یک رویدادِ سمتِ سرور (بخش‌هایی که خودِ Worker می‌بیند). هرگز خطا پرتاب نمی‌کند. idHint = شناسه‌ی retry (اختیاری). */
export async function logServerEvent(env, userId, feature, op, ok, idHint) {
  try {
    if (!userId || !FEATURE_RE.test(feature) || !OP_RE.test(op)) return;
    const id = idHint ? "s:" + String(idHint).slice(0, 64) + ":" + feature + ":" + op : "s:" + rid();
    await writeEvents(env, String(userId), [{ ev: id, feature, op, ok: !!ok, ts: Date.now() }], "server");
  } catch (e) {
    console.log("logServerEvent error", String(e));
  }
}

/** POST /api/events  { events: [{ id, f, op, ok, t }] }  → { ok, n } — توکنِ نشست لازم است. */
export async function handleEvents(request, env, cors) {
  const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...cors } });
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess || !sess.sub) return json({ error: "login required" }, 401);
  if (!env.TR_DB) return json({ ok: true, n: 0 }); // بدونِ دیتابیس: بی‌صدا نادیده
  let body = {};
  try { body = await request.json(); } catch { return json({ error: "bad json" }, 400); }
  const raw = Array.isArray(body.events) ? body.events.slice(0, MAX_BATCH) : [];
  const now = Date.now();
  const events = [];
  const seen = new Set();
  const conv = []; // 💬 نوبت/پاسخِ مکالمه → جدول‌های جدا (نه usage_events / محبوبیت)
  for (const e of raw) {
    if (!e || typeof e !== "object") continue;
    if (e.op === "conv") {
      const c = parseConvEvent(e, now);
      if (c) conv.push(c);
      continue;
    }
    const id = String(e.id || "").slice(0, 40);
    const feature = String(e.f || "").toLowerCase();
    const op = String(e.op || "use").toLowerCase();
    if (!/^[A-Za-z0-9_-]{8,40}$/.test(id) || !FEATURE_RE.test(feature) || !OP_RE.test(op)) continue;
    if (seen.has(id)) continue;
    seen.add(id);
    let ts = Number(e.t);
    // ساعتِ گوشی غلط/دستکاری‌شده: فقط تا ±۲ روز پذیرفته می‌شود، وگرنه زمانِ سرور
    if (!Number.isFinite(ts) || Math.abs(ts - now) > 2 * 86400000) ts = now;
    events.push({ ev: "a:" + sess.sub + ":" + id, feature, op, ok: e.ok !== false && e.ok !== 0, ts });
  }
  let convN = 0;
  if (conv.length) {
    try {
      convN = await writeConvEvents(env, String(sess.sub), conv);
    } catch (e) {
      console.log("conv events error", String(e));
      return json({ ok: false }, 503); // غیر از ۲۰۰/۴۰۰ → اپ رویداد را در صف نگه می‌دارد
    }
  }
  if (!events.length) return json({ ok: true, n: convN });
  try {
    await ensureEventTables(env);
    // سقفِ محافظتیِ روزانه برای هر کاربر
    const day = dayOf(now);
    const c = await env.TR_DB.prepare("SELECT COALESCE(SUM(n),0) AS n FROM usage_user_daily WHERE day = ?1 AND user_id = ?2")
      .bind(day, String(sess.sub)).first();
    if (c && Number(c.n) >= MAX_PER_USER_DAY) return json({ ok: true, n: 0, capped: true });
    const n = await writeEvents(env, String(sess.sub), events, "app");
    return json({ ok: true, n });
  } catch (e) {
    console.log("handleEvents error", String(e));
    return json({ ok: false }, 200); // اپ دوباره امتحان می‌کند؛ شناسه‌ها یکتا هستند
  }
}
