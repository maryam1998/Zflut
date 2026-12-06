// 🧭 مسیرِ «ژاپنی از صفر» (۶ قدم) و «اسپانیایی از صفر» (۵ قدم) دقیقاً طبق فایل‌های متنی‌ی درس.
// هر قدم: «چرا این قدم؟» ← «چه چیزهایی یاد می‌گیری» (جدول) ← «نکتهٔ مهم» ← «کاری که باید بکنی» ← تمرین.
// جدولِ نشانه‌ها (PBlock.table با ref: 'sign') ستون‌ها: نشانه | صدا | مثال (لمس = شنیدن) | معنی.
// قراردادِ ردیف: tipFa/tipEn = «مثال|خوانشِ مثال|معنیِ مثال|صدا (اختیاری)».
import 'start_path_model.dart';

PBlock _t(String hf, String he, String bf, String be) =>
    PBlock.text(hf, he, bf, be);

PBlock _a(String hf, String he, List<PItem> items,
        {String bf = '', String be = ''}) =>
    PBlock.audio(hf, he, items, bodyFa: bf, bodyEn: be);

PBlock _signs(String hf, String he, List<PItem> items) =>
    PBlock.table(hf, he, items, ref: 'sign');

// ───────────────────────── ژاپنی: ردیف‌های هجا ─────────────────────────
// «نشانه|صدا|مثال|خوانشِ مثال|معنی (فارسی)|معنی (انگلیسی)»
PItem _kana(String row) {
  final p = row.split('|');
  return PItem(p[0], p[1], '', '', '${p[2]}|${p[3]}|${p[4]}|',
      '${p[2]}|${p[3]}|${p[5]}|');
}

const List<String> _hira1 = [
  'あ|a|あめ|ame|باران|rain', 'い|i|いぬ|inu|سگ|dog', 'う|u|うみ|umi|دریا|sea',
  'え|e|えき|eki|ایستگاه|station', 'お|o|おちゃ|ocha|چای|tea',
  'か|ka|かさ|kasa|چتر|umbrella', 'き|ki|き|ki|درخت|tree',
  'く|ku|くも|kumo|ابر|cloud', 'け|ke|けむり|kemuri|دود|smoke',
  'こ|ko|こえ|koe|صدا|voice', 'さ|sa|さかな|sakana|ماهی|fish',
  'し|shi|しお|shio|نمک|salt', 'す|su|すし|sushi|سوشی|sushi',
  'せ|se|せかい|sekai|دنیا|world', 'そ|so|そら|sora|آسمان|sky',
  'た|ta|たまご|tamago|تخم‌مرغ|egg', 'ち|chi|ちず|chizu|نقشه|map',
  'つ|tsu|つき|tsuki|ماه|moon', 'て|te|て|te|دست|hand',
  'と|to|とり|tori|پرنده|bird', 'な|na|なつ|natsu|تابستان|summer',
  'に|ni|にく|niku|گوشت|meat', 'ぬ|nu|ぬの|nuno|پارچه|cloth',
  'ね|ne|ねこ|neko|گربه|cat', 'の|no|のみもの|nomimono|نوشیدنی|drink',
];

const List<String> _hira2 = [
  'は|ha|はな|hana|گل|flower', 'ひ|hi|ひと|hito|آدم|person',
  'ふ|fu|ふね|fune|کشتی|ship', 'へ|he|へや|heya|اتاق|room',
  'ほ|ho|ほし|hoshi|ستاره|star', 'ま|ma|まど|mado|پنجره|window',
  'み|mi|みず|mizu|آب|water', 'む|mu|むし|mushi|حشره|insect',
  'め|me|め|me|چشم|eye', 'も|mo|もり|mori|جنگل|forest',
  'や|ya|やま|yama|کوه|mountain', 'ゆ|yu|ゆき|yuki|برف|snow',
  'よ|yo|よる|yoru|شب|night', 'ら|ra|らくだ|rakuda|شتر|camel',
  'り|ri|りんご|ringo|سیب|apple', 'る|ru|るす|rusu|نبودن در خانه|being out',
  'れ|re|れきし|rekishi|تاریخ|history', 'ろ|ro|ろく|roku|شش|six',
  'わ|wa|わに|wani|تمساح|crocodile', 'を|o|ほんを|hon o|کتاب را (ذرهٔ مفعول)|the book (object particle)',
  'ん|n|ほん|hon|کتاب|book',
];

