#!/usr/bin/env python3
"""گزارش مدیریتی زیرساخت: آیا انتقال به سرویس ایرانی (پرداخت تومانی) می‌صرفد؟

فقط می‌خواند و محاسبه می‌کند. تنها نوشتن: یک Issue ثابت.
قیمت‌ها و فرض‌ها در advisor_infra.json هستند؛ نامشخص‌ها صفر حساب نمی‌شوند.
"""
import datetime
import hashlib
import json
import math
import os
import pathlib
import re
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
TITLE = "📊 گزارش مدیریتی زیرساخت و انتقال به سرویس ایرانی ALL LING ONE"
DATA = json.loads((HERE / "advisor_infra.json").read_text(encoding="utf-8"))
PRICES = json.loads((HERE / "ai_cost_prices.json").read_text(encoding="utf-8"))
UNKNOWN = "نامشخص"


def reseller():
    """(ورودی، خروجی) تومان برای هر ۱ میلیون توکن."""
    return next(((o[3], o[4]) for o in PRICES["offers"] if o[0] == DATA["ai_reseller"] and o[3]), None)


def scenario(users):
    """محاسبه‌ی ماهانه برای «کاربر ثبت‌نام‌شده»."""
    a = DATA["assume"]
    mau = users * a["mau_of_registered"]
    dau = mau * a["dau_of_mau"]
    day = dau * a["api_req_per_dau_day"]
    month = day * 30
    s = {"users": users, "mau": mau, "concurrent": mau * a["concurrent_of_mau"], "month_req": month,
         "d1_mb": a["d1_mb_base"] + users * a["d1_kb_per_registered"] / 1024,
         "sb_mb": users * a["supabase_kb_per_registered"] / 1024,
         "sb_egress": mau * a["supabase_egress_mb_per_mau"] / 1024,
         "api_gb": mau * a["api_egress_mb_per_mau"] / 1024}
    reads, writes = day * a["d1_rows_read_per_req"], day * a["d1_rows_written_per_req"]

    cf = 0.0
    if day > 100_000 or reads > 5_000_000 or writes > 100_000 or s["d1_mb"] > 500:
        cf = (5 + max(0, month - 10e6) / 1e6 * 0.30 + max(0, reads * 30 - 25e9) / 1e6 * 0.001
              + max(0, writes * 30 - 50e6) / 1e6 * 1.00 + max(0, s["d1_mb"] / 1024 - 5) * 0.75)
    sb = 0.0
    if mau > 50_000 or s["sb_mb"] > 500 or s["sb_egress"] > 5:
        sb = (25 + max(0, mau - 100_000) * 0.00325 + max(0, s["sb_mb"] / 1024 - 8) * 0.125
              + max(0, s["sb_egress"] - 250) * 0.09)
    s["cf_usd"], s["sb_usd"] = cf, sb

    calls = mau * a["pro_of_mau"] * a["ai_req_per_pro_month"]
    ds = PRICES["paid"]["deepseek"]["now"]  # ساعت ارزان؛ هم‌پایه با تعرفه‌ی فروشنده‌ها
    s["ai_usd"] = calls * (a["ai_in_tok"] * ds[0] + a["ai_out_tok"] * ds[1]) / 1e6
    r = reseller()
    s["ai_toman"] = None if r is None else calls * (a["ai_in_tok"] * r[0] + a["ai_out_tok"] * r[1]) / 1e6

    li = DATA["liara"]
    size = li["sizes"][str(users)]
    s["iran_infra"] = size["vps"] * size["vps_n"] + size["db"] + li["ipv4"] * size["vps_n"] + s["api_gb"] * li["download_gb"]
    s["iran_label"] = size["label"]
    return s


def costs(s, rate):
    """سه حالت به تومان در ماه؛ None = بدون نرخ دلار قابل محاسبه نیست."""
    def toman(usd):
        if usd == 0:
            return 0
        return usd * rate if rate else None

    def add(*xs):
        return None if any(x is None for x in xs) else sum(xs)

    base = toman(s["cf_usd"] + s["sb_usd"])
    return {"a": add(base, toman(s["ai_usd"])),
            "b": add(s["iran_infra"], s["ai_toman"]),
            "c": add(base, s["ai_toman"])}


def money(v):
    return UNKNOWN + " (نرخ دلار لازم است)" if v is None else f"{math.ceil(v / 1000) * 1000:,.0f}"


