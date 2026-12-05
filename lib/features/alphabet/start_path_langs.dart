// 🧭 مسیرهای اختصاصیِ «الفبا، خط و تلفظ» برای هر خانواده‌ی زبان.
// قاعده‌ی کلی: «واحدِ پایه» در هر زبان فرق دارد و مسیر همان را یاد می‌دهد:
//  • لاتین/سیریلیک: حرف (فقط صدا) ← کلمه          • چینی: کاراکتر (صدا + معنی) ← کلمه
//  • ژاپنی: هجا (کانا) + کاراکتر (کانجی)             • عربی/فارسی: حرف + (ریشه و الگو در عربی)
//  • کره‌ای: حرف ← بلوکِ هجا ← کلمه                  • هندی: همخوان + علامتِ مصوت ← هجا ← کلمه
import 'start_path_model.dart';

PBlock _t(String hf, String he, String bf, String be) =>
    PBlock.text(hf, he, bf, be);

PBlock _a(String hf, String he, List<PItem> items,
        {String bf = '', String be = ''}) =>
    PBlock.audio(hf, he, items, bodyFa: bf, bodyEn: be);

PItem _p(String text, String roman, String fa, String en,
        [String tf = '', String te = '']) =>
    PItem(text, roman, fa, en, tf, te);

// ═════════════════════════════ ژاپنی ═════════════════════════════

