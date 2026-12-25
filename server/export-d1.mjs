// خروجیِ SQLite برای برگشت به D1:  npm run export-d1 -- ../d1-back.sql
//   npx wrangler d1 create <نامِ دیتابیسِ خالیِ جدید>
//   npx wrangler d1 execute <نام> --remote --file=../d1-back.sql
import { closeSync, openSync, writeSync } from "node:fs";
import { pathToFileURL } from "node:url";
import { DatabaseSync } from "node:sqlite";

const CHUNK = 20000; // D1 هر دستور را تا حدودِ ۱۰۰KB می‌پذیرد
const name = (n) => `"${n.replaceAll('"', '""')}"`;
function literal(v) {
  if (v === null) return "NULL";
  if (typeof v === "number" || typeof v === "bigint") return String(v);
  if (v instanceof Uint8Array) return `X'${Buffer.from(v).toString("hex")}'`;
  return `'${v.replaceAll("'", "''")}'`;
}
function pieces(text) {
  const out = [];
  for (let i = 0; i < text.length; ) {
    let end = Math.min(i + CHUNK, text.length);
    if (end < text.length && /[\uD800-\uDBFF]/.test(text[end - 1])) end--; // وسطِ نویسه نشکند
    out.push(text.slice(i, end));
    i = end;
  }
  return out;
}

export function exportD1(source, target) {
  const db = new DatabaseSync(source, { readOnly: true });
  const out = openSync(target, "wx");
  const line = (s) => writeSync(out, `${s};\n`);
  try {
    db.exec("BEGIN");
    const objects = db.prepare("SELECT type, name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' AND name NOT LIKE '_cf_%'").all();
    const tables = objects.filter((o) => o.type === "table");
    line("PRAGMA defer_foreign_keys = TRUE");
    for (const t of tables) line(t.sql);
    for (const t of tables) {
      const st = db.prepare(`SELECT * FROM ${name(t.name)}`);
      st.setReadBigInts(true);
      for (const row of st.iterate()) {
        const cols = Object.keys(row);
        const long = cols.filter((c) => typeof row[c] === "string" && row[c].length > CHUNK);
        const parts = Object.fromEntries(long.map((c) => [c, pieces(row[c])]));
        line(`INSERT INTO ${name(t.name)} (${cols.map(name).join(",")}) VALUES (${cols.map((c) => literal(parts[c] ? parts[c][0] : row[c])).join(",")})`);
        for (const c of long) {
          for (const piece of parts[c].slice(1)) line(`UPDATE ${name(t.name)} SET ${name(c)} = ${name(c)} || ${literal(piece)} WHERE rowid = last_insert_rowid()`);
        }
      }
    }
    // شمارنده‌های AUTOINCREMENT تا شناسه‌ی حذف‌شده دوباره استفاده نشود
    if (db.prepare("SELECT 1 FROM sqlite_master WHERE name = 'sqlite_sequence'").get()) {
      line("DELETE FROM sqlite_sequence");
      for (const r of db.prepare("SELECT name, seq FROM sqlite_sequence").all()) line(`INSERT INTO sqlite_sequence (name, seq) VALUES (${literal(r.name)}, ${r.seq})`);
    }
    // ایندکس و Trigger بعد از داده، تا آمارِ تجمیعی دوبار شمرده نشود
    for (const o of objects.filter((o) => o.type !== "table")) line(o.sql);
    db.exec("COMMIT");
  } finally {
    closeSync(out);
    db.close();
  }
}

if (import.meta.url === pathToFileURL(process.argv[1] || "").href) {
  const { dbPath } = await import("./app.mjs");
  const { loadConfig } = await import("./config.mjs");
  if (!process.argv[2]) throw new Error("usage: node export-d1.mjs <out.sql>");
  exportD1(dbPath(loadConfig().env), process.argv[2]);
  console.log("exported →", process.argv[2]);
}
