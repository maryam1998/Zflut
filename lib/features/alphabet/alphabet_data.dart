// 🔤 داده‌ی درس‌های الفبا/خط: هیراگانا، کاتاکانا، هانگول، سیریلیک، دیواناگری، عربی، فارسی، هانزی (چینی).
// فقط حرف + رومنایز + (کلمه‌ی نمونه با رومنایز و معنیِ انگلیسی). معنیِ فارسی عمداً نوشته نشده؛
// ترجمه‌ی معنی را سیستمِ ترجمه‌ی خودِ اپ برای زبانِ کاربر می‌آورد.

/// یک حرف.
class AChar {
  /// خودِ حرف (چیزی که نمایش داده می‌شود)
  final String g;

  /// رومنایز
  final String r;

  /// متنی که TTS می‌خواند (گاهی با خودِ حرف فرق دارد؛ مثلاً هانگول: ㄱ → 가)
  final String say;

  /// کلمه‌ی نمونه / رومنایزش / معنی (انگلیسی)
  final String? w;
  final String? wr;
  final String? we;

  const AChar(String g, String r,
      {String? say, this.w, this.wr, this.we})
      : g = g,
        r = r,
        say = say ?? g;

  bool get hasWord => w != null && w!.isNotEmpty;
}

/// گروهی از حرف‌ها (مثلاً «ردیف K»).
class AGroup {
  final String en;
  final String fa;
  final List<AChar> chars;
  const AGroup(this.en, this.fa, this.chars);

  String title(String ui) => ui == 'fa' ? fa : en;
}

/// حرف‌هایی که شنیدن/دیدنشان با هم اشتباه می‌شود (برای تمرین «صداهای شبیه»).
class ASet {
  final List<String> glyphs;
  final String tipEn;
  const ASet(this.glyphs, this.tipEn);
}

class AScript {
  final String id;

  /// کد زبانِ TTS
  final String lang;

  /// نمادِ روی کارت
  final String emblem;
  final String nameEn;
  final String nameFa;
  final List<AGroup> groups;
  final List<ASet> sets;

  /// راهنمای شروع برای مبتدی (اختیاری): لیستی از (عنوان، متن). بالای صفحه‌ی خط نمایش داده می‌شود.
  final List<(String, String)>? introFa;
  final List<(String, String)>? introEn;

  const AScript({
    required this.id,
    required this.lang,
    required this.emblem,
    required this.nameEn,
    required this.nameFa,
    required this.groups,
    required this.sets,
    this.introFa,
    this.introEn,
  });

  List<(String, String)>? intro(String ui) => ui == 'fa' ? introFa : introEn;

  String name(String ui) => ui == 'fa' ? nameFa : nameEn;

  List<AChar> get all => [for (final g in groups) ...g.chars];

  AChar? byGlyph(String g) {
    for (final c in all) {
      if (c.g == g) return c;
    }
    return null;
  }
}

// ───────────────────────────── کمک‌تابع‌ها ─────────────────────────────

/// "あ a,い i" → حرف‌ها. words: glyph → "کلمه|رومنایز|معنی"
List<AChar> _parse(String rows, Map<String, String> words,
    {String Function(String g)? say, String Function(String g)? map}) {
  final out = <AChar>[];
  for (final item in rows.split(',')) {
    final t = item.trim();
    if (t.isEmpty) continue;
    final sp = t.indexOf(' ');
    final g0 = t.substring(0, sp);
    final r = t.substring(sp + 1).trim();
    final g = map == null ? g0 : map(g0);
    final w = words[g];
    String? ww, wr, we;
    if (w != null) {
      final p = w.split('|');
      ww = p[0];
      wr = p.length > 1 ? p[1] : null;
      we = p.length > 2 ? p[2] : null;
    }
    out.add(AChar(g, r, say: say?.call(g), w: ww, wr: wr, we: we));
  }
  return out;
}

String _toKata(String h) => String.fromCharCodes(
    h.runes.map((r) => (r >= 0x3041 && r <= 0x3096) ? r + 0x60 : r));

// ───────────────────────────── ژاپنی ─────────────────────────────

const Map<String, String> _hiraWords = {
  'あ': 'あめ|ame|rain', 'い': 'いぬ|inu|dog', 'う': 'うみ|umi|sea',
  'え': 'えき|eki|station', 'お': 'おと|oto|sound',
  'か': 'かさ|kasa|umbrella', 'き': 'きもの|kimono|kimono',
  'く': 'くるま|kuruma|car', 'け': 'けしき|keshiki|scenery',
  'こ': 'こえ|koe|voice',
  'さ': 'さかな|sakana|fish', 'し': 'しお|shio|salt', 'す': 'すし|sushi|sushi',
  'せ': 'せかい|sekai|world', 'そ': 'そら|sora|sky',
  'た': 'たまご|tamago|egg', 'ち': 'ちず|chizu|map', 'つ': 'つき|tsuki|moon',
  'て': 'てがみ|tegami|letter', 'と': 'とり|tori|bird',
  'な': 'なつ|natsu|summer', 'に': 'にく|niku|meat', 'ぬ': 'ぬの|nuno|cloth',
  'ね': 'ねこ|neko|cat', 'の': 'のり|nori|seaweed',
  'は': 'はな|hana|flower', 'ひ': 'ひと|hito|person', 'ふ': 'ふね|fune|ship',
  'へ': 'へや|heya|room', 'ほ': 'ほし|hoshi|star',
  'ま': 'まど|mado|window', 'み': 'みず|mizu|water', 'む': 'むし|mushi|insect',
  'め': 'めがね|megane|glasses', 'も': 'もも|momo|peach',
  'や': 'やま|yama|mountain', 'ゆ': 'ゆき|yuki|snow', 'よ': 'よる|yoru|night',
  'ら': 'らくだ|rakuda|camel', 'り': 'りんご|ringo|apple', 'る': 'さる|saru|monkey',
  'れ': 'れきし|rekishi|history', 'ろ': 'ろうそく|rousoku|candle',
  'わ': 'わに|wani|crocodile', 'ん': 'ほん|hon|book',
};

