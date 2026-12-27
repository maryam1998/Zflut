# 📘 درس 22: ساختار و دسترسی‌ها (Android)

## اصطلاحات
**Manifest:** شناسنامه‌ی اپ. **permission:** اجازه‌ای که اپ می‌خواهد.

## کد واقعی
`android/app/src/main/AndroidManifest.xml`
```xml
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-feature android:name="android.hardware.camera" android:required="false" />
    <uses-feature android:name="android.hardware.camera.front" android:required="false" />

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
```
## توضیح خط‌به‌خط
- `CAMERA`: دوربین.
- `uses-feature ... required="false"`: گوشی بدون دوربین هم نصب کند.
- `INTERNET`: اینترنت.
- `ACCESS_NETWORK_STATE`: وضعیت شبکه.
- `SYSTEM_ALERT_WINDOW`: نمایش روی برنامه‌های دیگر (حساس).

## مثال مستقل
```xml
<uses-permission android:name="android.permission.INTERNET" />
```
## تمرین پروژه
همه‌ی permissionهای فایل را فهرست کن و کنار هرکدام قابلیت مربوط را بنویس.

## سؤال‌ها
1. کدام‌ها حساس‌اند؟
2. دسترسی اضافه چه ضرری دارد؟

## منابع رسمی
- https://developer.android.com/guide/topics/permissions/overview
