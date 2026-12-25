// Worker بدونِ تغییر در Node اجرا شود: فایل‌های src/ به‌صورتِ ESM و importِ JSON بدونِ «with { type: "json" }» (مثلِ wrangler).
import { readFile } from "node:fs/promises";

const SRC = new URL("../src/", import.meta.url).href;
const ASSETS = new URL("../assets/", import.meta.url).href;

export async function resolve(specifier, context, next) {
  const r = await next(specifier, context);
  return r.url.startsWith(ASSETS) && r.url.endsWith(".json") ? { ...r, format: "module", importAttributes: {}, shortCircuit: true } : r;
}

export async function load(url, context, next) {
  if (url.startsWith(ASSETS) && url.endsWith(".json")) {
    const text = await readFile(new URL(url), "utf8");
    return { format: "module", source: `export default ${text.replace(/^\uFEFF/, "")};`, shortCircuit: true };
  }
  if (url.startsWith(SRC) && url.endsWith(".js")) {
    return { format: "module", source: await readFile(new URL(url), "utf8"), shortCircuit: true };
  }
  return next(url, context);
}
