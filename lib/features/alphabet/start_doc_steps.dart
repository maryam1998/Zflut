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

// ───────────────────────── کره‌ای ─────────────────────────
// «حرف|صدا (فارسی)|صدا (انگلیسی)|بلوکِ مثال|خوانش|معنی (فارسی)|معنی (انگلیسی)»
PItem _ko(String row) {
  final p = row.split('|');
  return PItem(p[0], p[1], '', '', '${p[3]}|${p[4]}|${p[5]}|${p[1]}',
      '${p[3]}|${p[4]}|${p[6]}|${p[2]}');
}

const List<String> _koC1 = [
  'ㄱ|«گ»|"g"|가|ga|رفتن|to go', 'ㄴ|«ن»|"n"|나|na|من|I',
  'ㄷ|«د»|"d"|다|da|همه|all', 'ㄹ|«ر / ل»|"r / l"|라|ra||',
  'ㅁ|«م»|"m"|마|ma||', 'ㅂ|«ب»|"b"|바|ba||',
  'ㅅ|«س»|"s"|사|sa|چهار|four',
  'ㅇ|بی‌صدا (اول) / «نگ» (آخر)|silent (first) / "ng" (last)|아|a||',
];
const List<String> _koC2 = [
  'ㅈ|«ج»|"j"|자|ja||', 'ㅊ|«چ»|"ch"|차|cha|چای|tea',
  'ㅋ|«ک» (محکم)|"k" (strong)|카|ka||', 'ㅌ|«ت» (محکم)|"t" (strong)|타|ta||',
  'ㅍ|«پ» (محکم)|"p" (strong)|파|pa||', 'ㅎ|«ه»|"h"|하|ha||',
];
const List<String> _koV1 = [
  'ㅏ|«آ»|"ah"|아|a||', 'ㅑ|«یا»|"ya"|야|ya||',
  'ㅓ|«اُ» (کوتاه)|"uh" (short)|어|eo||', 'ㅕ|«یُ»|"yuh"|여|yeo||',
  'ㅗ|«او» (کشیده)|"oh" (long)|오|o|پنج|five', 'ㅛ|«یو» (کشیده)|"yo" (long)|요|yo||',
];
const List<String> _koV2 = [
  'ㅜ|«او» (لب گرد)|"oo" (round lips)|우|u||',
  'ㅠ|«یو» (لب گرد)|"yoo" (round lips)|유|yu||',
  'ㅡ|«او» (بدون گرد کردن لب)|"eu" (lips flat)|으|eu||',
  'ㅣ|«ای»|"ee"|이|i|دندان|tooth',
];

