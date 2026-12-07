// 🧭 مسیرِ «انگلیسی از صفر» (۵ قدم)، «فرانسوی از صفر» (۶ قدم)، «آلمانی از صفر» (۶ قدم) و
// «ایتالیایی از صفر» (۶ قدم) دقیقاً طبق فایل‌های متنیِ تاییدشده‌ی درس.
// قالب مثلِ اسپانیایی است (start_doc_steps.dart): «چرا این قدم؟» ← جدول (لمس = شنیدن) ← «نکتهٔ مهم» ← «کاری که باید بکنی».
// تمرینِ سه‌گزینه‌ای بعد از هر قدم خودکار از ردیف‌های جدول ساخته می‌شود (start_step_page.dart).
import 'start_path_model.dart';

PBlock _t(String hf, String he, String bf, String be) =>
    PBlock.text(hf, he, bf, be);

PBlock _a(String hf, String he, List<PItem> items,
        {String bf = '', String be = ''}) =>
    PBlock.audio(hf, he, items, bodyFa: bf, bodyEn: be);

PBlock _signs(String hf, String he, List<PItem> items) =>
    PBlock.table(hf, he, items, ref: 'sign');

/// ردیفِ جدولِ حروف: «حرف|صدا (فارسی)|صدا (انگلیسی)|مثال|معنی (فارسی)|معنی (انگلیسی)»
PItem _lt(String row) {
  final p = row.split('|');
  return PItem(p[0], p[1], '', '', '${p[3]}||${p[4]}|${p[1]}',
      '${p[3]}||${p[5]}|${p[2]}');
}

/// ردیفِ جدولِ «بشنو»: متن | خوانش | معنی (فا) | معنی (en) | توضیح (فا) | توضیح (en).
PItem _w(String t, String read, String fa, String en, String tf, String te) =>
    PItem(t, read, fa, en, tf, te);

/// کاشیِ «کلمه‌ساز»: شکل + صدا (فارسی).
PItem _u(String ch, String soundFa) => PItem(ch, soundFa, '', '');

// ═════════════════════════════════════════════════════════════════════
// انگلیسی
// ═════════════════════════════════════════════════════════════════════

const List<String> _enLetters = [
  'A|«اَ»|"a"|Apple|سیب|apple', 'B|«ب»|"b"|Ball|توپ|ball',
  'C|«ک»|"k"|Cat|گربه|cat', 'D|«د»|"d"|Dog|سگ|dog',
  'E|«اِ»|"eh"|Egg|تخم‌مرغ|egg', 'F|«ف»|"f"|Fish|ماهی|fish',
  'G|«گ»|"g"|Go|رفتن|to go', 'H|«ه»|"h"|Hat|کلاه|hat',
  'I|«ای»|"eye"|Ice|یخ|ice', 'J|«ج»|"j"|Jump|پریدن|to jump',
  'K|«ک»|"k"|King|پادشاه|king', 'L|«ل»|"l"|Lion|شیر|lion',
  'M|«م»|"m"|Moon|ماه|moon', 'N|«ن»|"n"|Nose|بینی|nose',
  'O|«اُ»|"o"|Orange|پرتقال|orange', 'P|«پ»|"p"|Pen|خودکار|pen',
  'Q|«کو»|"kw"|Queen|ملکه|queen', 'R|«ر»|"r"|Red|قرمز|red',
  'S|«س»|"s"|Sun|خورشید|sun', 'T|«ت»|"t"|Tree|درخت|tree',
  'U|«آ»|"uh"|Umbrella|چتر|umbrella', 'V|«و»|"v"|Van|ون|van',
  'W|«و»|"w"|Water|آب|water', 'X|«کس»|"ks"|Box|جعبه|box',
  'Y|«ی»|"y"|Yellow|زرد|yellow', 'Z|«ز»|"z"|Zoo|باغ‌وحش|zoo',
];

