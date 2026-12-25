// اجرا:  cd server && npm start
import { createApp, dbPath } from "./app.mjs";
import { loadConfig } from "./config.mjs";

const { env, crons } = loadConfig();
// Worker این‌طور خطاها را نادیده می‌گیرد؛ Node به‌طورِ پیش‌فرض پروسه را می‌بندد.
process.on("unhandledRejection", (e) => console.error("[unhandled]", e?.stack || e));

const app = await createApp(env, crons);
const port = Number(env.PORT) || 8787;
const host = env.HOST || "127.0.0.1";
app.server.listen(port, host, () => console.log(`zflut server: http://${host}:${port}  db: ${dbPath(env)}`));

let stopping = false;
for (const sig of ["SIGINT", "SIGTERM"]) {
  process.on(sig, async () => {
    if (stopping) return;
    stopping = true;
    await app.close();
    process.exit(0);
  });
}
