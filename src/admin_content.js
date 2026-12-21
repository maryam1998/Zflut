// مرحله ۳ پنل: داستان‌ها، محتوای اشتراکی، لغات، مکالمات. فقط SELECT.
import { FREE_WORDS } from "./admin_free_words.js";

const SIZE = 30;
const all = async (env, sql, ...a) => {
  try { return { rows: (await env.TR_DB.prepare(sql).bind(...a).all()).results || [] }; }
  catch (e) { console.log("admin content", String(e)); return { rows: [], err: "جدول در دسترس نیست" }; }
};
const P = (u, k) => (u.searchParams.get(k) || "").trim().slice(0, 100);
const json = (s) => { try { return JSON.parse(s); } catch { return null; } };
const page = (u, list) => {
  const p = Math.max(1, parseInt(P(u, "page"), 10) || 1);
  return { page: p, size: SIZE, total: list.length, rows: list.slice((p - 1) * SIZE, p * SIZE) };
};
const uniq = (a) => [...new Set(a.filter(Boolean))].sort();
const has = (q, ...v) => !q || v.some((x) => String(x || "").toLowerCase().includes(q.toLowerCase()));

// kind="story" برای صفحه‌ی داستان‌ها؛ در غیر این صورت همه‌ی انواع
export async function community(env, url, emails, story) {
  const where = [], args = [];
  const add = (c, v) => { where.push(c); args.push(v); };
  if (story) add("kind = ?", "story"); else if (P(url, "kind")) add("kind = ?", P(url, "kind"));
  if (P(url, "lang")) add("lang = ?", P(url, "lang"));
  if (P(url, "level")) add("level = ?", P(url, "level"));
  const q = P(url, "q");
  if (q) {
    const like = "%" + q.replace(/[\\%_]/g, "\\$&") + "%";
    where.push("(title LIKE ? ESCAPE '\\' OR author LIKE ? ESCAPE '\\')"); args.push(like, like);
  }
  const w = where.length ? " WHERE " + where.join(" AND ") : "";
  const p = Math.max(1, parseInt(P(url, "page"), 10) || 1);
  const count = await all(env, "SELECT COUNT(*) AS n FROM community_items" + w, ...args);
  if (count.err) return { available: false, reason: count.err };
  const list = await all(env, "SELECT * FROM community_items" + w + " ORDER BY created DESC LIMIT ? OFFSET ?", ...args, SIZE, (p - 1) * SIZE);
  const base = story ? " WHERE kind = 'story'" : "";
  const opt = async (c) => (await all(env, `SELECT DISTINCT ${c} AS v FROM community_items${base}`)).rows.map((r) => r.v).filter(Boolean).sort();
  return {
    available: true, page: p, size: SIZE, total: count.rows[0].n,
    langs: await opt("lang"), levels: await opt("level"), kinds: story ? [] : await opt("kind"),
    rows: list.rows.map(({ body, ...r }) => ({ ...r, email: emails.get(r.owner) || "" })),
  };
}

export async function communityItem(env, url, emails) {
  const r = (await all(env, "SELECT * FROM community_items WHERE id = ?", P(url, "id"))).rows[0];
  if (!r) return { error: "not_found" };
  return { ...r, body: json(r.body) ?? r.body, email: emails.get(r.owner) || "" };
}

// لغات و مکالماتِ D1 (محتوای seed‌شده). کش ۵ دقیقه‌ای به‌ازای هر دیتابیس.
const cache = new WeakMap();
async function cached(env, key, build) {
  let c = cache.get(env.TR_DB);
  if (!c) cache.set(env.TR_DB, (c = {}));
  if (!c[key] || Date.now() - c[key].t > 300000) c[key] = { t: Date.now(), v: await build() };
  return c[key].v;
}

