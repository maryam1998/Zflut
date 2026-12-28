#!/usr/bin/env bash
# گزارش در یک Issue ثابت.
#   report.sh put "عنوان" body.md   ← ساخت یا به‌روزرسانی
#   report.sh get "عنوان"           ← متنِ فعلی (اگر نبود: خالی)
set -euo pipefail
: "${REPO:?}" "${GH_TOKEN:?}"
CMD="${1:?}"; TITLE="${2:?}"

# فقط Issueای که خودِ Actions ساخته (نه Issue هم‌نامِ دیگران)
NUM="$(TITLE="$TITLE" gh api --paginate \
  "repos/$REPO/issues?state=all&creator=github-actions%5Bbot%5D&per_page=100" \
  --jq '.[] | select(.title == env.TITLE and .pull_request == null) | .number' | sed -n '1p')"

case "$CMD" in
  get)
    [ -z "$NUM" ] || gh api "repos/$REPO/issues/$NUM" --jq '.body // ""' | tr -d '\r'
    ;;
  put)
    BODY="${3:?}"
    SAFE="$(mktemp)"
    # لایه‌ی دومِ محافظت: هر چیزِ شبیه Secret یا ایمیل پیش از انتشار پوشانده می‌شود
    sed -E \
      -e 's/eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]+/[REDACTED]/g' \
      -e 's/(sk-|gsk_|hf_|ghp_|gho_|ghs_|github_pat_|sbp_|sb_secret_|AIza|AKIA|re_)[A-Za-z0-9_-]{12,}/[REDACTED]/g' \
      -e 's#(postgres(ql)?://)[^[:space:]]+#\1[REDACTED]#g' \
      -e 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/[REDACTED]/g' \
      "$BODY" > "$SAFE"
    python3 "$(dirname "$0")/jalali.py" "$SAFE" || true   # تاریخ شمسی کنار میلادی
    if [ -n "$NUM" ]; then
      gh api -X PATCH "repos/$REPO/issues/$NUM" -F "body=@$SAFE" -f state=open --silent
    else
      gh api -X POST "repos/$REPO/issues" -f "title=$TITLE" -F "body=@$SAFE" --silent
    fi
    rm -f "$SAFE"
    ;;
  *) echo "usage: report.sh get|put TITLE [BODY]" >&2; exit 2 ;;
esac
