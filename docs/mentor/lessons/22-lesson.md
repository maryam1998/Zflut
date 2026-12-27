# 📘 درس 22: ساختار و دسترسی‌ها (Android)

## در پروژه چه می‌کند؟
اجازه‌هایی که اپ از گوشی می‌خواهد.

## اصطلاحات
**Manifest:** شناسنامه‌ی اپ. **permission:** اجازه‌ای که اپ می‌خواهد.

## کد پروژه
📍 `android/app/src/main/AndroidManifest.xml` — خط 4 تا 10
```xml
   4 |     <uses-permission android:name="android.permission.CAMERA" />
   5 |     <uses-feature android:name="android.hardware.camera" android:required="false" />
   6 |     <uses-feature android:name="android.hardware.camera.front" android:required="false" />
   7 | 
   8 |     <uses-permission android:name="android.permission.INTERNET" />
   9 |     <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
  10 |     <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
```

## توضیح خط‌به‌خط
- `CAMERA`: دوربین.
- `uses-feature ... required="false"`: گوشی بدون دوربین هم نصب کند.
- `INTERNET`: اینترنت.
- `ACCESS_NETWORK_STATE`: وضعیت شبکه.
- `SYSTEM_ALERT_WINDOW`: نمایش روی برنامه‌های دیگر (حساس).

## منابع رسمی
- https://developer.android.com/guide/topics/permissions/overview
