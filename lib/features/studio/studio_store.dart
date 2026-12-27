// 📁 مسیر: lib/features/studio/studio_store.dart
//
// 👑 «Content-to-Conversation» — درس‌های مکالمه‌ای که مدیر از متنِ ویدیو / ترجمه‌ی زنده / ذره‌بین می‌سازد.
// جدا از موضوع‌های اصلیِ تبِ Talk نگه داشته می‌شوند (فقط روی همین گوشی).

import 'package:flutter/foundation.dart';

import '../../core/models/conversation.dart';
import '../../core/storage/local_storage.dart';

const List<String> kStudioLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

class StudioLine {
  final String who; // 'A' | 'B'
  final String text;
  const StudioLine(this.who, this.text);
}

class StudioStore {
  StudioStore._();

  static const String _key = 'zflut-studio-lessons-v1';

  /// با هر ذخیره/حذف بالا می‌رود (تبِ Talk دوباره ساخته می‌شود).
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// بعد از ذخیره: نامِ موضوعی که تبِ Talk باید باز کند.
  static final ValueNotifier<String?> openRequest = ValueNotifier<String?>(null);

  static List<Map<String, dynamic>> _items(LocalStorage ls) {
    final raw = ls.readJson(_key)['items'];
    return [
      if (raw is List)
        for (final e in raw)
          if (e is Map) Map<String, dynamic>.from(e),
    ];
  }

  static List<ConversationTopic> topics(LocalStorage ls) => [
        for (final m in _items(ls))
          ConversationTopic(
            id: (m['id'] ?? '').toString(),
            kind: 'studio',
            topic: (m['title'] ?? '').toString(),
            scenarios: _scenarios(m),
          ),
      ];

  static List<ConversationScenario> _scenarios(Map<String, dynamic> m) {
    final levels = m['levels'];
    if (levels is! Map) return const <ConversationScenario>[];
    final out = <ConversationScenario>[];
    for (final lv in kStudioLevels) {
      final raw = levels[lv];
      if (raw is! List || raw.isEmpty) continue;
      final a = <ConversationLine>[];
      final b = <ConversationLine>[];
      for (final e in raw) {
        if (e is! Map) continue;
        final t = (e['t'] ?? '').toString();
        if (t.isEmpty) continue;
        (e['w'] == 'B' ? b : a).add(ConversationLine(en: t, level: lv));
      }
      out.add(ConversationScenario(
          scenario: '$lv · ${m['title']}', speakerA: a, speakerB: b));
    }
    return out;
  }

  /// ذخیره؛ نامِ نهاییِ (یکتای) کارتِ موضوع را برمی‌گرداند.
  static Future<String> add(LocalStorage ls, String title,
      Map<String, List<StudioLine>> byLevel, Set<String> takenNames) async {
    final items = _items(ls);
    final taken = <String>{
      ...takenNames,
      for (final m in items) (m['title'] ?? '').toString(),
    };
    final base = title.trim().isEmpty ? 'Lesson' : title.trim();
    var name = base;
    for (var i = 2; taken.contains(name); i++) {
      name = '$base ($i)';
    }
    items.insert(0, {
      'id': 'studio-${DateTime.now().millisecondsSinceEpoch}',
      'title': name,
      'levels': {
        for (final e in byLevel.entries)
          e.key: [
            for (final l in e.value) {'w': l.who, 't': l.text}
          ],
      },
    });
    await ls.writeJson(_key, {'items': items});
    changes.value++;
    return name;
  }

  static Future<void> delete(LocalStorage ls, String id) async {
    final items = _items(ls)..removeWhere((m) => m['id'] == id);
    await ls.writeJson(_key, {'items': items});
    changes.value++;
  }
}
