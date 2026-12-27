# 📘 درس 23: پل Flutter و Java

## در پروژه چه می‌کند؟
خطای بخش اندروید را می‌گیرد تا اپ بسته نشود.

## اصطلاحات
**پل (platform channel):** پیام بین Dart و Java. **تابع به‌عنوان ورودی:** کاری که به تابع دیگر می‌دهیم.

## کد پروژه
📍 `lib/core/bridge/linlearn_bridge.dart` — خط 109 تا 116
```dart
 109 |   static Future<bool> _ok(Future<dynamic> Function() f) async {
 110 |     try {
 111 |       await f();
 112 |       return true;
 113 |     } on PlatformException {
 114 |       return false;
 115 |     } on MissingPluginException {
 116 |       return false;
```

## توضیح خط‌به‌خط
- `_ok(... f)`: یک کار async می‌گیرد.
- `await f()`: اجرایش می‌کند.
- `return true`: موفق شد.
- `catch`: اگر پل خطا داد، `false` به‌جای کرش.

## منابع رسمی
- https://docs.flutter.dev/platform-integration/platform-channels
