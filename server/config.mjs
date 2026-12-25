// تنظیمات: [vars] و cronهای wrangler.toml، سپس server/.env، سپس متغیرهای محیطی (آخری برنده است).
// wrangler.toml همچنان منبعِ مشترک است تا تنظیمات روی Cloudflare و Node یکی بماند.
import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

export function parseWrangler(text) {
  const vars = {};
  let section = "";
  let crons = [];
  for (const line of text.split(/\r?\n/)) {
    const head = line.match(/^\s*\[+([\w.]+)\]+/);
    if (head) { section = head[1]; continue; }
    if (section === "triggers") {
      const m = line.match(/^\s*crons\s*=\s*(\[.*?\])/);
      if (m) crons = JSON.parse(m[1]);
    }
    if (section !== "vars") continue;
    const m = line.match(/^\s*(\w+)\s*=\s*("(?:[^"\\]|\\.)*"|'[^']*')/);
    if (m) vars[m[1]] = m[2][0] === '"' ? JSON.parse(m[2]) : m[2].slice(1, -1);
  }
  return { vars, crons };
}

export function loadConfig() {
  const envFile = fileURLToPath(new URL(".env", import.meta.url));
  if (existsSync(envFile)) process.loadEnvFile(envFile); // متغیرهای از قبل ست‌شده را عوض نمی‌کند
  const { vars, crons } = parseWrangler(readFileSync(new URL("../wrangler.toml", import.meta.url), "utf8"));
  return { env: { ...vars, ...process.env }, crons };
}
