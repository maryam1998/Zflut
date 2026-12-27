# 📘 درس 2: تابع و شرط (Dart)

## در پروژه چه می‌کند؟
تعیین می‌کند اپ با کدام تب باز شود.

## اصطلاحات
**تابع:** چند دستور با یک اسم. **شرط (`if`):** فقط وقتی درست باشد اجرا کن. **return:** جواب تابع.

## کد پروژه
📍 `lib/core/router/app_router.dart` — خط 34 تا 40
```dart
  34 | String _startLocation(Ref ref) {
  35 |   try {
  36 |     final saved = ref.read(sharedPrefsProvider).getString(kLastTabPrefKey);
  37 |     if (saved != null && kRestorableTabs.contains(saved)) return saved;
  38 |   } catch (_) {}
  39 |   return '/conversations';
  40 | }
```

## توضیح خط‌به‌خط
- `String _startLocation(Ref ref)`: تابعی که متن برمی‌گرداند؛ `ref` ورودی آن است.
- `try { }`: امتحان کن؛ اگر خطا شد اپ نخوابد.
- `final saved = ...`: آخرین تبِ ذخیره‌شده را بخوان.
- `if (saved != null && ...)`: اگر خالی نیست **و** جزو تب‌های مجاز است، همان را برگردان.
- `catch (_) {}`: خطا را نادیده بگیر.
- `return '/conversations';`: در غیر این صورت تب مکالمه.

## منابع رسمی
- https://dart.dev/language/functions
- https://dart.dev/language/branches
