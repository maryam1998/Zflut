// پشتیبانِ سازگار از دیتابیس، حتی وقتی سرور روشن است:  npm run backup -- [مسیر]
import { DatabaseSync } from "node:sqlite";
import { dbPath } from "./app.mjs";
import { loadConfig } from "./config.mjs";

const source = dbPath(loadConfig().env);
const target = process.argv[2] || `${source}.${new Date().toISOString().replace(/[:.]/g, "-")}.bak`;
const db = new DatabaseSync(source, { readOnly: true });
db.prepare("VACUUM INTO ?").run(target);
db.close();
console.log("backup →", target);
