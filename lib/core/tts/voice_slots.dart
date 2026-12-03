import 'dart:convert';

import '../storage/local_storage.dart';

/// 🎭 جایگاهِ صدای گوینده‌ها در مکالمه: A («می‌شنوی») و B («می‌گی») برای هر زبان.
///
/// قاعده:
///  • کاربر در تنظیمات یک مدلِ صدا انتخاب کرد → برای A
///  • دفعه‌ی بعد که مدلِ دیگری انتخاب کرد → برای B
///  • بعدی دوباره برای A و همین‌طور به‌نوبت
///  • جایگاهی که هنوز انتخاب نشده همان صدای قبلی‌اش می‌ماند (ثابت)
///  • تا وقتی کاربر چیزی را عوض نکرده، همان پیش‌فرضِ قبلی (A = مرد، B = زن) است
class VoiceSlots {
  VoiceSlots._();

  static const String _key = 'convVoiceSlots';

  /// صدای نهاییِ A و B را برمی‌گرداند و تغییرِ «صدای فعالِ تنظیمات» را ثبت می‌کند.
  ///  • [installed] شناسه‌ی صداهای نصب‌شده‌ی این زبان
  ///  • [activeId] صدای فعالِ تنظیمات (null = نامعلوم/در حالِ تغییرِ خودکار → تغییر ثبت نشود)
  ///  • [defA]/[defB] پیش‌فرضِ قبلی (مرد/زن) وقتی جایگاه هنوز انتخاب نشده
  static ({String? a, String? b}) observe(
    LocalStorage store, {
    required String lang,
    required List<String> installed,
    required String? activeId,
    required String? defA,
    required String? defB,
    List<String> fallbackIds = const <String>[],
  }) {
    final all = store.readJson(_key);
    final raw = all[lang];
    final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final before = jsonEncode(m);

    String? s(String k) {
      final v = m[k];
      return v is String && v.isNotEmpty ? v : null;
    }

    String? ok(String? id) =>
        (id != null && installed.contains(id)) ? id : null;

    String? a = ok(s('a'));
    String? b = ok(s('b'));
    final ra = ok(s('ra')); // آخرین صدای نهاییِ A (برای ثابت نگه داشتنش)
    final rb = ok(s('rb'));
    final last = s('last');
    var nextB = m['nextB'] == true;
    var newLast = last;

    if (activeId != null && activeId != last) {
      if (last != null) {
        // کاربر مدلِ دیگری انتخاب کرده
        if (!nextB) {
          final prevA = a ?? ra;
          b ??= rb; // B همان که بود می‌ماند
          if (b == activeId) b = prevA; // همین صدا قبلاً B بود → جابه‌جا
          a = activeId;
        } else {
          final prevB = b ?? rb;
          a ??= ra; // A همان که بود می‌ماند
          if (a == activeId) a = prevB;
          b = activeId;
        }
        nextB = !nextB;
      }
      newLast = activeId;
    }

    var fa = a ?? defA;
    var fb = b ?? defB;
    if (fa != null && fa == fb) {
      // هر دو گوینده با یک صدا نخوانند
      String? alt(String x) {
        for (final id in <String?>[defA, defB, ...fallbackIds]) {
          if (id != null && id != x) return id;
        }
        return null;
      }

      if (a == null) {
        fa = alt(fb!) ?? fa;
      } else if (b == null) {
        fb = alt(fa) ?? fb;
      }
    }

    final next = <String, dynamic>{
      if (a != null) 'a': a,
      if (b != null) 'b': b,
      if (fa != null) 'ra': fa,
      if (fb != null) 'rb': fb,
      if (newLast != null) 'last': newLast,
      'nextB': nextB,
    };
    if (jsonEncode(next) != before) {
      all[lang] = next;
      store.writeJson(_key, all);
    }
    return (a: fa, b: fb);
  }
}
