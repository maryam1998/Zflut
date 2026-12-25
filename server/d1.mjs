// جایگزینِ binding «TR_DB» (Cloudflare D1) روی SQLiteِ داخلیِ Node. همان SQL، همان شکلِ خروجی.
import { mkdirSync } from "node:fs";
import { dirname } from "node:path";
import { DatabaseSync } from "node:sqlite";

const value = (v) => {
  if (v === undefined) throw new Error("D1_TYPE_ERROR: undefined is not supported");
  if (typeof v === "boolean") return v ? 1 : 0;
  if (v instanceof ArrayBuffer) return new Uint8Array(v);
  return v;
};
// D1: BLOB به‌صورتِ آرایه‌ی عدد برمی‌گردد
const row = (r) => {
  const o = {};
  for (const k in r) o[k] = r[k] instanceof Uint8Array ? Array.from(r[k]) : r[k];
  return o;
};

export function openD1(path) {
  if (path !== ":memory:") mkdirSync(dirname(path), { recursive: true });
  const db = new DatabaseSync(path);
  db.exec("PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL; PRAGMA busy_timeout = 5000;");
  const totals = db.prepare("SELECT total_changes() AS t");
  const info = db.prepare("SELECT changes() AS c, last_insert_rowid() AS id");
  const cache = new Map();
  const compile = (sql) => {
    let st = cache.get(sql);
    if (!st) {
      if (cache.size > 500) cache.clear();
      cache.set(sql, (st = db.prepare(sql)));
    }
    return st;
  };

  const execute = (sql, args) => {
    const before = totals.get().t;
    const results = compile(sql).all(...args).map(row);
    const wrote = totals.get().t !== before;
    const { c, id } = info.get();
    return { success: true, results, meta: { changes: wrote ? c : 0, last_row_id: id } };
  };

  const statement = (sql, args = []) => ({
    bind: (...a) => statement(sql, a.map(value)),
    all: async () => execute(sql, args),
    run: async () => execute(sql, args),
    first: async (col) => {
      const r = execute(sql, args).results[0];
      if (r === undefined) return null;
      return col === undefined ? r : r[col] ?? null;
    },
    _execute: () => execute(sql, args),
  });

  return {
    prepare: (sql) => statement(sql),
    // مثلِ D1 اتمیک است (DatabaseSync همگام است و چیزی وسطِ تراکنش اجرا نمی‌شود)
    batch: async (list) => {
      db.exec("BEGIN IMMEDIATE");
      try {
        const out = list.map((s) => s._execute());
        db.exec("COMMIT");
        return out;
      } catch (e) {
        db.exec("ROLLBACK");
        throw e;
      }
    },
    exec: async (sql) => {
      db.exec(sql);
      return { count: 1 };
    },
    close: () => db.close(),
  };
}
