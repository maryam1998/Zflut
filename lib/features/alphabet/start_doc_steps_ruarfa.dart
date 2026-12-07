// 🧭 مسیرِ «روسی از صفر» (۷ قدم)، «عربی از صفر» (۷ قدم) و «فارسی از صفر» (۸ قدم)
// طبق فایل‌های متنیِ درس. قالب مثلِ ژاپنی/اسپانیایی/ترکی است (start_doc_steps.dart):
// هر قدم: «چرا این قدم؟» ← جدول (لمس = شنیدن) ← «نکتهٔ مهم» ← «کاری که باید بکنی».
// تمرینِ سه‌گزینه‌ای بعد از هر قدم خودکار از ردیف‌های جدول ساخته می‌شود.
// جدولِ نشانه‌ها (ref: 'sign'): نشانه | صدا | مثال (لمس = شنیدن) | معنی.
import 'start_path_model.dart';

PBlock _t(String hf, String he, String bf, String be) =>
    PBlock.text(hf, he, bf, be);

PBlock _a(String hf, String he, List<PItem> items,
        {String bf = '', String be = ''}) =>
    PBlock.audio(hf, he, items, bodyFa: bf, bodyEn: be);

PBlock _signs(String hf, String he, List<PItem> items) =>
    PBlock.table(hf, he, items, ref: 'sign');

/// ردیفِ جدولِ نشانه‌ها.
/// ۸ فیلد: «نشانه|صدا (فا)|صدا (en)|مثال|خوانش (فا)|خوانش (en)|معنی (فا)|معنی (en)»
/// ۷ فیلد: «نشانه|صدا (فا)|صدا (en)|مثال|خوانش (هر دو)|معنی (فا)|معنی (en)»
PItem _sg(String row) {
  final p = row.split('|');
  if (p.length == 7) {
    return PItem(p[0], p[1], '', '', '${p[3]}|${p[4]}|${p[5]}|${p[1]}',
        '${p[3]}|${p[4]}|${p[6]}|${p[2]}');
  }
  return PItem(p[0], p[1], '', '', '${p[3]}|${p[4]}|${p[6]}|${p[1]}',
      '${p[3]}|${p[5]}|${p[7]}|${p[2]}');
}

/// ردیفِ جدولِ «بشنو»: متن | خوانش | معنی | توضیح.
PItem _w(String t, String read, String fa, String en, String tf, String te) =>
    PItem(t, read, fa, en, tf, te);

/// کاشیِ «کلمه‌ساز»: شکل + صدا (فارسی) + صدا (لاتین).
PItem _u(String ch, String soundFa, String soundEn) =>
    PItem(ch, soundFa, '', soundEn);

// ═════════════════════════════════════════════════════════════════════
// روسی
// ═════════════════════════════════════════════════════════════════════

const List<String> _ruEasy = [
  'А|«آ»|"ah"|Арбуз|«آربوز»|arbuz|هندوانه|watermelon',
  'К|«ک»|"k"|Кот|«کُت»|kot|گربه|cat',
  'М|«م»|"m"|Мама|«ماما»|mama|مامان|mom',
  'О|«اُ» (با تکیه)|"o" (stressed)|Окно|«آکنُ»|okno|پنجره|window',
  'Т|«ت»|"t"|Торт|«تُرت»|tort|کیک|cake',
  'С|«س»|"s"|Сок|«سُک»|sok|آبمیوه|juice',
];

const List<String> _ruTricky = [
  'В|«و» (نه «ب»)|"v" (not "b")|Вода|«وادا»|voda|آب|water',
  'Е|«یه» (نه «ای»)|"ye"|Еда|«یِدا»|yeda|غذا|food',
  'Н|«ن» (نه «ه»)|"n" (not "h")|Нос|«نُس»|nos|بینی|nose',
  'Р|«ر» (نه «پ»)|"r" (not "p")|Рот|«رُت»|rot|دهان|mouth',
  'У|«او» (نه «ی»)|"oo" (not "y")|Ухо|«اوخا»|ukho|گوش|ear',
  'Х|«خ» (نه «ایکس»)|"kh" (not "x")|Хлеб|«خلیپ»|khleb|نان|bread',
];

const List<String> _ruNew = [
  'Б|«ب»|"b"|Брат|«برات»|brat|برادر|brother',
  'Г|«گ»|"g"|Глаз|«گلاس»|glaz|چشم|eye',
  'Д|«د»|"d"|Дом|«دُم»|dom|خانه|house',
  'Ж|«ژ»|"zh"|Жук|«ژوک»|zhuk|سوسک|beetle',
  'З|«ز»|"z"|Зима|«زیما»|zima|زمستان|winter',
  'И|«ای»|"ee"|Игра|«ایگرا»|igra|بازی|game',
  'Л|«ل»|"l"|Лампа|«لامپا»|lampa|لامپ|lamp',
  'П|«پ»|"p"|Папа|«پاپا»|papa|بابا|dad',
  'Ф|«ف»|"f"|Фрукт|«فروکت»|frukt|میوه|fruit',
];

const List<String> _ruRest = [
  'Ё|«یو»|"yo"|Ёлка|«یُلکا»|yolka|درخت کریسمس|fir tree',
  'Й|«ی» کوتاه|short "y"|Йогурт|«یُگورت»|yogurt|ماست|yogurt',
  'Ц|«تس»|"ts"|Цирк|«تسیرک»|tsirk|سیرک|circus',
  'Ч|«چ»|"ch"|Чай|«چای»|chay|چای|tea',
  'Ш|«ش»|"sh"|Школа|«شکُلا»|shkola|مدرسه|school',
  'Щ|«شچ» (ش نرم)|"shch" (soft sh)|Щука|«شُوکا»|shchuka|ماهی پایک|pike',
  'Ъ|صدا ندارد (علامتِ «سخت»)|silent ("hard sign")|Объект|«ابیِکت»|obyekt|شیء / هدف|object',
  'Ы|«ای» پشت‌دهانی (بینِ «ی» و «او»)|back "i" (between ee and oo)|Сыр|«سیر»|syr|پنیر|cheese',
  'Ь|صدا ندارد (علامتِ «نرم»)|silent ("soft sign")|Соль|«سُل»|solʹ|نمک|salt',
  'Э|«اِ»|"e"|Этаж|«اِتاش»|etazh|طبقه|floor',
  'Ю|«یو»|"yu"|Юг|«یوک»|yug|جنوب|south',
  'Я|«یا»|"ya"|Яблоко|«یابلکا»|yabloko|سیب|apple',
];

