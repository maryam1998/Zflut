// 📁 مسیر: lib/core/translate/direct_ai_translate.dart
//
// 🎯 ترجمه‌ی «AI مستقیم» برای زیرنویسِ تماسِ زنده با AI.
// دقیقاً همان مسیرِ تب مکالمه (AiFirstTranslator با direct: true):
//   قفل‌شده/آماده‌ی اپ/نهایی‌شده در کش ← کشِ مشترکِ سرور ← یک‌راست AI (Worker/DeepSeek).
// جوابِ AI با نشانه‌ی «نهایی» در کشِ گوشی ذخیره می‌شود؛ بنابراین کارتِ تاریخچه
// (SyncItemCard با aiFirst: true) همان ترجمه را از کش می‌خواند و دوباره هزینه‌ی AI نمی‌شود.

import 'dart:async';

import '../utils/html_entities.dart';
import 'ai_first_translator.dart';
import 'translation_service.dart';

/// ترجمه‌ی [text] از [from] به [to]. اگر ترجمه‌ای به دست نیامد رشته‌ی خالی برمی‌گرداند.
Future<String> directAiTranslate({
  required TranslationService svc,
  required AiSettings ai,
  required String text,
  required String from,
  required String to,
  Duration wait = const Duration(seconds: 25),
}) async {
  final src = text.trim();
  if (src.isEmpty || to.isEmpty) return '';
  if (from.isNotEmpty && from != 'auto' && from == to) return '';

  final done = Completer<String>();
  var latest = '';

  final stop = AiFirstTranslator.watch(
    svc: svc,
    ai: ai,
    text: src,
    from: from,
    to: to,
    direct: true,
    onValue: (t, isFinal) {
      final s = decodeHtmlEntities(t).trim();
      if (s.isEmpty ||
          looksLikelyMistranslated(src, s, to, sourceLang: from)) {
        return;
      }
      latest = s;
      if (isFinal && !done.isCompleted) done.complete(s);
    },
    onGiveUp: () {
      if (!done.isCompleted) done.complete(latest);
    },
  );
  try {
    return await done.future.timeout(wait, onTimeout: () => latest);
  } finally {
    // فقط شنونده برداشته می‌شود؛ خودِ ترجمه ادامه پیدا می‌کند و در کش می‌نشیند
    stop();
  }
}
