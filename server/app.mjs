// سرورِ HTTP که همان Workerِ src/index.js را اجرا می‌کند.
import { createServer } from "node:http";
import { register } from "node:module";
import { resolve } from "node:path";
import { Readable } from "node:stream";
import { pipeline } from "node:stream/promises";
import { fileURLToPath } from "node:url";
import { images, workersAi } from "./bindings.mjs";
import { memoryCache } from "./cache.mjs";
import { startCron } from "./cron.mjs";
import { openD1 } from "./d1.mjs";
import { isPublicAuthRoute } from "./pg/auth.mjs";

register("./loader-hooks.mjs", import.meta.url);

export const dbPath = (env) => resolve(fileURLToPath(new URL(".", import.meta.url)), env.SQLITE_PATH || "data/zflut.sqlite");

export async function createApp(env, crons = [], { pgDb } = {}) {
  globalThis.caches ??= { default: memoryCache() };
  const worker = (await import("../src/index.js")).default;

  env.TR_DB = openD1(dbPath(env));
  env.AI = workersAi(env);
  env.IMAGES = await images();

  const provider = String(env.DB_PROVIDER || "supabase").trim().toLowerCase();
  let postgres = null;
  if (provider === "postgres") {
    const { setupPostgres } = await import("./pg/setup.mjs");
    postgres = await setupPostgres(env, pgDb);
    env.DB_PROVIDER = "supabase"; // درگاهِ src/ همان قرارداد را صدا می‌زند؛ پشتش Postgres است
  }

  const pending = new Set();
  const ctx = {
    waitUntil(p) {
      const t = Promise.resolve(p).catch((e) => console.error("[waitUntil]", e?.message || e)).finally(() => pending.delete(t));
      pending.add(t);
    },
    passThroughOnException() {},
  };

  const maxBody = Number(env.MAX_BODY_BYTES) || 25 * 1024 * 1024;
  const publicUrl = env.PUBLIC_URL ? new URL(env.PUBLIC_URL).origin : null;
  const trustProxy = env.TRUST_PROXY === "1";

  async function handle(req, res) {
    try {
      const headers = new Headers();
      for (let i = 0; i < req.rawHeaders.length; i += 2) {
        const name = req.rawHeaders[i];
        // هدرهای cf-* از کلاینت پذیرفته نمی‌شوند (محدودیتِ نرخ روی CF-Connecting-IP است)
        if (name[0] !== ":" && !/^cf-/i.test(name)) headers.append(name, req.rawHeaders[i + 1]);
      }
      const forwarded = trustProxy ? String(req.headers["x-forwarded-for"] || "").split(",").pop().trim() : "";
      headers.set("CF-Connecting-IP", forwarded || req.socket.remoteAddress?.replace(/^::ffff:/, "") || "");

      let body;
      if (req.method !== "GET" && req.method !== "HEAD") {
        const chunks = [];
        let size = 0;
        for await (const c of req) {
          size += c.length;
          if (size > maxBody) {
            res.writeHead(413, { "Content-Type": "application/json", Connection: "close" });
            return res.end('{"error":"body too large"}');
          }
          chunks.push(c);
        }
        body = Buffer.concat(chunks);
      }

      const origin = publicUrl || `http://${req.headers.host || "localhost"}`;
      // اتصالِ رشته‌ای (نه new URL(path, base)) تا مسیرِ «//host» دامنه را عوض نکند
      const request = new Request(origin + (req.url.startsWith("/") ? req.url : "/"), { method: req.method, headers, body });
      const path = new URL(request.url).pathname;
      let out = postgres && isPublicAuthRoute(req.method, path)
        ? await postgres.auth.handle(request, { external: true })
        : await worker.fetch(request, env, ctx);
      if (postgres && path === "/v1/status" && out.ok) out = Response.json({ ...(await out.json()), provider }, { headers: out.headers });

      const outHeaders = {};
      for (const [k, v] of out.headers) if (k !== "set-cookie") outHeaders[k] = v;
      const cookies = out.headers.getSetCookie();
      if (cookies.length) outHeaders["set-cookie"] = cookies;
      res.writeHead(out.status, outHeaders);
      if (!out.body || req.method === "HEAD") return res.end();
      await pipeline(Readable.fromWeb(out.body), res);
    } catch (e) {
      console.error("[server]", req.method, req.url?.split("?")[0], e?.stack || e);
      if (res.headersSent) return res.destroy();
      res.writeHead(500, { "Content-Type": "application/json", "Access-Control-Allow-Origin": "*" });
      res.end('{"error":"internal error"}');
    }
  }

  const server = createServer(handle);
  const scheduled = (cron, scheduledTime = Date.now()) =>
    ctx.waitUntil(worker.scheduled({ cron, scheduledTime }, env, ctx));
  const stopCron = startCron(crons, scheduled);

  async function close() {
    stopCron();
    if (server.listening) {
      const done = new Promise((r) => server.close(r));
      server.closeIdleConnections();
      await Promise.race([done, new Promise((r) => setTimeout(r, 10000).unref())]);
    }
    const deadline = Date.now() + 10000;
    while (pending.size && Date.now() < deadline) {
      await Promise.race([Promise.all(pending), new Promise((r) => setTimeout(r, 1000).unref())]);
    }
    env.TR_DB.close();
    await postgres?.close();
  }

  return { server, scheduled, close, pending };
}
