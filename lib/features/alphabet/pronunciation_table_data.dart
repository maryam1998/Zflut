// 📋 جدولِ «قواعد تلفظ» برای زبان‌های لاتین: هر حرف، بسته به حرفِ بعدی، چه صدایی می‌دهد.
// ستون‌ها: حرف | چه زمانی؟ | چه صدایی؟ | مثال | معنی مثال | چرا؟ (ساده، حداکثر ۱۵ کلمه).
// صدا با نمادِ IPA نوشته می‌شود (مستقل از زبانِ کاربر)؛ مقایسه با حروفِ فارسی ننویس، چون اپ به زبان‌های دیگر هم ترجمه می‌شود.
// این جدول بالای صفحه‌ی «قاعده‌های تلفظ» هر زبان نمایش داده می‌شود (اگر زبانی جدولِ دستی نداشته باشد، جدولِ خودکارِ قانون‌های صدا نمایش داده می‌شود).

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
    'نکته: در اسپانیای اروپایی C قبل از e و i صدای /θ/ دارد؛ در آمریکای لاتین /s/.',
    'Note: in European Spanish C before e and i is /θ/; in Latin America it is /s/.',
  ),
};

/// جمله‌ی بالای صفحه‌ی تلفظِ هر زبان، با مثالِ همان زبان: (فارسی، انگلیسی).
/// صدا با IPA نوشته شده تا در همه‌ی زبان‌ها قابل ترجمه و بدونِ مقایسه با حروفِ فارسی باشد.
const Map<String, (String, String)> kPronIntro = {
  'en': (
    'در انگلیسی، بعضی حروف بسته به حرفِ بعدی‌شان صدای متفاوتی می‌دهند. مثلاً C در Cat صدای /k/ می‌دهد، ولی در City صدای /s/. در جدولِ پایین ببین چرا.',
    'In English, some letters make different sounds depending on the letter that follows. For example C in Cat sounds /k/, but in City it sounds /s/. See why in the table below.',
  ),
  'fr': (
    'در فرانسوی، C بسته به حرفِ بعدی‌اش صدای متفاوتی می‌دهد. مثلاً در Cascade صدای /k/ و در Cinéma صدای /s/. در جدولِ پایین ببین چرا.',
    'In French, C changes sound depending on the next letter. For example /k/ in Cascade and /s/ in Cinéma. See why in the table below.',
  ),
  'de': (
    'در آلمانی، C بسته به حرفِ بعدی‌اش صدای متفاوتی می‌دهد. مثلاً در Café صدای /k/ و در Celsius صدای /ts/. در جدولِ پایین ببین چرا.',
    'In German, C changes sound depending on the next letter. For example /k/ in Café and /ts/ in Celsius. See why in the table below.',
  ),
  'nl': (
    'در هلندی، C بسته به حرفِ بعدی‌اش صدای متفاوتی می‌دهد. مثلاً در Cato صدای /k/ و در Ceder صدای /s/. در جدولِ پایین ببین چرا.',
    'In Dutch, C changes sound depending on the next letter. For example /k/ in Cato and /s/ in Ceder. See why in the table below.',
  ),
  'es': (
    'در اسپانیایی، C بسته به حرفِ بعدی‌اش صدای متفاوتی می‌دهد. مثلاً در Casa صدای /k/ و در Cecina صدای /θ/ یا /s/. Ñ و علامتِ ´ هم نقشِ ویژه دارند. در جدولِ پایین ببین چرا.',
    'In Spanish, C changes sound depending on the next letter. For example /k/ in Casa and /θ/ or /s/ in Cecina. Ñ and the ´ mark also have special roles. See why in the table below.',
  ),
};