List<PStep> koDocSteps() => [
      PStep(
        'ko1',
        'حروف پایه: صامت‌ها (۸ حرف اول)',
        'Basic letters: consonants (first 8)',
        'کره‌ای خطی به نام هانگول دارد و هانگول حرف دارد (مثل انگلیسی)، نه کاراکتر. ۱۴ صامتِ پایه داریم و شکلِ بعضی‌شان شبیهِ جای زبان در دهان است.',
        'Korean uses Hangul, an alphabet of letters (not characters). There are 14 basic consonants, and some shapes mimic the tongue position in the mouth.',
        [
          _t(
            'مسیرِ کار',
            'The path',
            'حروفِ پایه ← بلوک‌سازی (چطور حروف در بلوک می‌نشینند) ← کلمه ← جمله. حروفِ کره‌ای تنها نمی‌آیند؛ در بلوک کنار هم می‌نشینند و هر بلوک یک هجاست: ㅎ + ㅏ + ㄴ = 한 (هان).',
            'Letters, then blocks (how letters sit in a block), then words, then sentences. Korean letters never stand alone; they sit in blocks and each block is one syllable: ㅎ + ㅏ + ㄴ = 한 (han).',
          ),
          _signs('۸ صامتِ اول', 'The first 8 consonants',
              [for (final r in _koC1) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ㅇ اول بلوک صدا ندارد (فقط جای خالی است). آخر بلوک صدای «نگ» می‌دهد (مثل «سنگ»). ㄹ بین «ر» و «ل» است.',
            'ㅇ at the start of a block is silent (just a placeholder). At the end of a block it sounds "ng". ㄹ is between "r" and "l".',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو و بلند تکرار کن (سه بار). (صدا با بلوکِ مثال پخش می‌شود.) بعد بنویسش و برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). (The sound plays through the example block.) Then write it and move on.',
          ),
        ],
      ),
      PStep(
        'ko2',
        'حروف پایه: ۶ صامتِ باقی‌مانده',
        'Basic letters: the remaining 6 consonants',
        'با این شش حرف، همهٔ صامت‌های پایهٔ کره‌ای را می‌شناسی.',
        'With these six you know all the basic Korean consonants.',
        [
          _signs('۶ صامتِ بعدی', 'The next 6 consonants',
              [for (final r in _koC2) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ㅋ، ㅌ و ㅍ نسخهٔ «محکم‌تر»ِ ㄱ، ㄷ و ㅂ هستند؛ یعنی با نفسِ بیشتر گفته می‌شوند. معادلِ دقیق در فارسی ندارند، ولی شبیه «ک»، «ت» و «پ» با تأکید هستند. فرقشان را باید با گوش یاد بگیری.',
            'ㅋ, ㅌ and ㅍ are the "strong" (aspirated) versions of ㄱ, ㄷ and ㅂ: said with more breath. Persian has no exact match; think "k", "t", "p" with emphasis. Learn the difference by ear.',
          ),
        ],
      ),
      PStep(
        'ko3',
        'حروف پایه: حروف صدادار (۶ حرف اول)',
        'Basic letters: vowels (first 6)',
        'حالا که صامت‌ها را می‌شناسی، حروف صدادار را یاد بگیر. کره‌ای ۱۰ حرفِ صدادارِ پایه دارد.',
        'Now that you know the consonants, learn the vowels. Korean has 10 basic vowels.',
        [
          _signs('۶ صدادارِ اول', 'The first 6 vowels',
              [for (final r in _koV1) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ㅓ و ㅗ هر دو شبیه «او» هستند، ولی ㅓ کوتاه‌تر و بازتر و ㅗ کشیده‌تر و گردتر است. این تفاوت را باید با گوش یاد بگیری.',
            'ㅓ and ㅗ both sound like "o/u", but ㅓ is shorter and more open, ㅗ longer and rounder. Learn the difference by ear.',
          ),
        ],
      ),
      PStep(
        'ko4',
        'حروف صدادارِ باقی‌مانده',
        'The remaining vowels',
        'با این چهار حرف، همهٔ حروف صدادارِ پایهٔ کره‌ای را می‌شناسی.',
        'With these four you know all the basic Korean vowels.',
        [
          _signs('۴ صدادارِ بعدی', 'The next 4 vowels',
              [for (final r in _koV2) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ㅜ و ㅡ هر دو شبیه «او» هستند، ولی ㅜ با لبِ گرد و ㅡ بدونِ گرد کردنِ لب گفته می‌شود. این تفاوت را هم باید با گوش یاد بگیری.',
            'ㅜ and ㅡ both sound like "oo", but ㅜ is said with rounded lips and ㅡ with flat lips. Learn this by ear too.',
          ),
        ],
      ),
      PStep(
        'ko5',
        'بلوک‌سازی: حروف چطور در بلوک می‌نشینند',
        'Block building: how letters sit in a block',
        'در کره‌ای حروف تنها نمی‌آیند و در بلوک کنار هم می‌نشینند؛ هر بلوک یک هجاست. این مهم‌ترین قدمِ کره‌ای است.',
        'Korean letters never stand alone; they sit in blocks, one block per syllable. This is the most important step.',
        [
          _t(
            'هر بلوک از چه ساخته می‌شود؟',
            'What is a block made of?',
            '• صامت + صدادار (ㅎ + ㅏ = 하)\n• صامت + صدادار + صامتِ پایانی (ㅎ + ㅏ + ㄴ = 한)',
            '• consonant + vowel (ㅎ + ㅏ = 하)\n• consonant + vowel + final consonant (ㅎ + ㅏ + ㄴ = 한)',
          ),
          _t(
            'سه چیدمان',
            'Three layouts',
            '۱) صدادارِ عمودی (ㅏ ㅑ ㅓ ㅕ ㅣ): صامت چپ، صدادار راست. ㅎ + ㅏ = 하 (ها)\n۲) صدادارِ افقی (ㅗ ㅛ ㅜ ㅠ ㅡ): صامت بالا، صدادار پایین. ㅎ + ㅗ = 호 (هو)\n۳) صامتِ پایانی: زیرِ بلوک می‌آید. ㅎ + ㅏ + ㄴ = 한 (هان)',
            '1) Vertical vowel (ㅏ ㅑ ㅓ ㅕ ㅣ): consonant left, vowel right. ㅎ + ㅏ = 하 (ha)\n2) Horizontal vowel (ㅗ ㅛ ㅜ ㅠ ㅡ): consonant on top, vowel below. ㅎ + ㅗ = 호 (ho)\n3) Final consonant: goes under the block. ㅎ + ㅏ + ㄴ = 한 (han)',
          ),
          _a('بلوک‌ها را بشنو', 'Hear the blocks', [
            const PItem('하', 'ha', '', '', 'ㅎ + ㅏ', 'ㅎ + ㅏ'),
            const PItem('한', 'han', 'کره‌ای / یک', 'Korean / one', 'ㅎ + ㅏ + ㄴ', 'ㅎ + ㅏ + ㄴ'),
            const PItem('호', 'ho', '', '', 'ㅎ + ㅗ (صدادارِ افقی: صدادار پایین)', 'ㅎ + ㅗ (horizontal vowel: vowel below)'),
            const PItem('가', 'ga', 'رفتن', 'to go', 'ㄱ + ㅏ', 'ㄱ + ㅏ'),
            const PItem('나', 'na', 'من', 'I', 'ㄴ + ㅏ', 'ㄴ + ㅏ'),
            const PItem('산', 'san', 'کوه', 'mountain', 'ㅅ + ㅏ + ㄴ', 'ㅅ + ㅏ + ㄴ'),
            const PItem('만', 'man', 'ده هزار', 'ten thousand', 'ㅁ + ㅏ + ㄴ', 'ㅁ + ㅏ + ㄴ'),
            const PItem('반', 'ban', 'نیم', 'half', 'ㅂ + ㅏ + ㄴ', 'ㅂ + ㅏ + ㄴ'),
            const PItem('자', 'ja', '', '', 'ㅈ + ㅏ', 'ㅈ + ㅏ'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ترتیب مهم است: همیشه صامتِ اول، صدادارِ دوم. ㅎ + ㅏ = 하، ولی ㅏ + ㅎ بلوکِ معتبری نمی‌سازد.',
            'Order matters: consonant first, vowel second. ㅎ + ㅏ = 하, but ㅏ + ㅎ does not make a valid block.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) به بلوک نگاه کن. ۲) حروفش را از هم جدا کن (صامت، صدادار، صامتِ پایانی). ۳) صدایش را بشنو. ۴) خودت بلند بگو.',
            '1) Look at a block. 2) Split it into letters (consonant, vowel, final consonant). 3) Hear it. 4) Say it out loud.',
          ),
        ],
      ),
      PStep(
        'ko6',
        'کلمه بساز',
        'Build words',
        'حالا که بلوک‌سازی را می‌دانی، با کنار هم گذاشتنِ بلوک‌ها کلمه می‌سازی.',
        'Now that you know blocks, build words by placing blocks side by side.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'بلوک‌ها را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. ترتیب مهم است: 나 + 무 = 나무 (درخت)، ولی 무 + 나 = 무나 (معنی ندارد). بعضی کلمه‌ها فقط یک بلوک دارند (물، 산، 집).',
            'Put blocks left to right and read the sounds in a row. Order matters: 나 + 무 = 나무 (tree), but 무 + 나 = 무나 (no meaning). Some words are a single block (물, 산, 집).',
          ),
          _a('کلمه‌ها', 'Words', [
            const PItem('나무', 'na + mu', 'درخت', 'tree', '나 + 무', '나 + 무'),
            const PItem('사람', 'sa + ram', 'آدم', 'person', '사 + 람', '사 + 람'),
            const PItem('하나', 'ha + na', 'یک', 'one', '하 + 나', '하 + 나'),
            const PItem('물', 'mul', 'آب', 'water', 'یک بلوک', 'one block'),
            const PItem('산', 'san', 'کوه', 'mountain', 'یک بلوک', 'one block'),
            const PItem('집', 'jip', 'خانه', 'house', 'یک بلوک', 'one block'),
            const PItem('책', 'chaek', 'کتاب', 'book', 'یک بلوک', 'one block'),
            const PItem('밥', 'bap', 'برنج / غذا', 'rice / meal', 'یک بلوک', 'one block'),
            const PItem('눈', 'nun', 'چشم / برف', 'eye / snow', 'یک بلوک', 'one block'),
            const PItem('손', 'son', 'دست', 'hand', 'یک بلوک', 'one block'),
          ]),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'بلوک‌ها را از چپ به راست بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap blocks left to right. A real word is played; otherwise it says the combination has no meaning.',
            const [
              PItem('나', 'na', 'من', 'I'), PItem('무', 'mu', '', ''),
              PItem('사', 'sa', 'چهار', 'four'), PItem('람', 'ram', '', ''),
              PItem('하', 'ha', '', ''), PItem('과', 'gwa', '', ''),
              PItem('아', 'a', '', ''), PItem('기', 'gi', '', ''),
              PItem('가', 'ga', 'رفتن', 'to go'), PItem('수', 'su', '', ''),
              PItem('라', 'ra', '', ''), PItem('우', 'u', '', ''),
              PItem('리', 'ri', '', ''),
            ],
            const [
              PWord('나무', 'namu', 'درخت', 'tree'),
              PWord('사람', 'saram', 'آدم', 'person'),
              PWord('하나', 'hana', 'یک', 'one'),
              PWord('사과', 'sagwa', 'سیب', 'apple'),
              PWord('아기', 'agi', 'نوزاد', 'baby'),
              PWord('가수', 'gasu', 'خواننده', 'singer'),
              PWord('나라', 'nara', 'کشور', 'country'),
              PWord('우리', 'uri', 'ما', 'we'),
            ],
          ),
        ],
      ),
      PStep(
        'ko7',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی.',
        'Now that you build words, you can build sentences.',
        [
          _t(
            'جمله در کره‌ای',
            'A Korean sentence',
            'ترتیب: موضوع/فاعل + مفعول + فعل. یعنی اول «چه کسی»، بعد «چه چیزی»، بعد «چه کاری». فعل همیشه آخر می‌آید.',
            'Order: topic/subject + object + verb. First who, then what, then the action. The verb always comes last.',
          ),
          _a('سه جمله', 'Three sentences', [
            const PItem('저는 학생입니다', 'jeoneun haksaeng-imnida', 'من دانش‌آموزم', 'I am a student',
                '«من + (ذرهٔ موضوع) + دانش‌آموز + هستم»', '"I + (topic particle) + student + am"'),
            const PItem('당신은 선생님입니다', 'dangsineun seonsaengnim-imnida', 'تو معلمی', 'You are a teacher',
                '«تو + (ذرهٔ موضوع) + معلم + هستی»', '"you + (topic particle) + teacher + are"'),
            const PItem('그는 밥을 먹습니다', 'geuneun babeul meokseumnida', 'او برنج می‌خورد', 'He eats rice',
                '«او + (ذرهٔ موضوع) + برنج + (ذرهٔ مفعول) + می‌خورد»', '"he + (topic) + rice + (object) + eats"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ذره‌ها (particles) در کره‌ای خیلی مهم‌اند: 는/은 موضوعِ جمله را نشان می‌دهد و 를/을 مفعول را. فعلاً فقط ببین؛ بعداً یاد می‌گیری.',
            'Particles are very important: 는/은 marks the topic and 를/을 marks the object. For now just notice them.',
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

// ───────────────────────── هندی ─────────────────────────
// قالبِ ردیف مثلِ کره‌ای: «حرف|صدا (فا)|صدا (en)|مثال|خوانش|معنی (فا)|معنی (en)»
const List<String> _hiV1 = [
  'अ|«اَ»|"a" (short)|अनार|anār|انار|pomegranate',
  'आ|«آ»|"aa" (long)|आम|ām|انبه|mango',
  'इ|«اِ»|"i" (short)|इमली|imlī|تمر هندی|tamarind',
  'ई|«ای»|"ee" (long)|ईख|īkh|نیشکر|sugarcane',
  'उ|«اُ»|"u" (short)|उल्लू|ullū|جغد|owl',
  'ऊ|«او»|"oo" (long)|ऊन|ūn|پشم|wool',
];
const List<String> _hiV2 = [
  'ऋ|«ری»|"ri"|ऋषि|rishi|حکیم|sage',
  'ए|«اِ» (کشیده)|"e" (long)|एक|ek|یک|one',
  'ऐ|«اَی»|"ai"|ऐनक|ainak|عینک|glasses',
  'ओ|«او» (کشیده)|"o" (long)|ओखली|okhlī|هاون|mortar',
  'औ|«اَو»|"au"|औरत|aurat|زن|woman',
  'अं|«اَن» (ن غنه‌ای)|"an" (nasal)|अंगूर|angūr|انگور|grapes',
  'अः|«اَه» (ه با نفس)|"ah" (breathy)|अः|aḥ||',
];
const List<String> _hiC1 = [
  'क|«ک»|"k"|कमरा|kamrā|اتاق|room',
  'ख|«خ» (ک با نفس)|"kh" (aspirated k)|खरगोश|khargosh|خرگوش|rabbit',
  'ग|«گ»|"g"|गमला|gamlā|گلدان|flower pot',
  'घ|«گه» (با نفس)|"gh" (aspirated g)|घर|ghar|خانه|house',
  'ङ|«نگ»|"ng"|ङ|ṅa||',
  'च|«چ»|"ch"|चम्मच|chammach|قاشق|spoon',
  'छ|«چه» (با نفس)|"chh" (aspirated)|छत|chhat|سقف|roof',
  'ज|«ج»|"j"|जल|jal|آب|water',
  'झ|«جه» (با نفس)|"jh" (aspirated)|झरना|jharnā|آبشار|waterfall',
  'ञ|«نی»|"ny"|ञ|ña||',
];
const List<String> _hiC2 = [
  'ट|«ت» (زبان برگشته)|"t" (retroflex)|टमाटर|tamātar|گوجه‌فرنگی|tomato',
  'ठ|«ته» (برگشته، با نفس)|"th" (retroflex, aspirated)|ठंडा|thandā|سرد|cold',
  'ड|«د» (زبان برگشته)|"d" (retroflex)|डमरू|damrū|طبل کوچک|small drum',
  'ढ|«ده» (برگشته، با نفس)|"dh" (retroflex, aspirated)|ढक्कन|dhakkan|درپوش|lid',
  'ण|«ن» (زبان برگشته)|"n" (retroflex)|ण|ṇa||',
  'त|«ت» (نرم، زبان پشتِ دندان)|"t" (dental)|तरबूज|tarbūz|هندوانه|watermelon',
  'थ|«ته» (نرم، با نفس)|"th" (dental, aspirated)|थैला|thailā|کیسه|bag',
  'द|«د» (نرم)|"d" (dental)|दरवाजा|darvāzā|در|door',
  'ध|«ده» (نرم، با نفس)|"dh" (dental, aspirated)|धन|dhan|ثروت|wealth',
  'न|«ن» (نرم)|"n" (dental)|नमक|namak|نمک|salt',
];
const List<String> _hiC3 = [
  'प|«پ»|"p"|पानी|pānī|آب|water',
  'फ|«فه / په» (با نفس)|"ph" (aspirated p)|फल|phal|میوه|fruit',
  'ब|«ب»|"b"|बकरी|bakrī|بز|goat',
  'भ|«به» (با نفس)|"bh" (aspirated b)|भालू|bhālū|خرس|bear',
  'म|«م»|"m"|मछली|machhlī|ماهی|fish',
  'य|«ی»|"y"|याद|yād|یاد / خاطره|memory',
  'र|«ر»|"r"|रात|rāt|شب|night',
  'ल|«ل»|"l"|लड़का|laṛkā|پسر|boy',
  'व|«و»|"v / w"|वन|van|جنگل|forest',
  'श|«ش»|"sh"|शेर|sher|شیر|lion',
  'ष|«ش» (زبان برگشته)|"sh" (retroflex)|ष|ṣa||',
  'स|«س»|"s"|सूरज|sūraj|خورشید|sun',
  'ह|«ه»|"h"|हाथी|hāthī|فیل|elephant',
];
const List<String> _hiM = [
  '◌ा|«آ»|"aa"|का|kā||',
  '◌ि|«اِ»|"i"|कि|ki||',
  '◌ी|«ای»|"ee"|की|kī||',
  '◌ु|«اُ»|"u"|कु|ku||',
  '◌ू|«او»|"oo"|कू|kū||',
  '◌े|«اِ» (کشیده)|"e"|के|ke||',
  '◌ै|«اَی»|"ai"|कै|kai||',
  '◌ो|«او» (کشیده)|"o"|को|ko||',
  '◌ौ|«اَو»|"au"|कौ|kau||',
];

List<PStep> hiDocSteps() => [
      PStep(
        'hi1',
        'حروف صدادارِ مستقل (۶ حرفِ اول)',
        'Independent vowels (first 6)',
        'هندی با خطِ دِواناگری نوشته می‌شود؛ حروفش در یک خطِ افقی کنار هم می‌نشینند و یک خط بالای سرشان است. تقریباً هر حرف یک صدای ثابت دارد. حروف صدادار پایهٔ همهٔ صداها هستند.',
        'Hindi is written in Devanagari: letters sit along a horizontal line with a bar on top. Almost every letter has one fixed sound. Vowels are the base of all sounds.',
        [
          _t(
            'مسیرِ کار',
            'The path',
            'صدادارها ← بی‌صداها (سه گروه) ← علامت‌های صدادار ← کلمه ← جمله.',
            'Vowels, consonants (three groups), vowel marks, words, sentences.',
          ),
          _signs('۶ صدادارِ اول', 'The first 6 vowels',
              [for (final r in _hiV1) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'अ و आ هر دو شبیه «آ» هستند، ولی अ کوتاه و आ کشیده است. इ (کوتاه) و ई (کشیده) هم همین‌طورند. اُ و او هم همین‌طور.',
            'अ and आ are both "a" but short and long. So are इ and ई, and उ and ऊ.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو و بلند تکرار کن (سه بار). (صدا با کلمهٔ مثال پخش می‌شود.) بعد بنویسش و برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). (The sound plays through the example word.) Then write it and move on.',
          ),
        ],
      ),
      PStep(
        'hi2',
        'حروف صدادارِ باقی‌مانده',
        'The remaining vowels',
        'با این هفت حرف، همهٔ صدادارهای مستقلِ هندی را می‌شناسی.',
        'With these seven you know all the independent Hindi vowels.',
        [
          _signs('۷ صدادارِ بعدی', 'The next 7 vowels',
              [for (final r in _hiV2) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'अं و अः صدای خاصی دارند که در فارسی معادلِ دقیق ندارند. अं یک «ن» غنه‌ای (از بینی) در آخرِ هجاست، مثل «ن» در «رنگ». अः یک «ه» با نفس است.',
            'अं and अः have special sounds with no exact Persian match. अं is a nasal "n" at the end of the syllable (like "n" in "rang"). अः is a breathy "h".',
          ),
        ],
      ),
      PStep(
        'hi3',
        'حروف بی‌صدا: گروه اول (क تا ञ)',
        'Consonants: group 1 (ka to ña)',
        'هندی ۳۳ بی‌صدا دارد که در گروه‌های منظم هستند. هر گروه یک جای دهان را تمرین می‌دهد؛ گروه اول از گلو و سقفِ دهان است.',
        'Hindi has 33 consonants arranged in tidy groups. Each group trains one place in the mouth; group one is from the throat and palate.',
        [
          _signs('۱۰ بی‌صدای اول', 'The first 10 consonants',
              [for (final r in _hiC1) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'هر بی‌صدا به‌طور پیش‌فرض یک «اَ» کوتاه همراهش دارد: क = «کَ». حرف‌های «با نفس» (ख، घ، छ، झ) همان حرفِ قبلی‌اند با نفسِ بیشتر. ङ و ञ کم‌کاربردند.',
            'Every consonant carries a short "a" by default: क = "ka". The "aspirated" letters (ख, घ, छ, झ) are the previous letter with extra breath. ङ and ञ are rare.',
          ),
        ],
      ),
      PStep(
        'hi4',
        'حروف بی‌صدا: گروه دوم (ट تا न)',
        'Consonants: group 2 (ṭa to na)',
        'ده حرفِ بعدی. اینجا دو دستهٔ «ت / د / ن» داریم که با جای زبان فرق می‌کنند.',
        'The next ten. Here we have two sets of "t / d / n" that differ by tongue position.',
        [
          _signs('۱۰ بی‌صدای بعدی', 'The next 10 consonants',
              [for (final r in _hiC2) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ट ठ ड ढ ण با «زبانِ برگشته» (نوکِ زبان به سقفِ دهان) گفته می‌شوند و त थ द ध न نرم‌اند (نوکِ زبان پشتِ دندان‌ها). این تفاوت را باید با گوش یاد بگیری.',
            'ट ठ ड ढ ण are said with the tongue curled back (tip to the roof of the mouth) and त थ द ध न are dental (tip behind the teeth). Learn the difference by ear.',
          ),
        ],
      ),
      PStep(
        'hi5',
        'حروف بی‌صدا: گروه سوم',
        'Consonants: group 3',
        'سیزده حرفِ باقی‌مانده. با این‌ها همهٔ بی‌صداهای هندی را می‌شناسی.',
        'The last thirteen. With these you know all Hindi consonants.',
        [
          _signs('۱۳ بی‌صدای آخر', 'The last 13 consonants',
              [for (final r in _hiC3) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'श «ش» است و ष هم شبیه «ش» ولی با زبانِ برگشته. स «س» و ह «ه» است.',
            'श is "sh" and ष is a similar "sh" with the tongue curled back. स is "s" and ह is "h".',
          ),
        ],
      ),
      PStep(
        'hi6',
        'علامت‌های صدادار: صدادار چطور به بی‌صدا می‌چسبد',
        'Vowel marks: how a vowel attaches to a consonant',
        'صدادارهای مستقل فقط اولِ کلمه می‌آیند. وقتی صدادار بعد از یک بی‌صدا بیاید، به شکلِ یک «علامت» به آن می‌چسبد. این مهم‌ترین قدمِ هندی است.',
        'Independent vowels appear only at the start of a word. After a consonant, a vowel becomes a mark attached to it. This is the most important step.',
        [
          _t(
            'یعنی چه؟',
            'What does it mean?',
            'مثلاً क = «کَ». برای «کا» به‌جای کنار هم گذاشتنِ क و आ، علامتِ آ را به क می‌چسبانی: का.\nक = کَ ، का = کا ، की = کی ، को = کو.',
            'For example क = "ka". For "kaa" you do not write क + आ; you attach the mark of आ to क: का.\nक = ka, का = kaa, की = kee, को = ko.',
          ),
          _signs('۹ علامت (روی क)', 'The 9 marks (on क)',
              [for (final r in _hiM) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'جای علامت‌ها فرق دارد: ा ी ो ौ سمتِ راست، ु ू پایین، े ै بالا و ि سمتِ چپِ حرف می‌نشیند (اما بعد از حرف خوانده می‌شود: कि = ki).',
            'Marks sit in different places: ा ी ो ौ on the right, ु ू below, े ै above, and ि on the left of the letter (but is read after it: कि = ki).',
          ),
        ],
      ),
      PStep(
        'hi7',
        'کلمه بساز',
        'Build words',
        'حالا که حروف و علامت‌ها را می‌شناسی، کلمه می‌سازی.',
        'Now that you know letters and marks, build words.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. ترتیب مهم است: क + म = कम (کم)، ولی म + क = मक (معنی ندارد). «اَ»ی آخرِ کلمه معمولاً خوانده نمی‌شود: कम = kam.',
            'Put letters left to right and read the sounds in a row. Order matters: क + म = कम (little), but म + क = मक (no meaning). The final "a" is usually not pronounced: कम = kam.',
          ),
          _a('کلمه‌ها', 'Words', [
            const PItem('कम', 'kam', 'کم', 'little', 'क + म', 'क + म'),
            const PItem('घर', 'ghar', 'خانه', 'house', 'घ + र', 'घ + र'),
            const PItem('जल', 'jal', 'آب', 'water', 'ज + ल', 'ज + ल'),
            const PItem('फल', 'phal', 'میوه', 'fruit', 'फ + ल', 'फ + ल'),
            const PItem('नम', 'nam', 'نمناک', 'damp', 'न + म', 'न + म'),
            const PItem('रत', 'rat', 'مشغول / غرق', 'engaged', 'र + त', 'र + त'),
            const PItem('मन', 'man', 'ذهن / دل', 'mind', 'म + न', 'म + न'),
            const PItem('वन', 'van', 'جنگل', 'forest', 'व + न', 'व + न'),
            const PItem('धन', 'dhan', 'ثروت', 'wealth', 'ध + न', 'ध + न'),
            const PItem('तन', 'tan', 'بدن', 'body', 'त + न', 'त + न'),
          ]),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را از چپ به راست بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters left to right. A real word is played; otherwise it says the combination has no meaning.',
            const [
              PItem('क', 'ka', '', ''), PItem('म', 'ma', '', ''),
              PItem('घ', 'gha', '', ''), PItem('र', 'ra', '', ''),
              PItem('ज', 'ja', '', ''), PItem('ल', 'la', '', ''),
              PItem('फ', 'pha', '', ''), PItem('न', 'na', '', ''),
              PItem('त', 'ta', '', ''), PItem('ध', 'dha', '', ''),
              PItem('व', 'va', '', ''),
            ],
            const [
              PWord('कम', 'kam', 'کم', 'little'),
              PWord('घर', 'ghar', 'خانه', 'house'),
              PWord('जल', 'jal', 'آب', 'water'),
              PWord('फल', 'phal', 'میوه', 'fruit'),
              PWord('नम', 'nam', 'نمناک', 'damp'),
              PWord('रत', 'rat', 'مشغول', 'engaged'),
              PWord('मन', 'man', 'ذهن', 'mind'),
              PWord('वन', 'van', 'جنگل', 'forest'),
              PWord('धन', 'dhan', 'ثروت', 'wealth'),
              PWord('तन', 'tan', 'بدن', 'body'),
            ],
          ),
        ],
      ),
      PStep(
        'hi8',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، جمله هم می‌سازی.',
        'Now that you build words, you can build sentences.',
        [
          _t(
            'جمله در هندی',
            'A Hindi sentence',
            'ترتیب: فاعل + مفعول + فعل. فعل همیشه آخر می‌آید.',
            'Order: subject + object + verb. The verb always comes last.',
          ),
          _a('سه جمله', 'Three sentences', [
            const PItem('मैं छात्र हूँ', 'main chhātr hūn', 'من دانش‌آموزم', 'I am a student',
                '«من + دانش‌آموز + هستم»', '"I + student + am"'),
            const PItem('तुम शिक्षक हो', 'tum shikshak ho', 'تو معلمی', 'You are a teacher',
                '«تو + معلم + هستی»', '"you + teacher + are"'),
            const PItem('वह चावल खाता है', 'vah chāval khātā hai', 'او برنج می‌خورد', 'He eats rice',
                '«او + برنج + می‌خورد»', '"he + rice + eats"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'فعل با فاعل مطابقت می‌کند: «هستم» (hūn) برای «من»، «هستی» (ho) برای «تو»، «است» (hai) برای «او». فعلاً فقط ببین؛ بعداً یاد می‌گیری.',
            'The verb agrees with the subject: hūn for "I", ho for "you", hai for "he". For now just notice it.',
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

// ───────────────────────── ترکی ─────────────────────────
const List<String> _trL = [
  'A|«آ»|"ah"|Araba|araba|ماشین|car', 'B|«ب»|"b"|Baba|baba|پدر|father',
  'C|«ج»|"j"|Cam|cam|شیشه|glass', 'D|«د»|"d"|Deniz|deniz|دریا|sea',
  'E|«اِ»|"eh"|Elma|elma|سیب|apple', 'F|«ف»|"f"|Fıstık|fıstık|پسته|pistachio',
  'G|«گ»|"g"|Gül|gül|گل رز|rose', 'H|«ه»|"h"|Havlu|havlu|حوله|towel',
  'I|بین «ای» و «اُ»، لب صاف|between "ee" and "uh", lips flat|Işık|ışık|نور|light',
  'J|«ژ»|"zh"|Jandarma|jandarma|ژاندارم|gendarme', 'K|«ک»|"k"|Kitap|kitap|کتاب|book',
  'L|«ل»|"l"|Limon|limon|لیمو|lemon', 'M|«م»|"m"|Masa|masa|میز|table',
  'N|«ن»|"n"|Nar|nar|انار|pomegranate', 'O|«اُ»|"oh"|Okul|okul|مدرسه|school',
  'P|«پ»|"p"|Peynir|peynir|پنیر|cheese', 'R|«ر»|"r"|Rüzgar|rüzgâr|باد|wind',
  'S|«س»|"s"|Su|su|آب|water', 'T|«ت»|"t"|Tuz|tuz|نمک|salt',
  'U|«او»|"oo"|Uçak|uçak|هواپیما|airplane', 'V|«و»|"v"|Vazo|vazo|گلدان|vase',
  'Y|«ی»|"y"|Yol|yol|راه|road', 'Z|«ز»|"z"|Zeytin|zeytin|زیتون|olive',
];
const List<String> _trS = [
  'Ç|«چ»|"ch"|Çay|çay|چای|tea', 'Ş|«ش»|"sh"|Şeker|şeker|شکر|sugar',
  'Ğ|بی‌صدا (کشیدنِ صدادارِ قبلی)|silent (lengthens the previous vowel)|Dağ|dağ|کوه|mountain',
  'İ|«ای»|"ee"|İstanbul|İstanbul|استانبول|Istanbul',
  'Ö|«اُ» با لبِ گرد|"eu" (rounded lips)|Göz|göz|چشم|eye',
  'Ü|«او» با لبِ گرد|"ue" (rounded lips)|Üzüm|üzüm|انگور|grapes',
];

List<PStep> trDocSteps() => [
      PStep(
        'tr1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'ترکی با خطِ لاتین نوشته می‌شود و تقریباً هر حرف یک صدای ثابت دارد (برخلاف انگلیسی). پس خواندنش آسان است. ترکی ۲۹ حرف دارد؛ اینجا حروف اصلی را می‌بینی و حروف خاص در قدم بعد است.',
        'Turkish uses the Latin alphabet and almost every letter has one fixed sound (unlike English), so it is easy to read. It has 29 letters; here are the main ones and the special ones come next.',
        [
          _signs('۲۳ حرفِ اصلی', 'The 23 main letters',
              [for (final r in _trL) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'چند حرف با انگلیسی فرق دارند:\n• C در ترکی «ج» است (نه «ک» یا «س»).\n• J «ژ» است.\n• I (بدون نقطه) صدایی بین «ای» و «اُ» است، نه «آی».',
            'A few letters differ from English:\n• C is "j" (not "k" or "s").\n• J is "zh".\n• I (no dot) is a sound between "ee" and "uh", not "eye".',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو و بلند تکرار کن (سه بار). (صدا با کلمهٔ مثال پخش می‌شود.) بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). (The sound plays through the example word.) Then move on.',
          ),
        ],
      ),
      PStep(
        'tr2',
        'حروف خاصِ ترکی',
        'Special Turkish letters',
        'این شش حرف در انگلیسی نیستند ولی در ترکی خیلی رایج‌اند.',
        'These six letters do not exist in English but are very common in Turkish.',
        [
          _signs('۶ حرفِ خاص', 'The 6 special letters',
              [for (final r in _trS) _ko(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'Ğ («گِ نرم») در ترکیِ امروز صدا ندارد و فقط صدادارِ قبل از خودش را کشیده می‌کند: dağ ≈ «داآ».\nİ و I دو حرفِ جدا هستند: İ (با نقطه) = «ای» مثل İstanbul، و I (بدون نقطه) = صدای بین «ای» و «اُ» مثل Işık. این تفاوت را باید حفظ کنی.\nÖ و Ü با لبِ گرد گفته می‌شوند.',
            'Ğ ("soft g") is silent in modern Turkish and only lengthens the vowel before it: dağ ≈ "daa".\nİ and I are two different letters: İ (dotted) = "ee" as in İstanbul, I (dotless) = a sound between "ee" and "uh" as in Işık. Keep them apart.\nÖ and Ü are said with rounded lips.',
          ),
        ],
      ),
      PStep(
        'tr3',
        'قانون‌های صدا',
        'Sound rules',
        'چند قانونِ ساده تلفظ را آسان می‌کنند. فعلاً فقط با آن‌ها آشنا شو؛ با کلمهٔ بیشتر خودت الگو را حس می‌کنی.',
        'A few simple rules make pronunciation easier. For now just get familiar with them; the pattern comes with more words.',
        [
          _t(
            'قانون ۱: هماهنگیِ صدادارها',
            'Rule 1: vowel harmony',
            'صدادارهای ترکی دو دسته‌اند: «پشتی» (a ı o u) و «جلویی» (e i ö ü). در بیشترِ کلمه‌های ترکی همهٔ صدادارها از یک دسته‌اند، و پسوندها هم با آن هماهنگ می‌شوند.\nاستثنا: کلمه‌های قرضی مثل kitap (که هر دو دسته را دارد).',
            'Turkish vowels fall in two sets: back (a ı o u) and front (e i ö ü). In most native words all vowels are from one set, and suffixes follow them.\nException: loanwords such as kitap (which mixes both sets).',
          ),
          _a('هماهنگی در عمل', 'Harmony in practice', [
            _w('Araba', '«آرابا»', 'ماشین', 'car', 'a-a-a: همه «پشتی»', 'a-a-a: all back'),
            _w('Evler', '«اِولِر»', 'خانه‌ها', 'houses', 'e-e: همه «جلویی»', 'e-e: all front'),
            _w('Okul', '«اُکول»', 'مدرسه', 'school', 'o-u: همه «پشتی»', 'o-u: all back'),
            _w('Gözler', '«گوزلر»', 'چشم‌ها', 'eyes', 'ö-e: همه «جلویی»', 'ö-e: all front'),
          ]),
          _t(
            'قانون ۲: حرف Ğ — کشش',
            'Rule 2: the letter Ğ — lengthening',
            'Ğ صدا ندارد و صدادارِ قبلش را کشیده می‌کند. قدیم صدای «غ» داشت ولی در ترکیِ امروز فقط کشش مانده.',
            'Ğ has no sound and lengthens the vowel before it. It once sounded like "gh" but only the lengthening remains today.',
          ),
          _a('Ğ در عمل', 'Ğ in practice', [
            _w('Dağ', '«داآ»', 'کوه', 'mountain', 'a کشیده می‌شود', 'a is lengthened'),
            _w('Değil', '«دِیل»', 'نیست', 'is not', 'e کشیده می‌شود', 'e is lengthened'),
            _w('Oğul', '«اُوُل»', 'پسر', 'son', 'o کشیده می‌شود', 'o is lengthened'),
            _w('Öğretmen', '«اُرِتمِن»', 'معلم', 'teacher', 'ö کشیده می‌شود', 'ö is lengthened'),
          ]),
          _t(
            'قانون ۳: حرف K',
            'Rule 3: the letter K',
            'K کنارِ صدادارهای «جلویی» (e i ö ü) کمی نرم و کشیده به سمتِ «کی» گفته می‌شود و کنارِ «پشتی»‌ها (a ı o u) ته‌دهانی‌تر است.\nبرای شروع، همه را «ک» بخوان؛ فرقش را بعداً با گوش می‌گیری.',
            'Next to front vowels (e i ö ü) K is slightly softer, leaning to "ky", and next to back vowels (a ı o u) it is deeper.\nTo start, read all of them as "k"; you will catch the difference by ear later.',
          ),
          _a('K در عمل', 'K in practice', [
            _w('Kitap', '«کیتاپ»', 'کتاب', 'book', 'K نرم (کنار i)', 'soft K (next to i)'),
            _w('Kalem', '«کالِم»', 'مداد', 'pen', 'K ته‌دهانی (کنار a)', 'deep K (next to a)'),
            _w('Ekmek', '«اِکمِک»', 'نان', 'bread', 'K کنار e', 'K next to e'),
            _w('Renk', '«رِنک»', 'رنگ', 'color', 'K آخرِ کلمه', 'K at the end'),
            _w('Dükkan', '«دوکّان»', 'مغازه', 'shop', 'kk = K دوبرابر', 'kk = doubled K'),
          ]),
          _t(
            'قانون ۴: حرف L',
            'Rule 4: the letter L',
            'L کنارِ صدادارهای «جلویی» (e i ö ü) نازک و روشن است و کنارِ «پشتی»‌ها (a ı o u) ضخیم و تیره.\nبرای شروع، همه را «ل» بخوان؛ فرقش را بعداً با گوش می‌گیری.',
            'Next to front vowels (e i ö ü) L is thin and light; next to back vowels (a ı o u) it is thick and dark.\nTo start, read all as "l"; you will catch the difference by ear later.',
          ),
          _a('L در عمل', 'L in practice', [
            _w('Limon', '«لیمون»', 'لیمو', 'lemon', 'L نازک (i)', 'light L (i)'),
            _w('Gül', '«گول»', 'گل رز', 'rose', 'L نازک (ü)', 'light L (ü)'),
            _w('Yol', '«یول»', 'راه', 'road', 'L ضخیم (o)', 'dark L (o)'),
            _w('Kul', '«کول»', 'بنده', 'servant', 'L ضخیم (u)', 'dark L (u)'),
          ]),
        ],
      ),
      PStep(
        'tr4',
        'کلمه بساز',
        'Build words',
        'حالا که حروف و قانون‌ها را می‌شناسی، کلمه می‌سازی. چون هر حرف یک صدا دارد، کار ساده است.',
        'Now that you know letters and rules, build words. Since each letter has one sound, it is easy.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. ترتیب مهم است: K + A + P = Kap (ظرف)، ولی P + A + K = Pak (معنی ندارد).',
            'Put letters left to right and read the sounds in a row. Order matters: K + A + P = Kap (container), but P + A + K = Pak (no meaning).',
          ),
          _a('کلمه‌ها', 'Words', [
            _w('Kap', 'K + A + P', 'ظرف', 'container', '', ''),
            _w('Su', 'S + U', 'آب', 'water', '', ''),
            _w('Yol', 'Y + O + L', 'راه', 'road', '', ''),
            _w('Göz', 'G + Ö + Z', 'چشم', 'eye', '', ''),
            _w('Ev', 'E + V', 'خانه', 'house', '', ''),
            _w('At', 'A + T', 'اسب', 'horse', '', ''),
            _w('Ot', 'O + T', 'علف', 'grass', '', ''),
            _w('Uç', 'U + Ç', 'نوک / سر', 'tip', '', ''),
            _w('İp', 'İ + P', 'طناب', 'rope', '', ''),
          ]),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played; otherwise it says the combination has no meaning.',
            const [
              PItem('k', '«ک»', '', ''), PItem('a', '«آ»', '', ''),
              PItem('p', '«پ»', '', ''), PItem('s', '«س»', '', ''),
              PItem('u', '«او»', '', ''), PItem('y', '«ی»', '', ''),
              PItem('o', '«اُ»', '', ''), PItem('l', '«ل»', '', ''),
              PItem('g', '«گ»', '', ''), PItem('ö', '«اُ» لب گرد', '', ''),
              PItem('z', '«ز»', '', ''), PItem('e', '«اِ»', '', ''),
              PItem('v', '«و»', '', ''), PItem('t', '«ت»', '', ''),
              PItem('ç', '«چ»', '', ''), PItem('i', '«ای»', '', ''),
            ],
            const [
              PWord('kap', 'Kap', 'ظرف', 'container'),
              PWord('su', 'Su', 'آب', 'water'),
              PWord('yol', 'Yol', 'راه', 'road'),
              PWord('göz', 'Göz', 'چشم', 'eye'),
              PWord('ev', 'Ev', 'خانه', 'house'),
              PWord('at', 'At', 'اسب', 'horse'),
              PWord('ot', 'Ot', 'علف', 'grass'),
              PWord('uç', 'Uç', 'نوک', 'tip'),
              PWord('ip', 'İp', 'طناب', 'rope'),
            ],
          ),
        ],
      ),
      PStep(
        'tr5',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، جمله هم می‌سازی.',
        'Now that you build words, you can build sentences.',
        [
          _t(
            'جمله در ترکی',
            'A Turkish sentence',
            'ترتیب: فاعل + مفعول + فعل. فعل همیشه آخر می‌آید.',
            'Order: subject + object + verb. The verb always comes last.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Ben öğrenciyim.', '«بِن اُورِنجی‌یم»', 'من دانش‌آموزم', 'I am a student',
                '«من + دانش‌آموز + هستم»', '"I + student + am"'),
            _w('Sen öğretmensin.', '«سِن اُورِتمِن‌سین»', 'تو معلمی', 'You are a teacher',
                '«تو + معلم + هستی»', '"you + teacher + are"'),
            _w('O pirinç yer.', '«اُ پیرینچ یِر»', 'او برنج می‌خورد', 'He eats rice',
                '«او + برنج + می‌خورد»', '"he + rice + eats"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'فعل با فاعل مطابقت می‌کند: پسوندِ «‑im» (هستم) برای «من»، «‑sin» (هستی) برای «تو»، و برای «او» پسوندی نیست. فعلاً فقط ببین؛ بعداً یاد می‌گیری.',
            'The verb agrees with the subject: the suffix -im (am) for "I", -sin (are) for "you", and no suffix for "he". For now just notice it.',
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
