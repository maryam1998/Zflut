// ورودِ خروجیِ D1 به SQLite:  npm run import-d1 -- ../d1.sql
// مقصد باید وجود نداشته باشد (تا داده‌ی موجود رونویسی یا تکراری نشود).
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync } from "node:fs";
import { dirname } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { dbPath } from "./app.mjs";
import { loadConfig } from "./config.mjs";

const source = process.argv[2];
if (!source) throw new Error("usage: node import-d1.mjs <d1.sql>");
const target = dbPath(loadConfig().env);
if (existsSync(target)) throw new Error(`database already exists: ${target} (move it away first)`);

const sql = readFileSync(source, "utf8");
const temp = `${target}.importing`;
mkdirSync(dirname(target), { recursive: true });
rmSync(temp, { force: true });
const db = new DatabaseSync(temp);
try {
  db.exec("PRAGMA foreign_keys = OFF; BEGIN;");
  db.exec(sql);
  db.exec("COMMIT");
  const check = db.prepare("PRAGMA integrity_check").get().integrity_check;
  if (check !== "ok") throw new Error(`integrity check: ${check}`);
  for (const { name } of db.prepare("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name").all()) {
    console.log(String(db.prepare(`SELECT COUNT(*) AS n FROM "${name.replaceAll('"', '""')}"`).get().n).padStart(8), name);
  }
  db.close();
  renameSync(temp, target);
  console.log("imported →", target);
} catch (e) {
  db.close();
  rmSync(temp, { force: true });
  throw e;
}
