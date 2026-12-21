// مرحله ۳ پنل: داستان‌ها، محتوای اشتراکی، لغات، مکالمات. فقط SELECT.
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

async function loadWords(env) {
  const out = [], missing = [];
  const a = await all(env, "SELECT list, data FROM paid_words ORDER BY list, chunk");
  if (a.err) missing.push("paid_words");
  for (const r of a.rows) for (const w of json(r.data) || []) out.push({ ...w, list: r.list });
  const b = await all(env, "SELECT key, data FROM paid_blob ORDER BY key, chunk");
  if (b.err) missing.push("paid_blob");
  const blobs = {};
  for (const r of b.rows) blobs[r.key] = (blobs[r.key] || "") + r.data;
  for (const [key, text] of Object.entries(blobs)) {
    if (!/^primary-[a-c][12]$/.test(key)) continue; // بقیه تمرین‌اند، نه لغت
    for (const t of json(text)?.topics || []) for (const w of t.words || []) out.push({ ...w, list: key, category: w.category || t.fa || t.en });
  }
  return { out, missing };
}

export async function words(env, url) {
  const { out, missing } = await cached(env, "words", () => loadWords(env));
  const q = P(url, "q"), list = P(url, "list"), cat = P(url, "category"), level = P(url, "level");
  const inList = out.filter((w) => !list || w.list === list);
  const f = inList.filter((w) => (!cat || w.category === cat) && (!level || w.level === level) && has(q, w.en, w.fa));
  return { missing, lists: uniq(out.map((w) => w.list)), categories: uniq(inList.map((w) => w.category)), levels: uniq(out.map((w) => w.level)), ...page(url, f) };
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
