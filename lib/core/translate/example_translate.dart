// 📁 مسیر: lib/core/translate/example_translate.dart
//
// ترجمه‌ی مثال‌ها (مثال‌ساز / مثال‌های ذخیره‌شده) — «AI مستقیم»:
//   ۱. کش (پین‌شده / کشِ گوشی)                         → فوری، بدونِ شبکه و AI
//   ۲. 🎯 AI (DeepSeek) از مسیرِ دسته‌ای (/api/translate-batch؛ Worker کشِ مشترکِ D1 را همان‌جا جواب می‌دهد)
//   ۳. فقط اگر AI جواب نداد (سهمیه/خطا/مکث) → بی‌صدا ترجمه‌ی رایگان (ML Kit/آنلاین)

import '../analytics/ai_section.dart';
import 'ai_first_translator.dart';
import 'translation_service.dart';

/// هیچ‌وقت exception نمی‌دهد؛ اگر چیزی پیدا نشد '' برمی‌گرداند.
/// [onDraft]: وقتی ترجمه‌ی رایگان آماده شد ولی مشکوک است و AI در راه است، برای نمایشِ فوری صدا زده می‌شود.
Future<String> translateExample({
  required TranslationService svc,
  required AiSettings? ai,
  required String text,
  required String from,
  required String to,
  void Function(String draft)? onDraft,
}) =>
    // 🗂️ کارتِ جدا در پنل: «ترجمه‌ی مثال‌ها»
    withAiSection(
        'example_tr',
        () => _translateExampleTagged(
            svc: svc, ai: ai, text: text, from: from, to: to, onDraft: onDraft));

Future<String> _translateExampleTagged({
  required TranslationService svc,
  required AiSettings? ai,
  required String text,
  required String from,
  required String to,
  void Function(String draft)? onDraft,
}) async {
  final src = text.trim();
  if (src.isEmpty || to.isEmpty) return '';
  if (from.isNotEmpty && from != 'auto' && from == to) return src;

  // ۱. کش — مقدارِ کش‌شده معتبر حساب می‌شود (دوباره مشکوک‌یابی نمی‌شود تا AI تکرار نشود)
  try {
    final hit = svc.peekCached(src, from, to)?.trim() ?? '';
    if (hit.isNotEmpty && hit != src) return hit;
  } catch (_) {}

  // ۲. 🎯 AI مستقیم (دسته‌ای؛ کش‌گذاری با خودِ ما)
  if (ai != null) {
    String? r;
    try {
      r = await AiFirstTranslator.askAiBatched(
          svc: svc, base: ai.baseUrl, text: src, from: from, to: to);
    } catch (_) {}
    final v = r?.trim() ?? '';
    if (v.isNotEmpty && v != src) {
      try {
        await svc.cachePut(src, from, to, v);
      } catch (_) {}
      return v;
    }
  }

  // ۳. AI جواب نداد → ترجمه‌ی رایگان به‌عنوان جایگزینِ بی‌صدا
  var draft = '';
  try {
    draft = (await svc.translate(text: src, targetLang: to, sourceLang: from))
        .trim();
  } catch (_) {}
  return (draft.isNotEmpty && draft != src) ? draft : '';
}
