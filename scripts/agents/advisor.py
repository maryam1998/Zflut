#!/usr/bin/env python3
"""مشاور فنی، مالی و زیرساخت ALL LING ONE.

فقط می‌خواند و پیشنهاد می‌دهد؛ چیزی نمی‌خرد، نصب نمی‌کند و تغییر نمی‌دهد. مدل AI صدا نمی‌زند.
تنها نوشتن: یک Issue ثابت، و فقط وقتی پیشنهادها عوض شده باشند.
"""
import datetime
import hashlib
import json
import os
import pathlib
import re
import subprocess
import tempfile
import urllib.request

import ai_cost

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TITLE = "🧭 مشاور فنی، مالی و زیرساخت ALL LING ONE"
CAT = json.loads((HERE / "advisor_catalog.json").read_text(encoding="utf-8"))
UNKNOWN = "نامشخص"


def flag(name):
    return os.environ.get(name, "").strip().lower() in ("yes", "true", "1", "بله")


def read(path):
    try:
        return (ROOT / path).read_text(encoding="utf-8")
    except OSError:
        return ""


# ---------------- خواندن واقعیت‌ها ----------------
def get_json(url):
    req = urllib.request.Request(url, headers={"accept": "application/dns-json", "User-Agent": "allingone-advisor"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def domain_state():
    """unknown | no_dns | other_dns | no_api | ok"""
    try:
        j = get_json(f"https://cloudflare-dns.com/dns-query?name={CAT['domain']}&type=NS")
    except (OSError, ValueError):
        return "unknown"
    ns = [a.get("data", "").lower().rstrip(".") for a in j.get("Answer", []) if a.get("type") == 2]
    if not ns:
        return "no_dns" if j.get("Status") in (0, 3) else "unknown"
    if not all(n.endswith(".ns.cloudflare.com") for n in ns):
        return "other_dns"
    try:
        req = urllib.request.Request(f"https://{CAT['api_host']}/health", headers={"User-Agent": "allingone-advisor"})
        with urllib.request.urlopen(req, timeout=20) as r:
            return "ok" if r.status == 200 else "no_api"
    except OSError:
        return "no_api"


def app_uses_domain():
    files = [read("lib/core/config/backend_config.dart"),
             read("android/app/src/main/java/com/linglearn/app/overlay/BackendConfig.java")]
    return all(f"https://{CAT['api_host']}" in f for f in files)


def backup_age_days(now):
    """سن آخرین بکاپ موفق به روز؛ None = خوانده نشد، -1 = هیچ بکاپ موفقی نیست."""
    try:
        p = subprocess.run(["gh", "run", "list", "--repo", os.environ.get("REPO", ""), "--workflow", "backup-data.yml",
                            "--status", "success", "--limit", "1", "--json", "createdAt"], capture_output=True, text=True)
    except OSError:
        return None
    if p.returncode:
        return None
    try:
        runs = json.loads(p.stdout)
        if not runs:
            return -1
        t = datetime.datetime.fromisoformat(runs[0]["createdAt"].replace("Z", "+00:00"))
        return (now - t).total_seconds() / 86400
    except (ValueError, KeyError):
        return None


def facts(now):
    data = ai_cost.collect(now)
    f = {"errors": data.get("errors", {}), "domain": domain_state(), "app_domain": app_uses_domain(),
         "backup": backup_age_days(now), "rate": 0, "users30": None, "pro": None, "buys": None,
         "peak": {}, "db_mb": None, "ai30_usd": None, "ds_balance": None}
    token = os.environ.get("CF_READONLY_TOKEN", "").strip()
    account = os.environ.get("CLOUDFLARE_ACCOUNT_ID", "").strip()
    m = re.search(r'database_id\s*=\s*"([\w-]+)"', read("wrangler.toml"))

    def one(sql, params=()):
        if not (token and account and m):
            return None
        rows, err, _ = ai_cost.d1(token, account, m.group(1), sql, params)
        return None if err or not rows else rows[0]

    ms = int(now.timestamp() * 1000)
    r = one("SELECT v FROM admin_settings WHERE k = 'usd_toman'")
    try:
        f["rate"] = int(float(r["v"])) if r else 0
    except (ValueError, KeyError):
        pass
    for key, sql, params in (
            ("users30", "SELECT COUNT(DISTINCT user_id) n FROM devices WHERE last_seen >= ?1", (ms - 30 * 86400000,)),
            ("pro", "SELECT COUNT(*) n FROM entitlements WHERE plan = 'pro' AND (pro_until IS NULL OR pro_until > ?1)", (ms,)),
            ("buys", "SELECT COUNT(*) n FROM iap_purchases WHERE granted = 1", ())):
        row = one(sql, params)
        f[key] = row["n"] if row else None

    for label, src, field, limit in (("درخواست روزانه", "workers", "requests", 100_000),
                                     ("خواندن روزانه‌ی دیتابیس", "d1use", "rowsRead", 5_000_000),
                                     ("نوشتن روزانه‌ی دیتابیس", "d1use", "rowsWritten", 100_000)):
        if data.get(src) is not None:
            days = {}
            for x in data[src]:
                d = x["dimensions"]["date"]
                days[d] = days.get(d, 0) + (x["sum"][field] or 0)
            f["peak"][label] = max(days.values(), default=0) * 100 / limit
    if data.get("d1size") is not None:
        f["db_mb"] = max((x["max"]["databaseSizeBytes"] or 0 for x in data["d1size"]), default=0) / 1048576
    if data.get("usage") is not None:
        f["ai30_usd"] = sum(x["cost"] or 0 for x in data["usage"] if not x["cached"]) / 1e6
    for b in data.get("balance") or []:
        if b.get("currency") == "USD":
            f["ds_balance"] = float(b.get("total_balance") or 0)
    return f


# ---------------- تصمیم‌گیری ----------------
def price(key, rate, now):
    s = CAT["services"][key]
    checked = datetime.date.fromisoformat(CAT["checked"])
    stale = " ⚠️ این قیمت قدیمی شده؛ قبل از خرید از لینک تأیید کن." if (now.date() - checked).days > 45 else ""
    if "toman_month" in s:
        v = s["toman_month"]
        text = f"ماهانه {v:,} تومان، سالانه {v * 12:,} تومان (بدون IP و فضای بکاپ)"
    else:
        v = s.get("usd_month") or s["usd_once"]
        once = "usd_once" in s
        conv = (lambda d: f"{d} دلار (حدود {d * rate:,} تومان)") if rate else (lambda d: f"{d} دلار (نرخ دلار را در پنل ذخیره کن)")
        text = f"یک بار {conv(v)}؛ هزینه‌ی ماهانه بسته به مصرف است" if once else f"ماهانه {conv(v)}، سالانه {conv(v * 12)}"
    return f"{text}. تاریخ بررسی: {CAT['checked']}.{stale}"


def rec(key, order, title, problem, why, what, where, cost, plan, use, steps, test, rollback):
    return {"key": key, "order": order, "title": title, "fields": [
        ("مشکل یا نیاز", problem), ("چرا الان", why), ("چه چیزی تهیه کنم", what), ("از کجا", where),
        ("قیمت و تاریخ", cost), ("پلن مناسب", plan), ("کاربرد", use), ("آموزش، مرحله‌به‌مرحله", steps),
        ("آزمایش موفقیت", test), ("بازگشت در صورت خطا", rollback)]}


FREE = "خریدی لازم نیست."


def decide(f, now):
    out = []
    pay_blocked, unstable = flag("ADVISOR_CANNOT_PAY"), flag("ADVISOR_SERVICE_UNSTABLE")
    rate, api = f["rate"], CAT["api_host"]
    s = CAT["services"]
    pay_note = ("پرداخت خارجی: کارت بانکی ایران پذیرفته نمی‌شود. قبل از خرید مطمئن شو روش پرداخت و حساب تو "
                "با قوانین سرویس و تحریم سازگار است؛ وگرنه نخر و متغیر ADVISOR_CANNOT_PAY را yes بگذار.")

    if not f["peak"] or f["users30"] is None:
        out.append(rec("access", 0, "دسترسی خواندنی مشاور را وصل کن",
                       "مشاور بخشی از مصرف واقعی را نمی‌بیند.", "بدون آن نمی‌تواند درباره‌ی خرید درست تصمیم بگیرد.",
                       "یک توکن فقط‌خواندنی.", "https://dash.cloudflare.com/profile/api-tokens", FREE, "رایگان",
                       "فقط دیدن آمار و دیتابیس.",
                       ["در صفحه‌ی بالا Create Token و بعد Create Custom Token را بزن.",
                        "دو مجوز بده: Account → D1 → Read و Account → Account Analytics → Read.",
                        "توکن را کپی کن.",
                        "در گیت‌هاب: Settings → Secrets and variables → Actions → New repository secret.",
                        "نام CF_READONLY_TOKEN؛ مقدار را بچسبان و Add secret را بزن."],
                       "Actions → Agent - Advisor → Run workflow؛ این کارت باید ناپدید شود.",
                       "توکن را از صفحه‌ی Cloudflare حذف کن؛ اپ تغییری نمی‌کند."))

    if f["backup"] is not None and (f["backup"] < 0 or f["backup"] > 2):
        why = "هیچ بکاپ موفقی ثبت نشده است." if f["backup"] < 0 else f"آخرین بکاپ موفق {f['backup']:.0f} روز پیش بوده است."
        out.append(rec("backup", 1, "بکاپ شبانه را درست کن", "از اطلاعات کاربران نسخه‌ی تازه نداریم.", why,
                       "خرید لازم نیست؛ دو Secret برای بکاپ.", "تب Actions و Settings همین ریپو", FREE, "رایگان",
                       "کپی رمزشده‌ی D1 و Supabase برای بازیابی.",
                       ["در Supabase دکمه‌ی Connect را بزن و آدرس Session pooler (پورت 5432) را بردار.",
                        "در گیت‌هاب: Settings → Secrets and variables → Actions.",
                        "Secret به نام SUPABASE_DB_URL بساز (همان آدرس، با رمز دیتابیس).",
                        "Secret به نام BACKUP_PASSPHRASE بساز و آن را بیرون از گیت‌هاب هم یادداشت کن. اگر از قبل هست، عوضش نکن.",
                        "Actions → Backup data → Run workflow."],
                       "اجرا سبز شود و در Releases فایل backup-تاریخ دیده شود. راهنمای بازیابی: docs/BACKUP.md",
                       "بکاپ فقط می‌خواند؛ اگر خطا داد چیزی خراب نمی‌شود. متن خطا را برای Claude بفرست."))

    over = [f"{k} {v:.0f}٪" for k, v in f["peak"].items() if v >= 70]
    if f["db_mb"] is not None and f["db_mb"] >= 350:
        over.append(f"حجم دیتابیس {f['db_mb']:.0f} از ۵۰۰ مگابایت")
    paid_cf = os.environ.get("CF_PLAN", "").strip().lower() == "paid"
    need_pay = bool(over) and not paid_cf
    if need_pay and not pay_blocked:
        out.append(rec("cf_paid", 2, "Cloudflare را ارتقا بده", "نزدیک سقف پلن رایگان هستیم.", "، ".join(over),
                       s["cf_paid"]["name"], f"{s['cf_paid']['link']} (قیمت: {s['cf_paid']['info']})",
                       price("cf_paid", rate, now), "Workers Paid (نه پلن Pro دامنه). " + pay_note,
                       "اجرای سرور اپ و دیتابیس D1 با سقف بالاتر.",
                       ["وارد داشبورد Cloudflare شو.", "منوی Workers & Pages و بعد Plans را باز کن.",
                        "Workers Paid را انتخاب و پرداخت را کامل کن.",
                        "در گیت‌هاب: Settings → Secrets and variables → Actions → Variables، متغیر CF_PLAN با مقدار paid بساز."],
                       "در داشبورد، پلن Paid دیده شود و اپ مثل قبل کار کند.",
                       "از همان صفحه‌ی Plans اشتراک را لغو کن؛ قبلش مطمئن شو مصرف زیر سقف رایگان است."))

    if f["users30"] is not None and f["users30"] >= 35_000 and os.environ.get("SUPABASE_PLAN", "").lower() != "pro":
        if pay_blocked:
            need_pay = True
        else:
            out.append(rec("supabase_pro", 2, "Supabase را ارتقا بده", "کاربران به سقف رایگان نزدیک‌اند.",
                           f"{f['users30']:,} کاربر فعال در ۳۰ روز؛ سقف رایگان ۵۰٬۰۰۰ است.", s["supabase_pro"]["name"],
                           s["supabase_pro"]["link"], price("supabase_pro", rate, now), "Pro. " + pay_note,
                           "ورود کاربران و همگام‌سازی.",
                           ["وارد داشبورد Supabase شو.", "Organization و بعد Billing را باز کن.", "Upgrade to Pro را بزن.",
                            "متغیر SUPABASE_PLAN با مقدار pro در گیت‌هاب بساز."],
                           "ورود و همگام‌سازی را در اپ امتحان کن.", "از همان صفحه‌ی Billing به Free برگرد."))

    if f["ds_balance"] is not None and f["ds_balance"] < 2 and not pay_blocked:
        out.append(rec("deepseek", 3, "موجودی DeepSeek رو به پایان است", "ترجمه و AI ممکن است به سرویس‌های دیگر برود.",
                       f"موجودی {f['ds_balance']:.2f} دلار است.", s["deepseek"]["name"], s["deepseek"]["link"],
                       price("deepseek", rate, now), "شارژ کم، بدون شارژ خودکار. " + pay_note, "پاسخ‌های AI اپ.",
                       ["وارد سایت شو و با همان حساب قبلی لاگین کن.", "Top up را باز کن و مبلغ کم انتخاب کن.",
                        "کلید قبلی را عوض نکن."],
                       "موجودی تازه در سایت دیده شود و یک ترجمه در اپ امتحان کن.",
                       "شارژ معمولاً برگشت‌پذیر نیست؛ برای همین کم شارژ کن."))

    if unstable or (need_pay and pay_blocked):
        why = "نوشته‌ای سرویس فعلی ناپایدار است." if unstable else "ارتقا لازم است ولی پرداخت خارجی ممکن نیست: " + "، ".join(over)
        out.append(rec("trial", 2, "یک سرور آزمایشی ایرانی بساز (هنوز مهاجرت نکن)", "جایگزین آزمایش‌نشده داریم.", why,
                       s["liara_vps"]["name"], f"{s['liara_vps']['link']} (تعرفه: {s['liara_vps']['info']})",
                       price("liara_vps", rate, now), "۲ گیگ رم، ۱ هسته، اوبونتو؛ پرداخت ساعتی و تومانی.",
                       "اجرای آزمایشی همان سرور اپ (پوشه‌ی server). Groq و Gemini از ایران جواب نمی‌دهند.",
                       ["در سایت لیارا ثبت‌نام کن و کیف پول را کم شارژ کن.", "سرور مجازی لینوکس ۲ گیگ بساز.",
                        "فقط با داده‌ی ساختگی کار کن؛ هیچ اطلاعات کاربر و Secret واقعی روی آن نگذار.",
                        "این کارت و docs/MIGRATION.md بخش ۹ را برای Claude بفرست تا دستورها را یکی‌یکی بدهد."],
                       "آدرس سرور آزمایشی به /health جواب ok بدهد و یک ماه پایدار بماند.",
                       "سرور آزمایشی را حذف کن؛ اپ و Cloudflare دست نخورده‌اند."))

    d = f["domain"]
    domain_common = ("خرید لازم نیست (دامنه را داری).", "Cloudflare پلن Free", )
    if d == "other_dns":
        out.append(rec("dns", 4, f"دامنه‌ی {CAT['domain']} را به Cloudflare وصل کن", "اپ به آدرس workers.dev وابسته است.",
                       "با دامنه‌ی خودت، تغییر سرور در آینده فقط با DNS ممکن می‌شود.", "خرید لازم نیست.",
                       "https://dash.cloudflare.com و https://nic.ir", domain_common[0], domain_common[1],
                       "مدیریت آدرس دامنه.",
                       ["اگر روی دامنه سایت یا ایمیل داری، اول از همه‌ی رکوردهای فعلی عکس بگیر.",
                        f"در Cloudflare دکمه‌ی Add a domain را بزن، {CAT['domain']} را بنویس و Free را انتخاب کن.",
                        "رکوردها را با عکس مقایسه کن (مخصوصاً MX برای ایمیل).",
                        "دو Nameserver که Cloudflare می‌دهد را کپی کن.",
                        "در nic.ir وارد حساب شو، دامنه را باز کن، Nameserverهای قبلی را یادداشت و با این دو عوض کن."],
                       "تا ۲۴ ساعت یا بیشتر صبر کن؛ Cloudflare باید دامنه را Active نشان دهد.",
                       "در nic.ir همان Nameserverهای قبلی را برگردان."))
    elif d == "no_api":
        out.append(rec("apihost", 4, f"آدرس {api} را به سرور اپ بده", "دامنه روی Cloudflare است ولی آدرس API ندارد.",
                       "پیش‌نیاز انتشار اپ با دامنه‌ی خودت است.", "خرید لازم نیست.",
                       "https://developers.cloudflare.com/workers/configuration/routing/custom-domains/",
                       domain_common[0], domain_common[1], "همان سرور فعلی با آدرس خودت.",
                       ["داشبورد Cloudflare → Workers & Pages → phrasebook-api.",
                        "Settings → Domains & Routes → Add → Custom Domain.", f"بنویس {api} و Add Custom Domain را بزن.",
                        "آدرس workers.dev را خاموش نکن؛ نسخه‌های قدیمی اپ به آن وصل‌اند."],
                       f"در مرورگر https://{api}/health را باز کن؛ باید پاسخ سالم بدهد.",
                       "از همان صفحه Custom Domain را حذف کن."))
    elif d == "ok" and not f["app_domain"]:
        out.append(rec("app", 4, "اپ را با دامنه‌ی خودت منتشر کن", "اپ هنوز آدرس workers.dev را دارد.",
                       f"{api} آماده است.", "خرید لازم نیست.", "گفت‌وگو با Claude یا برنامه‌نویس", FREE, "—",
                       "امکان تغییر سرور بدون آپدیت اضطراری.",
                       [f"این جمله را برای Claude بفرست: «آدرس بک‌اند در Dart و اندروید را https://{api} کن، "
                        "قالب ایمیل و Redirect URL لازم در Supabase را هم بگو، و workers.dev فعال بماند.»",
                        "زیپ را اعمال کن و نسخه‌ی آزمایشی بساز."],
                       "ورود، بازیابی رمز، ترجمه، خرید و همگام‌سازی را در نسخه‌ی آزمایشی امتحان کن.",
                       "نسخه را منتشر نکن و فایل قبلی را برگردان."))
    elif d == "no_dns":
        out.append(rec("register", 4, f"وضعیت دامنه‌ی {CAT['domain']} را بررسی کن", "دامنه هیچ Nameserver فعالی ندارد.",
                       "تا فعال نشود نمی‌توان از آن استفاده کرد.", "شاید فقط تمدید.", "https://nic.ir", UNKNOWN + " (در nic.ir ببین).",
                       "تمدید همان دامنه", "آدرس اپ.",
                       ["وارد nic.ir شو.", "ببین دامنه به نام تو و تاریخ انقضایش معتبر است.", "اگر منقضی شده، تمدید کن."],
                       "دامنه در nic.ir فعال دیده شود.", "تغییری در اپ ایجاد نمی‌شود."))
    return sorted(out, key=lambda r: r["order"]), need_pay


# ---------------- گزارش ----------------
def status_lines(f, public):
    num = lambda v, unit="": UNKNOWN if v is None else f"{v:,.0f}{unit}"
    lines = []
    if not public:
        usd = f["ai30_usd"]
        ai = UNKNOWN if usd is None else f"{usd:.2f} دلار" + (f" (حدود {usd * f['rate']:,.0f} تومان)" if f["rate"] else "")
        lines += [f"کاربر فعال ۳۰ روز (واقعی): {num(f['users30'])}", f"اشتراک فعال (واقعی): {num(f['pro'])}",
                  f"هزینه‌ی AI در ۳۰ روز (تخمینی): {ai}"]
    peaks = "، ".join(f"{k} {v:.0f}٪" for k, v in f["peak"].items()) or UNKNOWN
    b = f["backup"]
    lines += [f"بیشترین مصرف سقف رایگان در ۷ روز (واقعی): {peaks}",
              f"بزرگ‌ترین دیتابیس D1 (واقعی): {num(f['db_mb'], ' مگابایت')}",
              "حجم دیتابیس Supabase و صورت‌حساب‌ها: نامشخص (پنل مدیریت → مصرف Supabase)",
              "آخرین بکاپ موفق: " + (UNKNOWN if b is None else "هیچ" if b < 0 else f"{b:.0f} روز پیش")]
    if not os.environ.get("RESTORE_TESTED", "").strip():
        lines.append("تمرین بازیابی بکاپ: ثبت نشده (بعد از تمرین، متغیر RESTORE_TESTED را با تاریخ بساز)")
    return lines


ARCHITECTURE = [("اپ Flutter", "صفحه‌ها و داده‌ی روی گوشی", "به Worker وصل می‌شود"),
                ("Cloudflare Worker", "سرور اپ: AI، سهمیه، خرید، پنل", "به D1، Supabase و سرویس‌های AI وصل است"),
                ("D1", "دستگاه، اشتراک، خرید، مصرف، انجمن، کش", "فقط از طریق Worker"),
                ("Supabase", "حساب کاربر و همگام‌سازی", "Worker و نسخه‌های قدیمی اپ"),
                ("GitHub Actions", "ساخت، انتشار، بکاپ، ایجنت‌ها", "کد را به Cloudflare می‌فرستد"),
                ("پوشه‌ی server", "جایگزین آماده برای Worker (آزمایشی)", "راه مهاجرت؛ docs/MIGRATION.md")]


def render(f, recs, now, public):
    out = [f"آخرین تغییر: {now:%Y-%m-%d} (UTC)", ""]
    if not recs:
        out += ["## ✅ فعلاً هیچ کاری نکن", "خریدی لازم نیست."]
        if f["domain"] == "unknown" or f["backup"] is None:
            out.append("توجه: وضعیت دامنه یا بکاپ این بار خوانده نشد.")
    else:
        if not any(r["key"] in ("cf_paid", "supabase_pro", "deepseek", "trial") for r in recs):
            out += ["**فعلاً خرید لازم نیست.**", ""]
        for i, r in enumerate(recs[:2]):
            out += [f"## {'👉 کار اول' if i == 0 else 'کار بعدی'}: {r['title']}", ""]
            for label, value in r["fields"]:
                if isinstance(value, list):
                    out += [f"**{label}:**", ""] + [f"{n}. {x}" for n, x in enumerate(value, 1)] + [""]
                else:
                    out += [f"**{label}:** {value}", ""]
        if len(recs) > 2:
            out += ["## بعداً (هنوز کاری نکن)"] + [f"- {r['title']}" for r in recs[2:]]
    out += ["", "<details><summary>وضعیت پروژه</summary>", ""] + [f"- {x}" for x in status_lines(f, public)]
    out += ["", "</details>", "", "<details><summary>هر سرویس چه می‌کند</summary>", "", "| بخش | کار | ارتباط |", "|---|---|---|"]
    out += [f"| {a} | {b} | {c} |" for a, b, c in ARCHITECTURE]
    out += ["", "</details>", "", "_مشاور چیزی نمی‌خرد و تغییر نمی‌دهد. برای خرید و سیاست‌ها همیشه صفحه‌ی رسمی را تأیید کن. راهنما: docs/ADVISOR.md_"]
    return "\n".join(out) + "\n"


def signature(recs, f):
    """فقط تغییر در «چه کاری باید کرد» گزارش تازه می‌سازد، نه نوسان عددها."""
    arch = read("wrangler.toml")
    bindings = re.findall(r'^\s*(?:binding|database_id|main)\s*=\s*"([^"]+)"', arch, re.M)
    raw = json.dumps([[r["key"] for r in recs], bindings, f["domain"], CAT], ensure_ascii=False)
    return hashlib.sha256(raw.encode()).hexdigest()[:16]


def should_publish(old, sig, now, manual):
    m = re.search(r"<!--advisor:(\w+):(\d{4}-\d\d-\d\d)-->", old)
    if manual or not m or m.group(1) != sig:
        return True
    return (now.date() - datetime.date.fromisoformat(m.group(2))).days >= 30


def main():
    now = datetime.datetime.now(datetime.timezone.utc)
    report = str(HERE / "report.sh")
    old = subprocess.run(["bash", report, "get", TITLE], capture_output=True, text=True, cwd=ROOT)
    if old.returncode:
        raise SystemExit("خواندن گزارش قبلی ناموفق بود: " + old.stderr[-300:])
    f = facts(now)
    recs, _ = decide(f, now)
    sig = signature(recs, f)
    if not should_publish(old.stdout, sig, now, os.environ.get("EVENT") == "workflow_dispatch"):
        print("no change")
        return
    body = render(f, recs, now, os.environ.get("REPO_PRIVATE") == "false") + f"<!--advisor:{sig}:{now:%Y-%m-%d}-->\n"
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md", delete=False) as fh:
        fh.write(body)
    put = subprocess.run(["bash", report, "put", TITLE, fh.name], capture_output=True, text=True, cwd=ROOT)
    os.unlink(fh.name)
    if put.returncode:
        raise SystemExit("ثبت Issue ناموفق بود: " + put.stderr[-300:])
    print("report saved")


if __name__ == "__main__":
    main()
    import advisor_infra  # گزارش مدیریتی زیرساخت (Issue جدا)
    advisor_infra.main(facts)
