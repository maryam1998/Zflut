// 🔀 تغییرِ آدرسِ سرویس‌های بیرونی بدونِ دست‌زدن به کد (docs/MIGRATION.md).
// مقدارِ متغیر JSON است: {"پیشوندِ اصلی": "پیشوندِ جایگزین"}. ست‌نشده = همان آدرس‌های اصلی.

export function parseOverrides(raw) {
  if (!raw) return [];
  try {
    return Object.entries(JSON.parse(raw))
      .filter(([from, to]) => from.startsWith("https://") && typeof to === "string" && to.startsWith("https://"))
      .sort((a, b) => b[0].length - a[0].length); // پیشوندِ دقیق‌تر اولویت دارد
  } catch (e) {
    console.error("[upstreams] invalid JSON", String(e && e.message));
    return [];
  }
}

export function rewriteUrl(url, pairs) {
  const hit = pairs.find(([from]) => url.startsWith(from));
  return hit ? hit[1] + url.slice(hit[0].length) : url;
}

export function aiFetch(env, url, init) {
  return fetch(rewriteUrl(url, parseOverrides(env.AI_URL_OVERRIDES)), init);
}