const Map<String, String> _kataWords = {
  'ア': 'アイス|aisu|ice cream', 'イ': 'インク|inku|ink',
  'ウ': 'ウイスキー|uisukii|whisky', 'エ': 'エアコン|eakon|air conditioner',
  'オ': 'オレンジ|orenji|orange',
  'カ': 'カメラ|kamera|camera', 'キ': 'キウイ|kiui|kiwi', 'ク': 'クラス|kurasu|class',
  'ケ': 'ケーキ|keeki|cake', 'コ': 'コーヒー|koohii|coffee',
  'サ': 'サラダ|sarada|salad', 'シ': 'シャツ|shatsu|shirt', 'ス': 'スープ|suupu|soup',
  'セ': 'セーター|seetaa|sweater', 'ソ': 'ソファ|sofa|sofa',
  'タ': 'タクシー|takushii|taxi', 'チ': 'チーズ|chiizu|cheese', 'ツ': 'ツナ|tsuna|tuna',
  'テ': 'テレビ|terebi|TV', 'ト': 'トマト|tomato|tomato',
  'ナ': 'ナイフ|naifu|knife', 'ニ': 'ニュース|nyuusu|news', 'ヌ': 'ヌードル|nuudoru|noodles',
  'ネ': 'ネクタイ|nekutai|necktie', 'ノ': 'ノート|nooto|notebook',
  'ハ': 'ハム|hamu|ham', 'ヒ': 'ヒーター|hiitaa|heater', 'フ': 'フォーク|fooku|fork',
  'ヘ': 'ヘリコプター|herikoputaa|helicopter', 'ホ': 'ホテル|hoteru|hotel',
  'マ': 'マスク|masuku|mask', 'ミ': 'ミルク|miruku|milk', 'ム': 'ムース|muusu|mousse',
  'メ': 'メロン|meron|melon', 'モ': 'モデル|moderu|model',
  'ヤ': 'タイヤ|taiya|tire', 'ユ': 'ユーモア|yuumoa|humor', 'ヨ': 'ヨーグルト|yooguruto|yogurt',
  'ラ': 'ラジオ|rajio|radio', 'リ': 'リモコン|rimokon|remote control', 'ル': 'ルール|ruuru|rule',
  'レ': 'レモン|remon|lemon', 'ロ': 'ロボット|robotto|robot',
  'ワ': 'ワイン|wain|wine', 'ン': 'パン|pan|bread',
};

List<AGroup> _kanaGroups(bool kata) {
  final words = kata ? _kataWords : _hiraWords;
  String Function(String)? mp = kata ? _toKata : null;
  List<AChar> p(String rows, [Map<String, String>? w]) =>
      _parse(rows, w ?? words, map: mp);
  // دکوتن/یوئون بدون کلمه‌ی نمونه
  const none = <String, String>{};
  return [
    AGroup('Vowels', 'مصوت‌ها', p('あ a,い i,う u,え e,お o')),
    AGroup('K row', 'ردیف K', p('か ka,き ki,く ku,け ke,こ ko')),
    AGroup('S row', 'ردیف S', p('さ sa,し shi,す su,せ se,そ so')),
    AGroup('T row', 'ردیف T', p('た ta,ち chi,つ tsu,て te,と to')),
    AGroup('N row', 'ردیف N', p('な na,に ni,ぬ nu,ね ne,の no')),
    AGroup('H row', 'ردیف H', p('は ha,ひ hi,ふ fu,へ he,ほ ho')),
    AGroup('M row', 'ردیف M', p('ま ma,み mi,む mu,め me,も mo')),
    AGroup('Y row', 'ردیف Y', p('や ya,ゆ yu,よ yo')),
    AGroup('R row', 'ردیف R', p('ら ra,り ri,る ru,れ re,ろ ro')),
    AGroup('W row + N', 'ردیف W و ن', p('わ wa,を o,ん n')),
    AGroup(
        'Voiced (dakuten)',
        'صدادار (دکوتن)',
        p('が ga,ぎ gi,ぐ gu,げ ge,ご go,ざ za,じ ji,ず zu,ぜ ze,ぞ zo,'
            'だ da,ぢ ji,づ zu,で de,ど do,ば ba,び bi,ぶ bu,べ be,ぼ bo,'
            'ぱ pa,ぴ pi,ぷ pu,ぺ pe,ぽ po',
            none)),
    AGroup(
        'Combos (small ya/yu/yo)',
        'ترکیبی (یا/یو/یو کوچک)',
        p('きゃ kya,きゅ kyu,きょ kyo,しゃ sha,しゅ shu,しょ sho,'
            'ちゃ cha,ちゅ chu,ちょ cho,にゃ nya,にゅ nyu,にょ nyo,'
            'ひゃ hya,ひゅ hyu,ひょ hyo,みゃ mya,みゅ myu,みょ myo,'
            'りゃ rya,りゅ ryu,りょ ryo,ぎゃ gya,ぎゅ gyu,ぎょ gyo,'
            'じゃ ja,じゅ ju,じょ jo,びゃ bya,びゅ byu,びょ byo,'
            'ぴゃ pya,ぴゅ pyu,ぴょ pyo',
            none)),
  ];
}

final AScript kHiragana = AScript(
  id: 'hiragana',
  lang: 'ja',
  emblem: 'あ',
  nameEn: 'Hiragana',
  nameFa: 'هیراگانا',
  groups: _kanaGroups(false),
  sets: const [
    ASet(['し', 'つ', 'ち'], 'し (shi), つ (tsu) and ち (chi) are easy to mix up: listen for the ending sounds.'),
    ASet(['ぬ', 'め'], 'ぬ and め look almost the same: ぬ has a loop at the end.'),
    ASet(['は', 'ほ'], 'は (ha) and ほ (ho) differ by one extra stroke on the right.'),
    ASet(['わ', 'れ', 'ね'], 'わ, れ and ね share the same left stem: look at the tail.'),
    ASet(['る', 'ろ'], 'る has a small loop at the bottom; ろ is open.'),
    ASet(['あ', 'お'], 'あ (a) and お (o) look alike: お has a dot at the top right.'),
    ASet(['さ', 'ち'], 'さ (sa) and ち (chi) are mirror-like: check the direction of the stroke.'),
  ],
);

final AScript kKatakana = AScript(
  id: 'katakana',
  lang: 'ja',
  emblem: 'ア',
  nameEn: 'Katakana',
  nameFa: 'کاتاکانا',
  groups: _kanaGroups(true),
  sets: const [
    ASet(['シ', 'ツ'], 'シ (shi) has horizontal-ish dots, ツ (tsu) has vertical-ish dots.'),
    ASet(['ソ', 'ン'], 'ソ (so) and ン (n) differ in the angle of the long stroke.'),
    ASet(['ク', 'ケ', 'タ'], 'ク (ku), ケ (ke) and タ (ta) share a similar top part.'),
    ASet(['ウ', 'ワ', 'フ'], 'ウ (u), ワ (wa) and フ (fu): look at the top stroke.'),
    ASet(['ナ', 'メ'], 'ナ (na) and メ (me) both cross two strokes: check the shape.'),
    ASet(['ス', 'ヌ'], 'ス (su) has no extra stroke; ヌ (nu) adds a small tail.'),
  ],
);

