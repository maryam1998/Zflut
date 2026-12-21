# تصویر AI برای کارت‌های موضوعی داستان و گرامر (جایگزین نسخه‌ی قبلی)

## اعمال (در ریشه‌ی پروژه)
1) محتوای ZIP را کپی و جایگزین کنید.
2) git apply index-topic-images.diff      (یا: patch -p1 < index-topic-images.diff)
3) اختیاری: npx wrangler secret put POLLINATIONS_API_KEY   (از enter.pollinations.ai؛ بدون آن رد می‌شود)
            npx wrangler secret put AI_HORDE_API_KEY       (بدون آن ناشناس و کندتر)
   پلن رایگان Worker سقف ۶۴ متغیر دارد و پروژه نزدیک آن است.
4) اول Worker، بعد اپ.

## رفتار
- کارت‌های موضوعی داستان‌ساز و گرامر. تصاویر بندانگشتی ویدیو (یوتیوب)، فیلتر «ویدیو»، کارت‌های زبان، چت و کارت‌های «منبع» مثل قبل.
- یک تصویر برای هر موضوع، مشترک بین همه‌ی کاربران (D1؛ جدول‌ها خودکار ساخته می‌شوند).
- موضوع ساخته‌ی کاربر فقط با Cloudflare ساخته می‌شود (۵ موضوع تازه در روز برای هر کاربر).
- سقف روزانه در CAPS داخل src/topic_images.js (Cloudflare: ۳۰ تصویر ≈ ۱۸۰۰ نورون از ۱۰٬۰۰۰ رایگان مشترک).
- WebP ۲۵۶px با binding «IMAGES»؛ اگر نشد، فرمت اصلی ذخیره می‌شود.

## تعویض یک تصویر نامناسب
npx wrangler d1 execute phrasebook-tr-cache --remote --command "DELETE FROM topic_images WHERE k='v1:health'"
گوشی‌هایی که تصویر را کش کرده‌اند فقط با بالا بردن نسخه (v1 در topic_art.dart و topic_images.js) تازه می‌شوند.

## تست
- node --test test/worker/topic_images.test.mjs : ۵ موفق (سرویس‌ها ساختگی؛ هیچ تصویر واقعی تولید نشده).
- Dart کامپایل و اجرا نشده: flutter analyze && flutter test test/topic_art_test.dart
