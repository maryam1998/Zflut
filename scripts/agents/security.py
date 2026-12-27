#!/usr/bin/env python3
"""🔐 ایجنت امنیت: Secretها، دسترسی‌ها و آسیب‌پذیری پکیج‌ها. مقدارِ هیچ Secretی چاپ نمی‌شود."""
import datetime, json, os, pathlib, re, subprocess, sys, tempfile, urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
TITLE = "🔐 ایجنت امنیت: وضعیت"
high, warn = [], []

SECRETS = {
    "کلید خصوصی": r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----\s*[A-Za-z0-9+/=]{20,}",
    "توکن GitHub": r"\b(?:ghp|gho|ghs)_[A-Za-z0-9]{36}\b|\bgithub_pat_[A-Za-z0-9_]{50,}",
    "کلید سرویس AI": r"\b(?:sk-[A-Za-z0-9_-]{24,}|gsk_[A-Za-z0-9]{40,}|hf_[A-Za-z0-9]{30,})",
    "کلید Supabase": r"\b(?:sb_secret_|sbp_)[A-Za-z0-9_-]{20,}",
    "کلید AWS": r"\bAKIA[0-9A-Z]{16}\b",
    "آدرس دیتابیس با رمز": r"postgres(?:ql)?://[^\s:'\"/]+:(?![$<{*\[])[^\s@'\"]{6,}@(?!localhost|127\.)",
    "کلید Google API": r"\bAIza[0-9A-Za-z_-]{35}\b",
}
BAD_FILES = re.compile(r"(\.(jks|keystore|p12|pem)$)|(^|/)(\.env(\.(?!example)\w+)?|\.dev\.vars|key\.properties)$|(^|/)restore/")


def tracked():
    r = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True)
    if r.returncode == 0 and r.stdout:
        return [p for p in r.stdout.decode("utf-8", "ignore").split("\0") if p]
    return [str(p.relative_to(ROOT)) for p in ROOT.rglob("*") if p.is_file() and ".git/" not in str(p)]


def jwt_is_service_role(tok):
    import base64
    try:
        part = tok.split(".")[1]
        return json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4))).get("role") == "service_role"
    except Exception:
        return False


def scan_files():
    for rel in tracked():
        if BAD_FILES.search(rel):
            high.append(f"فایل حساس در ریپو: `{rel}`")
        p = ROOT / rel
        if not p.is_file() or p.stat().st_size > 1_500_000:
            continue
        data = p.read_bytes()
        if b"\0" in data[:2000]:
            continue
        text = data.decode("utf-8", "ignore")
        for name, rx in SECRETS.items():
            for m in re.finditer(rx, text):
                line = text.count("\n", 0, m.start()) + 1
                if "INNERTUBE" in text.split("\n")[line - 1]:
                    continue  # کلیدِ عمومیِ خودِ یوتیوب
                (warn if name == "کلید Google API" else high).append(f"{name}: `{rel}:{line}`")
        for m in re.finditer(r"eyJ[\w-]{10,}\.eyJ[\w-]{10,}\.[\w-]{10,}", text):
            if jwt_is_service_role(m.group(0)):
                high.append(f"کلید service_role: `{rel}:{text.count(chr(10), 0, m.start()) + 1}`")


def scan_workflows():
    for p in sorted((ROOT / ".github/workflows").glob("*.yml")):
        t = p.read_text(encoding="utf-8", errors="ignore")
        if not re.search(r"^\s*permissions:", t, re.M):
            warn.append(f"`{p.name}`: بلوک permissions ندارد")
        if re.search(r"\$\{\{\s*github\.(event\.(issue|pull_request|comment|head_commit)|head_ref)", t):
            high.append(f"`{p.name}`: ورودی غیرقابل‌اعتماد داخل Workflow (خطر تزریق دستور)")
        if "pull_request_target" in t:
            high.append(f"`{p.name}`: استفاده از pull_request_target")


def scan_android():
    p = ROOT / "android/app/src/main/AndroidManifest.xml"
    if not p.is_file():
        return
    t = re.sub(r"<!--.*?-->", "", p.read_text(encoding="utf-8"), flags=re.S)
    sensitive = ["SYSTEM_ALERT_WINDOW", "RECORD_AUDIO", "CAMERA", "BIND_NOTIFICATION_LISTENER_SERVICE",
                 "BIND_ACCESSIBILITY_SERVICE", "READ_SMS", "READ_CONTACTS", "ACCESS_FINE_LOCATION",
                 "MANAGE_EXTERNAL_STORAGE", "REQUEST_INSTALL_PACKAGES"]
    used = [s for s in sensitive if s in t]
    if 'android:allowBackup="true"' in t and "dataExtractionRules" not in t and "fullBackupContent" not in t:
        warn.append("allowBackup روشن است و قانون حذف ندارد (توکن ورود ممکن است در بکاپ گوشی برود)")
    if 'usesCleartextTraffic="true"' in t:
        warn.append("ارتباط بدون رمز (cleartext) مجاز است")
    for block in re.findall(r"<(?:activity|service|receiver|provider)\b[^>]*>", t):
        if 'android:exported="true"' in block and "android:permission=" not in block:
            name = re.search(r'android:name="([^"]+)"', block)
            if name and "MainActivity" not in name.group(1):
                warn.append(f"جزء باز به بیرون بدون permission: `{name.group(1)}`")
    return used


def scan_packages():
    lock = ROOT / "pubspec.lock"
    if not lock.is_file():
        warn.append("آسیب‌پذیری پکیج‌ها بررسی نشد (pubspec.lock ساخته نشد)")
        return
    pk = re.findall(r'^  (\S+):\n(?:    .*\n|      .*\n)*?    source: hosted\n    version: "([^"]+)"',
                    lock.read_text(encoding="utf-8"), re.M)
    body = {"queries": [{"package": {"ecosystem": "Pub", "name": n}, "version": v} for n, v in pk]}
    try:
        req = urllib.request.Request("https://api.osv.dev/v1/querybatch", json.dumps(body).encode(),
                                     {"Content-Type": "application/json"})
        res = json.load(urllib.request.urlopen(req, timeout=60))["results"]
    except Exception:
        warn.append("آسیب‌پذیری پکیج‌ها بررسی نشد (OSV در دسترس نبود)")
        return
    for (n, v), r in zip(pk, res):
        if r.get("vulns"):
            high.append(f"پکیج `{n} {v}`: " + ", ".join(x["id"] for x in r["vulns"][:3]))


def main():
    scan_files()
    scan_workflows()
    used = scan_android() or []
    scan_packages()
    out = [f"## ❌ {len(high)} مورد مهم" if high else (f"## ⚠️ {len(warn)} مورد قابل بررسی" if warn else "## ✅ مشکلی پیدا نشد"),
           "", f"آخرین بررسی: {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC"]
    for head, items in (("### 🔴 مهم", high), ("### 🟠 بررسی شود", warn)):
        if items:
            out += ["", head] + [f"- {x}" for x in items[:60]]
    out += ["", "### دسترسی‌های حساس اپ", ", ".join(f"`{u}`" for u in used) or "ندارد", "",
            "_فقط فایل‌های فعلی بررسی می‌شوند، نه تاریخچه‌ی git._"]
    body = "\n".join(out) + "\n"
    if "--print" in sys.argv:
        print(body)
        return 0
    with tempfile.NamedTemporaryFile("w", delete=False, encoding="utf-8") as f:
        f.write(body)
    subprocess.run(["bash", str(ROOT / "scripts/agents/report.sh"), "put", TITLE, f.name], check=True)
    return 1 if high else 0


if __name__ == "__main__":
    sys.exit(main())
