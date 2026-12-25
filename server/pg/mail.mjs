// ارسالِ ایمیل با همان قالب‌های supabase/email_templates. SMTP_URL (nodemailer) یا RESEND_API_KEY.
import { readFile } from "node:fs/promises";

const TEMPLATES = {
  otp: ["magic_link.html", "Your sign-in code"],
  confirm: [null, "Confirm your email"],
  recovery: ["recovery.html", "Reset your password"],
};

export async function render(kind, { code, tokenHash, publicUrl }) {
  const [file, subject] = TEMPLATES[kind];
  if (kind === "confirm") {
    // اپ می‌گوید «روی لینک بزنید»، پس تأییدِ ثبت‌نام لینک است نه کد
    const link = `${publicUrl}/auth/v1/confirm?token=${tokenHash}`;
    return { subject, html: `<p>Tap the button to confirm your AllLingOne account.</p><p><a href="${link}">Confirm email</a></p>` };
  }
  let html = await readFile(new URL(`../../supabase/email_templates/${file}`, import.meta.url), "utf8");
  html = html
    .replace(/https:\/\/[^"\s]+\/reset-password/g, `${publicUrl}/reset-password`)
    .replaceAll("{{ .Token }}", code || "")
    .replaceAll("{{ .TokenHash }}", tokenHash || "");
  return { subject, html };
}

export function mailer(env) {
  const from = env.MAIL_FROM || env.ALERT_FROM;
  return async (to, kind, data) => {
    const { subject, html } = await render(kind, data);
    if (env.SMTP_URL) {
      const { createTransport } = (await import("nodemailer")).default;
      await createTransport(env.SMTP_URL).sendMail({ from, to, subject, html });
      return;
    }
    if (!env.RESEND_API_KEY || !from) throw new Error("mail is not configured (SMTP_URL or RESEND_API_KEY, and MAIL_FROM)");
    const r = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from, to: [to], subject, html }),
      signal: AbortSignal.timeout(15000),
    });
    if (!r.ok) throw new Error(`resend ${r.status}`);
  };
}