const List<String> _kata = [
  'ア|a|アメリカ|amerika|آمریکا|America', 'イ|i|イタリア|itaria|ایتالیا|Italy',
  'ウ|u|ウール|uuru|پشم|wool', 'エ|e|エレベーター|erebeetaa|آسانسور|elevator',
  'オ|o|オレンジ|orenji|پرتقال|orange', 'カ|ka|カメラ|kamera|دوربین|camera',
  'キ|ki|キロ|kiro|کیلو|kilo', 'ク|ku|クラス|kurasu|کلاس|class',
  'ケ|ke|ケーキ|keeki|کیک|cake', 'コ|ko|コーヒー|koohii|قهوه|coffee',
  'サ|sa|サッカー|sakkaa|فوتبال|soccer', 'シ|shi|シャツ|shatsu|پیراهن|shirt',
  'ス|su|スープ|suupu|سوپ|soup', 'セ|se|セーター|seetaa|پلیور|sweater',
  'ソ|so|ソファ|sofa|مبل|sofa',
];

List<PStep> jaDocSteps() => [
      PStep(
        'ja1',
        'هیراگانا: صداهای پایه (۲۵ نشانهٔ اول)',
        'Hiragana: the basic sounds (first 25)',
        'هیراگانا پایهٔ خواندن و نوشتن ژاپنی است. بدونِ آن نمی‌توانی هیچ کلمه‌ای را بخوانی. ژاپنی سه خط دارد: هیراگانا (کلمه‌های ژاپنی و دستور)، کاتاکانا (کلمه‌های خارجی) و کانجی (کاراکترهای چینی‌تبار). ترتیب ما: هیراگانا ← کاتاکانا ← کانجی ← کلمه ← جمله.',
        'Hiragana is the base of reading and writing Japanese. Japanese has three scripts: hiragana (Japanese words and grammar), katakana (foreign words) and kanji (Chinese-origin characters). Our order: hiragana, katakana, kanji, words, sentences.',
        [
          _signs('۲۵ نشانهٔ اول', 'The first 25 signs',
              [for (final r in _hira1) _kana(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'هر نشانه یک «هجا» است، نه یک حرف. か یعنی «کا» (ka) و k و a جدا نیستند. نشانه‌ها که کنار هم بیایند کلمه می‌سازند: ね (ne) + こ (ko) = ねこ (neko) = گربه.',
            'Each sign is one syllable, not a letter. か is "ka" (not k and a apart). Signs side by side make words: ね (ne) + こ (ko) = ねこ (neko) = cat.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر نشانه بزن و صدایش را بشنو و بلند تکرار کن (سه بار). بعد روی مثال بزن و کلمه را بشنو. بعد نشانه را روی کاغذ یا با انگشت بنویس. بعد برو سراغ بعدی.',
            'Tap each sign, listen and repeat out loud (three times). Then tap the example and hear the word. Then write the sign on paper or with your finger. Then move on.',
          ),
        ],
      ),
      PStep(
        'ja2',
        'هیراگانا: ۲۱ نشانهٔ باقی‌مانده',
        'Hiragana: the remaining 21',
        'با ۲۵ نشانهٔ قبلی و این ۲۱ نشانه، همهٔ ۴۶ صدای پایهٔ ژاپنی را می‌شناسی.',
        'With the previous 25 and these 21 you know all 46 basic Japanese sounds.',
        [
          _signs('۲۱ نشانهٔ بعدی', 'The next 21 signs',
              [for (final r in _hira2) _kana(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• を فقط به‌عنوان ذرهٔ دستوریِ مفعول استفاده می‌شود و صدایش «o» است.\n• ん تنها نشانه‌ای است که مصوت ندارد؛ صدای «ن» ساکن می‌دهد (مثل «ن» در «هند»): ほん = hon.\n• は وقتی ذرهٔ دستوری باشد «wa» خوانده می‌شود، نه «ha».',
            '• を is used only as the object particle and sounds "o".\n• ん is the only sign with no vowel: it is a final "n" (ほん = hon).\n• は is read "wa", not "ha", when it is a grammar particle.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'همان کار قدم قبل: بزن، بشنو، تکرار کن، بنویس. بعد تمرینِ پایین را انجام بده.',
            'Same as the last step: tap, listen, repeat, write. Then do the practice below.',
          ),
        ],
      ),
      PStep(
        'ja3',
        'کاتاکانا: خطِ کلمه‌های خارجی',
        'Katakana: the script of foreign words',
        'کاتاکانا همان صداهای هیراگاناست، فقط با شکلِ دیگر. کلمه‌های خارجی با آن نوشته می‌شوند؛ مثلاً «کامپیوتر» می‌شود コンピューター (kompyūtā).',
        'Katakana has the same sounds as hiragana in a different shape. Foreign words are written with it; for example "computer" is コンピューター (kompyūtā).',
        [
          _signs('۱۵ نشانهٔ اول', 'The first 15 signs',
              [for (final r in _kata) _kana(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'کاتاکانا و هیراگانا صدای یکسان ولی شکلِ متفاوت دارند: あ ← ア ، か ← カ ، さ ← サ. هر دو را باید بشناسی. مصوتِ بلند در کاتاکانا با خط (ー) نشان داده می‌شود: コーヒー.',
            'Katakana and hiragana share sounds but not shapes: あ becomes ア, か becomes カ, さ becomes サ. You need both. A long vowel is shown with a dash (ー): コーヒー.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر نشانه را بشنو و با هیراگانای هم‌صدایش مقایسه کن. بعد تمرین کن.',
            'Hear each sign and compare it with its hiragana twin. Then practice.',
          ),
        ],
      ),
      PStep(
        'ja4',
        'اولین کانجی‌ها',
        'The first kanji',
        'کانجی شکلِ نوشتاریِ اصلیِ ژاپنی است و هر کانجی یک معنی دارد. حالا که کانا را می‌شناسی، وقتش است اولین کانجی‌ها را ببینی.',
        'Kanji is the main written form of Japanese and each kanji has a meaning. Now that you know kana, see the first kanji.',
        [
          _a('۱۰ کانجی', 'Ten kanji', [
            const PItem('日', 'nichi / hi', 'خورشید / روز', 'sun / day',
                'شکلِ خورشید. در 日本 «ni» خوانده می‌شود.',
                'The shape of the sun. Read "ni" in 日本.'),
            const PItem('本', 'hon', 'کتاب / ریشه', 'book / root',
                'شکلِ درخت با یک خطِ اضافه در پایین (ریشه).',
                'A tree with an extra stroke at the bottom (the root).'),
            const PItem('人', 'jin / hito', 'آدم', 'person',
                'شکلِ آدمی که راه می‌رود.', 'A person walking.'),
            const PItem('山', 'san / yama', 'کوه', 'mountain',
                'سه قلهٔ کوه.', 'Three mountain peaks.'),
            const PItem('水', 'sui / mizu', 'آب', 'water',
                'جریانِ آب.', 'Flowing water.'),
            const PItem('口', 'kō / kuchi', 'دهان', 'mouth',
                'شکلِ یک دهانِ باز.', 'An open mouth.'),
            const PItem('大', 'dai / ōkii', 'بزرگ', 'big',
                'آدمی که دست‌هایش را باز کرده.', 'A person with arms spread wide.'),
            const PItem('小', 'shō / chiisai', 'کوچک', 'small',
                'سه نقطهٔ کوچک.', 'Three small dots.'),
            const PItem('中', 'chū / naka', 'مرکز / وسط', 'center / middle',
                'خطی که از وسطِ یک شکل رد شده.', 'A line passing through the middle of a box.'),
            const PItem('国', 'koku / kuni', 'کشور', 'country',
                'حصار + جواهر.', 'An enclosure + a jewel.'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'کانجی معمولاً دو جور خوانده می‌شود: صدای چینی‌تبار (on) و صدای ژاپنی (kun). مثلاً 日 در 日本 «ni» است ولی تنها «hi» (روز). فعلاً فقط معنی و شکل را یاد بگیر؛ صداها را همراهِ کلمه‌ها یاد می‌گیری.',
            'Kanji usually has two readings: Chinese-origin (on) and Japanese (kun). For example 日 is "ni" in 日本 but "hi" alone (day). For now learn the shape and meaning; the readings come with words.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) هر کانجی را ببین. ۲) معنی‌اش را بخوان. ۳) توضیحِ شکلش را بخوان. ۴) با انگشت بنویسش.',
            '1) See each kanji. 2) Read its meaning. 3) Read why it looks that way. 4) Write it with your finger.',
          ),
        ],
      ),
      PStep(
        'ja5',
        'از نشانه‌ها، کلمه بساز',
        'Build words from signs',
        'در ژاپنی کلمه‌ها از کنار هم گذاشتنِ نشانه‌ها ساخته می‌شوند. اینجا خودت این کار را می‌کنی.',
        'Japanese words are built by placing signs side by side. Here you do it yourself.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'نشانه‌ها را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. ترتیب مهم است: ね + こ = ねこ (گربه)، ولی こ + ね = こね (معنی ندارد).',
            'Put signs left to right and read the sounds in a row. Order matters: ね + こ = ねこ (cat), but こ + ね = こね (no meaning).',
          ),
          _a('کلمه‌های هیراگانا', 'Hiragana words', [
            const PItem('ねこ', 'ne + ko', 'گربه', 'cat'),
            const PItem('いぬ', 'i + nu', 'سگ', 'dog'),
            const PItem('やま', 'ya + ma', 'کوه', 'mountain'),
            const PItem('かわ', 'ka + wa', 'رودخانه', 'river'),
            const PItem('とり', 'to + ri', 'پرنده', 'bird'),
            const PItem('さかな', 'sa + ka + na', 'ماهی', 'fish'),
            const PItem('くも', 'ku + mo', 'ابر', 'cloud'),
            const PItem('はな', 'ha + na', 'گل', 'flower'),
            const PItem('ほし', 'ho + shi', 'ستاره', 'star'),
            const PItem('みず', 'mi + zu', 'آب', 'water'),
          ]),
          PBlock.build(
            'خودت کلمه بساز (هیراگانا)',
            'Build words yourself (hiragana)',
            'نشانه‌ها را از چپ به راست بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap signs left to right. A real word is played; otherwise it says the combination has no meaning.',
            const [
              PItem('ね', 'ne', '', ''), PItem('こ', 'ko', '', ''),
              PItem('い', 'i', '', ''), PItem('ぬ', 'nu', '', ''),
              PItem('や', 'ya', '', ''), PItem('ま', 'ma', '', ''),
              PItem('か', 'ka', '', ''), PItem('わ', 'wa', '', ''),
              PItem('と', 'to', '', ''), PItem('り', 'ri', '', ''),
              PItem('さ', 'sa', '', ''), PItem('な', 'na', '', ''),
              PItem('く', 'ku', '', ''), PItem('も', 'mo', '', ''),
              PItem('は', 'ha', '', ''), PItem('ほ', 'ho', '', ''),
              PItem('し', 'shi', '', ''), PItem('み', 'mi', '', ''),
              PItem('ず', 'zu', '', ''),
            ],
            const [
              PWord('ねこ', 'neko', 'گربه', 'cat'),
              PWord('いぬ', 'inu', 'سگ', 'dog'),
              PWord('やま', 'yama', 'کوه', 'mountain'),
              PWord('かわ', 'kawa', 'رودخانه', 'river'),
              PWord('とり', 'tori', 'پرنده', 'bird'),
              PWord('さかな', 'sakana', 'ماهی', 'fish'),
              PWord('くも', 'kumo', 'ابر', 'cloud'),
              PWord('はな', 'hana', 'گل', 'flower'),
              PWord('ほし', 'hoshi', 'ستاره', 'star'),
              PWord('みず', 'mizu', 'آب', 'water'),
            ],
          ),
          _a('کلمه‌های کانجی', 'Kanji words', [
            const PItem('日本', 'Nihon', 'ژاپن', 'Japan',
                '«خورشید + ریشه» = سرزمینِ آفتاب',
                '"sun + root" = land of the sun'),
            const PItem('日本人', 'Nihonjin', 'ژاپنی (آدم)', 'Japanese person',
                '«ژاپن + آدم»', '"Japan + person"'),
            const PItem('人口', 'jinkō', 'جمعیت', 'population',
                '«آدم + دهان» = تعدادِ دهان‌ها', '"person + mouth" = number of mouths'),
            const PItem('中国', 'Chūgoku', 'چین', 'China',
                '«مرکز + کشور»', '"center + country"'),
            const PItem('大国', 'taikoku', 'کشورِ بزرگ', 'great power',
                '«بزرگ + کشور»', '"big + country"'),
            const PItem('小国', 'shōkoku', 'کشورِ کوچک', 'small country',
                '«کوچک + کشور»', '"small + country"'),
            const PItem('山水', 'sansui', 'منظره (کوه و آب)', 'landscape',
                '«کوه + آب»', '"mountain + water"'),
          ]),
          PBlock.build(
            'خودت کلمه بساز (کانجی)',
            'Build words yourself (kanji)',
            'کانجی‌ها را از چپ به راست بزن.',
            'Tap kanji left to right.',
            const [
              PItem('日', 'ni', 'خورشید / روز', 'sun / day'),
              PItem('本', 'hon', 'کتاب / ریشه', 'book / root'),
              PItem('人', 'jin', 'آدم', 'person'),
              PItem('口', 'kō', 'دهان', 'mouth'),
              PItem('中', 'chū', 'مرکز', 'center'),
              PItem('国', 'goku', 'کشور', 'country'),
              PItem('大', 'tai', 'بزرگ', 'big'),
              PItem('小', 'shō', 'کوچک', 'small'),
              PItem('山', 'san', 'کوه', 'mountain'),
              PItem('水', 'sui', 'آب', 'water'),
            ],
            const [
              PWord('日本', 'Nihon', 'ژاپن', 'Japan'),
              PWord('日本人', 'Nihonjin', 'ژاپنی', 'Japanese person'),
              PWord('人口', 'jinkō', 'جمعیت', 'population'),
              PWord('中国', 'Chūgoku', 'چین', 'China'),
              PWord('大国', 'taikoku', 'کشورِ بزرگ', 'great power'),
              PWord('小国', 'shōkoku', 'کشورِ کوچک', 'small country'),
              PWord('山水', 'sansui', 'منظره', 'landscape'),
            ],
          ),
        ],
      ),
      PStep(
        'ja6',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی.',
        'Now that you build words, you can build sentences.',
        [
          _t(
            'جمله در ژاپنی',
            'A Japanese sentence',
            'ترتیب: موضوع/فاعل + مفعول + فعل. یعنی اول می‌گویی «چه کسی»، بعد «چه چیزی»، بعد «چه کاری». فعل همیشه آخر می‌آید.',
            'Order: topic/subject + object + verb. First who, then what, then the action. The verb always comes last.',
          ),
          _a('سه جمله', 'Three sentences', [
            const PItem('私は学生です', 'watashi wa gakusei desu', 'من دانشجو/دانش‌آموزم',
                'I am a student',
                '«من + (ذرهٔ موضوع) + دانشجو + هستم»',
                '"I + (topic particle) + student + am"'),
            const PItem('あなたは先生です', 'anata wa sensei desu', 'تو معلمی',
                'You are a teacher',
                '«تو + (ذرهٔ موضوع) + معلم + هستی»',
                '"you + (topic particle) + teacher + are"'),
            const PItem('彼はご飯を食べます', 'kare wa gohan o tabemasu', 'او برنج می‌خورد',
                'He eats rice',
                '«او + (ذرهٔ موضوع) + برنج + (ذرهٔ مفعول) + می‌خورد»',
                '"he + (topic) + rice + (object) + eats"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ذره‌ها (particles) در ژاپنی خیلی مهم‌اند: は موضوعِ جمله را نشان می‌دهد (و «wa» خوانده می‌شود) و を مفعول را (و «o» خوانده می‌شود). فعلاً فقط ببین؛ بعداً یاد می‌گیری.',
            'Particles are very important: は marks the topic (read "wa") and を marks the object (read "o"). For now just notice them.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
        ],
      ),
    ];

// ───────────────────────── اسپانیایی ─────────────────────────
// «حرف|صدا (فارسی)|صدا (انگلیسی)|مثال|خوانش (فارسی)|معنی (فارسی)|معنی (انگلیسی)»
PItem _letter(String row) {
  final p = row.split('|');
  return PItem(p[0], p[1], '', '', '${p[3]}|${p[4]}|${p[5]}|${p[1]}',
      '${p[3]}||${p[6]}|${p[2]}');
}

const List<String> _letters = [
  'A|«آ»|"ah"|Agua|«آگوا»|آب|water', 'B|«ب»|"b"|Boca|«بوکا»|دهان|mouth',
  'C|«ک» یا «ث/س»|"k" or "th/s"|Casa|«کاسا»|خانه|house',
  'D|«د»|"d"|Dedo|«دِدو»|انگشت|finger',
  'E|«اِ»|"eh"|Elefante|«اِلِفانته»|فیل|elephant',
  'F|«ف»|"f"|Foca|«فوکا»|فک دریایی|seal',
  'G|«گ» یا «خ»|"g" or "kh"|Gato|«گاتو»|گربه|cat',
  'H|بی‌صدا|silent|Hola|«اُلا»|سلام|hello',
  'I|«ای»|"ee"|Isla|«ایسلا»|جزیره|island', 'J|«خ»|"kh"|Jardín|«خاردین»|باغ|garden',
  'K|«ک»|"k"|Kilo|«کیلو»|کیلو|kilo', 'L|«ل»|"l"|Luna|«لونا»|ماه|moon',
  'M|«م»|"m"|Mano|«مانو»|دست|hand', 'N|«ن»|"n"|Nube|«نوبه»|ابر|cloud',
  'Ñ|«نی»|"ny"|Niño|«نی‌نیو»|کودک|child', 'O|«اُ»|"oh"|Ojo|«اُخو»|چشم|eye',
  'P|«پ»|"p"|Perro|«پِرو»|سگ|dog', 'Q|«ک»|"k"|Queso|«کِسو»|پنیر|cheese',
  'R|«ر»|"r"|Ratón|«راتون»|موش|mouse', 'S|«س»|"s"|Sol|«سول»|خورشید|sun',
  'T|«ت»|"t"|Tren|«ترن»|قطار|train', 'U|«او»|"oo"|Uva|«اوبا»|انگور|grape',
  'V|«ب» (مثل B)|"b" (like B)|Vaca|«باکا»|گاو|cow',
  'W|«و»|"w"|Web|«وِب»|وب|web', 'X|«کس»|"ks"|Xilófono|«کسیلوفونو»|زیلوفون|xylophone',
  'Y|«ی»|"y"|Yate|«یاته»|قایق تفریحی|yacht',
  'Z|«ث» (اسپانیا) / «س» (آمریکای لاتین)|"th" (Spain) / "s" (Latin America)|Zapato|«ثاپاتو»|کفش|shoe',
];

PItem _w(String t, String read, String fa, String en, String tf, String te) =>
    PItem(t, read, fa, en, tf, te);

List<PStep> esDocSteps() => [
      PStep(
        'es1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. خبر خوب: در اسپانیایی تقریباً هر حرف یک صدای ثابت دارد (برخلاف انگلیسی). پس اسپانیایی برای خواندن آسان است.',
        'First learn what sound each letter makes. Good news: in Spanish almost every letter has one fixed sound (unlike English), so it is easy to read.',
        [
          _signs('۲۷ حرف (۲۶ حرف + Ñ)', '27 letters (26 + Ñ)',
              [for (final r in _letters) _letter(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• H همیشه بی‌صداست: Hola = «اُلا».\n• J همیشه «خ» است.\n• Ñ یک حرفِ جداست و صدایش «نی» است.\n• V مثل B خوانده می‌شود.\n• C، G و Z در قدم بعد قانون دارند.',
            '• H is always silent: Hola = "ola".\n• J is always "kh".\n• Ñ is a separate letter, "ny".\n• V sounds like B.\n• C, G and Z have rules in the next step.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو و بلند تکرار کن (سه بار). بعد روی مثال بزن و کلمه را بشنو. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). Then tap the example word. Then move on.',
          ),
        ],
      ),
      PStep(
        'es2',
        'چهار قانونِ مهمِ صدا',
        'Four important sound rules',
        'صدای چند حرف بسته به جایشان عوض می‌شود. اگر این چهار قانون را بلد باشی، تقریباً همهٔ کلمه‌ها را درست می‌خوانی.',
        'A few letters change sound depending on where they are. Know these four rules and you can read almost any word.',
        [
          _t(
            'قانون ۱: حرف C — دو صدا',
            'Rule 1: the letter C — two sounds',
            'قبل از a / o / u = «ک».\nقبل از e / i = «ث» (در اسپانیا) یا «س» (در آمریکای لاتین).\nچرا؟ در اسپانیای قدیم، C قبل از حروفِ نرم (e/i) نرم می‌شد.\nاگر بخواهی قبل از e/i «ک» بدهد، qu می‌نویسی: que = «که»، qui = «کی».',
            'Before a / o / u = "k".\nBefore e / i = "th" (Spain) or "s" (Latin America).\nTo get "k" before e/i you write qu: que = "keh", qui = "kee".',
          ),
          _a('C در عمل', 'C in practice', [
            _w('Casa', '«کاسا»', 'خانه', 'house', 'بعدش a آمده ← «ک»', 'a follows → "k"'),
            _w('Cosa', '«کوسا»', 'چیز', 'thing', 'بعدش o آمده ← «ک»', 'o follows → "k"'),
            _w('Cuna', '«کونا»', 'گهواره', 'cradle', 'بعدش u آمده ← «ک»', 'u follows → "k"'),
            _w('Cecina', '«ثِثینا / سِسینا»', 'گوشتِ نمک‌زده', 'cured meat', 'بعدش e آمده ← «ث/س»', 'e follows → "th/s"'),
            _w('Cinta', '«ثینتا / سینتا»', 'روبان', 'ribbon', 'بعدش i آمده ← «ث/س»', 'i follows → "th/s"'),
          ]),
          _t(
            'قانون ۲: حرف G — دو صدا',
            'Rule 2: the letter G — two sounds',
            'قبل از a / o / u = «گ».\nقبل از e / i = «خ».\nدقیقاً مثل C: G هم قبل از e/i نرم می‌شود.\nاگر بخواهی قبل از e/i «گ» بدهد، u می‌گذاری: gue = «گِ»، gui = «گی».',
            'Before a / o / u = "g".\nBefore e / i = "kh".\nTo get "g" before e/i, add u: gue = "geh", gui = "gee".',
          ),
          _a('G در عمل', 'G in practice', [
            _w('Gato', '«گاتو»', 'گربه', 'cat', 'بعدش a آمده ← «گ»', 'a follows → "g"'),
            _w('Goma', '«گوما»', 'پاک‌کن', 'eraser', 'بعدش o آمده ← «گ»', 'o follows → "g"'),
            _w('Gusto', '«گوستو»', 'سلیقه / لذت', 'taste', 'بعدش u آمده ← «گ»', 'u follows → "g"'),
            _w('Gente', '«خِنته»', 'مردم', 'people', 'بعدش e آمده ← «خ»', 'e follows → "kh"'),
            _w('Girar', '«خیرار»', 'چرخیدن', 'to turn', 'بعدش i آمده ← «خ»', 'i follows → "kh"'),
          ]),
          _t(
            'قانون ۳: حرف H — همیشه ساکت',
            'Rule 3: the letter H — always silent',
            'H فقط نوشته می‌شود، خوانده نمی‌شود. تنها استثنا ترکیب CH است که «چ» خوانده می‌شود: Chico = «چیکو».',
            'H is written but never read. The only exception is CH = "ch": Chico = "cheeko".',
          ),
          _a('H در عمل', 'H in practice', [
            _w('Hola', '«اُلا»', 'سلام', 'hello', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hora', '«اُرا»', 'ساعت', 'hour', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hospital', '«اُسپیتال»', 'بیمارستان', 'hospital', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hotel', '«اُتِل»', 'هتل', 'hotel', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Chico', '«چیکو»', 'پسر', 'boy', 'CH = «چ»', 'CH = "ch"'),
          ]),
          _t(
            'قانون ۴: حرف Ñ — حرفی جدا',
            'Rule 4: the letter Ñ — a letter of its own',
            'Ñ یک حرفِ کامل و مستقل است، نه N با تزئین. صدایش «نی» است. از دو N در لاتینِ قدیم آمده.\nمراقب باش: año («سال») با ano («آنو») دو کلمهٔ کاملاً متفاوت‌اند.',
            'Ñ is a complete letter, not a decorated N. It sounds "ny" and came from a double N in old Latin.\nCareful: año ("year") and ano are completely different words.',
          ),
          _a('Ñ در عمل', 'Ñ in practice', [
            _w('Niño', '«نی‌نیو»', 'کودک', 'child', 'Ñ = «نی»', 'Ñ = "ny"'),
            _w('Año', '«آنیو»', 'سال', 'year', 'Ñ = «نی»', 'Ñ = "ny"'),
            _w('España', '«اِسپانیا»', 'اسپانیا', 'Spain', 'Ñ = «نی»', 'Ñ = "ny"'),
            _w('Mañana', '«مانیانا»', 'فردا / صبح', 'tomorrow / morning', 'Ñ = «نی»', 'Ñ = "ny"'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر قانون را بخوان، مثال‌ها را بشنو و بلند تکرار کن. بعد تمرینِ پایین را انجام بده.',
            'Read each rule, hear the examples and repeat out loud. Then do the practice below.',
          ),
        ],
      ),
      PStep(
        'es3',
        'علامت‌ها: کدام بخش را محکم‌تر بخوان',
        'Marks: which part to stress',
        'روی بعضی حروفِ اسپانیایی علامت هست. این علامت‌ها برای تلفظِ درست خیلی مهم‌اند.',
        'Some Spanish letters carry marks. They matter a lot for correct pronunciation.',
        [
          _t(
            'علامت اول: ´ (علامتِ تکیه)',
            'Mark 1: ´ (stress mark)',
            'روی حروفِ صدادار می‌آید (á é í ó ú) و می‌گوید: «همین بخش را محکم‌تر و کشیده‌تر بخوان». هر کلمه یک بخشِ محکم (تکیه) دارد؛ وقتی ´ هست، آن بخش حتماً تکیه دارد.',
            'It sits on vowels (á é í ó ú) and says "stress this part". Every word has one stressed part; where ´ appears, that part is stressed.',
          ),
          _a('تکیه در عمل', 'Stress in practice', [
            _w('Mamá', '«ماما»', 'مامان', 'mom', 'تکیه روی «ما»ی دوم', 'stress on the second "ma"'),
            _w('Papá', '«پاپا»', 'بابا', 'dad', 'تکیه روی «پا»ی دوم', 'stress on the second "pa"'),
            _w('Café', '«کافه»', 'قهوه / کافه', 'coffee', 'تکیه روی «فه»', 'stress on "fe"'),
            _w('Teléfono', '«تِلِفونو»', 'تلفن', 'telephone', 'تکیه روی «لِ»', 'stress on "lé"'),
            _w('Música', '«موسیکا»', 'موسیقی', 'music', 'تکیه روی «مو»', 'stress on "mú"'),
          ]),
          _t(
            'علامت دوم: ¨ (دو نقطه روی u)',
            'Mark 2: ¨ (two dots on u)',
            'در gue و gui، حرف u خوانده نمی‌شود (guerra = «گِرا»). ولی اگر روی u دو نقطه باشد (güe، güi)، باید u را هم بخوانی.',
            'In gue and gui the u is silent (guerra = "geh-rra"). But with two dots (güe, güi) you must pronounce the u.',
          ),
          _a('دو نقطه در عمل', 'Two dots in practice', [
            _w('Pingüino', '«پینگوینو»', 'پنگوئن', 'penguin', 'ü خوانده می‌شود', 'ü is pronounced'),
            _w('Vergüenza', '«بِرگوئنسا»', 'شرم', 'shame', 'ü خوانده می‌شود', 'ü is pronounced'),
            _w('Guerra', '«گِرا»', 'جنگ', 'war', 'u خوانده نمی‌شود (بدون ¨)', 'u is silent (no ¨)'),
            _w('Guitarra', '«گیتارا»', 'گیتار', 'guitar', 'u خوانده نمی‌شود (بدون ¨)', 'u is silent (no ¨)'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر کلمه را بشنو. ببین کجا محکم‌تر خوانده می‌شود و همان‌طور تکرار کن.',
            'Hear each word, notice where it is stressed and repeat it the same way.',
          ),
        ],
      ),
      PStep(
        'es4',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، قانون‌ها و علامت‌ها را می‌شناسی، می‌توانی کلمه بسازی. چون هر حرف یک صدا دارد، کار ساده است.',
        'Now that you know letters, rules and marks, you can build words. Since each letter has one sound, it is easy.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. ترتیب مهم است: C + A + S + A = Casa، ولی A + C + S + A = Acsa (معنی ندارد).',
            'Put letters left to right and read the sounds in a row. Order matters: C + A + S + A = Casa, but A + C + S + A = Acsa (no meaning).',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played; otherwise it says the combination has no meaning.',
            const [
              PItem('c', '«ک»', '', ''), PItem('a', '«آ»', '', ''),
              PItem('s', '«س»', '', ''), PItem('g', '«گ»', '', ''),
              PItem('t', '«ت»', '', ''), PItem('o', '«اُ»', '', ''),
              PItem('l', '«ل»', '', ''), PItem('u', '«او»', '', ''),
              PItem('n', '«ن»', '', ''), PItem('p', '«پ»', '', ''),
              PItem('e', '«اِ»', '', ''), PItem('r', '«ر»', '', ''),
              PItem('m', '«م»', '', ''),
            ],
            const [
              PWord('casa', 'Casa', 'خانه', 'house'),
              PWord('gato', 'Gato', 'گربه', 'cat'),
              PWord('sol', 'Sol', 'خورشید', 'sun'),
              PWord('luna', 'Luna', 'ماه', 'moon'),
              PWord('perro', 'Perro', 'سگ', 'dog'),
              PWord('mesa', 'Mesa', 'میز', 'table'),
              PWord('mano', 'Mano', 'دست', 'hand'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('Casa', 'C + A + S + A', 'خانه', 'house', '', ''),
            _w('Gato', 'G + A + T + O', 'گربه', 'cat', '', ''),
            _w('Sol', 'S + O + L', 'خورشید', 'sun', '', ''),
            _w('Luna', 'L + U + N + A', 'ماه', 'moon', '', ''),
            _w('Perro', 'P + E + R + R + O', 'سگ', 'dog', 'rr = «ر» غلتان و محکم', 'rr = strong rolled r'),
          ]),
        ],
      ),
      PStep(
        'es5',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، جمله هم می‌سازی.',
        'Now that you build words, you can build sentences.',
        [
          _t(
            'جمله در اسپانیایی',
            'A Spanish sentence',
            'ترتیب: فاعل + فعل + مفعول. یعنی اول می‌گویی «چه کسی»، بعد «چه کاری»، بعد «چه چیزی».',
            'Order: subject + verb + object. First who, then the action, then what.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Yo soy estudiante.', '«یو سوی اِستودیانته»', 'من دانش‌آموزم', 'I am a student',
                '«من + هستم + دانش‌آموز»', '"I + am + student"'),
            _w('Tú eres maestro.', '«تو اِرِس ماِسترو»', 'تو معلمی', 'You are a teacher',
                '«تو + هستی + معلم»', '"you + are + teacher"'),
            _w('Él come arroz.', '«اِل کومه آروث»', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
        ],
      ),
    ];
