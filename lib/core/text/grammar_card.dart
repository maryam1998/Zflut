// 📚 قالبِ نمایشِ گرامر در «پیشنهاد برای شما»: جمله ← ترجمه ← پرسش
// یادداشت‌های ساخته‌شده از متن با «## 🧩 …» شروع می‌شوند.

/// آیا این متن (markdown یا پیش‌نمایش) از قالبِ «🧩 جمله + ترجمه» است؟
bool isGrammarSentenceNote(String s) =>
    s.trimLeft().replaceFirst(RegExp(r'^#+\s*'), '').startsWith('🧩');

final RegExp _langCode = RegExp(r'(?<![A-Za-z])([A-Z]{2,3}(?:-[A-Z]{2,4})?):\s*');

/// ترجمه‌ی زبانِ مادری از پیش‌نمایش (اگر نبود، اولین ترجمه؛ اگر هیچ، خالی).
String grammarPreviewTranslation(String preview, String native) {
  final all = _langCode.allMatches(preview).toList();
  if (all.isEmpty) return '';
  var i = all.indexWhere((m) => m[1] == native.toUpperCase());
  if (i < 0) i = 0;
  final end = i + 1 < all.length ? all[i + 1].start : preview.length;
  return preview.substring(all[i].end, end).split('💬').first.trim();
}

/// متنِ کادرِ صفحه‌ی باز: سرتیترِ 🧩 و خطِ تکراریِ «جمله:» حذف می‌شود و جمله فقط یک‌بار، بالای ترجمه می‌آید.
String grammarSentenceBox(String markdown, String word) {
  if (!isGrammarSentenceNote(markdown) || word.trim().isEmpty) return markdown;
  final lines = markdown.trim().split('\n').skip(1).toList();
  while (lines.isNotEmpty && lines.first.trim().isEmpty) {
    lines.removeAt(0);
  }
  if (lines.isNotEmpty && RegExp(r'^\*\*[^*]+:\*\*').hasMatch(lines.first.trim())) {
    lines.removeAt(0);
  }
  final rest = lines.join('\n').trim();
  return rest.isEmpty ? '**${word.trim()}**' : '**${word.trim()}**\n\n$rest';
}
