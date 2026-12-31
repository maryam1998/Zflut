// 👑 متنِ ویدیوی ذخیره‌شده. قالبِ متن: «لینک/کانال» + خطِ خالی + پاراگراف‌های زیرنویس.

/// (سرصفحه‌ی لینک، متنِ زیرنویس)
(String, String) splitVideoText(String text) {
  final m = RegExp(r'\n\s*\n').firstMatch(text);
  if (m == null) return (text.trim(), '');
  return (text.substring(0, m.start).trim(), text.substring(m.end).trim());
}

/// تکه‌های زیرنویس → جمله؛ هر ۳ جمله یک پاراگراف (مثلِ ذخیره از حباب).
String transcriptFromCues(Object? raw) {
  if (raw is! List) return '';
  const maxChars = 220; // زیرنویسِ خودکار نقطه ندارد
  const gapMs = 1500;
  final end = RegExp(r'''[.!?…。！？؟۔।]["'”’»)\]]*$''');
  final sentences = <String>[];
  final buf = StringBuffer();
  var lastEnd = 0;
  void flush() {
    final s = buf.toString().trim();
    if (s.isNotEmpty) sentences.add(s);
    buf.clear();
  }

  for (final q in raw) {
    if (q is! Map) continue;
    final t = (q['t'] ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty || RegExp(r'^\[[^\]]*\]$').hasMatch(t)) continue; // [Music]
    final start = (q['s'] as num?)?.toInt() ?? 0;
    if (buf.isNotEmpty && start - lastEnd > gapMs) flush();
    if (buf.isNotEmpty) buf.write(' ');
    buf.write(t);
    lastEnd = (q['e'] as num?)?.toInt() ?? start;
    if (end.hasMatch(t) || buf.length >= maxChars) flush();
  }
  flush();
  return [
    for (var i = 0; i < sentences.length; i += 3)
      sentences.skip(i).take(3).join(' '),
  ].join('\n\n');
}
