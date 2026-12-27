# 📘 درس 7: ویجت (Flutter)

## در پروژه چه می‌کند؟
اگر اپ نتواند شروع شود، صفحه‌ی خطا نشان می‌دهد.

## اصطلاحات
**ویجت:** هر چیزی روی صفحه. **StatelessWidget:** ویجتی که حالتش عوض نمی‌شود. **build:** رسم صفحه.

## کد پروژه
📍 `lib/main.dart` — خط 170 تا 177
```dart
 170 | class StartupErrorApp extends StatelessWidget {
 171 |   final String title;
 172 |   final String details;
 173 |   const StartupErrorApp({super.key, required this.title, required this.details});
 174 | 
 175 |   @override
 176 |   Widget build(BuildContext context) {
 177 |     return MaterialApp(
```

## توضیح خط‌به‌خط
- `class StartupErrorApp extends ...`: یک نوع ویجت جدید.
- `final String title/details`: اطلاعاتی که می‌گیرد.
- `const StartupErrorApp({...})`: سازنده؛ هر دو ورودی اجباری‌اند.
- `@override Widget build`: اینجا ظاهر ساخته می‌شود.
- `return MaterialApp(`: ریشه‌ی اپ.

## منابع رسمی
- https://docs.flutter.dev/ui
