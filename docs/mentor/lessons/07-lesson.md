# 📘 درس 7: ویجت (Flutter)

## اصطلاحات
**ویجت:** هر چیزی روی صفحه. **StatelessWidget:** ویجتی که حالتش عوض نمی‌شود. **build:** رسم صفحه.

## کد واقعی
`lib/main.dart`
```dart
class StartupErrorApp extends StatelessWidget {
  final String title;
  final String details;
  const StartupErrorApp({super.key, required this.title, required this.details});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
```
## توضیح خط‌به‌خط
- `class StartupErrorApp extends ...`: یک نوع ویجت جدید.
- `final String title/details`: اطلاعاتی که می‌گیرد.
- `const StartupErrorApp({...})`: سازنده؛ هر دو ورودی اجباری‌اند.
- `@override Widget build`: اینجا ظاهر ساخته می‌شود.
- `return MaterialApp(`: ریشه‌ی اپ.

## مثال مستقل
```dart
import 'package:flutter/material.dart';
void main() => runApp(const MaterialApp(
  home: Scaffold(body: Center(child: Text('سلام')))));
```
## تمرین پروژه
در DartPad کارتی با عنوان «ورود» و یک دکمه بساز.

## سؤال‌ها
1. `build` چه برمی‌گرداند؟
2. `final` یعنی چه؟

## منابع رسمی
- https://docs.flutter.dev/ui
