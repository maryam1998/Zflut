// 🔤 داده‌ی درس‌های الفبا/خط: هیراگانا، کاتاکانا، هانگول، سیریلیک، دیواناگری، عربی، فارسی، پین‌یین (چینی).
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

  const AScript({
    required this.id,
    required this.lang,
    required this.emblem,
    required this.nameEn,
    required this.nameFa,
    required this.groups,
    required this.sets,
  });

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
    ],
    sets: const [
      ASet(['س', 'ص'], 'س is a light "s"; ص is a heavy, deeper "s" (tongue pulled back).'),
      ASet(['ت', 'ط'], 'ت is a light "t"; ط is a heavy, emphatic "t".'),
      ASet(['د', 'ض'], 'د is a light "d"; ض is a heavy, emphatic "d".'),
      ASet(['ذ', 'ز', 'ظ'], 'ذ is soft "th" (this); ز is "z"; ظ is a heavy "th/z".'),
      ASet(['ح', 'ه', 'خ'], 'ح is a deep breathy h; ه is a light "h"; خ is a rough "kh".'),
      ASet(['ق', 'ك'], 'ق is "k" from the back of the throat; ك is a normal "k".'),
      ASet(['غ', 'ع'], 'غ is a gargled "gh"; ع is a deep throat sound.'),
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
    ],
    sets: const [
      ASet(['ز', 'ذ', 'ض', 'ظ'], 'All four sound like "z" in Persian; only the spelling of each word tells them apart.'),
      ASet(['س', 'ص', 'ث'], 'All three sound like "s" in Persian; they differ only in spelling.'),
      ASet(['ت', 'ط'], 'Both sound like "t" in Persian; ط appears mostly in words from Arabic.'),
      ASet(['ح', 'ه'], 'Both sound like a light "h" in Persian; ح is written in Arabic loanwords.'),
      ASet(['غ', 'ق'], 'Both are a throaty "gh" in Persian (like a soft gargle).'),
      ASet(['ک', 'گ'], 'ک is "k"; گ is "g" — the extra stroke on top makes the difference.'),
      ASet(['ج', 'چ'], 'ج is "j" (as in "jam"); چ has three dots and is "ch" (as in "chin").'),
    ],
  );
}

final AScript kPersian = _persian();

// ───────────────────────────── چینی (پین‌یین) ─────────────────────────────

