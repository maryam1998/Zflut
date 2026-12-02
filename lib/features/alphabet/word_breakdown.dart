// 🔍 تجزیه‌ی کلمه‌های نمونه‌ی تلفظ به اجزایش (حرف + نشانه‌ی مصوت + ...).
// مثال: بُز = ب + ـُ + ز ، 가 = ㄱ + ㅏ ، 好 = h + ao + ˇ(3).
// فقط یک تابعِ خالص؛ به بقیه‌ی اپ وابسته نیست.

final RegExp _wordChar = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);
bool _isWordChar(int r) => _wordChar.hasMatch(String.fromCharCode(r));

const String _sep = '   |   ';

/// [lang] کد زبان، [w] کلمه، [pron] تلفظ/پین‌یین (فقط برای چینی لازم است).
/// اگر تجزیه معنی نداشته باشد (مثلاً کلمه‌ی تک‌حرفی) null برمی‌گرداند.
String? wordBreakdown(String lang, String w, String pron) {
  final text = w.trim();
  if (text.isEmpty) return null;
  if (lang == 'zh') return _zhBreakdown(text, pron);

  final out = <String>[];
  var total = 0;
  for (final t in text.split(RegExp(r'\s+'))) {
    final parts = _parts(lang, t);
    if (parts.isEmpty) continue;
    total += parts.length;
    out.add(parts.join(' + '));
  }
  if (total < 2) return null;
  return out.join(_sep);
}

List<String> _parts(String lang, String t) {
  switch (lang) {
    case 'fa':
    case 'ar':
      return _arabicParts(t);
    case 'hi':
      return _hindiParts(t);
    case 'ko':
      return _koreanParts(t);
    case 'ja':
      return _japaneseParts(t);
    default:
      return _latinParts(lang, t);
  }
}

// ───────────────────────── فارسی / عربی ─────────────────────────

bool _isArabicMark(int r) =>
    (r >= 0x064B && r <= 0x065F) || r == 0x0670;

List<String> _arabicParts(String t) {
  final out = <String>[];
  for (final r in t.runes) {
    if (r == 0x200C || r == 0x200D || r == 0x0640) continue;
    final ch = String.fromCharCode(r);
    if (_isArabicMark(r)) {
      out.add('\u0640$ch'); // با کشیده تا نشانه تنها هم دیده شود
    } else if (_isWordChar(r)) {
      out.add(ch);
    }
  }
  return out;
}

// ───────────────────────── هندی ─────────────────────────

bool _isDevMark(int r) =>
    (r >= 0x0900 && r <= 0x0903) ||
    (r >= 0x093A && r <= 0x094F && r != 0x093D) ||
    (r >= 0x0951 && r <= 0x0957) ||
    r == 0x0962 ||
    r == 0x0963;

List<String> _hindiParts(String t) {
  final out = <String>[];
  for (final r in t.runes) {
    final ch = String.fromCharCode(r);
    if (_isDevMark(r)) {
      out.add('\u25CC$ch'); // ◌ + نشانه
    } else if (_isWordChar(r)) {
      out.add(ch);
    }
  }
  return out;
}

// ───────────────────────── کره‌ای ─────────────────────────