final List<PStep> jaSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'ژاپنی سه نوع نوشتار داره. باید بدونی هر کدوم برای چیه، وگرنه گیج می‌شی.',
    'Japanese has three kinds of writing. Know what each is for, or you will get lost.',
    [
      _t(
        'سه نوع نوشتار، تو یک جمله',
        'Three kinds of writing in one sentence',
        '۱) هیراگانا: ۴۶ هجا. برای کلمه‌های ژاپنی و بخش‌های دستوری.\n۲) کاتاکانا: همون هجاها با شکل دیگه. برای کلمه‌های خارجی (コーヒー = قهوه).\n۳) کانجی: کاراکترهای چینی که معنی دارن (日本 = ژاپن).\n\nنکتهٔ مهم: هیراگانا و کاتاکانا «حرف» نیستن، «هجا»ن. هر نماد یک هجاست: か = ka (نه k جدا و a جدا).\nکلمه = هجا + هجا. مثلاً か + さ = かさ (kasa، چتر).\n\nترتیب ما: هیراگانا ← صداهای خاص ← کاتاکانا ← کانجی ← جمله‌ها.',
        '1) Hiragana: 46 syllables. For Japanese words and grammar parts.\n2) Katakana: the same syllables in another shape. For foreign words (コーヒー = coffee).\n3) Kanji: Chinese characters that carry meaning (日本 = Japan).\n\nKey point: hiragana and katakana are not letters, they are syllables. Each symbol is one syllable: か = ka (not k and a separately).\nWord = syllable + syllable. For example か + さ = かさ (kasa, umbrella).\n\nOur order: hiragana, special sounds, katakana, kanji, phrases.',
      ),
      _a(
        'یک جمله با هر سه',
        'One sentence with all three',
        [
          _p('私は学生です', 'watashi wa gakusei desu', 'من دانشجو هستم',
              'I am a student'),
        ],
        bf: '私 و 学生 کانجی‌ان. は و です هیراگانا‌ان. هر سه تو یک جمله کنار هم میان.',
        be: '私 and 学生 are kanji. は and です are hiragana. All three sit side by side in one sentence.',
      ),
    ],
  ),
  PStep(
    'vowels',
    'هیراگانا: پنج مصوت',
    'Hiragana: five vowels',
    'همهٔ هجاها از این پنج صدا ساخته می‌شن. اول اینا رو بشنو.',
    'Every syllable is built from these five sounds. Hear them first.',
    [
      _t(
        'ژاپنی فقط ۵ مصوت داره',
        'Japanese has only 5 vowels',
        'هر مصوت همیشه یک‌جور خونده می‌شه و کوتاهه (برعکس انگلیسی). هر کلمه از هجاهایی ساخته می‌شه که با همین مصوت‌ها تموم می‌شن.',
        'Each vowel is always read the same way and is short (unlike English). Every word is built from syllables that end in these vowels.',
      ),
      _a(
        'پنج مصوت',
        'The five vowels',
        [
          _p('あ', 'a', '', '', '«آ» کوتاه', 'short "ah"'),
          _p('い', 'i', '', '', '«ای» کوتاه', 'short "ee"'),
          _p('う', 'u', '', '', '«او» کوتاه، بدون گرد کردنِ زیادِ لب', 'short "oo", lips barely rounded'),
          _p('え', 'e', '', '', '«اِ»', '"eh"'),
          _p('お', 'o', '', '', '«اُ» کوتاه', 'short "oh"'),
        ],
      ),
      _a(
        'هجا + هجا = کلمه',
        'Syllable + syllable = word',
        [
          _p('あい', 'a + i', 'عشق', 'love'),
          _p('いえ', 'i + e', 'خانه', 'house'),
          _p('うえ', 'u + e', 'بالا', 'up'),
          _p('あお', 'a + o', 'آبی', 'blue'),
          _p('あか', 'a + ka', 'قرمز', 'red'),
        ],
      ),
      const PBlock.script('hiragana', 'باز کردنِ درسِ هیراگانا', 'Open the hiragana lesson'),
    ],
  ),
  PStep(
    'rows',
    'هیراگانا: ردیف‌ها',
    'Hiragana: the rows',
    'هر ردیف = یک همخوان + همون پنج مصوت. با فهمیدنِ الگو، ۴۶ هجا رو حفظ نمی‌کنی، می‌فهمی.',
    'Each row = one consonant + the same five vowels. Once you see the pattern you understand 46 syllables instead of memorizing them.',
    [
      _t(
        'الگو: همخوان + مصوت',
        'The pattern: consonant + vowel',
        'ردیف k: か ka، き ki، く ku، け ke، こ ko\nردیف s: さ sa، し shi، す su، せ se، そ so\nردیف‌ها به ترتیب: (بدون همخوان) k s t n h m y r w و آخرش ん (n).\nیه استثنا: し = shi، ち = chi، つ = tsu (تغییر کوچیک تو صدا).',
        'Row k: か ka, き ki, く ku, け ke, こ ko\nRow s: さ sa, し shi, す su, せ se, そ so\nThe rows in order: (no consonant) k s t n h m y r w and finally ん (n).\nA few exceptions: し = shi, ち = chi, つ = tsu.',
      ),
      _a(
        'کلمه‌های اول',
        'Your first words',
        [
          _p('かさ', 'ka + sa', 'چتر', 'umbrella'),
          _p('さかな', 'sa + ka + na', 'ماهی', 'fish'),
          _p('ねこ', 'ne + ko', 'گربه', 'cat'),
          _p('みず', 'mi + zu', 'آب', 'water'),
          _p('さくら', 'sa + ku + ra', 'شکوفهٔ گیلاس', 'cherry blossom'),
          _p('やま', 'ya + ma', 'کوه', 'mountain'),
          _p('わたし', 'wa + ta + shi', 'من', 'I'),
        ],
        bf: 'صدای ら (ra) بین «ر» و «ل» ـه.',
        be: 'The sound of ら (ra) is between "r" and "l".',
      ),
      PBlock.build(
        'خودت کلمه بساز',
        'Build words yourself',
        'هجاها رو از چپ به راست بزن. اگه ترکیب یک کلمهٔ واقعی باشه، تأیید می‌شه. وگرنه می‌نویسه «این ترکیب معنی ندارد».',
        'Tap the syllables from left to right. A real word is confirmed. Otherwise it says the combination has no meaning.',
        const [
          PItem('か', 'ka', '', ''),
          PItem('さ', 'sa', '', ''),
          PItem('ね', 'ne', '', ''),
          PItem('こ', 'ko', '', ''),
          PItem('み', 'mi', '', ''),
          PItem('ず', 'zu', '', ''),
          PItem('や', 'ya', '', ''),
          PItem('ま', 'ma', '', ''),
        ],
        const [
          PWord('かさ', 'kasa', 'چتر', 'umbrella'),
          PWord('ねこ', 'neko', 'گربه', 'cat'),
          PWord('みず', 'mizu', 'آب', 'water'),
          PWord('やま', 'yama', 'کوه', 'mountain'),
        ],
      ),
      const PBlock.script('hiragana', 'تمرین: هیراگانا', 'Practice: hiragana'),
    ],
  ),
  PStep(
    'special',
    'صداهای خاص',
    'Special sounds',
    'سه قاعدهٔ کوچیک که معنی کلمه رو عوض می‌کنن.',
    'Three small rules that change the meaning of a word.',
    [
      _t(
        'سه قاعده',
        'Three rules',
        '۱) دو نقطه (゛): か ka ← が ga، さ sa ← ざ za، た ta ← だ da، は ha ← ば ba.\n۲) っ کوچک: یک مکثِ کوتاه قبل از صدای بعدی. きて kite (بیا) با きって kitte (تمبر) فرق داره.\n۳) مصوت بلند: おお، ええ، いい دو برابر کشیده خونده می‌شن. おおきい = ookii (بزرگ).\nترکیب با ゃ ゅ ょ کوچک: き + ゃ = きゃ (kya).',
        '1) Two dots (゛): か ka becomes が ga, さ sa becomes ざ za, た ta becomes だ da, は ha becomes ば ba.\n2) Small っ: a short pause before the next sound. きて kite (come) differs from きって kitte (stamp).\n3) Long vowels: おお, ええ, いい are held twice as long. おおきい = ookii (big).\nCombining with small ゃ ゅ ょ: き + ゃ = きゃ (kya).',
      ),
      _a(
        'نمونه‌ها',
        'Examples',
        [
          _p('がっこう', 'ga + k + ko + u', 'مدرسه', 'school'),
          _p('きって', 'ki + t + te', 'تمبر', 'stamp'),
          _p('おおきい', 'oo + ki + i', 'بزرگ', 'big'),
          _p('きょう', 'kyo + u', 'امروز', 'today'),
          _p('ともだち', 'to + mo + da + chi', 'دوست', 'friend'),
        ],
      ),
    ],
  ),
  PStep(
    'katakana',
    'کاتاکانا',
    'Katakana',
    'اسم‌ها و کلمه‌های خارجی با این خط نوشته می‌شن. تو منو و تابلو زیاد می‌بینیش.',
    'Foreign names and words are written in this script. You see it all the time on menus and signs.',
    [
      _t(
        'همون هجاها، شکلِ دیگه',
        'The same syllables, another shape',
        'あ ← ア ، か ← カ ، さ ← サ. صداها دقیقاً همونن؛ فقط شکل عوض شده.\nمصوتِ بلند با یک خط (ー) نشون داده می‌شه: コーヒー = koohii.',
        'あ becomes ア, か becomes カ, さ becomes サ. The sounds are exactly the same; only the shape changes.\nA long vowel is shown with a dash (ー): コーヒー = koohii.',
      ),
      _a(
        'کلمه‌های خارجی',
        'Foreign words',
        [
          _p('コーヒー', 'koo + hii', 'قهوه', 'coffee'),
          _p('テレビ', 'te + re + bi', 'تلویزیون', 'television'),
          _p('ホテル', 'ho + te + ru', 'هتل', 'hotel'),
          _p('アイス', 'a + i + su', 'بستنی', 'ice cream'),
          _p('パン', 'pa + n', 'نان', 'bread'),
          _p('タクシー', 'ta + ku + shii', 'تاکسی', 'taxi'),
        ],
      ),
      const PBlock.script('katakana', 'تمرین: کاتاکانا', 'Practice: katakana'),
    ],
  ),
  PStep(
    'kanji',
    'کانجی',
    'Kanji',
    'کلمه‌های اصلیِ ژاپنی با کانجی نوشته می‌شن. هیراگانا بهت کمک می‌کنه بخونیشون.',
    'Core Japanese words are written in kanji. Hiragana helps you read them.',
    [
      _t(
        'کانجی چیه؟',
        'What is kanji?',
        'کانجی همون کاراکترهای چینیه. هر کانجی یک معنی داره. اینجا کانجی «واحدِ پایه» ـه، مثل چینی:\n日 = خورشید / روز ، 本 = اصل ، 学 = یاد گرفتن ، 生 = زندگی ، 先 = قبل\n\nکلمه = ترکیب کانجی‌ها:\n日 + 本 = 日本 (ژاپن)\n学 + 生 = 学生 (دانشجو)\n先 + 生 = 先生 (معلم)\n\nیک نکته: هر کانجی ممکنه تو کلمه‌های مختلف جور دیگه‌ای خونده بشه. برای همین هر کانجی رو همراهِ کلمه‌اش یاد بگیر، نه تنها.',
        'Kanji are the same characters as Chinese. Each has a meaning. Here the kanji is the basic unit, as in Chinese:\n日 = sun / day, 本 = origin, 学 = learn, 生 = life, 先 = before\n\nWord = kanji combined:\n日 + 本 = 日本 (Japan)\n学 + 生 = 学生 (student)\n先 + 生 = 先生 (teacher)\n\nNote: a kanji may be read differently in different words. So learn each kanji together with its word, not alone.',
      ),
      _a(
        'کلمه‌های کانجی',
        'Kanji words',
        [
          _p('日本', 'ni + hon', 'ژاپن', 'Japan'),
          _p('学生', 'ga + ku + sei', 'دانشجو', 'student'),
          _p('先生', 'sen + sei', 'معلم', 'teacher'),
          _p('学校', 'gak + kou', 'مدرسه', 'school'),
          _p('電話', 'den + wa', 'تلفن', 'telephone'),
          _p('大学', 'dai + gaku', 'دانشگاه', 'university'),
        ],
      ),
      PBlock.build(
        'خودت کلمه بساز',
        'Build words yourself',
        'کانجی‌ها رو از چپ به راست بزن. اگه ترکیب یک کلمهٔ واقعی باشه، تأیید می‌شه. وگرنه می‌نویسه «این ترکیب معنی ندارد».',
        'Tap the kanji from left to right. A real word is confirmed. Otherwise it says the combination has no meaning.',
        const [
          PItem('日', 'ni', 'خورشید / روز', 'sun / day'),
          PItem('本', 'hon', 'اصل', 'origin'),
          PItem('学', 'gaku', 'یاد گرفتن', 'to learn'),
          PItem('生', 'sei', 'زندگی', 'life'),
          PItem('先', 'sen', 'قبل', 'before'),
          PItem('校', 'kou', 'مدرسه', 'school'),
          PItem('大', 'dai', 'بزرگ', 'big'),
          PItem('電', 'den', 'برق', 'electricity'),
          PItem('話', 'wa', 'گفتار', 'speech'),
        ],
        const [
          PWord('日本', 'nihon', 'ژاپن', 'Japan'),
          PWord('学生', 'gakusei', 'دانشجو', 'student'),
          PWord('先生', 'sensei', 'معلم', 'teacher'),
          PWord('学校', 'gakkou', 'مدرسه', 'school'),
          PWord('電話', 'denwa', 'تلفن', 'telephone'),
          PWord('大学', 'daigaku', 'دانشگاه', 'university'),
        ],
      ),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا هجا و کلمه رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear syllables and words in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('こんにちは', 'konnichiwa', 'سلام', 'hello'),
          _p('おはよう', 'ohayou', 'صبح بخیر', 'good morning'),
          _p('ありがとう', 'arigatou', 'ممنون', 'thank you'),
          _p('すみません', 'sumimasen', 'ببخشید', 'excuse me'),
          _p('はい', 'hai', 'بله', 'yes'),
          _p('いいえ', 'iie', 'نه', 'no'),
          _p('さようなら', 'sayounara', 'خداحافظ', 'goodbye'),
        ],
        bf: 'こんにちは یک استثنا داره: آخرش は رو «وا» می‌خونیم، نه «ها». (は وقتی نشانهٔ نهاد باشه هم همین‌طوره: わたしは = watashi wa)',
        be: 'こんにちは has an exception: the final は is read "wa", not "ha". (は is also "wa" when it marks the subject: わたしは = watashi wa)',
      ),
      const PBlock.rules('ja', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
];

// ═════════════════════════════ کره‌ای ═════════════════════════════

