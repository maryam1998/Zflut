// ---------------------------------------------------------------------------
// 🔑 GET /reset-password — صفحه‌ی تعیینِ رمزِ جدید بعد از لینکِ «Reset Password» ایمیلِ Supabase
//
//  جریان (کاملاً سمتِ مرورگر؛ Worker فقط همین صفحه‌ی ثابت را می‌دهد و هیچ توکنی را نمی‌خواند/ذخیره نمی‌کند):
//    ایمیل → /reset-password?token_hash=…&type=recovery
//    کاربر رمزِ جدید را می‌نویسد و «ثبت» می‌زند، سپس:
//      ۱) verifyOtp({ type:"recovery", token_hash })  ←  POST  {SUPABASE_URL}/auth/v1/verify
//      ۲) updateUser({ password })                    ←  PUT   {SUPABASE_URL}/auth/v1/user  (Bearer = نشستِ همین مرحله)
//      ۳) خروجِ همان نشست (logout?scope=local)؛ نشست هیچ‌جا ذخیره نمی‌شود (فقط در حافظه‌ی صفحه)
//    (دقیقاً همان دو endpoint که supabase.auth.verifyOtp / updateUser صدا می‌زنند؛ بدونِ بارگذاریِ هیچ اسکریپتِ بیرونی.)
//
//  🔐 امنیت:
//   • فقط کلیدِ عمومی (anon / sb_publishable_…) به صفحه می‌رسد. اگر SUPABASE_ANON_KEY به‌اشتباه کلیدِ service_role
//     یا sb_secret_… باشد، صفحه اصلاً سرو نمی‌شود (۵۰۳). SUPABASE_SERVICE_KEY در این فایل هرگز خوانده نمی‌شود.
//   • توکنِ لینک فقط وقتی کاربر «ثبت» می‌زند مصرف می‌شود (اسکنرِ ایمیل/پیش‌نمایشِ لینک توکن را نمی‌سوزاند)
//     و بلافاصله از نوارِ آدرس/history پاک می‌شود.
//   • CSP سخت: script/style فقط با nonce، connect-src فقط خودِ Supabase، بدونِ فریم، بدونِ Referer، no-store.
//   • هیچ متنی از پاسخِ سرور با innerHTML درج نمی‌شود (فقط textContent).
// ---------------------------------------------------------------------------

/** {origin, key} یا null اگر تنظیمات نامعتبر/ناامن باشد. */
export function resetConfig(env) {
  let origin;
  try {
    const u = new URL(String(env.SUPABASE_URL || "").trim());
    if (u.protocol !== "https:") return null;
    origin = u.origin;
  } catch { return null; }
  const key = String(env.SUPABASE_ANON_KEY || "").trim();
  if (!key) return null;
  if (/^sb_publishable_[A-Za-z0-9_-]+$/.test(key)) return { origin, key };
  // کلیدِ قدیمیِ JWT: فقط role=anon پذیرفته می‌شود (service_role و هر چیزِ نامعلوم رد می‌شود)
  const parts = key.split(".");
  if (parts.length !== 3) return null;
  try {
    const b64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const payload = JSON.parse(atob(b64 + "===".slice((b64.length + 3) % 4)));
    if (!payload || payload.role !== "anon") return null;
  } catch { return null; }
  return { origin, key };
}

function nonceHex() {
  const b = crypto.getRandomValues(new Uint8Array(16));
  let s = "";
  for (const x of b) s += x.toString(16).padStart(2, "0");
  return s;
}

