#!/usr/bin/env bash
# بازیابی (Git Bash / Linux / macOS)
#   bash scripts/backup/restore.sh open FILE.gpg            ← باز کردن در پوشه‌ی restore/
#   bash scripts/backup/restore.sh d1 NEW_DB_NAME           ← ورود به یک D1 «خالی و جدید»
#   TARGET_DB_URL=... bash scripts/backup/restore.sh supabase   ← ورود به پروژه‌ی Supabase «جدید»
set -euo pipefail
DIR=restore
case "${1:-}" in
  open)
    mkdir -p "$DIR"
    read -r -s -p "BACKUP_PASSPHRASE: " PASS; echo
    gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 -d "$2" 3<<<"$PASS" | tar -C "$DIR" -xz
    cat "$DIR/manifest.txt"
    (cd "$DIR" && grep -E '  (d1|supabase-data)\.sql$' manifest.txt | sha256sum -c -)
    ;;
  d1)
    NAME="${2:?نام دیتابیس جدید را بده}"
    [ "$NAME" != "phrasebook-tr-cache" ] || { echo "روی دیتابیسِ اصلی بازیابی نکن"; exit 1; }
    npx --yes wrangler@4 d1 execute "$NAME" --remote --file="$DIR/d1.sql" -y
    ;;
  supabase)
    : "${TARGET_DB_URL:?TARGET_DB_URL را تنظیم کن}"
    N="$(psql "$TARGET_DB_URL" -X -At -v ON_ERROR_STOP=1 -c 'select count(*) from auth.users')"
    [ "$N" = "0" ] || { echo "مقصد $N کاربر دارد؛ فقط روی پروژه‌ی خالی بازیابی کن"; exit 1; }
    # transaction_timeout روی Postgres قدیمی‌تر از 17 شناخته نمی‌شود
    { echo "SET session_replication_role = replica;"; sed '/^SET transaction_timeout/d' "$DIR/supabase-data.sql"; } \
      | psql "$TARGET_DB_URL" -X -q -v ON_ERROR_STOP=1 --single-transaction
    echo "انجام شد"
    ;;
  *) sed -n '2,6p' "$0"; exit 1 ;;
esac
