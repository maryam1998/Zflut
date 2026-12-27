# 📘 درس 27: انتشار اپلیکیشن

## در پروژه چه می‌کند؟
فایل انتشار در Google Play را می‌سازد.

## اصطلاحات
**APK:** فایل نصبی. **AAB:** بسته برای Google Play. **release:** نسخه‌ی نهایی. **versionCode:** شماره‌ی نسخه که باید زیاد شود.

## کد پروژه
📍 `.github/workflows/build-apk.yml` — خط 72 تا 81
```yaml
  72 |       - name: Build STORE AAB (Google Play)
  73 |         env:
  74 |           KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
  75 |           KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
  76 |           KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
  77 |           VERSION_CODE: ${{ github.run_number }}
  78 |         run: >
  79 |           flutter build appbundle --release --flavor store --target-platform android-arm64
  80 |           --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }}
  81 |           --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}
```

## توضیح خط‌به‌خط
- `env`: رمزهای امضا از Secretها.
- `VERSION_CODE: run_number`: هر ساخت شماره‌ی تازه.
- `flutter build appbundle --release`: ساخت AAB.
- `--flavor store`: گونه‌ی مخصوص فروشگاه.
- `--dart-define`: تنظیمات زمان ساخت.

## منابع رسمی
- https://docs.flutter.dev/deployment/android
