# 📘 درس 25: Secret و امضای اپ

## اصطلاحات
**Secret:** مقدار محرمانه. **keystore:** کلید امضای اپ. **base64:** تبدیل فایل به متن (رمزنگاری نیست).

## کد واقعی
`.github/workflows/build-apk.yml`
```yaml
      - name: Decode Keystore
        run: |
          echo "${{ secrets.KEYSTORE_BASE64 }}" \
          | tr -d '\r\n' \
          | sed 's/-----[A-Z ]*-----//g' \
          | base64 -d > android/app/release-key.jks
          ls -lh android/app/release-key.jks
```
## توضیح خط‌به‌خط
- `secrets.KEYSTORE_BASE64`: کلید از تنظیمات GitHub.
- `tr -d`: حذف خط‌های اضافه.
- `sed`: حذف سرخط‌ها.
- `base64 -d > ...jks`: دوباره به فایل تبدیل کن.

## مثال مستقل
```bash
echo -n "hello" | base64
echo aGVsbG8= | base64 -d
```
## تمرین پروژه
بدون نوشتن هیچ مقدار، فهرست اسم Secretهای workflowها و کاربرد هرکدام را بنویس.

## سؤال‌ها
1. اگر keystore گم شود چه می‌شود؟
2. چرا base64 امنیت نیست؟

## منابع رسمی
- https://docs.github.com/en/actions/security-for-github-actions
- https://developer.android.com/studio/publish/app-signing
