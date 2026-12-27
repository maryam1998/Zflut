#!/usr/bin/env python3
"""💥 ایجنت گزارش خرابی: خطاهای ۷ روز اخیر اپ را از D1 می‌خواند (فقط خواندن)."""
import datetime, json, os, pathlib, re, subprocess, sys, tempfile, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
TITLE = "💥 ایجنت گزارش خرابی: ۷ روز اخیر"
SQL = ("SELECT sig, message, MAX(stack) AS stack, GROUP_CONCAT(DISTINCT platform) AS platform, SUM(n) AS n, "
       "MIN(day) AS first, MAX(day) AS last FROM client_errors WHERE day >= ?1 GROUP BY sig, message "
       "ORDER BY n DESC LIMIT 20")


def fetch():
    token, account = os.environ.get("CF_READONLY_TOKEN"), os.environ.get("CLOUDFLARE_ACCOUNT_ID")
    if not token or not account:
        return None, "Secretهای CF_READONLY_TOKEN و CLOUDFLARE_ACCOUNT_ID تنظیم نشده‌اند"
    db = re.search(r'database_id\s*=\s*"([^"]+)"', (ROOT / "wrangler.toml").read_text(encoding="utf-8")).group(1)
    since = (datetime.date.today() - datetime.timedelta(days=6)).isoformat()
    req = urllib.request.Request(
        f"https://api.cloudflare.com/client/v4/accounts/{account}/d1/database/{db}/query",
        json.dumps({"sql": SQL, "params": [since]}).encode(),
        {"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    try:
        return json.load(urllib.request.urlopen(req, timeout=30))["result"][0]["results"], None
    except urllib.error.HTTPError as e:
        if "no such table" in e.read().decode("utf-8", "ignore"):
            return [], None
        return None, f"خواندن D1 ناموفق (HTTP {e.code})"
    except Exception:
        return None, "خواندن D1 ناموفق"


def safe(s):  # متنِ خطا از گوشیِ کاربر می‌آید → فقط داخل code نمایش داده می‌شود
    return str(s or "").replace("`", "'")


def build(rows, err):
    now = f"{datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC"
    if err:
        return f"## ⚠️ بررسی نشد\n\n{err}\n\n{now}\n"
    if not rows:
        return f"## ✅ خطایی ثبت نشده\n\n{now}\n"
    out = [f"## ⚠️ {len(rows)} نوع خطا", "", now]
    for r in rows:
        first = safe(r["message"]).replace("\n", " ")[:120]
        out += ["", f"<details><summary>{int(r['n'])} بار — {safe(r['platform'])} — {r['first']} تا {r['last']}</summary>",
                "", "```", first, safe(r["stack"])[:1200], "```", "", "</details>"]
    return "\n".join(out) + "\n"


def main():
    rows, err = fetch()
    with tempfile.NamedTemporaryFile("w", delete=False, encoding="utf-8") as f:
        f.write(build(rows, err))
    subprocess.run(["bash", str(ROOT / "scripts/agents/report.sh"), "put", TITLE, f.name], check=True)
    return 1 if err else 0


if __name__ == "__main__":
    sys.exit(main())
