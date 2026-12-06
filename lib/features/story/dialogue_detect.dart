// ═══════════════════════════════════════════════════════════════════
// 🎭 تشخیصِ خودکارِ «متنِ مکالمه‌ای» با برچسبِ گوینده
//
//   Anna: Hi, how are you?
//   Ben: I am fine, thanks.
//
// نام‌ها ۲ یا ۳ نامِ متفاوت. نفرِ اول (و سوم) = A، نفرِ دوم = B (همان قاعده‌ی صدای مرد/زن در خوانش).
// خطِ بدونِ برچسب (ادامه‌ی حرفِ همان نفر) به نوبتِ قبلی چسبانده می‌شود.
// ═══════════════════════════════════════════════════════════════════

class DlgTurn {
  /// نامِ گوینده (همان‌طور که نوشته شده)
  final String name;

  /// متنِ حرفِ او (بدونِ برچسب)
  final String text;
  const DlgTurn(this.name, this.text);
}

final RegExp _kLabelLine = RegExp(
    r"^\s*(?:\*\*)?(\p{L}[\p{L}\p{N}'’\-]*(?:\s\p{L}[\p{L}\p{N}'’\-]*){0,2})(?:\*\*)?\s*[:：]\s*(.*)$",
    unicode: true);

/// نوبت‌های مکالمه، یا null اگر متن مکالمه‌ی برچسب‌دار نیست.
List<DlgTurn>? parseLabeledDialogue(String raw) {
  final names = <String>[]; // کوچک‌شده
  final outNames = <String>[];
  final outText = <StringBuffer>[];
  var labeled = 0;
  var total = 0;
  for (final line in raw.split(RegExp(r'[\r\n]+'))) {
    final t = line.trim();
    if (t.isEmpty) continue;
    final m = _kLabelLine.firstMatch(t);
    if (m != null) {
      final name = m.group(1)!.trim();
      final key = name.toLowerCase();
      labeled++;
      total++;
      if (!names.contains(key)) names.add(key);
      outNames.add(name);
      outText.add(StringBuffer(m.group(2)!.replaceAll('**', '').trim()));
    } else if (outText.isNotEmpty) {
      // ادامه‌ی حرفِ همان نفر
      total++;
      final b = outText.last;
      if (b.isNotEmpty) b.write(' ');
      b.write(t.replaceAll('**', ''));
    }
    // خط‌های قبل از اولین برچسب (عنوان) نادیده گرفته می‌شوند
  }
  if (labeled < 2 || total == 0) return null;
  if (labeled * 2 < total) return null;
  if (names.length < 2 || names.length > 3) return null;
  final turns = <DlgTurn>[];
  for (var i = 0; i < outText.length; i++) {
    final s = outText[i].toString().trim();
    if (s.isNotEmpty) turns.add(DlgTurn(outNames[i], s));
  }
  if (turns.length < 2) return null;
  return turns;
}

/// شماره‌ی گوینده (۰ = اول …) در میانِ نام‌های متمایزِ این مکالمه.
int speakerIndex(List<DlgTurn> turns, DlgTurn t) {
  final names = <String>[];
  for (final x in turns) {
    final k = x.name.toLowerCase();
    if (!names.contains(k)) names.add(k);
  }
  return names.indexOf(t.name.toLowerCase());
}
