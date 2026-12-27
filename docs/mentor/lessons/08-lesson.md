# 📘 درس 8: State و Riverpod (Flutter)

## اصطلاحات
**state:** وضعیت فعلی که با تغییرش صفحه تازه می‌شود. **Riverpod:** کتابخانه‌ی مدیریت state.

## کد واقعی
`lib/features/auth/providers/auth_provider.dart`
```dart
class GuestModeNotifier extends StateNotifier<bool> {
  final SharedPreferences _sp;
  GuestModeNotifier(this._sp) : super(_sp.getBool(kGuestPrefKey) ?? false);

  Future<void> enter() async {
    state = true;
    await _sp.setBool(kGuestPrefKey, true);
  }

  Future<void> leave() async {
    state = false;
    await _sp.remove(kGuestPrefKey);
  }
```
## توضیح خط‌به‌خط
- `extends StateNotifier<bool>`: نگهبان یک بله/خیر («حالت مهمان؟»).
- `_sp`: حافظه‌ی ساده‌ی گوشی.
- `super(... ?? false)`: مقدار اول از حافظه؛ اگر نبود «نه».
- `enter()`: مهمان شو و ذخیره کن.
- `leave()`: خارج شو و پاک کن.

## مثال مستقل
```dart
class Counter {
  int state = 0;
  void add() => state++;
}
void main() { final c = Counter(); c.add(); print(c.state); }
```
## تمرین پروژه
کلاسی مشابه برای «حالت تاریک» با `on()` و `off()` بنویس.

## سؤال‌ها
1. `??` یعنی چه؟
2. چرا مقدار را ذخیره می‌کنیم؟

## منابع رسمی
- https://riverpod.dev