final List<PStep> koSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'هانگول الفباست، ولی حرف‌ها پشت هم نمی‌شینن. اگه اینو ندونی، خط کره‌ای رو گنگ می‌بینی.',
    'Hangul is an alphabet, but the letters are not written in a line. If you miss this, Korean writing looks confusing.',
    [
      _t(
        'حرف ← بلوک ← کلمه',
        'Letter, block, word',
        'هانگول ۱۴ همخوان و ۱۰ مصوتِ ساده داره. ولی حرف‌ها کنار هم نمی‌شینن؛ تو یک بلوکِ مربعی جمع می‌شن و هر بلوک یک هجاست.\n\nمثال: ㅎ + ㅏ + ㄴ = 한 (han).\nبعد بلوک‌ها کنار هم کلمه می‌سازن: 한 + 글 = 한글 (hangeul، اسمِ خطِ کره‌ای).\n\nترتیب ما: مصوت‌ها ← همخوان‌ها ← ساختنِ بلوک ← جمله‌ها.',
        'Hangul has 14 consonants and 10 basic vowels. But the letters are not written in a line; they gather in a square block and each block is one syllable.\n\nExample: ㅎ + ㅏ + ㄴ = 한 (han).\nThen blocks make words: 한 + 글 = 한글 (hangeul, the name of the script).\n\nOur order: vowels, consonants, building blocks, phrases.',
      ),
      _a(
        'سه کلمه',
        'Three words',
        [
          _p('한글', 'han + geul', 'خط کره‌ای', 'the Korean script'),
          _p('한국', 'han + guk', 'کره', 'Korea'),
          _p('사랑', 'sa + rang', 'عشق', 'love'),
        ],
      ),
    ],
  ),
  PStep(
    'vowels',
    'مصوت‌ها',
    'Vowels',
    'مصوت‌ها قالبِ هر بلوک‌ان. اول اینا رو بشنو.',
    'Vowels are the frame of every block. Hear them first.',
    [
      _t(
        'یک «ㅇ» ساکت',
        'A silent ㅇ',
        'اگه بلوک با مصوت شروع بشه، یک ㅇ (بی‌صدا) اولش می‌ذارن. پس 아 فقط صدای a ـه.',
        'When a block starts with a vowel, a silent ㅇ is placed first. So 아 is just the sound a.',
      ),
      _a(
        'مصوت‌ها',
        'The vowels',
        [
          _p('아', 'a', '', '', '«آ»', '"ah"'),
          _p('어', 'eo', '', '', '«اُ» باز، بین «اُ» و «آ»؛ فقط با گوش', 'open "uh", between "o" and "ah"; learn by ear'),
          _p('오', 'o', '', '', '«اُ»', '"oh"'),
          _p('우', 'u', '', '', '«او»', '"oo"'),
          _p('으', 'eu', '', '', 'مثل «اُ» ولی لب‌ها باز و صاف', 'like "uh" but with spread, flat lips'),
          _p('이', 'i', '', '', '«ای»', '"ee"'),
          _p('애', 'ae', '', '', '«اِ»', '"eh"'),
          _p('에', 'e', '', '', '«اِ» (تقریباً مثل 애)', '"eh" (almost the same as 애)'),
        ],
      ),
    ],
  ),
  PStep(
    'consonants',
    'همخوان‌ها',
    'Consonants',
    'همخوان + مصوت = هجا. با این‌ها اولین هجاها رو می‌سازی.',
    'Consonant + vowel = syllable. With these you make your first syllables.',
    [
      _a(
        'همخوان + آ',
        'Consonant + a',
        [
          _p('가', 'ga', '', '', 'ㄱ = «گ»', 'ㄱ = g'),
          _p('나', 'na', '', '', 'ㄴ = «ن»', 'ㄴ = n'),
          _p('다', 'da', '', '', 'ㄷ = «د»', 'ㄷ = d'),
          _p('라', 'ra', '', '', 'ㄹ = بین «ر» و «ل»', 'ㄹ = between r and l'),
          _p('마', 'ma', '', '', 'ㅁ = «م»', 'ㅁ = m'),
          _p('바', 'ba', '', '', 'ㅂ = «ب»', 'ㅂ = b'),
          _p('사', 'sa', '', '', 'ㅅ = «س»', 'ㅅ = s'),
          _p('자', 'ja', '', '', 'ㅈ = «ج»', 'ㅈ = j'),
          _p('하', 'ha', '', '', 'ㅎ = «ه»', 'ㅎ = h'),
        ],
      ),
      _t(
        'سه‌تایی‌های مهم',
        'The important triples',
        'کره‌ای برای بعضی صداها سه حالت داره: ساده، با فوتِ قوی، و فشرده.\nدستت رو جلوی دهنت بگیر: برای حالتِ دوم باید هوا بخوره، برای اولی و سومی نه.',
        'For some sounds Korean has three versions: plain, with a strong puff of air, and tense.\nHold your hand in front of your mouth: you should feel air for the second one only.',
      ),
      _a(
        'ساده / با فوت / فشرده',
        'Plain / puff / tense',
        [
          _p('가', 'ga', '', '', 'ساده', 'plain'),
          _p('카', 'ka', '', '', 'با فوتِ قوی', 'strong puff'),
          _p('까', 'kka', '', '', 'فشرده، بدون فوت', 'tense, no puff'),
          _p('다', 'da', '', '', 'ساده', 'plain'),
          _p('타', 'ta', '', '', 'با فوتِ قوی', 'strong puff'),
          _p('따', 'tta', '', '', 'فشرده', 'tense'),
          _p('바', 'ba', '', '', 'ساده', 'plain'),
          _p('파', 'pa', '', '', 'با فوتِ قوی', 'strong puff'),
          _p('빠', 'ppa', '', '', 'فشرده', 'tense'),
        ],
      ),
    ],
  ),
  PStep(
    'blocks',
    'ساختنِ بلوک',
    'Building a block',
    'اینجا خط کره‌ای با همه‌ی خط‌های دیگه فرق داره. باید بلوک‌ها رو بخونی.',
    'This is where Korean differs from every other script. You have to read blocks.',
    [
      _t(
        'قاعدهٔ چیدمان',
        'The layout rule',
        '• مصوتِ ایستاده (ㅏ ㅣ ㅓ) کنارِ همخوان می‌شینه: ㄱ + ㅏ = 가\n• مصوتِ خوابیده (ㅗ ㅜ ㅡ) زیرِ همخوان می‌شینه: ㄱ + ㅗ = 고\n• همخوانِ آخر (받침) پایینِ بلوک می‌شینه: ㅎ + ㅏ + ㄴ = 한\n\nخوندن: بلوک‌ها از چپ به راست، و داخل هر بلوک از بالا-چپ به پایین.',
        '• A vertical vowel (ㅏ ㅣ ㅓ) sits beside the consonant: ㄱ + ㅏ = 가\n• A horizontal vowel (ㅗ ㅜ ㅡ) sits below the consonant: ㄱ + ㅗ = 고\n• A final consonant (batchim) sits at the bottom: ㅎ + ㅏ + ㄴ = 한\n\nReading: blocks go left to right; inside a block, from the top-left down.',
      ),
      _a(
        'بلوک‌ها و کلمه‌ها',
        'Blocks and words',
        [
          _p('가', 'ㄱ + ㅏ', '', '', 'مصوت کنارِ همخوان', 'vowel beside'),
          _p('고', 'ㄱ + ㅗ', '', '', 'مصوت زیرِ همخوان', 'vowel below'),
          _p('한', 'ㅎ + ㅏ + ㄴ', '', '', 'همخوانِ آخر پایین', 'final consonant at the bottom'),
          _p('물', 'mul', 'آب', 'water'),
          _p('밥', 'bap', 'برنج / غذا', 'rice / meal'),
          _p('집', 'jip', 'خانه', 'house'),
          _p('말', 'mal', 'گفتار / زبان', 'speech / language'),
        ],
      ),
      const PBlock.script('hangul', 'تمرین: هانگول', 'Practice: hangul'),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا بلوک‌ها رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear the blocks in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('안녕하세요', 'an + nyeong + ha + se + yo', 'سلام', 'hello'),
          _p('감사합니다', 'gam + sa + ham + ni + da', 'ممنون', 'thank you'),
          _p('네', 'ne', 'بله', 'yes'),
          _p('아니요', 'a + ni + yo', 'نه', 'no'),
          _p('미안합니다', 'mi + an + ham + ni + da', 'ببخشید', 'sorry'),
          _p('안녕히 가세요', 'an + nyeong + hi + ga + se + yo', 'خداحافظ (به کسی که می‌ره)', 'goodbye (to someone leaving)'),
        ],
        bf: 'بعضی صداها تو کره‌ای کنار هم تغییر می‌کنن (مثلاً 합니다 مثل «هَمنیدا» خونده می‌شه). برای قاعده‌هاش بخش قاعده‌ها رو ببین.',
        be: 'Some sounds change next to each other in Korean (for example 합니다 sounds like "hamnida"). See the rules for details.',
      ),
      const PBlock.rules('ko', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
];

// ═════════════════════════════ عربی ═════════════════════════════

