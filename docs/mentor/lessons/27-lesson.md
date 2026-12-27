# 📘 درس 27: انتشار اپلیکیشن

## اصطلاحات
**APK:** فایل نصبی. **AAB:** بسته برای Google Play. **release:** نسخه‌ی نهایی. **versionCode:** شماره‌ی نسخه که باید زیاد شود.

## کد واقعی
`.github/workflows/build-apk.yml`
```yaml
      - name: Build STORE AAB (Google Play)
        env:
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
          VERSION_CODE: ${{ github.run_number }}
        run: > 
          flutter build appbundle --release --flavor store --target-platform android-arm64 
          --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }} 
          --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}
```
## توضیح خط‌به‌خط
- `env`: رمزهای امضا از Secretها.
- `VERSION_CODE: run_number`: هر ساخت شماره‌ی تازه.
- `flutter build appbundle --release`: ساخت AAB.
- `--flavor store`: گونه‌ی مخصوص فروشگاه.
- `--dart-define`: تنظیمات زمان ساخت.

## مثال مستقل
```bash
flutter create hello
cd hello
flutter build apk --release
```
## تمرین پروژه
چک‌لیست انتشار بنویس و با Issue مدیر پروژه مقایسه کن.

## سؤال‌ها
1. فرق APK و AAB؟
2. چرا versionCode زیاد می‌شود؟

## منابع رسمی
- https://docs.flutter.dev/deployment/android