// ───────────────────────────── کره‌ای ─────────────────────────────

AScript _hangul() {
  AChar c(String g, String r, String say, [String? w, String? wr, String? we]) =>
      AChar(g, r, say: say, w: w, wr: wr, we: we);
  return AScript(
    id: 'hangul',
    lang: 'ko',
    emblem: '한',
    nameEn: 'Hangul',
    nameFa: 'هانگول',
    groups: [
      AGroup('Basic consonants', 'همخوان‌های پایه', [
        c('ㄱ', 'g / k', '가', '가방', 'gabang', 'bag'),
        c('ㄴ', 'n', '나', '나무', 'namu', 'tree'),
        c('ㄷ', 'd / t', '다', '다리', 'dari', 'bridge'),
        c('ㄹ', 'r / l', '라', '라디오', 'radio', 'radio'),
        c('ㅁ', 'm', '마', '물', 'mul', 'water'),
        c('ㅂ', 'b / p', '바', '바다', 'bada', 'sea'),
        c('ㅅ', 's', '사', '사과', 'sagwa', 'apple'),
        c('ㅇ', 'silent / ng', '아', '아이', 'ai', 'child'),
        c('ㅈ', 'j', '자', '자동차', 'jadongcha', 'car'),
        c('ㅊ', 'ch', '차', '치마', 'chima', 'skirt'),
        c('ㅋ', 'k', '카', '커피', 'keopi', 'coffee'),
        c('ㅌ', 't', '타', '토마토', 'tomato', 'tomato'),
        c('ㅍ', 'p', '파', '포도', 'podo', 'grapes'),
        c('ㅎ', 'h', '하', '하늘', 'haneul', 'sky'),
      ]),
      AGroup('Basic vowels', 'مصوت‌های پایه', [
        c('ㅏ', 'a', '아', '아빠', 'appa', 'dad'),
        c('ㅑ', 'ya', '야', '야구', 'yagu', 'baseball'),
        c('ㅓ', 'eo', '어', '어머니', 'eomeoni', 'mother'),
        c('ㅕ', 'yeo', '여', '여자', 'yeoja', 'woman'),
        c('ㅗ', 'o', '오', '오리', 'ori', 'duck'),
        c('ㅛ', 'yo', '요', '요리', 'yori', 'cooking'),
        c('ㅜ', 'u', '우', '우유', 'uyu', 'milk'),
        c('ㅠ', 'yu', '유', '유리', 'yuri', 'glass'),
        c('ㅡ', 'eu', '으', '음악', 'eumak', 'music'),
        c('ㅣ', 'i', '이', '이름', 'ireum', 'name'),
      ]),
      AGroup('Double consonants', 'همخوان‌های دوگانه', [
        c('ㄲ', 'kk', '까', '꽃', 'kkot', 'flower'),
        c('ㄸ', 'tt', '따', '딸기', 'ttalgi', 'strawberry'),
        c('ㅃ', 'pp', '빠', '빵', 'ppang', 'bread'),
        c('ㅆ', 'ss', '싸', '쌀', 'ssal', 'rice'),
        c('ㅉ', 'jj', '짜', '짜장면', 'jjajangmyeon', 'black bean noodles'),
      ]),
      AGroup('Compound vowels', 'مصوت‌های مرکب', [
        c('ㅐ', 'ae', '애', '개', 'gae', 'dog'),
        c('ㅒ', 'yae', '얘'),
        c('ㅔ', 'e', '에', '세계', 'segye', 'world'),
        c('ㅖ', 'ye', '예', '계란', 'gyeran', 'egg'),
        c('ㅘ', 'wa', '와', '과일', 'gwail', 'fruit'),
        c('ㅙ', 'wae', '왜', '왜', 'wae', 'why'),
        c('ㅚ', 'oe', '외', '회사', 'hoesa', 'company'),
        c('ㅝ', 'wo', '워', '뭐', 'mwo', 'what'),
        c('ㅞ', 'we', '웨', '웨이터', 'weiteo', 'waiter'),
        c('ㅟ', 'wi', '위', '귀', 'gwi', 'ear'),
        c('ㅢ', 'ui', '의', '의사', 'uisa', 'doctor'),
      ]),
    ],
    sets: const [
      ASet(['ㄱ', 'ㅋ', 'ㄲ'], 'ㄱ is soft, ㅋ is aspirated (a puff of air), ㄲ is tense (no air, tight throat).'),
      ASet(['ㄷ', 'ㅌ', 'ㄸ'], 'ㄷ is soft, ㅌ is aspirated, ㄸ is tense.'),
      ASet(['ㅂ', 'ㅍ', 'ㅃ'], 'ㅂ is soft, ㅍ is aspirated, ㅃ is tense.'),
      ASet(['ㅈ', 'ㅊ', 'ㅉ'], 'ㅈ is soft, ㅊ is aspirated, ㅉ is tense.'),
      ASet(['ㅅ', 'ㅆ'], 'ㅅ is a normal s; ㅆ is a stronger, tenser s.'),
      ASet(['ㅓ', 'ㅗ'], 'ㅓ (eo) is open like "uh"; ㅗ (o) is rounded like "oh".'),
      ASet(['ㅡ', 'ㅜ'], 'ㅡ (eu) keeps the lips flat; ㅜ (u) rounds the lips.'),
      ASet(['ㅐ', 'ㅔ'], 'ㅐ and ㅔ sound almost the same in modern Korean; learn them by spelling.'),
    ],
  );
}

final AScript kHangul = _hangul();

// ───────────────────────────── روسی (سیریلیک) ─────────────────────────────