// لغات: فیلتر و صفحه‌بندی داخل D1 انجام می‌شود (json_each)؛ Worker فقط ۳۰ ردیف را parse می‌کند.
async function wordSource(env) {
  const t = await all(env, "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('paid_words','paid_blob')");
  const have = new Set(t.rows.map((r) => r.name));
  const parts = [`SELECT json_extract(j.value,'$.list') AS list, j.value AS v, json_extract(j.value,'$.category') AS category FROM json_each(?1) j`];
  if (have.has("paid_words")) parts.push(`SELECT p.list, j.value, json_extract(j.value,'$.category') FROM paid_words p, json_each(CASE WHEN json_valid(p.data) THEN p.data ELSE '[]' END) j`);
  if (have.has("paid_blob")) parts.push(`SELECT b.key, j.value, COALESCE(json_extract(j.value,'$.category'), json_extract(t.value,'$.fa'), json_extract(t.value,'$.en'))
    FROM (SELECT key, group_concat(data,'') AS data FROM (SELECT key, data FROM paid_blob WHERE key GLOB 'primary-[a-c][12]' ORDER BY key, chunk) GROUP BY key) b,
    json_each(CASE WHEN json_valid(b.data) THEN b.data ELSE '{}' END, '$.topics') t, json_each(t.value, '$.words') j`);
  return { cte: `WITH w AS (${parts.join(" UNION ALL ")}) `, missing: ["paid_words", "paid_blob"].filter((n) => !have.has(n)) };
}

export async function words(env, url) {
  const { cte, missing } = await wordSource(env);
  const q = P(url, "q"), list = P(url, "list"), cat = P(url, "category"), level = P(url, "level");
  const p = Math.max(1, parseInt(P(url, "page"), 10) || 1);
  // instr به‌جای LIKE: D1 الگوی LIKE بلندتر از ۵۰ بایت را نمی‌پذیرد
  const where = ` FROM w WHERE (?2 = '' OR list = ?2) AND (?3 = '' OR category = ?3) AND (?4 = '' OR json_extract(v,'$.level') = ?4)
    AND (?5 = '' OR instr(lower(json_extract(v,'$.en')), lower(?5)) > 0 OR instr(lower(json_extract(v,'$.fa')), lower(?5)) > 0)`;
  const args = [FREE_WORDS, list, cat, level, q];
  const found = await all(env, cte + "SELECT list, v, category" + where + " ORDER BY list, json_extract(v,'$.id') LIMIT ?6 OFFSET ?7", ...args, SIZE, (p - 1) * SIZE);
  if (found.err) return { available: false, reason: "خواندن لغات ممکن نشد" };
  const count = await all(env, cte + "SELECT COUNT(*) AS n" + where, ...args);
  const col = async (sql, ...a) => (await all(env, cte + sql, FREE_WORDS, ...a)).rows.map((r) => r.x).filter(Boolean).sort();
  const facets = await cached(env, "words", async () => ({
    lists: await col("SELECT DISTINCT list AS x FROM w"),
    levels: await col("SELECT DISTINCT json_extract(v,'$.level') AS x FROM w"),
  }));
  const categories = await cached(env, "cat:" + list, () => col("SELECT DISTINCT category AS x FROM w WHERE (?2 = '' OR list = ?2)", list));
  return {
    missing, ...facets, categories, page: p, size: SIZE, total: count.rows[0]?.n || 0,
    rows: found.rows.map((r) => ({ ...json(r.v), list: r.list, category: r.category })),
  };
}

const sentences = (d) => (d?.scenarios || []).reduce((n, s) => n + (s.speakerA?.length || 0) + (s.speakerB?.length || 0), 0);
async function loadConvs(env) {
  const r = await all(env, "SELECT id, kind, idx, topic, data FROM paid_conv_topics ORDER BY kind, idx");
  return {
    missing: r.err ? ["paid_conv_topics"] : [],
    out: r.rows.map((x) => {
      const d = json(x.data);
      const levels = uniq((d?.scenarios || []).flatMap((s) => [...(s.speakerA || []), ...(s.speakerB || [])].map((l) => l.level)));
      return { id: x.id, kind: x.kind, title: x.topic, levels, scenarios: d?.scenarios?.length || 0, sentences: d ? sentences(d) : null };
    }),
  };
}

export async function conversations(env, url) {
  const { out, missing } = await cached(env, "convs", () => loadConvs(env));
  const q = P(url, "q"), kind = P(url, "kind"), level = P(url, "level");
  const f = out.filter((c) => (!kind || c.kind === kind) && (!level || c.levels.includes(level)) && has(q, c.title));
  return { missing, kinds: uniq(out.map((c) => c.kind)), levels: uniq(out.flatMap((c) => c.levels)), ...page(url, f) };
}

export async function conversation(env, url) {
  const r = (await all(env, "SELECT id, kind, topic, data FROM paid_conv_topics WHERE id = ?", P(url, "id"))).rows[0];
  const d = r && json(r.data);
  return d ? { id: r.id, kind: r.kind, title: r.topic, scenarios: d.scenarios || [] } : { error: "not_found" };
}
