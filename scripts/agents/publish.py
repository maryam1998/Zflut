#!/usr/bin/env python3
"""🚀 ایجنت راهنمای انتشار (قانون‌محور، بدون AI و بدون هزینه). کد را فقط می‌خواند.
۱) بررسی آمادگی کد  ۲) قدم بعدی انتشار  ۳) رصد تغییر صفحه‌های رسمی قوانین
پیشرفت: متغیر PUBLISH_DONE در GitHub (مثلاً: 1,2,3). بدون GH_TOKEN فقط چاپ می‌کند.
"""
import hashlib, html, json, os, re, subprocess, tempfile, urllib.request
from datetime import date
import advisor
import jalali

TITLE = "🚀 ایجنت راهنمای انتشار"
# (نام، آدرس، کلیدواژه‌ها؛ خالی = کل متن)
PAGES = [
    ("Google Play: کشورهای مجاز ثبت‌نام", "https://support.google.com/googleplay/android-developer/answer/9306917?hl=en", r"Iran|sanction"),
    ("Android developer verification", "https://developer.android.com/developer-verification", r"sanction|countr|20\d\d"),
    ("بازار: بررسی خرید", "https://developers.cafebazaar.ir/fa/guidelines/in-app-billing/api/validation", ""),
    ("بازار: کارمزد خرید اعتباری", "https://developers.cafebazaar.ir/fa/guidelines/in-app-billing/bnpl", ""),
    ("مایکت: پنل توسعه‌دهندگان", "https://developer.myket.ir/", r"کارمزد|قوانین|درصد"),
]

def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""

def secret(name):
    """فقط «هست/نیست» (از Workflow)؛ مقدارِ Secret هرگز به ایجنت داده نمی‌شود."""
    return {"true": True, "false": False}.get(os.environ.get("HAS_" + name, ""))

def secrets_check(names, how):
    states = {n: secret(n) for n in names}
    missing = [n for n, v in states.items() if v is False]
    ok = False if missing else (None if None in states.values() else True)
    label = "Secretهای گیت‌هاب: " + "، ".join(missing or names)
    return (label, ok, ["GitHub → Settings → Secrets and variables → Actions → New repository secret.",
                        f"این‌ها را بساز: {'، '.join(missing or names)}", how])

def market_build():
    if not (os.environ.get("GH_TOKEN") and os.environ.get("REPO")):
        return None
    try:
        r = gh(f"repos/{os.environ['REPO']}/actions/workflows/build-markets.yml/runs?status=completed&per_page=1",
               "--jq", ".workflow_runs[0].conclusion // \"none\"").strip()
    except (OSError, subprocess.CalledProcessError):
        return None
    return r == "success"

def domain_steps():
    """دامنه خریده شده (advisor_catalog.json)؛ فقط کارِ باقی‌مانده را بر اساس وضعیت واقعی می‌گوید."""
    name, api = advisor.CAT["domain"], advisor.CAT["api_host"]
    state = advisor.domain_state()
    ns = [f"دامنه‌ی {name} را داری؛ خرید لازم نیست. در Cloudflare با Add a domain (پلن Free) اضافه‌اش کن.",
          "دو Nameserver که Cloudflare می‌دهد را در nic.ir بگذار و صبر کن تا Active شود."]
    host = [f"Cloudflare → Workers & Pages → Worker برنامه → Settings → Domains & Routes → Add → Custom domain → {api}"]
    code = [f"آدرس https://{api} را در lib/core/config/backend_config.dart و BackendConfig.java (هر دو یکسان) بگذار و push کن."]
    if state == "ok":
        return code
    if state == "no_api":
        return host + code
    return ns + host + code