def table(head, rows):
    cell = lambda x: str(x).replace("|", "/").replace("\n", " ")
    return (["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
            + ["| " + " | ".join(cell(c) for c in r) + " |" for r in rows] + [""])


def render(f, now, public):
    rate = f.get("rate") or 0
    age = (now.date() - datetime.date.fromisoformat(DATA["checked"])).days
    all_s = [(scenario(u), None) for u in DATA["scenarios"]]
    all_s = [(s, costs(s, rate)) for s, _ in all_s]
    src = DATA["sources"]
    out = [f"آخرین تغییر: {now:%Y-%m-%d} (UTC) | تاریخ بررسی قیمت‌ها: {DATA['checked']}", ""]
    if age > 45:
        out += [f"⚠️ قیمت‌ها {age} روز قدیمی‌اند؛ قبل از هر تصمیم از صفحه‌ی رسمی تأیید کن.", ""]

    out += ["## خلاصه و پیشنهاد نهایی",
            "- **Cloudflare و Supabase فعلاً بمانند.** تا وقتی مصرف زیر سقف رایگان است، هر سرور ایرانی گران‌تر است.",
            "- **اولین کار کم‌خطر:** یک نسخه‌ی دوم رمزشده‌ی بکاپ در فضای ابری ایرانی.",
            "- **آزمایش:** یک فروشنده‌ی AI تومانی با شارژ کم، فقط با متن ساختگی، وقتی پرداخت دلاری مشکل شد.",
            "- **مهاجرت کامل:** فقط اگر سرویس فعلی در دسترس نبود یا پرداخت لازم و ناممکن شد.",
            "- **پرداخت دلاری:** هر جا در جدول سناریو Cloudflare یا Supabase بیش از صفر دلار است، بدون راه پرداخت مجاز، حالت الف و ج عملی نیستند.",
            "- **عدد «صرفه‌جویی» کافی نیست:** دستمزد و نگهداری حساب نشده و ظرفیت سرور ایرانی آزمایش نشده است.", "",
            "## ۱. معماری فعلی و هزینه‌ی واقعی", ""]
    out += table(["بخش", "وضعیت فعلی"], [(p[0], p[1]) for p in DATA["parts"]])
    if public:
        out += ["ریپو عمومی است؛ آمار واقعی کاربران و هزینه‌ها اینجا نوشته نمی‌شود.", ""]
    else:
        usd = f.get("ai30_usd")
        out += [f"- کاربر فعال ۳۰ روز: {UNKNOWN if f.get('users30') is None else f['users30']}",
                f"- هزینه‌ی AI در ۳۰ روز (تخمینی): {UNKNOWN if usd is None else f'{usd:.2f} دلار'}",
                "- صورت‌حساب واقعی Cloudflare و Supabase: نامشخص (از پنل خودشان ببین).", ""]

    out += ["## ۲. سرویس‌های ایرانی", "",
            "قیمت‌ها از جستجوی وب‌اند و ممکن است قدیمی باشند؛ قبل از خرید صفحه‌ی رسمی را باز کن.", ""]
    for p in DATA["providers"]:
        out += [f"### [{p['name']}]({p['link']})"]
        out += [f"- **{label}:** {p[key]}" for label, key in (
            ("نوع سرویس", "type"), ("تعرفه", "price"), ("پرداخت", "pay"), ("API و مستندات", "api"),
            ("محدودیت", "limit"), ("محل داده", "location"), ("پشتیبانی و SLA (تضمین پایداری)", "sla"),
            ("خروج از سرویس", "exit"), ("تحریم و دسترسی", "access"))]
        out.append("")
    out += ["**فروشنده‌های AI** (تومان برای هر ۱ میلیون توکن؛ توکن ≈ تکه‌ی کلمه) — بررسی " + PRICES["checked"], ""]
    out += table(["فروشنده", "ورودی", "خروجی", "منبع"],
                 [(o[0], f"{o[3]:,}" if o[3] else UNKNOWN, f"{o[4]:,}" if o[4] else UNKNOWN, o[5]) for o in PRICES["offers"]])

    out += ["## ۳. هزینه‌ی هر سناریو (تخمینی)", "",
            "الف = ادامه‌ی وضع فعلی | ب = همه‌چیز ایرانی | ج = ترکیبی (Cloudflare و Supabase + AI تومانی)", ""]
    out += [f"نرخ دلار (ذخیره‌شده در پنل مدیریت): {rate:,} تومان" if rate else
            "نرخ دلار ذخیره نشده؛ هزینه‌ی دلاری به تومان تبدیل نمی‌شود. آن را در پنل مدیریت ذخیره کن.", ""]
    rows = []
    for s, c in all_s:
        for key, name in (("a", "الف"), ("b", "ب"), ("c", "ج")):
            v = c[key]
            rows.append((f"{s['users']:,}", name, money(v), money(None if v is None else v * 12)))
    out += table(["کاربر ثبت‌نام‌شده", "حالت", "تومان در ماه", "تومان در سال"], rows)
    out += ["جزئیات مصرف و اقلام:", ""]
    out += table(["ثبت‌نام", "فعال ماهانه", "هم‌زمان", "درخواست ماهانه", "ترافیک API (گیگ)", "Cloudflare $", "Supabase $",
                  "AI $", "AI تومانی", "سرور ایرانی تومان", "سرور ایرانی شامل"],
                 [(f"{s['users']:,}", f"{s['mau']:,.0f}", f"{s['concurrent']:,.0f}", f"{s['month_req']:,.0f}",
                   f"{s['api_gb']:,.0f}", f"{s['cf_usd']:,.0f}", f"{s['sb_usd']:,.0f}", f"{s['ai_usd']:,.0f}",
                   money(s["ai_toman"]), money(s["iran_infra"]), s["iran_label"]) for s, _ in all_s])
    out += ["هزینه‌ی AI در حالت الف با ساعت ارزان DeepSeek حساب شده؛ در ساعت اوج دو برابر است.", "",
            "**اقلام حساب‌نشده (صفر نیستند، نامشخص‌اند):** مالیات ارزش افزوده، کارمزد تبدیل ارز، فضای بکاپ و فایل، "
            "دستمزد برنامه‌نویس و نگهداری سرور، ایمیل تأیید در حجم بالا، پردازنده‌ی اضافه‌ی Cloudflare. "
            "پیامک: فعلاً استفاده نمی‌شود. حالت ب فرض می‌کند یک سرور کافی است؛ با آزمایش بار تأیید نشده.", ""]
    out += ["<details><summary>فرض‌ها (در advisor_infra.json قابل تغییر)</summary>", ""]
    out += table(["فرض", "مقدار"], list(DATA["assume"].items())) + ["</details>", ""]

    out += ["## ۴. صرفه‌جویی یا افزایش هزینه", "",
            "هزینه‌ی مهاجرت: دستمزد نامشخص؛ دست‌کم یک ماه اجرای موازی (هزینه‌ی یک ماه حالت ب). "
            "«بازگشت» یعنی چند ماه طول می‌کشد صرفه‌جویی آن را جبران کند.", ""]
    rows = []
    for s, c in all_s:
        for key, name in (("b", "ب"), ("c", "ج")):
            if c["a"] is None or c[key] is None:
                rows.append((f"{s['users']:,}", name, UNKNOWN, UNKNOWN, UNKNOWN))
                continue
            save = c["a"] - c[key]
            mig = c["b"] if key == "b" else None
            back = ("هرگز؛ منتقل نکن" if save <= 0 else
                    f"دست‌کم {math.ceil(mig / save)} ماه" if mig is not None else UNKNOWN + " (کار کم: فقط کلید و آزمایش)")
            rows.append((f"{s['users']:,}", name, ("صرفه‌جویی " if save > 0 else "افزایش ") + money(abs(save)),
                         money(mig) if mig is not None else UNKNOWN, back))
    out += table(["کاربر", "حالت", "تفاوت ماهانه با الف", "حداقل هزینه‌ی مهاجرت", "بازگشت هزینه"], rows)

    out += ["## ۵. تصمیم برای هر بخش و اولویت‌بندی", ""]
    for key, title in (("move", "✅ انتقال پیشنهادی (اضافه کردن، نه جایگزینی)"), ("keep", "⏸ فعلاً باقی بماند"),
                       ("test", "🧪 نیازمند آزمایش")):
        out += [f"### {title}", ""]
        out += table(["بخش", "جایگزین ایرانی", "ریسک و اثر روی کیفیت/سرعت", "برگشت"],
                     [(p[0], p[2], p[4], p[5]) for p in DATA["parts"] if p[3] == key])

    out += ["## ۶. نقشه‌ی مهاجرت مرحله‌ای", "",
            "1. بکاپ تازه بگیر و بازیابی آن را تمرین کن (docs/BACKUP.md).",
            "2. نسخه‌ی دوم رمزشده‌ی بکاپ را در فضای ایرانی بگذار.",
            "3. دامنه‌ی خودت را جلوی سرور فعلی بگذار تا تغییر سرور بعداً فقط با DNS باشد.",
            "4. AI تومانی را با شارژ کم و متن ساختگی آزمایش کن (کیفیت فارسی، سرعت، قطعی).",
            "5. در صورت نیاز، سرور آزمایشی ایرانی با داده‌ی ساختگی؛ یک ماه پایش.",
            "6. فقط بعد از موفقیت، انتقال بخش‌به‌بخش؛ سرویس قبلی تا یک ماه روشن بماند.", "",
            "**برنامه‌ی برگشت:** هر مرحله با برگرداندن DNS یا حذف کلید جدید لغو می‌شود؛ قبل از هر مرحله بکاپ بگیر و داده‌ی قبلی را پاک نکن.", "",
            "## ۷. ریسک‌ها و نقاط نامشخص", "",
            f"- در قطعی اینترنت بین‌الملل، سرور داخل ایران از خارج در دسترس نیست و به APIهای خارجی وصل نمی‌شود ([منبع]({src['outage']})).",
            "- Groq و Gemini از سرور داخل ایران جواب نمی‌دهند.",
            "- SLA، شرایط خروج داده و تعرفه‌ی رسمی آروان تأیید نشده‌اند.",
            "- سازگاری حساب‌های خارجی و روش پرداخت با قوانین و تحریم‌ها را خودت بررسی کن.", "",
            "## واژه‌نامه", "",
            "- **Backend / API:** برنامه‌ی سمت سرور که اپ با آن حرف می‌زند.",
            "- **دیتابیس:** جایی که اطلاعات کاربران نگهداری می‌شود.",
            "- **VPS:** کامپیوتر اجاره‌ای که همیشه روشن است و خودت اداره‌اش می‌کنی.",
            "- **DNS:** دفترچه‌ای که آدرس دامنه را به سرور وصل می‌کند.",
            "- **فعال ماهانه / هم‌زمان:** کسی که در ماه اپ را باز کرده / کسی که همین لحظه وصل است.",
            "- **OCR / TTS / STT:** خواندن متن از عکس / متن به صدا / صدا به متن.", "",
            "## منابع", ""]
    out += [f"- {url}" for url in src.values()]
    out += ["", "_این گزارش چیزی نمی‌خرد، تغییر یا منتقل نمی‌کند. ارقام سناریوها تخمینی‌اند، نه صورت‌حساب._"]
    return "\n".join(out) + "\n"


def signature(f, public):
    raw = json.dumps([DATA, PRICES["offers"], f.get("rate") or 0, public], ensure_ascii=False, sort_keys=True)
    return hashlib.sha256(raw.encode()).hexdigest()[:16]


def main(facts):
    now = datetime.datetime.now(datetime.timezone.utc)
    report = str(HERE / "report.sh")
    old = subprocess.run(["bash", report, "get", TITLE], capture_output=True, text=True)
    if old.returncode:
        raise SystemExit("خواندن گزارش زیرساخت ناموفق بود: " + old.stderr[-300:])
    f = facts(now)
    public = os.environ.get("REPO_PRIVATE") == "false"
    sig = signature(f, public)
    m = re.search(r"<!--infra:(\w+):(\d{4}-\d\d-\d\d)-->", old.stdout)
    if (os.environ.get("EVENT") != "workflow_dispatch" and m and m.group(1) == sig
            and (now.date() - datetime.date.fromisoformat(m.group(2))).days < 30):
        print("infra: no change")
        return
    body = render(f, now, public) + f"<!--infra:{sig}:{now:%Y-%m-%d}-->\n"
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md", delete=False) as fh:
        fh.write(body)
    put = subprocess.run(["bash", report, "put", TITLE, fh.name], capture_output=True, text=True)
    os.unlink(fh.name)
    if put.returncode:
        raise SystemExit("ثبت گزارش زیرساخت ناموفق بود: " + put.stderr[-300:])
    print("infra report saved")
