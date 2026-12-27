// ---------------------------------------------------------------------------
// 🌍 /api/community/* — «محتوای اشتراکیِ کاربران»
//
// ⚠️ هیچ‌کدام از این مسیرها AI صدا نمی‌زنند و هیچ اعتبار/سهمیه‌ی AI مصرف نمی‌کنند.
//    (قبل از authGate/featureGate/usage در index.js سوار شده؛ فقط توکنِ نشست چک می‌شود.)
//    دیدن / جست‌وجو / ذخیره‌ی محتوای دیگران = فقط خواندنِ D1.
//
//   GET  /api/community/ver                                   → { v }  (نسخه‌ی محتوا؛ بدونِ توکن، فقط D1)
//   GET  /api/community/list?kind=&lang=&q=&before=&limit=   → { items:[card…], next }
//   GET  /api/community/item?id=                              → { item:{…, body} }
//   GET  /api/community/mine                                  → { items:[card…] }   (همه‌ی منتشرشده‌های خودم؛ عمومی/خصوصی)
//   POST /api/community/publish    { client_id, kind, title, body, lang, level, author, visibility? }
//   POST /api/community/visibility { id | client_id, visibility: "public" | "private" }   (لغوِ انتشار = private)
//   POST /api/community/delete     { id | client_id }
//   POST /api/community/save       { id }       (فقط شمارنده؛ خودِ ذخیره در کتابخانه‌ی گوشی است)
//   POST /api/community/report     { id, reason, note? }
//
// kind: story | grammar | youtube | text
//   • story  : خودکار پس از ساخت با AI (نمره ≥ ۷)
//   • grammar: دکمه‌ی اشتراک روی کارتِ نکته‌ی گرامر (همه‌ی کاربران؛ سطح و دسته را خودِ کاربر انتخاب می‌کند)
//   • youtube: فقط مدیرِ برنامه (ADMIN_PANEL_EMAILS / VIP_EMAILS، یا COMMUNITY_VIDEO_EMAIL) — نام/مشخصاتِ او هرگز نمایش داده نمی‌شود
//   • text   : قدیمی؛ فقط خوانده می‌شود
// GET /api/community/caps → { video:boolean }  (آیا این کاربر می‌تواند ویدیو به اشتراک بگذارد؟)
// list: ?kind=&lang=&langs=en,es&level=A1,A2&category=&q=&sort=popular|new|saved&offset=&limit=(پیش‌فرض ۱۵)&exclude_mine=1
// انتشار خودکار است (دکمه‌ی Share در اپ نیست):
//   • body.score (نمره‌ی AI) باید ≥ COMMUNITY_MIN_SCORE (۷) باشد، وگرنه 422 low_score.
//   • سقفِ روزانه: حداکثر COMMUNITY_DAILY_PUBLIC (۳) داستانِ عمومیِ جدید در ۲۴ ساعت برای هر کاربر؛
//     بیشترش ذخیره/منتشر نمی‌شود و { ok:true, visibility:"private", capped:true } برمی‌گردد.
//   • داستان حداقل COMMUNITY_MIN_WORDS (۳۰۰) کلمه؛ تشخیصِ تکراری (409 duplicate)؛ فیلترِ کلماتِ رکیک (422 not_shareable).
//   • حذفِ خودکارِ ۴۸ ساعته وجود ندارد.
//   • ترتیبِ فهرست: ORDER BY (saves + views) DESC, created DESC — پارامترِ before اکنون «offset» است
//     (offset هم پذیرفته می‌شود) و next = offsetِ صفحه‌ی بعد.
// جداول (خودکار ساخته می‌شوند؛ فایلِ d1/community.sql هم هست):
//   community_items, community_saves, community_reports
// پس از COMMUNITY_REPORT_HIDE (پیش‌فرض ۳) گزارشِ «متفاوت»، محتوا خودکار مخفی می‌شود (status='hidden').
// بازبینیِ دستی:  SELECT id,title,reports FROM community_items WHERE status='hidden';
//   بازگرداندن:   UPDATE community_items SET status='ok', reports=0 WHERE id='…';
//   (ردیف‌های community_reports عمداً پاک نمی‌شوند تا سابقه بماند؛ شمارنده‌ی reports است که تصمیم می‌گیرد،
//    پس گزارش‌های قبلی بعد از بازگرداندن دوباره مخفی‌اش نمی‌کنند. هر کاربر برای هر مورد فقط یک‌بار شمرده می‌شود.)
// POST admin_delete { id } → حذفِ همیشگیِ مورد (فقط مدیر؛ غیرِ مدیر ۴۰۳).
// ---------------------------------------------------------------------------

import { verifySessionToken } from "./auth.js";
import { isPro, isVipEmail } from "./usage.js";

const AUDIENCES = ["all", "free", "pro", "admin"]; // admin = فقط مدیر
const KINDS = new Set(["story", "grammar", "youtube", "text"]);
// فقط این نوع‌ها را می‌شود منتشر کرد (ویدیو/متن دیگر قابلِ اشتراک نیستند؛ قدیمی‌ها در D1 می‌مانند)
const PUBLISH_KINDS = new Set(["story", "grammar", "youtube", "text"]); // 🎬 ویدیو و 📝 متن فقط توسطِ مدیر (canShareVideo)
const DEFAULT_DAILY_GRAMMAR = 10;    // سقفِ گرامرِ جدید در ۲۴ ساعت برای هر کاربر (COMMUNITY_DAILY_GRAMMAR)
const MAX_GRAMMAR_BODY = 60000;
const LEVELS = new Set(["A1", "A2", "B1", "B2", "C1", "C2"]);
const SORTS = { popular: "(saves + views) DESC, created DESC", new: "created DESC", saved: "saves DESC, created DESC" };
const DEFAULT_MIN_WORDS = 300;       // حداقل طولِ داستان برای انتشار (COMMUNITY_MIN_WORDS)
const DEFAULT_MIN_SCORE = 7;         // حداقل نمره‌ی AI برای انتشار (COMMUNITY_MIN_SCORE)
const DEFAULT_DAILY_PUBLIC = 3;      // سقفِ داستانِ عمومیِ خودکار در ۲۴ ساعت برای هر کاربر (COMMUNITY_DAILY_PUBLIC)
const MAX_OFFSET = 5000;
const MAX_TITLE = 200;
const MAX_BODY = 250000;     // کاراکتر (متن + ترجمه‌ها به‌صورت JSON)
const MAX_AUTHOR = 40;
const PAGE = 15;
const REASONS = new Set(["inappropriate", "copyright", "wrong", "spam", "other"]);
const DAY_S = 86400;

const JSON_HEADERS = { "Content-Type": "application/json", "Cache-Control": "private, no-store" };

function jr(body, status, cors) {
  return new Response(JSON.stringify(body), { status, headers: { ...JSON_HEADERS, ...cors } });
}

