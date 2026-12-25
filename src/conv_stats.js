// ---------------------------------------------------------------------------
// 💬 آمارِ مکالمه‌ی هوشمند (جلسه / نوبت / پاسخ) — جدا از گزارشِ مصرفِ AI
//
//  • conv_turns     : هر پیامِ واقعیِ کاربر که پاسخِ موفق گرفت = یک ردیف (یکتا با user_id + turn_id).
//  • conv_replies   : هر پاسخِ موفقِ رسیده به کاربر، شاملِ «پاسخ دوباره» و ویرایش (یکتا با user_id + reply_id).
//  • ai_call_kinds  : برچسبِ هر درخواستِ AI (X-Ai-Kind). فقط برای تفکیک؛ ai_request_log دست‌نخورده می‌ماند.
//  جلسه = شناسه‌ی واقعیِ گفتگوی اپ (_sessionId). چیزی از داده‌های قدیمی تخمین زده یا ساخته نمی‌شود.
// ---------------------------------------------------------------------------
export const CONV_MODES = ["videocall", "chat"];
const KINDS = new Set(["reply", "regen", "hint", "translate", "opener", "summary", "fix"]);
const ID_RE = /^[A-Za-z0-9_-]{1,64}$/;
const DAY_MS = 86400000;
const MAX_PER_USER_DAY = 3000;
const IDLE_MS = 5 * 60 * 1000; // فقط برای «مدتِ تقریبی»: مکثِ طولانی‌تر در مدت حساب نمی‌شود (در شمارشِ جلسه اثری ندارد)
const dayOf = (ts) => new Date(ts).toISOString().slice(0, 10);

let ready = false;
export async function ensureConvTables(env) {
  if (ready || !env.TR_DB) return;
  const q = (s) => env.TR_DB.prepare(s);
  await env.TR_DB.batch([
    q("CREATE TABLE IF NOT EXISTS conv_turns (user_id TEXT NOT NULL, turn_id TEXT NOT NULL, session_id TEXT NOT NULL, " +
      "mode TEXT NOT NULL, ts INTEGER NOT NULL, day TEXT NOT NULL, PRIMARY KEY (user_id, turn_id))"),
    q("CREATE INDEX IF NOT EXISTS idx_conv_turns_ts ON conv_turns (ts)"),
    q("CREATE TABLE IF NOT EXISTS conv_replies (user_id TEXT NOT NULL, reply_id TEXT NOT NULL, session_id TEXT NOT NULL, " +
      "turn_id TEXT NOT NULL, mode TEXT NOT NULL, ts INTEGER NOT NULL, day TEXT NOT NULL, PRIMARY KEY (user_id, reply_id))"),
    q("CREATE INDEX IF NOT EXISTS idx_conv_replies_ts ON conv_replies (ts)"),
    q("CREATE TABLE IF NOT EXISTS ai_call_kinds (id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER NOT NULL, " +
      "user_id TEXT NOT NULL, mode TEXT NOT NULL, kind TEXT NOT NULL, ok INTEGER NOT NULL)"),
    q("CREATE INDEX IF NOT EXISTS idx_ai_call_kinds_ts ON ai_call_kinds (ts)"),
  ]);
  ready = true;
}

const KEEP_DAYS = 90;

/** 🧹 اجرای روزانه: ردیف‌های ریزِ مکالمه‌ی قدیمی‌تر از ۹۰ روز پاک می‌شوند تا D1 پر نشود. */
export async function purgeConvRows(env, now = Date.now()) {
  await ensureConvTables(env);
  const cut = now - KEEP_DAYS * DAY_MS;
  await env.TR_DB.batch(["conv_turns", "conv_replies", "ai_call_kinds"].map(
    (t) => env.TR_DB.prepare(`DELETE FROM ${t} WHERE ts < ?1`).bind(cut)));
}

/** رویدادِ خامِ اپ (op = "conv") → رکوردِ معتبر، یا null. */
export function parseConvEvent(e, now) {
  const id = String(e.id || ""), mode = String(e.f || ""), sid = String(e.s || ""), turn = String(e.u || "");
  if (!ID_RE.test(id) || !ID_RE.test(sid) || !ID_RE.test(turn) || !CONV_MODES.includes(mode)) return null;
  let ts = Number(e.t);
  // صفِ آفلاین تا ۳۰ روز زمانِ واقعیِ خودش را نگه می‌دارد
  if (!Number.isFinite(ts) || ts > now + 2 * DAY_MS || ts < now - 30 * DAY_MS) ts = now;
  return { id, mode, sid, turn, isNew: e.n === 1 || e.n === true, ts };
}

