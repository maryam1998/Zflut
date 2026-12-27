#!/usr/bin/env bash
# 🛟 ناظر بکاپ: آخرین نسخه دانلود، رمزگشایی و در دیتابیس موقت واقعاً بازیابی می‌شود.
# هیچ داده‌ای در لاگ یا گزارش چاپ نمی‌شود.
set -uo pipefail
umask 077
: "${GH_TOKEN:?}" "${REPO:?}"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"; PG="pgverify-$$"
trap 'docker rm -f "$PG" >/dev/null 2>&1; rm -rf "$WORK"' EXIT
ROWS=""; fails=0
ok()   { ROWS+="| ✅ | $1 | $2 |"$'\n'; }
warn() { ROWS+="| ⚠️ | $1 | $2 |"$'\n'; }
bad()  { ROWS+="| ❌ | $1 | $2 |"$'\n'; fails=$((fails+1)); }

finish() {
  {
    if [ "$fails" = 0 ]; then echo "## ✅ آخرین بکاپ قابل بازیابی است"; else echo "## ❌ بکاپ مشکل دارد"; fi
    echo; echo "آخرین بررسی: $(date -u '+%Y-%m-%d %H:%M') UTC"; echo
    echo "| | بررسی | نتیجه |"; echo "|---|---|---|"; printf '%s' "$ROWS"
    echo; echo "_Secretهای Worker و تنظیمات پنل Supabase در بکاپ نیستند. بازیابی Supabase روی جدول‌های موقت آزمایش می‌شود (خوانا بودن داده و تعداد ردیف‌ها)، نه روی پروژه‌ی واقعی._"
  } >"$WORK/report.md"
  bash "$HERE/../agents/report.sh" put "🛟 ایجنت ناظر بکاپ: وضعیت" "$WORK/report.md"
  [ "$fails" = 0 ] || exit 1
  exit 0
}

if ! list="$(gh api --paginate "repos/$REPO/releases?per_page=100" \
    --jq '.[] | select(.draft and (.tag_name|startswith("backup-"))) | "\(.tag_name) \(.assets[0].size // 0)"')"; then
  bad "فهرست نسخه‌ها" "خواندن از GitHub ناموفق بود"; finish
fi
list="$(printf '%s\n' "$list" | sed '/^$/d' | sort -r)"
[ -n "$list" ] || { bad "وجود نسخه" "هیچ بکاپی نیست"; finish; }
read -r TAG SIZE <<<"$(sed -n 1p <<<"$list")"
PREV="$(sed -n 2p <<<"$list" | awk '{print $2}')"
ok "تعداد نسخه‌ها" "$(wc -l <<<"$list")"

s="${TAG#backup-}"
age=$(( ($(date -u +%s) - $(date -u -d "${s:0:8} ${s:9:2}:${s:11:2}" +%s)) / 3600 ))
if [ "$age" -le 26 ]; then ok "تازه بودن" "$TAG — $age ساعت قبل"; else bad "تازه بودن" "آخرین نسخه $age ساعت قبل ساخته شده"; fi
if [ -n "$PREV" ] && [ "$SIZE" -lt $((PREV / 2)) ]; then warn "حجم" "نصف نسخه‌ی قبل هم نیست ($SIZE در برابر $PREV بایت)"; else ok "حجم" "$SIZE بایت"; fi

[ -n "${BACKUP_PASSPHRASE:-}" ] || { bad "رمزگشایی" "Secret به نام BACKUP_PASSPHRASE نیست"; finish; }
gh release download "$TAG" -R "$REPO" -p '*.gpg' -D "$WORK/dl" >/dev/null 2>&1 || { bad "دانلود" "ناموفق"; finish; }
mkdir "$WORK/data"
gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 -d "$WORK"/dl/*.gpg 3<<<"$BACKUP_PASSPHRASE" 2>/dev/null \
  | tar -C "$WORK/data" -xz 2>/dev/null || { bad "رمزگشایی" "ناموفق (رمز یا فایل خراب)"; finish; }
ok "دانلود و رمزگشایی" "موفق"
D="$WORK/data"
(cd "$D" && grep -E '  (d1|supabase-data)\.sql$' manifest.txt | sha256sum -c --status -) \
  && ok "سلامت فایل‌ها (sha256)" "درست" || bad "سلامت فایل‌ها (sha256)" "نمی‌خواند"

command -v sqlite3 >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq sqlite3; } >/dev/null
if sqlite3 -bail "$WORK/d1.db" <"$D/d1.sql" >/dev/null 2>&1 && [ "$(sqlite3 "$WORK/d1.db" 'PRAGMA integrity_check;')" = ok ]; then
  ok "بازیابی D1" "$(sqlite3 "$WORK/d1.db" "select count(*) from sqlite_master where type='table'") جدول"
else bad "بازیابی D1" "ناموفق"; fi

psqlc() { docker exec -i "$PG" psql -h 127.0.0.1 -U postgres -X -q -At -v ON_ERROR_STOP=1 "$@"; }
docker run -d --name "$PG" -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17 >/dev/null 2>&1
up=0; for _ in $(seq 30); do psqlc -c 'select 1' >/dev/null 2>&1 && { up=1; break; }; sleep 2; done
[ "$up" = 1 ] || { bad "بازیابی Supabase" "دیتابیس موقت بالا نیامد"; finish; }
# جدول‌های موقت از روی سرستون‌های COPY ساخته می‌شوند
{ echo 'create schema if not exists auth;'
  sed -nE 's/^COPY ([a-z_]+\.[a-z_]+) \((.*)\) FROM stdin;$/\1|\2/p' "$D/supabase-data.sql" \
    | while IFS='|' read -r t cols; do echo "create table $t ($(sed 's/, / text, /g' <<<"$cols") text);"; done
} >"$WORK/schema.sql"
if psqlc <"$WORK/schema.sql" >/dev/null 2>&1 \
   && sed -E '/pg_catalog\.setval/d' "$D/supabase-data.sql" | psqlc --single-transaction >/dev/null 2>&1; then
  for pair in "auth_users:auth.users" "user_sync:public.user_sync"; do
    want="$(sed -nE "s/^${pair%%:*}=([0-9]+).*/\1/p" "$D/manifest.txt")"
    got="$(psqlc -c "select count(*) from ${pair#*:}" 2>/dev/null)"
    if [ -n "$got" ] && [ "$got" = "$want" ]; then ok "بازیابی ${pair#*:}" "$got ردیف"; else bad "بازیابی ${pair#*:}" "${got:-خطا} از ${want:-؟}"; fi
  done
else bad "بازیابی Supabase" "ورود داده ناموفق"; fi
finish
