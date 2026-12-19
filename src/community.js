// ---------------------------------------------------------------------------
// 🌍 /api/community/* — «محتوای اشتراکیِ کاربران»
//
// ⚠️ هیچ‌کدام از این مسیرها AI صدا نمی‌زنند و هیچ اعتبار/سهمیه‌ی AI مصرف نمی‌کنند.
//    (قبل از authGate/featureGate/usage در index.js سوار شده؛ فقط توکنِ نشست چک می‌شود.)
//    دیدن / جست‌وجو / ذخیره‌ی محتوای دیگران = فقط خواندنِ D1.
//
//   GET  /api/community/list?kind=&lang=&q=&before=&limit=   → { items:[card…], next }
//   GET  /api/community/item?id=                              → { item:{…, body} }
//   GET  /api/community/mine                                  → { items:[card…] }   (همه‌ی منتشرشده‌های خودم؛ عمومی/خصوصی)
//   POST /api/community/publish    { client_id, kind, title, body, lang, level, author, visibility? }
//   POST /api/community/visibility { id | client_id, visibility: "public" | "private" }   (لغوِ انتشار = private)
//   POST /api/community/delete     { id | client_id }
//   POST /api/community/save       { id }       (فقط شمارنده؛ خودِ ذخیره در کتابخانه‌ی گوشی است)
//   POST /api/community/report     { id, reason, note? }
//
// kind: story | grammar | youtube | text   (انتشارِ جدید فقط story؛ بقیه‌ی قدیمی فقط خوانده می‌شوند)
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
// ---------------------------------------------------------------------------

import { verifySessionToken } from "./auth.js";

const KINDS = new Set(["story", "grammar", "youtube", "text"]);
// فقط این نوع‌ها را می‌شود منتشر کرد (ویدیو/متن دیگر قابلِ اشتراک نیستند؛ قدیمی‌ها در D1 می‌مانند)
const PUBLISH_KINDS = new Set(["story"]);
const DEFAULT_MIN_WORDS = 300;       // حداقل طولِ داستان برای انتشار (COMMUNITY_MIN_WORDS)
const DEFAULT_MIN_SCORE = 7;         // حداقل نمره‌ی AI برای انتشار (COMMUNITY_MIN_SCORE)
const DEFAULT_DAILY_PUBLIC = 3;      // سقفِ داستانِ عمومیِ خودکار در ۲۴ ساعت برای هر کاربر (COMMUNITY_DAILY_PUBLIC)
const MAX_OFFSET = 5000;
const MAX_TITLE = 200;
const MAX_BODY = 250000;     // کاراکتر (متن + ترجمه‌ها به‌صورت JSON)
const MAX_AUTHOR = 40;
const PAGE = 20;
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
        "kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, lang TEXT, level TEXT, author TEXT, " +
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
  })().catch((e) => { _ready = null; throw e; });
  return _ready;
}

const now = () => Math.floor(Date.now() / 1000);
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

