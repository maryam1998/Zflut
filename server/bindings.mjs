// جایگزین‌های اختیاریِ env.AI (Workers AI) و env.IMAGES.

/** فقط با WORKERS_AI_REST=1: همان مدل‌ها از REST APIِ Cloudflare. خاموش = تبدیلِ گفتار و تصویرِ Flux در دسترس نیست. */
export function workersAi(env) {
  if (env.WORKERS_AI_REST !== "1" || !env.CF_ACCOUNT_ID || !env.CF_API_TOKEN) return undefined;
  return {
    async run(model, input) {
      const r = await fetch(`https://api.cloudflare.com/client/v4/accounts/${env.CF_ACCOUNT_ID}/ai/run/${model}`, {
        method: "POST",
        headers: { Authorization: `Bearer ${env.CF_API_TOKEN}`, "Content-Type": "application/json" },
        body: JSON.stringify(input),
        signal: AbortSignal.timeout(60000),
      });
      const j = await r.json().catch(() => null);
      if (!r.ok || !j?.success) throw new Error(`workers-ai ${r.status}: ${j?.errors?.[0]?.message || "failed"}`);
      return j.result;
    },
  };
}

/** اگر `npm install sharp` شده باشد تصاویر WebP می‌شوند؛ وگرنه Worker همان فرمتِ اصلی را ذخیره می‌کند. */
export async function images() {
  let sharp;
  try { sharp = (await import("sharp")).default; } catch { return undefined; }
  return {
    input(stream) {
      let size = {};
      const api = {
        transform(o) { size = o; return api; },
        async output({ quality }) {
          const src = Buffer.from(await new Response(stream).arrayBuffer());
          const out = await sharp(src).resize(size.width, size.height, { fit: "cover" }).webp({ quality }).toBuffer();
          return { response: () => new Response(out, { headers: { "Content-Type": "image/webp" } }) };
        },
      };
      return api;
    },
  };
}
