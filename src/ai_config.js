// 🤖 تنظیم زنجیره‌ها و مدل‌های AI از پنل (D1: admin_settings، کلید «ai:نام»).
// چیزی ذخیره نشده باشد همان wrangler.toml اعمال می‌شود. کلیدهای API هرگز اینجا ذخیره یا نمایش داده نمی‌شوند.
import { audit } from "./admin_auth.js";

const KEYS = {
  huggingface: "HF_API_KEY", groq: "GROQ_API_KEY", gemini: "GEMINI_API_KEY", deepseek: "DEEPSEEK_API_KEY", openai: "OPENAI_API_KEY",
  avalai: "AVALAI_API_KEY", grok: "GROK_API_KEY", openrouter: "OPENROUTER_API_KEY", mistral: "MISTRAL_API_KEY", cerebras: "CEREBRAS_API_KEY",
  aionlabs: "AIONLABS_API_KEY", cohere: "COHERE_API_KEY", zai: "ZAI_API_KEY", cloudflareai: "CF_API_TOKEN", kilocode: "", llm7: "",
  modelscope: "MODELSCOPE_API_KEY", nvidianim: "NVIDIA_API_KEY", ollamacloud: "OLLAMA_API_KEY", ovhcloud: "", siliconflow: "SILICONFLOW_API_KEY",
};
const CHAINS = ["AI_PROVIDER", "AI_PROVIDER_TRANSLATE", "AI_PROVIDER_STRONG", "AI_PROVIDER_CALL", "AI_PROVIDER_FREE", "AI_PROVIDER_FREE_CALL", "AI_PROVIDER_REVIEW"];
const MODELS = ["HF", "GROQ", "GEMINI", "DEEPSEEK", "OPENAI", "AVALAI", "GROK", "OPENROUTER", "MISTRAL", "CEREBRAS", "AIONLABS", "COHERE", "ZAI", "CF_AI",
  "KILOCODE", "LLM7", "MODELSCOPE", "NVIDIA", "OLLAMA", "OVHCLOUD", "SILICONFLOW"].map((x) => x + "_MODEL").concat("MISTRAL_MODEL_TRANSLATE");
// سقف‌های مصرف (عدد صحیح)
const LIMITS = ["FREE_LIMIT", "FREE_LIMIT_IMPORT", "FREE_LIMIT_LIVE", "FREE_LIMIT_MAGNIFIER", "FREE_LIMIT_STORY", "FREE_LIMIT_GRAMMAR",
  "FREE_LIMIT_EXAMPLE", "FREE_LIMIT_CHAT", "FREE_LIMIT_YTSUB", "FREE_LIMIT_VIDEOCALL", "DAILY_TRANSLATE", "PRO_DAILY_TRANSLATE", "PRO_DAILY_STORY",
  "PRO_CALL_SENTENCES", "PRO_MONTHLY_CREDITS", "USER_DAILY_AI", "PRO_USER_DAILY_AI", "LIMIT_AI", "LIMIT_TTS", "LIMIT_TRANSLATE"];
const NAMES = [...CHAINS, ...MODELS, ...LIMITS];

let cache = { at: 0, db: null, v: {} };
const table = (env) => env.TR_DB.prepare("CREATE TABLE IF NOT EXISTS admin_settings (k TEXT PRIMARY KEY, v TEXT NOT NULL)").run();

async function load(env) {
  const r = await env.TR_DB.prepare("SELECT k, v FROM admin_settings WHERE k LIKE 'ai:%'").all();
  return Object.fromEntries((r.results || []).map((x) => [x.k.slice(3), x.v]).filter(([k]) => NAMES.includes(k)));
}

/** env با تنظیمات پنل؛ خطا یا نبود تنظیم → همان env. حداکثر ۳۰ ثانیه کش. */
export async function withAiConfig(env) {
  if (!env.TR_DB) return env;
  if (cache.db !== env.TR_DB || Date.now() - cache.at > 30000) {
    let v = {};
    try { v = await load(env); } catch { /* جدول هنوز ساخته نشده */ }
    cache = { at: Date.now(), db: env.TR_DB, v };
  }
  return Object.keys(cache.v).length ? { ...env, ...cache.v } : env;
}

export async function aiConfigReport(env) {
  await table(env);
  const saved = await load(env);
  const item = (name) => ({ name, value: saved[name] ?? String(env[name] || ""), saved: name in saved });
  return {
    chains: CHAINS.map(item), models: MODELS.map(item), limits: LIMITS.map(item),
    providers: Object.entries(KEYS).map(([name, k]) => ({ name, key: !k ? "free" : env[k] || (name === "grok" && env.XAI_API_KEY) ? "set" : "missing" })),
  };
}

/** {name, value}؛ value خالی = برگشت به wrangler.toml */
export async function saveAiConfig(request, env, email) {
  let b = {};
  try { b = (await request.json()) || {}; } catch { return { error: "bad_request" }; }
  const name = String(b.name || "");
  let value = String(b.value || "").trim();
  if (!NAMES.includes(name)) return { error: "bad_name" };
  if (value && LIMITS.includes(name)) {
    if (!/^\d{1,7}$/.test(value)) return { error: "bad_number" };
  } else if (value && CHAINS.includes(name)) {
    const list = value.toLowerCase().split(",").map((x) => x.trim()).filter(Boolean);
    if (!list.length || list.some((x) => !Object.hasOwn(KEYS, x))) return { error: "bad_provider" };
    value = [...new Set(list)].join(",");
  } else if (value && !/^[A-Za-z0-9@._:\/-]{1,100}$/.test(value)) return { error: "bad_model" };
  await table(env);
  if (value) await env.TR_DB.prepare("INSERT INTO admin_settings (k, v) VALUES (?1, ?2) ON CONFLICT(k) DO UPDATE SET v = ?2").bind("ai:" + name, value).run();
  else await env.TR_DB.prepare("DELETE FROM admin_settings WHERE k = ?1").bind("ai:" + name).run();
  cache.at = 0;
  await audit(env, email, "ai_config", name + "=" + value, request);
  return { ok: true };
}
