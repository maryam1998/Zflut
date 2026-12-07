// 🧭 پنج قدمِ ثابت برای هر زبان (طبق «سند طراحی الفبا، خط و تلفظ»):
//  ۱) صدا را بشنو   ۲) قانون صدا را بفهم   ۳) اولین واحدها را بشناس
//  ۴) از واحدها کلمه بساز   ۵) اولین جمله را بساز
// محتوا همان محتوای موجودِ هر زبان است (start_path_data / start_path_langs)؛ اینجا فقط
// در پنج قدم چیده می‌شود. هیچ داده‌ای در فایل‌های دیگر عوض نشده است.
import 'start_doc_steps.dart';
import 'start_doc_steps_latin.dart';
import 'start_doc_steps_ruarfa.dart';
import 'start_path_data.dart';
import 'start_path_model.dart';

/// فیلترِ بلوک‌های یک قدمِ مبدأ.
enum _F { all, noBuild, build, units, words }

bool _hasMeaning(PItem e) => e.fa.isNotEmpty || e.en.isNotEmpty;

PBlock _audioLike(PBlock b, List<PItem> items) => PBlock.audio(
    b.headFa, b.headEn, items,
    bodyFa: b.bodyFa, bodyEn: b.bodyEn);

PBlock? _filterBlock(PBlock b, _F f) {
  if (b.kind == PKind.rules) return null; // قانون‌ها همیشه در قدم ۲ جمع می‌شوند
  switch (f) {
    case _F.all:
      return b;
    case _F.noBuild:
      return b.kind == PKind.build ? null : b;
    case _F.build:
      return b.kind == PKind.build ? b : null;
    case _F.units:
      if (b.kind == PKind.audio) {
        final it = b.items.where((e) => !_hasMeaning(e)).toList();
        return it.isEmpty ? null : _audioLike(b, it);
      }
      return b.kind == PKind.build ? null : b;
    case _F.words:
      if (b.kind == PKind.audio) {
        final it = b.items
            .where((e) => _hasMeaning(e) && e.text.runes.length >= 2)
            .toList();
        return it.isEmpty ? null : _audioLike(b, it);
      }
      return null;
  }
}

List<PBlock> _take(List<PStep> src, String id, [_F f = _F.all]) {
  final out = <PBlock>[];
  for (final s in src) {
    if (s.id != id) continue;
    for (final b in s.blocks) {
      final x = _filterBlock(b, f);
      if (x != null) out.add(x);
    }
  }
  return out;
}

PBlock? _firstRules(List<PStep> src) {
  for (final s in src) {
    for (final b in s.blocks) {
      if (b.kind == PKind.rules) return b;
    }
  }
  return null;
}

/// کلمه‌ساز از روی حرف‌های خودِ کلمه‌ها (برای زبان‌های حرفی: لاتین، سیریلیک).
/// واحدها = حرف‌های کلمه‌ها؛ کلمه‌های درست = [items] که فقط حرف دارند.
PBlock? _letterBuilder(List<PItem> items) {
  final words = <PWord>[];
  final units = <PItem>[];
  final seen = <String>{};
  for (final it in items) {
    final t = it.text;
    if (t.runes.length < 2 || t.contains(' ')) continue;
    if (!_hasMeaning(it)) continue;
    words.add(PWord(t, it.roman, it.fa, it.en));
    for (final r in t.runes) {
      final ch = String.fromCharCode(r);
      if (seen.add(ch)) units.add(PItem(ch, ch, '', ''));
    }
  }
  if (words.length < 2) return null;
  return PBlock.build(
    'خودت کلمه بساز',
    'Build words yourself',
    'حرف‌ها را به ترتیب بزن تا کلمه ساخته شود.',
    'Tap the letters in order to build a word.',
    units,
    words,
  );
}

List<PItem> _itemsOf(List<PBlock> blocks) => [
      for (final b in blocks)
        if (b.kind == PKind.audio || b.kind == PKind.table) ...b.items
    ];

// ───────────────────────── متنِ ثابتِ قدم‌ها ─────────────────────────

const List<(String, String)> _titles = [
  ('صدا را بشنو', 'Hear the sound'),
  ('قانون صدا را بفهم', 'Understand the sound rule'),
  ('اولین واحدها را بشناس', 'Know the first units'),
  ('از واحدها کلمه بساز', 'Build words from the units'),
  ('اولین جمله را بساز', 'Build your first sentence'),
];

