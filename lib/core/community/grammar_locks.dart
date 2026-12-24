// 👑 شناسه‌ی «یک پرسش‌وپاسخِ» گرامر وقتی جدا ذخیره/منتشر می‌شود.
import 'dart:convert';

class GrammarLocks {
  GrammarLocks._();

  /// client_id پایدارِ یک پرسش‌وپاسخ. FNV-1a روی متنِ پرسش.
  static String id(String base, String question) {
    var h = 0x811c9dc5;
    for (final b in utf8.encode(question.trim())) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return '$base:q${h.toRadixString(16).padLeft(8, '0')}';
  }
}