AScript _cyrillic() {
  AChar c(String lower, String r, [String? w, String? wr, String? we, String? say]) {
    final up = lower.toUpperCase();
    return AChar('$up$lower', r, say: say ?? lower, w: w, wr: wr, we: we);
  }

  return AScript(
    id: 'cyrillic',
    lang: 'ru',
    emblem: 'Я',
    nameEn: 'Cyrillic (Russian)',
    nameFa: 'سیریلیک (روسی)',
    groups: [
      AGroup('Vowels', 'مصوت‌ها', [
        c('а', 'a', 'арбуз', 'arbuz', 'watermelon'),
        c('е', 'ye', 'еда', 'yeda', 'food'),
        c('ё', 'yo', 'ёж', 'yozh', 'hedgehog'),
        c('и', 'i', 'игра', 'igra', 'game'),
        c('о', 'o', 'окно', 'okno', 'window'),
        c('у', 'u', 'улица', 'ulitsa', 'street'),
        c('ы', 'y (ɨ)', 'мышь', 'mysh', 'mouse'),
        c('э', 'e', 'это', 'eto', 'this'),
        c('ю', 'yu', 'юг', 'yug', 'south'),
        c('я', 'ya', 'яблоко', 'yabloko', 'apple'),
      ]),
      AGroup('Consonants', 'همخوان‌ها', [
        c('б', 'b', 'бабушка', 'babushka', 'grandmother'),
        c('в', 'v', 'вода', 'voda', 'water'),
        c('г', 'g', 'газета', 'gazeta', 'newspaper'),
        c('д', 'd', 'дом', 'dom', 'house'),
        c('ж', 'zh', 'жук', 'zhuk', 'beetle'),
        c('з', 'z', 'зима', 'zima', 'winter'),
        c('й', 'y (short i)', 'йогурт', 'yogurt', 'yogurt'),
        c('к', 'k', 'кот', 'kot', 'cat'),
        c('л', 'l', 'лампа', 'lampa', 'lamp'),
        c('м', 'm', 'мама', 'mama', 'mom'),
        c('н', 'n', 'нос', 'nos', 'nose'),
        c('п', 'p', 'паспорт', 'pasport', 'passport'),
        c('р', 'r (rolled)', 'рыба', 'ryba', 'fish'),
        c('с', 's', 'сыр', 'syr', 'cheese'),
        c('т', 't', 'телефон', 'telefon', 'phone'),
        c('ф', 'f', 'фото', 'foto', 'photo'),
        c('х', 'kh', 'хлеб', 'khleb', 'bread'),
        c('ц', 'ts', 'цветок', 'tsvetok', 'flower'),
        c('ч', 'ch', 'чай', 'chay', 'tea'),
        c('ш', 'sh', 'шапка', 'shapka', 'hat'),
        c('щ', 'shch', 'щека', 'shcheka', 'cheek'),
      ]),
      AGroup('Signs (no sound)', 'نشانه‌ها (بدون صدا)', [
        c('ъ', 'hard sign', 'объект', 'obyekt', 'object', 'объект'),
        c('ь', 'soft sign', 'день', 'den', 'day', 'день'),
      ]),
    ],
    sets: const [
      ASet(['Ыы', 'Ии'], 'ы is a deep sound from the back of the mouth; и is a clear "ee".'),
      ASet(['Шш', 'Щщ'], 'ш is "sh"; щ is a longer, softer "shch".'),
      ASet(['Цц', 'Чч'], 'ц is "ts" (like in cats); ч is "ch" (like in church).'),
      ASet(['Бб', 'Вв'], 'б is "b" and в is "v": the shapes look similar, the sounds do not.'),
      ASet(['Ээ', 'Ее'], 'э is a plain "e"; е is "ye" and softens the consonant before it.'),
      ASet(['Хх', 'Кк'], 'х is a breathy "kh"; к is a hard "k".'),
    ],
  );
}

final AScript kCyrillic = _cyrillic();

// ───────────────────────────── هندی (دیوناگری) ─────────────────────────────

