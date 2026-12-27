# 📘 درس 9: کارایی (Flutter)

## اصطلاحات
**پیش‌بارگذاری:** داده را قبل از نیاز بخوان. **فریم:** یک تصویر صفحه؛ کار سنگین آن را کند می‌کند.

## کد واقعی
`lib/core/providers/preload.dart`
```dart
void startDataPreload(ProviderContainer c) {
  if (_started) return;
  _started = true;
  // سبک‌ها فوراً
  unawaited(c.read(dailyWordsLoaderProvider.future));
  unawaited(c.read(conversationLoaderProvider.future));
  // فایل‌های سنگین (اسلنگ ۳۶۰KB، Vocab in use ۱٫۲MB) کمی بعد تا اولین فریم‌ها نپرند
  Future.delayed(const Duration(milliseconds: 500), () {
```
## توضیح خط‌به‌خط
- `void`: چیزی برنمی‌گرداند.
- `if (_started) return;`: فقط یک بار اجرا شود.
- `_started = true;`: علامت بگذار.
- `unawaited(...)`: شروع کن و منتظر نمان.
- `Future.delayed`: فایل‌های سنگین کمی بعد.

## مثال مستقل
```dart
void main() {
  print('UI');
  Future.delayed(Duration(milliseconds: 500), () => print('heavy'));
}
```
## تمرین پروژه
ترتیب سه کار «نمایش منو، خواندن فایل بزرگ، خواندن تنظیمات» را بنویس و دلیل بیاور.

## سؤال‌ها
1. چرا همه چیز همزمان شروع نمی‌شود؟
2. `_started` جلوی چه چیزی را می‌گیرد؟

## منابع رسمی
- https://docs.flutter.dev/perf