let _ready = null;
async function ensureTables(env) {
  if (_ready) return _ready;
  _ready = (async () => {
    await env.TR_DB.batch([
      env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS community_items (id TEXT PRIMARY KEY, owner TEXT NOT NULL, client_id TEXT NOT NULL, " +
        "kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, lang TEXT, level TEXT, category TEXT, author TEXT, " +
        "visibility TEXT NOT NULL DEFAULT 'public', status TEXT NOT NULL DEFAULT 'ok', " +
        "views INTEGER NOT NULL DEFAULT 0, saves INTEGER NOT NULL DEFAULT 0, reports INTEGER NOT NULL DEFAULT 0, " +
        "created INTEGER NOT NULL, updated INTEGER NOT NULL, UNIQUE(owner, client_id))"
      ),
      env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_comm_list ON community_items (visibility, status, kind, created)"),
      env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_comm_owner ON community_items (owner, updated)"),
      env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS community_saves (item_id TEXT NOT NULL, user_id TEXT NOT NULL, ts INTEGER NOT NULL, PRIMARY KEY (item_id, user_id))"
      ),
      env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS community_reports (item_id TEXT NOT NULL, user_id TEXT NOT NULL, reason TEXT, note TEXT, ts INTEGER NOT NULL, PRIMARY KEY (item_id, user_id))"
      ),
    ]);
    // ستونِ «دسته‌ی گرامری» (برای جدول‌های قدیمی؛ اگر از قبل هست خطای duplicate بی‌صدا رد می‌شود)
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN category TEXT").run(); } catch { /* exists */ }
    try { await env.TR_DB.prepare("CREATE INDEX IF NOT EXISTS idx_comm_filter ON community_items (kind, lang, level, category)").run(); } catch { /* ignore */ }
    // 📺 آمارِ یوتیوب (بازدید/لایک) — یک‌بار سمتِ Worker گرفته و برای همه‌ی کاربران در D1 کش می‌شود
    try { await env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS yt_stats (vid TEXT PRIMARY KEY, views INTEGER, likes INTEGER, ts INTEGER NOT NULL)").run(); } catch { /* ignore */ }
    // 👑 ابزارِ مدیر: سنجاق (زمانِ سنجاق؛ ۰ = بدونِ سنجاق) و مخفی‌کردن از صفحه‌ی اشتراک (فقط از فهرستِ عمومی؛ برای صاحبِ محتوا چیزی عوض نمی‌شود)
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0").run(); } catch { /* exists */ }
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN admin_hidden INTEGER NOT NULL DEFAULT 0").run(); } catch { /* exists */ }
    // ⭐ جایگاه در «پیشنهاد برای شما» (صفحه‌ی اول): ۰ = انتخاب نشده؛ عددِ کوچک‌تر = بالاتر
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN home_rank INTEGER NOT NULL DEFAULT 0").run(); } catch { /* exists */ }
    // 🎯 مخاطبِ هر مورد (فقط مدیر تعیین می‌کند): all = هر دو | free = فقط رایگان | pro = فقط Pro
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN audience TEXT NOT NULL DEFAULT 'all'").run(); } catch { /* exists */ }
    // 🏠 داستان/گرامرِ مدیر یک‌بار خودکار وارد «پیشنهاد برای شما» شده؟ (برداشتنِ دستی دوباره برنمی‌گردد)
    try { await env.TR_DB.prepare("ALTER TABLE community_items ADD COLUMN home_auto INTEGER NOT NULL DEFAULT 0").run(); } catch { /* exists */ }
  })().catch((e) => { _ready = null; throw e; });
  return _ready;
}

const now = () => Math.floor(Date.now() / 1000);

// ───────────── 🔢 نسخه‌ی محتوای پیشنهادی ─────────────
// یک ردیف در D1؛ با هر ویرایش/انتشار/حذف بزرگ‌تر می‌شود. اپ فقط همین عدد را می‌پرسد و
// تا عوض نشده هیچ فهرستی دانلود نمی‌کند. در حافظه‌ی هر Worker تا ۲۰ ثانیه نگه داشته می‌شود.
const VER_MEM_MS = 20000;
let _cver = { v: 0, at: 0, db: null };

async function readContentVer(env) {
  if (_cver.db === env.TR_DB && Date.now() - _cver.at < VER_MEM_MS) return _cver.v;
  let v = 1; // هنوز هیچ تغییری ثبت نشده
  try {
    const r = await env.TR_DB.prepare("SELECT v FROM community_meta WHERE k = 'ver'").first();
    if (r && r.v) v = Number(r.v);
  } catch (e) {
    if (!/no such table/i.test(String(e && e.message))) throw e;
  }
  _cver = { v, at: Date.now(), db: env.TR_DB };
  return v;
}

async function bumpContentVer(env) {
  try {
    await env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS community_meta (k TEXT PRIMARY KEY, v INTEGER NOT NULL)").run();
    await env.TR_DB.prepare(
      "INSERT INTO community_meta (k, v) VALUES ('ver', ?) ON CONFLICT(k) DO UPDATE SET v = MAX(v + 1, excluded.v)"
    ).bind(Date.now()).run();
    _cver.at = 0;
  } catch (e) {
    console.error("[community ver]", e && e.message);
  }
}

export async function handleCommunityVersion(env, cors) {
  if (!env.TR_DB) return jr({ error: "store unavailable", code: "not_ready" }, 503, cors);
  try {
    return jr({ v: await readContentVer(env) }, 200, cors);
  } catch (e) {
    console.error("[community ver]", e && e.message);
    return jr({ error: "server error", code: "server_error" }, 500, cors);
  }
}

/** داستان/گرامرِ عمومیِ مدیر که هنوز بررسی نشده → به ابتدای «پیشنهاد برای شما» اضافه می‌شود (رایگان‌ها هم می‌بینند). */
async function autoHome(env, owner) {
  const { results } = await env.TR_DB.prepare(
    "SELECT id, home_rank FROM community_items WHERE owner = ? AND kind IN ('story','grammar','text') " +
    "AND visibility = 'public' AND status = 'ok' AND admin_hidden = 0 AND home_auto = 0 ORDER BY created ASC LIMIT 40"
  ).bind(owner).all();
  for (const r of results || []) {
    if ((r.home_rank | 0) > 0) {
      await env.TR_DB.prepare("UPDATE community_items SET home_auto = 1 WHERE id = ?").bind(r.id).run();
      continue;
    }
    await env.TR_DB.batch([
      env.TR_DB.prepare("UPDATE community_items SET home_rank = home_rank + 1 WHERE home_rank > 0"),
      env.TR_DB.prepare("UPDATE community_items SET home_rank = 1, home_auto = 1 WHERE id = ?").bind(r.id),
    ]);
  }
  if (results && results.length) { _memList.clear(); await bumpListVer(); await bumpContentVer(env); }
}
const clean = (s, max) => String(s == null ? "" : s).replace(/\u0000/g, "").trim().slice(0, max);

function newId() {
  const b = new Uint8Array(9);
  crypto.getRandomValues(b);
  return Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
}

/** نام نمایشی: اگر کاربر نامی نفرستاده، بخشِ اولِ ایمیل با ماسک. */
function authorOf(sess, given) {
  const g = clean(given, MAX_AUTHOR);
  if (g && !g.includes("@")) return g;
  const em = String(sess.em || "");
  const local = (em.split("@")[0] || "user").slice(0, 12);
  return local.length > 3 ? local.slice(0, 3) + "***" : local + "***";
}

/** پیش‌نمایش: JSON کاملِ body ممکن است با substr بریده شده باشد؛ پس اگر parse نشد، اولین فیلدِ متنی را با regex درمی‌آوریم. */
function previewOf(raw, kind) {
  let txt = "";
  try {
    const b = JSON.parse(raw || "{}");
    txt = b.text || b.markdown || b.url || "";
  } catch {
    const m = /"(?:text|markdown)":"((?:[^"\\]|\\.)*)/.exec(String(raw || ""));
    if (m) { try { txt = JSON.parse('"' + m[1].replace(/\\$/, "") + '"'); } catch { txt = m[1]; } }
  }
  if (kind === "youtube") return "";
  if (kind === "grammar") txt = String(txt).replace(/[#*_`>|~-]+/g, " ").replace(/\s+/g, " ");
  // گرامر: جمله پیش از ترجمه می‌آید؛ جای بیشتر لازم است تا ترجمه بریده نشود
  return clean(txt, kind === "grammar" ? 600 : 240);
}

/** اولین پرسشِ گرامر (برای کارتِ «پیشنهاد برای شما»). فهرست‌ها ستونِ q را دارند؛ «item» کلِ body را. */
function questionOf(r) {
  if (r.kind !== "grammar") return "";
  if (r.q !== undefined) return clean(r.q, 200);
  try { return clean(JSON.parse(r.body || "{}").thread?.[0]?.question, 200); } catch { return ""; }
}

// body در فهرست‌ها بریده می‌شود؛ پرسش از body کامل در خودِ SQL خوانده می‌شود
const Q_COL = "CASE WHEN kind = 'grammar' AND json_valid(body) THEN json_extract(body, '$.thread[0].question') END AS q";

/** لینکِ ویدیوی یوتیوب (برای تصویرِ بندانگشتی و آمارِ یوتیوب در اپ). */
function ytUrlOf(raw) {
  try { return clean(JSON.parse(raw || "{}").url, 500); } catch {
    const m = /"url":"((?:[^"\\]|\\.)*)"/.exec(String(raw || ""));
    if (m) { try { return clean(JSON.parse('"' + m[1] + '"'), 500); } catch { return ""; } }
    return "";
  }
}

