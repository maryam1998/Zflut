// ---------------------------------------------------------------------------
// 📈 ثبتِ رویدادهای استفاده از امکانات اپ (برای پنلِ All Ling One Admin)
//
//  • فقط «ثبت»؛ هیچ سقف/کش/زنجیره‌ی AI یا رفتارِ فعلیِ اپ را تغییر نمی‌دهد.
//  • رویدادِ خام ذخیره نمی‌شود (جدولِ قدیمیِ usage_events فقط برای داده‌ی قبلی می‌ماند).
//  • فقط استفاده‌ی موفق، و حداکثر ۱۰۰ کاربر (stat_slots). شناسه‌ی کاربر هش می‌شود (h:…)؛ ایمیل/نام ذخیره نمی‌شود.
//  • usage_seen        : فقط شناسه‌ی رویداد برای جلوگیری از شمارشِ دوباره؛ بعد از ۳ روز پاک می‌شود.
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

const MAX_STAT_USERS = 100; // سقفِ کاربرانی که در آمار می‌آیند
let ready = false;
let cleanedDay = "";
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
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS stat_slots (uid TEXT PRIMARY KEY)"),
    env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS usage_seen (ev TEXT PRIMARY KEY, day TEXT NOT NULL)"),
  ]);
  // تاریخِ شروعِ ثبت (یک‌بار؛ بعد از آن عوض نمی‌شود)
  await env.TR_DB.prepare("INSERT OR IGNORE INTO usage_meta (k, v) VALUES ('events_started', ?1)")
    .bind(new Date().toISOString()).run();
  ready = true;
}

function dayOf(ts) { return new Date(ts).toISOString().slice(0, 10); }

/** شناسه‌ی بی‌نام برای آمار (برگشت‌پذیر نیست). */
async function anonId(env, userId) {
  const data = new TextEncoder().encode("pop|" + (env.STATS_SALT || env.SESSION_SECRET || "") + "|" + userId);
  const h = new Uint8Array(await crypto.subtle.digest("SHA-256", data));
  return "h:" + [...h.slice(0, 12)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** true اگر کاربر جزوِ ۱۰۰ نفرِ آمار است (یا هنوز جا هست و همین حالا اضافه شد). */
async function takeSlot(env, uid) {
  await env.TR_DB.prepare(
    "INSERT OR IGNORE INTO stat_slots (uid) SELECT ?1 WHERE (SELECT COUNT(*) FROM stat_slots) < ?2"
  ).bind(uid, MAX_STAT_USERS).run();
  return !!(await env.TR_DB.prepare("SELECT 1 AS x FROM stat_slots WHERE uid = ?1").bind(uid).first());
}

/**
 * فقط استفاده‌های موفق را مستقیم در شمارنده‌ی تجمیعی می‌نویسد (idempotent).
 * events: [{ ev, feature, op, ok, ts }]
 */
export async function writeEvents(env, userId, events) {
  if (!env.TR_DB || !userId) return 0;
  const good = events.filter((e) => e.ok);
  if (!good.length) return 0; // تلاشِ ناموفق شمرده نمی‌شود و جای کاربر هم نمی‌گیرد
  await ensureEventTables(env);
  const uid = await anonId(env, userId);
  if (!(await takeSlot(env, uid))) return 0; // کاربرِ صد و یکم به بعد
  const today = dayOf(Date.now());
  if (cleanedDay !== today) {
    cleanedDay = today;
    await env.TR_DB.prepare("DELETE FROM usage_seen WHERE day < ?1").bind(dayOf(Date.now() - 3 * 86400000)).run();
  }
  const ins = env.TR_DB.prepare("INSERT OR IGNORE INTO usage_seen (ev, day) VALUES (?1, ?2)");
  // شناسه‌ی رویداد شاملِ شناسه‌ی خامِ کاربر است → با شناسه‌ی هش‌شده جایگزین می‌شود
  const res = await env.TR_DB.batch(good.map((e) => ins.bind(e.ev.split(String(userId)).join(uid), today)));
  const agg = new Map();
  good.forEach((e, i) => {
    if (!(res[i] && res[i].meta && res[i].meta.changes)) return;
    const k = dayOf(e.ts) + "|" + e.feature;
    const a = agg.get(k) || { day: dayOf(e.ts), feature: e.feature, n: 0 };
    a.n += 1;
    agg.set(k, a);
  });
  if (!agg.size) return 0;
  const up = env.TR_DB.prepare(
    "INSERT INTO usage_user_daily (day, feature, user_id, n, ok_n) VALUES (?1,?2,?3,?4,?4) " +
      "ON CONFLICT(day, feature, user_id) DO UPDATE SET n = n + ?4, ok_n = ok_n + ?4"
  );
  await env.TR_DB.batch([...agg.values()].map((a) => up.bind(a.day, a.feature, uid, a.n)));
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
    const id = idHint ? "s:" + String(userId) + ":" + String(idHint).slice(0, 64) + ":" + feature + ":" + op : "s:" + rid();
    await writeEvents(env, String(userId), [{ ev: id, feature, op, ok: !!ok, ts: Date.now() }]);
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
      .bind(day, await anonId(env, String(sess.sub))).first();
    if (c && Number(c.n) >= MAX_PER_USER_DAY) return json({ ok: true, n: 0, capped: true });
    const n = await writeEvents(env, String(sess.sub), events);
    return json({ ok: true, n });
  } catch (e) {
    console.log("handleEvents error", String(e));
    return json({ ok: false }, 200); // اپ دوباره امتحان می‌کند؛ شناسه‌ها یکتا هستند
  }
}
