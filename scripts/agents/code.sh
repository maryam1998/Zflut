#!/usr/bin/env bash
# 🧪 ایجنت تست کد: check = تحلیل و تست ، report = ثبت در Issue
set -uo pipefail
OUT="${RUNNER_TEMP:-/tmp}/code-agent"; mkdir -p "$OUT"
HERE="$(cd "$(dirname "$0")" && pwd)"

step() { # نام  دستور...
  local name="$1"; shift
  if "$@" >"$OUT/$name.log" 2>&1; then echo 0 >"$OUT/$name.rc"; else echo $? >"$OUT/$name.rc"; fi
  cat "$OUT/$name.log"
}

case "${1:-}" in
  check)
    sed -i '/synthetic-package/d' l10n.yaml
    grep -q '^  generate: true' pubspec.yaml || sed -i 's/^flutter:$/flutter:\n  generate: true/' pubspec.yaml
    step prepare sh -c 'flutter pub get && flutter gen-l10n'
    # فقط خطاهای واقعی شکست حساب می‌شوند؛ هشدارها فقط شمرده می‌شوند
    step analyze flutter analyze --no-fatal-infos --no-fatal-warnings lib test
    step test flutter test
    step worker sh -c 'node --test test/worker/*.test.mjs'
    ;;
  report)
    BODY="$OUT/report.md"; fails=0; ROWS=""
    for pair in "prepare:آماده‌سازی پکیج‌ها" "analyze:تحلیل کد Dart" "test:تست‌های Flutter" "worker:تست‌های سرور"; do
      n="${pair%%:*}"; label="${pair#*:}"
      rc="$(cat "$OUT/$n.rc" 2>/dev/null || echo '?')"
      if [ "$rc" = 0 ]; then ROWS+="| ✅ | $label |"$'\n'; else ROWS+="| ❌ | $label |"$'\n'; fails=$((fails+1)); fi
    done
    {
      if [ "$fails" = 0 ]; then echo "## ✅ کد سالم است"; else echo "## ❌ $fails بخش خطا دارد"; fi
      echo; echo "آخرین بررسی: $(date -u '+%Y-%m-%d %H:%M') UTC"; echo
      echo "| | بخش |"; echo "|---|---|"; printf '%s' "$ROWS"
      echo; echo "هشدارها: $(grep -cE '^ *warning •' "$OUT/analyze.log" 2>/dev/null || true)"
      for n in prepare analyze test worker; do
        [ "$(cat "$OUT/$n.rc" 2>/dev/null)" = 0 ] && continue
        [ -f "$OUT/$n.log" ] || continue
        echo; echo "### $n"; echo '```'
        if [ "$n" = analyze ]; then grep -E '^ *error •' "$OUT/$n.log" | head -40; else tail -n 40 "$OUT/$n.log"; fi \
          | tr -d '`' | cut -c1-300
        echo '```'
      done
    } >"$BODY"
    bash "$HERE/report.sh" put "🧪 ایجنت تست کد: وضعیت" "$BODY"
    [ "$fails" = 0 ]
    ;;
  *) echo "usage: code.sh check|report" >&2; exit 2 ;;
esac
