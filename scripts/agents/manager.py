#!/usr/bin/env python3
"""ایجنت مدیر پروژه: چک‌لیست انتشار. فقط می‌خواند؛ تنها خروجی یک Issue است.

بررسی خودکار = از روی کد و وضعیت Workflowها. مواردِ خودکار را خودِ ایجنت تیک می‌زند؛ کارهای دستی = تیک‌زدن داخل همان Issue.
"""
import datetime
import glob
import json
import os
import pathlib
import re
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPO = os.environ["REPO"]
TITLE = "📋 مدیر پروژه: وضعیت تکمیل ALL LING ONE"
TECH_TITLE = "🤖 ایجنت مدیر فنی: وضعیت"
LEVEL = {1: "🔴 مانع انتشار", 2: "🟠 مهم", 3: "⚪ بهتر است انجام شود"}


def run(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT, **kw)


def read(path):
    p = ROOT / path
    return p.read_text(encoding="utf-8", errors="ignore") if p.is_file() else ""


def in_code(pattern, *dirs):
    rx = re.compile(pattern, re.I)
    for d in dirs:
        for p in (ROOT / d).rglob("*"):
            if p.suffix in (".dart", ".js", ".java", ".kt", ".xml", ".arb") and p.is_file():
                if rx.search(p.read_text(encoding="utf-8", errors="ignore")):
                    return True
    return False


def last_run(workflow):
    """(نتیجه، ساعت‌های گذشته) یا None اگر معلوم نیست."""
    r = run(["gh", "api", f"repos/{REPO}/actions/workflows/{workflow}/runs?status=completed&per_page=1",
             "--jq", '.workflow_runs[0] // empty | "\\(.conclusion) \\(.run_started_at)"'])
    if r.returncode or not r.stdout.strip():
        return None
    result, at = r.stdout.split()[:2]
    started = datetime.datetime.fromisoformat(at.replace("Z", "+00:00"))
    age = datetime.datetime.now(datetime.timezone.utc) - started
    return result, age.total_seconds() / 3600


# ---------- بررسی‌های خودکار: True=کامل، False=ناقص، None=نامشخص ----------
def chk_privacy():
    return in_code(r"privacy[-_ ]?policy|/privacy\b|سیاست حریم", "lib")


def chk_delete_account():
    rx = r"delete[-_ ]?(my[-_ ]?)?account|حذف (حساب|اکانت)"
    return in_code(rx, "lib") and in_code(rx, "src")


def chk_web_delete():
    return in_code(r"""pathname\s*===?\s*["']/delete-account["']""", "src")


def chk_terms():
    return in_code(r"terms[-_ ]?of[-_ ]?(use|service)|/terms\b|شرایط استفاده", "lib")


def chk_target_sdk():
    m = re.search(r"targetSdk\s*=\s*(\d+)", read("android/app/build.gradle.kts"))
    return None if not m else int(m.group(1)) >= 36


def chk_models():
    """آیا فایل‌های مدل بدون ورود به GitHub (مثل گوشی کاربر) در دسترس‌اند؟"""
    text = read("android/app/build.gradle.kts") + read(
        "android/app/src/main/java/com/linglearn/app/overlay/ModelCatalog.java")
    found = set(re.findall(r"(https://github\.com/[\w.-]+/[\w.-]+/releases)/download/([\w.-]+-v\d+)/", text))
    if not found:
        return None
    unknown = False
    for base, tag in sorted(found):
        code = run(["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}", "--max-time", "20",
                    f"{base}/tag/{tag}"]).stdout.strip()
        if code == "404":
            return False
        unknown = unknown or code != "200"
    return None if unknown else True


def chk_build():
    runs = [r for r in (last_run("build-apk.yml"), last_run("build-markets.yml")) if r]
    return None if not runs else any(r[0] == "success" for r in runs)


def chk_deploy():
    r = last_run("deploy-worker.yml")
    return None if not r else r[0] == "success"


def chk_backup():
    r = last_run("backup-data.yml")
    return None if not r else r[0] == "success" and r[1] <= 26


def chk_server():
    r = run(["bash", "scripts/agents/report.sh", "get", TECH_TITLE])
    m = re.search(r"^## (✅|⚠️|❌)", r.stdout, re.M)
    return None if r.returncode or not m else m.group(1) != "❌"


