# پشتیبان‌گیری و بازیابی

## یک‌بار تنظیم کن
در GitHub → Settings → Secrets and variables → Actions:
- `SUPABASE_DB_URL`: در Supabase دکمه‌ی Connect → **Session pooler** (پورت 5432)، با رمز دیتابیس. آدرس Direct روی GitHub کار نمی‌کند (IPv6).
- `BACKUP_PASSPHRASE`: یک عبارت طولانی. بیرون از GitHub هم نگه دار؛ اگر گم شود، پشتیبان‌ها باز نمی‌شوند.
- `CLOUDFLARE_API_TOKEN` و `CLOUDFLARE_ACCOUNT_ID` را از قبل داری.

فایل `.github/workflows/backup-data.yml` را **دستی** بساز (ورک‌فلوی زیپ، پوشه‌ی `.github` را حذف می‌کند).
سپس Actions → Backup data → Run workflow.

## خروجی
Releases → پیش‌نویسِ `backup-تاریخ`. ۳۰ نسخه‌ی آخر می‌ماند. هر ماه یک فایل را روی کامپیوتر خودت هم دانلود کن.

## بازیابی
1. `bash scripts/backup/restore.sh open backup-....tar.gz.gpg`
2. D1: `npx wrangler d1 create NEW_NAME`، سپس `bash scripts/backup/restore.sh d1 NEW_NAME`، سپس `database_id` و `database_name` در `wrangler.toml`.
3. Supabase: پروژه‌ی جدید، اجرای `supabase/*.sql` در SQL Editor، سپس `TARGET_DB_URL=... bash scripts/backup/restore.sh supabase` (نیاز به `psql`).
4. پوشه‌ی `restore/` را پاک کن و هرگز commit نکن.

## محدودیت‌ها
- هنگام خروجی گرفتن، D1 چند لحظه (بسته به حجم) جواب نمی‌دهد.
- در پروژه‌ی Supabase جدید، کاربران باید دوباره وارد شوند و آدرس و کلیدها در Secrets عوض شوند.
- Secretهای Worker و تنظیمات پنل Supabase (گوگل، ایمیل) در این پشتیبان نیستند.