function card(r, me) {
  let preview = "";
  try {
    const b = JSON.parse(r.body || "{}");
    preview = clean(b.text || b.markdown || b.url || "", 240);
  } catch { /* ignore */ }
  return {
    id: r.id, kind: r.kind, title: r.title, lang: r.lang || "", level: r.level || "",
    author: r.author || "", saves: r.saves | 0, views: r.views | 0, created: r.created,
    preview, mine: r.owner === me,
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
  const parts = [title, body && body.text];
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

export async function handleCommunity(request, env, url, cors) {
  const sess = await verifySessionToken(env, request.headers.get("X-App-Token"));
  if (!sess) return jr({ error: "login required" }, 401, cors);
  if (!env.TR_DB) return jr({ error: "store unavailable", code: "not_ready" }, 503, cors);
  const me = String(sess.sub);
  const path = url.pathname.replace(/^\/api\/community\//, "");

  try {
    await ensureTables(env);

    // ───────────── خواندن ─────────────
    if (request.method === "GET" && path === "list") {
      const kind = url.searchParams.get("kind") || "";
      const lang = clean(url.searchParams.get("lang"), 8);
      const q = clean(url.searchParams.get("q"), 60);
      // «before» نامِ قدیمیِ پارامتر است؛ حالا offset در ترتیبِ جدید (saves+views) است
      const offset = Math.min(
        Math.max(Number(url.searchParams.get("offset")) || Number(url.searchParams.get("before")) || 0, 0),
        MAX_OFFSET
      );
      const limit = Math.min(Math.max(Number(url.searchParams.get("limit")) || PAGE, 1), 50);
      const where = ["visibility = 'public'", "status = 'ok'"];
      const args = [];
      if (KINDS.has(kind)) { where.push("kind = ?"); args.push(kind); }
      if (lang) { where.push("lang = ?"); args.push(lang); }
      if (q) {
        where.push("(title LIKE ? ESCAPE '\\' OR author LIKE ? ESCAPE '\\' OR body LIKE ? ESCAPE '\\')");
        const like = "%" + q.replace(/[\\%_]/g, (m) => "\\" + m) + "%";
        args.push(like, like, like);
      }
      const { results } = await env.TR_DB.prepare(
        `SELECT id, owner, client_id, kind, title, substr(body,1,2000) AS body, lang, level, author, visibility, status, saves, views, created ` +
        `FROM community_items WHERE ${where.join(" AND ")} ORDER BY (saves + views) DESC, created DESC LIMIT ? OFFSET ?`
      ).bind(...args, limit + 1, offset).all();
      const rows = results || [];
      const more = rows.length > limit;
      const items = rows.slice(0, limit).map((r) => card(r, me));
      return jr({ items, next: more ? offset + limit : 0 }, 200, cors);
    }

    if (request.method === "GET" && path === "mine") {
      const { results } = await env.TR_DB.prepare(
        "SELECT id, owner, client_id, kind, title, substr(body,1,2000) AS body, lang, level, author, visibility, status, saves, views, created " +
        "FROM community_items WHERE owner = ? ORDER BY updated DESC LIMIT 300"
      ).bind(me).all();
      return jr({ items: (results || []).map((r) => card(r, me)) }, 200, cors);
    }

    if (request.method === "GET" && path === "item") {
      const id = clean(url.searchParams.get("id"), 40);
      const r = await env.TR_DB.prepare("SELECT * FROM community_items WHERE id = ?").bind(id).first();
      const visible = r && ((r.visibility === "public" && r.status === "ok") || r.owner === me);
      if (!visible) return jr({ error: "not found", code: "not_found" }, 404, cors);
      if (r.owner !== me) {
        await env.TR_DB.prepare("UPDATE community_items SET views = views + 1 WHERE id = ?").bind(id).run();
      }
      let body = {};
      try { body = JSON.parse(r.body); } catch { /* ignore */ }
      return jr({ item: { ...card(r, me), body } }, 200, cors);
    }

    if (request.method !== "POST") return jr({ error: "method not allowed" }, 405, cors);
    let j = {};
    try { j = await request.json(); } catch { return jr({ error: "bad json" }, 400, cors); }

    // ───────────── انتشار ─────────────
    if (path === "publish") {
      const kind = clean(j.kind, 12);
      const clientId = clean(j.client_id, 80);
      const title = clean(j.title, MAX_TITLE);
      if (!KINDS.has(kind) || !clientId || !title) return jr({ error: "bad request" }, 400, cors);
      if (!PUBLISH_KINDS.has(kind)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      const body = j.body && typeof j.body === "object" ? j.body : null;
      if (!body) return jr({ error: "bad body" }, 400, cors);
      const bodyStr = JSON.stringify(body);
      if (bodyStr.length > MAX_BODY) return jr({ error: "too large", code: "too_large" }, 413, cors);
      if (/\[\s*NOSHARE\s*\]/i.test(bodyStr)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      if (kind === "story") {
        const score = Number(body.score);
        const minScore = Number(env.COMMUNITY_MIN_SCORE || DEFAULT_MIN_SCORE);
        if (!(score >= minScore && score <= 10)) return jr({ error: "low score", code: "low_score" }, 422, cors);
      }
      if (hasProfanity(title, body)) return jr({ error: "not shareable", code: "not_shareable" }, 422, cors);
      if (kind === "youtube" && !validYoutube(clean(body.url, 500))) {
        return jr({ error: "bad youtube url", code: "bad_url" }, 400, cors);
      }
      if ((kind === "story" || kind === "text") && !clean(body.text, 10).length) return jr({ error: "empty" }, 400, cors);
      if (kind === "story" && wordCount(body.text, clean(j.lang, 8)) < Number(env.COMMUNITY_MIN_WORDS || DEFAULT_MIN_WORDS)) {
        return jr({ error: "too short", code: "too_short" }, 422, cors);
      }
      if (kind === "grammar" && !clean(body.markdown, 10).length) return jr({ error: "empty" }, 400, cors);

      const vis = j.visibility === "private" ? "private" : "public";
      const existing = await env.TR_DB.prepare(
        "SELECT id, status FROM community_items WHERE owner = ? AND client_id = ?"
      ).bind(me, clientId).first();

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
        // ضدِ اسپم: حداکثر ۳۰ انتشارِ تازه در ۲۴ ساعت برای هر کاربر
        const cnt = await env.TR_DB.prepare(
          "SELECT COUNT(*) AS n FROM community_items WHERE owner = ? AND created > ?"
        ).bind(me, now() - DAY_S).first();
        if ((cnt && cnt.n) >= Number(env.COMMUNITY_DAILY_PUBLISH || 30)) {
          return jr({ error: "too many", code: "rate_limited" }, 429, cors);
        }
      }
      // 🌍 سقفِ روزانه‌ی انتشارِ عمومی: بیشتر از سقف منتشر/ذخیره نمی‌شود (داستان در گوشیِ کاربر می‌ماند)
      if (!existing && vis === "public") {
        const pub = await env.TR_DB.prepare(
          "SELECT COUNT(*) AS n FROM community_items WHERE owner = ? AND kind = 'story' AND visibility = 'public' AND created > ?"
        ).bind(me, now() - DAY_S).first();
        if ((pub && pub.n) >= Number(env.COMMUNITY_DAILY_PUBLIC || DEFAULT_DAILY_PUBLIC)) {
          return jr({ ok: true, id: "", visibility: "private", status: "ok", capped: true }, 200, cors);
        }
      }
      const t = now();
      const lang = clean(j.lang, 8);
      const level = clean(j.level, 4);
      const author = authorOf(sess, j.author);
      if (existing) {
        await env.TR_DB.prepare(
          "UPDATE community_items SET kind=?, title=?, body=?, lang=?, level=?, author=?, visibility=?, updated=? WHERE id=?"
        ).bind(kind, title, bodyStr, lang, level, author, vis, t, existing.id).run();
        return jr({ ok: true, id: existing.id, visibility: vis, status: existing.status }, 200, cors);
      }
      const id = newId();
      await env.TR_DB.prepare(
        "INSERT INTO community_items (id, owner, client_id, kind, title, body, lang, level, author, visibility, status, created, updated) " +
        "VALUES (?,?,?,?,?,?,?,?,?,?, 'ok', ?, ?)"
      ).bind(id, me, clientId, kind, title, bodyStr, lang, level, author, vis, t, t).run();
      return jr({ ok: true, id, visibility: vis, status: "ok" }, 200, cors);
    }

    // ───────────── عمومی/خصوصی / لغو ─────────────
    if (path === "visibility" || path === "delete") {
      const id = clean(j.id, 40);
      const cid = clean(j.client_id, 80);
      if (!id && !cid) return jr({ error: "bad request" }, 400, cors);
      const r = id
        ? await env.TR_DB.prepare("SELECT id, status FROM community_items WHERE id = ? AND owner = ?").bind(id, me).first()
        : await env.TR_DB.prepare("SELECT id, status FROM community_items WHERE client_id = ? AND owner = ?").bind(cid, me).first();
      if (!r) return jr({ error: "not found", code: "not_found" }, 404, cors);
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
        "SELECT id, owner FROM community_items WHERE id = ? AND visibility='public' AND status='ok'"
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
      await env.TR_DB.prepare(
        "INSERT OR REPLACE INTO community_reports (item_id, user_id, reason, note, ts) VALUES (?,?,?,?,?)"
      ).bind(id, me, reason, note, now()).run();
      const c = await env.TR_DB.prepare("SELECT COUNT(*) AS n FROM community_reports WHERE item_id = ?").bind(id).first();
      const n = (c && c.n) | 0;
      const limit = Math.max(1, Number(env.COMMUNITY_REPORT_HIDE || 3));
      await env.TR_DB.prepare(
        "UPDATE community_items SET reports = ?, status = CASE WHEN ? >= ? THEN 'hidden' ELSE status END WHERE id = ?"
      ).bind(n, n, limit, id).run();
      return jr({ ok: true }, 200, cors);
    }

    return jr({ error: "not found" }, 404, cors);
  } catch (e) {
    console.error("[community]", e && e.message);
    return jr({ error: "server error", code: "server_error" }, 500, cors);
  }
}
