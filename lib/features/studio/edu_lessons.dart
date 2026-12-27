// 📁 مسیر: lib/features/studio/edu_lessons.dart
//
// 🏫 درس‌هایی که مدیر از «Content-to-Conversation» در Education stage منتشر کرده است.
// هر درس آخرِ کارتِ موضوعیِ خودش اضافه می‌شود و برای استفاده‌ی آفلاین روی گوشی می‌ماند.

import 'package:flutter/foundation.dart';

import '../../core/community/community_api.dart';
import '../../core/models/conversation.dart';
import '../../core/storage/local_storage.dart';
import '../../core/usage/pro_status.dart';

class EduLesson {
  final String id, topicId, title, context;
  final bool free;

  /// نسخه‌ی کامل و نسخه‌ی قفل (بدونِ متن)؛ یک‌بار ساخته می‌شوند تا کارت‌ها ثابت بمانند.
  final ConversationScenario open, locked;
  EduLesson._(this.id, this.topicId, this.title, this.context, this.free, this.open, this.locked);

  factory EduLesson.fromJson(Map<String, dynamic> m) {
    final topicId = (m['topic'] ?? '').toString();
    final title = (m['title'] ?? '').toString();
    final context = (m['context'] ?? '').toString();
    // سطحِ جمله‌ها = مقطعِ همان کارت (p-a2-… → A2)
    final level = RegExp(r'^p-([a-c][12])-').firstMatch(topicId)?.group(1)?.toUpperCase() ?? 'A1';
    final a = <ConversationLine>[];
    final b = <ConversationLine>[];
    final raw = m['lines'];
    if (raw is List) {
      for (final e in raw) {
        if (e is! Map) continue;
        (e['w'] == 'B' ? b : a)
            .add(ConversationLine(en: (e['t'] ?? '').toString(), level: level));
      }
    }
    ConversationScenario make(List<ConversationLine> x, List<ConversationLine> y) =>
        ConversationScenario(
            scenario: title,
            context: context.isEmpty ? null : context,
            speakerA: x,
            speakerB: y);
    return EduLesson._((m['id'] ?? '').toString(), topicId, title, context,
        m['free'] == true, make(a, b), make(const [], const []));
  }

  int get lines => open.speakerA.length + open.speakerB.length;
}

class EduLessons {
  EduLessons._();

  static const String _key = 'zflut-edu-lessons-v1';
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static List<EduLesson> _all = const [];
  static int _fetchedAt = 0;

  static List<EduLesson> _parse(Object? raw) => [
        if (raw is List)
          for (final e in raw)
            if (e is Map) EduLesson.fromJson(Map<String, dynamic>.from(e)),
      ];

  static void load(LocalStorage ls) {
    if (_all.isEmpty) _all = _parse(ls.readJson(_key)['items']);
  }

  /// [ifStale]: فقط اگر بیش از ۵ دقیقه از آخرین دریافت گذشته باشد.
  static Future<void> refresh(LocalStorage ls, {bool ifStale = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (ifStale && now - _fetchedAt < 300000) return;
    try {
      final r = await CommunityApi.eduLessons();
      final raw = r.ok ? r.data!['lessons'] : null;
      if (raw is! List) return; // آفلاین/خطا → همان نسخه‌ی ذخیره‌شده
      _fetchedAt = now;
      await ls.writeJson(_key, {'items': raw});
      _all = _parse(raw);
      changes.value++;
    } catch (_) {}
  }

  static EduLesson? byId(String id) {
    for (final l in _all) {
      if (l.id == id) return l;
    }
    return null;
  }

  static Iterable<EduLesson> _of(String topicId) => _all.where((l) => l.topicId == topicId);

  static bool hasFree(String topicId) => _of(topicId).any((l) => l.free);
  static int count(String topicId) => _of(topicId).length;
  static int lineCount(String topicId) => _of(topicId).fold(0, (n, l) => n + l.lines);
  static int freeLineCount(String topicId) =>
      _of(topicId).where((l) => l.free).fold(0, (n, l) => n + l.lines);

  /// موضوع + درس‌های منتشرشده در آخرِ آن.
  static ConversationTopic merge(ConversationTopic t) {
    if (t.kind == 'studio' || count(t.id) == 0) return t;
    return ConversationTopic(
      id: t.id,
      kind: t.kind,
      topic: t.topic,
      scenarios: [
        ...t.scenarios,
        for (final l in _of(t.id)) l.free || ProStatus.isPro ? l.open : l.locked,
      ],
    );
  }
}
