#!/usr/bin/env bash
# ایجنت مدیر فنی: فقط درخواست‌هایی که چیزی در دیتابیس نمی‌نویسند.
# متنِ پاسخ‌ها، آدرس Supabase و کلید هرگز در گزارش یا لاگ چاپ نمی‌شوند.
set -euo pipefail
: "${REPO:?}" "${GH_TOKEN:?}"

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
TITLE="🤖 ایجنت مدیر فنی: وضعیت"
SLOW_MS=3000
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

DART="$ROOT/lib/core/config/backend_config.dart"
JAVA="$ROOT/android/app/src/main/java/com/linglearn/app/overlay/BackendConfig.java"
# خط‌های توضیح نادیده گرفته می‌شوند تا آدرسِ داخلِ کامنت خوانده نشود
url_of() { grep -vE '^[[:space:]]*(//|/\*|\*)' "$1" 2>/dev/null | grep -oE 'https://[A-Za-z0-9.-]+' | sed -n 1p || true; }
dart_url="$(url_of "$DART")"
java_url="$(url_of "$JAVA")"
# همان آدرسی بررسی می‌شود که اپ استفاده می‌کند
BASE="${WORKER_URL:-${dart_url:-https://phrasebook-api.phrasebookapp.workers.dev}}"
BASE="${BASE%/}"

fails=0; warns=0
ROWS="$TMP/rows.md"; : > "$ROWS"

row() { # وضعیت(ok|warn|fail) بخش نتیجه
  local icon="✅"
  case "$1" in warn) icon="⚠️"; warns=$((warns + 1)) ;; fail) icon="❌"; fails=$((fails + 1)) ;; esac
  echo "| $icon | $2 | $3 |" >> "$ROWS"
}

# req نام‌مسیر [گزینه‌های curl] URL → CODE و MS ؛ خطای موقت تا ۳ بار تکرار می‌شود
req() {
  local out try
  for try in 1 2 3; do
    : > "$TMP/body"; : > "$TMP/head"
    out="$(curl -s -o "$TMP/body" -D "$TMP/head" -w '%{http_code} %{time_total}' --max-time 20 "$@" || true)"
    CODE="${out%% *}"; [ -n "$CODE" ] || CODE=000
    MS="$(awk -v t="${out##* }" 'BEGIN{printf "%d", t*1000}')"
    case "$CODE" in 000|429|502|503|504) [ "$try" = 3 ] || sleep $((try * 5)) ;; *) return 0 ;; esac
  done
}

