// DB_PROVIDER=postgres: SUPABASE_URL به خودِ همین سرور اشاره می‌کند و فراخوانی‌ها داخلِ پروسه جواب می‌گیرند.
import { readFile } from "node:fs/promises";
import { createAuth, deriveKeys } from "./auth.mjs";
import { connect } from "./db.mjs";
import { mailer } from "./mail.mjs";

export async function setupPostgres(env, db) {
  const publicUrl = env.PUBLIC_URL ? new URL(env.PUBLIC_URL).origin : "";
  if (!publicUrl.startsWith("https://")) throw new Error("DB_PROVIDER=postgres needs PUBLIC_URL=https://…");
  if (!db) {
    db = await connect(env.DATABASE_URL);
    await db.query(await readFile(new URL("./schema.sql", import.meta.url), "utf8"));
  }
  const auth = createAuth({
    db,
    secret: env.AUTH_JWT_SECRET,
    publicUrl,
    googleClientIds: String(env.GOOGLE_WEB_CLIENT_ID || "").split(",").map((s) => s.trim()).filter(Boolean),
    sendMail: mailer(env),
  });
  const keys = deriveKeys(env.AUTH_JWT_SECRET);
  env.SUPABASE_URL = publicUrl;
  env.SUPABASE_ANON_KEY = keys.anon;
  env.SUPABASE_SERVICE_KEY = keys.service;

  const realFetch = globalThis.fetch;
  globalThis.fetch = (input, init) => {
    const url = String(input?.url ?? input);
    if (url.startsWith(`${publicUrl}/auth/v1/`) || url.startsWith(`${publicUrl}/rest/v1/`)) return auth.handle(new Request(input, init));
    return realFetch(input, init);
  };
  return { auth, close: async () => { globalThis.fetch = realFetch; await db.close(); } };
}