List<PStep> enDocSteps() => [
      PStep(
        'en1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. بدون این، نمی‌توانی کلمه بخوانی. انگلیسی ۲۶ حرف دارد و هر حرف یک «صدای اصلی» دارد.',
        'First learn what sound each letter makes. Without this you cannot read words. English has 26 letters and each has a main sound.',
        [
          _t(
            'قبل از شروع: یک چیز را بدان',
            'Before you start',
            'انگلیسی حرف الفبا دارد: A، B، C، …، Z. این حروف کنار هم می‌نشینند و کلمه می‌سازند. مثل C + A + T = Cat.\nولی یک مشکل بزرگ هست: در انگلیسی، یک حرف همیشه یک صدا نمی‌دهد. بعضی حروف بسته به حرف بعدی‌شان، یا بسته به کلمه، صدایشان عوض می‌شود. این سخت‌ترین بخش انگلیسی است.\nپس مسیر یادگیری این است: اول حروف و صدای اصلی ← بعد چهار قانون مهم صدا ← بعد حرف صدادار کوتاه/کشیده ← بعد کلمه ← بعد جمله. دقیقاً به همین ترتیب. هر قدم را که تمام کردی، برو قدم بعد.',
            'English has an alphabet: A, B, C, ..., Z. Letters sit side by side and make words, like C + A + T = Cat.\nBut there is one big problem: in English a letter does not always make one sound. Some letters change sound depending on the next letter or the word. This is the hardest part of English.\nSo the path is: letters and main sounds, then four important sound rules, then short and long vowels, then words, then sentences. In exactly this order. Finish a step, then go to the next.',
          ),
          _signs('۲۶ حرف', 'The 26 letters',
              [for (final r in _enLetters) _lt(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'این‌ها صدای اصلی هستند. ولی خیلی از این حروف، صدای دوم و سوم هم دارند. در قدم بعدی می‌بینی.',
            'These are the main sounds. But many of these letters also have a second and third sound. You will see them in the next step.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو، بلند تکرار کن. سه بار. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). Then move on.',
          ),
        ],
      ),
      PStep(
        'en2',
        'چهار قانونِ مهمِ صدا',
        'Four important sound rules',
        'حالا که صدای اصلی هر حرف را می‌دانی، باید بدانی که بعضی حروف صدایشان عوض می‌شود. این چهار قانون، مهم‌ترین قانون‌های انگلیسی هستند. اگر این چهار تا را بلد باشی، می‌توانی خیلی از کلمه‌ها را درست بخوانی.',
        'Now that you know each letter\'s main sound, you need to know that some letters change sound. These four rules are the most important in English. Know them and you can read many words correctly.',
        [
          _t(
            'قانون ۱: حرف C — دو صدا',
            'Rule 1: the letter C — two sounds',
            'قانون ساده: C قبل از a / o / u = «ک». C قبل از e / i / y = «س».\nچرا؟ در انگلیسی قدیم، C قبل از حروف نرم (e/i/y) نرم می‌شد و صدای «س» می‌گرفت. این عادت در زبان مانده.',
            'Simple rule: C before a / o / u = "k". C before e / i / y = "s".\nWhy? In old English, C softened before the soft letters (e/i/y) and became "s". The habit stayed.',
          ),
          _a('C در عمل', 'C in practice', [
            _w('Cat', '«ک»', 'گربه', 'cat', 'چون بعدش a آمده', 'a follows'),
            _w('Cold', '«ک»', 'سرد', 'cold', 'چون بعدش o آمده', 'o follows'),
            _w('Cup', '«ک»', 'فنجان', 'cup', 'چون بعدش u آمده', 'u follows'),
            _w('Cent', '«س»', 'سنت', 'cent', 'چون بعدش e آمده', 'e follows'),
            _w('City', '«س»', 'شهر', 'city', 'چون بعدش i آمده', 'i follows'),
            _w('Cycle', '«س»', 'دوچرخه', 'cycle', 'چون بعدش y آمده', 'y follows'),
          ]),
          _t(
            'قانون ۲: حرف G — دو صدا',
            'Rule 2: the letter G — two sounds',
            'قانون ساده: G قبل از a / o / u = «گ». G قبل از e / i / y = «ج».\nچرا؟ دقیقاً مثل C. G هم قبل از حروف نرم (e/i/y) نرم می‌شود و صدای «ج» می‌گیرد.',
            'Simple rule: G before a / o / u = "g". G before e / i / y = "j".\nWhy? Exactly like C: G also softens before the soft letters (e/i/y) and becomes "j".',
          ),
          _a('G در عمل', 'G in practice', [
            _w('Game', '«گ»', 'بازی', 'game', 'چون بعدش a آمده', 'a follows'),
            _w('Go', '«گ»', 'رفتن', 'to go', 'چون بعدش o آمده', 'o follows'),
            _w('Gum', '«گ»', 'آدامس', 'gum', 'چون بعدش u آمده', 'u follows'),
            _w('Gem', '«ج»', 'جواهر', 'gem', 'چون بعدش e آمده', 'e follows'),
            _w('Giant', '«ج»', 'غول', 'giant', 'چون بعدش i آمده', 'i follows'),
            _w('Gym', '«ج»', 'باشگاه', 'gym', 'چون بعدش y آمده', 'y follows'),
          ]),
          _t(
            'قانون ۳: E آخر کلمه — خوانده نمی‌شود، ولی صدا را عوض می‌کند',
            'Rule 3: final E — silent, but it changes the sound',
            'قانون ساده: E در آخر کلمه معمولاً خوانده نمی‌شود. ولی باعث می‌شود حرف صدادار قبلش کشیده شود.\nچرا؟ در انگلیسی، E آخر کلمه یک «علامت» است. به شما می‌گوید: «حرف صدادار قبل من را کشیده بخوان.»\nنکتهٔ مهم: E آخر کلمه خودش خوانده نمی‌شود، ولی کار می‌کند.',
            'Simple rule: a final E is usually not read, but it makes the vowel before it long.\nWhy? In English a final E is a signal. It tells you: "read the vowel before me long."\nImportant: the final E is silent itself, but it does the work.',
          ),
          _a('E آخر در عمل', 'Final E in practice', [
            _w('Mat', '«مَت»', 'زیرانداز', 'mat', 'A کوتاه است (E آخر نیست)', 'short A (no final E)'),
            _w('Mate', '«مِیت»', 'همکار', 'mate', 'A کشیده است (E آخر هست)', 'long A (final E)'),
            _w('Bit', '«بِت»', 'تکه', 'bit', 'I کوتاه است', 'short I'),
            _w('Bite', '«بایت»', 'گاز گرفتن', 'to bite', 'I کشیده است', 'long I'),
            _w('Hop', '«هاپ»', 'جهیدن', 'to hop', 'O کوتاه است', 'short O'),
            _w('Hope', '«هوپ»', 'امید', 'hope', 'O کشیده است', 'long O'),
            _w('Cut', '«کَت»', 'بریدن', 'to cut', 'U کوتاه است', 'short U'),
            _w('Cute', '«کیوت»', 'خوش‌تیپ', 'cute', 'U کشیده است', 'long U'),
          ]),
          _t(
            'قانون ۴: ترکیب‌های دو حرفی — یک صدای جدید',
            'Rule 4: two-letter combinations — a new sound',
            'قانون ساده: بعضی وقت‌ها دو حرف کنار هم یک صدای کاملاً جدید می‌دهند. این‌ها را باید حفظ کنی.\nچرا؟ چون این ترکیب‌ها از انگلیسی قدیم مانده‌اند و هر کدام یک صدا دارند. قانون خاصی ندارند؛ فقط با تکرار یاد می‌گیری.',
            'Simple rule: sometimes two letters together make a completely new sound. You have to memorize these.\nWhy? These combinations survive from old English and each has one sound. There is no special rule; you learn them by repetition.',
          ),
          _a('ترکیب‌ها در عمل', 'Combinations in practice', [
            _w('Chair', '«چ»', 'صندلی', 'chair', 'CH = «چ»', 'CH = "ch"'),
            _w('Ship', '«ش»', 'کشتی', 'ship', 'SH = «ش»', 'SH = "sh"'),
            _w('Think', '«ث»', 'فکر کردن', 'to think', 'TH = «ث»', 'TH = "th" (voiceless)'),
            _w('This', '«ذ»', 'این', 'this', 'TH = «ذ»', 'TH = "th" (voiced)'),
            _w('Phone', '«ف»', 'تلفن', 'phone', 'PH = «ف»', 'PH = "f"'),
            _w('What', '«و»', 'چه', 'what', 'WH = «و»', 'WH = "w"'),
            _w('Back', '«ک»', 'پشت', 'back', 'CK = «ک»', 'CK = "k"'),
            _w('Sing', '«نگ»', 'آواز خواندن', 'to sing', 'NG = «نگ»', 'NG = "ng"'),
            _w('Moon', '«او»', 'ماه', 'moon', 'OO = «او»', 'OO = "oo"'),
            _w('See', '«ای»', 'دیدن', 'to see', 'EE = «ای»', 'EE = "ee"'),
            _w('Eat', '«ای»', 'خوردن', 'to eat', 'EA = «ای»', 'EA = "ee"'),
            _w('Rain', '«اِی»', 'باران', 'rain', 'AI = «اِی»', 'AI = "ay"'),
            _w('Boat', '«او»', 'قایق', 'boat', 'OA = «او»', 'OA = "oh"'),
            _w('House', '«آو»', 'خانه', 'house', 'OU = «آو»', 'OU = "ow"'),
            _w('Coin', '«اوی»', 'سکه', 'coin', 'OI = «اوی»', 'OI = "oy"'),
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
        'en3',
        'حرف صدادار کوتاه و کشیده',
        'Short and long vowels',
        'حالا که چهار قانون مهم را می‌دانی، باید بدانی که هر حرف صدادار (a، e، i، o، u) دو حالت دارد: کوتاه و کشیده. این را در قانون ۳ دیدی، ولی حالا کامل یاد می‌گیری.',
        'Now that you know the four rules, learn that each vowel (a, e, i, o, u) has two forms: short and long. You saw this in rule 3; now you learn it fully.',
        [
          _a('کوتاه و کشیده', 'Short and long', [
            _w('Cat', '«اَ»', 'گربه', 'cat', 'A کوتاه', 'A short'),
            _w('Cake', '«اِی»', 'کیک', 'cake', 'A کشیده', 'A long'),
            _w('Bed', '«اِ»', 'تخت', 'bed', 'E کوتاه', 'E short'),
            _w('See', '«ای»', 'دیدن', 'to see', 'E کشیده', 'E long'),
            _w('Sit', '«اِ»', 'نشستن', 'to sit', 'I کوتاه', 'I short'),
            _w('Site', '«آی»', 'سایت', 'site', 'I کشیده', 'I long'),
            _w('Hot', '«اُ»', 'داغ', 'hot', 'O کوتاه', 'O short'),
            _w('Home', '«او»', 'خانه', 'home', 'O کشیده', 'O long'),
            _w('Cup', '«آ»', 'فنجان', 'cup', 'U کوتاه', 'U short'),
            _w('Cute', '«یو»', 'خوش‌تیپ', 'cute', 'U کشیده', 'U long'),
          ]),
          _t(
            'قانون ساده',
            'Simple rule',
            'اگر در آخر کلمه E باشد، حرف صدادار قبلش کشیده می‌شود. اگر نباشد، کوتاه است.',
            'If the word ends in E, the vowel before it is long. If not, it is short.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'جفت‌ها را پشتِ‌هم بشنو (Cat / Cake) و فرقِ کوتاه و کشیده را حس کن. بعد بلند تکرار کن.',
            'Hear the pairs one after another (Cat / Cake) and feel the short/long difference. Then repeat out loud.',
          ),
        ],
      ),
      PStep(
        'en4',
        'کلمه بساز',
        'Build words',
        'حالا که صداها و قانون‌ها را می‌شناسی، می‌توانی کلمه بسازی. انگلیسی ساده‌تر از چینی است: حرف‌ها را کنار هم بگذاری، کلمه می‌شود.',
        'Now that you know the sounds and rules, you can build words. English is simpler than Chinese: put letters side by side and you get a word.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار. صداها را پشت سر هم بخوان.\nنکتهٔ مهم: ترتیب مهم است. C + A + T = Cat. ولی T + A + C = Tac (معنی ندارد).',
            'Put letters left to right and read the sounds in a row.\nImportant: order matters. C + A + T = Cat, but T + A + C = Tac (no meaning).',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود و معنی‌اش را می‌بینی. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played and its meaning shown; otherwise it says the combination has no meaning.',
            [
              _u('c', '«ک»'), _u('a', '«اَ»'), _u('t', '«ت»'),
              _u('d', '«د»'), _u('o', '«اُ»'), _u('g', '«گ»'),
              _u('s', '«س»'), _u('u', '«آ»'), _u('n', '«ن»'),
              _u('b', '«ب»'), _u('k', '«ک»'), _u('h', '«ه»'),
              _u('e', '«اِ»'),
            ],
            const [
              PWord('cat', 'Cat', 'گربه', 'cat'),
              PWord('dog', 'Dog', 'سگ', 'dog'),
              PWord('sun', 'Sun', 'خورشید', 'sun'),
              PWord('book', 'Book', 'کتاب', 'book'),
              PWord('house', 'House', 'خانه', 'house'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('Cat', 'C + A + T', 'گربه', 'cat', '', ''),
            _w('Dog', 'D + O + G', 'سگ', 'dog', '', ''),
            _w('Sun', 'S + U + N', 'خورشید', 'sun', '', ''),
            _w('Book', 'B + O + O + K', 'کتاب', 'book', '', ''),
            _w('House', 'H + O + U + S + E', 'خانه', 'house', '', ''),
          ]),
        ],
      ),
      PStep(
        'en5',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی.',
        'Now that you build words, you can build sentences too.',
        [
          _t(
            'جمله در انگلیسی',
            'An English sentence',
            'جمله در انگلیسی این‌طور ساخته می‌شود: فاعل + فعل + مفعول. یعنی اول می‌گویی چه کسی، بعد چه کاری، بعد چه چیزی.',
            'An English sentence is built like this: subject + verb + object. First who, then the action, then what.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('I am a student.', '', 'من دانش‌آموزم', 'I am a student',
                '«من + هستم + دانش‌آموز»', '"I + am + student"'),
            _w('You are a teacher.', '', 'تو معلمی', 'You are a teacher',
                '«تو + هستی + معلم»', '"you + are + teacher"'),
            _w('He eats rice.', '', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این پنج قدم چه؟',
            'What next',
            'حالا: ۲۶ حرف را می‌شناسی، صدای اصلی هر حرف را می‌دانی، ۴ قانون مهم صدا را بلدی، می‌توانی کلمه بسازی، می‌توانی جمله بسازی.\nاین تازه شروع است. قدم‌های بعدی: قانون‌های بیشتر صدا (S، T، H، K، W، B، Y)، ترکیب‌های بیشتر، کلمه‌های بیشتر، جمله‌های پیچیده‌تر، خواندن متن‌های ساده.\nولی همین پنج قدم، پایهٔ همه چیز است. اگر این پنج قدم را محکم یاد بگیری، بقیه‌اش آسان می‌شود.',
            'Now you know the 26 letters, each letter\'s main sound, the 4 important sound rules, and you can build words and sentences.\nThis is only the beginning. Next: more sound rules (S, T, H, K, W, B, Y), more combinations, more words, more complex sentences, reading simple texts.\nBut these five steps are the base of everything. Learn them well and the rest gets easy.',
          ),
          _t(
            'یک نکتهٔ آخر',
            'One last tip',
            'انگلیسی پر از استثناست. حتی بعد از یادگیری همهٔ قانون‌ها، بعضی کلمه‌ها قانون را زیر پا می‌گذارند. این طبیعی است. با خواندن و شنیدن زیاد، کم‌کم خودت الگوها را می‌شناسی.\nهر روز ۱۰ دقیقه، بهتر از هفته‌ای یک ساعت است. حروف را روی کاغذ بنویس. صداها را بلند تکرار کن. کلمه‌ها را با صدای بلند بخوان.\nاگر این پنج قدم را با تمرین انجام بدهی، در یک هفته پایهٔ انگلیسی را داری.',
            'English is full of exceptions. Even after learning every rule, some words break them. That is normal. With lots of reading and listening you will spot the patterns yourself.\nTen minutes every day beats one hour a week. Write the letters on paper. Repeat the sounds out loud. Read words aloud.\nDo these five steps with practice and in one week you have the basics of English.',
          ),
        ],
      ),
    ];

// ═════════════════════════════════════════════════════════════════════
// فرانسوی
// ═════════════════════════════════════════════════════════════════════

const List<String> _frLetters = [
  'A|«آ»|"ah"|Avion|هواپیما|airplane', 'B|«ب»|"b"|Ballon|بادکنک|balloon',
  'C|«ک» یا «س» (در قدم ۲)|"k" or "s" (step 2)|Chat|گربه|cat',
  'D|«د»|"d"|Dos|پشت|back', 'E|«اِ»|"eh"|École|مدرسه|school',
  'F|«ف»|"f"|Fleur|گل|flower',
  'G|«گ» یا «ژ» (در قدم ۲)|"g" or "zh" (step 2)|Gare|ایستگاه|station',
  'H|صدا ندارد|silent|Heure|ساعت|hour', 'I|«ای»|"ee"|Île|جزیره|island',
  'J|«ژ»|"zh"|Jardin|باغ|garden', 'K|«ک»|"k"|Kilo|کیلو|kilo',
  'L|«ل»|"l"|Lune|ماه|moon', 'M|«م»|"m"|Maison|خانه|house',
  'N|«ن»|"n"|Neige|برف|snow', 'O|«او»|"oh"|Orange|پرتقال|orange',
  'P|«پ»|"p"|Pain|نان|bread', 'Q|«ک»|"k"|Quatre|چهار|four',
  'R|«ر» (از ته گلو)|"r" (from the throat)|Rouge|قرمز|red',
  'S|«س» یا «ز» (در قدم ۲)|"s" or "z" (step 2)|Soleil|خورشید|sun',
  'T|«ت»|"t"|Table|میز|table',
  'U|«او» (لب گرد)|"u" (rounded lips)|Lune|ماه|moon',
  'V|«و»|"v"|Voiture|ماشین|car', 'W|«و»|"w"|Wagon|واگن|wagon',
  'X|«کس»|"ks"|Taxi|تاکسی|taxi', 'Y|«ی»|"y"|Yaourt|ماست|yogurt',
  'Z|«ز»|"z"|Zèbre|گورخر|zebra',
];

List<PStep> frDocSteps() => [
      PStep(
        'fr1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. بدون این، نمی‌توانی کلمه بخوانی. فرانسوی ۲۶ حرف دارد (مثل انگلیسی)، ولی چند حرف صدای متفاوتی دارند.',
        'First learn what sound each letter makes. Without this you cannot read words. French has 26 letters (like English) but a few sound different.',
        [
          _t(
            'قبل از شروع: یک چیز را بدان',
            'Before you start',
            'فرانسوی با خط لاتین نوشته می‌شود. یعنی همان حروف انگلیسی، ولی با چند علامت اضافه و چند تفاوت بزرگ. این خبر خوبی است: اگر انگلیسی را بشناسی، خط فرانسوی را سریع یاد می‌گیری.\nولی یک مشکل بزرگ هست: در فرانسوی، خیلی از حروف آخر کلمه خوانده نمی‌شوند. و بعضی حروف چند صدا دارند. این سخت‌ترین بخش فرانسوی است.\nخبر خوب: فرانسوی قانون‌های منظمی دارد. اگر این قانون‌ها را یاد بگیری، می‌توانی تقریباً هر کلمه‌ای را درست بخوانی.\nمسیر یادگیری: اول حروف و صدای اصلی ← بعد چهار قانون مهم صدا ← بعد حروف آخر (خوانده نمی‌شوند) ← بعد علامت‌ها ← بعد کلمه ← بعد جمله.',
            'French is written in the Latin script: the same letters as English, with a few extra marks and some big differences. Good news: if you know English, you learn the French script fast.\nBut there is a big problem: in French many final letters are not pronounced, and some letters have several sounds. This is the hardest part of French.\nGood news: French has regular rules. Learn them and you can read almost any word.\nThe path: letters and main sounds, then four important sound rules, then final letters (silent), then marks, then words, then sentences.',
          ),
          _signs('۲۶ حرف', 'The 26 letters',
              [for (final r in _frLetters) _lt(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'چند حرف در فرانسوی صدای متفاوتی از انگلیسی دارند:\n• H همیشه صدا ندارد (مثل heure = «اُر»).\n• J همیشه «ژ» است (نه «ج»).\n• R از ته گلو گفته می‌شود (مثل «غ» خیلی نرم).\n• U صدای خاصی دارد که در فارسی نیست (لب گرد، مثل «او» ولی با لب‌های جمع‌تر).',
            'A few letters sound different from English:\n• H is always silent (heure = "ur").\n• J is always "zh" (not "j").\n• R is said from the throat (like a very soft "gh").\n• U has a special sound not in Persian (rounded lips, like "oo" but with tighter lips).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو، بلند تکرار کن. سه بار. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). Then move on.',
          ),
        ],
      ),
      PStep(
        'fr2',
        'چهار قانونِ مهمِ صدا',
        'Four important sound rules',
        'حالا که صدای اصلی هر حرف را می‌دانی، باید بدانی که بعضی حروف صدایشان عوض می‌شود. این چهار قانون، مهم‌ترین قانون‌های فرانسوی هستند.',
        'Now that you know each letter\'s main sound, learn that some letters change sound. These four rules are the most important in French.',
        [
          _t(
            'قانون ۱: حرف C — دو صدا',
            'Rule 1: the letter C — two sounds',
            'قانون ساده: C قبل از a / o / u = «ک». C قبل از e / i / y = «س».\nچرا؟ در فرانسوی قدیم، C قبل از حروف نرم (e/i/y) نرم می‌شد و صدای «س» می‌گرفت. این عادت در زبان مانده.\nنکتهٔ مهم: اگر بخواهی C قبل از a/o/u صدای «س» بدهد، باید زیرش علامت (ç) بگذاری: ça = «سا».',
            'Simple rule: C before a / o / u = "k". C before e / i / y = "s".\nWhy? In old French, C softened before the soft letters (e/i/y) and became "s". The habit stayed.\nImportant: to get "s" before a/o/u, put a mark under it (ç): ça = "sa".',
          ),
          _a('C در عمل', 'C in practice', [
            _w('Café', '«ک»', 'کافه', 'café', 'چون بعدش a آمده', 'a follows'),
            _w('Comme', '«ک»', 'مثل', 'like', 'چون بعدش o آمده', 'o follows'),
            _w('Culture', '«ک»', 'فرهنگ', 'culture', 'چون بعدش u آمده', 'u follows'),
            _w('Céline', '«س»', 'سلین (نام)', 'Céline (name)', 'چون بعدش e آمده', 'e follows'),
            _w('Ciel', '«س»', 'آسمان', 'sky', 'چون بعدش i آمده', 'i follows'),
            _w('Cyclone', '«س»', 'طوفان', 'cyclone', 'چون بعدش y آمده', 'y follows'),
          ]),
          _t(
            'قانون ۲: حرف G — دو صدا',
            'Rule 2: the letter G — two sounds',
            'قانون ساده: G قبل از a / o / u = «گ». G قبل از e / i / y = «ژ».\nچرا؟ دقیقاً مثل C. G هم قبل از حروف نرم (e/i/y) نرم می‌شود و صدای «ژ» می‌گیرد.\nنکتهٔ مهم: اگر بخواهی G قبل از e/i صدای «گ» بدهد، باید حرف u بین آن‌ها بگذاری: guerre = «گِر» (جنگ).',
            'Simple rule: G before a / o / u = "g". G before e / i / y = "zh".\nWhy? Exactly like C: G also softens before the soft letters (e/i/y) and becomes "zh".\nImportant: to get "g" before e/i, put a u between them: guerre = "gair" (war).',
          ),
          _a('G در عمل', 'G in practice', [
            _w('Gare', '«گ»', 'ایستگاه', 'station', 'چون بعدش a آمده', 'a follows'),
            _w('Gorge', '«گ»', 'گلو', 'throat', 'چون بعدش o آمده', 'o follows'),
            _w('Gustave', '«گ»', 'گوستاو (نام)', 'Gustave (name)', 'چون بعدش u آمده', 'u follows'),
            _w('Gens', '«ژ»', 'مردم', 'people', 'چون بعدش e آمده', 'e follows'),
            _w('Girafe', '«ژ»', 'زرافه', 'giraffe', 'چون بعدش i آمده', 'i follows'),
            _w('Gymnase', '«ژ»', 'باشگاه', 'gym', 'چون بعدش y آمده', 'y follows'),
          ]),
          _t(
            'قانون ۳: حرف H — همیشه ساکت',
            'Rule 3: the letter H — always silent',
            'قانون ساده: H در فرانسوی همیشه صدا ندارد. فقط نوشته می‌شود، ولی خوانده نمی‌شود.\nچرا؟ این یک قانون ثابت در فرانسوی است. H هیچ‌وقت صدا ندارد.\nنکتهٔ مهم: تنها استثنا ترکیب CH است که «ش» خوانده می‌شود (مثل chat = «شا» = گربه).',
            'Simple rule: H in French is always silent. It is written but not read.\nWhy? This is a fixed rule in French. H never has a sound.\nImportant: the only exception is the combination CH, read "sh" (chat = "sha" = cat).',
          ),
          _a('H در عمل', 'H in practice', [
            _w('Heure', '«اُر»', 'ساعت', 'hour', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Homme', '«اُم»', 'مرد', 'man', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hôtel', '«اُتل»', 'هتل', 'hotel', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Histoire', '«ایستوار»', 'تاریخ', 'history', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Chat', '«شا»', 'گربه', 'cat', 'CH = «ش»', 'CH = "sh"'),
          ]),
          _t(
            'قانون ۴: حرف S — دو صدا',
            'Rule 4: the letter S — two sounds',
            'قانون ساده: S بین دو حرف صدادار = «ز». S در بقیهٔ جاها = «س».\nچرا؟ در فرانسوی، S بین دو صدا نرم می‌شود و صدای «ز» می‌گیرد.',
            'Simple rule: S between two vowels = "z". S elsewhere = "s".\nWhy? In French, S between two vowel sounds softens and becomes "z".',
          ),
          _a('S در عمل', 'S in practice', [
            _w('Maison', '«ز»', 'خانه', 'house', 'چون بین a و o آمده', 'between a and o'),
            _w('Rose', '«ز»', 'گل رز', 'rose', 'چون بین o و e آمده', 'between o and e'),
            _w('Soleil', '«س»', 'خورشید', 'sun', 'چون اول کلمه است', 'at the start of the word'),
            _w('Temps', '«س» (یا ساکت)', 'زمان', 'time', 'S آخر خوانده نمی‌شود', 'the final S is not read'),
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
        'fr3',
        'حروف آخر: خوانده نمی‌شوند',
        'Final letters: not pronounced',
        'حالا که چهار قانون مهم را می‌دانی، باید بدانی که در فرانسوی خیلی از حروف آخر کلمه خوانده نمی‌شوند. این عجیب‌ترین بخش فرانسوی برای مبتدی است.',
        'Now that you know the four rules, learn that in French many final letters are not pronounced. This is the strangest part of French for a beginner.',
        [
          _t(
            'یعنی چه؟',
            'What does it mean?',
            'در فرانسوی، معمولاً این حروف در آخر کلمه خوانده نمی‌شوند:\n• e (مثل porte = «پُرت»)\n• s (مثل livres = «لیور»)\n• t (مثل chat = «شا»)\n• d (مثل grand = «گران»)\n• x (مثل deux = «دُو»)\n• z (مثل nez = «نِه»)',
            'In French these letters are usually not pronounced at the end of a word:\n• e (porte = "port")\n• s (livres = "leevr")\n• t (chat = "sha")\n• d (grand = "gron")\n• x (deux = "duh")\n• z (nez = "nay")',
          ),
          _a('حرف آخرِ ساکت', 'Silent final letters', [
            _w('Petit', '«پتی»', 'کوچک', 'small', 't آخر خوانده نمی‌شود', 'final t is silent'),
            _w('Grand', '«گران»', 'بزرگ', 'big', 'd آخر خوانده نمی‌شود', 'final d is silent'),
            _w('Chats', '«شا»', 'گربه‌ها', 'cats', 's آخر خوانده نمی‌شود', 'final s is silent'),
            _w('Deux', '«دُو»', 'دو', 'two', 'x آخر خوانده نمی‌شود', 'final x is silent'),
            _w('Parlez', '«پارله»', 'حرف بزنید', 'you speak', 'z آخر خوانده نمی‌شود', 'final z is silent'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'این قانون استثنا هم دارد. بعضی کلمه‌ها حرف آخرشان خوانده می‌شود. ولی برای مبتدی، فعلاً فرض کن حروف آخر خوانده نمی‌شوند.',
            'This rule has exceptions. In some words the final letter is pronounced. But as a beginner, for now assume final letters are not pronounced.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر کلمه را بشنو و ببین کدام حرفِ آخر شنیده نمی‌شود. بعد بلند تکرار کن.',
            'Hear each word and notice which final letter you do not hear. Then repeat out loud.',
          ),
        ],
      ),
      PStep(
        'fr4',
        'علامت‌ها: صدا را عوض می‌کنند',
        'Marks: they change the sound',
        'در فرانسوی علامت‌هایی روی حروف هست که صدا را عوض می‌کنند. این علامت‌ها برای تلفظ درست خیلی مهم‌اند.',
        'In French some letters carry marks that change the sound. They are very important for correct pronunciation.',
        [
          _t(
            'علامت اول: é — صدای «اِ» کشیده',
            'Mark 1: é — a long "eh" sound',
            'é صدای «اِ» کشیده می‌دهد (مثل «اِ» در «دِل» ولی کشیده‌تر).',
            'é makes a long "eh" sound (like "eh" in "dell" but longer).',
          ),
          _a('é در عمل', 'é in practice', [
            _w('École', '«اِکُل»', 'مدرسه', 'school', 'é = «اِ» کشیده', 'é = long "eh"'),
            _w('Café', '«کافِه»', 'کافه', 'café', 'é = «اِ» کشیده', 'é = long "eh"'),
            _w('Élève', '«اِلِو»', 'دانش‌آموز', 'pupil', 'é = «اِ» کشیده', 'é = long "eh"'),
            _w('Écrire', '«اِکری»', 'نوشتن', 'to write', 'é = «اِ» کشیده', 'é = long "eh"'),
          ]),
          _t(
            'علامت دوم: è — صدای «اِ» باز',
            'Mark 2: è — an open "eh" sound',
            'è صدای «اِ» باز می‌دهد (مثل «اَ» ولی کمی به «اِ» نزدیک‌تر).',
            'è makes an open "eh" sound (like "a" but a little closer to "eh").',
          ),
          _a('è در عمل', 'è in practice', [
            _w('Père', '«پِر»', 'پدر', 'father', 'è = «اِ» باز', 'è = open "eh"'),
            _w('Mère', '«مِر»', 'مادر', 'mother', 'è = «اِ» باز', 'è = open "eh"'),
            _w('Frère', '«فرِر»', 'برادر', 'brother', 'è = «اِ» باز', 'è = open "eh"'),
            _w('Très', '«ترِ»', 'خیلی', 'very', 'è = «اِ» باز', 'è = open "eh"'),
          ]),
          _t(
            'علامت سوم: ç — «س» قبل از a/o/u',
            'Mark 3: ç — "s" before a/o/u',
            'ç (سِدی) صدای «س» می‌دهد، حتی قبل از a/o/u.\nچرا؟ چون C قبل از a/o/u معمولاً «ک» است. اگر بخواهی «س» بدهد، باید زیرش ç بگذاری.',
            'ç (cedilla) makes an "s" sound, even before a/o/u.\nWhy? C before a/o/u is normally "k". To get "s" you put ç.',
          ),
          _a('ç در عمل', 'ç in practice', [
            _w('Ça', '«سا»', 'این/آن', 'this/that', 'ç قبل از a «س» می‌دهد', 'ç before a gives "s"'),
            _w('Garçon', '«گارسُن»', 'پسر', 'boy', 'ç قبل از o «س» می‌دهد', 'ç before o gives "s"'),
            _w('Reçu', '«رِسو»', 'رسید', 'receipt', 'ç قبل از u «س» می‌دهد', 'ç before u gives "s"'),
          ]),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر کلمه را بشنو. ببین علامت چه صدایی ساخته و همان‌طور تکرار کن.',
            'Hear each word, notice what sound the mark makes and repeat it the same way.',
          ),
        ],
      ),
      PStep(
        'fr5',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، قانون‌ها، حروف آخر و علامت‌ها را می‌شناسی، می‌توانی کلمه بسازی. فرانسوی ساده‌تر از انگلیسی است، چون قانون‌های منظمی دارد.',
        'Now that you know letters, rules, final letters and marks, you can build words. French is simpler than English because its rules are regular.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار. صداها را پشت سر هم بخوان. یادت باشد حروف آخر را نخوان.\nنکتهٔ مهم: ترتیب مهم است. C + H + A + T = Chat (گربه، ولی t خوانده نمی‌شود). ولی T + A + C + H = Tach (معنی ندارد).',
            'Put letters left to right and read the sounds in a row. Remember not to read the final letters.\nImportant: order matters. C + H + A + T = Chat (cat, but the t is silent). T + A + C + H = Tach (no meaning).',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود و معنی‌اش را می‌بینی. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played and its meaning shown; otherwise it says the combination has no meaning.',
            [
              _u('c', '«ک»'), _u('h', '«بی‌صدا»'), _u('a', '«آ»'), _u('t', '«ت»'),
              _u('m', '«م»'), _u('e', '«اِ»'), _u('r', '«ر»'),
              _u('p', '«پ»'), _u('i', '«ای»'), _u('b', '«ب»'),
              _u('o', '«او»'), _u('n', '«ن»'), _u('l', '«ل»'),
              _u('s', '«س»'),
            ],
            const [
              PWord('chat', 'Chat', 'گربه', 'cat'),
              PWord('mer', 'Mer', 'دریا', 'sea'),
              PWord('pie', 'Pie', 'زاغی', 'magpie'),
              PWord('bon', 'Bon', 'خوب', 'good'),
              PWord('mal', 'Mal', 'بد', 'bad'),
              PWord('sel', 'Sel', 'نمک', 'salt'),
              PWord('pas', 'Pas', 'قدم', 'step'),
              PWord('pic', 'Pic', 'قله', 'peak'),
              PWord('sac', 'Sac', 'کیف', 'bag'),
              PWord('pot', 'Pot', 'گلدان', 'pot'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('Chat', 'C + H + A + T', 'گربه', 'cat', 't آخر خوانده نمی‌شود', 'final t is silent'),
            _w('Mer', 'M + E + R', 'دریا', 'sea', '', ''),
            _w('Bon', 'B + O + N', 'خوب', 'good', '', ''),
            _w('Sel', 'S + E + L', 'نمک', 'salt', '', ''),
            _w('Pas', 'P + A + S', 'قدم', 'step', 's آخر خوانده نمی‌شود', 'final s is silent'),
            _w('Sac', 'S + A + C', 'کیف', 'bag', '', ''),
            _w('Pot', 'P + O + T', 'گلدان', 'pot', 't آخر خوانده نمی‌شود', 'final t is silent'),
          ]),
        ],
      ),
      PStep(
        'fr6',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در فرانسوی ترتیب خاصی دارد.',
        'Now that you build words, you can build sentences. A French sentence has a specific order.',
        [
          _t(
            'جمله در فرانسوی',
            'A French sentence',
            'جمله در فرانسوی این‌طور ساخته می‌شود: فاعل + فعل + مفعول. یعنی اول می‌گویی چه کسی، بعد چه کاری، بعد چه چیزی.',
            'A French sentence is built like this: subject + verb + object. First who, then the action, then what.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Je suis étudiant.', '', 'من دانش‌آموزم', 'I am a student',
                '«من + هستم + دانش‌آموز»', '"I + am + student"'),
            _w('Tu es professeur.', '', 'تو معلمی', 'You are a teacher',
                '«تو + هستی + معلم»', '"you + are + teacher"'),
            _w('Il mange du riz.', '', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در فرانسوی، فعل «هستم» (être) در زمان حال معمولاً حذف نمی‌شود (برخلاف روسی و عربی). یعنی «من دانش‌آموز هستم» می‌گویند، نه «من دانش‌آموز».',
            'In French the verb "to be" (être) is normally not dropped in the present tense (unlike Russian and Arabic). You say "I am a student", not "I student".',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این شش قدم چه؟',
            'What next',
            'حالا: ۲۶ حرف فرانسوی را می‌شناسی، صدای اصلی هر حرف را می‌دانی، ۴ قانون مهم صدا را بلدی (C، G، H، S)، می‌دانی حروف آخر معمولاً خوانده نمی‌شوند، ۳ علامت مهم را می‌شناسی (é، è، ç)، می‌توانی کلمه و جمله بسازی.\nاین تازه شروع است. قدم‌های بعدی: ترکیب‌های چند حرفی (CH، OU، OI، AU، EAU)، صداهای بینی (an، en، in، on، un)، قانون‌های بیشتر صدا، کلمه‌های بیشتر، جمله‌های پیچیده‌تر، خواندن متن‌های ساده.\nولی همین شش قدم، پایهٔ همه چیز است.',
            'Now you know the 26 French letters, each letter\'s main sound, the 4 important sound rules (C, G, H, S), that final letters are usually silent, the 3 key marks (é, è, ç), and you can build words and sentences.\nThis is only the beginning. Next: multi-letter combinations (CH, OU, OI, AU, EAU), nasal sounds (an, en, in, on, un), more sound rules, more words, more complex sentences, reading simple texts.\nBut these six steps are the base of everything.',
          ),
          _t(
            'یک نکتهٔ آخر',
            'One last tip',
            'فرانسوی سخت‌ترین بخشش حروف آخر است، نه بقیه. حروفی که نوشته می‌شوند ولی خوانده نمی‌شوند، ممکن است گیجت کنند. با تکرار روزانه، کم‌کم عادت می‌کنی.\nهر روز ۱۰ دقیقه، بهتر از هفته‌ای یک ساعت است. حروف را روی کاغذ بنویس. صداها را بلند تکرار کن. کلمه‌ها را با صدای بلند بخوان.\nاگر این شش قدم را با تمرین انجام بدهی، در یک هفته پایهٔ فرانسوی را داری.',
            'The hardest part of French is the final letters, not the rest. Letters that are written but not read can confuse you. With daily repetition you get used to it.\nTen minutes every day beats one hour a week. Write the letters on paper. Repeat the sounds out loud. Read words aloud.\nDo these six steps with practice and in one week you have the basics of French.',
          ),
        ],
      ),
    ];

// ═════════════════════════════════════════════════════════════════════
// آلمانی
// ═════════════════════════════════════════════════════════════════════

const List<String> _deLetters = [
  'A|«آ»|"ah"|Apfel|سیب|apple', 'B|«ب»|"b"|Ball|توپ|ball',
  'C|«ک» یا «تس» (در قدم ۳)|"k" or "ts" (step 3)|Computer|کامپیوتر|computer',
  'D|«د»|"d"|Danke|ممنون|thank you', 'E|«اِ»|"eh"|Elefant|فیل|elephant',
  'F|«ف»|"f"|Fisch|ماهی|fish', 'G|«گ»|"g"|Garten|باغ|garden',
  'H|«ه»|"h"|Haus|خانه|house', 'I|«ای»|"ee"|Insel|جزیره|island',
  'J|«ی»|"y"|Jahr|سال|year', 'K|«ک»|"k"|Katze|گربه|cat',
  'L|«ل»|"l"|Lampe|لامپ|lamp', 'M|«م»|"m"|Mutter|مادر|mother',
  'N|«ن»|"n"|Nacht|شب|night', 'O|«اُ»|"o"|Obst|میوه|fruit',
  'P|«پ»|"p"|Papier|کاغذ|paper', 'Q|«کو»|"kv"|Quelle|چشمه|spring',
  'R|«ر» (از ته گلو)|"r" (from the throat)|Rot|قرمز|red',
  'S|«ز» (در قدم ۳)|"z" (step 3)|Sonne|خورشید|sun',
  'T|«ت»|"t"|Tisch|میز|table', 'U|«او»|"oo"|Uhr|ساعت|clock',
  'V|«ف»|"f"|Vater|پدر|father', 'W|«و»|"v"|Wasser|آب|water',
  'X|«کس»|"ks"|Taxi|تاکسی|taxi', 'Y|«ی»|"y"|Yoga|یوگا|yoga',
  'Z|«تس»|"ts"|Zeit|زمان|time',
];

const List<String> _deSpecial = [
  'Ä|«اِ»|"eh"|Äpfel|سیب‌ها|apples',
  'Ö|«اُ» (لب گرد)|"o" (rounded lips)|Öl|روغن|oil',
  'Ü|«او» (لب گرد)|"u" (rounded lips)|Übung|تمرین|exercise',
  'ß|«س»|"ss"|Straße|خیابان|street',
];

List<PStep> deDocSteps() => [
      PStep(
        'de1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. بدون این، نمی‌توانی کلمه بخوانی. آلمانی ۲۶ حرف پایه دارد (مثل انگلیسی)، ولی چند حرف صدای متفاوتی دارند.',
        'First learn what sound each letter makes. Without this you cannot read words. German has 26 basic letters (like English) but a few sound different.',
        [
          _t(
            'قبل از شروع: یک چیز را بدان',
            'Before you start',
            'آلمانی با خط لاتین نوشته می‌شود. یعنی همان حروف انگلیسی، ولی با چند حرف اضافه و چند تفاوت. این خبر خوبی است: اگر انگلیسی را بشناسی، خط آلمانی را سریع یاد می‌گیری.\nخبر خوب‌تر: آلمانی تقریباً همیشه یک حرف یک صدا می‌دهد. برخلاف انگلیسی که C هم «ک» است هم «س»، در آلمانی هر حرف یک صدای ثابت دارد. این آلمانی را برای یادگیری آسان می‌کند.\nمسیر یادگیری: اول حروف و صدای اصلی ← بعد حروف خاص ← بعد چهار قانون مهم صدا ← بعد حرف صدادار کوتاه/کشیده ← بعد کلمه ← بعد جمله.',
            'German is written in the Latin script: the same letters as English, with a few extra letters and some differences. Good news: if you know English, you learn the German script fast.\nEven better news: in German almost every letter has one fixed sound. Unlike English where C is both "k" and "s", this makes German easy to learn.\nThe path: letters and main sounds, then special letters, then four important sound rules, then short and long vowels, then words, then sentences.',
          ),
          _signs('۲۶ حرف', 'The 26 letters',
              [for (final r in _deLetters) _lt(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'چند حرف در آلمانی صدای متفاوتی از انگلیسی دارند:\n• V در آلمانی «ف» است (نه «و»).\n• W در آلمانی «و» است (نه «دبلیو»).\n• Z در آلمانی «تس» است (نه «ز»).\n• S در آلمانی معمولاً «ز» است (نه «س»).\n• J در آلمانی «ی» است (نه «ج»).',
            'A few letters sound different from English:\n• V is "f" in German (not "v").\n• W is "v" in German (not "double-u").\n• Z is "ts" in German (not "z").\n• S is usually "z" in German (not "s").\n• J is "y" in German (not "j").',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو، بلند تکرار کن. سه بار. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). Then move on.',
          ),
        ],
      ),
      PStep(
        'de2',
        'حروف خاص آلمانی',
        'Special German letters',
        'حالا که حروف اصلی را می‌شناسی، باید حروف خاص آلمانی را هم یاد بگیری. این حروف در انگلیسی نیستند، ولی در آلمانی خیلی رایج‌اند.',
        'Now that you know the main letters, learn the special German letters. They do not exist in English but are very common in German.',
        [
          _signs('۴ حرف خاص', 'The 4 special letters',
              [for (final r in _deSpecial) _lt(r)]),
          _t(
            'توضیح ساده',
            'Simple explanation',
            'Ä مثل «اِ» در «دِل». Ö مثل «اُ» ولی با لب گرد. Ü مثل «او» ولی با لب گرد. ß مثل «س» ولی کشیده‌تر.',
            'Ä is like "eh" in "dell". Ö is like "o" but with rounded lips. Ü is like "oo" but with rounded lips. ß is like "s" but longer.',
          ),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'Ä، Ö، Ü نسخهٔ «نرم» A، O، U هستند. ß (به آن «اِستسِت» می‌گویند) یک حرف جداست و همیشه «س» خوانده می‌شود.\nنکتهٔ مهم‌تر: در سوئیس، به جای ß از ss استفاده می‌کنند. مثلاً Straße در آلمان، Strasse در سوئیس.',
            'Ä, Ö, Ü are the "soft" versions of A, O, U. ß (called "eszett") is a separate letter and is always read "s".\nEven more important: in Switzerland they write ss instead of ß. For example Straße in Germany, Strasse in Switzerland.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو و بلند تکرار کن. فرقِ Ü و U را با گوش پیدا کن.',
            'Tap each letter, listen and repeat out loud. Hear the difference between Ü and U.',
          ),
        ],
      ),
      PStep(
        'de3',
        'چهار قانونِ مهمِ صدا',
        'Four important sound rules',
        'حالا که همهٔ حروف را می‌شناسی، باید بدانی که چند حرف صدایشان عوض می‌شود. این چهار قانون، مهم‌ترین قانون‌های آلمانی هستند.',
        'Now that you know all the letters, learn that a few change sound. These four rules are the most important in German.',
        [
          _t(
            'قانون ۱: حرف S — معمولاً «ز»',
            'Rule 1: the letter S — usually "z"',
            'قانون ساده: S در آلمانی معمولاً «ز» خوانده می‌شود. ولی در آخر کلمه یا قبل از صامت، «س» خوانده می‌شود.\nچرا؟ در آلمانی قدیم، S بین دو صدا نرم می‌شد و صدای «ز» می‌گرفت. این عادت مانده.',
            'Simple rule: S in German is usually read "z". But at the end of a word or before a consonant it is read "s".\nWhy? In old German, S between two sounds softened and became "z". The habit stayed.',
          ),
          _a('S در عمل', 'S in practice', [
            _w('Sonne', '«ز»', 'خورشید', 'sun', 'S اول «ز» است', 'initial S is "z"'),
            _w('Lesen', '«ز»', 'خواندن', 'to read', 'S بین دو صدا «ز» است', 'S between two sounds is "z"'),
            _w('Haus', '«س»', 'خانه', 'house', 'S آخر «س» است', 'final S is "s"'),
            _w('Straße', '«س»', 'خیابان', 'street', 'S قبل از t «س» است', 'S before t is "s"'),
          ]),
          _t(
            'قانون ۲: حرف V — همیشه «ف»',
            'Rule 2: the letter V — always "f"',
            'قانون ساده: V در آلمانی همیشه «ف» خوانده می‌شود.\nچرا؟ این یک قانون ثابت در آلمانی است. V هیچ‌وقت «و» خوانده نمی‌شود.',
            'Simple rule: V in German is always read "f".\nWhy? This is a fixed rule in German. V is never read "v".',
          ),
          _a('V در عمل', 'V in practice', [
            _w('Vater', '«فاتر»', 'پدر', 'father', 'V «ف» است', 'V is "f"'),
            _w('Vogel', '«فوگل»', 'پرنده', 'bird', 'V «ف» است', 'V is "f"'),
            _w('Viel', '«فیل»', 'زیاد', 'much', 'V «ف» است', 'V is "f"'),
            _w('Von', '«فُن»', 'از', 'from', 'V «ف» است', 'V is "f"'),
          ]),
          _t(
            'قانون ۳: حرف W — همیشه «و»',
            'Rule 3: the letter W — always "v"',
            'قانون ساده: W در آلمانی همیشه «و» خوانده می‌شود.\nچرا؟ این یک قانون ثابت در آلمانی است. W هیچ‌وقت «دبلیو» خوانده نمی‌شود.',
            'Simple rule: W in German is always read "v" (like Persian «و»).\nWhy? This is a fixed rule in German. W is never read "double-u".',
          ),
          _a('W در عمل', 'W in practice', [
            _w('Wasser', '«واسر»', 'آب', 'water', 'W «و» است', 'W is "v"'),
            _w('Wein', '«واین»', 'شراب', 'wine', 'W «و» است', 'W is "v"'),
            _w('Wetter', '«وِتر»', 'هوا', 'weather', 'W «و» است', 'W is "v"'),
            _w('Wolf', '«وُلف»', 'گرگ', 'wolf', 'W «و» است', 'W is "v"'),
          ]),
          _t(
            'قانون ۴: ترکیب‌های چند حرفی — یک صدای جدید',
            'Rule 4: multi-letter combinations — a new sound',
            'قانون ساده: بعضی وقت‌ها چند حرف کنار هم یک صدای کاملاً جدید می‌دهند. این‌ها را باید حفظ کنی.\nچرا؟ چون این ترکیب‌ها از آلمانی قدیم مانده‌اند و هر کدام یک صدا دارند.\nنکتهٔ مهم: CH در آلمانی دو صدا دارد: «خ» (بعد از a/o/u) و «ش» نرم (بعد از e/i). فعلاً «خ» را یاد بگیر.',
            'Simple rule: sometimes several letters together make a completely new sound. You have to memorize these.\nWhy? These combinations come from old German and each has one sound.\nImportant: CH has two sounds in German: "kh" (after a/o/u) and a soft "sh" (after e/i). For now learn "kh".',
          ),
          _a('ترکیب‌ها در عمل', 'Combinations in practice', [
            _w('Buch', '«خ»', 'کتاب', 'book', 'CH = «خ»', 'CH = "kh"'),
            _w('Schule', '«ش»', 'مدرسه', 'school', 'SCH = «ش»', 'SCH = "sh"'),
            _w('Eis', '«آی»', 'یخ', 'ice', 'EI = «آی»', 'EI = "eye"'),
            _w('Liebe', '«ای»', 'عشق', 'love', 'IE = «ای»', 'IE = "ee"'),
            _w('Haus', '«آو»', 'خانه', 'house', 'AU = «آو»', 'AU = "ow"'),
            _w('Euro', '«اوی»', 'یورو', 'euro', 'EU = «اوی»', 'EU = "oy"'),
            _w('Häuser', '«اوی»', 'خانه‌ها', 'houses', 'ÄU = «اوی»', 'ÄU = "oy"'),
            _w('Stadt', '«شت»', 'شهر', 'city', 'ST = «شت» (اول کلمه)', 'ST = "sht" (word start)'),
            _w('Sport', '«شپ»', 'ورزش', 'sport', 'SP = «شپ» (اول کلمه)', 'SP = "shp" (word start)'),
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
        'de4',
        'حرف صدادار کوتاه و کشیده',
        'Short and long vowels',
        'حالا که چهار قانون مهم را می‌دانی، باید بدانی که هر حرف صدادار (a، e، i، o، u) دو حالت دارد: کوتاه و کشیده. این در آلمانی خیلی مهم است.',
        'Now that you know the four rules, learn that each vowel (a, e, i, o, u) has two forms: short and long. This is very important in German.',
        [
          _a('کوتاه و کشیده', 'Short and long', [
            _w('Mann', '«اَ»', 'مرد', 'man', 'A کوتاه', 'A short'),
            _w('Bahn', '«آ»', 'راه‌آهن', 'railway', 'A کشیده', 'A long'),
            _w('Bett', '«اِ»', 'تخت', 'bed', 'E کوتاه', 'E short'),
            _w('Beet', '«اِ» کشیده', 'تخت گل', 'flower bed', 'E کشیده', 'E long'),
            _w('Tisch', '«اِ»', 'میز', 'table', 'I کوتاه', 'I short'),
            _w('Liebe', '«ای»', 'عشق', 'love', 'I کشیده', 'I long'),
            _w('Sonne', '«اُ»', 'خورشید', 'sun', 'O کوتاه', 'O short'),
            _w('Sohn', '«او»', 'پسر', 'son', 'O کشیده', 'O long'),
            _w('Mutter', '«او» کوتاه', 'مادر', 'mother', 'U کوتاه', 'U short'),
            _w('Uhr', '«او» کشیده', 'ساعت', 'clock', 'U کشیده', 'U long'),
          ]),
          _t(
            'قانون ساده',
            'Simple rule',
            'اگر بعد از حرف صدادار دو صامت بیاید، حرف صدادار کوتاه است. اگر یک صامت بیاید، کشیده است.\nمثال: Mann = «مان» (کوتاه، چون nn بعدش آمده). Bahn = «بان» (کشیده، چون h بعدش آمده).',
            'If two consonants follow the vowel, the vowel is short. If one consonant follows, it is long.\nExample: Mann = "mahn" (short, because nn follows). Bahn = "bahn" (long, because h follows).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'جفت‌ها را پشتِ‌هم بشنو (Mann / Bahn) و فرقِ کوتاه و کشیده را حس کن. بعد بلند تکرار کن.',
            'Hear the pairs one after another (Mann / Bahn) and feel the short/long difference. Then repeat out loud.',
          ),
        ],
      ),
      PStep(
        'de5',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، قانون‌ها و کوتاه/کشیده را می‌شناسی، می‌توانی کلمه بسازی. آلمانی ساده‌تر از انگلیسی است، چون هر حرف یک صدا دارد.',
        'Now that you know letters, rules and short/long vowels, you can build words. German is simpler than English because each letter has one sound.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار. صداها را پشت سر هم بخوان.\nنکتهٔ مهم: ترتیب مهم است. H + A + U + S = Haus (خانه). ولی S + U + A + H = Suah (معنی ندارد).',
            'Put letters left to right and read the sounds in a row.\nImportant: order matters. H + A + U + S = Haus (house). S + U + A + H = Suah (no meaning).',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود و معنی‌اش را می‌بینی. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played and its meaning shown; otherwise it says the combination has no meaning.',
            [
              _u('h', '«ه»'), _u('a', '«آ»'), _u('u', '«او»'), _u('s', '«ز/س»'),
              _u('b', '«ب»'), _u('ch', '«خ»'), _u('t', '«ت»'), _u('i', '«ای»'),
              _u('sch', '«ش»'), _u('f', '«ف»'), _u('m', '«م»'), _u('nn', '«ن»'),
              _u('ll', '«ل»'), _u('o', '«اُ»'), _u('w', '«و»'), _u('ss', '«س»'),
              _u('g', '«گ»'), _u('r', '«ر»'), _u('e', '«اِ»'), _u('n', '«ن»'),
              _u('k', '«ک»'), _u('tz', '«تس»'),
            ],
            const [
              PWord('haus', 'Haus', 'خانه', 'house'),
              PWord('buch', 'Buch', 'کتاب', 'book'),
              PWord('tisch', 'Tisch', 'میز', 'table'),
              PWord('fisch', 'Fisch', 'ماهی', 'fish'),
              PWord('mann', 'Mann', 'مرد', 'man'),
              PWord('ball', 'Ball', 'توپ', 'ball'),
              PWord('sonne', 'Sonne', 'خورشید', 'sun'),
              PWord('wasser', 'Wasser', 'آب', 'water'),
              PWord('garten', 'Garten', 'باغ', 'garden'),
              PWord('katze', 'Katze', 'گربه', 'cat'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('Haus', 'H + A + U + S', 'خانه', 'house', '', ''),
            _w('Buch', 'B + U + CH', 'کتاب', 'book', '', ''),
            _w('Tisch', 'T + I + SCH', 'میز', 'table', '', ''),
            _w('Fisch', 'F + I + SCH', 'ماهی', 'fish', '', ''),
            _w('Mann', 'M + A + NN', 'مرد', 'man', '', ''),
            _w('Ball', 'B + A + LL', 'توپ', 'ball', '', ''),
            _w('Sonne', 'S + O + NN + E', 'خورشید', 'sun', '', ''),
            _w('Wasser', 'W + A + SS + E + R', 'آب', 'water', '', ''),
            _w('Garten', 'G + A + R + T + E + N', 'باغ', 'garden', '', ''),
            _w('Katze', 'K + A + TZ + E', 'گربه', 'cat', '', ''),
          ]),
        ],
      ),
      PStep(
        'de6',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در آلمانی ترتیب خاصی دارد.',
        'Now that you build words, you can build sentences. A German sentence has a specific order.',
        [
          _t(
            'جمله در آلمانی',
            'A German sentence',
            'جمله در آلمانی این‌طور ساخته می‌شود: فاعل + فعل + مفعول. یعنی اول می‌گویی چه کسی، بعد چه کاری، بعد چه چیزی. (در جمله‌های ساده.)',
            'A German sentence is built like this: subject + verb + object. First who, then the action, then what. (In simple sentences.)',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Ich bin Student.', '', 'من دانش‌آموزم', 'I am a student',
                '«من + هستم + دانش‌آموز»', '"I + am + student"'),
            _w('Du bist Lehrer.', '', 'تو معلمی', 'You are a teacher',
                '«تو + هستی + معلم»', '"you + are + teacher"'),
            _w('Er isst Reis.', '', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در آلمانی، فعل «هستم» (sein) در زمان حال حذف نمی‌شود. یعنی «من دانش‌آموز هستم» می‌گویند، نه «من دانش‌آموز».',
            'In German the verb "to be" (sein) is not dropped in the present tense. You say "I am a student", not "I student".',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این شش قدم چه؟',
            'What next',
            'حالا: ۲۶ حرف پایه آلمانی را می‌شناسی، ۴ حرف خاص را بلدی (Ä، Ö، Ü، ß)، ۴ قانون مهم صدا را می‌شناسی (S، V، W، ترکیب‌ها)، می‌دانی حرف صدادار کوتاه و کشیده چه تفاوتی دارد، می‌توانی کلمه و جمله بسازی.\nاین تازه شروع است. قدم‌های بعدی: ترکیب‌های بیشتر (PF، TS، QU)، قانون‌های بیشتر صدا، حالت‌های اسمی (cases)، صرف فعل، جمله‌های پیچیده‌تر، خواندن متن‌های ساده.\nولی همین شش قدم، پایهٔ همه چیز است.',
            'Now you know the 26 basic German letters, the 4 special letters (Ä, Ö, Ü, ß), the 4 important sound rules (S, V, W, combinations), the difference between short and long vowels, and you can build words and sentences.\nThis is only the beginning. Next: more combinations (PF, TS, QU), more sound rules, noun cases, verb conjugation, more complex sentences, reading simple texts.\nBut these six steps are the base of everything.',
          ),
          _t(
            'یک نکتهٔ آخر',
            'One last tip',
            'آلمانی سخت‌ترین بخشش دستور زبان است، نه تلفظ. تلفظ آلمانی منظم است و هر حرف یک صدا دارد. اگر این شش قدم را محکم یاد بگیری، می‌توانی هر کلمهٔ آلمانی را که می‌بینی، درست بخوانی.\nهر روز ۱۰ دقیقه، بهتر از هفته‌ای یک ساعت است. حروف را روی کاغذ بنویس. صداها را بلند تکرار کن. کلمه‌ها را با صدای بلند بخوان.\nاگر این شش قدم را با تمرین انجام بدهی، در یک هفته پایهٔ آلمانی را داری.',
            'The hardest part of German is grammar, not pronunciation. German pronunciation is regular and each letter has one sound. Learn these six steps well and you can read any German word you see.\nTen minutes every day beats one hour a week. Write the letters on paper. Repeat the sounds out loud. Read words aloud.\nDo these six steps with practice and in one week you have the basics of German.',
          ),
        ],
      ),
    ];

// ═════════════════════════════════════════════════════════════════════
// ایتالیایی
// ═════════════════════════════════════════════════════════════════════

const List<String> _itLetters = [
  'A|«آ»|"ah"|Amore|عشق|love', 'B|«ب»|"b"|Banco|نیمکت|bench',
  'C|«ک» یا «چ» (در قدم ۲)|"k" or "ch" (step 2)|Casa|خانه|house',
  'D|«د»|"d"|Dente|دندان|tooth', 'E|«اِ»|"eh"|Elefante|فیل|elephant',
  'F|«ف»|"f"|Fiocco|پاپیون|bow',
  'G|«گ» یا «ج» (در قدم ۲)|"g" or "j" (step 2)|Gatto|گربه|cat',
  'H|صدا ندارد|silent|Hotel|هتل|hotel', 'I|«ای»|"ee"|Isola|جزیره|island',
  'L|«ل»|"l"|Luna|ماه|moon', 'M|«م»|"m"|Mano|دست|hand',
  'N|«ن»|"n"|Notte|شب|night', 'O|«او»|"oh"|Occhio|چشم|eye',
  'P|«پ»|"p"|Pane|نان|bread', 'Q|«کو»|"kw"|Quadro|تابلو|picture',
  'R|«ر» (غلتان)|"r" (rolled)|Rosa|گل رز|rose',
  'S|«س» یا «ز» (در قدم ۲)|"s" or "z" (step 2)|Sole|خورشید|sun',
  'T|«ت»|"t"|Tavolo|میز|table', 'U|«او»|"oo"|Uva|انگور|grapes',
  'V|«و»|"v"|Vino|شراب|wine', 'Z|«تس»|"ts"|Zaino|کوله‌پشتی|backpack',
];

const List<String> _itCombos = [
  'CH|«ک»|"k"|Chiesa|کلیسا|church',
  'GH|«گ»|"g"|Ghiaccio|یخ|ice',
  'GLI|«لی»|"ly"|Famiglia|خانواده|family',
  'GN|«نی»|"ny"|Bagno|حمام|bathroom',
  'SC|«ش»|"sh"|Scienza|علم|science',
  'Z|«تس»|"ts"|Pizza|پیتزا|pizza',
];

List<PStep> itDocSteps() => [
      PStep(
        'it1',
        'حروف و صدای اصلی',
        'Letters and their main sounds',
        'اول باید بدانی هر حرف چه صدایی می‌دهد. بدون این، نمی‌توانی کلمه بخوانی. ایتالیایی ۲۱ حرف دارد (۵ حرف کمتر از انگلیسی: J، K، W، X، Y فقط در کلمات خارجی استفاده می‌شوند).',
        'First learn what sound each letter makes. Without this you cannot read words. Italian has 21 letters (5 fewer than English: J, K, W, X, Y are used only in foreign words).',
        [
          _t(
            'قبل از شروع: یک چیز را بدان',
            'Before you start',
            'ایتالیایی با خط لاتین نوشته می‌شود. یعنی همان حروف انگلیسی، با چند تفاوت کوچک. این خبر خوبی است: اگر انگلیسی را بشناسی، خط ایتالیایی را سریع یاد می‌گیری.\nخبر خوب‌تر: ایتالیایی تقریباً همیشه یک حرف یک صدا می‌دهد. برخلاف انگلیسی که C هم «ک» است هم «س»، در ایتالیایی هر حرف یک صدای ثابت دارد (با چند استثنای ساده). این ایتالیایی را یکی از آسان‌ترین زبان‌ها برای تلفظ می‌کند.\nولی چند چیز خاص دارد: چند حرف ترکیبی یک صدا می‌دهند (مثل CH، GH، GLI، GN)، چند حرف بسته به حرف بعدی صدایشان عوض می‌شود (مثل C، G، S)، حروف صدادار در آخر کلمه معمولاً خوانده می‌شوند (برخلاف فرانسوی)، و استرس کلمه مهم است.\nمسیر یادگیری: اول حروف و صدای اصلی ← بعد چهار قانون مهم صدا ← بعد ترکیب‌های خاص ← بعد حروف صدادار ← بعد کلمه ← بعد جمله.',
            'Italian is written in the Latin script: the same letters as English with a few small differences. Good news: if you know English, you learn the Italian script fast.\nEven better news: in Italian almost every letter has one fixed sound. Unlike English where C is both "k" and "s", Italian has one fixed sound per letter (with a few simple exceptions). This makes Italian one of the easiest languages to pronounce.\nBut it has a few special things: some letter groups make one sound (CH, GH, GLI, GN), some letters change sound depending on the next letter (C, G, S), final vowels are usually pronounced (unlike French), and word stress matters.\nThe path: letters and main sounds, then four important sound rules, then special combinations, then vowels, then words, then sentences.',
          ),
          _signs('۲۱ حرف', 'The 21 letters',
              [for (final r in _itLetters) _lt(r)]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'چند حرف در ایتالیایی صدای متفاوتی از انگلیسی دارند:\n• H همیشه صدا ندارد (مثل hotel = «اُتل»).\n• Z معمولاً «تس» است (نه «ز»).\n• R با غلتک زبان گفته می‌شود (مثل «ر» اسپانیایی).\n• C و G بسته به حرف بعدی صدا عوض می‌کنند (در قدم ۲).',
            'A few letters sound different from English:\n• H is always silent (hotel = "otel").\n• Z is usually "ts" (not "z").\n• R is rolled with the tongue (like Spanish "r").\n• C and G change sound depending on the next letter (step 2).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر حرف بزن، بشنو، بلند تکرار کن. سه بار. بعد برو بعدی.',
            'Tap each letter, listen and repeat out loud (three times). Then move on.',
          ),
        ],
      ),
      PStep(
        'it2',
        'چهار قانونِ مهمِ صدا',
        'Four important sound rules',
        'حالا که صدای اصلی هر حرف را می‌دانی، باید بدانی که چند حرف صدایشان عوض می‌شود. این چهار قانون، مهم‌ترین قانون‌های ایتالیایی هستند. اگر این چهار تا را بلد باشی، می‌توانی خیلی از کلمه‌ها را درست بخوانی.',
        'Now that you know each letter\'s main sound, learn that a few letters change sound. These four rules are the most important in Italian. Know them and you can read many words correctly.',
        [
          _t(
            'قانون ۱: حرف C — دو صدا',
            'Rule 1: the letter C — two sounds',
            'قانون ساده: C قبل از a / o / u = «ک». C قبل از e / i = «چ».\nچرا؟ در ایتالیایی قدیم، C قبل از حروف نرم (e/i) نرم می‌شد و صدای «چ» می‌گرفت. این عادت در زبان مانده.\nنکتهٔ مهم: اگر بخواهی C قبل از e/i صدای «ک» بدهد، باید حرف h بین آن‌ها بگذاری: che = «که»، chi = «کی».',
            'Simple rule: C before a / o / u = "k". C before e / i = "ch".\nWhy? In old Italian, C softened before the soft letters (e/i) and became "ch". The habit stayed.\nImportant: to get "k" before e/i, put an h between them: che = "keh", chi = "kee".',
          ),
          _a('C در عمل', 'C in practice', [
            _w('Casa', '«ک»', 'خانه', 'house', 'چون بعدش a آمده', 'a follows'),
            _w('Cosa', '«ک»', 'چیز', 'thing', 'چون بعدش o آمده', 'o follows'),
            _w('Cura', '«ک»', 'مراقبت', 'care', 'چون بعدش u آمده', 'u follows'),
            _w('Cena', '«چ»', 'شام', 'dinner', 'چون بعدش e آمده', 'e follows'),
            _w('Città', '«چ»', 'شهر', 'city', 'چون بعدش i آمده', 'i follows'),
          ]),
          _t(
            'قانون ۲: حرف G — دو صدا',
            'Rule 2: the letter G — two sounds',
            'قانون ساده: G قبل از a / o / u = «گ». G قبل از e / i = «ج».\nچرا؟ دقیقاً مثل C. G هم قبل از حروف نرم (e/i) نرم می‌شود و صدای «ج» می‌گیرد.\nنکتهٔ مهم: اگر بخواهی G قبل از e/i صدای «گ» بدهد، باید حرف h بین آن‌ها بگذاری: ghe = «گه»، ghi = «گی».',
            'Simple rule: G before a / o / u = "g". G before e / i = "j".\nWhy? Exactly like C: G also softens before the soft letters (e/i) and becomes "j".\nImportant: to get "g" before e/i, put an h between them: ghe = "geh", ghi = "ghee".',
          ),
          _a('G در عمل', 'G in practice', [
            _w('Gatto', '«گ»', 'گربه', 'cat', 'چون بعدش a آمده', 'a follows'),
            _w('Gola', '«گ»', 'گلو', 'throat', 'چون بعدش o آمده', 'o follows'),
            _w('Gusto', '«گ»', 'سلیقه', 'taste', 'چون بعدش u آمده', 'u follows'),
            _w('Gelato', '«ج»', 'بستنی', 'ice cream', 'چون بعدش e آمده', 'e follows'),
            _w('Giro', '«ج»', 'چرخش', 'turn', 'چون بعدش i آمده', 'i follows'),
          ]),
          _t(
            'قانون ۳: حرف H — همیشه ساکت',
            'Rule 3: the letter H — always silent',
            'قانون ساده: H در ایتالیایی همیشه صدا ندارد. فقط نوشته می‌شود، ولی خوانده نمی‌شود.\nچرا؟ این یک قانون ثابت در ایتالیایی است. H هیچ‌وقت صدا ندارد.\nنکتهٔ مهم: H فقط یک کار دارد: وقتی بین C/G و e/i می‌آید، صدای «ک/گ» را حفظ می‌کند (مثل che = «که»).',
            'Simple rule: H in Italian is always silent. It is written but not read.\nWhy? This is a fixed rule in Italian. H never has a sound.\nImportant: H has only one job: between C/G and e/i it keeps the "k/g" sound (che = "keh").',
          ),
          _a('H در عمل', 'H in practice', [
            _w('Hotel', '«اُتل»', 'هتل', 'hotel', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Ho', '«اُ»', 'دارم', 'I have', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hai', '«آی»', 'داری', 'you have', 'H خوانده نمی‌شود', 'H is silent'),
            _w('Hanno', '«آنو»', 'دارند', 'they have', 'H خوانده نمی‌شود', 'H is silent'),
          ]),
          _t(
            'قانون ۴: حرف S — دو صدا',
            'Rule 4: the letter S — two sounds',
            'قانون ساده: S بین دو حرف صدادار = «ز». S در بقیهٔ جاها = «س».\nچرا؟ در ایتالیایی، S بین دو صدا نرم می‌شود و صدای «ز» می‌گیرد.',
            'Simple rule: S between two vowels = "z". S elsewhere = "s".\nWhy? In Italian, S between two sounds softens and becomes "z".',
          ),
          _a('S در عمل', 'S in practice', [
            _w('Casa', '«ز»', 'خانه', 'house', 'چون بین a و a آمده', 'between a and a'),
            _w('Rosa', '«ز»', 'گل رز', 'rose', 'چون بین o و a آمده', 'between o and a'),
            _w('Sole', '«س»', 'خورشید', 'sun', 'چون اول کلمه است', 'at the start of the word'),
            _w('Corso', '«س»', 'دوره', 'course', 'چون بعد از r آمده', 'after r'),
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
        'it3',
        'ترکیب‌های خاص: یک صدای جدید',
        'Special combinations: a new sound',
        'حالا که چهار قانون مهم را می‌دانی، باید ترکیب‌های خاص ایتالیایی را هم یاد بگیری. این ترکیب‌ها یک صدای کاملاً جدید می‌دهند.',
        'Now that you know the four rules, learn the special Italian combinations. They make a completely new sound.',
        [
          _signs('ترکیب‌ها', 'The combinations',
              [for (final r in _itCombos) _lt(r)]),
          _t(
            'توضیح ساده',
            'Simple explanation',
            'CH = C + H = «ک» (حتی قبل از e/i). GH = G + H = «گ» (حتی قبل از e/i). GLI مثل «لی» ولی نرم‌تر. GN مثل «نی» در «نی». SC قبل از e/i = «ش». Z مثل «تس».',
            'CH = C + H = "k" (even before e/i). GH = G + H = "g" (even before e/i). GLI is like "ly" but softer. GN is like "ny". SC before e/i = "sh". Z is like "ts".',
          ),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'GLI و GN صداهایی دارند که در فارسی معادل دقیق ندارند. GLI مثل «لی» ولی زبان به سقف دهان می‌چسبد. GN مثل «نی» در «نی» ولی نرم‌تر.',
            'GLI and GN have sounds with no exact Persian equivalent. GLI is like "ly" but the tongue touches the roof of the mouth. GN is like "ny" but softer.',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'روی هر ترکیب بزن، کلمهٔ مثال را بشنو و بلند تکرار کن.',
            'Tap each combination, hear the example word and repeat out loud.',
          ),
        ],
      ),
      PStep(
        'it4',
        'حرف صدادار: همیشه واضح',
        'Vowels: always clear',
        'حالا که ترکیب‌ها را می‌شناسی، باید بدانی که در ایتالیایی حروف صدادار همیشه واضح خوانده می‌شوند. برخلاف انگلیسی که حروف صدادار گاهی ضعیف می‌شوند، در ایتالیایی هر حرف صدادار صدای کامل خودش را می‌دهد.',
        'Now that you know the combinations, learn that in Italian vowels are always pronounced clearly. Unlike English where vowels sometimes get weak, in Italian every vowel gives its full sound.',
        [
          _a('پنج حرف صدادار', 'The five vowels', [
            _w('Casa', '«آ»', 'خانه', 'house', 'A = «آ»', 'A = "ah"'),
            _w('Bene', '«اِ»', 'خوب', 'well', 'E = «اِ»', 'E = "eh"'),
            _w('Vino', '«ای»', 'شراب', 'wine', 'I = «ای»', 'I = "ee"'),
            _w('Solo', '«او»', 'تنها', 'alone', 'O = «او»', 'O = "oh"'),
            _w('Luna', '«او»', 'ماه', 'moon', 'U = «او»', 'U = "oo"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در ایتالیایی، حروف صدادار در آخر کلمه معمولاً خوانده می‌شوند (برخلاف فرانسوی). مثلاً casa = «کازا» (a آخر خوانده می‌شود).',
            'In Italian, final vowels are usually pronounced (unlike French). For example casa = "kaza" (the final a is read).',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            'هر کلمه را بشنو و ببین حرف آخر هم شنیده می‌شود. بعد بلند تکرار کن.',
            'Hear each word and notice that the final letter is heard too. Then repeat out loud.',
          ),
        ],
      ),
      PStep(
        'it5',
        'کلمه بساز',
        'Build words',
        'حالا که حروف، قانون‌ها و ترکیب‌ها را می‌شناسی، می‌توانی کلمه بسازی. ایتالیایی ساده‌تر از انگلیسی است، چون هر حرف یک صدا دارد.',
        'Now that you know letters, rules and combinations, you can build words. Italian is simpler than English because each letter has one sound.',
        [
          _t(
            'چطور کار می‌کند؟',
            'How it works',
            'حروف را از چپ به راست کنار هم بگذار. صداها را پشت سر هم بخوان.\nنکتهٔ مهم: ترتیب مهم است. C + A + S + A = Casa (خانه). ولی S + A + C + A = Saca (معنی ندارد).',
            'Put letters left to right and read the sounds in a row.\nImportant: order matters. C + A + S + A = Casa (house). S + A + C + A = Saca (no meaning).',
          ),
          PBlock.build(
            'خودت کلمه بساز',
            'Build words yourself',
            'حروف را به ترتیب بزن. اگر کلمهٔ واقعی شد، صدایش پخش می‌شود و معنی‌اش را می‌بینی. وگرنه می‌نویسد «این ترکیب معنی ندارد».',
            'Tap letters in order. A real word is played and its meaning shown; otherwise it says the combination has no meaning.',
            [
              _u('c', '«ک»'), _u('a', '«آ»'), _u('s', '«س/ز»'),
              _u('g', '«گ»'), _u('t', '«ت»'), _u('o', '«او»'),
              _u('l', '«ل»'), _u('e', '«اِ»'), _u('u', '«او»'),
              _u('n', '«ن»'), _u('p', '«پ»'), _u('v', '«و»'),
              _u('i', '«ای»'), _u('r', '«ر»'), _u('m', '«م»'),
              _u('d', '«د»'),
            ],
            const [
              PWord('casa', 'Casa', 'خانه', 'house'),
              PWord('gatto', 'Gatto', 'گربه', 'cat'),
              PWord('sole', 'Sole', 'خورشید', 'sun'),
              PWord('luna', 'Luna', 'ماه', 'moon'),
              PWord('pane', 'Pane', 'نان', 'bread'),
              PWord('vino', 'Vino', 'شراب', 'wine'),
              PWord('rosa', 'Rosa', 'گل رز', 'rose'),
              PWord('mano', 'Mano', 'دست', 'hand'),
              PWord('notte', 'Notte', 'شب', 'night'),
              PWord('dente', 'Dente', 'دندان', 'tooth'),
            ],
          ),
          _a('کلمه‌ها را بشنو', 'Hear the words', [
            _w('Casa', 'C + A + S + A', 'خانه', 'house', '', ''),
            _w('Gatto', 'G + A + T + T + O', 'گربه', 'cat', '', ''),
            _w('Sole', 'S + O + L + E', 'خورشید', 'sun', '', ''),
            _w('Luna', 'L + U + N + A', 'ماه', 'moon', '', ''),
            _w('Pane', 'P + A + N + E', 'نان', 'bread', '', ''),
            _w('Vino', 'V + I + N + O', 'شراب', 'wine', '', ''),
            _w('Rosa', 'R + O + S + A', 'گل رز', 'rose', '', ''),
            _w('Mano', 'M + A + N + O', 'دست', 'hand', '', ''),
            _w('Notte', 'N + O + T + T + E', 'شب', 'night', '', ''),
            _w('Dente', 'D + E + N + T + E', 'دندان', 'tooth', '', ''),
          ]),
        ],
      ),
      PStep(
        'it6',
        'اولین جمله را بساز',
        'Build your first sentence',
        'حالا که کلمه می‌سازی، می‌توانی جمله هم بسازی. جمله در ایتالیایی ترتیب خاصی دارد.',
        'Now that you build words, you can build sentences. An Italian sentence has a specific order.',
        [
          _t(
            'جمله در ایتالیایی',
            'An Italian sentence',
            'جمله در ایتالیایی این‌طور ساخته می‌شود: فاعل + فعل + مفعول. یعنی اول می‌گویی چه کسی، بعد چه کاری، بعد چه چیزی.',
            'An Italian sentence is built like this: subject + verb + object. First who, then the action, then what.',
          ),
          _a('سه جمله', 'Three sentences', [
            _w('Io sono studente.', '', 'من دانش‌آموزم', 'I am a student',
                '«من + هستم + دانش‌آموز»', '"I + am + student"'),
            _w('Tu sei insegnante.', '', 'تو معلمی', 'You are a teacher',
                '«تو + هستی + معلم»', '"you + are + teacher"'),
            _w('Lui mangia riso.', '', 'او برنج می‌خورد', 'He eats rice',
                '«او + می‌خورد + برنج»', '"he + eats + rice"'),
          ]),
          _t(
            'نکتهٔ مهم',
            'Important note',
            'در ایتالیایی، فعل «هستم» (essere) در زمان حال حذف نمی‌شود. یعنی «من دانش‌آموز هستم» می‌گویند، نه «من دانش‌آموز».',
            'In Italian the verb "to be" (essere) is not dropped in the present tense. You say "I am a student", not "I student".',
          ),
          _t(
            'کاری که باید بکنی',
            'What to do',
            '۱) جمله را ببین. ۲) صدایش را بشنو. ۳) معنی‌اش را بخوان. ۴) توضیحِ کلمه‌به‌کلمه را بخوان. ۵) خودت جمله را بلند بگو.',
            '1) See the sentence. 2) Hear it. 3) Read its meaning. 4) Read the word-by-word note. 5) Say it out loud.',
          ),
          _t(
            'بعد از این شش قدم چه؟',
            'What next',
            'حالا: ۲۱ حرف ایتالیایی را می‌شناسی، صدای اصلی هر حرف را می‌دانی، ۴ قانون مهم صدا را بلدی (C، G، H، S)، ترکیب‌های خاص را می‌شناسی (CH، GH، GLI، GN، SC)، می‌دانی حروف صدادار همیشه واضح خوانده می‌شوند، می‌توانی کلمه و جمله بسازی.\nاین تازه شروع است. قدم‌های بعدی: استرس کلمه، ترکیب‌های بیشتر، صرف فعل، جمله‌های پیچیده‌تر، خواندن متن‌های ساده.\nولی همین شش قدم، پایهٔ همه چیز است.',
            'Now you know the 21 Italian letters, each letter\'s main sound, the 4 important sound rules (C, G, H, S), the special combinations (CH, GH, GLI, GN, SC), that vowels are always pronounced clearly, and you can build words and sentences.\nThis is only the beginning. Next: word stress, more combinations, verb conjugation, more complex sentences, reading simple texts.\nBut these six steps are the base of everything.',
          ),
          _t(
            'یک نکتهٔ آخر',
            'One last tip',
            'ایتالیایی یکی از آسان‌ترین زبان‌ها برای تلفظ است. چون تقریباً هر حرف یک صدا دارد و حروف صدادار همیشه واضح خوانده می‌شوند. اگر این شش قدم را محکم یاد بگیری، می‌توانی هر کلمهٔ ایتالیایی را که می‌بینی، درست بخوانی.\nهر روز ۱۰ دقیقه، بهتر از هفته‌ای یک ساعت است. حروف را روی کاغذ بنویس. صداها را بلند تکرار کن. کلمه‌ها را با صدای بلند بخوان.\nاگر این شش قدم را با تمرین انجام بدهی، در یک هفته پایهٔ ایتالیایی را داری.',
            'Italian is one of the easiest languages to pronounce, because almost every letter has one sound and vowels are always read clearly. Learn these six steps well and you can read any Italian word you see.\nTen minutes every day beats one hour a week. Write the letters on paper. Repeat the sounds out loud. Read words aloud.\nDo these six steps with practice and in one week you have the basics of Italian.',
          ),
        ],
      ),
    ];
