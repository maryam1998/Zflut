// اتصال به Postgres. تنها فایلی که به بسته‌ی «pg» نیاز دارد.
export async function connect(connectionString) {
  if (!connectionString) throw new Error("DATABASE_URL is not set");
  let pg;
  try { pg = (await import("pg")).default; } catch { throw new Error("run: npm install   (package 'pg' is missing)"); }
  const pool = new pg.Pool({ connectionString, max: 10, options: "-c timezone=UTC" });
  pool.on("error", (e) => console.error("[pg]", e.message));
  return {
    query: (sql, params) => pool.query(sql, params),
    async tx(fn) {
      const c = await pool.connect();
      try {
        await c.query("BEGIN");
        const out = await fn({ query: (sql, params) => c.query(sql, params) });
        await c.query("COMMIT");
        return out;
      } catch (e) {
        await c.query("ROLLBACK").catch(() => {});
        throw e;
      } finally {
        c.release();
      }
    },
    close: () => pool.end(),
  };
}