final List<PStep> arSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'عربی فقط ردیف‌کردنِ حرف نیست. کلمه‌ها از «ریشه» ساخته می‌شن. این مهم‌ترین چیزیه که باید بدونی.',
    'Arabic is not just lining up letters. Words are built from a "root". This is the most important thing to know.',
    [
      _t(
        'سه چیز که باید بدونی',
        'Three things to know',
        '۱) عربی از راست به چپ نوشته می‌شه و ۲۸ حرف داره. حرف‌ها به هم می‌چسبن.\n۲) مصوت‌های کوتاه (a i u) معمولاً نوشته نمی‌شن.\n۳) کلمه‌ها از ریشه + الگو ساخته می‌شن. ریشه معمولاً ۳ حرفه و معنیِ کلی رو می‌ده.\n\nمثال: ریشهٔ ك‌ت‌ب = «نوشتن».\nكَتَبَ = نوشت ، كِتاب = کتاب ، كاتِب = نویسنده',
        '1) Arabic is written right to left and has 28 letters. Letters join together.\n2) Short vowels (a i u) are usually not written.\n3) Words are built from a root + a pattern. The root is usually 3 letters and gives the general meaning.\n\nExample: the root ك-ت-ب = "writing".\nكَتَبَ = he wrote, كِتاب = book, كاتِب = writer',
      ),
      _a(
        'سه کلمه',
        'Three words',
        [
          _p('كِتاب', 'ki + taab', 'کتاب', 'book'),
          _p('بَيْت', 'bayt', 'خانه', 'house'),
          _p('شُكْراً', 'shuk + ran', 'ممنون', 'thank you'),
        ],
      ),
    ],
  ),
  PStep(
    'letters',
    'حرف‌ها و چسبیدنشون',
    'Letters and joining',
    'اگه نفهمی حرف‌ها چطور می‌چسبن، یک کلمه رو چند حرفِ جدا می‌بینی.',
    'If you do not see how letters join, one word looks like several separate letters.',
    [
      _t(
        'هر حرف تا ۴ شکل داره',
        'Each letter has up to 4 shapes',
        'شکلِ حرف به جاش تو کلمه بستگی داره: اول، وسط، آخر، یا جدا. مثلاً ب: بـ ـبـ ـب ب.\nب + ي + ت = بيت (خانه).\n\nشش حرف (ا د ذ ر ز و) به حرفِ بعد از خودشون نمی‌چسبن. بعدشون یک فاصلهٔ کوچیک میاد.',
        'The shape of a letter depends on where it is in the word: start, middle, end, or alone. For example ب: بـ ـبـ ـب ب.\nب + ي + ت = بيت (house).\n\nSix letters (ا د ذ ر ز و) do not join to the next letter. A small gap follows them.',
      ),
      _a(
        'کلمه‌های ساده',
        'Simple words',
        [
          _p('بَيْت', 'b + y + t', 'خانه', 'house'),
          _p('بَاب', 'b + aa + b', 'در', 'door'),
          _p('وَلَد', 'w + l + d', 'پسر', 'boy'),
          _p('مَدْرَسَة', 'm + d + r + s + a', 'مدرسه', 'school'),
          _p('سَيّارَة', 's + y + aa + r + a', 'ماشین', 'car'),
        ],
      ),
      const PBlock.script('arabic', 'تمرین: حرف‌های عربی', 'Practice: Arabic letters'),
    ],
  ),
  PStep(
    'vowels',
    'حرکت‌ها',
    'Short vowel marks',
    'تو درس‌ها حرکت‌ها نوشته شدن. بدونشون نمی‌دونی کلمه چطور خونده می‌شه.',
    'In lessons the vowel marks are written. Without them you cannot know how a word is read.',
    [
      _t(
        'علامت‌ها',
        'The marks',
        'فتحه ـَ = a\nکسره ـِ = i\nضمه ـُ = u\nسکون ـْ = بدون مصوت\nشدّه ـّ = حرف دوتایی (دو بار)\n\nتو متن‌های معمولی (روزنامه، کتاب) این علامت‌ها نیستن و خواننده از روی کلمه می‌فهمه.',
        'fatha ـَ = a\nkasra ـِ = i\ndamma ـُ = u\nsukun ـْ = no vowel\nshadda ـّ = doubled letter\n\nIn ordinary texts (newspapers, books) these marks are missing and the reader knows the word.',
      ),
      _a(
        'نمونه‌ها',
        'Examples',
        [
          _p('كَتَبَ', 'ka + ta + ba', 'نوشت', 'he wrote'),
          _p('كُتُب', 'ku + tub', 'کتاب‌ها', 'books'),
          _p('دَرْس', 'dars', 'درس', 'lesson'),
          _p('مُعَلِّم', 'mu + al + lim', 'معلم (ل دوتایی)', 'teacher (doubled l)'),
        ],
      ),
    ],
  ),
  PStep(
    'sounds',
    'صداهای نو',
    'New sounds',
    'عربی صداهایی داره که فارسی نداره. این‌ها فقط با گوش دادن و تکرار یاد گرفته می‌شن.',
    'Arabic has sounds that Persian lacks. These are learned only by listening and repeating.',
    [
      _t(
        'پنج صدای تازه',
        'Five new sounds',
        '• ع: از ته گلو، حلق رو کمی تنگ کن (با «ا» فرق داره)\n• ح: یک «ه»ی قوی و بی‌صدا از ته گلو\n• ث: نوکِ زبان بینِ دندون‌ها (مثل th در think)\n• ذ: مثل th در this\n• ص ض ط ظ: صداهای «سنگین»، با دهانِ پر و زبانِ عقب',
        '• ع: from deep in the throat, narrow the throat a little (different from a plain "a")\n• ح: a strong, breathy "h" from the throat\n• ث: tongue tip between the teeth (like th in think)\n• ذ: like th in this\n• ص ض ط ظ: "heavy" sounds, mouth full and tongue back',
      ),
      _a(
        'کلمه‌های نمونه',
        'Sample words',
        [
          _p('عَيْن', 'ʿayn', 'چشم', 'eye'),
          _p('حُبّ', 'ḥubb', 'عشق', 'love'),
          _p('ثَلاثَة', 'tha + laa + tha', 'سه', 'three'),
          _p('ذَهَب', 'dha + hab', 'طلا', 'gold'),
          _p('صَباح', 'ṣa + baaḥ', 'صبح', 'morning'),
          _p('طالِب', 'ṭaa + lib', 'دانشجو', 'student'),
        ],
      ),
    ],
  ),
  PStep(
    'roots',
    'ریشه و الگو',
    'Roots and patterns',
    'این بزرگ‌ترین فرقِ عربی با بقیهٔ زبان‌هاست. اگه اینو بفهمی، کلمه‌های جدید رو حدس می‌زنی.',
    'This is the biggest difference between Arabic and other languages. Once you get it, you can guess new words.',
    [
      _t(
        'ریشه + الگو = کلمه',
        'Root + pattern = word',
        'ریشهٔ ك‌ت‌ب (نوشتن):\nكَتَبَ = نوشت\nكِتاب = کتاب\nكاتِب = نویسنده\nمَكْتَب = دفتر\nمَكْتَبَة = کتابخانه\n\nریشهٔ د‌ر‌س (درس خواندن):\nدَرَسَ = درس خواند\nدَرْس = درس\nمَدْرَسَة = مدرسه\nمُدَرِّس = معلم\n\nالگوی «مَـ ـْـ ـَة» جا و مکان می‌سازه: مَكْتَبَة (جای کتاب)، مَدْرَسَة (جای درس).',
        'Root ك-ت-ب (writing):\nكَتَبَ = he wrote\nكِتاب = book\nكاتِب = writer\nمَكْتَب = office\nمَكْتَبَة = library\n\nRoot د-ر-س (studying):\nدَرَسَ = he studied\nدَرْس = lesson\nمَدْرَسَة = school\nمُدَرِّس = teacher\n\nThe pattern "ma-_-_a-a" makes places: مَكْتَبَة (place of books), مَدْرَسَة (place of study).',
      ),
      _a(
        'ریشهٔ ك‌ت‌ب',
        'Root ك-ت-ب',
        [
          _p('كَتَبَ', 'ka + ta + ba', 'نوشت', 'he wrote'),
          _p('كِتاب', 'ki + taab', 'کتاب', 'book'),
          _p('كاتِب', 'kaa + tib', 'نویسنده', 'writer'),
          _p('مَكْتَب', 'mak + tab', 'دفتر', 'office'),
          _p('مَكْتَبَة', 'mak + ta + ba', 'کتابخانه', 'library'),
        ],
      ),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا همه‌چیز رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear it all in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('السَّلامُ عَلَيْكُم', 'as-salaamu ʿalaykum', 'سلام', 'peace be upon you (hello)'),
          _p('مَرْحَباً', 'mar + ha + ban', 'سلام', 'hello'),
          _p('شُكْراً', 'shuk + ran', 'ممنون', 'thank you'),
          _p('مِنْ فَضْلِك', 'min faḍ + lik', 'لطفاً', 'please'),
          _p('نَعَم', 'na + ʿam', 'بله', 'yes'),
          _p('لا', 'laa', 'نه', 'no'),
          _p('مَعَ السَّلامَة', 'maʿa s-sa + laa + ma', 'خداحافظ', 'goodbye'),
        ],
      ),
      const PBlock.rules('ar', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
];

// ═════════════════════════════ فارسی ═════════════════════════════