const PAGE = `<!doctype html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<meta name="referrer" content="no-referrer">
<title>AllLingOne</title>
<style nonce="__NONCE__">
:root{--bg:#f5efdc;--ink:#0f3d2e;--mut:#555;--acc:#0f3d2e;--err:#b3261e;--ok:#1b6b3a}
*{box-sizing:border-box}
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:var(--bg);color:var(--ink);font-family:Tahoma,Arial,Helvetica,sans-serif;padding:16px}
.card{width:100%;max-width:420px;background:#fff;border-radius:16px;padding:24px;box-shadow:0 2px 12px rgba(0,0,0,.08)}
h1{font-size:20px;margin:0 0 6px;text-align:center}
p{margin:0 0 14px;font-size:14px;line-height:1.7;text-align:center;color:var(--mut)}
label{display:block;font-size:13px;margin:12px 0 4px}
input{width:100%;padding:12px;border:1px solid #cfc8b0;border-radius:12px;font-size:16px;direction:ltr;text-align:left}
button{width:100%;margin-top:16px;padding:12px;border:0;border-radius:12px;background:var(--acc);color:#fff;font-size:16px;cursor:pointer}
button[disabled]{opacity:.6;cursor:default}
.msg{margin-top:12px;font-size:14px;text-align:center;line-height:1.7}
.msg.err{color:var(--err)}.msg.ok{color:var(--ok)}
[hidden]{display:none!important}
</style>
</head>
<body>
<main class="card">
  <h1 id="t">AllLingOne</h1>
  <p id="sub"></p>
  <form id="f" novalidate>
    <label for="p1" id="l1"></label>
    <input id="p1" type="password" autocomplete="new-password" minlength="8" maxlength="72" required>
    <label for="p2" id="l2"></label>
    <input id="p2" type="password" autocomplete="new-password" minlength="8" maxlength="72" required>
    <button id="b" type="submit"></button>
  </form>
  <div id="m" class="msg" role="status" aria-live="polite"></div>
</main>
<script nonce="__NONCE__">
(function () {
  "use strict";
  var CFG = __CFG__;
  var FA = {
    t: "تعیین رمز عبور جدید", sub: "رمز جدید حساب AllLingOne خود را وارد کنید.",
    l1: "رمز جدید", l2: "تکرار رمز جدید", b: "ثبت رمز جدید", busy: "در حال ثبت…",
    short: "رمز باید حداقل ۸ نویسه باشد.", mismatch: "دو رمز یکسان نیستند.",
    badlink: "این لینک نامعتبر است. لطفاً از برنامه دوباره «فراموشی رمز» را بزنید.",
    expired: "این لینک منقضی یا قبلاً استفاده شده است. لطفاً از برنامه دوباره «فراموشی رمز» را بزنید.",
    weak: "این رمز به‌اندازه‌ی کافی قوی نیست؛ رمز دیگری انتخاب کنید.",
    same: "رمز جدید باید با رمز قبلی متفاوت باشد.",
    net: "اتصال برقرار نشد. اینترنت را بررسی کنید و دوباره تلاش کنید.",
    fail: "تغییر رمز انجام نشد. لطفاً دوباره تلاش کنید.",
    done: "رمز عبور تغییر کرد ✓ به برنامه برگردید و با رمز جدید وارد شوید."
  };
  var EN = {
    t: "Set a new password", sub: "Enter a new password for your AllLingOne account.",
    l1: "New password", l2: "Repeat new password", b: "Save new password", busy: "Saving…",
    short: "Password must be at least 8 characters.", mismatch: "The two passwords don't match.",
    badlink: "This link is invalid. Please request a new reset from the app.",
    expired: "This link has expired or was already used. Please request a new reset from the app.",
    weak: "That password is too weak. Please choose another one.",
    same: "The new password must be different from the old one.",
    net: "Couldn't connect. Check your internet and try again.",
    fail: "Couldn't change the password. Please try again.",
    done: "Password changed ✓ Go back to the app and sign in with your new password."
  };
  var lang = String(navigator.language || "").toLowerCase().indexOf("fa") === 0 ? "fa" : "en";
  var S = lang === "fa" ? FA : EN;
  document.documentElement.lang = lang;
  document.documentElement.dir = lang === "fa" ? "rtl" : "ltr";
  function $(id) { return document.getElementById(id); }
  $("t").textContent = S.t; $("sub").textContent = S.sub;
  $("l1").textContent = S.l1; $("l2").textContent = S.l2; $("b").textContent = S.b;

  // توکن را بخوان و فوراً از آدرس/history پاک کن
  var tokenHash = "", type = "";
  try {
    var q = new URLSearchParams(location.search);
    var h = new URLSearchParams(location.hash.replace(/^#/, ""));
    tokenHash = q.get("token_hash") || h.get("token_hash") || "";
    type = q.get("type") || h.get("type") || "";
    history.replaceState(null, "", location.pathname);
  } catch (e) { /* ignore */ }

  function say(text, cls) { var m = $("m"); m.textContent = text || ""; m.className = "msg" + (cls ? " " + cls : ""); }
  var f = $("f");
  if (!/^[A-Za-z0-9_-]{8,256}$/.test(tokenHash) || type !== "recovery") {
    f.hidden = true; $("sub").hidden = true; say(S.badlink, "err"); return;
  }

  var access = null; // نشستِ کوتاه‌عمر فقط در حافظه (هرگز در storage/کوکی نمی‌رود)
  var busy = false;

  function call(method, path, body, bearer) {
    var ctl = new AbortController();
    var tm = setTimeout(function () { ctl.abort(); }, 20000);
    var headers = { apikey: CFG.k, "Content-Type": "application/json" };
    headers.Authorization = "Bearer " + (bearer || CFG.k);
    return fetch(CFG.u + path, {
      method: method, headers: headers, body: body ? JSON.stringify(body) : undefined,
      credentials: "omit", cache: "no-store", referrerPolicy: "no-referrer", signal: ctl.signal
    }).then(function (r) {
      clearTimeout(tm);
      return r.json().catch(function () { return {}; }).then(function (j) { return { ok: r.ok, status: r.status, j: j || {} }; });
    }, function (e) { clearTimeout(tm); throw e; });
  }
  function codeOf(r) { return String((r.j && (r.j.error_code || r.j.code)) || "").toLowerCase(); }

  function verify() {
    if (access) return Promise.resolve(true);
    return call("POST", "/auth/v1/verify", { type: "recovery", token_hash: tokenHash }).then(function (r) {
      if (!r.ok || !r.j.access_token) { say(S.expired, "err"); return false; }
      access = r.j.access_token; tokenHash = ""; return true;
    });
  }
  function update(pw) {
    return call("PUT", "/auth/v1/user", { password: pw }, access).then(function (r) {
      if (r.ok) return true;
      var c = codeOf(r);
      if (c === "weak_password") say(S.weak, "err");
      else if (c === "same_password") say(S.same, "err");
      else if (r.status === 401 || r.status === 403) { access = null; say(S.expired, "err"); }
      else say(S.fail, "err");
      return false;
    });
  }

  f.addEventListener("submit", function (ev) {
    ev.preventDefault();
    if (busy) return;
    var p1 = $("p1").value, p2 = $("p2").value;
    if (p1.length < 8) { say(S.short, "err"); return; }
    if (p1 !== p2) { say(S.mismatch, "err"); return; }
    busy = true; $("b").disabled = true; $("b").textContent = S.busy; say("");
    verify().then(function (ok) { return ok ? update(p1) : false; }).then(function (done) {
      if (done) {
        var t = access; access = null;
        f.hidden = true; $("sub").hidden = true; say(S.done, "ok");
        $("p1").value = ""; $("p2").value = "";
        call("POST", "/auth/v1/logout?scope=local", null, t).catch(function () {});
      }
    }).catch(function () { say(S.net, "err"); }).then(function () {
      busy = false; $("b").disabled = false; $("b").textContent = S.b;
    });
  });
})();
</script>
</body>
</html>`;