def chk_worker_tests():
    files = sorted(glob.glob(str(ROOT / "test/worker/*.test.mjs")))
    if not files:
        return False
    env = {k: os.environ[k] for k in ("PATH", "HOME") if k in os.environ}  # بدون توکن
    try:
        return run(["node", "--test", *files], env=env, timeout=180).returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return None


def chk_ci_tests():
    text = "".join(read(f".github/workflows/{p.name}") for p in (ROOT / ".github/workflows").glob("*.yml")
                   if not p.name.startswith("agent-"))
    return (ROOT / ".github/workflows/agent-code.yml").is_file() or ("flutter test" in text and "flutter analyze" in text)


def chk_agent(name):
    return lambda: (ROOT / f".github/workflows/{name}").is_file()


def chk_crash():
    return (ROOT / ".github/workflows/agent-crash.yml").is_file() or bool(re.search(r"sentry|crashlytics", read("pubspec.yaml"), re.I))


def chk_clean():
    junk = ["Hope-main", "patch2", "patch3", "patch6"]
    return not any((ROOT / j).exists() for j in junk) and not list(ROOT.glob("DELETE-*"))


# (شناسه، اولویت، عنوان، بررسی یا None=دستی، چطور انجام شود)
# شناسه‌ها فقط با خط تیره (نه زیرخط)
ITEMS = [
    ("server", 1, "سلامت سرور (گزارش مدیر فنی بدون خطا)", chk_server,
     ["Issue «ایجنت مدیر فنی» را باز کن و ردیف‌های ❌ را ببین.", "عکس یا متن آن ردیف‌ها را برای رفع بفرست."]),
    ("deploy", 1, "آخرین دیپلوی Worker موفق", chk_deploy,
     ["Actions → Deploy Worker → اجرای قرمز را باز کن.", "متن خطا را برای رفع بفرست."]),
    ("build", 1, "ساخت نسخه‌ی اندروید موفق", chk_build,
     ["Actions → Build APK → Run workflow.", "اگر قرمز شد، بخش Show errors only را بفرست."]),
    ("models", 1, "دانلود مدل‌های صدا و OCR برای کاربران باز است", chk_models,
     ["آدرس Release مدل‌ها در ModelCatalog.java را در پنجره‌ی ناشناس مرورگر باز کن.",
      "اگر 404 بود، فایل‌ها باید در یک ریپوی عمومی یا میزبان دیگر قرار بگیرند."]),
    ("privacy", 1, "لینک سیاست حریم خصوصی داخل برنامه", chk_privacy,
     ["متن سیاست حریم خصوصی را آماده کن (چه داده‌ای، چرا، کجا، چطور حذف می‌شود).",
      "آن را در یک صفحه‌ی عمومی منتشر کن.", "بخواه لینکش به تنظیمات برنامه اضافه شود."]),
    ("delete-account", 1, "حذف حساب داخل برنامه", chk_delete_account,
     ["این کار کدنویسی لازم دارد (برنامه و سرور).",
      "اول طرحش را بخواه: چه داده‌ای حذف و چه چیزی (مثل سابقه‌ی خرید) نگه داشته شود.", "بعد از تأیید پیاده‌سازی شود."]),
    ("player-hang", 1, "رفع هنگ کردن هنگام افزودن زبان مقصد وقتی پخش‌کننده روشن است", None,
     ["روی گوشی: پخش را روشن کن و زبان مقصد تازه اضافه کن.", "اگر پیام «برنامه پاسخ نمی‌دهد» آمد، بخواه رفع شود.",
      "بعد از چند بار تست موفق تیک بزن."]),
    ("phone-test", 1, "تست کامل روی گوشی واقعی (ثبت‌نام، ورود، خرید، بازیابی خرید)", None,
     ["نسخه‌ی release را نصب کن.", "با یک حساب آزمایشی ثبت‌نام، ورود و خرید را امتحان کن."]),
    ("play-payments", 1, "تصمیم درباره‌ی فروش اشتراک در نسخه‌ی Google Play", None,
     ["نسخه‌ی store الان خرید درون‌برنامه‌ای ندارد.",
      "قانون پرداخت Google Play را بخوان و تصمیم بگیر: Play Billing یا نسخه‌ای بدون فروش."]),
    ("play-web-delete", 1, "صفحه‌ی وب درخواست حذف حساب (برای Google Play)", chk_web_delete,
     ["یک صفحه‌ی عمومی با روش درخواست حذف بساز.", "لینکش را در فرم Data safety بگذار."]),
    ("play-forms", 1, "فرم‌های Play Console: Data safety، حریم خصوصی، مجوزهای حساس", None,
     ["در Play Console بخش App content را کامل کن.",
      "برای مجوزهای نمایش روی برنامه‌ها، ضبط صفحه و خواندن اعلان‌ها دلیل روشن بنویس."]),
    ("play-testers", 1, "تست بسته: ۱۲ نفر، ۱۴ روز پیوسته (حساب شخصی جدید Google Play)", None,
     ["فقط اگر حساب شخصی‌ات بعد از نوامبر ۲۰۲۳ ساخته شده لازم است.",
      "در Play Console → Closed testing حداقل ۱۲ آزمایشگر اضافه کن."]),
    ("target-sdk", 1, "targetSdk حداقل ۳۶", chk_target_sdk, ["targetSdk در android/app/build.gradle.kts باید ۳۶ باشد."]),
    ("backup-ok", 2, "بکاپ شبانه‌ی موفق و تازه", chk_backup,
     ["Actions → Backup data → آخرین اجرا را ببین و دوباره اجرا کن."]),
    ("restore-test", 2, "یک بار آزمایش بازیابی بکاپ", None,
     ["طبق docs/BACKUP.md روی دیتابیس «جدید و خالی» بازیابی کن، نه دیتابیس اصلی."]),
    ("worker-tests", 2, "تست‌های سرور قبول می‌شوند", chk_worker_tests,
     ["روی کامپیوتر: node --test test/worker/*.test.mjs", "خطا را برای رفع بفرست."]),
    ("ci-tests", 2, "تست و تحلیل کد Flutter به‌صورت خودکار", chk_ci_tests,
     ["ایجنت «تست و کیفیت» را درخواست کن."]),
    ("agent-security", 2, "ایجنت امنیت نصب شده", chk_agent("agent-security.yml"),
     ["فایل‌های ایجنت امنیت را (از زیپ امنیت و بکاپ) اضافه کن."]),
    ("agent-backup", 2, "ایجنت ناظر بکاپ نصب شده", chk_agent("agent-backup.yml"),
     ["فایل‌های ایجنت بکاپ را (از همان زیپ) اضافه کن."]),
    ("crash-reports", 2, "گزارش خودکار خرابی برنامه", chk_crash,
     ["سرویس رایگان گزارش خرابی انتخاب شود و اثرش در سیاست حریم خصوصی نوشته شود."]),
    ("iran-markets", 2, "کافه‌بازار و مایکت: ثبت محصولات و تست خرید", None,
     ["در پنل هر مارکت محصولات اشتراک را ثبت کن.", "خرید آزمایشی را روی نسخه‌ی همان مارکت امتحان کن."]),
    ("listings", 2, "صفحه‌ی فروشگاه (آیکون، تصاویر، توضیحات)", None,
     ["برای هر مارکت تصاویر و توضیحات فارسی و انگلیسی آماده کن."]),
    ("terms", 2, "شرایط استفاده داخل برنامه", chk_terms, ["متن کوتاه شرایط استفاده و اشتراک را منتشر کن."]),
    ("repo-clean", 3, "پاک‌سازی پوشه‌های قدیمی ریپو", chk_clean,
     ["پوشه‌های Hope-main و patch و فایل‌های DELETE را بعد از اطمینان و داشتن نسخه‌ی پشتیبان حذف کن."]),
]


