# 📘 درس 23: پل Flutter و Java

## اصطلاحات
**پل (platform channel):** پیام بین Dart و Java. **تابع به‌عنوان ورودی:** کاری که به تابع دیگر می‌دهیم.

## کد واقعی
`lib/core/bridge/linlearn_bridge.dart`
```dart
  static Future<bool> _ok(Future<dynamic> Function() f) async {
    try {
      await f();
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
```
## توضیح خط‌به‌خط
- `_ok(... f)`: یک کار async می‌گیرد.
- `await f()`: اجرایش می‌کند.
- `return true`: موفق شد.
- `catch`: اگر پل خطا داد، `false` به‌جای کرش.

## مثال مستقل
```dart
Future<bool> ok(Future<void> Function() f) async {
  try { await f(); return true; } catch (_) { return false; }
}
void main() async => print(await ok(() async => throw 'x'));
```
## تمرین پروژه
در `LinLearnBridge` یک تابع پیدا کن و مسیر آن را تا `LinglearnBridge.java` دنبال کن.

## سؤال‌ها
1. چرا Java لازم است؟
2. اگر گوشی قابلیت را نداشت چه شود؟

## منابع رسمی
- https://docs.flutter.dev/platform-integration/platform-channels
