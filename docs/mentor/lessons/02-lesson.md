# 📘 درس 2: تابع و شرط (Dart)

## اصطلاحات
**تابع:** چند دستور با یک اسم. **شرط (`if`):** فقط وقتی درست باشد اجرا کن. **return:** جواب تابع.

## کد واقعی
`lib/core/router/app_router.dart`
```dart
String _startLocation(Ref ref) {
  try {
    final saved = ref.read(sharedPrefsProvider).getString(kLastTabPrefKey);
    if (saved != null && kRestorableTabs.contains(saved)) return saved;
  } catch (_) {}
  return '/conversations';
}
```
## توضیح خط‌به‌خط
- `String _startLocation(Ref ref)`: تابعی که متن برمی‌گرداند؛ `ref` ورودی آن است.
- `try { }`: امتحان کن؛ اگر خطا شد اپ نخوابد.
- `final saved = ...`: آخرین تبِ ذخیره‌شده را بخوان.
- `if (saved != null && ...)`: اگر خالی نیست **و** جزو تب‌های مجاز است، همان را برگردان.
- `catch (_) {}`: خطا را نادیده بگیر.
- `return '/conversations';`: در غیر این صورت تب مکالمه.

## مثال مستقل
```dart
String greet(String? name) {
  if (name != null) return 'Hi $name';
  return 'Hi';
}
void main() { print(greet('Sara')); print(greet(null)); }
```
## تمرین پروژه
تابعی بنویس که نام تب ذخیره‌شده را بگیرد و اگر خالی بود `/words` برگرداند.

## سؤال‌ها
1. `!=` یعنی چه؟
2. اگر `saved` خالی باشد چه برمی‌گردد؟

## منابع رسمی
- https://dart.dev/language/functions
- https://dart.dev/language/branches