AScript _pinyin() {
  // g = پین‌یین، say = یک هانزیِ نمونه با همان صدا تا TTS چینی درست بخواند
  AChar c(String g, String r, String say, String w, String wr, String we) =>
      AChar(g, r, say: say, w: w, wr: wr, we: we);
  return AScript(
    id: 'pinyin',
    lang: 'zh',
    emblem: '拼',
    nameEn: 'Pinyin (Chinese)',
    nameFa: 'پین‌یین (چینی)',
    groups: [
      AGroup('Initials: b p m f', 'همخوان‌ها: b p m f', [
        c('b', 'p in "spin"', '波', '爸爸', 'bàba', 'dad'),
        c('p', 'p in "pot" (puff)', '坡', '苹果', 'píngguǒ', 'apple'),
        c('m', 'm', '摸', '妈妈', 'māma', 'mom'),
        c('f', 'f', '佛', '飞机', 'fēijī', 'plane'),
      ]),
      AGroup('Initials: d t n l', 'همخوان‌ها: d t n l', [
        c('d', 't in "stop"', '得', '弟弟', 'dìdi', 'younger brother'),
        c('t', 't in "top" (puff)', '特', '兔子', 'tùzi', 'rabbit'),
        c('n', 'n', '讷', '牛奶', 'niúnǎi', 'milk'),
        c('l', 'l', '勒', '老师', 'lǎoshī', 'teacher'),
      ]),
      AGroup('Initials: g k h', 'همخوان‌ها: g k h', [
        c('g', 'k in "sky"', '哥', '狗', 'gǒu', 'dog'),
        c('k', 'k in "kite" (puff)', '科', '咖啡', 'kāfēi', 'coffee'),
        c('h', 'h (raspy)', '喝', '花', 'huā', 'flower'),
      ]),
      AGroup('Initials: j q x', 'همخوان‌ها: j q x', [
        c('j', 'j (tongue flat)', '基', '鸡', 'jī', 'chicken'),
        c('q', 'ch (puff)', '七', '汽车', 'qìchē', 'car'),
        c('x', 'sh (tongue flat)', '希', '西瓜', 'xīguā', 'watermelon'),
      ]),
      AGroup('Initials: zh ch sh r', 'همخوان‌ها: zh ch sh r', [
        c('zh', 'j (tongue curled)', '知', '猪', 'zhū', 'pig'),
        c('ch', 'ch (tongue curled)', '吃', '茶', 'chá', 'tea'),
        c('sh', 'sh (tongue curled)', '诗', '书', 'shū', 'book'),
        c('r', 'r / zh', '日', '人', 'rén', 'person'),
      ]),
      AGroup('Initials: z c s', 'همخوان‌ها: z c s', [
        c('z', 'dz', '资', '早饭', 'zǎofàn', 'breakfast'),
        c('c', 'ts (puff)', '雌', '草', 'cǎo', 'grass'),
        c('s', 's', '思', '四', 'sì', 'four'),
      ]),
      AGroup('Finals: a o e i u ü', 'مصوت‌ها: a o e i u ü', [
        c('a', 'ah', '啊', '阿姨', 'āyí', 'aunt'),
        c('o', 'aw', '哦', '婆婆', 'pópo', 'grandma'),
        c('e', 'uh', '鹅', '鹅', 'é', 'goose'),
        c('i', 'ee', '衣', '一', 'yī', 'one'),
        c('u', 'oo', '乌', '五', 'wǔ', 'five'),
        c('ü', 'ew (rounded lips)', '迂', '鱼', 'yú', 'fish'),
      ]),
      AGroup('Finals: ai ei ao ou', 'مصوت‌های ترکیبی: ai ei ao ou', [
        c('ai', 'eye', '哀', '爱', 'ài', 'love'),
        c('ei', 'ay', '诶', '黑', 'hēi', 'black'),
        c('ao', 'ow', '熬', '好', 'hǎo', 'good'),
        c('ou', 'oh', '欧', '手', 'shǒu', 'hand'),
      ]),
      AGroup('Finals: an en ang eng ong', 'مصوت‌های بینی: an en ang eng ong', [
        c('an', 'ahn', '安', '山', 'shān', 'mountain'),
        c('en', 'un', '恩', '门', 'mén', 'door'),
        c('ang', 'ahng', '昂', '汤', 'tāng', 'soup'),
        c('eng', 'ung', '风', '风', 'fēng', 'wind'),
        c('ong', 'oong', '东', '红', 'hóng', 'red'),
      ]),
      AGroup('Tones (ma)', 'آهنگ‌ها (ma)', [
        c('mā', '1st tone: high, flat', '妈', '妈妈', 'māma', 'mom'),
        c('má', '2nd tone: rising', '麻', '麻', 'má', 'hemp'),
        c('mǎ', '3rd tone: dip, then up', '马', '马', 'mǎ', 'horse'),
        c('mà', '4th tone: sharp falling', '骂', '骂', 'mà', 'to scold'),
      ]),
    ],
    sets: const [
      ASet(['b', 'p'], 'b is unaspirated (like "p" in spin); p has a strong puff of air.'),
      ASet(['d', 't'], 'd is unaspirated (like "t" in stop); t has a strong puff of air.'),
      ASet(['g', 'k'], 'g is unaspirated (like "k" in sky); k has a strong puff of air.'),
      ASet(['j', 'q', 'x'], 'j, q, x are made with a flat tongue near the teeth; q has a puff of air.'),
      ASet(['zh', 'ch', 'sh'], 'zh, ch, sh curl the tongue back; ch has a puff of air.'),
      ASet(['z', 'c', 's'], 'z, c, s keep the tongue flat; c has a puff of air.'),
      ASet(['zh', 'z'], 'zh curls the tongue back; z keeps it flat behind the teeth.'),
      ASet(['u', 'ü'], 'u is "oo"; ü is "ee" said with rounded lips.'),
      ASet(['an', 'ang'], 'an ends with "n" (tongue up); ang ends with "ng" (mouth open).'),
      ASet(['en', 'eng'], 'en ends with "n" (tongue up); eng ends with "ng" (back of tongue).'),
      ASet(['mā', 'má', 'mǎ', 'mà'], 'Same syllable, different pitch: flat, rising, dipping, falling.'),
    ],
  );
}

final AScript kPinyin = _pinyin();

final List<AScript> kAlphabetScripts = [
  kHiragana,
  kKatakana,
  kHangul,
  kCyrillic,
  kDevanagari,
  kArabic,
  kPersian,
  kPinyin,
];
