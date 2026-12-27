# 📘 درس 3: async و Future (Dart)

## در پروژه چه می‌کند؟
ورود با ایمیل و رمز را انجام می‌دهد.

## اصطلاحات
**Future:** جوابی که بعداً می‌رسد. **async/await:** منتظر جواب بمان بدون قفل شدن صفحه. **پارامتر نام‌دار:** ورودی با اسم.

## کد پروژه
📍 `lib/features/auth/data/auth_repository.dart` — خط 22 تا 27
```dart
  22 |   Future<AuthResponse> signInWithEmail({
  23 |     required String email,
  24 |     required String password,
  25 |   }) {
  26 |     return _client.signInWithPassword(email: email, password: password);
  27 |   }
```

## توضیح خط‌به‌خط
- `Future<AuthResponse>`: جواب ورود بعداً می‌رسد.
- `required String email`: ایمیل اجباری است.
- `required String password`: رمز اجباری است.
- `_client.signInWithPassword(...)`: کار را به بخش ارتباط با سرور می‌سپارد و Future آن را برمی‌گرداند.

## منابع رسمی
- https://dart.dev/language/async
