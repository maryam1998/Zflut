// 📚 قالبِ نمایشِ گرامر در «پیشنهاد برای شما»: جمله ← ترجمه ← پرسش
// یادداشت‌های ساخته‌شده از متن با «## 🧩 …» شروع می‌شوند.

/// آیا این متن (markdown یا پیش‌نمایش) از قالبِ «🧩 جمله + ترجمه» است؟
bool isGrammarSentenceNote(String s) =>
    s.trimLeft().replaceFirst(RegExp(r'^#+\s*'), '').startsWith('🧩');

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

/// متنِ کادرِ صفحه‌ی باز: سرتیترِ 🧩 و خطِ تکراریِ «جمله:» حذف می‌شود و جمله فقط یک‌بار، بالای ترجمه می‌آید.
String grammarSentenceBox(String markdown, String word, String native) {
  if (!isGrammarSentenceNote(markdown) || word.trim().isEmpty) return markdown;
  final lines = markdown.trim().split('\n').skip(1).toList();
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  if (lines.isNotEmpty && RegExp(r'^\*\*[^*]+:\*\*').hasMatch(lines.first.trim())) {
    lines.removeAt(0);
  }
  // فقط ترجمه‌ی زبانِ مادری می‌ماند
  final bullet = RegExp(r'^-\s*([A-Z]{2,3}(?:-[A-Z]{2,4})?):');
  lines.removeWhere((l) {
    final m = bullet.firstMatch(l.trim());
    return m != null && m[1] != native.toUpperCase();
  });
  // اگر ترجمه‌ای نماند، سرتیترِ «ترجمه:» هم حذف می‌شود
  if (!lines.any((l) => bullet.hasMatch(l.trim()))) {
    lines.removeWhere((l) => RegExp(r'^\*\*[^*]+:\*\*$').hasMatch(l.trim()));
  }
  final rest = lines.join('\n').trim();
  return rest.isEmpty ? '**${word.trim()}**' : '**${word.trim()}**\n\n$rest';
}
