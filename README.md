# آزمایش Whisper Small CKB (بدون تغییر در برنامه)

روی کامپیوتر (اینترنت فقط برای نصب و دانلود لازم است؛ خودِ تشخیص آفلاین است). ffmpeg لازم است.

1. `pip install -r requirements.txt`
2. Common Voice «Central Kurdish» را از Mozilla Data Collective دانلود و باز کنید (CC0، حدود ۴ گیگ؛ بازنشرِ آن ممنوع است).
3. `python prepare_testset.py <پوشه‌ی دارای validated.tsv و clips> --n 100`
4. `python quantize.py`
5. `python evaluate.py`  → `summary.txt` و `results.tsv`

اندروید (گوشی با USB debugging):
`./android_bench.sh <sherpa-onnx-offline arm64> <پوشه‌ی .so> <پوشه‌ی sherpa-onnx-whisper-small> testset`
باینری را باید با NDK و `-DSHERPA_ONNX_ENABLE_BINARY=ON` بسازید (این مرحله آزموده نشده).

معیار پیشنهادی قبولی (قبل از دیدن نتیجه توافق کنید):
- CER حداکثر ۱۵٪ و هیچ گوینده‌ای بدتر از ۳۰٪
- افت CER پس از int8 کمتر از ۲ واحد
- RTF روی گوشی زیر ۱ و اوج RAM زیر ۱ گیگ

مجوزها: مدل Apache-2.0 (طبق کارت) | داده‌ی آموزش CC BY 4.0 (نام بردن لازم) | داده‌ی آزمون CC0.

هنوز نوشته نشده: تبدیل به فرمت sherpa (اگر کیفیت قبول شد).