AScript _devanagari() {
  AChar c(String g, String r, [String? w, String? wr, String? we]) =>
      AChar(g, r, w: w, wr: wr, we: we);
  return AScript(
    id: 'devanagari',
    lang: 'hi',
    emblem: 'अ',
    nameEn: 'Devanagari (Hindi)',
    nameFa: 'دیوناگری (هندی)',
    groups: [
      AGroup('Vowels', 'مصوت‌ها', [
        c('अ', 'a', 'अनार', 'anaar', 'pomegranate'),
        c('आ', 'aa', 'आम', 'aam', 'mango'),
        c('इ', 'i', 'इमली', 'imli', 'tamarind'),
        c('ई', 'ee', 'ईंट', 'eent', 'brick'),
        c('उ', 'u', 'उल्लू', 'ullu', 'owl'),
        c('ऊ', 'oo', 'ऊन', 'oon', 'wool'),
        c('ऋ', 'ri', 'ऋषि', 'rishi', 'sage'),
        c('ए', 'e', 'एक', 'ek', 'one'),
        c('ऐ', 'ai', 'ऐनक', 'ainak', 'glasses'),
        c('ओ', 'o', 'ओस', 'os', 'dew'),
        c('औ', 'au', 'और', 'aur', 'and'),
      ]),
      AGroup('क ख ग घ ङ', 'क ख ग घ ङ', [
        c('क', 'ka', 'कमल', 'kamal', 'lotus'),
        c('ख', 'kha', 'खरगोश', 'khargosh', 'rabbit'),
        c('ग', 'ga', 'गाय', 'gaay', 'cow'),
        c('घ', 'gha', 'घर', 'ghar', 'house'),
        c('ङ', 'nga'),
      ]),
      AGroup('च छ ज झ ञ', 'च छ ज झ ञ', [
        c('च', 'cha', 'चाय', 'chaay', 'tea'),
        c('छ', 'chha', 'छाता', 'chhaata', 'umbrella'),
        c('ज', 'ja', 'जल', 'jal', 'water'),
        c('झ', 'jha', 'झंडा', 'jhanda', 'flag'),
        c('ञ', 'nya'),
      ]),
      AGroup('ट ठ ड ढ ण', 'ट ठ ड ढ ण', [
        c('ट', 'ṭa', 'टमाटर', 'tamaatar', 'tomato'),
        c('ठ', 'ṭha', 'ठंड', 'thand', 'cold'),
        c('ड', 'ḍa', 'डाक', 'daak', 'mail'),
        c('ढ', 'ḍha', 'ढोल', 'dhol', 'drum'),
        c('ण', 'ṇa'),
      ]),
      AGroup('त थ द ध न', 'त थ द ध न', [
        c('त', 'ta', 'तारा', 'taara', 'star'),
        c('थ', 'tha', 'थाली', 'thaali', 'plate'),
        c('द', 'da', 'दवा', 'dawa', 'medicine'),
        c('ध', 'dha', 'धन', 'dhan', 'wealth'),
        c('न', 'na', 'नल', 'nal', 'tap'),
      ]),
      AGroup('प फ ब भ म', 'प फ ब भ म', [
        c('प', 'pa', 'पानी', 'paani', 'water'),
        c('फ', 'pha', 'फल', 'phal', 'fruit'),
        c('ब', 'ba', 'बच्चा', 'bachcha', 'child'),
        c('भ', 'bha', 'भालू', 'bhaalu', 'bear'),
        c('म', 'ma', 'मछली', 'machhli', 'fish'),
      ]),
      AGroup('य र ल व', 'य र ल व', [
        c('य', 'ya', 'यात्रा', 'yaatra', 'journey'),
        c('र', 'ra', 'रात', 'raat', 'night'),
        c('ल', 'la', 'लाल', 'laal', 'red'),
        c('व', 'va', 'वन', 'van', 'forest'),
      ]),
      AGroup('श ष स ह', 'श ष स ह', [
        c('श', 'sha', 'शेर', 'sher', 'lion'),
        c('ष', 'ṣa'),
        c('स', 'sa', 'सूरज', 'sooraj', 'sun'),
        c('ह', 'ha', 'हाथ', 'haath', 'hand'),
      ]),
      AGroup('Vowel signs (matras)', 'نشانه‌های مصوت (ماترا)', [
        AChar('का', 'kaa', say: 'का', w: 'काम', wr: 'kaam', we: 'work'),
        AChar('कि', 'ki', say: 'कि', w: 'किताब', wr: 'kitaab', we: 'book'),
        AChar('की', 'kee', say: 'की', w: 'कीमत', wr: 'keemat', we: 'price'),
        AChar('कु', 'ku', say: 'कु', w: 'कुत्ता', wr: 'kutta', we: 'dog'),
        AChar('कू', 'koo', say: 'कू', w: 'कूदना', wr: 'koodna', we: 'to jump'),
        AChar('के', 'ke', say: 'के', w: 'केला', wr: 'kela', we: 'banana'),
        AChar('कै', 'kai', say: 'कै', w: 'कैसा', wr: 'kaisa', we: 'how'),
        AChar('को', 'ko', say: 'को', w: 'कोट', wr: 'kot', we: 'coat'),
        AChar('कौ', 'kau', say: 'कौ', w: 'कौआ', wr: 'kauaa', we: 'crow'),
      ]),
      AGroup('Nasal, halant & nukta', 'نشانه‌های دیگر', [
        AChar('कं', 'kan (anusvara)', say: 'कं', w: 'कंघी', wr: 'kanghi', we: 'comb'),
        AChar('कँ', 'kã (chandrabindu)', say: 'कँ', w: 'आँख', wr: 'aankh', we: 'eye'),
        AChar('क्', 'k (halant)', say: 'क्', w: 'पक्का', wr: 'pakka', we: 'sure'),
        AChar('क़', 'qa (nukta)', say: 'क़', w: 'क़लम', wr: 'qalam', we: 'pen'),
        AChar('ज़', 'za (nukta)', say: 'ज़', w: 'ज़ू', wr: 'zoo', we: 'zoo'),
      ]),
    ],
    sets: const [
      ASet(['क', 'ख'], 'क is plain "k"; ख adds a puff of air (like "kh" in "inkhorn").'),
      ASet(['ग', 'घ'], 'ग is plain "g"; घ is "g" with a breathy release.'),
      ASet(['च', 'छ'], 'च is "ch"; छ is "ch" with a puff of air.'),
      ASet(['ज', 'झ'], 'ज is "j"; झ is "j" with a breathy release.'),
      ASet(['त', 'थ', 'ट', 'ठ'], 'त/थ are dental (tongue on the teeth); ट/ठ are retroflex (tongue curled back).'),
      ASet(['द', 'ध', 'ड', 'ढ'], 'द/ध are dental; ड/ढ are retroflex. ध and ढ are breathy.'),
      ASet(['प', 'फ'], 'प is plain "p"; फ is "p" with a puff of air (not "f").'),
      ASet(['ब', 'भ'], 'ब is plain "b"; भ is "b" with a breathy release.'),
      ASet(['श', 'ष', 'स'], 'श and ष are both "sh"-like; स is a plain "s".'),
      ASet(['कि', 'की'], 'ि is short "i" and ी is long "ee". The short ि is written before the letter but read after it.'),
      ASet(['कु', 'कू'], 'ु is short "u" and ू is long "oo"; both hang below the letter.'),
      ASet(['के', 'कै'], 'े is "e" and ै is "ai"; ै has two strokes above.'),
      ASet(['को', 'कौ'], 'ो is "o" and ौ is "au"; ौ has two strokes above.'),
    ],
  );
}

final AScript kDevanagari = _devanagari();

// ───────────────────────────── عربی ─────────────────────────────

