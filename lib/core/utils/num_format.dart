import 'package:flutter/widgets.dart';

/// 🔢 نمایشِ اعداد در رابط کاربری.
/// وقتی زبانِ اپ فارسی است، رقم‌ها فارسی می‌شوند (۱۲۳) و هزارگان با «,» جدا می‌شود (۳,۰۰۰).
/// برای زبان‌های دیگر فقط جداکننده‌ی هزارگان اعمال می‌شود.

const List<String> _kFaDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

final RegExp _kToken = RegExp(r'[A-Za-z][A-Za-z0-9]*|[0-9]+');
final RegExp _kGroup = RegExp(r'\B(?=(\d{3})+(?!\d))');

/// آیا زبانِ رابطِ اپ فارسی است؟
bool isFaUi(BuildContext context) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa';

/// رقم‌های لاتین → فارسی. رقم‌هایی که بخشی از یک «کلمه‌ی لاتین» هستند
/// (مثل A1 ، C2 ، mp3) دست‌نخورده می‌مانند.
String toFaDigits(String s) {
  return s.replaceAllMapped(_kToken, (m) {
    final t = m[0]!;
    final u = t.codeUnitAt(0);
    if (u < 48 || u > 57) return t; // با حرف شروع شده → کلمه‌ی لاتین
    final sb = StringBuffer();
    for (var i = 0; i < t.length; i++) {
      sb.write(_kFaDigits[t.codeUnitAt(i) - 48]);
    }
    return sb.toString();
  });
}

/// 6342 → 6,342
String groupThousands(num n) {
  final neg = n < 0;
  final s = n.abs().round().toString().replaceAll(_kGroup, ',');
  return neg ? '-$s' : s;
}

/// فقط تبدیلِ رقم‌ها برای متن‌های آماده (در زبانِ فارسی). برای بقیه‌ی زبان‌ها بدون تغییر.
String localizeDigits(BuildContext context, String s) =>
    isFaUi(context) ? toFaDigits(s) : s;

/// عددِ صحیح با جداکننده‌ی هزارگان (و رقمِ فارسی در زبانِ فارسی).
String fmtCount(BuildContext context, num n) =>
    localizeDigits(context, groupThousands(n));