def main():
    r = run(["bash", "scripts/agents/report.sh", "get", TITLE])
    if r.returncode:
        raise SystemExit("خواندن گزارش قبلی ناموفق بود؛ برای حفظ تیک‌ها چیزی نوشته نشد")
    old = r.stdout
    ticked = set(re.findall(r"^\s*[-*] \[[xX]\].*<!--m:([a-z0-9-]+)-->", old, re.M))
    m = re.search(r"<!--state:(\{.*\})-->", old)
    try:
        state = json.loads(m.group(1)) if m else {}
    except ValueError:
        state = {}

    result = {}
    for key, _, _, check, _ in ITEMS:
        if check is None:
            result[key] = key in ticked
        else:
            try:
                result[key] = check()
            except Exception as e:  # یک بررسی خراب، کل گزارش را متوقف نکند
                print(f"check {key}: {type(e).__name__}")
                result[key] = None

    done = [k for k, v in result.items() if v is True]
    today = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    # مقایسه با آخرین گزارشِ یک روزِ دیگر (اجرای دوباره در همان روز مبنا را عوض نمی‌کند)
    if state.get("date") == today:
        base_date, base = state.get("base_date"), state.get("base")
    else:
        base_date, base = state.get("date"), state.get("done")

    titles = {i[0]: i[2] for i in ITEMS}
    out = [f"تاریخ: {today} (UTC)", "",
           f"## پیشرفت: {len(done)} از {len(ITEMS)} ({len(done) * 100 // len(ITEMS)}٪)", ""]

    out.append("### نسبت به گزارش قبلی")
    if base is None:
        out.append("این اولین گزارش است؛ از فردا مقایسه می‌شود.")
    else:
        new = [k for k in done if k not in base]
        lost = [k for k in base if k in titles and k not in done]
        out.append(f"مقایسه با {base_date}:")
        out += [f"- 🎉 کامل شد: {titles[k]}" for k in new]
        out += [f"- ⏪ دیگر کامل نیست یا نامشخص شد: {titles[k]}" for k in lost]
        if not new and not lost:
            out.append("- تغییری نکرده است.")

    open_items = sorted((i for i in ITEMS if result[i[0]] is not True), key=lambda i: i[1])
    # مشکلِ دیده‌شده در بررسی خودکار جلوتر از کارِ دستیِ هم‌سطح
    open_items.sort(key=lambda i: (i[1], 0 if result[i[0]] is False and i[3] else 1))

    out += ["", "### مهم‌ترین مشکلات"]
    out += [f"{n}. {LEVEL[i[1]]} — {i[2]}" for n, i in enumerate(open_items[:5], 1)] or ["مشکلی در چک‌لیست باقی نمانده."]

    if open_items:
        nxt = open_items[0]
        out += ["", "### 👉 قدم بعدی تو", f"**{nxt[2]}**", ""]
        out += [f"{n}. {s}" for n, s in enumerate(nxt[4], 1)]

    # تیکِ مواردِ «کد» را خودِ ایجنت می‌زند؛ مواردِ «دستی» با تیکِ تو می‌مانند
    def line(i):
        box = "x" if result[i[0]] is True else " "
        if i[3]:
            note = " (❔ نامشخص)" if result[i[0]] is None else ""
            return f"- [{box}] {i[2]}{note} — {LEVEL[i[1]]} · 🤖 خودکار"
        return f"- [{box}] {i[2]} — {LEVEL[i[1]]} · ✋ دستی <!--m:{i[0]}-->"

    out += ["", f"### ❌ ناقص‌ها ({len(open_items)})"]
    out += [line(i) for i in open_items] or ["- موردی نمانده."]

    out += ["", f"### ✅ انجام‌شده‌ها ({len(done)})"]
    out += [line(i) for i in sorted(ITEMS, key=lambda i: i[1]) if result[i[0]] is True] or ["- هنوز موردی نیست."]
    out += ["", "_🤖 را ایجنت از روی کد و نتیجه‌ی Workflowها تیک می‌زند (درستی کامل رفتار برنامه را نمی‌بیند)؛ "
            "✋ را بعد از انجام خودت تیک بزن._",
            "<!--state:" + json.dumps({"date": today, "done": done, "base_date": base_date, "base": base}) + "-->"]

    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md", delete=False) as fh:
        fh.write("\n".join(out) + "\n")
    put = run(["bash", "scripts/agents/report.sh", "put", TITLE, fh.name])
    os.unlink(fh.name)
    if put.returncode:
        raise SystemExit("ثبت Issue ناموفق بود: " + put.stderr[-300:])
    print(f"done {len(done)}/{len(ITEMS)}")


if __name__ == "__main__":
    main()
