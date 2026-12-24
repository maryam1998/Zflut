// 📚 قالبِ نمایشِ گرامر در «پیشنهاد برای شما»: جمله ← ترجمه ← پرسش
// یادداشت‌های ساخته‌شده از متن با «## 🧩 …» شروع می‌شوند.

// فاصله و نشانه‌های نامرئیِ جهت (RLM/LRM/BOM…) و # و * پیش از 🧩
final RegExp _leadJunk = RegExp(r'^[\s#*\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]+');
final RegExp _bullet = RegExp(r'^[-*•]\s*([A-Z]{2,3}(?:-[A-Z]{2,4})?)\s*:\s*(.*)$');
final RegExp _labelLine = RegExp(r'^\*\*[^*]+[:：]\*\*\s*(.*)$');
final RegExp _meaningLine = RegExp(r'^\*\*\s*🔹[^*]*\*\*\s*(.*)$');

/// آیا این متن (markdown یا پیش‌نمایش) از قالبِ «🧩 جمله + ترجمه» است؟
bool isGrammarSentenceNote(String s) =>
    s.replaceFirst(_leadJunk, '').startsWith('🧩');

final RegExp _langCode = RegExp(r'(?<![A-Za-z])([A-Z]{2,3}(?:-[A-Z]{2,4})?):\s*');

/// فقط ترجمه‌ی زبانِ مادری از پیش‌نمایش (اگر نبود، خالی).
String grammarPreviewTranslation(String preview, String native) {
  final all = _langCode.allMatches(preview).toList();
  if (all.isEmpty) return '';
  final i = all.indexWhere((m) => m[1] == native.toUpperCase());
  if (i < 0) return '';
  final end = i + 1 < all.length ? all[i + 1].start : preview.length;
  return preview.substring(all[i].end, end).split('💬').first.trim();
}

/// سه بخشِ یادداشت: جمله، ترجمه‌ی زبانِ مادری، و متنِ اضافه (اگر مدیر چیزی افزوده باشد).
({String sentence, String translation, String extra}) grammarNoteParts(
    String markdown, String word, String native) {
  final lines = markdown.replaceFirst(_leadJunk, '').split('\n');
  var sentence = lines.first.replaceFirst('🧩', '').replaceAll('**', '').trim();
  if (sentence.isEmpty) sentence = word.trim();
  var translation = '';
  var meaning = '';
  var sentenceDropped = false;
  final extra = <String>[];
  for (final raw in lines.skip(1)) {
    final l = raw.trim();
    final b = _bullet.firstMatch(l);
    if (b != null) {
      // ترجمه‌ی زبان‌های دیگر نمایش داده نمی‌شود
      if (b[1] == native.toUpperCase()) translation = b[2]!.trim();
      continue;
    }
    final m = _meaningLine.firstMatch(l);
    if (m != null) {
      meaning = m[1]!.trim();
      continue;
    }
    final label = _labelLine.firstMatch(l);
    if (label != null) {
      if (label[1]!.trim().isEmpty) continue; // سرتیترِ «ترجمه:»
      if (!sentenceDropped) {
        sentenceDropped = true; // خطِ تکراریِ «جمله: …»
        continue;
      }
    }
    extra.add(raw);
  }
  return (
    sentence: sentence,
    translation: translation.isNotEmpty ? translation : meaning,
    extra: extra.join('\n').trim(),
  );
}

/// متنِ کادر: فقط جمله ← ترجمه‌ی زبانِ مادری. (پرسش‌ها زیرِ کادر می‌آیند.)
String grammarSentenceBox(String markdown, String word, String native) {
  if (!isGrammarSentenceNote(markdown)) return markdown;
  final p = grammarNoteParts(markdown, word, native);
  return [
    if (p.sentence.isNotEmpty) '**${p.sentence}**',
    if (p.translation.isNotEmpty) p.translation,
    if (p.extra.isNotEmpty) p.extra,
  ].join('\n\n');
}

/// 👑 ویرایشِ مدیر → markdown. مقدارِ null یعنی «دست نزن»؛ ترجمه‌ی زبان‌های دیگر حفظ می‌شود.
String grammarEditedMarkdown(String markdown,
    {String? sentence, String? translation, required String native}) {
  String oneLine(String s) => s.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
  final code = native.toUpperCase();
  var lines = markdown.split('\n');
  if (sentence != null && isGrammarSentenceNote(markdown)) {
    final i = lines.indexWhere((l) => l.contains('🧩'));
    if (i >= 0) lines[i] = '## 🧩 ${oneLine(sentence)}';
  }
  if (translation != null) {
    final t = oneLine(translation);
    final own = lines.indexWhere((l) => _bullet.firstMatch(l.trim())?[1] == code);
    final last = lines.lastIndexWhere((l) => _bullet.hasMatch(l.trim()));
    final out = <String>[];
    for (var i = 0; i < lines.length; i++) {
      if (i == own) {
        if (t.isNotEmpty) out.add('- $code: $t');
      } else if (!_meaningLine.hasMatch(lines[i].trim())) {
        // خطِ «🔹 معنی» جای خود را به ترجمه‌ی کددار می‌دهد
        out.add(lines[i]);
      }
    }
    if (own < 0 && last < 0 && t.isNotEmpty) out.add('\n**ترجمه:**\n- $code: $t');
    lines = out;
    if (own < 0 && last >= 0 && t.isNotEmpty) {
      final at = lines.lastIndexWhere((l) => _bullet.hasMatch(l.trim()));
      lines.insert(at + 1, '- $code: $t');
    }
  }
  return lines.join('\n');
}