def steps():
    """(شماره، عنوان، بررسی‌های خودکار [(نام، نتیجه، راه رفع)]، کارِ دستی [قدم‌ها])"""
    main, gradle = read("lib/main.dart"), read("android/app/build.gradle.kts")
    wf = read(".github/workflows/build-markets.yml")
    priv = read("docs/publish/PRIVACY-fa.md")
    dart = read("lib/core/config/backend_config.dart")
    java = read("android/app/src/main/java/com/linglearn/app/overlay/BackendConfig.java")
    server = read("src/index.js")
    domain_how = domain_steps()
    return [
        ("1", "دامنه‌ی اختصاصی برای Worker",
         [("آدرس سرور در هر دو فایل دیگر workers.dev نیست",
           bool(dart and java) and ".workers.dev" not in re.sub(r"(?m)^\s*(//|\*|/\*).*$", "", dart + "\n" + java), domain_how)],
         ["بدون VPN روی اینترنت ایران تست کن که برنامه به سرور وصل می‌شود."]),
        ("2", "صفحه‌ی حریم خصوصی",
         [("صفحه‌ی /privacy در سرور", '"/privacy"' in server,
           ["مسیر /privacy را به سرور (src/index.js) اضافه کن."]),
          ("متن docs/publish/PRIVACY-fa.md کامل است", bool(priv) and "[تکمیل" not in priv,
           ["docs/publish/PRIVACY-fa.md را باز کن.", "همه‌ی جاهای [تکمیل: …] (نام، ایمیل، تاریخ) را پر کن و push کن.",
            "Actions → Deploy Worker و بعد آدرس /privacy را در مرورگر باز کن."])],
         []),
        ("3", "حساب توسعه‌دهنده در بازار و مایکت", [],
         ["در پنل توسعه‌دهندگان بازار ثبت‌نام کن، احراز هویت و شبا را کامل کن.",
          "همین کار را در developer.myket.ir انجام بده."]),
        ("4", "محصولات در هر دو پنل", [],
         ["در هر پنل محصول یک‌بارمصرف (نه اشتراک) بساز: pro_1m, pro_3m, pro_6m, pro_12m, pro_12m_eb",
          "قیمت‌ها به ریال؛ جدول پایینِ همین Issue را ببین."]),
        ("5", "کلیدهای پرداخت مارکت",
         [("Workflow کلیدهای RSA را به بیلد می‌دهد", "BAZAAR_RSA_KEY" in wf and "MYKET_RSA_KEY" in wf,
           ["در .github/workflows/build-markets.yml هر دو کلید را به --dart-define بده."]),
          secrets_check(["BAZAAR_RSA_KEY", "MYKET_RSA_KEY"], "مقدار = کلید عمومی که در پنل هر مارکت نشان داده می‌شود.")],
         []),
        ("6", "Secretهای Worker برای تأیید خرید", [],
         ["در پوشه‌ی پروژه اجرا کن: npx wrangler secret put NAME",
          "برای این نام‌ها: MYKET_ACCESS_TOKEN، BAZAAR_CLIENT_ID، BAZAAR_CLIENT_SECRET، BAZAAR_REFRESH_TOKEN"]),
        ("7", "ساخت نسخه‌ی مارکت و تست خرید",
         [("پرداخت مارکت به اپ وصل است", "MarketBilling.start" in main,
           ["MarketBilling.start را در lib/main.dart فراخوانی کن."]),
          ("flavorهای bazaar و myket", 'create("bazaar")' in gradle and 'create("myket")' in gradle,
           ["flavorهای bazaar و myket را در android/app/build.gradle.kts تعریف کن."]),
          secrets_check(["KEYSTORE_BASE64", "KEYSTORE_PASSWORD", "KEY_ALIAS", "KEY_PASSWORD",
                         "SUPABASE_URL", "SUPABASE_ANON_KEY", "GOOGLE_WEB_CLIENT_ID"],
                        "کلید امضا (jks) را دو جا پشتیبان بگیر."),
          ("آخرین اجرای Build Markets موفق", market_build(),
           ["Actions → Build Markets → Run workflow.", "اگر قرمز شد، متن خطا را برای رفع بفرست."])],
         ["فایل بیلد را روی گوشی نصب کن و در هر دو مارکت خرید واقعی و لغو پرداخت را تست کن."]),
        ("8", "تست بازیابی خرید", [],
         ["پرداخت کن، بلافاصله اینترنت را قطع کن و اپ را ببند.", "دوباره باز کن و ببین Pro فعال می‌شود."]),
        ("9", "صفحه‌ی فروشگاه و ارسال", [],
         ["آیکون، اسکرین‌شات و توضیحات را آماده کن.",
          "برای هر مجوز حساس (روی برنامه‌ها، ضبط صفحه، اعلان‌ها، میکروفون، دوربین) دلیل بنویس و ارسال کن."]),
        ("10", "پیگیری بعد از تأیید", [], ["آمار فروش و هزینه‌ی AI را هفته‌ای بررسی کن."]),
    ]

def is_done(step, confirmed):
    num, _, auto, manual = step
    return all(ok is True for _, ok, _ in auto) and (not manual or num in confirmed)

