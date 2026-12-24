// 🔒 قفلِ مدیر روی «یک پرسش‌وپاسخِ» گرامر: پرسشِ قفل‌شده هیچ‌وقت منتشر نمی‌شود.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class GrammarLocks {
  GrammarLocks._();

  static const String _kKey = 'zflut-grammar-lock-v1';

  /// شناسه‌ی پایدارِ یک پرسش‌وپاسخ (همان client_id انتشارِ تکی). FNV-1a روی متنِ پرسش.
  static String id(String base, String question) {
    var h = 0x811c9dc5;
    for (final b in utf8.encode(question.trim())) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return '$base:q${h.toRadixString(16).padLeft(8, '0')}';
  }

  static bool isLocked(SharedPreferences p, String qaId) =>
      (p.getStringList(_kKey) ?? const <String>[]).contains(qaId);

  static Future<void> setLocked(SharedPreferences p, String qaId, bool locked) async {
    final s = (p.getStringList(_kKey) ?? const <String>[]).toSet();
    locked ? s.add(qaId) : s.remove(qaId);
    await p.setStringList(_kKey, s.toList());
  }

  /// رشته‌ی پرسش‌وپاسخ بدونِ قفل‌شده‌ها.
  static List<Map<String, dynamic>> visible(SharedPreferences p, String base, List<dynamic> thread) => [
        for (final t in thread)
          if (t is Map && !isLocked(p, id(base, (t['question'] ?? '').toString())))
            Map<String, dynamic>.from(t),
      ];
}
