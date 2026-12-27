#!/usr/bin/env python3
"""🎓 مربی: درس‌ها را Issue می‌کند (بدون بازنویسیِ Issue موجود) و پیشرفت را می‌شمارد."""
import datetime, json, os, pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPO = os.environ["REPO"]
PROGRESS = "📈 مربی: پیشرفت من"


def gh(*args, data=None):
    return subprocess.run(["gh", "api", *args], input=data, capture_output=True, text=True, check=True).stdout


def issues():
    out = gh("--paginate", f"repos/{REPO}/issues?state=all&creator=github-actions%5Bbot%5D&per_page=100",
             "--jq", ".[] | {number, title, state} | @json")
    return {i["title"]: i for i in map(json.loads, out.splitlines())}


def send(method, path, **body):
    gh("-X", method, path, "--input", "-", data=json.dumps(body))


def main():
    have = issues()
    base = ROOT / "docs/mentor"
    titles = []
    for p in sorted(base.glob("0*.md")) + sorted((base / "lessons").glob("*.md")):
        first, _, body = p.read_text(encoding="utf-8").partition("\n")
        title = first.lstrip("# ").strip()
        if p.parent.name == "lessons":
            titles.append(title)
            # هر بار فقط یک درس باز: تا درس قبلی بسته نشده، بعدی ساخته نمی‌شود
            if title not in have and any(have.get(t, {}).get("state") == "open" for t in titles[:-1]):
                continue
        if title not in have:
            send("POST", f"repos/{REPO}/issues", title=title, body=body)
            have[title] = {"state": "open"}

    done = [t for t in titles if have.get(t, {}).get("state") == "closed"]
    current = next((t for t in titles if have.get(t, {}).get("state") == "open"), None)
    text = (f"آخرین به‌روزرسانی: {datetime.date.today()}\n\n"
            f"درس‌های تمام‌شده: **{len(done)}**\n\n" + "".join(f"- ✅ {t}\n" for t in done) +
            f"\nدرس فعلی: {current or 'همه تمام شد؛ از معلم درس بعدی را بخواه.'}\n\n"
            "برای ارزیابی هفتگی، جواب‌ها و کدت را برای معلم بفرست (docs/mentor/MENTOR.md).\n")
    if PROGRESS in have and "number" in have[PROGRESS]:
        send("PATCH", f"repos/{REPO}/issues/{have[PROGRESS]['number']}", body=text)
    elif PROGRESS not in have:
        send("POST", f"repos/{REPO}/issues", title=PROGRESS, body=text)


if __name__ == "__main__":
    main()
