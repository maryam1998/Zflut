// 📁 مسیر: lib/core/player_sync/card_translation.dart
//
// منبعِ واحدِ «ترجمه‌ی کارت» برای پلیر و نوتیفیکیشن (مخصوصاً پس‌زمینه).
// کارت‌هایی که هنوز روی صفحه ساخته نشده‌اند ترجمه‌شان را گزارش نداده‌اند؛ اینجا دقیقاً
// با همان ترتیبِ SyncTranslationRow پیدا می‌شود تا متنِ خوانده‌شده همان متنِ داخلِ اپ باشد:
// نهایی (قفل‌شده/آماده‌ی اپ/AI) ← متنِ روی صفحه ← ترجمه‌ی فایلِ داده ← کشِ موقت ← AI.

import 'dart:async';

import '../translate/ai_first_translator.dart';
import '../translate/known_translations.dart';
import '../translate/translation_service.dart';

class CardTranslations {
  CardTranslations._();

  /// «زبانِ مبدأ|متن» → ترجمه‌های آماده‌ی همان کارت (ممکن است خالی باشد)
  static final Map<String, Map<String, String>> _cards = {};

  static String _key(String text, String from) => '$from|${text.trim()}';

  /// تب‌ها برای «همه‌ی» آیتم‌های لیست صدا می‌زنند (نه فقط کارت‌های دیده‌شده).
  static void register(String text, String from, Map<String, String> known) {
    if (text.trim().isEmpty) return;
    final ok = <String, String>{};
    known.forEach((lang, t) {
      if (t.trim().isEmpty || !textMatchesScript(t, lang)) return;
      ok[lang] = t.trim();
      KnownTranslations.put(text.trim(), from, lang, t.trim());
    });
    _cards[_key(text, from)] = ok;
  }

  static bool has(String text, String from) =>
      _cards.containsKey(_key(text, from));

  static bool _usable(String src, String t, String from, String to) =>
      t.trim().isNotEmpty &&
      !looksLikelyMistranslated(src, t.trim(), to, sourceLang: from);

  static ({String text, bool isFinal})? _lookup(TranslationService svc,
      String text, String from, String to, String? screen) {
    final src = text.trim();
    final p = AiFirstTranslator.peek(svc, src, from, to, direct: true);
    if (p != null && p.isFinal && _usable(src, p.text, from, to)) return p;
    for (final t in [screen, _cards[_key(src, from)]?[to]]) {
      if (t != null && _usable(src, t, from, to)) {
        return (text: t.trim(), isFinal: false);
      }
    }
    if (p != null && _usable(src, p.text, from, to)) {
      return (text: p.text, isFinal: false);
    }
    return null;
  }

  /// خواندنِ فوری (بدونِ شبکه). null = هنوز هیچ ترجمه‌ای نیست.
  static String? peek(
          TranslationService svc, String text, String from, String to,
          {String? screen}) =>
      _lookup(svc, text, from, to, screen)?.text;

  /// مثلِ کارت: اگر ترجمه نهایی نیست از همان مسیرِ AI کارت گرفته و ذخیره می‌شود،
  /// پس کارت هم بعداً همین متن را نشان می‌دهد.
  static Future<String?> resolve(TranslationService svc, AiSettings ai,
      String text, String from, String to,
      {String? screen}) async {
    final src = text.trim();
    final now = _lookup(svc, src, from, to, screen);
    if (now != null && now.isFinal) return now.text;

    final done = Completer<String?>();
    String? latest;
    final stop = AiFirstTranslator.watch(
      svc: svc,
      ai: ai,
      text: src,
      from: from,
      to: to,
      direct: true,
      section: 'lessons',
      onValue: (t, isFinal) {
        if (!_usable(src, t, from, to)) return;
        latest = t.trim();
        if (isFinal && !done.isCompleted) done.complete(latest);
      },
      onGiveUp: () {
        if (!done.isCompleted) done.complete(null);
      },
    );
    // صفِ خوانش ۵ ثانیه صبر می‌کند؛ کمی زودتر جواب بده
    final fin = await done.future.timeout(
        Duration(milliseconds: now != null ? 2500 : 4000),
        onTimeout: () => null);
    stop(); // فقط شنونده برداشته می‌شود؛ خودِ ترجمه ادامه پیدا می‌کند و کش می‌شود
    return fin ?? now?.text ?? latest;
  }
}