AScript _arabic() {
  const fatha = '\u064E';
  AChar c(String g, String r, String w, String wr, String we, {String? say}) =>
      AChar(g, r, say: say ?? '$g$fatha', w: w, wr: wr, we: we);
  return AScript(
    id: 'arabic',
    lang: 'ar',
    emblem: 'ع',
    nameEn: 'Arabic alphabet',
    nameFa: 'الفبای عربی',
    groups: [
      AGroup('ا – خ', 'ا – خ', [
        c('ا', 'ā / a', 'أسد', 'asad', 'lion', say: 'أَ'),
        c('ب', 'b', 'بيت', 'bayt', 'house'),
        c('ت', 't', 'تفاح', 'tuffāḥ', 'apples'),
        c('ث', 'th', 'ثوب', 'thawb', 'garment'),
        c('ج', 'j', 'جمل', 'jamal', 'camel'),
        c('ح', 'ḥ', 'حليب', 'ḥalīb', 'milk'),
        c('خ', 'kh', 'خبز', 'khubz', 'bread'),
      ]),
      AGroup('د – ص', 'د – ص', [
        c('د', 'd', 'دجاج', 'dajāj', 'chicken'),
        c('ذ', 'dh', 'ذهب', 'dhahab', 'gold'),
        c('ر', 'r', 'رجل', 'rajul', 'man'),
        c('ز', 'z', 'زهرة', 'zahra', 'flower'),
        c('س', 's', 'سمك', 'samak', 'fish'),
        c('ش', 'sh', 'شمس', 'shams', 'sun'),
        c('ص', 'ṣ', 'صباح', 'ṣabāḥ', 'morning'),
      ]),
      AGroup('ض – ك', 'ض – ك', [
        c('ض', 'ḍ', 'ضوء', 'ḍawʾ', 'light'),
        c('ط', 'ṭ', 'طالب', 'ṭālib', 'student'),
        c('ظ', 'ẓ', 'ظل', 'ẓill', 'shadow'),
        c('ع', 'ʿ', 'عين', 'ʿayn', 'eye'),
        c('غ', 'gh', 'غرفة', 'ghurfa', 'room'),
        c('ف', 'f', 'فيل', 'fīl', 'elephant'),
        c('ق', 'q', 'قمر', 'qamar', 'moon'),
        c('ك', 'k', 'كتاب', 'kitāb', 'book'),
      ]),
      AGroup('ل – ي', 'ل – ي', [
        c('ل', 'l', 'ليمون', 'laymūn', 'lemon'),
        c('م', 'm', 'ماء', 'māʾ', 'water'),
        c('ن', 'n', 'نور', 'nūr', 'light'),
        c('ه', 'h', 'هلال', 'hilāl', 'crescent'),
        c('و', 'w', 'ولد', 'walad', 'boy'),
        c('ي', 'y', 'يد', 'yad', 'hand'),
      ]),
      AGroup('Short vowel marks', 'حرکات (علامت‌های مصوت کوتاه)', [
        AChar('بَ', 'a (fatha)', say: 'بَ', w: 'كَتَبَ', wr: 'kataba', we: 'he wrote'),
        AChar('بِ', 'i (kasra)', say: 'بِ', w: 'بِنْت', wr: 'bint', we: 'girl'),
        AChar('بُ', 'u (damma)', say: 'بُ', w: 'كُتُب', wr: 'kutub', we: 'books'),
        AChar('بّ', 'doubled (shadda)', say: 'بّ', w: 'مُدَرِّس', wr: 'mudarris', we: 'teacher'),
        AChar('بْ', 'no vowel (sukun)', say: 'بْ', w: 'مَكْتَب', wr: 'maktab', we: 'office'),
      ]),
      AGroup('Tanwin (noun endings)', 'تنوین', [
        AChar('بً', 'an (tanwin fatha)', say: 'بً', w: 'شُكْرًا', wr: 'shukran', we: 'thank you'),
        AChar('بٍ', 'in (tanwin kasra)', say: 'بٍ', w: 'كِتَابٍ', wr: 'kitābin', we: 'a book (of)'),
        AChar('بٌ', 'un (tanwin damma)', say: 'بٌ', w: 'كِتَابٌ', wr: 'kitābun', we: 'a book'),
      ]),
      AGroup('Long vowels', 'مصوت‌های بلند', [
        AChar('بَا', 'aa (long a)', say: 'بَا', w: 'بَاب', wr: 'bāb', we: 'door'),
        AChar('بِي', 'ii (long i)', say: 'بِي', w: 'كَبِير', wr: 'kabīr', we: 'big'),
        AChar('بُو', 'uu (long u)', say: 'بُو', w: 'نُور', wr: 'nūr', we: 'light'),
      ]),
    ],
    sets: const [
      ASet(['س', 'ص'], 'س is a light "s"; ص is a heavy, deeper "s" (tongue pulled back).'),
      ASet(['ت', 'ط'], 'ت is a light "t"; ط is a heavy, emphatic "t".'),
      ASet(['د', 'ض'], 'د is a light "d"; ض is a heavy, emphatic "d".'),
      ASet(['ذ', 'ز', 'ظ'], 'ذ is soft "th" (this); ز is "z"; ظ is a heavy "th/z".'),
      ASet(['ح', 'ه', 'خ'], 'ح is a deep breathy h; ه is a light "h"; خ is a rough "kh".'),
      ASet(['ق', 'ك'], 'ق is "k" from the back of the throat; ك is a normal "k".'),
      ASet(['غ', 'ع'], 'غ is a gargled "gh"; ع is a deep throat sound.'),
      ASet(['بَ', 'بِ', 'بُ'], 'Fatha ـَ is "a", kasra ـِ is "i", damma ـُ is "u". The mark sits above or below the letter.'),
      ASet(['بَا', 'بِي', 'بُو'], 'Short vowel + ا / ي / و becomes a long vowel: hold it about twice as long.'),
    ],
  );
}

final AScript kArabic = _arabic();

// ───────────────────────────── فارسی ─────────────────────────────

AScript _persian() {
  const fatha = 'َ';
  AChar c(String g, String r, String w, String wr, String we, {String? say}) =>
      AChar(g, r, say: say ?? '$g$fatha', w: w, wr: wr, we: we);
  return AScript(
    id: 'persian',
    lang: 'fa',
    emblem: 'پ',
    nameEn: 'Persian alphabet',
    nameFa: 'الفبای فارسی',
    groups: [
      AGroup('ا – ث', 'ا – ث', [
        c('ا', 'ā / a', 'اسب', 'asb', 'horse', say: 'آ'),
        c('ب', 'b', 'بال', 'bāl', 'wing'),
        c('پ', 'p', 'پدر', 'pedar', 'father'),
        c('ت', 't', 'توپ', 'tup', 'ball'),
        c('ث', 's', 'ثروت', 'servat', 'wealth'),
      ]),
      AGroup('ج – ز', 'ج – ز', [
        c('ج', 'j', 'جوراب', 'jurāb', 'sock'),
        c('چ', 'ch', 'چای', 'chāy', 'tea'),
        c('ح', 'h', 'حلوا', 'halvā', 'halva'),
        c('خ', 'kh', 'خانه', 'khāne', 'house'),
        c('د', 'd', 'دست', 'dast', 'hand'),
        c('ذ', 'z', 'ذرت', 'zorrat', 'corn'),
        c('ر', 'r', 'روز', 'ruz', 'day'),
        c('ز', 'z', 'زمین', 'zamin', 'earth'),
      ]),
      AGroup('ژ – ظ', 'ژ – ظ', [
        c('ژ', 'zh', 'ژاکت', 'zhākat', 'jacket'),
        c('س', 's', 'سیب', 'sib', 'apple'),
        c('ش', 'sh', 'شیر', 'shir', 'milk'),
        c('ص', 's', 'صبح', 'sobh', 'morning'),
        c('ض', 'z', 'ضرب', 'zarb', 'multiplication'),
        c('ط', 't', 'طلا', 'talā', 'gold'),
        c('ظ', 'z', 'ظرف', 'zarf', 'dish'),
      ]),
      AGroup('ع – ی', 'ع – ی', [
        c('ع', 'ʿ', 'عسل', 'asal', 'honey'),
        c('غ', 'gh', 'غذا', 'ghazā', 'food'),
        c('ف', 'f', 'فیل', 'fil', 'elephant'),
        c('ق', 'gh / q', 'قلم', 'ghalam', 'pen'),
        c('ک', 'k', 'کتاب', 'ketāb', 'book'),
        c('گ', 'g', 'گل', 'gol', 'flower'),
        c('ل', 'l', 'لیمو', 'limu', 'lemon'),
        c('م', 'm', 'ماه', 'māh', 'moon'),
        c('ن', 'n', 'نان', 'nān', 'bread'),
        c('و', 'v / u', 'ورزش', 'varzesh', 'sport'),
        c('ه', 'h', 'هوا', 'havā', 'air'),
        c('ی', 'y / i', 'یخ', 'yakh', 'ice'),
      ]),
      AGroup('Vowel marks', 'حرکات (علامت‌های مصوت)', [
        AChar('بَ', 'a (zabar)', say: 'بَ', w: 'سَر', wr: 'sar', we: 'head'),
        AChar('بِ', 'e (zir)', say: 'بِ', w: 'دِل', wr: 'del', we: 'heart'),
        AChar('بُ', 'o (pish)', say: 'بُ', w: 'گُل', wr: 'gol', we: 'flower'),
        AChar('بّ', 'doubled (tashdid)', say: 'بّ', w: 'مُدَرِّس', wr: 'modarres', we: 'teacher'),
        AChar('بْ', 'no vowel (sokun)', say: 'بْ', w: 'دَرْس', wr: 'dars', we: 'lesson'),
        AChar('بً', 'an (tanvin)', say: 'بً', w: 'مَثَلاً', wr: 'masalan', we: 'for example'),
      ]),
      AGroup('Vowels at the start', 'مصوت‌های ابتدای کلمه', [
        AChar('اَ', 'a (alef + zabar)', say: 'اَ', w: 'اَرزان', wr: 'arzān', we: 'cheap'),
        AChar('اِ', 'e (alef + zir)', say: 'اِ', w: 'اِمروز', wr: 'emruz', we: 'today'),
        AChar('اُ', 'o (alef + pish)', say: 'اُ', w: 'اُردک', wr: 'ordak', we: 'duck'),
      ]),
    ],
    sets: const [
      ASet(['ز', 'ذ', 'ض', 'ظ'], 'All four sound like "z" in Persian; only the spelling of each word tells them apart.'),
      ASet(['س', 'ص', 'ث'], 'All three sound like "s" in Persian; they differ only in spelling.'),
      ASet(['ت', 'ط'], 'Both sound like "t" in Persian; ط appears mostly in words from Arabic.'),
      ASet(['ح', 'ه'], 'Both sound like a light "h" in Persian; ح is written in Arabic loanwords.'),
      ASet(['غ', 'ق'], 'Both are a throaty "gh" in Persian (like a soft gargle).'),
      ASet(['ک', 'گ'], 'ک is "k"; گ is "g" — the extra stroke on top makes the difference.'),
      ASet(['ج', 'چ'], 'ج is "j" (as in "jam"); چ has three dots and is "ch" (as in "chin").'),
      ASet(['بَ', 'بِ', 'بُ'], 'Same letter, three vowels: zabar ـَ is "a", zir ـِ is "e", pish ـُ is "o". The mark sits above or below the letter.'),
      ASet(['بْ', 'بّ'], 'Sokun ـْ means no vowel at all; tashdid ـّ doubles the consonant.'),
    ],
  );
}