/** شناسه‌ی ویدیو از هر متنی (لینکِ دارای متنِ اضافه، یا ذخیره‌شده در فیلدِ text). */
function ytIdInText(raw) {
  const m = /(?:youtu\.be\/|youtube\.com\/(?:watch\?(?:[^\s"\\#]*?&(?:amp;)?)?v=|shorts\/|embed\/|live\/|v\/))([A-Za-z0-9_-]{11})(?![A-Za-z0-9_-])/i.exec(String(raw || ""));
  return m ? m[1] : "";
}

/** لینکِ استاندارد تا اپ همیشه تصویرِ بندانگشتی را بسازد؛ اگر شناسه پیدا نشد همان لینکِ قبلی. */
function ytCardUrl(raw) {
  const id = ytIdInText(ytUrlOf(raw)) || ytIdInText(raw);
  return id ? "https://www.youtube.com/watch?v=" + id : ytUrlOf(raw);
}

function card(r, me, admin) {
  const preview = previewOf(r.body, r.kind);
  return {
    ...(r.kind === "youtube" ? { url: ytCardUrl(r.body) } : {}),
    // 🖼 فقط «لینکِ» تصویر؛ Worker چیزی دانلود/ذخیره نمی‌کند. اپ از همین لینک می‌گیرد و روی گوشی کش می‌کند.
    ...(r.kind === "youtube" && ytIdOf(ytCardUrl(r.body)) ? { thumb: "https://i.ytimg.com/vi/" + ytIdOf(ytCardUrl(r.body)) + "/mqdefault.jpg" } : {}),
    ...(r.kind === "youtube" && r.yt_views != null ? { yt_views: r.yt_views } : {}),
    ...(r.kind === "youtube" && r.yt_likes != null ? { yt_likes: r.yt_likes } : {}),
    ...(r.updated ? { updated: r.updated } : {}), // نسخه‌ی محتوا برای کشِ گوشی
    id: r.id, kind: r.kind, title: r.title, lang: r.lang || "", level: r.level || "", category: r.category || "",
    // 🕶 ویدیوها بدونِ نامِ منتشرکننده نمایش داده می‌شوند
    author: r.kind === "youtube" ? "" : (r.author || ""), saves: r.saves | 0, views: r.views | 0, created: r.created,
    preview, mine: r.owner === me,
    ...(r.kind === "grammar" ? { question: questionOf(r) } : {}),
    // 👑 فقط برای مدیر
    ...(admin ? { pinned: r.pinned | 0, admin_hidden: (r.admin_hidden | 0) === 1, home_rank: r.home_rank | 0, audience: r.audience || "all" } : {}),
    ...(r.owner === me ? { visibility: r.visibility, status: r.status, client_id: r.client_id } : {}),
  };
}

/** تعدادِ کلمه (چینی/ژاپنی/تایی: هر ۲ نویسه ≈ ۱ کلمه). */
function wordCount(text, lang) {
  const t = String(text == null ? "" : text).trim();
  if (!t) return 0;
  if (["zh", "ja", "th"].includes(lang)) return Math.floor(t.replace(/\s+/g, "").length / 2);
  return t.split(/\s+/).length;
}

// 🧼 فیلترِ کلماتِ رکیک (کلمه‌ی کامل؛ «کس» تنها عمداً نیست چون در فارسی معنیِ «شخص» هم دارد)
const BAD_WORDS = [
  "fuck", "fucking", "fucked", "fucker", "motherfucker", "shit", "bullshit", "bitch", "bitches",
  "asshole", "bastard", "cunt", "dick", "dickhead", "pussy", "slut", "whore", "porn", "porno", "blowjob",
  "کیر", "کونی", "کسکش", "کس کش", "جنده", "مادرجنده", "مادر جنده", "حرامزاده", "حرومزاده", "گایید", "گاییدم", "گاییدن",
  "خارکسه", "کسخل", "بیناموس", "بی ناموس", "کصکش", "کسکی", "سکس", "پورن", "پورنو",
  "شرموطه", "منيوك", "منيوكه", "سكس", "ابن الشرموطه", "كس امك",
];
function normFa(t) {
  return String(t == null ? "" : t)
    .replace(/ي/g, "ی").replace(/ك/g, "ک").replace(/ة/g, "ه")
    .replace(/[\u064B-\u065F\u0670\u0640]/g, "")
    .replace(/\u200c/g, " ").replace(/\u200f/g, "")
    .toLowerCase();
}
const BAD_RE = new RegExp(
  "(?<![\\p{L}\\p{N}])(?:" +
    BAD_WORDS.map((w) => normFa(w).replace(/[.*+?^${}()|[\]\\]/g, "\\$&").replace(/ /g, "\\s+")).join("|") +
  ")(?![\\p{L}\\p{N}])",
  "iu"
);
function hasProfanity(title, body) {
  const parts = [title, body && body.text, body && body.markdown, body && body.sentence, body && body.word];
  if (body && Array.isArray(body.thread)) {
    for (const t of body.thread) if (t && typeof t === "object") parts.push(t.question, t.answer);
  }
  const tr = body && body.translations;
  if (tr && typeof tr === "object") {
    for (const k of Object.keys(tr)) {
      const v = tr[k];
      if (Array.isArray(v)) parts.push(v.join("\n"));
      else if (typeof v === "string") parts.push(v);
    }
  }
  return BAD_RE.test(normFa(parts.join("\n")));
}

function validYoutube(u) {
  try {
    const h = new URL(u).hostname.toLowerCase().replace(/^(www|m)\./, "");
    return h === "youtube.com" || h === "youtu.be" || h.endsWith(".youtube.com");
  } catch { return false; }
}

/** فقط مدیرِ برنامه (ایمیلِ تأییدشده‌ی داخلِ نشست) می‌تواند ویدیو به اشتراک بگذارد. */
function canShareVideo(env, sess) {
  if (isVipEmail(env, sess.em)) return true; // 👑 VIP = مدیر
  // COMMUNITY_VIDEO_EMAIL (اختیاری، چند ایمیل با ویرگول) علاوه بر مدیر/VIP
  const allowed = new Set();
  for (const e of String(env.COMMUNITY_VIDEO_EMAIL || "").split(/[,;\s]+/)) {
    const v = e.trim().toLowerCase();
    if (v) allowed.add(v);
  }
  const em = String(sess.em || "").trim().toLowerCase();
  return !!em && allowed.has(em);
}

// ───────────── ⚡ کشِ مشترکِ فهرست‌ها و آمارِ یوتیوب ─────────────
// فهرست‌های عمومی (بدونِ جست‌وجو و بدونِ مدیر) برای همه‌ی کاربران یکسان‌اند: ردیف‌های خام ۶۰ ثانیه در حافظه‌ی
// Worker و در Cache API (اگر روی دامنه‌ی خودت فعال باشد) نگه داشته می‌شوند؛ «mine» و «exclude_mine» برای هر کاربر
// بعد از کش اعمال می‌شود. هر نوشتن (انتشار/حذف/سنجاق/…) کشِ حافظه را پاک می‌کند.
const LIST_TTL_MS = 60000;
const LIST_TTL_VER_MS = 600000; // وقتی اپ نسخه‌ی محتوا (cv) را می‌فرستد: تغییرِ محتوا کلیدِ کش را عوض می‌کند
const YT_STATS_TTL_S = 86400; // آمارِ یوتیوب هر ۲۴ ساعت یک‌بار تازه می‌شود
const _memList = new Map();

// 🔖 نسخه‌ی کشِ فهرست: هر نوشتن آن را عوض می‌کند تا Cache API (که بین Workerها مشترک است) هم فوراً کهنه شود
const _VER_REQ = () => new Request("https://community-cache.internal/list-ver");
async function listVer() {
  try {
    const h = await caches.default.match(_VER_REQ());
    return h ? await h.text() : "0";
  } catch { return "0"; }
}
async function bumpListVer() {
  try {
    await caches.default.put(_VER_REQ(), new Response(String(Date.now()), {
      headers: { "Content-Type": "text/plain", "Cache-Control": "public, max-age=86400" },
    }));
  } catch { /* ignore */ }
}

async function cachedRows(key0, fetcher, cv = "") {
  const ttl = cv ? LIST_TTL_VER_MS : LIST_TTL_MS;
  const key = cv + "|" + (await listVer()) + "|" + key0;
  const t = Date.now();
  const m = _memList.get(key);
  if (m && t - m.t < ttl) return m.rows;
  let cache = null;
  let req = null;
  try {
    cache = caches.default;
    req = new Request("https://community-cache.internal/list/" + encodeURIComponent(key).slice(0, 1500));
  } catch { cache = null; }
  if (cache) {
    try {
      const hit = await cache.match(req);
      if (hit) {
        const rows = await hit.json();
        _memList.set(key, { t, rows });
        return rows;
      }
    } catch { /* ignore */ }
  }
  const rows = await fetcher();
  if (_memList.size > 300) _memList.clear();
  _memList.set(key, { t, rows });
  if (cache) {
    try {
      await cache.put(req, new Response(JSON.stringify(rows), {
        headers: { "Content-Type": "application/json", "Cache-Control": "public, max-age=" + ttl / 1000 },
      }));
    } catch { /* ignore */ }
  }
  return rows;
}

function ytIdOf(u) {
  try {
    const x = new URL(u);
    const h = x.hostname.toLowerCase().replace(/^(www|m)\./, "");
    let id = "";
    if (h === "youtu.be") id = x.pathname.slice(1).split("/")[0];
    else if (h === "youtube.com" || h.endsWith(".youtube.com")) {
      id = x.searchParams.get("v") || "";
      if (!id) {
        const m = /^\/(?:shorts|embed|live)\/([^/?]+)/.exec(x.pathname);
        if (m) id = m[1];
      }
    }
    return /^[A-Za-z0-9_-]{6,20}$/.test(id) ? id : "";
  } catch { return ""; }
}

async function fetchYtStats(vid) {
  try {
    const ctl = new AbortController();
    const tm = setTimeout(() => ctl.abort(), 1500); // لیست برای آمارِ یوتیوب زیاد منتظر نماند
    const r = await fetch("https://returnyoutubedislikeapi.com/votes?videoId=" + encodeURIComponent(vid), {
      signal: ctl.signal, headers: { Accept: "application/json" },
    });
    clearTimeout(tm);
    if (!r.ok) return null;
    const d = await r.json();
    const views = Number(d && d.viewCount);
    const likes = Number(d && d.likes);
    const v = Number.isFinite(views) ? Math.trunc(views) : null;
    const l = Number.isFinite(likes) ? Math.trunc(likes) : null;
    return v == null && l == null ? null : { views: v, likes: l };
  } catch { return null; }
}

/** به ردیف‌های ویدیو yt_views / yt_likes می‌چسباند (از D1؛ فقط مواردِ نو/کهنه از یوتیوب گرفته می‌شود). */
async function attachYtStats(env, rows) {
  const byVid = new Map();
  for (const r of rows) {
    if (r.kind !== "youtube") continue;
    const v = ytIdOf(ytCardUrl(r.body));
    if (!v) continue;
    if (!byVid.has(v)) byVid.set(v, []);
    byVid.get(v).push(r);
  }
  if (!byVid.size) return;
  try {
    const ids = [...byVid.keys()];
    const { results } = await env.TR_DB.prepare(
      `SELECT vid, views, likes, ts FROM yt_stats WHERE vid IN (${ids.map(() => "?").join(",")})`
    ).bind(...ids).all();
    const have = new Map((results || []).map((x) => [x.vid, x]));
    const t = now();
    const need = ids.filter((v) => { const h = have.get(v); return !h || t - h.ts > YT_STATS_TTL_S; }).slice(0, 4);
    await Promise.all(need.map(async (v) => {
      const st = await fetchYtStats(v);
      if (!st) return; // شکست: عددِ قبلی (اگر بود) می‌ماند
      have.set(v, { vid: v, views: st.views, likes: st.likes, ts: t });
      try {
        await env.TR_DB.prepare("INSERT OR REPLACE INTO yt_stats (vid, views, likes, ts) VALUES (?,?,?,?)")
          .bind(v, st.views, st.likes, t).run();
      } catch { /* ignore */ }
    }));
    for (const [v, rs] of byVid) {
      const h = have.get(v);
      if (h) for (const r of rs) { r.yt_views = h.views; r.yt_likes = h.likes; }
    }
  } catch { /* آمار اختیاری است */ }
}

// 🎭 نام‌های نمایشیِ تصادفی: فقط وقتی مدیر داستان/گرامر منتشر می‌کند (برای هیچ کاربرِ دیگری اثری ندارد)
const ADMIN_PEN_NAMES = [
  "Sara M.", "Ali R.", "Nima K.", "Mina A.", "Reza T.", "Neda S.", "Omid B.", "Shirin H.", "Arman D.", "Leila F.",
  "Kian P.", "Parisa N.", "Sina J.", "Roya E.", "Babak Z.", "Niloufar G.", "Darius L.", "Atefeh V.", "Hamed Y.", "Yasaman C.",
  "Amir Hossein", "Mahsa", "Farhad", "Elham", "Kaveh", "Zahra Q.", "Payam", "Setareh", "Ramin W.", "Negar O.",
  "Daniel", "Emma", "Lucas", "Sophia", "Noah", "Mia", "Leo", "Clara", "Adam", "Nora",
];
function randomPenName() {
  const b = new Uint32Array(1);
  crypto.getRandomValues(b);
  return ADMIN_PEN_NAMES[b[0] % ADMIN_PEN_NAMES.length];
}

/** 👑 فقط و فقط ایمیلِ مدیر (COMMUNITY_VIDEO_EMAIL اینجا اثری ندارد): سنجاق در «جدیدترین/محبوب‌ترین» و مخفی‌کردن از صفحه‌ی اشتراک. */
function isAdmin(env, sess) {
  // 👑 ایمیل‌های VIP_EMAILS و ADMIN_PANEL_EMAILS مدیرِ کامل‌اند.
  return isVipEmail(env, sess.em);
}

export async function handleCommunity(request, env, url, cors) {
  const res = await routeCommunity(request, env, url, cors);
  // بعد از تمام‌شدنِ نوشتن نسخه عوض می‌شود (تا اپ داده‌ی قدیمی را با نسخه‌ی نو ذخیره نکند).
  // «save» محتوا را عوض نمی‌کند؛ «report» فقط وقتی مورد را مخفی کند (پایین‌تر).
  if (request.method === "POST" && (res.status === 200 || res.status === 500) && env.TR_DB &&
      !/\/(save|report)$/.test(url.pathname)) {
    await bumpContentVer(env);
  }
  return res;
}

async function routeCommunity(request, env, url, cors) {
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess) return jr({ error: "login required" }, 401, cors);
  if (!env.TR_DB) return jr({ error: "store unavailable", code: "not_ready" }, 503, cors);
  const me = String(sess.sub);
  const admin = isAdmin(env, sess);
  // 🆓 کاربرِ رایگان فقط چیزهایی را می‌بیند که مدیر برای «پیشنهاد برای شما» انتخاب کرده (home_rank > 0)
  const freeOnly = !admin && !(await isPro(env, me, sess.em));
  const path = url.pathname.replace(/^\/api\/community\//, "");

  try {
    await ensureTables(env);

    // ───────────── 🏫 درس‌های مدیر در Education stage (جدولِ جدا؛ در فهرست‌های اشتراک دیده نمی‌شوند) ─────────────
    // GET edu_lessons → همه‌ی درس‌ها به ترتیبِ انتشار. متنِ درسِ غیرِرایگان برای کاربرِ رایگان فرستاده نمی‌شود.
    if (path === "edu_lessons" || path === "edu_publish" || path === "edu_delete") {
      await env.TR_DB.prepare(
        "CREATE TABLE IF NOT EXISTS edu_lessons (id TEXT PRIMARY KEY, topic TEXT NOT NULL, title TEXT NOT NULL, " +
        "context TEXT, lines TEXT NOT NULL, free INTEGER NOT NULL DEFAULT 0, created INTEGER NOT NULL)"
      ).run();
      if (request.method === "GET" && path === "edu_lessons") {
        const { results } = await env.TR_DB.prepare("SELECT * FROM edu_lessons ORDER BY created, id LIMIT 2000").all();
        const lessons = (results || []).map((r) => {
          let lines = [];
          if (!freeOnly || r.free) { try { lines = JSON.parse(r.lines); } catch { /* ignore */ } }
          return { id: r.id, topic: r.topic, title: r.title, context: r.context || "", free: !!r.free, lines };
        });
        return jr({ lessons }, 200, cors);
      }
      if (request.method !== "POST") return jr({ error: "not found" }, 404, cors);
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const b = (await request.json().catch(() => null)) || {};
      const id = clean(b.id, 80);
      if (!id) return jr({ error: "bad request" }, 400, cors);
      if (path === "edu_delete") {
        await env.TR_DB.prepare("DELETE FROM edu_lessons WHERE id = ?").bind(id).run();
        return jr({ ok: true, id }, 200, cors);
      }
      const topic = clean(b.topic, 120);
      const title = clean(b.title, MAX_TITLE);
      const lines = (Array.isArray(b.lines) ? b.lines : []).slice(0, 60)
        .map((l) => ({ w: l && l.w === "B" ? "B" : "A", t: String((l && l.t) || "").trim().slice(0, 1000) }))
        .filter((l) => l.t);
      if (!/^p-[abc][12]-/.test(topic) || !title || !lines.length) return jr({ error: "bad request" }, 400, cors);
      // انتشارِ دوباره در همان کارت جایش را عوض نمی‌کند؛ کارتِ دیگر → آخرِ آن کارت
      await env.TR_DB.prepare(
        "INSERT INTO edu_lessons (id, topic, title, context, lines, free, created) VALUES (?, ?, ?, ?, ?, ?, ?) " +
        "ON CONFLICT(id) DO UPDATE SET created = CASE WHEN edu_lessons.topic = excluded.topic THEN edu_lessons.created ELSE excluded.created END, " +
        "topic = excluded.topic, title = excluded.title, context = excluded.context, lines = excluded.lines, free = excluded.free"
      ).bind(id, topic, title, clean(b.context, 300), JSON.stringify(lines), b.free === true ? 1 : 0, now()).run();
      return jr({ ok: true, id }, 200, cors);
    }

    // ───────────── خواندن ─────────────
    if (request.method === "GET" && path === "caps") {
      const okAdmin = canShareVideo(env, sess);
      // email_known=false → توکنِ نشست ایمیل ندارد (توکنِ قدیمی)؛ اپ یک‌بار توکن را تازه می‌کند
      return jr({ video: okAdmin, text: okAdmin, share: okAdmin || !freeOnly, admin, email_known: !!sess.em }, 200, cors);
    }

    if (request.method === "GET" && path === "list") {
      // مواردی که مدیر قبلاً منتشر کرده، با اولین بازشدنِ صفحه‌ی اول توسطِ خودش اضافه می‌شوند
      if (admin && url.searchParams.get("home") === "1") await autoHome(env, me);
      const kind = url.searchParams.get("kind") || "";
      const lang = clean(url.searchParams.get("lang"), 8);
      const langs = clean(url.searchParams.get("langs"), 80).split(",").map((x) => clean(x, 8)).filter(Boolean).slice(0, 8);
      const levels = clean(url.searchParams.get("level"), 40).split(",").map((x) => x.trim().toUpperCase()).filter((x) => LEVELS.has(x));
      const category = clean(url.searchParams.get("category"), 24);
      const q = clean(url.searchParams.get("q"), 60);
      let order = SORTS[url.searchParams.get("sort")] || SORTS.popular;
      // 📌 «محبوب‌ترین/پیشنهادی»: ویدیوها/متن‌هایی که مدیر منتشر کرده (فقط او می‌تواند) بالای فهرست، جدیدترین اول
      if ((url.searchParams.get("sort") || "popular") === "popular") {
        order = "(CASE WHEN kind IN ('youtube','text') THEN 1 ELSE 0 END) DESC, " +
          "(CASE WHEN kind IN ('youtube','text') THEN created ELSE 0 END) DESC, " + order;
      }
      // 📌 سنجاقِ مدیر: بالای «محبوب‌ترین» و «جدیدترین» (تازه‌ترین سنجاق اول)
      const sortKey = url.searchParams.get("sort") || "popular";
      const PIN_FIRST = "(CASE WHEN pinned > 0 THEN 1 ELSE 0 END) DESC, pinned DESC, ";
      if (sortKey === "popular") order = PIN_FIRST + order;
      else if (sortKey === "new") order = PIN_FIRST + SORTS.new;
      // 🙈 فهرستِ «مخفی‌شده‌ها» فقط برای مدیر
      const hiddenView = admin && sortKey === "hidden";
      if (hiddenView) order = "created DESC";
      // ⭐ «پیشنهاد برای شما» (home=1): اول موردهای انتخابی‌ی مدیر به ترتیبِ او، بعد بقیه با ترتیبِ محبوب
      if (url.searchParams.get("home") === "1" && !hiddenView) {
        order = "(CASE WHEN home_rank > 0 THEN 0 ELSE 1 END), home_rank ASC, " + order;
      }
      // «before» نامِ قدیمیِ پارامتر است؛ حالا offset در ترتیبِ انتخابی است
      const offset = Math.min(
        Math.max(Number(url.searchParams.get("offset")) || Number(url.searchParams.get("before")) || 0, 0),
        MAX_OFFSET
      );
      const limit = Math.min(Math.max(Number(url.searchParams.get("limit")) || PAGE, 1), 50);
      const where = ["visibility = 'public'", "status = 'ok'", hiddenView ? "admin_hidden = 1" : "admin_hidden = 0"];
      const args = [];
      if (!admin) {
        // 🎯 رایگان: فقط انتخاب‌های مدیر با مخاطبِ «همه/رایگان»؛ Pro: مخاطبِ «همه/Pro»
        if (freeOnly) where.push("home_rank > 0 AND audience IN ('all','free')");
        else where.push("audience IN ('all','pro')");
      }
      // ردیفِ «داستان»ِ صفحه‌ی اول متن‌های مدیر را هم دارد (with_text=1)
      if (kind === "story" && url.searchParams.get("with_text") === "1") where.push("kind IN ('story','text')");
      else if (KINDS.has(kind)) { where.push("kind = ?"); args.push(kind); }
      if (lang) { where.push("lang = ?"); args.push(lang); }
      else if (langs.length) { where.push(`lang IN (${langs.map(() => "?").join(",")})`); args.push(...langs); }
      if (levels.length) { where.push(`level IN (${levels.map(() => "?").join(",")})`); args.push(...levels); }
      if (category) { where.push("category = ?"); args.push(category); }
      // «exclude_mine» بعد از کش (برای هر کاربر) اعمال می‌شود تا فهرست بینِ همه مشترک بماند
      const excl = url.searchParams.get("exclude_mine") === "1";
      if (q) {
        where.push("(title LIKE ? ESCAPE '\\' OR author LIKE ? ESCAPE '\\' OR body LIKE ? ESCAPE '\\')");
        const like = "%" + q.replace(/[\\%_]/g, (m) => "\\" + m) + "%";
        args.push(like, like, like);
      }
      const sqlLimit = limit + 1 + (excl ? 3 : 0); // حاشیه برای ردیف‌هایی که مالِ خودِ کاربرند
      const sql =
        `SELECT id, owner, client_id, kind, title, substr(body,1,2000) AS body, ${Q_COL}, lang, level, category, author, visibility, status, saves, views, created, updated, pinned, admin_hidden, home_rank, audience ` +
        `FROM community_items WHERE ${where.join(" AND ")} ORDER BY ${order} LIMIT ? OFFSET ?`;
      const fetchRows = async () => {
        const { results } = await env.TR_DB.prepare(sql).bind(...args, sqlLimit, offset).all();
        const rs = results || [];
        await attachYtStats(env, rs);
        return rs;
      };
      // مدیر و جست‌وجو کش نمی‌شوند (تغییرِ سنجاق/مخفی فوراً دیده شود)
      const cvRaw = url.searchParams.get("cv") || "";
      const cv = /^\d{1,16}$/.test(cvRaw) ? cvRaw : "";
      let rows = (admin || q) ? await fetchRows() : await cachedRows(JSON.stringify([sql, args, sqlLimit, offset]), fetchRows, cv);
      if (excl) rows = rows.filter((r) => r.owner !== me);
      const more = rows.length > limit;
      const items = rows.slice(0, limit).map((r) => card(r, me, admin));
      return jr({ items, next: more ? offset + limit : 0 }, 200, cors);
    }

    if (request.method === "GET" && path === "mine") {
      const { results } = await env.TR_DB.prepare(
        `SELECT id, owner, client_id, kind, title, substr(body,1,2000) AS body, ${Q_COL}, lang, level, category, author, visibility, status, saves, views, created, updated, pinned, admin_hidden, home_rank, audience ` +
        "FROM community_items WHERE owner = ? ORDER BY updated DESC LIMIT 300"
      ).bind(me).all();
      return jr({ items: (results || []).map((r) => card(r, me, admin)) }, 200, cors);
    }

    if (request.method === "GET" && path === "item") {
      const id = clean(url.searchParams.get("id"), 40);
      const r = await env.TR_DB.prepare("SELECT * FROM community_items WHERE id = ?").bind(id).first();
      const visible = r && ((r.visibility === "public" && r.status === "ok" && !(r.admin_hidden | 0)) || r.owner === me || admin);
      if (visible && !admin && r.owner !== me) {
        const aud = r.audience || "all";
        const okFor = aud !== "admin" && (freeOnly ? ((r.home_rank | 0) > 0 && aud !== "pro") : aud !== "free");
        if (!okFor) return jr({ error: "not found", code: "not_found" }, 404, cors);
      }
      if (!visible) return jr({ error: "not found", code: "not_found" }, 404, cors);
      // پیش‌دریافت برای کشِ گوشی بازدید حساب نمی‌شود
      if (r.owner !== me && url.searchParams.get("prefetch") !== "1") {
        await env.TR_DB.prepare("UPDATE community_items SET views = views + 1 WHERE id = ?").bind(id).run();
      }
      let body = {};
      try { body = JSON.parse(r.body); } catch { /* ignore */ }
      if (r.kind === "youtube") body = { ...body, url: ytCardUrl(r.body) };
      return jr({ item: { ...card(r, me, admin), body } }, 200, cors);
    }

    if (request.method !== "POST") return jr({ error: "method not allowed" }, 405, cors);
    let j = {};
    try { j = await request.json(); } catch { return jr({ error: "bad json" }, 400, cors); }
    if (path !== "save") { _memList.clear(); await bumpListVer(); } // هر نوشتن، کشِ فهرست (حافظه + Cache API) را تازه می‌کند

    // ───────────── 👑 ابزارِ مدیر ─────────────
    // POST admin_pin  { id, pin: true|false }   سنجاق/برداشتنِ سنجاق در «جدیدترین» و «محبوب‌ترین»
    // POST admin_hide { id, hide: true|false }  مخفی/آشکار کردن در صفحه‌ی اشتراک (محتوا برای صاحبش حذف نمی‌شود)
    // POST admin_home  { id, on }     انتخاب/برداشتنِ یک مورد برای «پیشنهاد برای شما» (آخرِ صفِ انتخاب‌ها)
    // POST admin_order { ids:[…] }    ترتیبِ جدیدِ موردهای صفحه‌ی اول (همه‌ی ids انتخاب می‌شوند، به همین ترتیب)
    // POST admin_audience { id, audience: "all"|"free"|"pro" }  مخاطبِ مورد: هر دو / فقط رایگان / فقط Pro
    // POST admin_edit { id, title, text? }  ویرایشِ عنوان و متنِ یک مورد (فقط مدیر) — همه همین نسخه را می‌بینند
    if (path === "admin_edit") {
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const id = clean(j.id, 40);
      const title = clean(j.title, MAX_TITLE);
      const r = await env.TR_DB.prepare("SELECT kind, body FROM community_items WHERE id = ?").bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      if (!title) return jr({ error: "bad request" }, 400, cors);
      let body = {};
      try { body = JSON.parse(r.body); } catch { /* ignore */ }
      const field = r.kind === "grammar" ? "markdown" : r.kind === "youtube" ? "" : "text";
      if (field && typeof j.text === "string" && j.text !== body[field]) {
        if (!j.text.trim()) return jr({ error: "empty" }, 400, cors);
        body[field] = j.text;
        delete body.translations; // ترجمه‌ی متنِ قبلی دیگر درست نیست
        delete body.score;
      }
      // پرسشِ گرامر: یادداشتِ «🧩» → اولین پرسشِ رشته؛ پرسشِ مستقیم از AI → خودِ جمله
      if (r.kind === "grammar" && typeof j.question === "string") {
        const q = j.question.trim().slice(0, 2000);
        if (/^[\s#*\u200B-\u200F\u2066-\u2069\uFEFF]*🧩/u.test(String(body.markdown || ""))) {
          const thread = Array.isArray(body.thread) ? body.thread : [];
          if (!q) thread.shift();
          else if (thread[0]) thread[0].question = q;
          else thread.push({ question: q, answer: "" });
          body.thread = thread;
        } else if (q) body.sentence = q;
      }
      const bodyStr = JSON.stringify(body);
      if (bodyStr.length > (r.kind === "grammar" ? MAX_GRAMMAR_BODY : MAX_BODY)) return jr({ error: "too large", code: "too_large" }, 413, cors);
      await env.TR_DB.prepare("UPDATE community_items SET title = ?, body = ?, updated = ? WHERE id = ?").bind(title, bodyStr, now(), id).run();
      return jr({ ok: true, id }, 200, cors);
    }
    if (path === "admin_audience") {
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const id = clean(j.id, 40);
      const aud = String(j.audience || "");
      if (!AUDIENCES.includes(aud)) return jr({ error: "bad request" }, 400, cors);
      const r = await env.TR_DB.prepare("SELECT id FROM community_items WHERE id = ?").bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      await env.TR_DB.prepare("UPDATE community_items SET audience = ? WHERE id = ?").bind(aud, id).run();
      return jr({ ok: true, id, audience: aud }, 200, cors);
    }
    if (path === "admin_home" || path === "admin_order") {
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      if (path === "admin_home") {
        const id = clean(j.id, 40);
        const r = await env.TR_DB.prepare("SELECT id FROM community_items WHERE id = ?").bind(id).first();
        if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
        let rank = 0;
        if (j.on === true) {
          const m = await env.TR_DB.prepare("SELECT COALESCE(MAX(home_rank), 0) AS m FROM community_items").first();
          rank = ((m && m.m) | 0) + 1;
        }
        await env.TR_DB.prepare("UPDATE community_items SET home_rank = ?, home_auto = 1 WHERE id = ?").bind(rank, id).run();
        return jr({ ok: true, id, home_rank: rank }, 200, cors);
      }
      const ids = (Array.isArray(j.ids) ? j.ids : []).map((x) => clean(x, 40)).filter(Boolean).slice(0, 50);
      if (!ids.length) return jr({ error: "bad request" }, 400, cors);
      await env.TR_DB.batch(ids.map((id, i) =>
        env.TR_DB.prepare("UPDATE community_items SET home_rank = ? WHERE id = ?").bind(i + 1, id)));
      return jr({ ok: true }, 200, cors);
    }
    // POST admin_delete { id }  حذفِ همیشگیِ هر موردِ اشتراکی (فقط مدیر؛ همان پاک‌سازیِ «delete» صاحبِ محتوا)
    if (path === "admin_delete") {
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const id = clean(j.id, 40);
      if (!id) return jr({ error: "bad request" }, 400, cors);
      const r = await env.TR_DB.prepare("SELECT id FROM community_items WHERE id = ?").bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      await env.TR_DB.batch([
        env.TR_DB.prepare("DELETE FROM community_items WHERE id = ?").bind(r.id),
        env.TR_DB.prepare("DELETE FROM community_saves WHERE item_id = ?").bind(r.id),
        env.TR_DB.prepare("DELETE FROM community_reports WHERE item_id = ?").bind(r.id),
      ]);
      return jr({ ok: true, id: r.id }, 200, cors);
    }
    if (path === "admin_pin" || path === "admin_hide") {
      if (!admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const id = clean(j.id, 40);
      const r = await env.TR_DB.prepare("SELECT id FROM community_items WHERE id = ?").bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      if (path === "admin_pin") {
        const pin = j.pin === true;
        await env.TR_DB.prepare("UPDATE community_items SET pinned = ? WHERE id = ?").bind(pin ? now() : 0, id).run();
        return jr({ ok: true, id, pinned: pin }, 200, cors);
      }
      const hide = j.hide === true;
      await env.TR_DB.prepare("UPDATE community_items SET admin_hidden = ?, pinned = CASE WHEN ? = 1 THEN 0 ELSE pinned END, home_rank = CASE WHEN ? = 1 THEN 0 ELSE home_rank END WHERE id = ?")
        .bind(hide ? 1 : 0, hide ? 1 : 0, hide ? 1 : 0, id).run();
      return jr({ ok: true, id, admin_hidden: hide }, 200, cors);
    }

    // ───────────── انتشار ─────────────
    if (path === "publish") {
      const kind = clean(j.kind, 12);
      const clientId = clean(j.client_id, 80);
      const title = clean(j.title, MAX_TITLE);
      if (!KINDS.has(kind) || !clientId || !title) return jr({ error: "bad request" }, 400, cors);
      if (!PUBLISH_KINDS.has(kind)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      // 🎬 ویدیو فقط توسطِ مدیرِ برنامه (ایمیلِ تأییدشده در نشست) — بقیه ۴۰۳
      if (kind === "youtube" && !canShareVideo(env, sess)) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      // 📝 متن فقط توسطِ مدیر
      if (kind === "text" && !admin) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      // 🌍 داستان و گرامر فقط توسطِ کاربرِ Pro/VIP یا مدیر — بقیه ۴۰۳
      if ((kind === "story" || kind === "grammar") && freeOnly && !canShareVideo(env, sess)) return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      const body = j.body && typeof j.body === "object" ? j.body : null;
      if (!body) return jr({ error: "bad body" }, 400, cors);
      const bodyStr = JSON.stringify(body);
      if (bodyStr.length > (kind === "grammar" ? MAX_GRAMMAR_BODY : MAX_BODY)) return jr({ error: "too large", code: "too_large" }, 413, cors);
      if (/\[\s*NOSHARE\s*\]/i.test(bodyStr)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      // (شرطِ نمره‌ی AI برای اشتراکِ داستان برداشته شد؛ تصمیم با خودِ کاربر است.)
      if (hasProfanity(title, body)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      if (kind === "youtube" && !validYoutube(clean(body.url, 500))) {
        return jr({ error: "bad youtube url", code: "bad_url" }, 400, cors);
      }
      if ((kind === "story" || kind === "text") && !clean(body.text, 10).length) return jr({ error: "empty" }, 400, cors);
      if (kind === "story" && wordCount(body.text, clean(j.lang, 8)) < Number(env.COMMUNITY_MIN_WORDS || DEFAULT_MIN_WORDS)) {
        return jr({ error: "too short", code: "too_short" }, 422, cors);
      }
      if (kind === "grammar" && clean(body.markdown, 40).length < 20) return jr({ error: "empty" }, 400, cors);

      const vis = j.visibility === "private" ? "private" : "public";
      const existing = await env.TR_DB.prepare(
        "SELECT id, kind, status, author FROM community_items WHERE owner = ? AND client_id = ?"
      ).bind(me, clientId).first();
      // 🔒 انتشار و ویرایشِ داستان فقط توسطِ مدیر (تغییرِ kind روی داستانِ موجود هم ممنوع است)
      if (!admin && (kind === "story" || kind === "grammar" || (existing && (existing.kind === "story" || existing.kind === "grammar")))) {
        return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      }

      if (!existing) {
        // 🔁 تشخیصِ تکراری: شروعِ متنِ داستان با یکی از داستان‌های موجود (هر کاربری) یکی باشد
        if (kind === "story") {
          const head = String(body.text || "").trim().slice(0, 120);
          if (head.length >= 20) {
            const frag = JSON.stringify(head).slice(1, -1).replace(/[\\%_]/g, (m) => "\\" + m);
            const dup = await env.TR_DB.prepare(
              "SELECT id FROM community_items WHERE kind = 'story' AND lang = ? " +
              "AND substr(body, 1, 400) LIKE ? ESCAPE '\\' LIMIT 1"
            ).bind(clean(j.lang, 8), '{"text":"' + frag + "%").first();
            if (dup) return jr({ error: "duplicate", code: "duplicate" }, 409, cors);
          }
        }
        // 🔁 گرامر: همان زبان + همان عنوان + شروعِ یکسانِ توضیح؛ ویدیو: همان لینک
        if (kind === "grammar") {
          const mdHead = String(body.markdown || "").trim().slice(0, 120);
          if (mdHead.length >= 20) {
            const frag = JSON.stringify(mdHead).slice(1, -1);
            const dup = await env.TR_DB.prepare(
              "SELECT id FROM community_items WHERE kind = 'grammar' AND lang = ? AND lower(title) = lower(?) AND instr(body, ?) > 0 LIMIT 1"
            ).bind(clean(j.lang, 8), title, frag).first();
            if (dup) return jr({ error: "duplicate", code: "duplicate" }, 409, cors);
          }
        }
        if (kind === "youtube") {
          const u = JSON.stringify(clean(body.url, 500)).slice(1, -1);
          const dup = await env.TR_DB.prepare(
            "SELECT id FROM community_items WHERE kind = 'youtube' AND instr(body, ?) > 0 LIMIT 1"
          ).bind(u).first();
          if (dup) return jr({ error: "duplicate", code: "duplicate" }, 409, cors);
        }
        // ضدِ اسپم: حداکثر ۳۰ انتشارِ تازه در ۲۴ ساعت برای هر کاربر
        const cnt = await env.TR_DB.prepare(
          "SELECT COUNT(*) AS n FROM community_items WHERE owner = ? AND created > ?"
        ).bind(me, now() - DAY_S).first();
        if ((cnt && cnt.n) >= Number(env.COMMUNITY_DAILY_PUBLISH || 30)) {
          return jr({ error: "too many", code: "rate_limited" }, 429, cors);
        }
      }
      // 📚 سقفِ روزانه‌ی گرامر (کاربر دکمه را زده؛ پس خطای صریح می‌گیرد)
      if (!existing && kind === "grammar") {
        const gc = await env.TR_DB.prepare(
          "SELECT COUNT(*) AS n FROM community_items WHERE owner = ? AND kind = 'grammar' AND created > ?"
        ).bind(me, now() - DAY_S).first();
        if ((gc && gc.n) >= Number(env.COMMUNITY_DAILY_GRAMMAR || DEFAULT_DAILY_GRAMMAR)) {
          return jr({ error: "too many", code: "rate_limited" }, 429, cors);
        }
      }
      // 🌍 سقفِ روزانه‌ی انتشارِ عمومی: بیشتر از سقف منتشر/ذخیره نمی‌شود (داستان در گوشیِ کاربر می‌ماند)
      if (!existing && vis === "public" && kind === "story") {
        const pub = await env.TR_DB.prepare(
          "SELECT COUNT(*) AS n FROM community_items WHERE owner = ? AND kind = 'story' AND visibility = 'public' AND created > ?"
        ).bind(me, now() - DAY_S).first();
        if ((pub && pub.n) >= Number(env.COMMUNITY_DAILY_PUBLIC || DEFAULT_DAILY_PUBLIC)) {
          return jr({ ok: true, id: "", visibility: "private", status: "ok", capped: true }, 200, cors);
        }
      }
      const t = now();
      const lang = clean(j.lang, 8);
      const lv = clean(j.level, 4).toUpperCase();
      const level = LEVELS.has(lv) ? lv : "";
      const cat = clean(j.category, 24);
      const category = /^[A-Za-z0-9:_\-\u0600-\u06FF ]*$/.test(cat) ? cat : "";
      // 🕶 ویدیو: نام/مشخصاتِ منتشرکننده هیچ‌جا ذخیره نمی‌شود
      // 🎭 مدیر: داستان/گرامر با نامِ تصادفی منتشر می‌شود؛ بقیه مثل قبل
      const penName = admin && (kind === "story" || kind === "grammar" || kind === "text");
      let author = kind === "youtube" ? "" : (penName ? randomPenName() : authorOf(sess, j.author));
      // 👥 مخاطب: فقط مدیر تعیین می‌کند. انتشارِ تازه‌ی مدیر بدونِ انتخاب → «فقط مدیر» (خودکار عمومی نمی‌شود)
      const aud = !admin ? "" : AUDIENCES.includes(j.audience) ? j.audience : existing ? "" : "admin";
      // مخاطب ثبت می‌شود و مورد اولِ «پیشنهاد برای شما» می‌نشیند (برای هر چهار نوع یکسان)
      const applyAudience = async (itemId) => {
        if (!aud) return;
        await env.TR_DB.batch([
          env.TR_DB.prepare("UPDATE community_items SET home_rank = home_rank + 1 WHERE home_rank > 0"),
          env.TR_DB.prepare("UPDATE community_items SET audience = ?, home_rank = 1, home_auto = 1 WHERE id = ?").bind(aud, itemId),
        ]);
      };
      if (existing) {
        if (penName && existing.author) author = existing.author; // به‌روزرسانی: همان نامِ قبلی می‌ماند
        await env.TR_DB.prepare(
          "UPDATE community_items SET kind=?, title=?, body=?, lang=?, level=?, category=?, author=?, visibility=?, updated=? WHERE id=?"
        ).bind(kind, title, bodyStr, lang, level, category, author, vis, t, existing.id).run();
        await applyAudience(existing.id);
        if (admin) await autoHome(env, me);
        return jr({ ok: true, id: existing.id, audience: aud, visibility: vis, status: existing.status }, 200, cors);
      }
      const id = newId();
      await env.TR_DB.prepare(
        "INSERT INTO community_items (id, owner, client_id, kind, title, body, lang, level, category, author, visibility, status, created, updated, audience) " +
        "VALUES (?,?,?,?,?,?,?,?,?,?,?, 'ok', ?, ?, ?)"
      ).bind(id, me, clientId, kind, title, bodyStr, lang, level, category, author, vis, t, t, aud || "all").run();
      await applyAudience(id);
      if (admin) await autoHome(env, me);
      return jr({ ok: true, id, audience: aud, visibility: vis, status: "ok" }, 200, cors);
    }

    // ───────────── عمومی/خصوصی / لغو ─────────────
    if (path === "visibility" || path === "delete") {
      const id = clean(j.id, 40);
      const cid = clean(j.client_id, 80);
      if (!id && !cid) return jr({ error: "bad request" }, 400, cors);
      const r = id
        ? await env.TR_DB.prepare("SELECT id, kind, visibility, status FROM community_items WHERE id = ? AND owner = ?").bind(id, me).first()
        : await env.TR_DB.prepare("SELECT id, kind, visibility, status FROM community_items WHERE client_id = ? AND owner = ?").bind(cid, me).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      // 🔒 داستانِ عمومی را فقط مدیر تغییر/حذف می‌کند؛ هیچ کاربرِ دیگری داستان را عمومی نمی‌کند
      if (!admin && r.kind === "story" && (r.visibility === "public" || (path === "visibility" && j.visibility === "public"))) {
        return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      }
      // 🔒 گرامر را هم فقط مدیر عمومی می‌کند (لغو/حذفِ موردِ خودِ کاربر آزاد است)
      if (!admin && r.kind === "grammar" && path === "visibility" && j.visibility === "public") {
        return jr({ error: "forbidden", code: "not_allowed" }, 403, cors);
      }
      if (path === "delete") {
        await env.TR_DB.batch([
          env.TR_DB.prepare("DELETE FROM community_items WHERE id = ?").bind(r.id),
          env.TR_DB.prepare("DELETE FROM community_saves WHERE item_id = ?").bind(r.id),
          env.TR_DB.prepare("DELETE FROM community_reports WHERE item_id = ?").bind(r.id),
        ]);
        return jr({ ok: true }, 200, cors);
      }
      const vis = j.visibility === "public" ? "public" : "private";
      await env.TR_DB.prepare("UPDATE community_items SET visibility = ?, updated = ? WHERE id = ?")
        .bind(vis, now(), r.id).run();
      return jr({ ok: true, id: r.id, visibility: vis, status: r.status }, 200, cors);
    }

    // ───────────── ذخیره (فقط شمارنده) ─────────────
    if (path === "save") {
      const id = clean(j.id, 40);
      const r = await env.TR_DB.prepare(
        "SELECT id, owner FROM community_items WHERE id = ? AND visibility='public' AND status='ok' AND admin_hidden = 0"
      ).bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      if (r.owner !== me) {
        const ins = await env.TR_DB.prepare(
          "INSERT OR IGNORE INTO community_saves (item_id, user_id, ts) VALUES (?,?,?)"
        ).bind(id, me, now()).run();
        if (ins && ins.meta && ins.meta.changes > 0) {
          await env.TR_DB.prepare("UPDATE community_items SET saves = saves + 1 WHERE id = ?").bind(id).run();
        }
      }
      return jr({ ok: true }, 200, cors);
    }

    // ───────────── گزارش ─────────────
    if (path === "report") {
      const id = clean(j.id, 40);
      const reason = REASONS.has(j.reason) ? j.reason : "other";
      const note = clean(j.note, 300);
      const r = await env.TR_DB.prepare("SELECT id, owner FROM community_items WHERE id = ?").bind(id).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
      if (r.owner === me) return jr({ error: "own item", code: "own_item" }, 400, cors);
      // 🧾 سابقه‌ی گزارش‌ها هیچ‌وقت پاک نمی‌شود. شمارنده‌ی «reports» در خودِ مورد نگه داشته می‌شود (نه COUNT(*) از
      // کلِ سابقه)، پس بعد از بازگرداندنِ دستی (reports=0) گزارش‌های قبلی دوباره مخفی‌اش نمی‌کنند؛ فقط
      // گزارشِ «تازه» از کاربرِ «جدید» یکی به شمارنده اضافه می‌کند.
      const ins = await env.TR_DB.prepare(
        "INSERT OR IGNORE INTO community_reports (item_id, user_id, reason, note, ts) VALUES (?,?,?,?,?)"
      ).bind(id, me, reason, note, now()).run();
      if (ins && ins.meta && ins.meta.changes > 0) {
        const limit = Math.max(1, Number(env.COMMUNITY_REPORT_HIDE || 3));
        // سمتِ راستِ UPDATE مقدارِ «قبلی» را می‌بیند؛ پس شرطِ مخفی‌شدن با reports + 1 سنجیده می‌شود
        const after = await env.TR_DB.prepare(
          "UPDATE community_items SET reports = reports + 1, status = CASE WHEN reports + 1 >= ? THEN 'hidden' ELSE status END WHERE id = ? RETURNING status"
        ).bind(limit, id).first();
        if (after && after.status === "hidden") await bumpContentVer(env);
      } else {
        // همین کاربر قبلاً گزارش داده: فقط دلیل/یادداشت/زمانِ گزارشش تازه می‌شود؛ شمارنده تغییر نمی‌کند
        await env.TR_DB.prepare(
          "UPDATE community_reports SET reason = ?, note = ?, ts = ? WHERE item_id = ? AND user_id = ?"
        ).bind(reason, note, now(), id, me).run();
      }
      return jr({ ok: true }, 200, cors);
    }

    return jr({ error: "not found" }, 404, cors);
  } catch (e) {
    console.error("[community]", e && e.message);
    return jr({ error: "server error", code: "server_error" }, 500, cors);
  }
}
