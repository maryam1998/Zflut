# 🧭 مشاور فنی، مالی و زیرساخت

## راه‌اندازی (یک بار)
1. زیپ را در ریشه‌ی ریپو آپلود کن.
2. فایل ورک‌فلو را دستی بساز (زیپ پوشه‌ی `.github` را نمی‌برد):
   گیت‌هاب → Add file → Create new file → نام `.github/workflows/agent-advisor.yml` → متن فایل را بچسبان → Commit.
3. Actions → Agent - Advisor → Run workflow.
4. گزارش: Issues → «🧭 مشاور فنی، مالی و زیرساخت ALL LING ONE».

## چطور کار می‌کند
- هر روز می‌خواند؛ فقط اگر پیشنهاد عوض شود (یا ۳۰ روز بگذرد) گزارش را تازه می‌کند.
- ویرایش Issue اعلان نمی‌فرستد؛ هفته‌ای یک بار نگاهش کن.
- قانون‌محور است و مدل AI ندارد. برای سؤال، متن کارت را برای Claude بفرست.

## متغیرهای اختیاری
Settings → Secrets and variables → Actions → Variables

| نام | مقدار | کی |
|---|---|---|
| `ADVISOR_CANNOT_PAY` | `yes` | پرداخت خارجی ممکن نیست |
| `ADVISOR_SERVICE_UNSTABLE` | `yes` | سرویس فعلی قطع و وصل می‌شود |
| `CF_PLAN` | `paid` | پلن Cloudflare پولی شد |
| `SUPABASE_PLAN` | `pro` | پلن Supabase پولی شد |
| `RESTORE_TESTED` | تاریخ | بازیابی بکاپ را تمرین کردی |

## قیمت‌ها
در `scripts/agents/advisor_catalog.json` دستی نگه داشته می‌شوند. بعد از ۴۵ روز هشدار «قدیمی» می‌خورند.