const List<(String, String)> _whys = [
  (
    'اول صدا را بشنو و تکرار کن؛ بدون شنیدن، شکلِ نوشتاری فقط یک نقش است.',
    'First hear the sound and repeat it; without hearing it, the written shape is just a picture.',
  ),
  (
    'بعضی حروف بسته به جایشان صدای متفاوتی می‌دهند؛ این قانون‌ها جلوی غلط‌خواندن را می‌گیرند.',
    'Some letters sound different depending on where they are; these rules stop common reading mistakes.',
  ),
  (
    'حالا واحدهای نوشتاری (حرف، هجا یا کاراکتر) را کنارِ صدایشان ببین.',
    'Now see the written units (letters, syllables or characters) next to their sounds.',
  ),
  (
    'واحدها کنار هم کلمه می‌سازند؛ خودت چند کلمه بساز.',
    'Units placed together make words; build a few words yourself.',
  ),
  (
    'حالا همه را کنار هم، در جمله‌های واقعی بشنو.',
    'Now hear it all together in real sentences.',
  ),
];

/// جمله‌های «چرا این قدم؟» و عنوانِ اختصاصیِ چینی (طبق سند طراحی).
const Map<int, (String, String, String, String)> _zhTexts = {
  0: (
    'صدا را بشنو',
    'Hear the sound',
    'چینی با حروفِ انگلیسی نوشته نمی‌شود، ولی صدایش را می‌شود با حروفِ انگلیسی نشان داد. این را پین‌یین می‌گویند.',
    'Chinese is not written with Latin letters, but its sounds can be shown with them. This is called pinyin.',
  ),
  1: (
    'آهنگ صدا را یاد بگیر',
    'Learn the tones',
    'در چینی، یک صدا با آهنگ‌های مختلف معنی عوض می‌کند. ma با آهنگِ اول یعنی «مامان»، با آهنگِ سوم یعنی «اسب».',
    'In Chinese the same sound changes meaning with different tones. ma with the first tone means "mom", with the third tone "horse".',
  ),
  2: (
    'اولین کاراکترها را بشناس',
    'Know the first characters',
    'حالا که صدا را می‌شناسی، شکلِ نوشتاری را ببین. هر کاراکتر یک صدا و یک معنی دارد.',
    'Now that you know the sounds, see the written shapes. Each character has a sound and a meaning.',
  ),
  3: (
    'از کاراکتر، کلمه بساز',
    'Build words from characters',
    'در چینی، کلمه‌ها از کنار هم گذاشتنِ کاراکترها ساخته می‌شوند. مثلاً «آتش + وسیله = قطار».',
    'In Chinese, words are built by placing characters together. For example "fire + vehicle = train".',
  ),
  4: (
    'اولین جمله را بساز',
    'Build your first sentence',
    'حالا که کلمه می‌سازی، جمله هم می‌سازی. کلمه‌ها پشت‌سرهم می‌آیند: من + هستم + دانش‌آموز.',
    'Now that you build words, build a sentence. Words follow one another: I + am + student.',
  ),
};

// ───────────────────────── ساختنِ پنج قدم ─────────────────────────