final AScript kPersian = _persian();

// ───────────────────────────── چینی (هانزی) ─────────────────────────────
// خطِ چینی الفبا ندارد؛ مثل ژاپنی/کره‌ای اینجا هم «خودِ کاراکتر» روی کارت است و
// پین‌یین (با آهنگ) زیرش نوشته می‌شود. کاراکترهای پایه و پرکاربرد را از ساده‌ها شروع می‌کنیم.
// نکته: r (پین‌یین) برای هر کاراکتر یکتاست تا در آزمون دو گزینه‌ی یکسان نیایند.

AScript _hanzi() {
  AChar c(String g, String r, String w, String wr, String we) =>
      AChar(g, r, w: w, wr: wr, we: we);
  return AScript(
    id: 'hanzi',
    lang: 'zh',
    emblem: '汉',
    nameEn: 'Hanzi (Mandarin Chinese)',
    nameFa: 'هانزی (چینی ماندارین)',
    introFa: const [
      ('از کجا شروع کنم؟',
          'چینی «الفبا» نداره. یعنی حرفی مثل A، B، C نداره که کنار هم بچینی و کلمه بسازی.\nبه‌جاش، هر کاراکتر (هانزی) خودش یه معنی داره. مثلاً 人 یعنی «آدم» و 水 یعنی «آب».\nپس یه کاراکتر = یه کلمه (یا بخشی از یه کلمه). دنبال صامت و مصوت جدا نگرد؛ وجود نداره.'),
      ('تلفظ رو از کجا بخونم؟',
          'زیر هر کاراکتر، پین‌یین نوشته شده: تلفظ همون کاراکتر با حروف انگلیسی، به‌علاوه‌ی علامت آهنگ (ā á ǎ à). این علامت‌ها نشون می‌دن صدا رو چطور بالا/پایین ببری.\nهر کاراکتر رو همراه با پین‌یینش حفظ کن، نه تنها.'),
      ('با چی شروع کنم؟',
          'از ساده‌ترین‌ها: اعداد و کلمه‌های طبیعت.\nکاراکترها اینجا بر اساس موضوع دسته‌بندی شدن (مثلاً همه‌ی اعداد با هم)، نه به ترتیب الفبا.'),
      ('صدای درست چینی رو چطور یاد بگیرم؟',
          'برای صداها (مثل تفاوت b و p، یا j و q و x) و آهنگ‌ها، برگرد به مسیرِ چینی تو همین کارتِ «الفبا، خط و تلفظ»: قدم‌های ۳ تا ۵. اونجا با گوش دادن و تکرار یاد می‌گیری.'),
    ],
    introEn: const [
      ('Where do I start?',
          'Chinese has no alphabet — no letters like A, B, C that you combine to make words.\nInstead, each character (hanzi) has its own meaning. For example, 人 means "person" and 水 means "water."\nSo one character = one word (or part of a word). Don\'t look for separate consonants and vowels; they don\'t exist.'),
      ('How do I read the pronunciation?',
          'Under each character you\'ll see pinyin: its pronunciation in Latin letters, plus a tone mark (ā á ǎ à). These marks show how your voice should rise or fall.\nLearn each character together with its pinyin, not on its own.'),
      ('What should I start with?',
          'Start with the simplest ones: numbers and nature words.\nCharacters here are grouped by topic (e.g. all numbers together), not in alphabetical order.'),
      ('How do I learn the actual Chinese sounds?',
          'For sounds (like the difference between b and p, or j/q/x) and tones, go back to the Chinese path in this same "Script & Sounds" card: steps 3 to 5. You learn by listening and repeating.'),
    ],
    groups: [
      AGroup('Numbers', 'اعداد', [
        c('一', 'yī', '第一', 'dì yī', 'first'),
        c('二', 'èr', '二月', 'èr yuè', 'February'),
        c('三', 'sān', '三月', 'sān yuè', 'March'),
        c('四', 'sì', '四月', 'sì yuè', 'April'),
        c('五', 'wǔ', '五月', 'wǔ yuè', 'May'),
        c('六', 'liù', '六月', 'liù yuè', 'June'),
        c('七', 'qī', '七月', 'qī yuè', 'July'),
        c('八', 'bā', '八月', 'bā yuè', 'August'),
        c('九', 'jiǔ', '九月', 'jiǔ yuè', 'September'),
        c('十', 'shí', '十月', 'shí yuè', 'October'),
      ]),
      AGroup('Nature', 'طبیعت', [
        c('日', 'rì', '日本', 'Rìběn', 'Japan'),
        c('月', 'yuè', '月亮', 'yuèliang', 'moon'),
        c('山', 'shān', '火山', 'huǒshān', 'volcano'),
        c('水', 'shuǐ', '水果', 'shuǐguǒ', 'fruit'),
        c('火', 'huǒ', '火车', 'huǒchē', 'train'),
        c('木', 'mù', '木头', 'mùtou', 'wood'),
        c('土', 'tǔ', '土豆', 'tǔdòu', 'potato'),
        c('雨', 'yǔ', '雨伞', 'yǔsǎn', 'umbrella'),
        c('天', 'tiān', '今天', 'jīntiān', 'today'),
      ]),
      AGroup('People', 'آدم‌ها', [
        c('人', 'rén', '好人', 'hǎorén', 'good person'),
        c('女', 'nǚ', '女儿', 'nǚ\'ér', 'daughter'),
        c('男', 'nán', '男人', 'nánrén', 'man'),
        c('子', 'zǐ', '儿子', 'érzi', 'son'),
        c('爸', 'bà', '爸爸', 'bàba', 'dad'),
        c('姐', 'jiě', '姐姐', 'jiějie', 'older sister'),
        c('友', 'yǒu', '朋友', 'péngyou', 'friend'),
        c('老', 'lǎo', '老师', 'lǎoshī', 'teacher'),
      ]),
      AGroup('Body', 'بدن', [
        c('口', 'kǒu', '门口', 'ménkǒu', 'doorway'),
        c('手', 'shǒu', '手机', 'shǒujī', 'phone'),
        c('心', 'xīn', '开心', 'kāixīn', 'happy'),
        c('耳', 'ěr', '耳朵', 'ěrduo', 'ear'),
        c('头', 'tóu', '头发', 'tóufa', 'hair'),
        c('眼', 'yǎn', '眼睛', 'yǎnjing', 'eye'),
      ]),
      AGroup('Size & direction', 'اندازه و جهت', [
        c('大', 'dà', '大学', 'dàxué', 'university'),
        c('小', 'xiǎo', '小猫', 'xiǎomāo', 'kitten'),
        c('上', 'shàng', '上午', 'shàngwǔ', 'morning'),
        c('下', 'xià', '下午', 'xiàwǔ', 'afternoon'),
        c('中', 'zhōng', '中国', 'Zhōngguó', 'China'),
        c('左', 'zuǒ', '左手', 'zuǒshǒu', 'left hand'),
        c('右', 'yòu', '右手', 'yòushǒu', 'right hand'),
        c('多', 'duō', '很多', 'hěn duō', 'many'),
        c('少', 'shǎo', '多少', 'duōshao', 'how many'),
      ]),
      AGroup('Basics', 'پایه‌ای‌ها', [
        c('我', 'wǒ', '我们', 'wǒmen', 'we'),
        c('你', 'nǐ', '你好', 'nǐ hǎo', 'hello'),
        c('他', 'tā', '他们', 'tāmen', 'they'),
        c('好', 'hǎo', '很好', 'hěn hǎo', 'very good'),
        c('不', 'bù', '不好', 'bù hǎo', 'not good'),
        c('是', 'shì', '不是', 'bú shì', 'is not'),
        c('有', 'yǒu\u200b', '没有', 'méiyǒu', 'do not have'),
        c('爱', 'ài', '我爱你', 'wǒ ài nǐ', 'I love you'),
      ]),
      AGroup('Actions', 'کارها', [
        c('吃', 'chī', '吃饭', 'chī fàn', 'eat a meal'),
        c('喝', 'hē', '喝水', 'hē shuǐ', 'drink water'),
        c('看', 'kàn', '看书', 'kàn shū', 'read a book'),
        c('去', 'qù', '回去', 'huíqù', 'go back'),
        c('来', 'lái', '出来', 'chūlái', 'come out'),
        c('说', 'shuō', '说话', 'shuōhuà', 'talk'),
        c('学', 'xué', '学校', 'xuéxiào', 'school'),
      ]),
      AGroup('Tones (ma)', 'آهنگ‌ها (ma)', [
        c('妈', 'mā', '妈妈', 'māma', 'mom'),
        c('麻', 'má', '麻烦', 'máfan', 'trouble'),
        c('马', 'mǎ', '马上', 'mǎshàng', 'right away'),
        c('骂', 'mà', '骂人', 'mà rén', 'to swear at someone'),
        c('吗', 'ma', '你好吗', 'nǐ hǎo ma', 'how are you?'),
      ]),
    ],
    sets: const [
      ASet(['日', '月'], '日 (rì) is the sun/day and is almost square; 月 (yuè) is the moon and is taller and narrower.'),
      ASet(['大', '小'], '大 (dà) is big: arms stretched wide; 小 (xiǎo) is small: the strokes tuck in.'),
      ASet(['上', '下'], '上 (shàng) has the short line above; 下 (xià) has it below.'),
      ASet(['左', '右'], '左 (zuǒ) ends with 工 (work); 右 (yòu) ends with 口 (mouth).'),
      ASet(['木', '水', '火'], '木 (mù), 水 (shuǐ) and 火 (huǒ) look like a tree, flowing water and flames.'),
      ASet(['十', '是', '四'], 'shí (十), shì (是) and sì (四) are close: listen for "sh" vs "s" and the tone.'),
      ASet(['二', '三'], '二 has two lines and 三 has three: èr vs sān.'),
      ASet(['他', '你', '我'], '他 (tā), 你 (nǐ) and 我 (wǒ): the left part 亻 means a person.'),
      ASet(['女', '子', '好'], '女 (woman) + 子 (child) together make 好 (hǎo): good.'),
      ASet(['口', '耳', '眼'], '口 (kǒu) mouth, 耳 (ěr) ear, 眼 (yǎn) eye: body parts that are easy to mix up.'),
      ASet(['妈', '麻', '马', '骂'], 'Same syllable "ma", four tones: 妈 mā high and flat, 麻 má rising, 马 mǎ dipping, 骂 mà sharp falling.'),
      ASet(['马', '吗'], '马 (mǎ) has a 3rd-tone mark and means horse; 吗 (ma) has no mark: a light question particle.'),
    ],
  );
}

final AScript kHanzi = _hanzi();

final List<AScript> kAlphabetScripts = [
  kHiragana,
  kKatakana,
  kHangul,
  kCyrillic,
  kDevanagari,
  kArabic,
  kPersian,
  kHanzi,
];