final List<PStep> faSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'فارسی خطِ عربی داره ولی با عربی فرق می‌کنه. این فرق‌ها رو بدون.',
    'Persian uses the Arabic script but differs from Arabic. Know these differences.',
    [
      _t(
        'سه چیز که باید بدونی',
        'Three things to know',
        '۱) فارسی از راست به چپ نوشته می‌شه و ۳۲ حرف داره (چهار تا بیشتر از عربی: پ چ ژ گ). حرف‌ها به هم می‌چسبن.\n۲) مصوت‌های کوتاه (a e o) معمولاً نوشته نمی‌شن؛ باید کلمه رو بشناسی.\n۳) عربی ریشه و الگو داره. فارسی نه: کلمه‌ها از ریشه + پسوند/پیشوند و ترکیب ساخته می‌شن (مثلاً دانش + جو = دانشجو).',
        '1) Persian is written right to left with 32 letters (four more than Arabic: پ چ ژ گ). Letters join together.\n2) Short vowels (a e o) are usually not written; you have to recognize the word.\n3) Arabic has roots and patterns. Persian does not: words are built from a stem + prefixes/suffixes and by compounding (e.g. دانش + جو = دانشجو, student).',
      ),
      _a(
        'سه کلمه',
        'Three words',
        [
          _p('کتاب', 'ke + tâb', '', 'book'),
          _p('سلام', 'sa + lâm', '', 'hello'),
          _p('دوست', 'dust', '', 'friend'),
        ],
      ),
    ],
  ),
  PStep(
    'letters',
    'حرف‌ها و چسبیدنشون',
    'Letters and joining',
    'اگه نفهمی حرف‌ها چطور می‌چسبن، یک کلمه رو چند حرفِ جدا می‌بینی.',
    'If you do not see how letters join, one word looks like several separate letters.',
    [
      _t(
        'هر حرف تا ۴ شکل داره',
        'Each letter has up to 4 shapes',
        'شکلِ حرف بسته به جاش تو کلمه عوض می‌شه: اول، وسط، آخر، یا جدا. مثلاً ک: کـ ـکـ ـک ک.\nک + ت + ا + ب = کتاب.\n\nهفت حرف (ا د ذ ر ز ژ و) به حرفِ بعد از خودشون نمی‌چسبن.',
        'The shape of a letter changes by position: start, middle, end, or alone. For example ک: کـ ـکـ ـک ک.\nک + ت + ا + ب = کتاب.\n\nSeven letters (ا د ذ ر ز ژ و) do not join to the next letter.',
      ),
      _a(
        'کلمه‌های ساده',
        'Simple words',
        [
          _p('خانه', 'khâ + ne', '', 'house'),
          _p('مدرسه', 'mad + re + se', '', 'school'),
          _p('ماشین', 'mâ + shin', '', 'car'),
          _p('دوست', 'dust', '', 'friend'),
        ],
      ),
      const PBlock.script('persian', 'تمرین: حرف‌های فارسی', 'Practice: Persian letters'),
    ],
  ),
  PStep(
    'sounds',
    'صداهای مهم',
    'Key sounds',
    'چند حرف هستن که خارجی‌ها زیاد قاطیشون می‌کنن.',
    'A few letters are often mixed up by learners.',
    [
      _t(
        'نکته‌ها',
        'Notes',
        '• خ = kh (مثل ch در Bach)\n• ق و غ هر دو شبیهِ gh ـن (از ته گلو)\n• ژ = zh (مثل s در vision)\n• گ = g ، چ = ch ، پ = p\n• آ = â (a بلند). ا اولِ کلمه یک مصوتِ کوتاه (a یا e یا o) می‌ده',
        '• خ = kh (like ch in Bach)\n• ق and غ are both close to gh (from the throat)\n• ژ = zh (like s in vision)\n• گ = g, چ = ch, پ = p\n• آ = â (long a). ا at the start of a word gives a short vowel (a, e or o)',
      ),
      _a(
        'کلمه‌های نمونه',
        'Sample words',
        [
          _p('خانه', 'khâ + ne', '', 'house', '', 'kh'),
          _p('قند', 'ghand', '', 'sugar', '', 'gh'),
          _p('گل', 'gol', '', 'flower', '', 'g'),
          _p('چای', 'châi', '', 'tea', '', 'ch'),
          _p('ژاکت', 'zhâ + ket', '', 'jacket', '', 'zh'),
        ],
      ),
    ],
  ),
  PStep(
    'building',
    'ساختنِ کلمه',
    'Building words',
    'فارسی کلمه‌ها رو با چسباندنِ تکه‌ها می‌سازه. اگه این الگو رو بدونی، کلمه‌های جدید رو حدس می‌زنی.',
    'Persian builds words by joining pieces. Once you know the pattern, you can guess new words.',
    [
      _t(
        'تکه + تکه = کلمه',
        'Piece + piece = word',
        'دانش + جو = دانشجو (دانشجو)\nکتاب + خانه = کتابخانه (جای کتاب)\nنویس + نده = نویسنده (کسی که می‌نویسه)\nکتاب + ها = کتاب‌ها (جمع)',
        'دانش + جو = دانشجو (student)\nکتاب + خانه = کتابخانه (library)\nنویس + نده = نویسنده (writer)\nکتاب + ها = کتاب‌ها (books)',
      ),
      _a(
        'نمونه‌ها',
        'Examples',
        [
          _p('دانشجو', 'dâ + nesh + ju', '', 'student'),
          _p('کتابخانه', 'ke + tâb + khâ + ne', '', 'library'),
          _p('نویسنده', 'ne + vi + san + de', '', 'writer'),
          _p('کتاب‌ها', 'ke + tâb + hâ', '', 'books'),
        ],
      ),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا همه‌چیز رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear it all in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('سلام', 'sa + lâm', '', 'hello'),
          _p('ممنون', 'mam + nun', '', 'thank you'),
          _p('لطفاً', 'lot + fan', '', 'please'),
          _p('ببخشید', 'beb + akh + shid', '', 'sorry / excuse me'),
          _p('بله', 'ba + le', '', 'yes'),
          _p('نه', 'na', '', 'no'),
          _p('خداحافظ', 'kho + dâ + hâ + fez', '', 'goodbye'),
        ],
      ),
      const PBlock.rules('fa', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
];

// ═════════════════════════════ روسی ═════════════════════════════

final List<PStep> ruSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'روسی خطِ خودش (سیریلیک) رو داره. حرف‌ها فقط صدا دارن و کنار هم کلمه می‌سازن.',
    'Russian has its own script (Cyrillic). Letters only carry sounds and combine into words.',
    [
      _t(
        'حرف ← کلمه',
        'Letter to word',
        'سیریلیک ۳۳ حرف داره. مثل لاتین، هر حرف یک صدا داره و حرف‌ها کنار هم کلمه می‌سازن:\nм + а + м + а = мама (مامان)\n\nخبرِ خوب: روسی تقریباً همون‌طور که نوشته می‌شه خونده می‌شه، به‌جز اینکه مصوتِ بی‌تکیه عوض می‌شه.',
        'Cyrillic has 33 letters. As in Latin, each letter has a sound and letters combine into words:\nм + а + м + а = мама (mom)\n\nGood news: Russian is read almost as it is written, except that unstressed vowels change.',
      ),
      _a(
        'کلمه‌های اول',
        'First words',
        [
          _p('мама', 'м + а + м + а', 'مامان', 'mom'),
          _p('дом', 'д + о + м', 'خانه', 'house'),
          _p('кот', 'к + о + т', 'گربهٔ نر', 'cat (male)'),
          _p('вода', 'в + о + д + а', 'آب', 'water'),
          _p('хлеб', 'х + л + е + б', 'نان', 'bread'),
        ],
      ),
    ],
  ),
  PStep(
    'lookalikes',
    'حرف‌های شبیهِ لاتین',
    'Look-alike letters',
    'بعضی حرف‌ها شبیهِ لاتینن ولی صدای دیگه‌ای دارن. اینجا بیشترین اشتباه پیش میاد.',
    'Some letters look Latin but sound different. This is where most mistakes happen.',
    [
      _t(
        'نگاهشون نکن، گوش بده',
        'Do not trust your eyes',
        'В = v (نه b)\nН = n (نه h)\nР = r (نه p)\nС = s (نه k)\nУ = u (نه y)\nХ = kh (نه x)',
        'В = v (not b)\nН = n (not h)\nР = r (not p)\nС = s (not k)\nУ = u (not y)\nХ = kh (not x)',
      ),
      _a(
        'کلمه‌ها',
        'Words',
        [
          _p('вода', 'В = v', 'آب', 'water'),
          _p('нет', 'Н = n', 'نه', 'no'),
          _p('ресторан', 'Р = r', 'رستوران', 'restaurant'),
          _p('сок', 'С = s', 'آب‌میوه', 'juice'),
          _p('утро', 'У = u', 'صبح', 'morning'),
          _p('хорошо', 'Х = kh', 'خوب', 'good'),
        ],
      ),
      const PBlock.script('cyrillic', 'تمرین: حرف‌های سیریلیک', 'Practice: Cyrillic letters'),
    ],
  ),
  PStep(
    'special',
    'حرف‌های ویژه',
    'Special letters',
    'چند حرف و یک قاعده که صدای کلمه رو عوض می‌کنن.',
    'A few letters and one rule that change how a word sounds.',
    [
      _t(
        'نکته‌ها',
        'Notes',
        '• ж = ژ ، ш = ش ، ч = چ ، щ = شِ نرم‌تر\n• ы = صدایی شبیهِ «ای» از عقبِ دهان؛ فقط با گوش\n• я = ya ، ю = yu ، ё = yo\n• ь (نشانهٔ نرمی): صدای قبلی رو نرم می‌کنه\n• تکیه: «о» بدون تکیه شبیهِ «а» خونده می‌شه (молоко = ma-la-KO)',
        '• ж = zh, ш = sh, ч = ch, щ = softer sh\n• ы = a sound like "ee" from the back of the mouth; learn by ear\n• я = ya, ю = yu, ё = yo\n• ь (soft sign): softens the previous sound\n• Stress: unstressed "о" sounds like "а" (молоко = ma-la-KO)',
      ),
      _a(
        'نمونه‌ها',
        'Examples',
        [
          _p('жизнь', 'ж = zh', 'زندگی', 'life'),
          _p('школа', 'ш = sh', 'مدرسه', 'school'),
          _p('чай', 'ч = ch', 'چای', 'tea'),
          _p('мы', 'ы', 'ما', 'we'),
          _p('день', 'ь = نرم', 'روز', 'day'),
          _p('молоко', 'ma-la-KO', 'شیر', 'milk'),
        ],
      ),
      const PBlock.rules('ru', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا همه‌چیز رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear it all in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('Привет', 'pri + vyet', 'سلام (دوستانه)', 'hi'),
          _p('Здравствуйте', 'zdrast + vuy + tye', 'سلام (رسمی)', 'hello (formal)'),
          _p('Спасибо', 'spa + si + ba', 'ممنون', 'thank you'),
          _p('Пожалуйста', 'pa + zha + lu + sta', 'لطفاً / خواهش می‌کنم', 'please / you are welcome'),
          _p('Да', 'da', 'بله', 'yes'),
          _p('Нет', 'nyet', 'نه', 'no'),
          _p('До свидания', 'da svi + da + ni + ya', 'خداحافظ', 'goodbye'),
        ],
      ),
    ],
  ),
];

