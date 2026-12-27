# 📘 درس 25: Secret و امضای اپ

## در پروژه چه می‌کند؟
کلید امضای اپ را هنگام ساخت آماده می‌کند.

## اصطلاحات
**Secret:** مقدار محرمانه. **keystore:** کلید امضای اپ. **base64:** تبدیل فایل به متن (رمزنگاری نیست).

## کد پروژه
📍 `.github/workflows/build-apk.yml` — خط 51 تا 57
```yaml
  51 |       - name: Decode Keystore
  52 |         run: |
  53 |           echo "${{ secrets.KEYSTORE_BASE64 }}" \
  54 |           | tr -d '\r\n' \
  55 |           | sed 's/-----[A-Z ]*-----//g' \
  56 |           | base64 -d > android/app/release-key.jks
  57 |           ls -lh android/app/release-key.jks
```

## توضیح خط‌به‌خط
- `secrets.KEYSTORE_BASE64`: کلید از تنظیمات GitHub.
- `tr -d`: حذف خط‌های اضافه.
- `sed`: حذف سرخط‌ها.
- `base64 -d > ...jks`: دوباره به فایل تبدیل کن.

## منابع رسمی
- https://docs.github.com/en/actions/security-for-github-actions
- https://developer.android.com/studio/publish/app-signing
