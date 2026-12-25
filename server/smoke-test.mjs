// آزمایشِ سریع روی دیتابیسِ موقت، بدونِ اینترنت و بدونِ دست‌زدن به داده‌ی واقعی:  npm test
import assert from "node:assert/strict";
import { rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { createApp } from "./app.mjs";
import { memoryCache } from "./cache.mjs";
import { loadConfig } from "./config.mjs";
import { cronMatches } from "./cron.mjs";

const { env: base, crons } = loadConfig();
const env = { ...base, SQLITE_PATH: `${tmpdir()}/zflut-smoke-${process.pid}.sqlite` };

const app = await createApp(env);
await new Promise((r) => app.server.listen(0, "127.0.0.1", r));
const url = `http://127.0.0.1:${app.server.address().port}`;
try {
  for (const path of ["/", "/health", "/v1/status", "/api/content/manifest", "/api/community/ver", "/api/plans", "/api/ads"]) {
    const r = await fetch(url + path);
    console.log(r.status, path);
    assert.ok(r.status < 500, `${path} → ${r.status}`);
  }
  const d = env.TR_DB;
  await d.exec("CREATE TABLE t (id INTEGER PRIMARY KEY, k TEXT UNIQUE, n INTEGER)");
  const ins = d.prepare("INSERT OR IGNORE INTO t (k, n) VALUES (?1, ?2)");
  assert.equal((await ins.bind("a", 1).run()).meta.changes, 1);
  assert.equal((await ins.bind("a", 1).run()).meta.changes, 0);
  assert.equal((await d.prepare("SELECT * FROM t").all()).meta.changes, 0);
  assert.equal(await d.prepare("UPDATE t SET n = n + 1 RETURNING n").first("n"), 2);
  await assert.rejects(d.batch([ins.bind("b", 1), d.prepare("INSERT INTO t (k) VALUES ('a')")]));
  assert.equal(await d.prepare("SELECT COUNT(*) AS c FROM t").first("c"), 1);

  const c = memoryCache();
  await c.put("https://x/1", new Response("hi", { headers: { "Cache-Control": "max-age=60" } }));
  assert.equal(await (await c.match("https://x/1")).text(), "hi");

  assert.ok(cronMatches("0 3 * * SUN", new Date("2026-12-27T03:00:00Z")));
  assert.ok(!cronMatches("0 3 * * SUN", new Date("2026-12-26T03:00:00Z")));
  for (const cron of crons) app.scheduled(cron);
  while (app.pending.size) await Promise.all(app.pending);
  console.log("OK");
} finally {
  await app.close();
  for (const s of ["", "-wal", "-shm"]) rmSync(env.SQLITE_PATH + s, { force: true });
}