/** GET|HEAD /reset-password  (فقط همین صفحه‌ی ثابت؛ هیچ داده‌ی کاربری/توکنی سمتِ Worker پردازش نمی‌شود) */
export function handleResetPassword(request, env) {
  if (request.method !== "GET" && request.method !== "HEAD") {
    return new Response("method not allowed", { status: 405, headers: { Allow: "GET, HEAD", "Cache-Control": "no-store" } });
  }
  const cfg = resetConfig(env);
  if (!cfg) {
    return new Response("password reset is not available", { status: 503, headers: { "Cache-Control": "no-store", "X-Robots-Tag": "noindex" } });
  }
  const nonce = nonceHex();
  const cfgJson = JSON.stringify({ u: cfg.origin, k: cfg.key })
    .replace(/</g, "\\u003c").replace(/\u2028/g, "\\u2028").replace(/\u2029/g, "\\u2029");
  const html = PAGE.split("__NONCE__").join(nonce).replace("__CFG__", () => cfgJson);
  return new Response(request.method === "HEAD" ? null : html, {
    status: 200,
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": "no-store",
      "Content-Security-Policy":
        `default-src 'none'; script-src 'nonce-${nonce}'; style-src 'nonce-${nonce}'; connect-src ${cfg.origin}; ` +
        "img-src 'none'; form-action 'none'; base-uri 'none'; frame-ancestors 'none'",
      "X-Frame-Options": "DENY",
      "X-Content-Type-Options": "nosniff",
      "Referrer-Policy": "no-referrer",
      "Cross-Origin-Opener-Policy": "same-origin",
      "X-Robots-Tag": "noindex, nofollow",
    },
  });
}