List<PStep> ruDocSteps() => [
      PStep(
        'ru1',
        'حروف و صدای اصلی — حروفِ آسان',
        'Letters and their main sounds — the easy ones',
        'اول باید بدانی هر حرف چه صدایی می‌دهد؛ بدون این نمی‌توانی کلمه بخوانی. روسی با خطِ سیریلیک نوشته می‌شود و ۳۳ حرف دارد. خبر خوب: هر حرف تقریباً همیشه یک صدای ثابت دارد (برخلاف انگلیسی). اول حروفی را یاد بگیر که شکلشان شبیه لاتین است و صدایشان هم تقریباً همان.',
        'First learn what sound each letter makes; without it you cannot read a word. Russian is written in Cyrillic and has 33 letters. Good news: almost every letter has one fixed sound (unlike English). Start with the letters that look Latin and sound about the same.',
        [
          _t(
            'مسیرِ کار',
            'The path',
            'حروفِ آسان ← حروفِ «فریب‌کار» (شبیهِ لاتین ولی با صدای دیگر) ← حروفِ کاملاً جدید ← حروفِ باقی‌مانده ← قانون‌های صدا ← کلمه ← جمله.\nهر قدم را که تمام کردی، برو قدمِ بعد.',
            'Easy letters, then "tricky" letters (look Latin, sound different), then brand-new letters, the remaining letters, sound rules, words and sentences.\nFinish each step before the next.',
          ),
          _signs('۶ حرفِ آسان', 'The 6 easy letters',
              [for (final r in _ruEasy) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'این شش حرف شکلشان شبیه لاتین است و صدایشان هم تقریباً همان؛ پس اول از این‌ها شروع کن تا اعتمادبه‌نفس بگیری.\nتوجه: О فقط وقتی تکیه دارد «اُ» است. در окно، О اول تکیه ندارد و «آ» می‌شود (قانونش در قدم ۵ است).',
            'These six letters look Latin and sound about the same, so start here to build confidence.\nNote: О is \"o\" only when stressed. The first О of окно has no stress and sounds \"ah\" (the rule is in step 5).',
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
        'ru2',
        'حروفِ «فریب‌کار»',
        'The "tricky" letters',
        'این حروف شکلشان شبیه لاتین است ولی صدایشان فرق دارد. خطرناک‌ترین حروف همین‌ها هستند، چون ممکن است اشتباه بخوانی.',
        'These letters look Latin but sound different. They are the most dangerous ones because you may misread them.',
        [
          _signs('۶ حرفِ فریب‌کار', 'The 6 tricky letters',
              [for (final r in _ruTricky) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• В «و» است، نه «ب».\n• Н «ن» است، نه «ه».\n• Р «ر» است، نه «پ».\n• У «او» است، نه «ی».\n• Х «خ» است، نه «ایکس».\n• Е «یه» است، نه «ای».\nاین شش حرف را باید با دقت حفظ کنی. با تکرارِ روزانه عادت می‌کنی.',
            '• В is \"v\", not \"b\".\n• Н is \"n\", not \"h\".\n• Р is \"r\", not \"p\".\n• У is \"oo\", not \"y\".\n• Х is \"kh\", not \"x\".\n• Е is \"ye\", not \"ee\".\nMemorize these six carefully. Daily repetition makes them automatic.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر حرف را بزن، بشنو و بلند تکرار کن. بعد تمرینِ پایین را انجام بده.',
            'Tap each letter, listen and repeat out loud. Then do the practice below.',
          ),
        ],
      ),
      PStep(
        'ru3',
        'حروفی که شکلشان کاملاً جدید است',
        'Letters with a completely new shape',
        'حالا حروفی را یاد بگیر که شکلشان کاملاً جدید است. این‌ها سخت‌ترند، ولی با تکرار یاد می‌گیری.',
        'Now learn the letters whose shape is completely new. They are harder, but repetition works.',
        [
          _signs('۹ حرفِ جدید', 'The 9 new letters',
              [for (final r in _ruNew) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'این حروف را باید با تکرار یاد بگیری. هر کدام را روی کاغذ بنویس و صدایش را بلند بگو؛ سه بار. بعد برو بعدی.',
            'Learn these by repetition. Write each one on paper and say its sound out loud, three times. Then move on.',
          ),
        ],
      ),
      PStep(
        'ru4',
        'حروفِ باقی‌مانده',
        'The remaining letters',
        'با این حروف، همهٔ ۳۳ حرفِ روسی را می‌شناسی.',
        'With these you know all 33 Russian letters.',
        [
          _signs('۱۲ حرفِ باقی‌مانده', 'The remaining 12 letters',
              [for (final r in _ruRest) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• Ъ و Ь صدا ندارند؛ فقط علامت‌اند و تلفظِ حرفِ کنارشان را عوض می‌کنند. فعلاً فقط بدان که وجود دارند.\n• Ё در نوشتار معمولاً بدونِ دو نقطه (Е) نوشته می‌شود، ولی صدایش «یو» است.\n• Щ یک «ش» نرم و کشیده است.',
            '• Ъ and Ь have no sound; they only change how the neighbouring letter is read. For now just know they exist.\n• Ё is usually written without its two dots (Е) but sounds \"yo\".\n• Щ is a soft, long \"sh\".',
          ),
        ],
      ),
      PStep(
        'ru5',
        'قانون‌های صدا',
        'Sound rules',
        'حالا که همهٔ حروف را می‌شناسی، چند قانونِ ساده تلفظ را آسان می‌کنند. این قانون‌ها مهم‌اند ولی ساده‌اند.',
        'Now that you know every letter, a few simple rules make pronunciation easy. They matter, but they are simple.',
        [
          _t(
            'قانون ۱: تکیهٔ کلمه — صداها را عوض می‌کند',
            'Rule 1: word stress changes the sounds',
            'هر کلمهٔ روسی یک بخشِ محکم‌تر (تکیه) دارد. صدادار در بخشِ تکیه‌دار واضح خوانده می‌شود و در بخش‌های دیگر ضعیف می‌شود.\nبرای مبتدی: فعلاً هر صدادار را واضح بخوان؛ ضعیف‌شدن را کم‌کم با گوش یاد می‌گیری.',
            'Every Russian word has one stronger part (the stress). A vowel is clear in the stressed part and gets weak elsewhere.\nFor a beginner: read each vowel clearly for now; you will pick up the weakening by ear.',
          ),
          _a('تکیه در عمل', 'Stress in practice', [
            _w('Молоко', 'malaKO', 'شیر', 'milk', '«مَلاکُ» — تکیه روی «ко»؛ دو О اول ضعیف‌اند (آ)', '"malaKO" — stress on "ko"; the first two O are weak (ah)'),
            _w('Хорошо', 'kharaSHO', 'خوب', 'good', '«خَراشُ» — تکیه روی «шо»؛ دو О اول ضعیف‌اند', '"kharaSHO" — stress on "sho"; the first two O are weak'),
            _w('Голова', 'galaVA', 'سر', 'head', '«گَلاوا» — تکیه روی «ва»؛ О اول و دوم ضعیف‌اند', '"galaVA" — stress on "va"; the first two O are weak'),
          ]),
          _t(
            'قانون ۲: حرف О — گاهی «آ» خوانده می‌شود',
            'Rule 2: the letter О — sometimes "ah"',
            'О در بخشِ تکیه‌دار «اُ» خوانده می‌شود. О در بخش‌های بدونِ تکیه «آ» خوانده می‌شود.\nچرا؟ این قانونِ «کاهشِ صدا» است: صدادارِ بدونِ تکیه ضعیف می‌شود.',
            'О is \"o\" in the stressed part and \"ah\" in unstressed parts.\nWhy? It is vowel reduction: an unstressed vowel gets weak.',
          ),
          _a('О در عمل', 'О in practice', [
            _w('Окно', 'okNO', 'پنجره', 'window', '«آکنُ» — О اول بدونِ تکیه ← «آ»؛ О آخر با تکیه ← «اُ»', '"aknO" — first О unstressed → "ah"; last О stressed → "o"'),
            _w('Молоко', 'malaKO', 'شیر', 'milk', '«مَلاکُ» — دو О اول «آ»، О آخر «اُ»', '"malaKO" — first two О "ah", last О "o"'),
            _w('Кот', 'KOT', 'گربه', 'cat', '«کُت» — О با تکیه ← «اُ»', '"kot" — stressed О → "o"'),
            _w('Сок', 'SOK', 'آبمیوه', 'juice', '«سُک» — О با تکیه ← «اُ»', '"sok" — stressed О → "o"'),
          ]),
          _t(
            'قانون ۳: حرف Е — گاهی «ای» خوانده می‌شود',
            'Rule 3: the letter Е — sometimes "ee"',
            'Е در بخشِ تکیه‌دار «یه» خوانده می‌شود. Е در بخش‌های بدونِ تکیه نزدیکِ «ای» خوانده می‌شود.\nچرا؟ دقیقاً مثلِ О: صدادارِ بدونِ تکیه ضعیف می‌شود.',
            'Е is \"ye\" in the stressed part and close to \"ee\" in unstressed parts.\nWhy? Exactly like О: an unstressed vowel gets weak.',
          ),
          _a('Е در عمل', 'Е in practice', [
            _w('Небо', 'NEbo', 'آسمان', 'sky', '«نِبا» — Е با تکیه ← «یه»', '"NYEba" — stressed Е → "ye"'),
            _w('Есть', 'YEST', 'خوردن / هست', 'to eat / there is', '«یِست» — Е با تکیه ← «یه»', '"yest" — stressed Е → "ye"'),
            _w('Телефон', 'tilyFON', 'تلفن', 'telephone', '«تیلیفُن» — Е اول بدونِ تکیه ← «ای»', '"tee-lee-FON" — first Е unstressed → "ee"'),
            _w('Еда', 'yiDA', 'غذا', 'food', '«ییدا» — Е بدونِ تکیه ← «ای»', '"yee-DA" — unstressed Е → "ee"'),
            _w('Море', 'MOrye', 'دریا', 'sea', '«مُری» — Е آخر بدونِ تکیه ← «ای»', '"MOree" — final Е unstressed → "ee"'),
          ]),
          _t(
            'قانون ۴: حرف Ь — نرم‌کردنِ حرفِ قبل',
            'Rule 4: the letter Ь — softening the previous letter',
            'Ь (نرم‌کننده) خودش صدا ندارد؛ فقط حرفِ بی‌صدای قبلش را نرم می‌کند.\nچرا؟ در روسی بعضی حروفِ بی‌صدا دو نسخه دارند: سخت و نرم. Ь نشان می‌دهد حرفِ قبلش نرم است.\nبرای مبتدی: فعلاً Ь را نادیده بگیر؛ فقط بدان که وجود دارد.',
            'Ь (the soft sign) has no sound of its own; it only softens the consonant before it.\nWhy? Some Russian consonants come in two versions: hard and soft. Ь marks the soft one.\nFor a beginner: ignore Ь for now; just know it exists.',
          ),
          _a('Ь در عمل', 'Ь in practice', [
            _w('Соль', 'solʹ', 'نمک', 'salt', '«سُل» — Л نرم می‌شود', '"sol" — the L is soft'),
            _w('Боль', 'bolʹ', 'درد', 'pain', '«بُل» — Л نرم می‌شود', '"bol" — the L is soft'),
            _w('Моль', 'molʹ', 'بیدِ لباس', 'moth', '«مُل» — Л نرم می‌شود', '"mol" — the L is soft'),
            _w('Уголь', 'ugolʹ', 'زغال', 'coal', '«اوگَل» — Л نرم می‌شود', '"OO-gol" — the L is soft'),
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
        'ru6',
        'کلمه بساز',
        'Build words',
        'حالا که حروف و قانون‌ها را می‌شناسی، می‌توانی کلمه بسازی. چون هر حرف یک صدای ثابت دارد، کار ساده است.',
        'Now that you know the letters and rules, you can build words. Since each letter has one fixed sound, it is easy.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار و صداها را پشتِ سرِ هم بخوان.\nترتیب مهم است: Д + О + М = Дом (خانه)، ولی М + О + Д = Мод (معنی ندارد).',
            'Put the letters left to right and read the sounds in a row.\nOrder matters: Д + О + М = Дом (house), but М + О + Д = Мод (no meaning).',
          ),
          _a('۱۰ کلمهٔ ساده', '10 simple words', [
            _w('Дом', 'Д + О + М', 'خانه', 'house', '«دُم»', '"dom"'),
            _w('Кот', 'К + О + Т', 'گربه', 'cat', '«کُت»', '"kot"'),
            _w('Сок', 'С + О + К', 'آبمیوه', 'juice', '«سُک»', '"sok"'),
            _w('Сыр', 'С + Ы + Р', 'پنیر', 'cheese', '«سیر»', '"syr"'),
            _w('Мак', 'М + А + К', 'خشخاش', 'poppy', '«ماک»', '"mak"'),
            _w('Рак', 'Р + А + К', 'خرچنگ', 'crab', '«راک»', '"rak"'),
            _w('Лук', 'Л + У + К', 'پیاز', 'onion', '«لوک»', '"look"'),
            _w('Сон', 'С + О + Н', 'خواب', 'sleep / dream', '«سُن»', '"son"'),
            _w('Нос', 'Н + О + С', 'بینی', 'nose', '«نُس»', '"nos"'),
            _w('Брат', 'Б + Р + А + Т', 'برادر', 'brother', '«برات»', '"brat"'),
          ]),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر ترکیب درست بود، صدایش پخش می‌شود و معنی‌اش را می‌بینی. اگر غلط بود، می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. If the combination is a real word it plays and shows its meaning; otherwise it says the combination has no meaning.',
            [
              _u('а', '«آ»', 'ah'), _u('б', '«ب»', 'b'),
              _u('д', '«د»', 'd'), _u('к', '«ک»', 'k'),
              _u('л', '«ل»', 'l'), _u('м', '«م»', 'm'),
              _u('н', '«ن»', 'n'), _u('о', '«اُ»', 'o'),
              _u('р', '«ر»', 'r'), _u('с', '«س»', 's'),
              _u('т', '«ت»', 't'), _u('у', '«او»', 'oo'),
              _u('ы', '«ای» پشتی', 'back i'),
            ],
            const [
              PWord('дом', 'Дом', 'خانه', 'house', 'Д + О + М', 'Д + О + М'),
              PWord('кот', 'Кот', 'گربه', 'cat', 'К + О + Т', 'К + О + Т'),
              PWord('сок', 'Сок', 'آبمیوه', 'juice', 'С + О + К', 'С + О + К'),
              PWord('сыр', 'Сыр', 'پنیر', 'cheese', 'С + Ы + Р', 'С + Ы + Р'),
              PWord('мак', 'Мак', 'خشخاش', 'poppy', 'М + А + К', 'М + А + К'),
              PWord('рак', 'Рак', 'خرچنگ', 'crab', 'Р + А + К', 'Р + А + К'),
              PWord('лук', 'Лук', 'پیاز', 'onion', 'Л + У + К', 'Л + У + К'),
              PWord('сон', 'Сон', 'خواب', 'sleep / dream', 'С + О + Н', 'С + О + Н'),
              PWord('нос', 'Нос', 'بینی', 'nose', 'Н + О + С', 'Н + О + С'),
              PWord('брат', 'Брат', 'برادر', 'brother', 'Б + Р + А + Т', 'Б + Р + А + Т'),
              PWord('мама', 'Мама', 'مامان', 'mom', 'М + А + М + А', 'М + А + М + А'),
              PWord('торт', 'Торт', 'کیک', 'cake', 'Т + О + Р + Т', 'Т + О + Р + Т'),
              PWord('рот', 'Рот', 'دهان', 'mouth', 'Р + О + Т', 'Р + О + Т'),
            ],
          ),
        ],
      ),
      PStep(
        'ru7',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در روسی ترتیبِ مشخصی دارد.',
        'Now that you build words, you can build sentences. A Russian sentence has a clear order.',
        [
          _t(
            'جمله در روسی',
            'A Russian sentence',
            'ترتیب: فاعل + فعل + مفعول؛ یعنی اول می‌گویی چه کسی، بعد چه کاری، بعد چه چیزی. (برخلاف فارسی که فعل آخر می‌آید.)',
            'Order: subject + verb + object: first who, then the action, then what. (Unlike Persian, where the verb comes last.)',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Я студент.', 'ya stuDENT', 'من دانشجو هستم', 'I am a student',
                '«یا ستودِنت» — «من + دانشجو» (فعلِ «هستم» حذف می‌شود)', '"I + student" (the verb "am" is dropped)'),
            _w('Ты учитель.', 'ty uCHItelʹ', 'تو معلم هستی', 'You are a teacher',
                '«تی اوچیتِل» — «تو + معلم»', '"you + teacher"'),
            _w('Он ест рис.', 'on yest ris', 'او برنج می‌خورد', 'He eats rice',
                '«اُن یِست ریس» — «او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در روسی فعلِ «هستم» (быть) در زمانِ حال معمولاً حذف می‌شود. یعنی می‌گویند «من دانشجو»، نه «من دانشجو هستم». برای فارسی‌زبان‌ها عجیب است، ولی در روسی طبیعی است.',
            'In Russian the verb \"to be\" (быть) is usually dropped in the present tense. They say \"I student\", not \"I am a student\". It feels odd at first but is natural in Russian.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این هفت قدم چه؟',
            'What next',
            'حالا ۳۳ حرفِ روسی را می‌شناسی، ۶ حرفِ «فریب‌کار» را بلدی، ۴ قانونِ مهمِ صدا (تکیه، О، Е، Ь) را می‌دانی و می‌توانی کلمه و جمله بسازی.\nقدم‌های بعدی: تکیهٔ کامل، صدادارهای ضعیف، صرفِ فعل، حالت‌های اسم (cases)، جمله‌های پیچیده‌تر و خواندنِ متن‌های ساده.\nهر روز ۱۰ دقیقه بهتر از هفته‌ای یک ساعت است.',
            'You now know the 33 letters, the 6 tricky ones, the 4 key sound rules (stress, О, Е, Ь), and you can build words and sentences.\nNext: full stress, weak vowels, verb conjugation, noun cases, longer sentences and simple texts.\n10 minutes every day beats one hour a week.',
          ),
        ],
      ),
    ];

// ═════════════════════════════════════════════════════════════════════
// عربی
// ═════════════════════════════════════════════════════════════════════

const List<String> _arA = [
  'ب|«ب»|"b"|باب|bāb|در|door',
  'ت|«ت»|"t"|تمر|tamr|خرما|dates',
  'ث|«ث» (مثل ث در «ثواب»)|"th" as in think|ثوب|thawb|لباس|garment',
  'ج|«ج»|"j"|جمل|jamal|شتر|camel',
  'ح|«ح» (ه از ته گلو)|deep breathy "h"|حجر|ḥajar|سنگ|stone',
  'خ|«خ»|"kh"|خبز|khubz|نان|bread',
  'د|«د»|"d"|دار|dār|خانه|house',
  'ذ|«ذ» (مثل ذ در «ذهب»)|"th" as in this|ذهب|dhahab|طلا|gold',
  'ر|«ر»|"r"|رأس|raʾs|سر|head',
  'ز|«ز»|"z"|زهر|zahr|گل|flower',
];

const List<String> _arB = [
  'س|«س»|"s"|سمك|samak|ماهی|fish',
  'ش|«ش»|"sh"|شمس|shams|خورشید|sun',
  'ص|«ص»|emphatic "s"|صبر|ṣabr|صبر|patience',
  'ض|«ض»|emphatic "d"|ضوء|ḍawʾ|نور|light',
  'ط|«ط»|emphatic "t"|طير|ṭayr|پرنده|bird',
  'ظ|«ظ»|emphatic "dh"|ظل|ẓill|سایه|shadow',
  'ع|«ع»|"ʿ" (from the throat)|عين|ʿayn|چشم|eye',
  'غ|«غ»|"gh"|غيم|ghaym|ابر|cloud',
  'ف|«ف»|"f"|فم|fam|دهان|mouth',
  'ق|«ق»|deep "q"|قمر|qamar|ماه|moon',
  'ك|«ک»|"k"|كتاب|kitāb|کتاب|book',
  'ل|«ل»|"l"|ليل|layl|شب|night',
  'م|«م»|"m"|ماء|māʾ|آب|water',
  'ن|«ن»|"n"|نور|nūr|نور|light',
  'ه|«ه»|"h"|هواء|hawāʾ|هوا|air',
  'و|«و»|"w"|ولد|walad|پسر|boy',
  'ي|«ی»|"y"|يد|yad|دست|hand',
  'ء|«ء» (همزه)|hamza (glottal stop)|سماء|samāʾ|آسمان|sky',
];

// «شکل|صدا و جای حرف (فا)|صدا و جای حرف (en)|مثال|خوانش|معنی (فا)|معنی (en)»
const List<String> _arForms = [
  'ب|«ب» — تنها|"b" — alone|ب|b|—|—',
  'بـ|«ب» — اول کلمه|"b" — start|باب|bāb|در|door',
  'ـبـ|«ب» — وسط کلمه|"b" — middle|كبش|kabsh|قوچ|ram',
  'ـب|«ب» — آخر کلمه|"b" — end|قلب|qalb|قلب|heart',
  'د|«د» — تنها|"d" — alone|د|d|—|—',
  'ـد|«د» — آخر کلمه|"d" — end|ورد|ward|گل سرخ|rose',
];

List<PStep> arDocSteps() => [
      PStep(
        'ar1',
        'حروف و صدای اصلی — گروه اول',
        'Letters and their main sounds — group 1',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. بدون این، نمی‌توانی کلمه بخوانی. عربی ۲۸ حرف دارد. اول حروفی را یاد بگیر که در فارسی هم هستند (این‌ها آسان‌ترین هستند).',
        'First learn what sound each letter makes. Without this you cannot read words. Arabic has 28 letters. Start with the letters that also exist in Persian (the easiest ones).',
        [
          _t(
            'قبل از شروع: یک چیز را بدان',
            'Before you start',
            'عربی با خط عربی نوشته می‌شود. این خط با انگلیسی فرق دارد، ولی سخت نیست. یک ویژگی مهم دارد:\nحروف عربی به هم می‌چسبند. یعنی وقتی حروف کنار هم می‌نشینند، شکلشان عوض می‌شود. مثل «ب» که در اول کلمه «بـ» می‌شود، در وسط «ـبـ» و در آخر «ـب».\nخبر خوب: عربی تقریباً همیشه یک حرف یک صدا می‌دهد. برخلاف انگلیسی که C هم «ک» است هم «س»، در عربی هر حرف یک صدای ثابت دارد.\nولی چند چیز خاص دارد: ۲۸ حرف دارد، حروف به هم می‌چسبند و شکلشان عوض می‌شود، چند صدا دارد که در انگلیسی نیست (مثل ع، ح، ق، ط)، و حرکت‌ها (فتحه، کسره، ضمه) صداهای کوتاه را نشان می‌دهند.\nمسیر یادگیری: اول حروف و صدای اصلی ← بعد شکل‌های حرف (اول/وسط/آخر) ← بعد حرکت‌ها ← بعد کلمه ← بعد جمله. دقیقاً به همین ترتیب. هر قدم را که تمام کردی، برو قدم بعد.',
            'Arabic is written in the Arabic script. It differs from English but is not hard. One important feature:\nArabic letters join. When letters sit side by side their shape changes, like ب which becomes بـ at the start, ـبـ in the middle and ـب at the end.\nGood news: in Arabic almost every letter has one fixed sound. Unlike English where C is both "k" and "s", each Arabic letter has a fixed sound.\nBut it has a few special things: 28 letters, letters join and change shape, some sounds do not exist in English (like ع, ح, ق, ط), and the vowel marks (fatha, kasra, damma) show the short vowels.\nThe path: letters and main sounds, then letter shapes (start/middle/end), then vowel marks, then words, then sentences. In exactly this order. Finish a step, then go to the next.',
          ),
          _signs('۱۰ حرفِ اول', 'The first 10 letters',
              [for (final r in _arA) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ح، خ، ث، ذ صداهایی دارند که در فارسی هم هستند، ولی در انگلیسی نیستند. ح صدای «ه» از ته گلو است. خ مثل «خ» فارسی. ث مثل «ث» در «ثواب». ذ مثل «ذ» در «ذهب».',
            'ح, خ, ث, ذ have sounds that exist in Persian but not in English. ح is an "h" from the back of the throat. خ is like Persian "kh". ث is like ث in "ثواب" (English "th" in think). ذ is like ذ in "ذهب" (English "th" in this).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو، بلند تکرار کن. سه بار. (صدا با کلمهٔ مثال پخش می‌شود.) بعد بنویسش. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). (The sound plays through the example word.) Then write it. Then move on.',
          ),
        ],
      ),
      PStep(
        'ar2',
        'حروف باقی‌مانده',
        'The remaining letters',
        'چون ۱۰ حرف اول را یاد گرفتی، حالا ۱۸ حرف باقی‌مانده را یاد بگیر. با این‌ها، همهٔ حروف عربی را می‌شناسی.',
        'Since you learned the first 10 letters, now learn the remaining 18. With these you know all the Arabic letters.',
        [
          _signs('۱۸ حرفِ بعدی', 'The next 18',
              [for (final r in _arB) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'ع، ح، ق، ط، ص، ض، ظ صداهایی دارند که در انگلیسی نیستند، ولی در فارسی هستند. اگر فارسی بلد باشی، این‌ها را می‌شناسی. اگر نه، باید با گوش یاد بگیری.',
            'ع, ح, ق, ط, ص, ض, ظ have sounds that do not exist in English but do in Persian. If you know Persian you already know them. If not, you have to learn them by ear.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'همان کارِ قدمِ قبل: بزن، بشنو، تکرار کن، بنویس. بعد تمرینِ پایین را انجام بده.',
            'Same as the last step: tap, listen, repeat, write. Then do the practice below.',
          ),
        ],
      ),
      PStep(
        'ar3',
        'شکل‌های حرف — چطور حروف به هم می‌چسبند',
        'Letter shapes — how letters join',
        'حالا که همهٔ حروف را می‌شناسی، باید بدانی که در عربی حروف تنها نمی‌آیند. به هم می‌چسبند و شکلشان عوض می‌شود. این مهم‌ترین قدم عربی است.',
        'Now that you know all the letters, learn that in Arabic letters do not stand alone. They join and change shape. This is the most important Arabic step.',
        [
          _t(
            'هر حرف چهار شکل دارد',
            'Every letter has four shapes',
            '• تنها (وقتی تنهاست)\n• اول (وقتی اول کلمه است)\n• وسط (وقتی وسط کلمه است)\n• آخر (وقتی آخر کلمه است)',
            '• alone (when it stands alone)\n• start (at the beginning of a word)\n• middle (in the middle of a word)\n• end (at the end of a word)',
          ),
          _signs('شکل‌های حرفِ «ب» و «د»', 'The shapes of ب and د',
              [for (final r in _arForms) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'بعضی حروف فقط از یک طرف می‌چسبند (مثل ا، د، ذ، ر، ز، و). این‌ها شکل وسط و اول ندارند. فقط تنها و آخر دارند.',
            'Some letters join from one side only (like ا, د, ذ, ر, ز, و). They have no start or middle shape. They only have alone and end.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) هر حرف را در چهار شکلش ببین. ۲) صدایش را بشنو (صدا عوض نمی‌شود، فقط شکل عوض می‌شود). ۳) هر شکل را روی کاغذ بنویس. ۴) بعد برو حرف بعدی.',
            '1) See each letter in its four shapes. 2) Hear it (the sound does not change, only the shape). 3) Write each shape on paper. 4) Move to the next letter.',
          ),
        ],
      ),
      PStep(
        'ar4',
        'حرکت‌ها — صداهای کوتاه',
        'Vowel marks — the short sounds',
        'حالا که حروف و شکل‌هایشان را می‌شناسی، باید بدانی که در عربی، حروف بی‌صدا به تنهایی صدا نمی‌دهند. باید حرکت داشته باشند. حرکت‌ها صداهای کوتاه هستند.',
        'Now that you know the letters and their shapes, learn that in Arabic a consonant alone gives no full sound. It needs a mark. The marks are the short vowels.',
        [
          _t(
            'یعنی چه؟',
            'What does it mean?',
            'در عربی، هر حرف بی‌صدا یک حرکت دارد که صدایش را کامل می‌کند. سه حرکت اصلی هست: فتحه («اَ»)، کسره («اِ») و ضمه («اُ»).',
            'In Arabic every consonant has a mark that completes its sound. There are three main marks: fatha ("a"), kasra ("i") and damma ("u").',
          ),
          _a('سه حرکتِ اصلی', 'The three main marks', [
            _w('بَ', 'ba', 'فتحه', 'fatha', 'صدای «اَ»', 'sound "a"'),
            _w('بِ', 'bi', 'کسره', 'kasra', 'صدای «اِ»', 'sound "i"'),
            _w('بُ', 'bu', 'ضمه', 'damma', 'صدای «اُ»', 'sound "u"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'حرکت‌ها معمولاً در نوشتار عربی نوشته نمی‌شوند (مثل فارسی). ولی برای یادگیری، نوشته می‌شوند.',
            'The marks are usually not written in everyday Arabic (like in Persian). But for learning they are written.',
          ),
          _a('مثال کامل', 'Full examples', [
            _w('كَتَبَ', 'kataba', 'نوشت', 'he wrote', 'بدون حرکت: كتب', 'unmarked: كتب'),
            _w('عِلْم', 'ʿilm', 'علم', 'knowledge', 'بدون حرکت: علم', 'unmarked: علم'),
            _w('سَمِعَ', 'samiʿa', 'شنید', 'he heard', 'بدون حرکت: سمع', 'unmarked: سمع'),
            _w('خَرَجَ', 'kharaja', 'بیرون رفت', 'he went out', 'بدون حرکت: خرج', 'unmarked: خرج'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) هر حرکت را ببین. ۲) صدایش را بشنو. ۳) با یک حرف ترکیب کن و بخوان (مثل «بَ»، «بِ»، «بُ»). ۴) بعد برو حرکت بعدی.',
            '1) See each mark. 2) Hear it. 3) Combine it with a letter and read (like ba, bi, bu). 4) Move to the next mark.',
          ),
        ],
      ),
      PStep(
        'ar5',
        'قانون‌های صدا',
        'Sound rules',
        'حالا که حروف، شکل‌ها و حرکت‌ها را می‌شناسی، باید بدانی که چند قانون ساده در عربی هست که تلفظ را آسان می‌کند.',
        'Now that you know letters, shapes and marks, learn a few simple Arabic rules that make pronunciation easier.',
        [
          _t(
            'قانون ۱: حرف «ا» — صدادار کشیده',
            'Rule 1: the letter ا — the long vowel',
            'قانون ساده: ا در عربی صدا ندارد. فقط حرف قبلش را کشیده می‌کند. صدایش «آ» است.\nچرا؟ ا یک حرف «کشش» است. مثل الف در فارسی.',
            'Simple rule: ا has no sound of its own in Arabic. It only lengthens the letter before it. Its sound is a long "aa".\nWhy? ا is a "lengthening" letter, like alef in Persian.',
          ),
          _a('ا در عمل', 'ا in practice', [
            _w('باب', 'bāb', 'در', 'door', 'ا بعد از ب، ب را کشیده می‌کند', 'ا after ب lengthens it'),
            _w('دار', 'dār', 'خانه', 'house', 'ا بعد از د، د را کشیده می‌کند', 'ا after د lengthens it'),
            _w('مال', 'māl', 'مال', 'wealth', 'ا بعد از م، م را کشیده می‌کند', 'ا after م lengthens it'),
          ]),
          _t(
            'قانون ۲: حرف «و» — دو نقش',
            'Rule 2: the letter و — two roles',
            'قانون ساده: و در عربی دو نقش دارد: گاهی «و» (بی‌صدا) است، گاهی «او» (کشیده).\nچرا؟ و مثل ا و ی یک حرف «کشش» است. وقتی بعد از حرف بی‌صدا بیاید، آن را کشیده می‌کند.',
            'Simple rule: و has two roles in Arabic: sometimes "w" (a consonant), sometimes a long "oo".\nWhy? و, like ا and ي, is a "lengthening" letter. After a consonant it lengthens it.',
          ),
          _a('و در عمل', 'و in practice', [
            _w('ولد', 'walad', 'پسر', 'boy', 'و «و» است (اول کلمه)', 'و is "w" (word start)'),
            _w('نور', 'nūr', 'نور', 'light', 'و «او» است (کشیده)', 'و is long "oo"'),
            _w('يوم', 'yawm', 'روز', 'day', 'و «او» است (کشیده)', 'و is long "oo"'),
          ]),
          _t(
            'قانون ۳: حرف «ي» — دو نقش',
            'Rule 3: the letter ي — two roles',
            'قانون ساده: ي در عربی دو نقش دارد: گاهی «ی» (بی‌صدا) است، گاهی «ای» (کشیده).\nچرا؟ دقیقاً مثل و. ي هم یک حرف «کشش» است.',
            'Simple rule: ي has two roles in Arabic: sometimes "y" (a consonant), sometimes a long "ee".\nWhy? Exactly like و. ي is also a "lengthening" letter.',
          ),
          _a('ي در عمل', 'ي in practice', [
            _w('يد', 'yad', 'دست', 'hand', 'ي «ی» است (اول کلمه)', 'ي is "y" (word start)'),
            _w('ليل', 'layl', 'شب', 'night', 'ي «ای» است (کشیده)', 'ي is long "ee"'),
            _w('بيت', 'bayt', 'خانه', 'house', 'ي «ای» است (کشیده)', 'ي is long "ee"'),
          ]),
          _t(
            'قانون ۴: «ال» — حرف تعریف',
            'Rule 4: ال — the definite article',
            'قانون ساده: «ال» در عربی یعنی «the» در انگلیسی. ولی تلفظش بسته به حرف بعدی عوض می‌شود.\nچرا؟ این یک قانون قدیمی عربی است. بعضی حروف «شمسی» هستند (ل خوانده نمی‌شود)، بعضی «قمری» (ل خوانده می‌شود).\nنکتهٔ مهم: برای مبتدی، فعلاً همیشه «ال» را «ال» بخوان. تفاوت شمسی/قمری را بعداً یاد می‌گیری.',
            'Simple rule: «ال» means "the" in English. But its pronunciation changes with the next letter.\nWhy? This is an old Arabic rule. Some letters are "sun" letters (the ل is not read), some are "moon" letters (the ل is read).\nImportant: as a beginner, for now always read «ال» as "al". You learn the sun/moon difference later.',
          ),
          _a('ال در عمل', 'ال in practice', [
            _w('القمر', 'al-qamar', 'ماه', 'the moon', 'ل خوانده می‌شود (قمری)', 'ل is read (moon letter)'),
            _w('الشمس', 'ash-shams', 'خورشید', 'the sun', 'ل خوانده نمی‌شود (شمسی)', 'ل is not read (sun letter)'),
            _w('الكتاب', 'al-kitāb', 'کتاب', 'the book', 'ل خوانده می‌شود (قمری)', 'ل is read (moon letter)'),
            _w('النور', 'an-nūr', 'نور', 'the light', 'ل خوانده نمی‌شود (شمسی)', 'ل is not read (sun letter)'),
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
        'ar6',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، شکل‌ها، حرکت‌ها و قانون‌ها را می‌شناسی، می‌توانی کلمه بسازی. عربی ساده‌تر از انگلیسی است، چون هر حرف یک صدا دارد.',
        'Now that you know letters, shapes, marks and rules, you can build words. Arabic is simpler than English because each letter has one sound.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از راست به چپ کنار هم بگذار. صداها را پشت سر هم بخوان.\nنکتهٔ مهم: ترتیب مهم است، ولی از راست به چپ. یعنی اول حرف سمت راست را می‌خوانی، بعد وسط، بعد چپ.',
            'Put letters side by side from right to left. Read the sounds in a row.\nImportant: order matters, but right to left. You read the rightmost letter first, then the middle, then the left.',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب (از راست به چپ) بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود و معنی‌اش را می‌بینی. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order (right to left). A real word is played and its meaning shown; otherwise it says the combination has no meaning.',
            [
              _u('ك', '«ک»', 'k'), _u('ت', '«ت»', 't'), _u('ب', '«ب»', 'b'),
              _u('ع', '«ع»', 'ʿ'), _u('ل', '«ل»', 'l'), _u('م', '«م»', 'm'),
              _u('س', '«س»', 's'), _u('خ', '«خ»', 'kh'), _u('ر', '«ر»', 'r'),
              _u('ج', '«ج»', 'j'), _u('د', '«د»', 'd'), _u('ق', '«ق»', 'q'),
              _u('ي', '«ی»', 'y / ī'), _u('ن', '«ن»', 'n'),
              _u('و', '«و»', 'w / ū'), _u('ف', '«ف»', 'f'),
            ],
            const [
              PWord('كتب', 'kataba', 'نوشت', 'he wrote'),
              PWord('علم', 'ʿilm', 'علم', 'knowledge'),
              PWord('سمع', 'samiʿa', 'شنید', 'he heard'),
              PWord('خرج', 'kharaja', 'بیرون رفت', 'he went out'),
              PWord('درس', 'dars', 'درس', 'lesson'),
              PWord('قلم', 'qalam', 'قلم', 'pen'),
              PWord('بيت', 'bayt', 'خانه', 'house'),
              PWord('نور', 'nūr', 'نور', 'light'),
              PWord('يد', 'yad', 'دست', 'hand'),
              PWord('فم', 'fam', 'دهان', 'mouth'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('كتب', 'ك + ت + ب', 'نوشت', 'he wrote', '', ''),
            _w('علم', 'ع + ل + م', 'علم', 'knowledge', '', ''),
            _w('سمع', 'س + م + ع', 'شنید', 'he heard', '', ''),
            _w('خرج', 'خ + ر + ج', 'بیرون رفت', 'he went out', '', ''),
            _w('درس', 'د + ر + س', 'درس', 'lesson', '', ''),
            _w('قلم', 'ق + ل + م', 'قلم', 'pen', '', ''),
            _w('بيت', 'ب + ي + ت', 'خانه', 'house', '', ''),
            _w('نور', 'ن + و + ر', 'نور', 'light', '', ''),
            _w('يد', 'ي + د', 'دست', 'hand', '', ''),
            _w('فم', 'ف + م', 'دهان', 'mouth', '', ''),
          ]),
        ],
      ),
      PStep(
        'ar7',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در عربی ترتیب خاصی دارد.',
        'Now that you build words, you can build sentences. An Arabic sentence has a specific order.',
        [
          _t(
            'جمله در عربی',
            'An Arabic sentence',
            'جمله در عربی این‌طور ساخته می‌شود: فعل + فاعل + مفعول. یعنی اول می‌گویی چه کاری، بعد چه کسی، بعد چه چیزی. (برخلاف فارسی که فاعل اول می‌آید.)',
            'An Arabic sentence is built like this: verb + subject + object. First the action, then who, then what. (Unlike Persian, where the subject comes first.)',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('أنا طالب.', 'ana talib.', 'من دانش‌آموزم', 'I am a student',
                '«من + دانش‌آموز» (فعل «هستم» حذف می‌شود)', '"I + student" (the verb "am" is dropped)'),
            _w('أنت معلم.', 'anta muallim.', 'تو معلمی', 'You are a teacher',
                '«تو + معلم»', '"you + teacher"'),
            _w('هو يأكل الأرز.', 'huwa yakul al-aruz.', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در عربی، فعل «هستم» (يكون) در زمان حال معمولاً حذف می‌شود. یعنی «من دانش‌آموز» می‌گویند، نه «من دانش‌آموز هستم». این برای فارسی‌زبان‌ها عجیب است، ولی در عربی طبیعی است.',
            'In Arabic the verb "to be" (يكون) is usually dropped in the present tense. They say "I student", not "I am a student". This feels odd for Persian speakers but is natural in Arabic.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این هفت قدم چه؟',
            'What next',
            'حالا: ۲۸ حرف عربی را می‌شناسی، شکل‌های هر حرف (اول/وسط/آخر) را بلدی، ۳ حرکت اصلی را می‌شناسی (فتحه، کسره، ضمه)، ۴ قانون مهم صدا را می‌شناسی (ا، و، ي، ال)، می‌توانی کلمه بسازی، می‌توانی جمله بسازی.\nاین تازه شروع است. قدم‌های بعدی: حرکت‌های بیشتر (سکون، تشدید، تنوین)، همزه، صرف فعل، جمله‌های پیچیده‌تر، خواندن متن‌های ساده.\nولی همین هفت قدم، پایهٔ همه چیز است. اگر این هفت قدم را محکم یاد بگیری، بقیه‌اش آسان می‌شود.',
            'Now you know the 28 Arabic letters, the shapes of each letter (start/middle/end), the 3 main marks (fatha, kasra, damma), the 4 key sound rules (ا, و, ي, ال), and you can build words and sentences.\nThis is only the beginning. Next: more marks (sukun, shadda, tanwin), hamza, verb conjugation, more complex sentences, reading simple texts.\nBut these seven steps are the base of everything. Learn them well and the rest gets easy.',
          ),
          _t(
            'یک نکتهٔ آخر',
            'One last tip',
            'عربی سخت‌ترین بخشش شکل‌های حرف است، نه بقیه. حروفی مثل «ب» که در اول/وسط/آخر شکل عوض می‌کنند، ممکن است گیجت کنند. با تکرار روزانه، کم‌کم عادت می‌کنی.\nهر روز ۱۰ دقیقه، بهتر از هفته‌ای یک ساعت است. حروف را روی کاغذ بنویس. صداها را بلند تکرار کن. کلمه‌ها را با صدای بلند بخوان.\nاگر این هفت قدم را با تمرین انجام بدهی، در یک هفته پایهٔ عربی را داری.',
            'The hardest part of Arabic is the letter shapes, not the rest. Letters like ب that change shape at the start/middle/end can confuse you. With daily repetition you get used to it.\nTen minutes every day beats one hour a week. Write the letters on paper. Repeat the sounds out loud. Read words aloud.\nDo these seven steps with practice and in one week you have the basics of Arabic.',
          ),
        ],
      ),
    ];

// ═════════════════════════════════════════════════════════════════════
// فارسی
// ═════════════════════════════════════════════════════════════════════

const List<String> _faA = [
  'ا|«آ» (کشیده)|long "ā"|آب|āb|آب|water',
  'ب|«ب»|"b"|بابا|bābā|بابا|dad',
  'پ|«پ»|"p"|پا|pā|پا|foot',
  'ت|«ت»|"t"|توپ|tup|توپ|ball',
  'ث|«س»|"s"|ثواب|savāb|ثواب|good deed / reward',
  'ج|«ج»|"j"|جان|jān|جان|life / dear',
  'چ|«چ»|"ch"|چای|chāy|چای|tea',
  'ح|«ه»|"h"|حال|hāl|حال|state / mood',
  'خ|«خ»|"kh"|خانه|khāne|خانه|house',
  'د|«د»|"d"|دل|del|دل|heart',
];

const List<String> _faB = [
  'ذ|«ز»|"z"|ذهن|zehn|ذهن|mind',
  'ر|«ر»|"r"|راه|rāh|راه|road',
  'ز|«ز»|"z"|زن|zan|زن|woman',
  'ژ|«ژ»|"zh"|ژاله|zhāle|ژاله|dew',
  'س|«س»|"s"|سلام|salām|سلام|hello',
  'ش|«ش»|"sh"|شب|shab|شب|night',
  'ص|«س»|"s"|صبح|sobh|صبح|morning',
  'ض|«ز»|"z"|ضرب|zarb|ضرب|blow / multiplication',
  'ط|«ت»|"t"|طلا|talā|طلا|gold',
  'ظ|«ز»|"z"|ظهر|zohr|ظهر|noon',
];

const List<String> _faC = [
  'ع|«ع» (مکثِ گلویی، شبیه همزه)|"ʿ" (glottal, like a catch)|علم|elm|علم|knowledge',
  'غ|«غ»|"gh"|غم|gham|غم|sorrow',
  'ف|«ف»|"f"|فردا|fardā|فردا|tomorrow',
  'ق|«غ» (همان صدای غ)|"gh" (same as غ)|قلم|ghalam|قلم|pen',
  'ک|«ک»|"k"|کتاب|ketāb|کتاب|book',
  'گ|«گ»|"g"|گل|gol|گل|flower',
  'ل|«ل»|"l"|لاله|lāle|لاله|tulip',
  'م|«م»|"m"|ماه|māh|ماه|moon',
  'ن|«ن»|"n"|نان|nān|نان|bread',
  'و|«و» (v)|"v"|وقت|vaght|وقت|time',
  'ه|«ه»|"h"|هوا|havā|هوا|air',
  'ی|«ی»|"y"|یک|yek|یک|one',
];

// «شکل|صدا و جای حرف (فا)|صدا و جای حرف (en)|مثال|خوانش|معنی (فا)|معنی (en)»
const List<String> _faForms = [
  'ب|«ب» — تنها|"b" — alone|آب|āb|آب (ب بعد از «آ» تنها نوشته می‌شود)|water (ب after آ stays alone)',
  'بـ|«ب» — اول کلمه|"b" — start|بابا|bābā|بابا|dad',
  'ـبـ|«ب» — وسط کلمه|"b" — middle|کباب|kabāb|کباب|kebab',
  'ـب|«ب» — آخر کلمه|"b" — end|شب|shab|شب|night',
  'د|«د» — تنها|"d" — alone|دل|del|دل|heart',
  'ـد|«د» — آخر کلمه|"d" — end|قند|ghand|قند|sugar',
];

List<PStep> faDocSteps() => [
      PStep(
        'fa1',
        'حروف و صدای اصلی — گروه اول',
        'Letters and their main sounds — group 1',
        'اول باید بدانی هر حرف چه صدایی می‌دهد؛ بدون این نمی‌توانی کلمه بخوانی. فارسی ۳۲ حرف دارد و تقریباً هر حرف یک صدای ثابت دارد. اول با ۱۰ حرفِ اول شروع می‌کنیم.',
        'First learn what sound each letter makes; without it you cannot read a word. Persian has 32 letters and almost every letter has one fixed sound. We start with the first 10.',
        [
          _t(
            'مسیرِ کار',
            'The path',
            'حروف و صدای اصلی (سه گروه) ← شکل‌های حرف (تنها / اول / وسط / آخر) ← حرکت‌ها ← قانون‌های صدا ← کلمه ← جمله.\nفارسی از راست به چپ نوشته می‌شود. هر قدم را که تمام کردی، برو قدمِ بعد.',
            'Letters and sounds (three groups), letter shapes (alone / start / middle / end), vowel marks, sound rules, words, sentences.\nPersian is written right to left. Finish each step before the next.',
          ),
          _signs('۱۰ حرفِ اول', 'The first 10 letters',
              [for (final r in _faA) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• ث در فارسی «س» و ح «ه» خوانده می‌شود. این دو حرف از عربی آمده‌اند و فقط املایشان فرق دارد.\n• ا خودش صدای «آ»ی کشیده را می‌دهد.\n• پ، چ و (در گروه بعد) ژ و گ حروفِ ویژهٔ فارسی هستند و در عربی نیستند.',
            '• In Persian ث is read \"s\" and ح is read \"h\". They came from Arabic and differ only in spelling.\n• ا gives a long \"ā\".\n• پ چ (and later ژ گ) are Persian-only letters not found in Arabic.',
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
        'fa2',
        'حروف و صدای اصلی — گروه دوم',
        'Letters and their main sounds — group 2',
        'چون ۱۰ حرفِ اول را یاد گرفتی، حالا ۱۰ حرفِ بعدی را یاد بگیر.',
        'Since you know the first 10, learn the next 10.',
        [
          _signs('۱۰ حرفِ بعدی', 'The next 10 letters',
              [for (final r in _faB) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در فارسی چند حرف هم‌صدا هستند، ولی در نوشتار فرق دارند:\n• ذ، ز، ض، ظ همه «ز» هستند.\n• ث، س، ص همه «س» هستند.\n• ط و ت هر دو «ت» هستند.\nباید حفظ کنی هر کلمه با کدام حرف نوشته می‌شود؛ با خواندنِ زیاد کم‌کم عادت می‌کنی.',
            'Persian has groups of letters that sound the same but are spelled differently:\n• ذ ز ض ظ are all \"z\".\n• ث س ص are all \"s\".\n• ط and ت are both \"t\".\nYou memorize which word uses which letter; reading a lot makes it natural.',
          ),
        ],
      ),
      PStep(
        'fa3',
        'حروف و صدای اصلی — گروه سوم',
        'Letters and their main sounds — group 3',
        'چون ۲۰ حرفِ اول را یاد گرفتی، حالا ۱۲ حرفِ باقی‌مانده را یاد بگیر. با این‌ها همهٔ حروفِ فارسی را می‌شناسی.',
        'Since you know the first 20, learn the last 12. With these you know every Persian letter.',
        [
          _signs('۱۲ حرفِ باقی‌مانده', 'The last 12 letters',
              [for (final r in _faC) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            '• ع یک مکثِ کوتاهِ گلویی است (شبیه همزه): علم = elm.\n• غ و ق در فارسی یک صدا دارند: «غ».\n• و در اولِ کلمه «و» (v) است: وقت. در جاهای دیگر ممکن است «او»ی کشیده باشد (قانونش در قدم ۶ است).',
            '• ع is a short glottal catch (like a hamza): علم = elm.\n• غ and ق sound the same in Persian: \"gh\".\n• و at the start of a word is \"v\": وقت. Elsewhere it can be a long \"oo\" (the rule is in step 6).',
          ),
        ],
      ),
      PStep(
        'fa4',
        'شکل‌های حرف — چطور حروف به هم می‌چسبند',
        'Letter shapes — how letters join',
        'در فارسی حروف تنها نمی‌آیند؛ به هم می‌چسبند و شکلشان عوض می‌شود. این مهم‌ترین قدمِ فارسی است. صدای حرف عوض نمی‌شود، فقط شکلش عوض می‌شود.',
        'In Persian letters do not stand alone: they join and change shape. This is the most important Persian step. The sound stays the same; only the shape changes.',
        [
          _t(
            'هر حرف چهار شکل دارد',
            'Every letter has four shapes',
            '• تنها (وقتی جدا نوشته می‌شود)\n• اول (اولِ کلمه، به حرفِ بعدی می‌چسبد)\n• وسط (وسطِ کلمه، از دو طرف می‌چسبد)\n• آخر (آخرِ کلمه، به حرفِ قبلی می‌چسبد)',
            '• alone (written separately)\n• start (joins the next letter)\n• middle (joins both sides)\n• end (joins the previous letter)',
          ),
          _signs('شکل‌های حرفِ «ب» و «د»', 'The shapes of ب and د',
              [for (final r in _faForms) _sg(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'بعضی حروف فقط از یک طرف (از راست) می‌چسبند: ا، د، ذ، ر، ز، ژ، و. این‌ها فقط دو شکل دارند: تنها و آخر. حرفِ بعد از آن‌ها دوباره از نو شروع می‌شود؛ برای همین در «آب» و «کتاب» حرفِ ب آخر تنها نوشته می‌شود.\nمثلاً د در «دل» (اول کلمه) همان شکلِ تنها است، و ـد فقط بعد از حرفی می‌آید که به آن می‌چسبد (مثل قند).',
            'Some letters join only from the right: ا د ذ ر ز ژ و. They have just two shapes: alone and end. The letter after them starts afresh; that is why the last ب of آب and کتاب is written alone.\nSo د in دل (start of word) is the alone shape, and ـد only follows a letter that joins it (as in قند).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) هر حرف را در چهار شکلش ببین. ۲) صدایش را بشنو (صدا عوض نمی‌شود، فقط شکل). ۳) هر شکل را روی کاغذ بنویس. ۴) بعد برو حرفِ بعدی.',
            '1) See each letter in its four shapes. 2) Hear it (the sound does not change, only the shape). 3) Write each shape on paper. 4) Move to the next letter.',
          ),
        ],
      ),
      PStep(
        'fa5',
        'حرکت‌ها — صداهای کوتاه',
        'Vowel marks — the short sounds',
        'حروفِ بی‌صدا به تنهایی صدای کامل نمی‌دهند؛ حرکت‌ها صداهای کوتاه را نشان می‌دهند. در فارسی حرکت‌ها معمولاً نوشته نمی‌شوند (مثل روزنامه‌ها)، ولی برای یادگیری نوشته می‌شوند.',
        'Consonants alone are not a full sound; the vowel marks show the short vowels. In Persian they are usually not written (as in newspapers), but they are written for learning.',
        [
          _a('سه حرکتِ اصلی', 'The three main marks', [
            _w('بَ', 'ba', 'فتحه', 'fatha', 'صدای «اَ»، کوتاه (مثلِ «اَ» در «دَر»)', 'short "a"'),
            _w('بِ', 'be', 'کسره', 'kasra', 'صدای «اِ»، کوتاه (مثلِ «اِ» در «دِل»)', 'short "e"'),
            _w('بُ', 'bo', 'ضمه', 'zamme', 'صدای «اُ»، کوتاه (مثلِ «اُ» در «گُل»)', 'short "o"'),
          ]),
          _a('کلمه‌ها با حرکت', 'Words with marks', [
            _w('دَرد', 'dard', 'درد', 'pain', 'بدونِ حرکت: درد', 'unmarked: درد'),
            _w('دِل', 'del', 'دل', 'heart', 'بدونِ حرکت: دل', 'unmarked: دل'),
            _w('گُل', 'gol', 'گل', 'flower', 'بدونِ حرکت: گل', 'unmarked: گل'),
            _w('شَب', 'shab', 'شب', 'night', 'بدونِ حرکت: شب', 'unmarked: شب'),
            _w('مَرد', 'mard', 'مرد', 'man', 'بدونِ حرکت: مرد', 'unmarked: مرد'),
            _w('کِتاب', 'ketāb', 'کتاب', 'book', 'بدونِ حرکت: کتاب', 'unmarked: کتاب'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در متن‌های عادی فقط حرف‌ها را می‌بینی و حرکت‌ها را خودت از روی کلمه می‌دانی. برای همین اولش با حرکت می‌خوانیم تا گوشت عادت کند. سکون، تشدید و تنوین را بعداً یاد می‌گیری.',
            'In normal texts you see only the letters and know the marks from the word. That is why we read with marks first so your ear gets used to it. Sukun, tashdid and tanwin come later.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) هر حرکت را ببین. ۲) صدایش را بشنو. ۳) با یک حرف ترکیب کن و بخوان (بَ، بِ، بُ). ۴) بعد برو حرکتِ بعدی.',
            '1) See each mark. 2) Hear it. 3) Combine it with a letter and read (ba, be, bo). 4) Move to the next mark.',
          ),
        ],
      ),
      PStep(
        'fa6',
        'قانون‌های صدا',
        'Sound rules',
        'حالا که حروف، شکل‌ها و حرکت‌ها را می‌شناسی، چند قانونِ ساده تلفظ را آسان می‌کنند.',
        'Now that you know letters, shapes and marks, a few simple rules make pronunciation easy.',
        [
          _t(
            'قانون ۱: حرفِ «ا» — کشیده‌کننده',
            'Rule 1: the letter ا — the lengthener',
            'ا در فارسی صدای «آ»ی کشیده است. در اولِ کلمه با کلاه می‌آید (آ)، در وسط و آخر ساده است (ا) و صدای قبلش را می‌کشد.',
            'ا is a long \"ā\". At the start of a word it wears a hat (آ); in the middle or end it is plain (ا) and stretches the sound before it.',
          ),
          _a('ا در عمل', 'ا in practice', [
            _w('آب', 'āb', 'آب', 'water', 'آ اول کلمه «آ» است', 'آ at the start = "ā"'),
            _w('بابا', 'bābā', 'بابا', 'dad', 'ا بعد از ب، «با» را کشیده می‌کند', 'ا stretches "ba"'),
            _w('دار', 'dār', 'دار', 'gallows / having', 'ا بعد از د، «دا» را کشیده می‌کند', 'ا stretches "da"'),
          ]),
          _t(
            'قانون ۲: حرفِ «و» — چند نقش',
            'Rule 2: the letter و — several roles',
            'و گاهی صدای «و» (v) است (مثل وقت) و گاهی «او»ی کشیده (u) می‌سازد (مثل نور، روز).',
            'و is sometimes \"v\" (وقت) and sometimes a long \"oo\" (نور, روز).',
          ),
          _a('و در عمل', 'و in practice', [
            _w('وقت', 'vaght', 'وقت', 'time', 'و اولِ کلمه = «و» (v)', 'initial و = "v"'),
            _w('نور', 'nur', 'نور', 'light', 'و = «او»ی کشیده', 'و = long "oo"'),
            _w('روز', 'ruz', 'روز', 'day', 'و = «او»ی کشیده', 'و = long "oo"'),
          ]),
          _t(
            'قانون ۳: حرفِ «ی» — دو نقش',
            'Rule 3: the letter ی — two roles',
            'ی گاهی صدای «ی» (y) است (مثل یک) و گاهی «ای»ی کشیده (i) می‌سازد (مثل شیر، پیر).',
            'ی is sometimes \"y\" (یک) and sometimes a long \"ee\" (شیر, پیر).',
          ),
          _a('ی در عمل', 'ی in practice', [
            _w('یک', 'yek', 'یک', 'one', 'ی اولِ کلمه = «ی» (y)', 'initial ی = "y"'),
            _w('شیر', 'shir', 'شیر', 'milk / lion', 'ی = «ای»ی کشیده', 'ی = long "ee"'),
            _w('پیر', 'pir', 'پیر', 'old', 'ی = «ای»ی کشیده', 'ی = long "ee"'),
          ]),
          _t(
            'قانون ۴: «ه» آخرِ کلمه',
            'Rule 4: ه at the end of a word',
            'وقتی ه آخرِ کلمه می‌آید و قبلش یک حرفِ بی‌صدا است، معمولاً «ه» خوانده نمی‌شود و صدای کوتاهِ «ـِ» (e) می‌دهد: خانه = khāne.\nولی بعد از «ا» یا «او» ه واقعی است: ماه = māh.',
            'When ه ends a word after a consonant it usually is not read \"h\" but gives a short \"e\": خانه = khāne.\nAfter ا or a long vowel it is a real \"h\": ماه = māh.',
          ),
          _a('ه در عمل', 'ه in practice', [
            _w('خانه', 'khāne', 'خانه', 'house', 'ه آخر = «ـِ» (e)', 'final ه = "e"'),
            _w('نامه', 'nāme', 'نامه', 'letter', 'ه آخر = «ـِ» (e)', 'final ه = "e"'),
            _w('بچه', 'bache', 'بچه', 'child', 'ه آخر = «ـِ» (e)', 'final ه = "e"'),
            _w('ماه', 'māh', 'ماه', 'moon / month', 'بعد از «ا»، ه واقعی است (h)', 'after ا, ه is a real "h"'),
            _w('راه', 'rāh', 'راه', 'road', 'بعد از «ا»، ه واقعی است (h)', 'after ا, ه is a real "h"'),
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
        'fa7',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، شکل‌ها، حرکت‌ها و قانون‌ها را می‌شناسی، می‌توانی کلمه بسازی.',
        'Now that you know letters, shapes, marks and rules, you can build words.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از راست به چپ کنار هم بگذار و صداها را پشتِ سرِ هم بخوان. (در ساختنِ کلمه، حرفِ اول همان است که اول می‌زنی؛ برنامه خودش آن‌ها را به هم می‌چسباند.)\nترتیب مهم است: د + ل = دل (قلب)، ولی ل + د = لد (معنی ندارد).',
            'Put letters together from right to left and read the sounds in a row. (The first letter is the first one you tap; the app joins them for you.)\nOrder matters: د + ل = دل (heart), but ل + د = لد (no meaning).',
          ),
          _a('۱۰ کلمهٔ ساده', '10 simple words', [
            _w('آب', 'آ + ب', 'آب', 'water', 'āb', 'āb'),
            _w('پا', 'پ + ا', 'پا', 'foot', 'pā', 'pā'),
            _w('در', 'د + ر', 'در', 'door', 'dar', 'dar'),
            _w('دل', 'د + ل', 'دل', 'heart', 'del', 'del'),
            _w('گل', 'گ + ل', 'گل', 'flower', 'gol', 'gol'),
            _w('شب', 'ش + ب', 'شب', 'night', 'shab', 'shab'),
            _w('ماه', 'م + ا + ه', 'ماه', 'moon', 'māh', 'māh'),
            _w('نان', 'ن + ا + ن', 'نان', 'bread', 'nān', 'nān'),
            _w('دست', 'د + س + ت', 'دست', 'hand', 'dast', 'dast'),
            _w('چای', 'چ + ا + ی', 'چای', 'tea', 'chāy', 'chāy'),
          ]),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب (از راست به چپ) بزن. اگر ترکیب درست بود، صدایش پخش می‌شود و معنی‌اش را می‌بینی. اگر غلط بود، می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order (right to left). If the combination is a real word it plays and shows its meaning; otherwise it says the combination has no meaning.',
            [
              _u('آ', '«آ»', 'ā (start)'), _u('ا', '«آ»', 'ā'),
              _u('ب', '«ب»', 'b'), _u('پ', '«پ»', 'p'),
              _u('ت', '«ت»', 't'), _u('چ', '«چ»', 'ch'),
              _u('د', '«د»', 'd'), _u('ر', '«ر»', 'r'),
              _u('س', '«س»', 's'), _u('ش', '«ش»', 'sh'),
              _u('ک', '«ک»', 'k'), _u('گ', '«گ»', 'g'),
              _u('ل', '«ل»', 'l'), _u('م', '«م»', 'm'),
              _u('ن', '«ن»', 'n'), _u('ه', '«ه»', 'h'),
              _u('ی', '«ی»', 'y / i'),
            ],
            const [
              PWord('آب', 'آب', 'آب', 'water', 'آ + ب', 'آ + ب'),
              PWord('پا', 'پا', 'پا', 'foot', 'پ + ا', 'پ + ا'),
              PWord('در', 'در', 'در', 'door', 'د + ر', 'د + ر'),
              PWord('دل', 'دل', 'دل', 'heart', 'د + ل', 'د + ل'),
              PWord('گل', 'گل', 'گل', 'flower', 'گ + ل', 'گ + ل'),
              PWord('شب', 'شب', 'شب', 'night', 'ش + ب', 'ش + ب'),
              PWord('ماه', 'ماه', 'ماه', 'moon', 'م + ا + ه', 'م + ا + ه'),
              PWord('نان', 'نان', 'نان', 'bread', 'ن + ا + ن', 'ن + ا + ن'),
              PWord('دست', 'دست', 'دست', 'hand', 'د + س + ت', 'د + س + ت'),
              PWord('چای', 'چای', 'چای', 'tea', 'چ + ا + ی', 'چ + ا + ی'),
              PWord('بابا', 'بابا', 'بابا', 'dad', 'ب + ا + ب + ا', 'ب + ا + ب + ا'),
              PWord('کار', 'کار', 'کار', 'work', 'ک + ا + ر', 'ک + ا + ر'),
            ],
          ),
        ],
      ),
      PStep(
        'fa8',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در فارسی ترتیبِ مشخصی دارد.',
        'Now that you build words, you can build sentences. A Persian sentence has a clear order.',
        [
          _t(
            'جمله در فارسی',
            'A Persian sentence',
            'ترتیب: فاعل + مفعول + فعل؛ یعنی اول می‌گویی چه کسی، بعد چه چیزی، بعد چه کاری. فعل همیشه آخر می‌آید.',
            'Order: subject + object + verb: first who, then what, then the action. The verb always comes last.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('من دانش‌آموزم.', 'man dāneshāmuzam', 'من دانش‌آموز هستم', 'I am a student',
                '«من + دانش‌آموز + هستم»', '"I + student + am"'),
            _w('تو معلمی.', 'to moallemi', 'تو معلم هستی', 'You are a teacher',
                '«تو + معلم + هستی»', '"you + teacher + are"'),
            _w('او برنج می‌خورد.', 'u berenj mikhorad', 'او برنج می‌خورد', 'He eats rice',
                '«او + برنج + می‌خورد»', '"he + rice + eats"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در گفتار و نوشتارِ روزمره، فعلِ «هستم / هستی / است» معمولاً به آخرِ اسم می‌چسبد: دانش‌آموز + م = دانش‌آموزم، معلم + ی = معلمی. در متنِ رسمی می‌توان جدا نوشت: من دانش‌آموز هستم.',
            'In everyday speech and writing, the verb \"am / are / is\" usually attaches to the end of the noun: دانش‌آموز + م = دانش‌آموزم, معلم + ی = معلمی. In formal text it can be written separately: من دانش‌آموز هستم.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این هشت قدم چه؟',
            'What next',
            'حالا ۳۲ حرفِ فارسی و شکل‌هایشان را می‌شناسی، ۳ حرکتِ اصلی (فتحه، کسره، ضمه) و ۴ قانونِ مهمِ صدا (ا، و، ی، ه آخر) را می‌دانی و می‌توانی کلمه و جمله بسازی.\nقدم‌های بعدی: حرکت‌های بیشتر (سکون، تشدید، تنوین)، همزه، صرفِ فعل، جمله‌های پیچیده‌تر و خواندنِ متن‌های ساده.\nهر روز ۱۰ دقیقه بهتر از هفته‌ای یک ساعت است.',
            'You now know the 32 Persian letters and their shapes, the 3 main marks (fatha, kasra, zamme), the 4 key sound rules (ا, و, ی, final ه), and you can build words and sentences.\nNext: more marks (sukun, tashdid, tanwin), hamza, verb conjugation, longer sentences and simple texts.\n10 minutes every day beats one hour a week.',
          ),
        ],
      ),
    ];