const Map<String, List<PTRow>> kPronTables = {
  // ───────────── انگلیسی ─────────────
  'en': [
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن a, o, u بیاید (یا یک حرف بی‌صدا)',
      condEn: 'when a, o or u comes after it (or a consonant)',
      sound: '/k/',
      soundNoteFa: 'سخت',
      soundNoteEn: 'hard',
      example: 'Cat',
      meaningFa: 'گربه',
      meaningEn: 'cat',
      explFa: 'چون بعدش a آمده، C سخت خوانده می‌شود',
      explEn: 'Because a comes after it, C is hard',
    ),
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن e, i, y بیاید',
      condEn: 'when e, i or y comes after it',
      sound: '/s/',
      soundNoteFa: 'نرم',
      soundNoteEn: 'soft',
      example: 'City',
      meaningFa: 'شهر',
      meaningEn: 'city',
      explFa: 'چون بعدش i آمده، C نرم خوانده می‌شود',
      explEn: 'Because i comes after it, C is soft',
    ),
  ],
  // ───────────── فرانسوی ─────────────
  'fr': [
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن a, o, u بیاید',
      condEn: 'when a, o or u comes after it',
      sound: '/k/',
      example: 'Cascade',
      meaningFa: 'آبشار',
      meaningEn: 'waterfall',
      explFa: 'چون بعدش a آمده، C سخت است',
      explEn: 'Because a comes after it, C is hard',
    ),
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن e, i, y بیاید',
      condEn: 'when e, i or y comes after it',
      sound: '/s/',
      example: 'Cinéma',
      meaningFa: 'سینما',
      meaningEn: 'cinema',
      explFa: 'چون بعدش i آمده، C نرم است',
      explEn: 'Because i comes after it, C is soft',
    ),
    PTRow(
      letter: 'Ç',
      condFa: 'بعد از آن a, o, u بیاید و بخواهیم نرم باشد',
      condEn: 'when a, o or u comes after it and we want it soft',
      sound: '/s/',
      example: 'Ça',
      meaningFa: 'این/آن',
      meaningEn: 'this/that',
      explFa: 'علامتِ زیرِ C می‌گوید اینجا نرم بخوان',
      explEn: 'The mark under C says: read it soft here',
    ),
  ],
  // ───────────── آلمانی (کمی متفاوت) ─────────────
  'de': [
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن a, o, u بیاید (یا یک حرف بی‌صدا)',
      condEn: 'when a, o or u comes after it (or a consonant)',
      sound: '/k/',
      example: 'Café',
      meaningFa: 'کافه',
      meaningEn: 'café',
      explFa: 'چون بعدش a آمده، C سخت است',
      explEn: 'Because a comes after it, C is hard',
    ),
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن e, i, ä, ö, ü, y بیاید',
      condEn: 'when e, i, ä, ö, ü or y comes after it',
      sound: '/ts/',
      example: 'Celsius',
      meaningFa: 'سلسیوس',
      meaningEn: 'Celsius',
      explFa: 'چون بعدش e آمده، C نرم است و ts می‌دهد',
      explEn: 'Because e comes after it, C is soft and gives ts',
    ),
  ],
  // ───────────── هلندی (برای زمانی که زبان به اپ اضافه شود) ─────────────
  'nl': [
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن a, o, u بیاید',
      condEn: 'when a, o or u comes after it',
      sound: '/k/',
      example: 'Cato',
      meaningFa: 'کاتو (نام)',
      meaningEn: 'Cato (a name)',
      explFa: 'چون بعدش a آمده، C سخت است',
      explEn: 'Because a comes after it, C is hard',
    ),
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن e, i, y بیاید',
      condEn: 'when e, i or y comes after it',
      sound: '/s/',
      example: 'Ceder',
      meaningFa: 'سدر',
      meaningEn: 'cedar',
      explFa: 'چون بعدش e آمده، C نرم است',
      explEn: 'Because e comes after it, C is soft',
    ),
  ],
  // ───────────── اسپانیایی ─────────────
  'es': [
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن a, o, u بیاید',
      condEn: 'when a, o or u comes after it',
      sound: '/k/',
      example: 'Casa',
      meaningFa: 'خانه',
      meaningEn: 'house',
      explFa: 'چون بعدش a آمده، C سخت است',
      explEn: 'Because a comes after it, C is hard',
    ),
    PTRow(
      letter: 'C',
      condFa: 'بعد از آن e, i بیاید',
      condEn: 'when e or i comes after it',
      sound: '/θ/ ~ /s/',
      soundNoteFa: 'اسپانیا /θ/ ، آمریکای لاتین /s/',
      soundNoteEn: 'Spain /θ/, Latin America /s/',
      example: 'Cecina',
      meaningFa: 'گوشت نمک‌زده',
      meaningEn: 'cured meat',
      explFa: 'چون بعدش e آمده، C نرم است',
      explEn: 'Because e comes after it, C is soft',
    ),
    PTRow(
      letter: 'Ñ',
      condFa: 'همیشه',
      condEn: 'always',
      sound: '/ɲ/',
      example: 'Año',
      meaningFa: 'سال',
      meaningEn: 'year',
      explFa: 'این یک حرفِ جداست، نه n معمولی',
      explEn: 'This is a separate letter, not a plain n',
    ),
    PTRow(
      letter: '´',
      condFa: 'روی یک حرف صدادار',
      condEn: 'over a vowel letter',
      sound: 'تکیه',
      soundNoteFa: 'هجا را پررنگ‌تر بگو',
      soundNoteEn: 'say this syllable louder',
      example: 'Aquí',
      meaningFa: 'اینجا',
      meaningEn: 'here',
      explFa: 'این علامت می‌گوید این هجا را پررنگ‌تر بخوان',
      explEn: 'This mark says: stress this syllable',
    ),
  ],
};
