// 🌐 مدیریتِ مرکزیِ متن‌های دوجهته (فقط برای نمایش؛ متنِ ذخیره‌شده تغییر نمی‌کند).
import 'package:flutter/widgets.dart';

const String _lri = '\u2066', _fsi = '\u2068', _pdi = '\u2069';
const String _ar = r'\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF';
final RegExp _rtlWord = RegExp('[$_ar]+');
final RegExp _ltrWord =
    RegExp(r'[A-Za-z\u00C0-\u024F\u0400-\u04FF\u3040-\u9FFF\uAC00-\uD7AF]+');
final RegExp _latinRun = RegExp(
    r'''[(\[]?[A-Za-z\u00C0-\u024F0-9](?:[A-Za-z\u00C0-\u024F0-9 ’',.\-/&:()\[\]!?]*[A-Za-z\u00C0-\u024F0-9)\]])?[!?]*''');
final RegExp _rtlRun = RegExp('[$_ar](?:[$_ar 0-9\\u200C]*[$_ar])?');

/// جهتِ پاراگراف: اگر با حرفِ راست‌به‌چپ شروع شود یا بیشترِ کلمه‌ها RTL باشند → RTL.
TextDirection textDir(String s) {
  final r = _rtlWord.firstMatch(s);
  final l = _ltrWord.firstMatch(s);
  if (r == null) return l == null ? TextDirection.rtl : TextDirection.ltr;
  if (l == null || r.start < l.start) return TextDirection.rtl;
  return _rtlWord.allMatches(s).length > _ltrWord.allMatches(s).length
      ? TextDirection.rtl
      : TextDirection.ltr;
}

/// عبارت‌های جهتِ مخالف را ایزوله می‌کند. فقط برای متنِ غیرقابل‌انتخاب.
String bidiIsolate(String s, [TextDirection? dir]) => s.split('\n').map((line) {
      if ((dir ?? textDir(line)) == TextDirection.ltr) {
        return line.replaceAllMapped(_rtlRun, (m) => '$_fsi${m[0]}$_pdi');
      }
      return line.replaceAllMapped(_latinRun, (m) {
        var t = m[0]!;
        if (!_ltrWord.hasMatch(t)) return t; // عددِ تنها
        var lead = '';
        if (t.startsWith('(') && '('.allMatches(t).length > ')'.allMatches(t).length) {
          lead = '(';
          t = t.substring(1);
        }
        var tail = '';
        if (t.endsWith(')') && ')'.allMatches(t).length > '('.allMatches(t).length) {
          tail = ')';
          t = t.substring(0, t.length - 1);
        }
        return '$lead$_lri$t$_pdi$tail';
      });
    }).join('\n');

/// ترتیبِ نمایشِ گرامر: ترجمه پیش از پرسش.
String grammarOrder(String s) {
  final q = RegExp(r'(?:💬\s*)?(?:#+\s*)?\**(?:پرسش|Question)\**\s*:').firstMatch(s);
  final t = RegExp(r'(?:#+\s*)?\**(?:ترجمه|Translation)\**\s*:').firstMatch(s);
  if (q == null || t == null || t.start < q.start) return s;
  return '${s.substring(0, q.start)}${s.substring(t.start).trim()}\n'
      '${s.substring(q.start, t.start).trim()}';
}
