// 📁 مسیر: lib/core/widgets/roman_line.dart
//
// 🔤 خطِ رومی‌سازی: زیرِ متنِ ترجمه، با فونتِ کوچک‌تر و رنگِ ملایم.
// اگر رومی‌سازی‌ای برای این متن نباشد (یا زبانِ مقصد همان زبانِ مادریِ کاربر باشد) هیچ‌چیز نمی‌کشد.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/language_selection_provider.dart';
import '../providers/speech_provider.dart';
import '../providers/text_prefs_provider.dart';
import '../theme/app_theme_colors.dart';
import '../translate/local_romanizer.dart';
import '../translate/romanization.dart';

class RomanLine extends ConsumerStatefulWidget {
  final String langCode;
  final String text;
  final bool compact;

  /// فاصله از چپ تا هم‌ترازیِ متنِ ترجمه (زیرِ نشانِ زبان)
  final double leftInset;

  /// رنگِ دلخواه (مثلاً روی کادرِ تیره)؛ null = رنگِ ملایمِ تم
  final Color? color;

  const RomanLine({
    super.key,
    required this.langCode,
    required this.text,
    this.compact = false,
    this.leftInset = 36,
    this.color,
  });

  @override
  ConsumerState<RomanLine> createState() => _RomanLineState();
}