# json EXPR → مقدار از پاسخ (خالی اگر JSON نبود)
json() { python3 -c 'import json,sys
try:
    v = json.load(open(sys.argv[1]))
    for k in sys.argv[2].split("."):
        v = v[k]
    print(json.dumps(v))
except Exception:
    pass' "$TMP/body" "$1"; }

timed() { # بخش → پاسخ 200 و {"ok":true}
  if [ "$CODE" = "200" ] && [ "$(json ok)" = "true" ]; then
    if [ "$MS" -gt "$SLOW_MS" ]; then row warn "$1" "کند: ${MS}ms"; else row ok "$1" "${MS}ms"; fi
  else
    row fail "$1" "HTTP $CODE"
  fi
}

# ۱) سرور
req "$BASE/";       timed "سرور (Worker)"
req "$BASE/health"; timed "API سلامت"

# ۲) ورود کاربران (Worker). هیچ‌کدام از این‌ها پیش از رد شدن چیزی نمی‌نویسند
expect401() { # بخش
  if [ "$CODE" = "401" ]; then row ok "$1" "401 (درست)"; else row fail "$1" "HTTP $CODE (انتظار: 401)"; fi
}
req "$BASE/api/usage";                                   expect401 "رد درخواست بدون توکن"
req -H 'X-App-Token: v1.aaaa.bbbb' "$BASE/api/usage";    expect401 "رد توکن جعلی"
req -X POST "$BASE/api/session";                         expect401 "مسیر ورود (تنظیمات سرور)"

# ۳) Supabase Auth
sb="$(printf '%s' "${SUPABASE_URL:-}" | tr -d '[:space:]')"; sb="${sb%/}"
key="$(printf '%s' "${SUPABASE_ANON_KEY:-}" | tr -d '[:space:]')"
if [ -z "$sb" ] || [ -z "$key" ]; then
  row warn "سرویس ورود (Supabase)" "بررسی نشد: Secret در دسترس نیست"
else
  req -H "apikey: $key" "$sb/auth/v1/health"
  if [ "$CODE" = "200" ]; then row ok "سرویس ورود (Supabase)" "${MS}ms"; else row fail "سرویس ورود (Supabase)" "HTTP $CODE"; fi
  req -H "apikey: $key" "$sb/auth/v1/settings"
  for p in email google; do
    if [ "$CODE" != "200" ]; then row warn "ورود با $p" "بررسی نشد (HTTP $CODE)"
    elif [ "$(json "external.$p")" = "true" ]; then row ok "ورود با $p" "فعال"
    else row fail "ورود با $p" "غیرفعال"; fi
  done
fi

# ۴) دیتابیس D1: فقط یک SELECT
req "$BASE/api/community/ver"
v="$(json v)"
if [ "$CODE" != "200" ] || ! [[ "$v" =~ ^[0-9]+$ ]]; then row fail "دیتابیس D1 (خواندن)" "HTTP $CODE"
elif [ "$v" = "0" ]; then row warn "دیتابیس D1 (خواندن)" "پاسخ داد ولی داده‌ی نسخه خالی است"
elif [ "$MS" -gt "$SLOW_MS" ]; then row warn "دیتابیس D1 (خواندن)" "کند: ${MS}ms"
else row ok "دیتابیس D1 (خواندن)" "${MS}ms"; fi

# ۵) ارتباط اپ با سرور
if [ -z "$dart_url" ] || [ -z "$java_url" ]; then row warn "آدرس سرور در اپ" "در کد پیدا نشد"
elif [ "$dart_url" != "$java_url" ]; then row fail "آدرس سرور در اپ" "Flutter و بخش اندروید یکسان نیستند"
else row ok "آدرس سرور در اپ" "Flutter و اندروید یکسان"; fi

# نسخه‌ی وب: مرورگر پیش از درخواست اصلی این را می‌پرسد
req -X OPTIONS -H 'Origin: https://example.com' -H 'Access-Control-Request-Method: GET' \
  -H 'Access-Control-Request-Headers: x-app-token' "$BASE/api/usage"
if [[ "$CODE" =~ ^20[04]$ ]] && grep -qi '^access-control-allow-origin:' "$TMP/head" \
    && grep -qi '^access-control-allow-headers:.*x-app-token' "$TMP/head"; then
  row ok "دسترسی نسخه‌ی وب (CORS)" "درست"
else
  row fail "دسترسی نسخه‌ی وب (CORS)" "HTTP $CODE"
fi

# ۶) آخرین دیپلوی
if last="$(gh api "repos/$REPO/actions/workflows/deploy-worker.yml/runs?status=completed&per_page=1" \
      --jq '.workflow_runs[0] // empty | "\(.conclusion) \(.run_started_at)"')"; then
  read -r concl at <<<"$last" || true
  case "${concl:-}" in
    success) row ok "آخرین دیپلوی Worker" "$at" ;;
    "") row warn "آخرین دیپلوی Worker" "اجرایی پیدا نشد" ;;
    *) row warn "آخرین دیپلوی Worker" "$concl — $at" ;;
  esac
else
  row warn "آخرین دیپلوی Worker" "خواندن از GitHub ناموفق بود"
fi

BODY="$TMP/report.md"
{
  if [ "$fails" -gt 0 ]; then echo "## ❌ $fails مشکل نیاز به اقدام دارد"
  elif [ "$warns" -gt 0 ]; then echo "## ⚠️ $warns مورد قابل بررسی"
  else echo "## ✅ همه چیز سالم است"; fi
  echo
  echo "آخرین بررسی: $(date -u '+%Y-%m-%d %H:%M') UTC"
  echo
  echo "| | بخش | نتیجه |"
  echo "|---|---|---|"
  cat "$ROWS"
  echo
  echo "_ورود با حساب واقعی و نوشتن در دیتابیس تست نمی‌شود._"
} > "$BODY"

bash "$HERE/report.sh" put "$TITLE" "$BODY"
[ "$fails" -eq 0 ] || { echo "::error::ایجنت مدیر فنی: Issue را ببین"; exit 1; }
