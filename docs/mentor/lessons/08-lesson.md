# 📘 درس 8: State و Riverpod (Flutter)

## در پروژه چه می‌کند؟
«ورود به‌عنوان مهمان» را نگه می‌دارد.

## اصطلاحات
**state:** وضعیت فعلی که با تغییرش صفحه تازه می‌شود. **Riverpod:** کتابخانه‌ی مدیریت state.

## کد پروژه
📍 `lib/features/auth/providers/auth_provider.dart` — خط 22 تا 34
```dart
  22 | class GuestModeNotifier extends StateNotifier<bool> {
  23 |   final SharedPreferences _sp;
  24 |   GuestModeNotifier(this._sp) : super(_sp.getBool(kGuestPrefKey) ?? false);
  25 | 
  26 |   Future<void> enter() async {
  27 |     state = true;
  28 |     await _sp.setBool(kGuestPrefKey, true);
  29 |   }
  30 | 
  31 |   Future<void> leave() async {
  32 |     state = false;
  33 |     await _sp.remove(kGuestPrefKey);
  34 |   }
```

## توضیح خط‌به‌خط
- `extends StateNotifier<bool>`: نگهبان یک بله/خیر («حالت مهمان؟»).
- `_sp`: حافظه‌ی ساده‌ی گوشی.
- `super(... ?? false)`: مقدار اول از حافظه؛ اگر نبود «نه».
- `enter()`: مهمان شو و ذخیره کن.
- `leave()`: خارج شو و پاک کن.

## منابع رسمی
- https://riverpod.dev