class _RomanLineState extends ConsumerState<RomanLine> {
  @override
  void initState() {
    super.initState();
    // ژاپنی: رومی‌سازیِ محلی غیرهمگام است؛ وقتی آماده شد دوباره بساز
    if (widget.langCode == 'ja') LocalRomanizer.updates.addListener(_onLocalUpdate);
    if (!Romanization.isLoaded && Romanization.langs.contains(widget.langCode)) {
      Romanization.ensureLoaded().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _onLocalUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LocalRomanizer.updates.removeListener(_onLocalUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Romanization.langs.contains(widget.langCode)) {
      return const SizedBox.shrink();
    }
    final native = ref.watch(languageSelectionProvider.select((s) => s.native));
    final roman =
        Romanization.lookup(widget.langCode, widget.text, native: native);
    if (roman == null) return const SizedBox.shrink();

    final c = context.appColors;
    final tp = ref.watch(textPrefsProvider);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(left: widget.leftInset, top: 1, bottom: 2),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            roman,
            textAlign: TextAlign.left,
            style: TextStyle(
              color: widget.color ?? c.inkSoft,
              fontSize: (widget.compact ? 10.5 : 11.5) * tp.scaleFactor,
              fontStyle: FontStyle.italic,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════════════
// 🔤 کمک‌های مشترک: تشخیصِ زبانِ رومی‌سازی از روی خط، جداکردنِ جمله‌ها،
// و ردیفِ «🔊 + رومی» برای گرامرِ AI، ترجمه‌ی AI و زیرنویسِ تماس.
// ═══════════════════════════════════════════════════════════════════

final RegExp _reHangul = RegExp(r'[\uAC00-\uD7A3\u1100-\u11FF\u3130-\u318F]');
final RegExp _reKana = RegExp(r'[\u3040-\u30FF]');
final RegExp _reHan = RegExp(r'[\u3400-\u9FFF]');
final RegExp _reDeva = RegExp(r'[\u0900-\u097F]');
final RegExp _reCyr = RegExp(r'[\u0400-\u04FF]');

bool _scriptFits(String lang, String text) {
  switch (lang) {
    case 'zh':
      return _reHan.hasMatch(text);
    case 'ja':
      return _reKana.hasMatch(text) || _reHan.hasMatch(text);
    case 'ko':
      return _reHangul.hasMatch(text);
    case 'hi':
      return _reDeva.hasMatch(text);
    case 'ru':
      return _reCyr.hasMatch(text);
  }
  return false;
}

/// زبانِ رومی‌سازیِ [text]: اول [preferred] (اگر خطِ متن با آن بخواند)،
/// وگرنه از روی خطِ متن تشخیص می‌دهد (برای تمرینِ چندزبانه). null = رومی‌سازی ندارد.
String? romanLangFor(String preferred, String text) {
  if (Romanization.langs.contains(preferred) && _scriptFits(preferred, text)) {
    return preferred;
  }
  if (_reHangul.hasMatch(text)) return 'ko';
  if (_reDeva.hasMatch(text)) return 'hi';
  if (_reCyr.hasMatch(text)) return 'ru';
  if (_reKana.hasMatch(text)) return 'ja';
  if (_reHan.hasMatch(text)) return 'zh';
  return null;
}

final RegExp _toneMarks =
    RegExp('[\u00AF\u00B4\u02C7\u02C9\u02CA\u02CB\u02D9\u02DC`]');

/// نشانه‌های تُنِ پراکنده (¯ ´ ˇ `) و فاصله‌ی اضافه را برمی‌دارد (برای رومی‌سازی و پخش).
String cleanForRoman(String s) =>
    s.replaceAll(_toneMarks, '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// جمله‌ها: بعد از 。！？!?｡। و «.» (فقط اگر بعدش فاصله/پایان باشد و شماره‌ی لیست نباشد).
List<String> splitRomanSentences(String text) {
  const strong = '。！？!?｡।॥';
  const closers = '”’"\')）」』';
  final out = <String>[];
  final b = StringBuffer();
  final t = text.trim();
  for (var i = 0; i < t.length; i++) {
    final ch = t[i];
    b.write(ch);
    var cut = strong.contains(ch);
    if (!cut && ch == '.') {
      final atEnd = i + 1 >= t.length || t[i + 1] == ' ';
      final isNumbering = RegExp(r'^\d+\.$').hasMatch(b.toString().trim());
      cut = atEnd && !isNumbering;
    }
    if (cut) {
      while (i + 1 < t.length && closers.contains(t[i + 1])) {
        b.write(t[++i]);
      }
      final s = b.toString().trim();
      if (s.isNotEmpty) out.add(s);
      b.clear();
    }
  }
  final tail = b.toString().trim();
  if (tail.isNotEmpty) out.add(tail);
  return out;
}

final RegExp _scriptRun = RegExp(
  '[\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7A3\u1100-\u11FF\u3130-\u318F\u0900-\u097F\u0400-\u04FF]'
  '[\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7A3\u1100-\u11FF\u3130-\u318F\u0900-\u097F\u0400-\u04FF'
  '\u00AF\u00B4\u02C7\u02C9\u02CA\u02CB\u02D9\u02DC`\u3000-\u303F\uFF00-\uFFEF'
  '\\s.,!?;:\u2026\u0964\u0965\'"()\\[\\]-]*',
);

final RegExp _trimEnds =
    RegExp('^[\\s\\-.,;:\'"()\\[\\]]+|[\\s\\-,;:\'"()\\[\\]]+\$');

/// تکه‌های «به خطِ زبانِ مقصد» داخلِ یک خطِ مخلوط (مثلاً «它 是 什么 ؟ – این چیست؟» → «它 是 什么 ؟»).
/// برای جمله‌ی مثال در جوابِ گرامرِ AI. حداکثر ۳ تکه؛ تکه‌ی تک‌حرفی نادیده گرفته می‌شود.
List<String> romanSegments(String line) {
  final out = <String>[];
  for (final m in _scriptRun.allMatches(line)) {
    var seg = (m.group(0) ?? '').replaceAll(_trimEnds, '');
    seg = cleanForRoman(seg);
    final letters = seg.runes
        .where((r) =>
            (r >= 0x3040 && r <= 0x9FFF) ||
            (r >= 0xAC00 && r <= 0xD7A3) ||
            (r >= 0x0900 && r <= 0x097F) ||
            (r >= 0x0400 && r <= 0x04FF))
        .length;
    if (letters < 2) continue;
    out.add(seg);
    if (out.length >= 3) break;
  }
  return out;
}

/// «🔊 + خوانشِ لاتین» برای یک جمله. اگر رومی‌سازی‌ای نباشد فقط 🔊 دیده می‌شود.
class RomanSpeakRow extends ConsumerStatefulWidget {
  final String langCode;
  final String text;

  const RomanSpeakRow({super.key, required this.langCode, required this.text});

  @override
  ConsumerState<RomanSpeakRow> createState() => _RomanSpeakRowState();
}

class _RomanSpeakRowState extends ConsumerState<RomanSpeakRow> {
  @override
  void initState() {
    super.initState();
    LocalRomanizer.updates.addListener(_onLocalUpdate);
    if (!Romanization.isLoaded) {
      Romanization.ensureLoaded().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _onLocalUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LocalRomanizer.updates.removeListener(_onLocalUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final tp = ref.watch(textPrefsProvider);
    final native = ref.watch(languageSelectionProvider.select((s) => s.native));
    final spoken = cleanForRoman(widget.text);
    if (spoken.isEmpty) return const SizedBox.shrink();
    final roman = Romanization.lookup(widget.langCode, spoken, native: native);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.only(top: 1, bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkResponse(
              onTap: () => ref
                  .read(speechControllerProvider.notifier)
                  .toggle(spoken, widget.langCode),
              radius: 16,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 3, 6, 3),
                child: Icon(Icons.volume_up_outlined, size: 18, color: c.gold),
              ),
            ),
            if (roman != null && roman.trim().isNotEmpty)
              Expanded(
                child: Text(
                  roman,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    color: c.inkSoft,
                    fontSize: 11.5 * tp.scaleFactor,
                    fontStyle: FontStyle.italic,
                    height: 1.25,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
