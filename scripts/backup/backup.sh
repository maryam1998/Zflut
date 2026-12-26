#!/usr/bin/env bash
# پشتیبانِ D1 و Supabase ← بررسی ← رمزنگاری ← Draft Release
set -euo pipefail
umask 077

for v in CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID SUPABASE_DB_URL BACKUP_PASSPHRASE GH_TOKEN REPO; do
  [ -n "${!v:-}" ] || { echo "::error::متغیر $v تنظیم نشده"; exit 1; }
done

KEEP=30
STAMP="$(date -u +%Y%m%d-%H%M)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
OUT="$WORK/data"; mkdir -p "$OUT"

echo "== D1 export"
npx --yes wrangler@4 d1 export phrasebook-tr-cache --remote --output "$OUT/d1.sql"

echo "== D1 verify (restore into temporary SQLite)"
command -v sqlite3 >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq sqlite3; }
sqlite3 -bail "$WORK/check.db" < "$OUT/d1.sql" >/dev/null
[ "$(sqlite3 "$WORK/check.db" 'PRAGMA integrity_check;')" = "ok" ] || { echo "::error::D1 integrity_check"; exit 1; }
D1_TABLES="$(sqlite3 "$WORK/check.db" "SELECT count(*) FROM sqlite_master WHERE type='table';")"
[ "$D1_TABLES" -gt 0 ] || { echo "::error::خروجی D1 خالی است"; exit 1; }

echo "== Supabase dump"
pg() { docker run --rm -e PGURL="$SUPABASE_DB_URL" postgres:17 sh -c "$1"; }
src_count() { pg "psql \"\$PGURL\" -X -At -v ON_ERROR_STOP=1 -c 'select count(*) from $1'"; }
SRC_USERS="$(src_count auth.users)"
SRC_SYNC="$(src_count public.user_sync)"
pg 'pg_dump "$PGURL" --data-only --no-owner --no-privileges -t auth.users -t auth.identities -t public.user_sync' > "$OUT/supabase-data.sql"

rows() { awk -v p="COPY $1 " 'index($0,p)==1{f=1;next} f && $0=="\\."{exit} f{n++} END{print n+0}' "$OUT/supabase-data.sql"; }
USERS="$(rows auth.users)"; IDENT="$(rows auth.identities)"; SYNC="$(rows public.user_sync)"
if [ "$SRC_USERS" -gt 0 ] && [ "$USERS" -eq 0 ]; then echo "::error::کاربران در خروجی نیستند"; exit 1; fi
if [ "$SRC_SYNC" -gt 0 ] && [ "$SYNC" -eq 0 ]; then echo "::error::user_sync در خروجی نیست"; exit 1; fi

{
  echo "date_utc=$STAMP"
  echo "d1_tables=$D1_TABLES"
  echo "auth_users=$USERS (source=$SRC_USERS)"
  echo "auth_identities=$IDENT"
  echo "user_sync=$SYNC (source=$SRC_SYNC)"
  (cd "$OUT" && sha256sum d1.sql supabase-data.sql)
} > "$OUT/manifest.txt"

echo "== Encrypt + decrypt test"
FILE="$WORK/backup-$STAMP.tar.gz.gpg"
tar -C "$OUT" -czf "$WORK/plain.tar.gz" .
gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 --symmetric --cipher-algo AES256 \
  -o "$FILE" "$WORK/plain.tar.gz" 3<<<"$BACKUP_PASSPHRASE"
gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 -d "$FILE" 3<<<"$BACKUP_PASSPHRASE" \
  | cmp - "$WORK/plain.tar.gz"

echo "== Upload (draft release)"
gh release create "backup-$STAMP" "$FILE" -R "$REPO" --draft \
  --title "Backup $STAMP" --notes "نسخه‌ی پشتیبانِ رمزشده. منتشر (Publish) نشود."

# فقط backup-* ها؛ به Releaseهای بیلد دست نمی‌زند
gh api --paginate "repos/$REPO/releases?per_page=100" \
  --jq '.[] | select(.draft and (.tag_name | startswith("backup-"))) | "\(.tag_name) \(.id)"' \
  | sort -r | tail -n +$((KEEP + 1)) | awk '{print $2}' \
  | while read -r id; do gh api -X DELETE "repos/$REPO/releases/$id" --silent || true; done

grep -E '^(date|d1_|auth_|user_)' "$OUT/manifest.txt"
