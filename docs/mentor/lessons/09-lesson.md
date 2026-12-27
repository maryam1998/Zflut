# 📘 درس 9: کارایی (Flutter)

## در پروژه چه می‌کند؟
داده‌ی تب‌ها را از قبل می‌خواند تا سریع باز شوند.

## اصطلاحات
**پیش‌بارگذاری:** داده را قبل از نیاز بخوان. **فریم:** یک تصویر صفحه؛ کار سنگین آن را کند می‌کند.

## کد پروژه
📍 `lib/core/providers/preload.dart` — خط 13 تا 20
```dart
  13 | void startDataPreload(ProviderContainer c) {
  14 |   if (_started) return;
  15 |   _started = true;
  16 |   // سبک‌ها فوراً
  17 |   unawaited(c.read(dailyWordsLoaderProvider.future));
  18 |   unawaited(c.read(conversationLoaderProvider.future));
  19 |   // فایل‌های سنگین (اسلنگ ۳۶۰KB، Vocab in use ۱٫۲MB) کمی بعد تا اولین فریم‌ها نپرند
  20 |   Future.delayed(const Duration(milliseconds: 500), () {
```

## توضیح خط‌به‌خط
- `void`: چیزی برنمی‌گرداند.
- `if (_started) return;`: فقط یک بار اجرا شود.
- `_started = true;`: علامت بگذار.
- `unawaited(...)`: شروع کن و منتظر نمان.
- `Future.delayed`: فایل‌های سنگین کمی بعد.

## منابع رسمی
- https://docs.flutter.dev/perf