const List<String> _koL = [
  'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ',
  'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];
const List<String> _koV = [
  'ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', 'ㅙ',
  'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ',
];
const List<String> _koT = [
  '', 'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ', 'ㄼ',
  'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ',
  'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];

List<String> _koreanParts(String t) {
  final out = <String>[];
  for (final r in t.runes) {
    if (r >= 0xAC00 && r <= 0xD7A3) {
      final s = r - 0xAC00;
      out.add(_koL[s ~/ 588]);
      out.add(_koV[(s % 588) ~/ 28]);
      final tail = s % 28;
      if (tail != 0) out.add(_koT[tail]);
    } else if (_isWordChar(r)) {
      out.add(String.fromCharCode(r));
    }
  }
  return out;
}

// ───────────────────────── ژاپنی ─────────────────────────

// جفت‌ها: «باصدا، پایه». کاتاکانا = هیراگانا + 0x60.
const String _jaVoiced =
    'がかぎきぐくげけごこざさじしずすぜせぞそだたぢちづつでてどとばはびひぶふべへぼほ';
const String _jaSemi = 'ぱはぴひぷふぺへぽほ';

final Map<String, List<String>> _jaMap = _buildJaMap();

Map<String, List<String>> _buildJaMap() {
  final m = <String, List<String>>{};
  void add(String pairs, String mark) {
    final rs = pairs.runes.toList();
    for (var i = 0; i + 1 < rs.length; i += 2) {
      m[String.fromCharCode(rs[i])] = [String.fromCharCode(rs[i + 1]), mark];
      m[String.fromCharCode(rs[i] + 0x60)] = [
        String.fromCharCode(rs[i + 1] + 0x60),
        mark,
      ];
    }
  }

  add(_jaVoiced, '゛');
  add(_jaSemi, '゜');
  return m;
}

List<String> _japaneseParts(String t) {
  final out = <String>[];
  for (final r in t.runes) {
    final ch = String.fromCharCode(r);
    final d = _jaMap[ch];
    if (d != null) {
      out.addAll(d);
    } else if (_isWordChar(r)) {
      out.add(ch);
    }
  }
  return out;
}

// ───────────────────────── زبان‌های لاتین و سیریلیک ─────────────────────────

const Map<String, List<String>> _latinUnits = {
  'en': [
    'tch', 'ough', 'augh', 'eigh', 'igh', 'ch', 'sh', 'th', 'ph', 'wh',
    'ck', 'ng', 'gh', 'kn', 'wr', 'mb', 'qu', 'ee', 'ea', 'oo', 'ai',
    'ay', 'ou', 'ow', 'oa', 'oi', 'oy', 'aw', 'ew',
  ],
  'es': ['ch', 'll', 'rr', 'qu', 'gü'],
  'de': [
    'tsch', 'sch', 'ch', 'ck', 'ph', 'pf', 'ng', 'qu', 'tz', 'ei', 'ie',
    'eu', 'äu', 'au', 'ss',
  ],
  'fr': [
    'eau', 'ill', 'ch', 'gn', 'qu', 'ou', 'au', 'ai', 'ei', 'eu', 'oi',
    'ss',
  ],
  'it': ['gli', 'sch', 'sc', 'ch', 'gh', 'gn', 'qu'],
};

List<String> _latinParts(String lang, String t) {
  final s = lang == 'tr' ? t : t.toLowerCase();
  final units = [...(_latinUnits[lang] ?? const <String>[])];
  units.sort((a, b) => b.length.compareTo(a.length));
  final out = <String>[];
  var i = 0;
  while (i < s.length) {
    String? hit;
    for (final u in units) {
      if (!s.startsWith(u, i)) continue;
      if (lang == 'it' && u == 'sc') {
        final n = i + 2 < s.length ? s[i + 2] : '';
        if (n != 'e' && n != 'i') continue; // sc فقط پیش از e/i یک واحد است
      }
      hit = u;
      break;
    }
    if (hit != null) {
      out.add(hit);
      i += hit.length;
      continue;
    }
    if (_isWordChar(s.codeUnitAt(i))) out.add(s[i]);
    i++;
  }
  return out;
}

// ───────────────────────── چینی (پین‌یین) ─────────────────────────

const Map<String, String> _zhTone = {
  'ā': 'a1', 'á': 'a2', 'ǎ': 'a3', 'à': 'a4',
  'ē': 'e1', 'é': 'e2', 'ě': 'e3', 'è': 'e4',
  'ī': 'i1', 'í': 'i2', 'ǐ': 'i3', 'ì': 'i4',
  'ō': 'o1', 'ó': 'o2', 'ǒ': 'o3', 'ò': 'o4',
  'ū': 'u1', 'ú': 'u2', 'ǔ': 'u3', 'ù': 'u4',
  'ǖ': 'ü1', 'ǘ': 'ü2', 'ǚ': 'ü3', 'ǜ': 'ü4',
};

const List<String> _zhInitials = [
  'zh', 'ch', 'sh', 'b', 'p', 'm', 'f', 'd', 't', 'n', 'l', 'g', 'k', 'h',
  'j', 'q', 'x', 'r', 'z', 'c', 's', 'y', 'w',
];
const String _zhInitialChars = 'bpmfdtnlgkhjqxrzcsyw';

// از بلند به کوتاه (برای انتخابِ بلندترین تطبیق)
const List<String> _zhFinals = [
  'iang', 'iong', 'uang', 'ueng', 'ang', 'eng', 'ing', 'ong', 'ian',
  'iao', 'uai', 'uan', 'üan', 'ia', 'ie', 'iu', 'ua', 'uo', 'ue', 'üe',
  'ui', 'ai', 'ei', 'ao', 'ou', 'an', 'en', 'in', 'un', 'ün', 'er', 'a',
  'o', 'e', 'i', 'u', 'ü',
];

const List<String> _zhMark = ['', 'ˉ', 'ˊ', 'ˇ', 'ˋ'];

List<String>? _zhSplit(String chunk) {
  final plain = StringBuffer();
  final tones = <int>[];
  for (final ch in chunk.split('')) {
    final m = _zhTone[ch];
    if (m != null) {
      plain.write(m[0]);
      tones.add(int.parse(m[1]));
    } else {
      plain.write(ch);
      tones.add(0);
    }
  }
  final s = plain.toString();
  final out = <String>[];
  var i = 0;
  while (i < s.length) {
    var init = '';
    for (final c in _zhInitials) {
      if (s.startsWith(c, i)) {
        init = c;
        break;
      }
    }
    final j = i + init.length;
    String? fin;
    for (final f in _zhFinals) {
      if (!s.startsWith(f, j)) continue;
      final k = j + f.length;
      if (k >= s.length || _zhInitialChars.contains(s[k])) {
        fin = f;
        break;
      }
    }
    if (fin == null) return null;
    final end = j + fin.length;
    var tone = 0;
    for (var x = i; x < end; x++) {
      if (tones[x] > tone) tone = tones[x];
    }
    final parts = <String>[if (init.isNotEmpty) init, fin];
    if (tone > 0) parts.add('${_zhMark[tone]}($tone)');
    out.add(parts.join(' + '));
    i = end;
  }
  return out;
}

String? _zhBreakdown(String w, String pron) {
  var p = pron;
  final arrow = p.indexOf('→');
  if (arrow >= 0) p = p.substring(0, arrow);
  final paren = p.indexOf('(');
  if (paren >= 0) p = p.substring(0, paren);
  p = p.trim().toLowerCase();
  if (p.isEmpty) return null;

  final sylls = <String>[];
  for (final chunk in p.split(RegExp(r"[\s']+"))) {
    if (chunk.isEmpty) continue;
    final r = _zhSplit(chunk);
    if (r == null) return null;
    sylls.addAll(r);
  }
  if (sylls.isEmpty) return null;

  // اگر تعداد هجاها با تعداد نویسه‌ها برابر بود، هر هجا را کنارِ نویسه‌اش بنویس.
  final han = [
    for (final r in w.runes)
      if (r >= 0x4E00 && r <= 0x9FFF) String.fromCharCode(r),
  ];
  if (han.length == sylls.length) {
    return [for (var i = 0; i < sylls.length; i++) '${han[i]}: ${sylls[i]}']
        .join(_sep);
  }
  return sylls.join(_sep);
}
