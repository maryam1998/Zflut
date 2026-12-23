// 📁 مسیر: lib/core/translate/story_ai_first.dart
//
// ترجمه‌ی «اولِ AI» برای داستان‌ساز (داستانِ ساخته‌شده با AI + متنِ کپی‌پیست + لینک) — با کمترین هزینه.
// ترتیب:
//   ۱. پاراگراف‌های بی‌حرف (فقط عدد/علامت) اصلاً فرستاده نمی‌شوند.
//   ۲. متن‌های تکراریِ همین فراخوانی (بعد از یکسان‌سازیِ فاصله/حروف) فقط «یک بار» ترجمه و برای همه‌ی جاها کپی می‌شوند.
//   ۳. هر چیزی که قبلاً روی گوشی کش شده (یا قفل/آماده‌ی داخلِ اپ است) → رایگان، بدونِ هیچ درخواستی.
//   ۴. باقی‌مانده با «حداقل تعدادِ درخواست» (گروه‌های تا ۲۰ تایی / ۳۰۰۰ کاراکتر) به Worker → DeepSeek می‌رود
//      (Worker خودش کشِ مشترکِ D1 را اول نگاه می‌کند). گروهِ اول کوچک‌تر است تا اولین نتیجه زود برسد.
//   ۵. هر نتیجه‌ی سالم روی گوشی کش می‌شود تا دفعه‌ی بعد (حتی در داستانِ دیگر) دوباره هزینه نشود.
//   ۶. اگر AI در دسترس نبود (مکث/سهمیه/زبانِ پشتیبانی‌نشده/خطا) هیچ چیز خراب نمی‌شود؛ موردهای حل‌نشده به
//      مسیرِ قبلیِ رایگان (کش ← ML Kit ← مترجمِ آنلاین) می‌روند — این را صدازننده انجام می‌دهد.
//
// این فایل فقط از API عمومیِ TranslationService و AiFirstTranslator استفاده می‌کند.
// به PDF / عکس / SRT / مکالمه / لغات دست نمی‌زند.

import 'dart:async';

import 'ai_first_translator.dart' show AiFirstTranslator;
import 'translation_service.dart' show TranslationService;

/// خروجیِ [StoryAiFirst.run].
class StoryAiFirstResult {
  StoryAiFirstResult(this.resolved, this.aiAnswered);

  /// اندیس‌هایی که ترجمه‌شان از کش یا AI رسیده و از طریقِ onResult داده شده.
  final Set<int> resolved;

  /// اندیس‌هایی که AI برایشان «جواب داد» ولی جواب رد شد (نباید دوباره سراغِ AI رفت).
  final Set<int> aiAnswered;
}

class StoryAiFirst {
  StoryAiFirst._();

  static const int _firstGroupChars = 1500; // گروهِ اول کوچک‌تر → نتیجه‌ی اول زودتر
  static const int _groupChars = 3000;
  static const int _groupItems = 20;
  static const int _maxFailedGroups = 2; // دو گروهِ پشت‌سرهم کاملاً شکست = AI در دسترس نیست

  static final RegExp _ws = RegExp(r'\s+');
  static final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);

  static String _norm(String s) => s.trim().replaceAll(_ws, ' ').toLowerCase();

  /// ترجمه‌ی [paras] از [from] به [to].
  /// [accept] خروجی را می‌سنجد و رشته‌ی خالی = رد. [onResult] هر ترجمه‌ی پذیرفته‌شده را همان لحظه می‌دهد.
  static Future<StoryAiFirstResult> run({
    required TranslationService svc,
    required String base,
    required String from,
    required String to,
    required List<String> paras,
    required String Function(String src, String out) accept,
    required void Function(int index, String text) onResult,
    bool Function()? cancelled,
    bool freeOnly = false,
  }) async {
    final resolved = <int>{};
    final answered = <int>{};
    final result = StoryAiFirstResult(resolved, answered);
    if (base.isEmpty || paras.isEmpty || to.isEmpty || from == to) return result;

    // ۱+۲) یکسان‌سازیِ تکراری‌ها: کلید → اندیس‌ها
    final order = <String>[]; // ترتیبِ اولین دیده‌شدن
    final text = <String, String>{}; // کلید → متنِ اصلی (اولین نمونه)
    final idxs = <String, List<int>>{};
    for (var i = 0; i < paras.length; i++) {
      final p = paras[i].trim();
      if (p.isEmpty || !_hasLetter.hasMatch(p)) continue;
      final k = _norm(p);
      if (!idxs.containsKey(k)) {
        order.add(k);
        text[k] = p;
        idxs[k] = <int>[];
      }
      idxs[k]!.add(i);
    }

    void give(String k, String out) {
      for (final i in idxs[k]!) {
        resolved.add(i);
        onResult(i, out);
      }
    }

    // ۳) کش/قفل/آماده‌ی داخلِ اپ → رایگان
    final pending = <String>[];
    for (final k in order) {
      final src = text[k]!;
      String? hit;
      try {
        // کشِ رایگانِ قدیمی (ML Kit) جلوی AI را نمی‌گیرد
        if (AiFirstTranslator.isAiFinal(svc, src, from, to)) {
          hit = svc.peekCached(src, from, to);
        }
      } catch (_) {
        hit = null;
      }
      if (hit != null && hit.trim().isNotEmpty) {
        final good = accept(src, hit);
        if (good.isNotEmpty) {
          give(k, good);
          continue;
        }
      }
      pending.add(k);
    }
    if (pending.isEmpty) return result;

    // ۴) گروه‌بندیِ باقی‌مانده
    final groups = <List<String>>[];
    var cur = <String>[];
    var acc = 0;
    var limit = _firstGroupChars;
    for (final k in pending) {
      final len = text[k]!.length;
      if (cur.isNotEmpty && (cur.length >= _groupItems || acc + len > limit)) {
        groups.add(cur);
        cur = <String>[];
        acc = 0;
        limit = _groupChars;
      }
      cur.add(k);
      acc += len;
    }
    if (cur.isNotEmpty) groups.add(cur);

    var failedGroups = 0;
    for (final grp in groups) {
      if (cancelled != null && cancelled()) break;
      List<String?> outs;
      try {
        outs = await AiFirstTranslator.translateStoryBatch(
          base: base,
          from: from,
          to: to,
          texts: [for (final k in grp) text[k]!],
          freeOnly: freeOnly,
        );
      } catch (_) {
        outs = const <String?>[];
      }
      var any = false;
      for (var j = 0; j < grp.length; j++) {
        final k = grp[j];
        final src = text[k]!;
        final o = (j < outs.length ? outs[j] : null)?.trim() ?? '';
        if (o.isEmpty) continue;
        any = true;
        answered.addAll(idxs[k]!);
        var good = accept(src, o);
        // فیلترِ سخت‌گیر رد کرد ولی خروجیِ AI غیرخالی و هم‌اندازه‌ی منطقی است → خالی نگذار
        if (good.isEmpty &&
            o.toLowerCase() != src.toLowerCase() &&
            o.length >= src.length * 0.3 &&
            o.length <= src.length * 3.5) {
          good = o;
        }
        if (good.isEmpty) continue;
        // ۵) کش‌گذاری (یک بار برای هر متنِ یکتا)
        unawaited(AiFirstTranslator.putAiFinal(svc, src, from, to, good));
        give(k, good);
      }
      if (any) {
        failedGroups = 0;
      } else if (++failedGroups >= _maxFailedGroups) {
        break; // AI در دسترس نیست؛ بقیه می‌رود سراغِ مسیرِ رایگان
      }
    }
    return result;
  }
}