// ═════════════════════════════ هندی ═════════════════════════════

final List<PStep> hiSteps = [
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'هندی الفبای معمولی نیست. هر همخوان یک مصوتِ پنهان داره. اینو بدونی، بقیه آسون می‌شه.',
    'Hindi is not an ordinary alphabet. Every consonant carries a hidden vowel. Once you know this, the rest is easy.',
    [
      _t(
        'همخوان + علامتِ مصوت = هجا',
        'Consonant + vowel sign = syllable',
        'خطِ هندی (دِوَناگری) از «هجا» ساخته شده:\n• هر همخوان یک «a» پنهان داره: क = ka (نه k تنها)\n• برای عوض کردنِ مصوت، یک علامت (ماترا) کنارش می‌ذارن: क + ा = का (kaa)، क + ि = कि (ki)\n• هجا + هجا = کلمه: पा + नी = पानी (paani، آب)',
        'The Hindi script (Devanagari) is built from syllables:\n• every consonant has a hidden "a": क = ka (not just k)\n• to change the vowel, a sign (matra) is attached: क + ा = का (kaa), क + ि = कि (ki)\n• syllable + syllable = word: पा + नी = पानी (paani, water)',
      ),
      _a(
        'سه کلمه',
        'Three words',
        [
          _p('नमस्ते', 'na + mas + te', 'سلام', 'hello'),
          _p('पानी', 'paa + nii', 'آب', 'water'),
          _p('किताब', 'ki + taab', 'کتاب', 'book'),
        ],
      ),
    ],
  ),
  PStep(
    'consonants',
    'همخوان‌ها',
    'Consonants',
    'همخوان‌ها پایه‌ی هر هجا هستن. اول ساده‌ها.',
    'Consonants are the base of every syllable. Start with the simple ones.',
    [
      _t(
        'ساده و با فوت',
        'Plain and aspirated',
        'هر همخوان دو جور داره: ساده (क ka) و با فوتِ قوی (ख kha). دستت رو جلوی دهنت بگیر: جورِ دوم باید هوا بخوره.',
        'Each consonant comes in two versions: plain (क ka) and with a strong puff of air (ख kha). Hold your hand in front of your mouth: you should feel air for the second.',
      ),
      _a(
        'همخوان‌ها',
        'Consonants',
        [
          _p('क', 'ka', '', '', 'ساده', 'plain'),
          _p('ख', 'kha', '', '', 'با فوتِ قوی', 'with a puff'),
          _p('ग', 'ga', '', '', 'ساده', 'plain'),
          _p('घ', 'gha', '', '', 'با فوتِ قوی', 'with a puff'),
          _p('च', 'cha', '', '', '«چ»', 'ch'),
          _p('त', 'ta', '', '', 'ساده', 'plain'),
          _p('न', 'na', '', '', '«ن»', 'n'),
          _p('म', 'ma', '', '', '«م»', 'm'),
          _p('र', 'ra', '', '', '«ر»', 'r'),
          _p('स', 'sa', '', '', '«س»', 's'),
          _p('ह', 'ha', '', '', '«ه»', 'h'),
        ],
      ),
      const PBlock.script('devanagari', 'تمرین: دِوَناگری', 'Practice: Devanagari'),
    ],
  ),
  PStep(
    'matras',
    'علامت‌های مصوت',
    'Vowel signs',
    'با این علامت‌ها همون همخوان رو با مصوت‌های دیگه می‌خونی.',
    'With these signs you read the same consonant with other vowels.',
    [
      _t(
        'ماترا',
        'Matras',
        'ा = aa ، ि = i ، ी = ii ، ु = u ، ू = uu ، े = e ، ै = ai ، ो = o ، ौ = au\nمثال با क: का kaa، कि ki، की kii، कु ku، के ke، को ko.\nفرق مصوتِ کوتاه و بلند (ि و ी) مهمه: بلند تقریباً دو برابر کشیده می‌شه.',
        'ा = aa, ि = i, ी = ii, ु = u, ू = uu, े = e, ै = ai, ो = o, ौ = au\nExample with क: का kaa, कि ki, की kii, कु ku, के ke, को ko.\nShort versus long vowels (ि and ी) matter: the long one is held about twice as long.',
      ),
      _a(
        'क با مصوت‌های مختلف',
        'क with different vowels',
        [
          _p('का', 'kaa', '', ''),
          _p('कि', 'ki', '', '', 'کوتاه', 'short'),
          _p('की', 'kii', '', '', 'بلند', 'long'),
          _p('कु', 'ku', '', ''),
          _p('के', 'ke', '', ''),
          _p('को', 'ko', '', ''),
        ],
      ),
    ],
  ),
  PStep(
    'words',
    'کلمه‌ها',
    'Words',
    'حالا هجاها رو کنار هم می‌ذاری و کلمه می‌شنوی.',
    'Now you put syllables together and hear words.',
    [
      _a(
        'کلمه‌های اول',
        'First words',
        [
          _p('काम', 'kaa + m', 'کار', 'work'),
          _p('पानी', 'paa + nii', 'آب', 'water'),
          _p('घर', 'gha + r', 'خانه', 'house'),
          _p('माँ', 'maa', 'مادر', 'mother'),
          _p('दोस्त', 'dos + t', 'دوست', 'friend'),
          _p('खाना', 'khaa + naa', 'غذا', 'food'),
        ],
      ),
    ],
  ),
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first phrases',
    'حالا همه‌چیز رو تو جمله‌های واقعی می‌شنوی.',
    'Now you hear it all in real phrases.',
    [
      _a(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          _p('नमस्ते', 'na + mas + te', 'سلام', 'hello'),
          _p('धन्यवाद', 'dhan + ya + vaad', 'ممنون', 'thank you'),
          _p('कृपया', 'kri + pa + yaa', 'لطفاً', 'please'),
          _p('माफ़ कीजिए', 'maaf kii + ji + ye', 'ببخشید', 'excuse me'),
          _p('हाँ', 'haan', 'بله', 'yes'),
          _p('नहीं', 'na + hiin', 'نه', 'no'),
          _p('अलविदा', 'al + vi + daa', 'خداحافظ', 'goodbye'),
        ],
      ),
      const PBlock.rules('hi', 'قاعده‌های بیشتر', 'More rules'),
    ],
  ),
];

// ═════════════════ زبان‌های لاتین: انگلیسی، اسپانیایی، آلمانی، فرانسوی، ایتالیایی، ترکی ═════════════════

