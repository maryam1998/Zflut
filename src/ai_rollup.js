// 📦 جدولِ تجمیعیِ آمار AI (ai_rollup) + پاک‌سازیِ امنِ لاگِ ریز. هیچ متن/محتوایی ذخیره نمی‌شود.
//  • Trigger: هر ردیفِ ai_request_log در همان تراکنشِ INSERT جمع زده می‌شود (کوئریِ اضافه ندارد).
//  • p_* = سهمِ ردیف‌های حذف‌شده؛ همیشه باید: تجمیعی − p = جمعِ لاگِ موجود.
const DAY_MS = 86400000;
const OK_DAYS = 7, FAIL_DAYS = 30;
const CHUNK = 1000, ROUNDS = 10; // حداکثر ۱۰هزار ردیف در هر اجرا

const KEY = "day,user_id,email,feature,provider,model,cached,ok";
const MATCH = KEY.split(",").map((c) => `${c}=OLD.${c}`).join(" AND ");
const ADD = ["n", "in_tok", "out_tok", "cost_micro", "ms_sum", "ms_n"].map((c) => `${c}=${c}+excluded.${c}`).join(",") +
  ",min_ts=MIN(min_ts,excluded.min_ts)";
const INS = `INSERT INTO ai_rollup (${KEY},n,in_tok,out_tok,cost_micro,ms_sum,ms_n,min_ts) `;

export async function setupRollup(env) {
  const db = env.TR_DB, q = (s) => db.prepare(s);
  await q("CREATE TABLE IF NOT EXISTS ai_stats_meta (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();
  if (await q("SELECT v FROM ai_stats_meta WHERE k='rollup_v1'").first()) return;
  const num = "INTEGER NOT NULL DEFAULT 0";
  // یک تراکنش: انتقالِ اطلاعاتِ موجود + ساختِ Trigger؛ پس چیزی جا نمی‌افتد و دوباره شمرده نمی‌شود.
  await db.batch([
    q("CREATE TABLE IF NOT EXISTS ai_rollup (day TEXT NOT NULL, user_id TEXT NOT NULL, email TEXT NOT NULL, " +
      "feature TEXT NOT NULL, provider TEXT NOT NULL, model TEXT NOT NULL, cached INTEGER NOT NULL, ok INTEGER NOT NULL, " +
      `n ${num}, in_tok ${num}, out_tok ${num}, cost_micro ${num}, ms_sum ${num}, ms_n ${num}, min_ts ${num}, ` +
      `p_n ${num}, p_in ${num}, p_out ${num}, p_cost ${num}, PRIMARY KEY (${KEY}))`),
    q("CREATE INDEX IF NOT EXISTS idx_ai_rollup_user ON ai_rollup (user_id)"),
    q(INS + `SELECT ${KEY},COUNT(*),SUM(in_tok),SUM(out_tok),SUM(cost_micro),SUM(MAX(ms,0)),SUM(ms>0),MIN(ts) ` +
      "FROM ai_request_log WHERE NOT EXISTS (SELECT 1 FROM ai_stats_meta WHERE k='rollup_v1') " +
      `GROUP BY ${KEY} ON CONFLICT(${KEY}) DO UPDATE SET ${ADD}`),
    q("CREATE TRIGGER IF NOT EXISTS trg_airl_add AFTER INSERT ON ai_request_log BEGIN " + INS +
      "VALUES (NEW.day,NEW.user_id,NEW.email,NEW.feature,NEW.provider,NEW.model,NEW.cached,NEW.ok," +
      "1,NEW.in_tok,NEW.out_tok,NEW.cost_micro,MAX(NEW.ms,0),NEW.ms>0,NEW.ts) " +
      `ON CONFLICT(${KEY}) DO UPDATE SET ${ADD}; END`),
    q("CREATE TRIGGER IF NOT EXISTS trg_airl_del AFTER DELETE ON ai_request_log BEGIN " +
      "UPDATE ai_rollup SET p_n=p_n+1, p_in=p_in+OLD.in_tok, p_out=p_out+OLD.out_tok, p_cost=p_cost+OLD.cost_micro " +
      `WHERE ${MATCH}; END`),
    q("INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('rollup_v1','1')"),
  ]);
}

/** تعدادِ کلیدهای ناسازگار بینِ تجمیعی و لاگِ موجود (۰ = سالم). نبودِ Trigger هم ناسالم است. */
export async function checkHealth(env) {
  const t = await env.TR_DB.prepare(
    "SELECT COUNT(*) AS n FROM sqlite_master WHERE type='trigger' AND name IN ('trg_airl_add','trg_airl_del')").first();
  if (Number(t.n) !== 2) return { ok: false, reason: "trigger_missing" };
  const r = await env.TR_DB.prepare(
    `SELECT COUNT(*) AS n FROM (SELECT 1 FROM (` +
      `SELECT ${KEY},1 AS c,in_tok AS i,out_tok AS o,cost_micro AS m FROM ai_request_log ` +
      `UNION ALL SELECT ${KEY},p_n-n,p_in-in_tok,p_out-out_tok,p_cost-cost_micro FROM ai_rollup ` +
      `WHERE n<>p_n OR in_tok<>p_in OR out_tok<>p_out OR cost_micro<>p_cost` +
      `) GROUP BY ${KEY} HAVING SUM(c)<>0 OR SUM(i)<>0 OR SUM(o)<>0 OR SUM(m)<>0)`).first();
  return Number(r.n) === 0 ? { ok: true } : { ok: false, reason: "mismatch", keys: Number(r.n) };
}

/** اجرای روزانه. ناسالم → هیچ حذفی. اولین اجرای سالم فقط تأیید ثبت می‌کند. */
export async function purgeAiLogs(env, now = Date.now()) {
  await setupRollup(env);
  const health = await checkHealth(env);
  if (!health.ok) {
    console.error("[ai purge] skipped", JSON.stringify(health));
    return { deleted: 0, health };
  }
  const first = await env.TR_DB.prepare("INSERT OR IGNORE INTO ai_stats_meta (k,v) VALUES ('verified_at',?1)").bind(String(now)).run();
  if (first.meta.changes) return { deleted: 0, health };
  const cut = (d) => new Date(now - d * DAY_MS).toISOString().slice(0, 10);
  const del = env.TR_DB.prepare(
    "DELETE FROM ai_request_log WHERE id IN (SELECT id FROM ai_request_log WHERE day < ?1 AND (ok=1 OR day < ?2) LIMIT ?3)"
  ).bind(cut(OK_DAYS), cut(FAIL_DAYS), CHUNK);
  let deleted = 0;
  for (let i = 0; i < ROUNDS; i++) {
    const n = (await del.run()).meta.changes; // با Trigger، changes ممکن است بزرگ‌تر از تعدادِ ردیفِ حذف‌شده باشد
    deleted += n;
    if (!n) break;
  }
  return { deleted, health };
}
