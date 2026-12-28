#!/usr/bin/env python3
"""📅 کنار هر تاریخ میلادی (YYYY-MM-DD) تاریخ شمسی می‌نویسد. استفاده: jalali.py FILE..."""
import datetime, pathlib, re, sys

FA = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")
# بخش‌هایی که نباید دست بخورند: نشانه‌های مخفی، کد، اسکریپت، لینک و تگ
SKIP = r"<!--.*?-->|```.*?```|`[^`\n]*`|<script.*?</script>|<style.*?</style>|<[^>\n]*>|\]\([^)\n]*\)|https?://[^\s)<]+"
TAIL = r"(?:[ ]\d\d:\d\d(?:[ ]UTC)?|[ ]\(UTC\))?"
DATE = rf"(?<![\w/=.-])(20\d\d)-(\d\d)-(\d\d)(?!{TAIL}[ ]\(شمسی){TAIL}(?![\w/-])"
RX = re.compile(f"(?P<skip>{SKIP})|{DATE}", re.S)


def shamsi(gy, gm, gd):
    days = (datetime.date(gy, gm, gd) - datetime.date(2000, 3, 20)).days  # ۱ فروردین ۱۳۷۹
    jy = 1379
    while days < 0:
        jy -= 1
        days += year_len(jy)
    while days >= year_len(jy):
        days -= year_len(jy)
        jy += 1
    jm, jd = (days // 31 + 1, days % 31 + 1) if days < 186 else ((days - 186) // 30 + 7, (days - 186) % 30 + 1)
    return f"{jy}/{jm:02}/{jd:02}".translate(FA)


def year_len(jy):  # کبیسه‌ها در دوره‌ی ۳۳ ساله (معتبر برای ۱۲۴۴ تا ۱۴۷۲)
    return 366 if jy % 33 in (1, 5, 9, 13, 17, 22, 26, 30) else 365


def add(text):
    def sub(m):
        if m.group("skip"):
            return m.group(0)
        try:
            return f"{m.group(0)} (شمسی: {shamsi(*map(int, m.group(2, 3, 4)))})"
        except ValueError:
            return m.group(0)
    return RX.sub(sub, text)


if __name__ == "__main__":
    for name in sys.argv[1:]:
        p = pathlib.Path(name)
        p.write_text(add(p.read_text(encoding="utf-8")), encoding="utf-8")
