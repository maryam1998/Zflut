#!/usr/bin/env python3
"""🚀 ایجنت راهنمای انتشار (قانون‌محور، بدون AI و بدون هزینه). کد را فقط می‌خواند.
۱) بررسی آمادگی کد  ۲) قدم بعدی انتشار  ۳) رصد تغییر صفحه‌های رسمی قوانین
پیشرفت: متغیر PUBLISH_DONE در GitHub (مثلاً: 1,2,3). بدون GH_TOKEN فقط چاپ می‌کند.
"""
import hashlib, html, json, os, re, subprocess, tempfile, urllib.request
from datetime import date

TITLE = "🚀 ایجنت راهنمای انتشار"
STEPS = [
    ("1", "دامنه‌ی اختصاصی برای Worker بگیر و بدون VPN روی اینترنت ایران تست کن."),
    ("2", "صفحه‌ی حریم خصوصی (docs/publish/PRIVACY-fa.md) را تکمیل و آنلاین کن."),
    ("3", "حساب توسعه‌دهنده در بازار و مایکت بساز و احراز هویت و شبا را تکمیل کن."),
    ("4", "در هر دو پنل محصول بساز: pro_1m, pro_3m, pro_6m, pro_12m, pro_12m_eb (قیمت پنل = ریال)."),
    ("5", "Secretهای گیت‌هاب: BAZAAR_RSA_KEY و MYKET_RSA_KEY."),
    ("6", "Secretهای Worker: MYKET_ACCESS_TOKEN، BAZAAR_CLIENT_ID، BAZAAR_CLIENT_SECRET، BAZAAR_REFRESH_TOKEN."),
    ("7", "Actions → Build Markets؛ نصب روی گوشی و تست خرید واقعی در هر دو مارکت."),
    ("8", "تست بازیابی: بعد از پرداخت اینترنت را قطع کن، اپ را ببند و دوباره باز کن."),
    ("9", "آیکون، اسکرین‌شات، توضیحات و دلیل هر مجوز حساس را آماده و ارسال کن."),
    ("10", "بعد از تأیید: آمار فروش و هزینه‌ی AI را هفته‌ای بررسی کن."),
]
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

def checks():
    main, gradle = read("lib/main.dart"), read("android/app/build.gradle.kts")
    wf = read(".github/workflows/build-markets.yml")
    priv = read("docs/publish/PRIVACY-fa.md")
    backend = read("lib/core/config/backend_config.dart")
    return [
        ("پرداخت مارکت به اپ وصل است", "MarketBilling.start" in main),
        ("کلیدهای RSA به بیلد داده می‌شوند", "BAZAAR_RSA_KEY" in wf and "MYKET_RSA_KEY" in wf),
        ("flavorهای bazaar و myket", 'create("bazaar")' in gradle and 'create("myket")' in gradle),
        ("متن حریم خصوصی تکمیل شده", bool(priv) and "[تکمیل" not in priv),
        ("دامنه‌ی سرور workers.dev نیست", bool(backend) and ".workers.dev'" not in backend),
    ]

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
    nxt = next((s for s in STEPS if s[0] not in done), None)
    out = [f"به‌روزرسانی: {date.today()}", "", "## ▶️ قدم بعدی",
           f"**{nxt[0]}.** {nxt[1]}" if nxt else "همه‌ی قدم‌ها انجام شده ✅",
           "", "## بررسی کد"]
    out += [f"- {'✅' if ok else '❌'} {name}" for name, ok in checks()]
    out += ["", "## همه‌ی قدم‌ها"] + [f"- [{'x' if i in done else ' '}] {i}. {t}" for i, t in STEPS]
    out += ["", "بعد از هر قدم: Settings → Secrets and variables → Actions → Variables → `PUBLISH_DONE`",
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
           "-f", f"title=🔔 تغییر در صفحه‌های قوانین انتشار ({date.today()})",
           "-f", "body=" + "\n".join(changed))

if __name__ == "__main__":
    main()