class _Latin {
  final String alphabetFa;
  final String alphabetEn;
  final String exampleFa;
  final String exampleEn;
  final String noteFa;
  final String noteEn;
  final List<PItem> words;
  final List<PItem> special;
  final List<PItem> phrases;
  const _Latin(this.alphabetFa, this.alphabetEn, this.exampleFa, this.exampleEn,
      this.noteFa, this.noteEn, this.words, this.special, this.phrases);
}

final Map<String, _Latin> _latin = {
  'en': _Latin(
    'الفبای انگلیسی ۲۶ حرف داره',
    'English has 26 letters',
    'c + a + t = cat (گربه)',
    'c + a + t = cat',
    'نوشتنِ انگلیسی با تلفظش خیلی فرق داره (مثلاً knife با k ساکت، night با gh ساکت). پس هر کلمه رو همراهِ صداش یاد بگیر، نه فقط از روی حرف‌ها.',
    'English spelling and pronunciation differ a lot (knife has a silent k, night a silent gh). So learn every word with its sound, not just from the letters.',
    [
      _p('cat', 'c + a + t', 'گربه', 'cat'),
      _p('sun', 's + u + n', 'خورشید', 'sun'),
      _p('dog', 'd + o + g', 'سگ', 'dog'),
      _p('fish', 'f + i + sh', 'ماهی', 'fish'),
      _p('book', 'b + oo + k', 'کتاب', 'book'),
    ],
    [
      _p('ship', 'sh', 'کشتی', 'ship', 'sh = «ش»', 'sh'),
      _p('cheese', 'ch', 'پنیر', 'cheese', 'ch = «چ»', 'ch'),
      _p('think', 'th', 'فکر کردن', 'to think', 'th: نوکِ زبان بین دندون‌ها، بدون صدا', 'th: tongue tip between the teeth, unvoiced'),
      _p('cake', 'a_e', 'کیک', 'cake', 'e آخر ساکته و a رو بلند می‌کنه (کِیک)', 'the final e is silent and makes the a long'),
      _p('knife', 'kn', 'چاقو', 'knife', 'k ساکته', 'the k is silent'),
      _p('night', 'igh', 'شب', 'night', 'gh ساکته؛ igh = «آی»', 'gh is silent; igh = "eye"'),
    ],
    [
      _p('Hello', 'hel + lo', 'سلام', 'hello'),
      _p('Thank you', 'thank you', 'ممنون', 'thank you'),
      _p('Please', 'please', 'لطفاً', 'please'),
      _p('Sorry', 'sor + ry', 'ببخشید', 'sorry'),
      _p('Yes', 'yes', 'بله', 'yes'),
      _p('Goodbye', 'good + bye', 'خداحافظ', 'goodbye'),
    ],
  ),
  'es': _Latin(
    'الفبای اسپانیایی ۲۷ حرف داره (۲۶ حرفِ لاتین + ñ)',
    'Spanish has 27 letters (26 Latin + ñ)',
    'c + a + s + a = casa (خانه)',
    'c + a + s + a = casa (house)',
    'اسپانیایی تقریباً هر حرف رو همون‌طور که نوشته می‌شه می‌خونه. یکی از ساده‌ترین زبان‌ها برای خوندنه. فقط چند استثنا داره که تو قدم بعد می‌بینی.',
    'Spanish is read almost exactly as it is written. It is one of the easiest languages to read. There are only a few exceptions, in the next step.',
    [
      _p('casa', 'c + a + s + a', 'خانه', 'house'),
      _p('gato', 'g + a + t + o', 'گربه', 'cat'),
      _p('mesa', 'm + e + s + a', 'میز', 'table'),
      _p('sol', 's + o + l', 'خورشید', 'sun'),
      _p('libro', 'l + i + b + r + o', 'کتاب', 'book'),
    ],
    [
      _p('niño', 'ñ', 'پسربچه', 'boy', 'ñ = «نی»', 'ñ = "ny"'),
      _p('hola', 'h', 'سلام', 'hello', 'h ساکته', 'h is silent'),
      _p('jamón', 'j', 'ژامبون', 'ham', 'j = «خ»', 'j = "kh"'),
      _p('queso', 'qu', 'پنیر', 'cheese', 'qu = «ک»', 'qu = "k"'),
      _p('perro', 'rr', 'سگ', 'dog', 'rr = «ر» غلتان و محکم', 'rr = strong rolled r'),
      _p('calle', 'll', 'خیابان', 'street', 'll ≈ «ی» (بسته به منطقه)', 'll ≈ "y" (depends on the region)'),
    ],
    [
      _p('Hola', 'o + la', 'سلام', 'hello'),
      _p('Gracias', 'gra + cias', 'ممنون', 'thank you'),
      _p('Por favor', 'por fa + vor', 'لطفاً', 'please'),
      _p('Perdón', 'per + dón', 'ببخشید', 'sorry'),
      _p('Sí', 'sí', 'بله', 'yes'),
      _p('Adiós', 'a + diós', 'خداحافظ', 'goodbye'),
    ],
  ),
  'de': _Latin(
    'الفبای آلمانی ۲۶ حرف + ä ö ü ß داره',
    'German has 26 letters + ä ö ü ß',
    'H + a + n + d = Hand (دست)',
    'H + a + n + d = Hand (hand)',
    'آلمانی نسبتاً منظمه، ولی ترکیب‌هایی مثل ch و sch و ei/ie قاعدهٔ ثابت دارن. اسم‌ها همیشه با حرفِ بزرگ شروع می‌شن.',
    'German is fairly regular, but combinations like ch, sch and ei/ie follow fixed rules. Nouns always start with a capital letter.',
    [
      _p('Hand', 'H + a + n + d', 'دست', 'hand'),
      _p('Haus', 'H + au + s', 'خانه', 'house'),
      _p('Buch', 'B + u + ch', 'کتاب', 'book'),
      _p('Katze', 'K + a + t + z + e', 'گربه', 'cat'),
      _p('Sonne', 'S + o + nn + e', 'خورشید', 'sun'),
    ],
    [
      _p('schön', 'sch, ö', 'زیبا', 'beautiful', 'sch = «ش»؛ ö: لب‌ها گرد و «اِ» بگو', 'sch = "sh"; ö: round your lips and say "eh"'),
      _p('über', 'ü', 'بالای', 'over', 'ü: لب‌ها گرد و «ای» بگو', 'ü: round your lips and say "ee"'),
      _p('Straße', 'ß', 'خیابان', 'street', 'ß = ss', 'ß = ss'),
      _p('ich', 'ch', 'من', 'I', 'ch نرم (بعد از i و e) ≈ «ش» ملایم', 'soft ch (after i, e) ≈ a gentle "sh"'),
      _p('Buch', 'ch', 'کتاب', 'book', 'ch سخت (بعد از a o u) = «خ»', 'hard ch (after a, o, u) = "kh"'),
      _p('Zeit', 'z, ei', 'زمان', 'time', 'z = «تس»؛ ei = «آی»', 'z = "ts"; ei = "eye"'),
      _p('Liebe', 'ie', 'عشق', 'love', 'ie = «ای» بلند', 'ie = long "ee"'),
    ],
    [
      _p('Hallo', 'hal + lo', 'سلام', 'hello'),
      _p('Danke', 'dan + ke', 'ممنون', 'thank you'),
      _p('Bitte', 'bit + te', 'لطفاً / خواهش می‌کنم', 'please / you are welcome'),
      _p('Entschuldigung', 'ent + schul + di + gung', 'ببخشید', 'sorry'),
      _p('Ja', 'ja', 'بله', 'yes'),
      _p('Auf Wiedersehen', 'auf wie + der + se + hen', 'خداحافظ', 'goodbye'),
    ],
  ),
  'fr': _Latin(
    'الفبای فرانسوی ۲۶ حرف داره، با علامت‌های روی حرف (é è ê à ç ...)',
    'French has 26 letters, with accents (é è ê à ç ...)',
    'ch + a + (t) = chat (گربه)؛ t آخر خونده نمی‌شه',
    'ch + a + (t) = chat (cat); the final t is silent',
    'فرانسوی حرف‌های آخرِ زیادی رو نمی‌خونه (petit = «پُتی»، t آخر ساکته). نوشتن با تلفظ فرق داره، پس هر کلمه رو با صدا یاد بگیر.',
    'French drops many final letters (petit = "puh-tee", the final t is silent). Spelling and sound differ, so learn each word with its sound.',
    [
      _p('chat', 'ch + a + (t)', 'گربه', 'cat'),
      _p('livre', 'l + i + v + r(e)', 'کتاب', 'book'),
      _p('table', 't + a + b + l(e)', 'میز', 'table'),
      _p('lune', 'l + u + n(e)', 'ماه', 'moon'),
      _p('merci', 'm + er + ci', 'ممنون', 'thank you'),
    ],
    [
      _p('chat', 'ch', 'گربه', 'cat', 'ch = «ش»، t آخر ساکته', 'ch = "sh", the final t is silent'),
      _p('vous', 'ou', 'شما', 'you', 'ou = «او»', 'ou = "oo"'),
      _p('eau', 'eau', 'آب', 'water', 'eau = «او»', 'eau = "oh"'),
      _p('rue', 'u', 'خیابان', 'street', 'u: لب‌ها گرد و «ای» بگو', 'u: round your lips and say "ee"'),
      _p('garçon', 'ç', 'پسر', 'boy', 'ç = «س»', 'ç = "s"'),
      _p('petit', '(t)', 'کوچک', 'small', 't آخر ساکته', 'the final t is silent'),
      _p('été', 'é', 'تابستان', 'summer', 'é = «اِ» بسته', 'é = closed "eh"'),
    ],
    [
      _p('Bonjour', 'bon + jour', 'سلام', 'hello'),
      _p('Merci', 'mer + ci', 'ممنون', 'thank you'),
      _p("S'il vous plaît", 'sil vou plaît', 'لطفاً', 'please'),
      _p('Pardon', 'par + don', 'ببخشید', 'sorry'),
      _p('Oui', 'oui', 'بله', 'yes'),
      _p('Au revoir', 'au re + voir', 'خداحافظ', 'goodbye'),
    ],
  ),
  'it': _Latin(
    'الفبای ایتالیایی ۲۱ حرف داره (+ ۵ حرفِ خارجی j k w x y)',
    'Italian has 21 letters (+ 5 foreign ones j k w x y)',
    'c + a + s + a = casa (خانه)',
    'c + a + s + a = casa (house)',
    'ایتالیایی تقریباً همون‌طور که نوشته می‌شه خونده می‌شه. حرفِ دوتایی (مثل pizza) باید واقعاً دو برابر کشیده بشه و می‌تونه معنی رو عوض کنه.',
    'Italian is read almost as written. Doubled letters (like pizza) must really be held twice as long and can change the meaning.',
    [
      _p('casa', 'c + a + s + a', 'خانه', 'house'),
      _p('gatto', 'g + a + tt + o', 'گربه', 'cat'),
      _p('libro', 'l + i + b + r + o', 'کتاب', 'book'),
      _p('sole', 's + o + l + e', 'خورشید', 'sun'),
      _p('pane', 'p + a + n + e', 'نان', 'bread'),
    ],
    [
      _p('ciao', 'ci', 'سلام', 'hello', 'ci = «چ»', 'ci = "ch"'),
      _p('che', 'ch', 'چی', 'what', 'ch = «ک»', 'ch = "k"'),
      _p('gnocchi', 'gn', 'نوعی غذا', 'gnocchi', 'gn = «نی»', 'gn = "ny"'),
      _p('figlio', 'gli', 'پسر', 'son', 'gli = «لی» (ی)', 'gli = "ly"'),
      _p('pizza', 'zz', 'پیتزا', 'pizza', 'zz = «تس» دو برابر کشیده', 'zz = a doubled "ts"'),
      _p('scusi', 'sc', 'ببخشید', 'excuse me', 'sc قبل از i = «ش»', 'sc before i = "sh"'),
    ],
    [
      _p('Ciao', 'ciao', 'سلام', 'hello'),
      _p('Grazie', 'gra + zie', 'ممنون', 'thank you'),
      _p('Per favore', 'per fa + vo + re', 'لطفاً', 'please'),
      _p('Scusi', 'scu + si', 'ببخشید', 'excuse me'),
      _p('Sì', 'sì', 'بله', 'yes'),
      _p('Arrivederci', 'ar + ri + ve + der + ci', 'خداحافظ', 'goodbye'),
    ],
  ),
  'tr': _Latin(
    'الفبای ترکی ۲۹ حرف داره',
    'Turkish has 29 letters',
    'k + e + d + i = kedi (گربه)',
    'k + e + d + i = kedi (cat)',
    'ترکی کاملاً منظمه: هر حرف همیشه یک صدا می‌ده و هر چی می‌نویسی همون رو می‌خونی. چند حرفِ مخصوص داره که تو قدم بعد می‌بینی.',
    'Turkish is completely regular: every letter always makes one sound and you read exactly what is written. It has a few special letters, in the next step.',
    [
      _p('kedi', 'k + e + d + i', 'گربه', 'cat'),
      _p('ev', 'e + v', 'خانه', 'house'),
      _p('kitap', 'k + i + t + a + p', 'کتاب', 'book'),
      _p('su', 's + u', 'آب', 'water'),
      _p('çay', 'ç + a + y', 'چای', 'tea'),
    ],
    [
      _p('kız', 'ı', 'دختر', 'girl', 'ı: صدایی بین «ای» و «اُ»، لب‌ها صاف', 'ı: a sound between "ee" and "uh", lips flat'),
      _p('göz', 'ö', 'چشم', 'eye', 'ö: لب‌ها گرد و «اِ» بگو', 'ö: round your lips and say "eh"'),
      _p('üç', 'ü, ç', 'سه', 'three', 'ü: لب‌ها گرد و «ای»؛ ç = «چ»', 'ü: round your lips and say "ee"; ç = "ch"'),
      _p('şeker', 'ş', 'شکر', 'sugar', 'ş = «ش»', 'ş = "sh"'),
      _p('cam', 'c', 'شیشه', 'glass', 'c = «ج»', 'c = "j"'),
      _p('dağ', 'ğ', 'کوه', 'mountain', 'ğ ساکته و مصوتِ قبلش رو کش می‌ده', 'ğ is silent and lengthens the vowel before it'),
    ],
    [
      _p('Merhaba', 'mer + ha + ba', 'سلام', 'hello'),
      _p('Teşekkür ederim', 'te + şek + kür e + de + rim', 'ممنون', 'thank you'),
      _p('Lütfen', 'lüt + fen', 'لطفاً', 'please'),
      _p('Özür dilerim', 'ö + zür di + le + rim', 'ببخشید', 'sorry'),
      _p('Evet', 'e + vet', 'بله', 'yes'),
      _p('Hoşça kal', 'hoş + ça kal', 'خداحافظ', 'goodbye'),
    ],
  ),
};

