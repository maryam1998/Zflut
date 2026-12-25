// جایگزینِ caches.default: در حافظه، با TTL از Cache-Control و سقفِ حجم. بعد از ری‌استارت خالی می‌شود
// (کشِ ماندگارِ ترجمه‌ها در دیتابیس است، نه اینجا).
export function memoryCache({ maxBytes = 64 * 1024 * 1024, maxEntries = 2000 } = {}) {
  const map = new Map(); // ترتیبِ درج = ترتیبِ استفاده (LRU)
  let bytes = 0;
  const keyOf = (r) => (typeof r === "string" ? r : r.url);
  const drop = (k) => {
    const e = map.get(k);
    if (!e) return false;
    bytes -= e.body.length;
    return map.delete(k);
  };
  return {
    async match(req) {
      const k = keyOf(req);
      const e = map.get(k);
      if (!e) return undefined;
      if (Date.now() >= e.exp) { drop(k); return undefined; }
      map.delete(k);
      map.set(k, e);
      return new Response(e.body.slice(), { status: e.status, headers: e.headers });
    },
    async put(req, res) {
      const cc = res.headers.get("Cache-Control") || "";
      const age = Number(cc.match(/(?:s-maxage|max-age)=(\d+)/)?.[1] ?? 3600);
      const body = new Uint8Array(await res.arrayBuffer());
      const k = keyOf(req);
      drop(k);
      if (/no-store|private/.test(cc) || age <= 0 || body.length > maxBytes) return;
      map.set(k, { body, status: res.status, headers: [...res.headers], exp: Date.now() + age * 1000 });
      bytes += body.length;
      for (const old of map.keys()) {
        if (bytes <= maxBytes && map.size <= maxEntries) break;
        drop(old);
      }
    },
    async delete(req) { return drop(keyOf(req)); },
  };
}
