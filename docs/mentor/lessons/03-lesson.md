# 📘 درس 3: async و Future (Dart)

## اصطلاحات
**Future:** جوابی که بعداً می‌رسد. **async/await:** منتظر جواب بمان بدون قفل شدن صفحه. **پارامتر نام‌دار:** ورودی با اسم.

## کد واقعی
`lib/features/auth/data/auth_repository.dart`
```dart
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.signInWithPassword(email: email, password: password);
  }
```
## توضیح خط‌به‌خط
- `Future<AuthResponse>`: جواب ورود بعداً می‌رسد.
- `required String email`: ایمیل اجباری است.
- `required String password`: رمز اجباری است.
- `_client.signInWithPassword(...)`: کار را به بخش ارتباط با سرور می‌سپارد و Future آن را برمی‌گرداند.

## مثال مستقل
```dart
Future<String> load() async {
  await Future.delayed(Duration(seconds: 2));
  return 'done';
}
void main() async { print('start'); print(await load()); }
```
## تمرین پروژه
تابع `fakeLogin` بنویس که ۱ ثانیه صبر کند و `true` برگرداند.

## سؤال‌ها
1. چرا ورود `Future` است؟
2. `required` چه می‌کند؟

## منابع رسمی
- https://dart.dev/language/async