/** idempotent؛ خطا را پرتاب می‌کند تا اپ رویداد را در صف نگه دارد. */
export async function writeConvEvents(env, userId, list) {
  await ensureConvTables(env);
  const now = Date.now();
  const c = await env.TR_DB.prepare("SELECT COUNT(*) AS n FROM conv_replies WHERE ts >= ?1 AND user_id = ?2")
    .bind(Date.parse(dayOf(now) + "T00:00:00Z"), userId).first();
  if (c && Number(c.n) >= MAX_PER_USER_DAY) return 0;
  const reply = env.TR_DB.prepare(
    "INSERT OR IGNORE INTO conv_replies (user_id, reply_id, session_id, turn_id, mode, ts, day) VALUES (?1,?2,?3,?4,?5,?6,?7)");
  const turn = env.TR_DB.prepare(
    "INSERT OR IGNORE INTO conv_turns (user_id, turn_id, session_id, mode, ts, day) VALUES (?1,?2,?3,?4,?5,?6)");
  const stmts = [];
  for (const e of list) {
    stmts.push(reply.bind(userId, e.id, e.sid, e.turn, e.mode, e.ts, dayOf(e.ts)));
    if (e.isNew) stmts.push(turn.bind(userId, e.turn, e.sid, e.mode, e.ts, dayOf(e.ts)));
  }
  await env.TR_DB.batch(stmts); // یک تراکنش: یا همه یا هیچ
  return list.length;
}

/** ثبتِ برچسبِ یک درخواستِ AI. هرگز خطا پرتاب نمی‌کند. */
export async function recordAiKind(env, request, userId, mode, ok) {
  try {
    const kind = (request.headers.get("X-Ai-Kind") || "").trim().toLowerCase();
    if (!KINDS.has(kind)) return;
    await ensureConvTables(env);
    await env.TR_DB.prepare("INSERT INTO ai_call_kinds (ts, user_id, mode, kind, ok) VALUES (?1,?2,?3,?4,?5)")
      .bind(Date.now(), userId, mode, kind, ok ? 1 : 0).run();
  } catch (e) {
    console.log("recordAiKind error", String(e));
  }
}

/** گزارشِ پنل برای بازه‌ی r = {from, to, fromMs, toMs}. */
export async function convReport(env, r) {
  try {
    await ensureConvTables(env);
    const all = async (sql) => (await env.TR_DB.prepare(sql).bind(r.fromMs, r.toMs).all()).results || [];
    const IN = " WHERE ts >= ?1 AND ts <= ?2";
    const COLS = "COUNT(*) AS turns, COUNT(DISTINCT user_id || '|' || session_id) AS sessions, COUNT(DISTINCT user_id) AS users";
    const turns = await all(`SELECT mode, ${COLS} FROM conv_turns${IN} GROUP BY mode UNION ALL SELECT '*', ${COLS} FROM conv_turns${IN}`);
    const replies = await all(`SELECT mode, COUNT(*) AS n FROM conv_replies${IN} GROUP BY mode`);
    // مدت فقط برای جلسه‌هایی که در این بازه نوبت دارند
    const time = await all(`
      SELECT mode, SUM(CASE WHEN ts - prev <= ${IDLE_MS} THEN ts - prev ELSE 0 END) AS ms FROM (
        SELECT c.mode, c.ts, LAG(c.ts) OVER (PARTITION BY c.user_id, c.session_id ORDER BY c.ts, c.reply_id) AS prev
        FROM conv_replies c WHERE c.ts >= ?1 AND c.ts <= ?2
          AND (c.user_id || '|' || c.session_id) IN (SELECT user_id || '|' || session_id FROM conv_turns${IN})
      ) GROUP BY mode`);
    const kinds = await all(`SELECT mode, kind, COUNT(*) AS n, SUM(ok) AS ok_n FROM ai_call_kinds${IN} GROUP BY mode, kind ORDER BY mode, n DESC`);
    const first = await env.TR_DB.prepare("SELECT MIN(ts) AS t FROM conv_replies").first();
    const row = (list, m) => list.find((x) => x.mode === m) || {};
    const pick = (m) => {
      const t = row(turns, m);
      return { sessions: Number(t.sessions || 0), users: Number(t.users || 0), turns: Number(t.turns || 0),
        replies: Number(row(replies, m).n || 0), ms: Number(row(time, m).ms || 0) };
    };
    const features = CONV_MODES.map((m) => ({ feature: m, ...pick(m) }));
    const total = { ...pick("*"), replies: features.reduce((s, x) => s + x.replies, 0), ms: features.reduce((s, x) => s + x.ms, 0) };
    return { available: true, from: r.from, to: r.to, since: first ? first.t : null, idle_min: IDLE_MS / 60000, total, features, kinds };
  } catch (e) {
    console.log("convReport error", String(e));
    return { available: false };
  }
}
