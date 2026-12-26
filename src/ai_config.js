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
  "PRO_CALL_SENTENCES", "PRO_MONTHLY_CREDITS", "USER_DAILY_AI", "PRO_USER_DAILY_AI", "LIMIT_AI", "LIMIT_TTS", "LIMIT_TRANSLATE", "GLOBAL_HARD_AI"];
// 🧩 سرویس و مدلِ «هر بخش» (پنل → «سرویس هر بخش»). هر مورد: provider یا provider:model ، با ویرگول.
// خالی = همان زنجیره‌ی قبلی (بدونِ تغییرِ رفتار).
const SECTIONS = [
  ["TR_BATCH", "ترجمه‌ی متن: کاوش (کپی‌پیست و لینک)، داستان‌ها و ترجمه‌ی دسته‌ای"],
  ["TR_TEXT", "ترجمه‌ی تکی: لغت و جمله‌ی کوتاه"],
  ["TR_LESSONS", "ترجمه‌ی تب «دروس و لغات»"],
  ["TR_FILE", "ترجمه‌ی PDF و زیرنویس فایل (SRT)"],
  ["SUB", "ترجمه‌ی زیرنویس یوتیوب"],
  ["TR_REVIEW", "بازبینی ترجمه روی سرور (اگر TR_REVIEW روشن باشد)"],
  ["GEN_OTHER", "ترجمه‌ی پشتیبان و اصلاح ترجمه‌ی مشکوک (درخواست‌های عمومی اپ)"],
  ["CHAT", "گفتگو با AI"],
  ["GRAMMAR", "گرامر"],
  ["EXAMPLE", "مثال‌ساز"],
  ["STORY", "داستان‌ساز"],
  ["VIDEOCALL", "ویدیو کال"],
  ["REPLY", "پاسخ ذره‌بین"],
];
// پیش‌فرضِ بخش‌هایی که زنجیره‌ی اختصاصی دارند (وقتی در پنل چیزی ذخیره نشده)
const SECTION_DEFAULTS = {
  TR_LESSONS: "cloudflareai,groq,gemini,cerebras,nvidianim,mistral,ollamacloud,ovhcloud,llm7,kilocode,deepseek",
};
const PAID = ["deepseek", "openai", "avalai", "grok", "openrouter"];
const MODEL_PREFIX = { huggingface: "HF", cloudflareai: "CF_AI", nvidianim: "NVIDIA", ollamacloud: "OLLAMA" };

const parseEntry = (x) => {
  const i = x.indexOf(":");
  return i < 0 ? [x.trim().toLowerCase(), ""] : [x.slice(0, i).trim().toLowerCase(), x.slice(i + 1).trim()];
};

/** زنجیره و env یک بخش؛ چیزی در پنل ذخیره نشده باشد همان chain و baseEnv ورودی. */
export function sectionSetup(env, id, chain, baseEnv = env) {
  const list = String(env["SEC_" + id] || "").split(",").map(parseEntry).filter(([p]) => Object.hasOwn(KEYS, p));
  if (!list.length) {
    const d = SECTION_DEFAULTS[id];
    return { chain: d ? d.split(",") : chain, env: baseEnv, custom: false };
  }
  const e = { ...baseEnv };
  for (const [p, model] of list) if (model) e[(MODEL_PREFIX[p] || p.toUpperCase()) + "_MODEL"] = model;
  return { chain: list.map(([p]) => p), env: e, custom: true };
}

/** متنِ «پیش‌فرضِ فعلی» هر بخش برای نمایش در پنل. */
function sectionDefault(e, id) {
  const base = e.AI_PROVIDER || "";
  const tr = e.AI_PROVIDER_TRANSLATE || base;
  const light = e.AI_PROVIDER_LIGHT || base;
  if (SECTION_DEFAULTS[id]) return SECTION_DEFAULTS[id];
  if (id === "TR_BATCH" || id === "TR_TEXT") return tr;
  if (id === "TR_FILE") return tr.split(",").map((x) => x.trim()).filter((x) => !PAID.includes(x)).join(",");
  if (id === "TR_REVIEW") return e.AI_PROVIDER_REVIEW || "";
  if (id === "STORY") return e.AI_PROVIDER_STRONG || base;
  if (id === "VIDEOCALL") return e.AI_PROVIDER_CALL || light;
  if (id === "REPLY") return "groq,deepseek";
  if (id === "SUB" || id === "EXAMPLE") return base;
  return light;
}

const NAMES = [...CHAINS, ...MODELS, ...LIMITS, ...SECTIONS.map(([id]) => "SEC_" + id)];

let cache = { at: 0, db: null, v: {}, err: false };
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
    let err = false;
    try { v = await load(env); } catch (e) {
      // «جدول هنوز ساخته نشده» طبیعی است؛ هر خطای دیگر = تنظیماتِ پنل (سقف/زنجیره) معلوم نیست
      err = !/no such table/i.test(String(e));
      if (err) console.error("[D1-FREE-ONLY] ai config load error", String(e));
    }
    cache = { at: Date.now(), db: env.TR_DB, v, err };
  }
  if (cache.err) return { ...env, AI_D1_ERROR: "1" };
  return Object.keys(cache.v).length ? { ...env, ...cache.v } : env;
}

export async function aiConfigReport(env) {
  await table(env);
  const saved = await load(env);
  const item = (name) => ({ name, value: saved[name] ?? String(env[name] || ""), saved: name in saved });
  return {
    sections: SECTIONS.map(([id, label]) => ({ ...item("SEC_" + id), label, def: sectionDefault({ ...env, ...saved }, id) })),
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
  if (value && name.startsWith("SEC_")) {
    const list = value.split(",").map((x) => x.trim()).filter(Boolean).map(parseEntry);
    if (!list.length || list.some(([p, m]) => !Object.hasOwn(KEYS, p) || (m && !/^[A-Za-z0-9@._:\/-]{1,100}$/.test(m)))) return { error: "bad_provider" };
    value = [...new Map(list).entries()].map(([p, m]) => (m ? p + ":" + m : p)).join(",");
  } else if (value && LIMITS.includes(name)) {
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
