// 📋 جدولِ «قواعد تلفظ» برای زبان‌های لاتین: هر حرف، بسته به حرفِ بعدی، چه صدایی می‌دهد.
// ستون‌ها: حرف | شرط | صدا | مثال | معنی | توضیح ساده برای کاربر.
// این جدول بالای صفحه‌ی «قاعده‌های تلفظ» هر زبان نمایش داده می‌شود (قاعده‌های دیگرِ زبان زیرش می‌مانند).

class PTRow {
  final String letter;
  final String condFa;
  final String condEn;
  final String sound;
  final String soundNoteFa;
  final String soundNoteEn;
  final String example;
  final String meaningFa;
  final String meaningEn;
  final String explFa;
  final String explEn;
  const PTRow({
    required this.letter,
    required this.condFa,
    required this.condEn,
    required this.sound,
    this.soundNoteFa = '',
    this.soundNoteEn = '',
    required this.example,
    required this.meaningFa,
    required this.meaningEn,
    required this.explFa,
    required this.explEn,
  });

  String cond(String ui) => ui == 'fa' ? condFa : condEn;
  String soundNote(String ui) => ui == 'fa' ? soundNoteFa : soundNoteEn;
  String meaning(String ui) => ui == 'fa' ? meaningFa : meaningEn;
  String expl(String ui) => ui == 'fa' ? explFa : explEn;
}

/// یادداشتِ زیرِ جدولِ بعضی زبان‌ها: (فارسی، انگلیسی)
const Map<String, (String, String)> kPronTableNotes = {
  'de': (
    'نکته: در آلمانی، C در کلمات بومی تقریباً وجود ندارد و بیشتر در کلمات خارجی است. پس این حرف در کلمات خارجی این‌طور خوانده می‌شود.',
    'Note: in German, C hardly appears in native words; it is mostly found in foreign words. So this letter is read this way in foreign words.',
  ),
  'es': (
    'نکته: در اسپانیای اروپایی C قبل از e و i «ث» است؛ در آمریکای لاتین «س».',
    'Note: in European Spanish C before e and i is "th"; in Latin America it is "s".',
  ),
};

const Map<String, List<PTRow>> kPronTables = {
  // ───────────── انگلیسی ─────────────
  'en': [
    PTRow(
      letter: 'C',
      condFa: 'قبل از a, o, u یا صامت',
      condEn: 'before a, o, u or a consonant',
      sound: '/k/',
      soundNoteFa: 'سخت',
      soundNoteEn: 'hard',
      example: 'Cat',
      meaningFa: 'گربه',
      meaningEn: 'cat',
      explFa: '«ک» مثل فارسی. قبل از این حروف، C سخت است.',
      explEn: '"k" as in Persian. Before these letters, C is hard.',
    ),
    PTRow(
      letter: 'C',
      condFa: 'قبل از e, i, y',
      condEn: 'before e, i, y',
      sound: '/s/',
      soundNoteFa: 'نرم',
      soundNoteEn: 'soft',
      example: 'City',
      meaningFa: 'شهر',
      meaningEn: 'city',
      explFa: '«س» مثل فارسی. قبل از این حروف، C نرم می‌شود.',
      explEn: '"s" as in Persian. Before these letters, C becomes soft.',
    ),
  ],
  // ───────────── فرانسوی ─────────────
  'fr': [
    PTRow(
      letter: 'C',
      condFa: 'قبل از a, o, u',
      condEn: 'before a, o, u',
      sound: '/k/',
      example: 'Cascade',
      meaningFa: 'آبشار',
      meaningEn: 'waterfall',
      explFa: '«ک»',
      explEn: '"k"',
    ),
    PTRow(
      letter: 'C',
      condFa: 'قبل از e, i, y',
      condEn: 'before e, i, y',
      sound: '/s/',
      example: 'Cinéma',
      meaningFa: 'سینما',
      meaningEn: 'cinema',
      explFa: '«س»',
      explEn: '"s"',
    ),
    PTRow(
      letter: 'Ç (سِدی)',
      condFa: 'قبل از a, o, u',
      condEn: 'before a, o, u',
      sound: '/s/',
      example: 'Ça',
      meaningFa: 'این/آن',
      meaningEn: 'this/that',
      explFa: 'برای اینکه C قبل از a/o/u هم «س» خوانده شود، زیرش علامت (ç) می‌گذارند.',
      explEn: 'To make C before a/o/u also say "s", a mark is put under it (ç).',
    ),
  ],
  // ───────────── آلمانی (کمی متفاوت) ─────────────
  'de': [
    PTRow(
      letter: 'C',
      condFa: 'قبل از a, o, u یا صامت',
      condEn: 'before a, o, u or a consonant',
      sound: '/k/',
      example: 'Café',
      meaningFa: 'کافه',
      meaningEn: 'café',
      explFa: '«ک»',
      explEn: '"k"',
    ),
    PTRow(
      letter: 'C',
      condFa: 'قبل از e, i, ä, ö, ü, y',
      condEn: 'before e, i, ä, ö, ü, y',
      sound: '/ts/',
      example: 'Celsius',
      meaningFa: 'سلسیوس',
      meaningEn: 'Celsius',
      explFa: '«تس» (مثل «تس» در «تست»).',
      explEn: '"ts" (like the "ts" in Persian "test").',
    ),
  ],
  // ───────────── هلندی (برای زمانی که زبان به اپ اضافه شود) ─────────────
  'nl': [
    PTRow(
      letter: 'C',
      condFa: 'قبل از a, o, u',
      condEn: 'before a, o, u',
      sound: '/k/',
      example: 'Cato',
      meaningFa: 'کاتو (نام)',
      meaningEn: 'Cato (a name)',
      explFa: '«ک»',
      explEn: '"k"',
    ),
    PTRow(
      letter: 'C',
      condFa: 'قبل از e, i, y',
      condEn: 'before e, i, y',
      sound: '/s/',
      example: 'Ceder',
      meaningFa: 'سدر',
      meaningEn: 'cedar',
      explFa: '«س»',
      explEn: '"s"',
    ),
  ],
  // ───────────── اسپانیایی ─────────────
  'es': [
    PTRow(
      letter: 'C',
      condFa: 'قبل از a, o, u',
      condEn: 'before a, o, u',
      sound: '/k/',
      example: 'Casa',
      meaningFa: 'خانه',
      meaningEn: 'house',
      explFa: '«ک»',
      explEn: '"k"',
    ),
    PTRow(
      letter: 'C',
      condFa: 'قبل از e, i',
      condEn: 'before e, i',
      sound: '/θ/',
      soundNoteFa: 'مثل th در think',
      soundNoteEn: 'like th in think',
      example: 'Cecina',
      meaningFa: 'گوشت نمک‌زده',
      meaningEn: 'cured meat',
      explFa: 'در اسپانیای اروپایی «ث» (نوک زبان بین دندان). در آمریکای لاتین «س».',
      explEn: 'In European Spanish "th" (tongue tip between the teeth). In Latin America "s".',
    ),
  ],
};