List<PStep> fiveSteps(String lang) {
  // ژاپنی (۶ قدم)، اسپانیایی (۵ قدم) و کره‌ای (۷ قدم) ، هندی (۸ قدم) و ترکی (۵ قدم)، روسی (۷ قدم)، عربی (۷ قدم) و فارسی (۸ قدم): مسیرِ جداگانه طبق فایل‌های متنیِ درس
  if (lang == 'ja') return jaDocSteps();
  if (lang == 'es') return esDocSteps();
  if (lang == 'en') return enDocSteps();
  if (lang == 'fr') return frDocSteps();
  if (lang == 'de') return deDocSteps();
  if (lang == 'it') return itDocSteps();
  if (lang == 'ko') return koDocSteps();
  if (lang == 'hi') return hiDocSteps();
  if (lang == 'tr') return trDocSteps();
  if (lang == 'ru') return ruDocSteps();
  if (lang == 'ar') return arDocSteps();
  if (lang == 'fa') return faDocSteps();
  final src = pathFor(lang);
  List<PBlock> t(String id, [_F f = _F.all]) => _take(src, id, f);
  final rules = _firstRules(src);

  late final List<List<PBlock>> g;
  switch (lang) {
    case 'zh':
      g = _zhGroups(src);
    case 'ja':
      g = [
        [...t('map'), ...t('vowels')],
        t('special'),
        [...t('rows', _F.noBuild), ...t('katakana')],
        [...t('rows', _F.build), ...t('kanji')],
        t('phrases'),
      ];
    case 'ko':
      g = [
        [...t('map'), ...t('vowels')],
        t('consonants'),
        t('blocks', _F.units),
        t('blocks', _F.words),
        t('phrases'),
      ];
    case 'ar':
      g = [
        t('map'),
        t('vowels'),
        [...t('letters'), ...t('sounds')],
        t('roots'),
        t('phrases'),
      ];
    case 'fa':
      g = [
        t('map'),
        t('sounds'),
        t('letters'),
        t('building'),
        t('phrases'),
      ];
    case 'ru':
      {
        final words = _letterBuilder(_itemsOf([...t('map'), ...t('lookalikes')]));
        g = [
          t('map'),
          t('special'),
          t('lookalikes'),
          [if (words != null) words],
          t('phrases'),
        ];
      }
    case 'hi':
      g = [
        t('map'),
        t('matras'),
        t('consonants'),
        t('words'),
        t('phrases'),
      ];
    case 'en':
    case 'es':
    case 'de':
    case 'fr':
    case 'it':
    case 'tr':
      {
        final words = t('words');
        final b = _letterBuilder(_itemsOf(words));
        g = [
          [...t('map'), ...words],
          const [],
          t('special'),
          [if (b != null) b],
          t('phrases'),
        ];
      }
    default:
      g = [t('script'), const [], const [], const [], const []];
  }

  if (rules != null) g[1] = [...g[1], rules];

  final out = <PStep>[];
  for (var i = 0; i < 5; i++) {
    if (g[i].isEmpty) continue;
    final zh = lang == 'zh' ? _zhTexts[i] : null;
    out.add(PStep(
      'step${i + 1}',
      zh?.$1 ?? _titles[i].$1,
      zh?.$2 ?? _titles[i].$2,
      zh?.$3 ?? _whys[i].$1,
      zh?.$4 ?? _whys[i].$2,
      g[i],
    ));
  }
  return out;
}

// ───────────────────────── چینی (محتوای کامل‌تر) ─────────────────────────

List<List<PBlock>> _zhGroups(List<PStep> src) {
  List<PBlock> t(String id, [_F f = _F.all]) => _take(src, id, f);
  List<PBlock> tables(String id, String ref) => [
        for (final s in src)
          if (s.id == id)
            for (final b in s.blocks)
              if (b.kind == PKind.table && b.ref == ref) b
      ];
  List<PBlock> builds(String id) => [
        for (final s in src)
          if (s.id == id)
            for (final b in s.blocks)
              if (b.kind == PKind.build) b
      ];

  // کاراکترها (۲۶ مورد + 人)
  final chars = <PItem>[];
  final seenChar = <String>{};
  for (final b in [...tables('words1', 'char'), ...tables('words2', 'char')]) {
    for (final it in b.items) {
      if (seenChar.add(it.text)) chars.add(it);
    }
  }
  chars.add(const PItem(
    '人',
    'rén',
    'آدم',
    'person',
    'این شکل، آدمی است که راه می‌رود. یعنی آدم.',
    'This shape is a person walking. It means person.',
  ));

  // کلمه‌ها (۱۵ مورد)
  final wordItems = <PItem>[];
  for (final b in [...tables('words1', 'word'), ...tables('words2', 'word')]) {
    wordItems.addAll(b.items);
  }
  final units = <PItem>[];
  final words = <PWord>[];
  final seenUnit = <String>{};
  for (final b in [...builds('words1'), ...builds('words2')]) {
    for (final u in b.items) {
      if (seenUnit.add(u.text)) units.add(u);
    }
    words.addAll(b.words);
  }

  // جمله‌ها: یک ردیفِ تازه به جمله‌های روزمره اضافه می‌شود
  final phrases = <PBlock>[];
  for (final b in t('phrases')) {
    if (b.kind == PKind.audio) {
      phrases.add(_audioLike(b, [
        ...b.items,
        const PItem(
          '我是学生',
          'wǒ shì xuéshēng',
          'من دانش‌آموزم',
          'I am a student',
          '«من + هستم + دانش‌آموز»',
          '"I + am + student"',
        ),
      ]));
    } else {
      phrases.add(b);
    }
  }

  return [
    [...t('map', _F.noBuild), ...t('sounds')],
    [...t('tones'), ...t('hard')],
    [
      PBlock.table('کاراکترها', 'Characters', chars, ref: 'char'),
      ...t('numbers'),
    ],
    [
      if (units.isNotEmpty)
        PBlock.build('خودت کلمه بساز (۱۵ کلمه)', 'Build words yourself (15)', '',
            '', units, words),
      PBlock.table('کلمه‌ها (۱۵ کلمه)', 'Words (15)', wordItems, ref: 'word'),
    ],
    phrases,
  ];
}
