// 🔁 ارسالِ خودکارِ ویرایش‌های مدیر: وقتی داستان/متن/گرامرِ «منتشرشده» در کتابخانه‌ی خودش تغییر کند،
// همان موردِ روی سرور بی‌صدا به‌روز می‌شود (بدونِ انتشارِ دوباره). سطح، دسته، مخاطب و نمایش حفظ می‌شوند.
// تغییرِ ارسال‌نشده (مثلاً آفلاین) روی گوشی می‌ماند و بعداً فرستاده می‌شود.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/grammar_note.dart';
import '../topic_art/story_cover.dart' show storyArtKey;
import '../topic_art/topic_art.dart' show TopicArtStore;
import 'community_api.dart';
import 'grammar_locks.dart';

class AdminSync {
  AdminSync._();

  static const String _kPubKey = 'zflut-community-pub-v1'; // همان کلیدِ CommunityShare
  static const String _kQueueKey = 'zflut-community-sync-v1'; // {clientId: {title?, body}}

  static Timer? _timer;
  static bool _running = false;
  static Future<void> _writes = Future<void>.value();

  static void storyEdited({
    required String id,
    required String oldTitle,
    required String oldText,
    required String title,
    required String text,
  }) {
    final newTitle = title != oldTitle && title.trim().isNotEmpty ? title : null;
    final body = <String, dynamic>{if (text != oldText && text.trim().isNotEmpty) 'text': text};
    if (newTitle == null && body.isEmpty) return;
    _enqueue('story:$id', newTitle, body);
    _enqueue('text:$id', newTitle, body);
  }

  static void grammarEdited(GrammarNote old, GrammarNote n) {
    if (identical(old, n)) return;
    // ویرایشگر برای یادداشتِ بی‌عنوان، لغت/جمله را پیشنهاد می‌دهد؛ آن «تغییرِ عنوان» نیست
    final t = n.title.trim();
    final newTitle =
        t.isNotEmpty && t != old.title.trim() && t != old.word.trim() && t != old.sentence.trim() ? t : null;
    String thread(GrammarNote x) => jsonEncode([for (final e in x.thread) e.toJson()]);
    final body = <String, dynamic>{
      if (n.markdown != old.markdown) 'markdown': n.markdown,
      if (n.word != old.word) 'word': n.word,
      if (n.sentence != old.sentence) 'sentence': n.sentence,
      if (thread(n) != thread(old)) 'thread': [for (final e in n.thread) e.toJson()],
    };
    if (newTitle == null && body.isEmpty) return;
    _enqueue('grammar:${n.id}', newTitle, body);

    // پرسش‌وپاسخ‌هایی که تکی منتشر شده‌اند هم به‌روز می‌شوند (فقط اگر چیزی عوض شده)
    final noteChanged = body.keys.any((k) => k != 'thread');
    final oldAnswers = {for (final e in old.thread) e.question: e.answer};
    for (final e in n.thread) {
      if (!noteChanged && oldAnswers[e.question] == e.answer) continue;
      _enqueue(GrammarLocks.id('grammar:${n.id}', e.question), null, {...body, 'thread': [e.toJson()]});
    }
  }

  /// هنگامِ بازشدنِ برنامه: اگر تغییرِ ارسال‌نشده‌ای مانده، فرستاده شود.
  static Future<void> resume() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (_read(p, _kQueueKey).isNotEmpty) _schedule(const Duration(seconds: 5));
    } catch (_) {}
  }

  static Map<String, dynamic> _read(SharedPreferences p, String key) {
    try {
      final raw = p.getString(key);
      if (raw == null || raw.isEmpty) return {};
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static void _enqueue(String clientId, String? title, Map<String, dynamic> body) {
    _writes = _writes.then((_) async {
      try {
        final p = await SharedPreferences.getInstance();
        if (!_read(p, _kPubKey).containsKey(clientId)) return; // منتشر نشده
        final q = _read(p, _kQueueKey);
        final prev = q[clientId] is Map ? Map<String, dynamic>.from(q[clientId] as Map) : <String, dynamic>{};
        q[clientId] = {
          if (title != null || prev['title'] != null) 'title': title ?? prev['title'],
          'body': {if (prev['body'] is Map) ...Map<String, dynamic>.from(prev['body'] as Map), ...body},
        };
        await p.setString(_kQueueKey, jsonEncode(q));
        _schedule(const Duration(seconds: 2)); // چند ویرایشِ پشتِ‌سرهم = یک ارسال
      } catch (e) {
        debugPrint('AdminSync: $e');
      }
    });
  }

  static void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, () => unawaited(_flush()));
  }

  static Future<void> _flush() async {
    if (_running) return _schedule(const Duration(seconds: 3));
    _running = true;
    var retry = false;
    try {
      final p = await SharedPreferences.getInstance();
      for (final clientId in _read(p, _kQueueKey).keys.toList()) {
        final entry = _read(p, _kQueueKey)[clientId];
        if (entry is! Map) continue;
        final sent = jsonEncode(entry);
        final pub = _read(p, _kPubKey)[clientId];
        final serverId = pub is Map ? (pub['id'] ?? '').toString() : '';
        var done = serverId.isEmpty;
        if (!done) {
          final cur = await CommunityApi.item(serverId, requireServer: true);
          if (!cur.ok) {
            done = cur.error == 'not_found';
          } else if (cur.data!.card.mine) {
            final card = cur.data!.card;
            final title = (entry['title'] ?? card.title).toString();
            final body = <String, dynamic>{
              ...cur.data!.body,
              ...Map<String, dynamic>.from(entry['body'] as Map? ?? {}),
            };
            // ✏️ پرسش‌وپاسخِ تکی: عنوانِ پرسشی که مدیر ویرایش کرده حفظ شود
            final oldT = cur.data!.body['thread'];
            final newT = body['thread'];
            if (clientId.contains(':q') &&
                oldT is List && oldT.isNotEmpty && oldT.first is Map &&
                newT is List && newT.isNotEmpty && newT.first is Map) {
              body['thread'] = [
                {...Map<String, dynamic>.from(newT.first as Map), 'question': (oldT.first as Map)['question']}
              ];
            }
            final r = await CommunityApi.publish(
              clientId: clientId,
              kind: card.kind,
              title: title,
              body: body,
              lang: card.lang,
              level: card.level,
              category: card.category,
              public: card.isPublic,
              author: card.author,
            );
            // خطای موقت → بعداً؛ ردِ قطعیِ سرور (کوتاه/نامناسب/…) → کنار گذاشته می‌شود
            final e = r.error ?? '';
            done = r.ok || !(e == 'network' || e == 'rate_limited' || e == 'not_ready' || e.startsWith('http_5'));
            if (!r.ok) debugPrint('AdminSync $clientId: $e');
            if (r.ok && entry['title'] != null && card.kind != 'grammar') {
              final art = storyArtKey(title);
              if (art != null) TopicArtStore.instance.request(art);
            }
          }
          // موردِ حسابِ دیگر: دست نمی‌خورد تا صاحبش دوباره وارد شود
        }
        if (done) {
          final q = _read(p, _kQueueKey);
          if (jsonEncode(q[clientId]) == sent) {
            q.remove(clientId);
            await p.setString(_kQueueKey, jsonEncode(q));
          } else {
            retry = true; // وسطِ ارسال دوباره ویرایش شد
          }
        } else {
          retry = true;
        }
      }
    } catch (e) {
      debugPrint('AdminSync: $e');
      retry = true;
    }
    _running = false;
    if (retry) _schedule(const Duration(seconds: 30));
  }
}