def todo(step, confirmed):
    """فقط کم‌وکسری‌های همین قدم، به ترتیبِ انجام."""
    num, title, auto, manual = step
    out = [f"### {num}. {title}"]
    for name, ok, how in auto:
        mark = "✅" if ok is True else ("❔ نامشخص" if ok is None else "❌")
        out.append(f"- {mark} {name} (🤖 خودکار)")
        if ok is not True:
            out += [f"   {n}. {h}" for n, h in enumerate(how, 1)]
    if manual and num not in confirmed:
        out.append(f"- ✋ دستی (بعد از انجام، عدد {num} را به PUBLISH_DONE اضافه کن):")
        out += [f"   {n}. {h}" for n, h in enumerate(manual, 1)]
    return out + [""]

def fingerprint(url, pattern):
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept-Language": "en"})
        with urllib.request.urlopen(req, timeout=25) as r:
            raw = r.read(2_000_000).decode("utf-8", "ignore")
    except Exception:
        return None
    raw = re.sub(r"(?is)<(script|style|noscript)[^>]*>.*?</\1>", " ", raw)
    lines = [" ".join(x.split()) for x in html.unescape(re.sub(r"<[^>]+>", "\n", raw)).split("\n")]
    lines = [x for x in lines if x and (not pattern or re.search(pattern, x, re.I))]
    return hashlib.sha256("\n".join(sorted(set(lines))).encode()).hexdigest()[:16] if lines else None

def gh(*args):
    return subprocess.run(["gh", "api", *args], capture_output=True, text=True, check=True).stdout

def main():
    online = bool(os.environ.get("GH_TOKEN") and os.environ.get("REPO"))
    old = {}
    if online:
        body = subprocess.run(["bash", "scripts/agents/report.sh", "get", TITLE], capture_output=True, text=True, check=True).stdout
        m = re.search(r"<!--state (.*?)-->", body)
        if m:
            try: old = json.loads(m.group(1))
            except ValueError: pass
    done = set(re.findall(r"\d+", os.environ.get("PUBLISH_DONE", "")))
    state, rows, changed = dict(old), [], []
    for name, url, pat in PAGES:
        fp = fingerprint(url, pat)
        if fp is None:
            status = "⚠️ خوانده نشد؛ دستی ببین"
        elif url not in old:
            status = "ثبت اولیه"
        elif old[url] != fp:
            status = "🔔 تغییر کرده"
            changed.append(f"- [{name}]({url})")
        else:
            status = "بدون تغییر"
        if fp: state[url] = fp
        rows.append(f"| [{name}]({url}) | {status} |")
    all_steps = steps()
    finished = [x for x in all_steps if is_done(x, done)]
    missing = [x for x in all_steps if not is_done(x, done)]
    out = [f"به‌روزرسانی: {date.today()}", "",
           f"## پیشرفت: {len(finished)} از {len(all_steps)}", "", "## ▶️ قدم بعدی"]
    out += todo(missing[0], done) if missing else ["همه‌ی قدم‌ها انجام شده ✅", ""]
    if missing[1:]:
        out += ["## ❌ بقیه‌ی کم‌وکسری‌ها", ""]
        for x in missing[1:]:
            out += todo(x, done)
    out += ["## همه‌ی قدم‌ها"]
    out += [f"- [{'x' if is_done(x, done) else ' '}] {x[0]}. {x[1]}" for x in all_steps]
    out += ["", "کارهای دستی: Settings → Secrets and variables → Actions → Variables → `PUBLISH_DONE` "
            "(مثلاً 3,4) و بعد Actions → Agent - Publish guide → Run workflow.",
            "", "## رصد قوانین", "| صفحه | وضعیت |", "|---|---|", *rows,
            "", "تغییر صفحه به معنی تغییر قانون نیست؛ خودت متن را بخوان.",
            ""]
    guide = read("docs/publish/GUIDE-fa.md")
    if guide:
        out += ["---", "", guide, ""]
    else:
        out += ["⚠️ فایل docs/publish/GUIDE-fa.md پیدا نشد.", ""]
    out += ["<!--state " + json.dumps(state) + "-->"]
    text = "\n".join(out) + "\n"
    if not online:
        print(text); return
    with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as f:
        f.write(text)
    subprocess.run(["bash", "scripts/agents/report.sh", "put", TITLE, f.name], check=True)
    if changed:  # Issue تازه = اعلان برای کسانی که ریپو را Watch کرده‌اند
        gh("-X", "POST", f"repos/{os.environ['REPO']}/issues",
           "-f", f"title=🔔 تغییر در صفحه‌های قوانین انتشار ({jalali.add(str(date.today()))})",
           "-f", "body=" + "\n".join(changed))

if __name__ == "__main__":
    main()