List<PStep> latinSteps(String lang) {
  final d = _latin[lang];
  if (d == null) return const [];
  return [
    PStep(
      'map',
      'نقشهٔ راه',
      'The roadmap',
      'این زبان با حرف‌های لاتین نوشته می‌شه. اول باید بدونی حرف‌ها چطور کلمه می‌سازن.',
      'This language uses Latin letters. First learn how letters build words.',
      [
        _t(
          'حرف ← کلمه',
          'Letter to word',
          '${d.alphabetFa}.\nحرف‌ها خودشون معنی ندارن؛ فقط صدا دارن و کنار هم کلمه می‌سازن:\n${d.exampleFa}\n\n${d.noteFa}',
          '${d.alphabetEn}.\nLetters have no meaning of their own; they only carry sounds and combine into words:\n${d.exampleEn}\n\n${d.noteEn}',
        ),
      ],
    ),
    PStep(
      'words',
      'حرف‌ها و کلمه‌ها',
      'Letters and words',
      'اینجا می‌بینی هر حرف چه صدایی می‌ده و چطور کلمه می‌سازه.',
      'Here you see what sound each letter makes and how words are built.',
      [
        _a(
          'بشنو و حرف‌ها رو دنبال کن',
          'Listen and follow the letters',
          d.words,
          bf: 'کنار هر کلمه، حرف‌هاش جدا نوشته شده. صدا رو بشنو و ببین هر حرف کجاست.',
          be: 'Next to each word its letters are shown separately. Listen and see where each letter is.',
        ),
        PBlock.rules(lang, 'قاعده‌های تلفظ', 'Pronunciation rules'),
      ],
    ),
    PStep(
      'special',
      'ترکیب‌ها و حرف‌های ویژه',
      'Special letters and combinations',
      'بعضی حرف‌ها و ترکیب‌ها صدایی می‌دن که از روی شکلشون حدس زده نمی‌شه.',
      'Some letters and combinations make sounds you cannot guess from their shape.',
      [
        _a(
          'بشنو و تکرار کن',
          'Listen and repeat',
          d.special,
          bf: 'روی هر ردیف بزن و بلند تکرار کن. معادل‌های فارسی تقریبی‌ان.',
          be: 'Tap each row and repeat out loud. The comparisons are approximate.',
        ),
      ],
    ),
    PStep(
      'phrases',
      'اولین جمله‌ها',
      'Your first phrases',
      'حالا همه‌چیز رو تو جمله‌های واقعی می‌شنوی.',
      'Now you hear it all in real phrases.',
      [
        _a('جمله‌های روزمره', 'Everyday phrases', d.phrases),
      ],
    ),
  ];
}
