// 🧭 «الفبا، خط و تلفظ» — مسیرِ قدم‌به‌قدمِ یادگیری از صفر برای هر زبان.
// چینی یک مسیرِ اختصاصیِ ۸ قدمی دارد؛ بقیه‌ی زبان‌ها مسیرِ ساخته‌شده از محتوای موجود
// (خط ← قاعده‌های تلفظ ← تمرین). هر قدم: «چرا؟» + «چی کار کنم؟» + «انجام شد».
import 'alphabet_data.dart';
import 'pronunciation_data.dart';

/// یک کلمه/هجای نمونه که با لمس پخش می‌شود.
class PItem {
  final String text; // آنچه خوانده می‌شود
  final String roman; // پین‌یین / رومنایز
  final String fa;
  final String en;
  final String tipFa; // توضیحِ کوتاهِ تلفظ (تقریبیِ فارسی)
  final String tipEn;
  const PItem(this.text, this.roman, this.fa, this.en,
      [this.tipFa = '', this.tipEn = '']);
}

enum PKind { text, audio, tones, toneQuiz, script, rules }

/// یک بلوکِ محتوا داخلِ صفحه‌ی قدم.
class PBlock {
  final PKind kind;
  final String headFa;
  final String headEn;
  final String bodyFa;
  final String bodyEn;
  final List<PItem> items;

  /// script: شناسه‌ی خط (مثلاً 'hanzi')؛ rules: کدِ زبان (مثلاً 'zh')
  final String ref;
  const PBlock._(this.kind,
      {this.headFa = '',
      this.headEn = '',
      this.bodyFa = '',
      this.bodyEn = '',
      this.items = const [],
      this.ref = ''});

  const PBlock.text(String headFa, String headEn, String bodyFa, String bodyEn)
      : this._(PKind.text,
            headFa: headFa, headEn: headEn, bodyFa: bodyFa, bodyEn: bodyEn);

  const PBlock.audio(String headFa, String headEn, List<PItem> items,
      {String bodyFa = '', String bodyEn = ''})
      : this._(PKind.audio,
            headFa: headFa,
            headEn: headEn,
            bodyFa: bodyFa,
            bodyEn: bodyEn,
            items: items);

  const PBlock.tones() : this._(PKind.tones);
  const PBlock.toneQuiz() : this._(PKind.toneQuiz);

  const PBlock.script(String id, String bodyFa, String bodyEn)
      : this._(PKind.script, ref: id, bodyFa: bodyFa, bodyEn: bodyEn);

  const PBlock.rules(String lang, String bodyFa, String bodyEn)
      : this._(PKind.rules, ref: lang, bodyFa: bodyFa, bodyEn: bodyEn);

  String head(String ui) => ui == 'fa' ? headFa : headEn;
  String body(String ui) => ui == 'fa' ? bodyFa : bodyEn;
}

class PStep {
  final String id;
  final String titleFa;
  final String titleEn;
  final String whyFa;
  final String whyEn;
  final List<PBlock> blocks;
  const PStep(this.id, this.titleFa, this.titleEn, this.whyFa, this.whyEn,
      this.blocks);

  String title(String ui) => ui == 'fa' ? titleFa : titleEn;
  String why(String ui) => ui == 'fa' ? whyFa : whyEn;
}

/// زبان‌های موجود در «الفبا، خط و تلفظ» (اجتماعِ خط‌ها و قاعده‌های تلفظ)
List<String> startHubLangs() {
  final out = <String>[];
  for (final p in kPronLangs) {
    if (!out.contains(p.lang)) out.add(p.lang);
  }
  for (final s in kAlphabetScripts) {
    if (!out.contains(s.lang)) out.add(s.lang);
  }
  return out;
}

List<PStep> pathFor(String lang) {
  if (lang == 'zh') return _zhSteps;
  return _genericSteps(lang);
}

// ───────────────────────── مسیرِ عمومی (همه‌ی زبان‌ها) ─────────────────────────

List<PStep> _genericSteps(String lang) {
  final scripts = [
    for (final s in kAlphabetScripts)
      if (s.lang == lang) s
  ];
  final hasRules = kPronLangs.any((p) => p.lang == lang);
  final hasScript = scripts.isNotEmpty;

  return [
    PStep(
      'start',
      'از اینجا شروع کن',
      'Start here',
      'تا بدونی ترتیبِ کار چیه و گیج نشی.',
      'So you know the order of things and don\'t get lost.',
      [
        PBlock.text(
          'ترتیبِ یادگیری',
          'The order',
          hasScript
              ? 'این زبان خطِ خودش رو داره. پس به این ترتیب می‌ریم:\n۱) خط رو بشناس (هر حرف رو ببین، بشنو، تکرار کن)\n۲) صداها و قاعده‌های تلفظ\n۳) تمرین و مرور\nهر قدم کوتاهه. وقتی تموم شد، «انجام شد» رو بزن.'
              : 'این زبان با حروفِ لاتین نوشته می‌شه، پس لازم نیست خط جدیدی یاد بگیری. مهم‌ترین کار اینه که بدونی هر حرف یا ترکیبِ حرف‌ها کجا چه صدایی می‌ده. قاعده‌ها رو با مثال می‌شنوی.',
          hasScript
              ? 'This language has its own script. The order:\n1) Learn the script (see each letter, hear it, repeat it)\n2) Sounds and pronunciation rules\n3) Practice and review\nEach step is short. Tap "Done" when you finish one.'
              : 'This language uses the Latin alphabet, so there is no new script to learn. The key skill is knowing which sound a letter or letter group makes. You will hear each rule with examples.',
        ),
      ],
    ),
    if (hasScript)
      PStep(
        'script',
        'خط رو بشناس',
        'Learn the script',
        'بدونِ خوندنِ حرف‌ها، تلفظ هم جا نمی‌افته.',
        'Without reading the letters, pronunciation will not stick.',
        [
          const PBlock.text(
            'چی کار کنم؟',
            'What to do',
            'هر حرف رو ببین، دکمهٔ صدا رو بزن، تکرار کن. اولش رومنایز (خوانشِ لاتین) کنارِ حرف‌هاست و کم‌کم محو می‌شه تا به خودِ خط عادت کنی.',
            'See each letter, press the sound button, repeat. Romanization helps at first and slowly fades so you get used to the script itself.',
          ),
          for (final s in scripts)
            PBlock.script(
              s.id,
              'باز کردنِ درس‌ها: ${s.nameFa}',
              'Open lessons: ${s.nameEn}',
            ),
        ],
      ),
    if (hasRules)
      PStep(
        'rules',
        'صداها و قاعده‌های تلفظ',
        'Sounds and rules',
        'یک حرف همیشه یک صدا نمی‌ده؛ این قاعده‌ها جلوی غلط‌خوندن رو می‌گیرن.',
        'A letter does not always make one sound; these rules stop common mistakes.',
        [
          const PBlock.text(
            'چی کار کنم؟',
            'What to do',
            'هر قاعده یک توضیحِ کوتاه و چند کلمهٔ نمونه داره. روی هر کلمه بزن، صداش رو بشنو و یک‌بار بلند تکرار کن.',
            'Each rule has a short explanation and sample words. Tap a word, listen, and repeat it out loud once.',
          ),
          PBlock.rules(lang, 'باز کردنِ قاعده‌ها', 'Open the rules'),
        ],
      ),
    if (hasScript)
      PStep(
        'practice',
        'تمرین و مرور',
        'Practice and review',
        'تا حرف‌ها واقعاً جا بیفتن، نه فقط دیده بشن.',
        'So the letters really stick instead of just being seen.',
        [
          const PBlock.text(
            'چی کار کنم؟',
            'What to do',
            'تو صفحهٔ هر خط سه تمرین هست: «بشنو و حرف را پیدا کن»، «حرف را ببین، صدا را پیدا کن» و «صداهای شبیه به هم». روزی ۵ دقیقه کافیه.',
            'Each script page has three practices: listen and pick the letter, see the letter and pick the sound, and similar sounds. Five minutes a day is enough.',
          ),
          for (final s in scripts)
            PBlock.script(
              s.id,
              'رفتن به تمرین‌ها: ${s.nameFa}',
              'Go to practice: ${s.nameEn}',
            ),
        ],
      ),
  ];
}

// ───────────────────────── مسیرِ چینی (۸ قدم) ─────────────────────────

const List<PStep> _zhSteps = [
  // ۱
  PStep(
    'map',
    'نقشهٔ راه',
    'The roadmap',
    'قبل از شروع باید بدونی چی جلوته، تا وسطِ راه گیج نشی.',
    'Know what is ahead before you start, so you don\'t get lost halfway.',
    [
      PBlock.text(
        'چینی از سه بخش ساخته شده',
        'Chinese has three parts',
        '۱) پین‌یین: نوشتنِ صداهای چینی با حروفِ لاتین. اول اینو یاد می‌گیری تا بتونی بخونی و بگی.\n۲) آهنگ (تون): چینی ۴ آهنگ داره. یک هجا با آهنگِ متفاوت، یک کلمهٔ دیگه‌ست.\n۳) کاراکترها (هانزی): چینی الفبا نداره. هر کاراکتر یک کلمه یا تکه‌ای از یک کلمه‌ست.\n\nترتیبِ ما: اول صدا، بعد آهنگ، بعد کاراکتر. چون اگه صدا رو بلد نباشی، کاراکترها فقط نقاشی‌ان.',
        'Chinese has three parts:\n1) Pinyin: the sounds written in Latin letters. You learn this first so you can read and speak.\n2) Tones: Chinese has 4 tones. The same syllable with another tone is another word.\n3) Characters (hanzi): there is no alphabet. Each character is a word or part of a word.\n\nOur order: sounds first, then tones, then characters. Without the sounds, characters are just pictures.',
      ),
      PBlock.text(
        'بعد از ۸ قدم چی بلدی؟',
        'After 8 steps you can…',
        '• پین‌یین رو بخونی و درست تلفظ کنی\n• چهار آهنگ رو بشنوی و تشخیص بدی\n• اعداد و چند کاراکترِ پرکاربرد رو بشناسی\n• چند جملهٔ اول (سلام، ممنون، خداحافظ) رو بگی',
        '• read pinyin and pronounce it correctly\n• hear and tell the four tones apart\n• recognize numbers and a few common characters\n• say your first sentences (hello, thanks, goodbye)',
      ),
    ],
  ),
  // ۲
  PStep(
    'pinyin',
    'پین‌یین چیه؟',
    'What is pinyin?',
    'پین‌یین کلیدِ خوندنِ چینیه. بدونش نمی‌تونی هیچ کلمه‌ای رو تلفظ کنی.',
    'Pinyin is the key to reading Chinese. Without it you cannot pronounce any word.',
    [
      PBlock.text(
        'هر هجا سه تکه داره',
        'Every syllable has three parts',
        'مثلاً 好 (خوب):  hǎo\n• h = شروع‌کننده (صدای اول)\n• ao = پایان (بقیهٔ صدا)\n• ˇ = آهنگِ سوم (علامتِ بالای حرف)\n\nحروف مثلِ انگلیسی نیستن. مثلاً q شبیه «چ» خونده می‌شه، نه «ک». تو قدمِ بعد صدای هر کدوم رو با معادلِ فارسی‌اش می‌شنوی.',
        'Example: 好 (good):  hǎo\n• h = initial (first sound)\n• ao = final (rest of the sound)\n• ˇ = third tone (the mark above the letter)\n\nThe letters do not sound like English. For example q sounds like "ch", not "k". In the next step you hear each one.',
      ),
      PBlock.audio(
        'سه کلمه رو بشنو',
        'Listen to three words',
        [
          PItem('好', 'hǎo', 'خوب', 'good'),
          PItem('你', 'nǐ', 'تو', 'you'),
          PItem('书', 'shū', 'کتاب', 'book'),
        ],
      ),
    ],
  ),
  // ۳
  PStep(
    'sounds',
    'صداهای ساده',
    'The easy sounds',
    'این صداها شبیهِ فارسی‌ان؛ با اینا سریع اعتماد به نفس پیدا می‌کنی.',
    'These are close to sounds you already know, so you build confidence quickly.',
    [
      PBlock.text(
        'تمرینِ مهمِ «فوت»',
        'The key "puff of air" test',
        'دستت رو جلوی دهنت بگیر. برای p و t و k باید هوا محکم به دستت بخوره. برای b و d و g نباید بخوره. چینی این دو دسته رو با همین فرق جدا می‌کنه.',
        'Hold your hand in front of your mouth. For p, t, k you must feel a strong puff. For b, d, g you should feel almost none. This is the difference Chinese uses.',
      ),
      PBlock.audio(
        'بدونِ فوت: b d g',
        'No puff: b d g',
        [
          PItem('爸', 'bà', 'بابا', 'dad', 'b ≈ «ب»', 'b ≈ English "b"'),
          PItem('大', 'dà', 'بزرگ', 'big', 'd ≈ «د»', 'd ≈ English "d"'),
          PItem('个', 'gè', 'عددِ شمارش', 'measure word', 'g ≈ «گ»',
              'g ≈ English "g"'),
        ],
      ),
      PBlock.audio(
        'با فوتِ قوی: p t k',
        'Strong puff: p t k',
        [
          PItem('怕', 'pà', 'ترسیدن', 'to fear', 'p ≈ «پ» با فوت',
              'p ≈ "p" with a puff'),
          PItem('他', 'tā', 'او', 'he', 't ≈ «ت» با فوت', 't ≈ "t" with a puff'),
          PItem('看', 'kàn', 'نگاه کردن', 'to look', 'k ≈ «ک» با فوت',
              'k ≈ "k" with a puff'),
        ],
      ),
      PBlock.audio(
        'صداهای آشنا',
        'Familiar sounds',
        [
          PItem('妈', 'mā', 'مامان', 'mom', 'm ≈ «م»', 'm ≈ English "m"'),
          PItem('你', 'nǐ', 'تو', 'you', 'n ≈ «ن»', 'n ≈ English "n"'),
          PItem('飞', 'fēi', 'پرواز کردن', 'to fly', 'f ≈ «ف»',
              'f ≈ English "f"'),
          PItem('来', 'lái', 'آمدن', 'to come', 'l ≈ «ل»', 'l ≈ English "l"'),
          PItem('好', 'hǎo', 'خوب', 'good', 'h ≈ «خ» ملایم',
              'h ≈ a soft, throaty "h"'),
          PItem('四', 'sì', 'چهار', 'four', 's ≈ «س»', 's ≈ English "s"'),
          PItem('书', 'shū', 'کتاب', 'book', 'sh ≈ «ش»', 'sh ≈ English "sh"'),
        ],
      ),
      PBlock.audio(
        'صدادارها',
        'Vowels',
        [
          PItem('爸', 'bà', 'بابا', 'dad', 'a ≈ «آ»', 'a ≈ "ah"'),
          PItem('我', 'wǒ', 'من', 'I', 'o ≈ «اُ» گرد',
              'o ≈ a rounded "o"'),
          PItem('鹅', 'é', 'غاز', 'goose', 'e: بینِ «اِ» و «اُ»، از ته دهان؛ فقط با گوش',
              'e: between "uh" and "eh", from the back of the mouth; learn by ear'),
          PItem('一', 'yī', 'یک', 'one', 'i ≈ «ای» کوتاه', 'i ≈ short "ee"'),
          PItem('五', 'wǔ', 'پنج', 'five', 'u ≈ «او» کوتاه', 'u ≈ short "oo"'),
          PItem('鱼', 'yú', 'ماهی', 'fish',
              'ü: لب‌ها رو گرد کن و «ای» بگو', 'ü: round your lips and say "ee"'),
        ],
        bodyFa: 'معادل‌های فارسی تقریبی‌ان. مهم‌تر از معادل، گوش دادن و تکرارِ چندبارهٔ هر کلمه‌ست.',
        bodyEn: 'The comparisons are approximate. Listening and repeating each word several times matters more.',
      ),
    ],
  ),
  // ۴
  PStep(
    'tones',
    'چهار آهنگ',
    'The four tones',
    'تو چینی آهنگ جزوِ خودِ کلمه‌ست. اگه اشتباه باشه، معنی عوض می‌شه.',
    'In Chinese the tone is part of the word. A wrong tone changes the meaning.',
    [
      PBlock.text(
        'یک هجا، چهار کلمه',
        'One syllable, four words',
        'هجای ma با چهار آهنگ چهار معنی داره: مامان، کنف، اسب، دشنام دادن. پایین هر آهنگ رو لمس کن، بشنو و شکلِ خطش رو دنبال کن.',
        'The syllable ma has four meanings with four tones: mom, hemp, horse, to scold. Tap each tone below, listen, and follow the line.',
      ),
      PBlock.tones(),
      PBlock.text(
        'چطور حسش کنم؟',
        'How to feel them',
        '• آهنگ ۱ (mā): بلند و صاف، مثل نگه‌داشتنِ یک نتِ ثابت\n• آهنگ ۲ (má): بالا می‌ره، مثل «آره؟» با تعجب\n• آهنگ ۳ (mǎ): کمی پایین و بعد بالا، مثل «هممم؟» با تردید\n• آهنگ ۴ (mà): تند پایین میاد، مثل «نه!» قاطع',
        '• Tone 1 (mā): high and flat, like holding one note\n• Tone 2 (má): rises, like asking "what?" in surprise\n• Tone 3 (mǎ): dips then rises, like a doubtful "hmm?"\n• Tone 4 (mà): falls sharply, like a firm "no!"',
      ),
      PBlock.toneQuiz(),
    ],
  ),
  // ۵
  PStep(
    'hard',
    'صداهای سخت',
    'The harder sounds',
    'این صداها معادلِ مستقیمِ فارسی ندارن؛ اینجا بیشترین اشتباه پیش میاد.',
    'These sounds have no direct Persian match; this is where most mistakes happen.',
    [
      PBlock.text(
        'دو گروهِ قاطی‌شدنی',
        'Two groups people mix up',
        'j q x: زبان صاف و نزدیکِ دندون‌هاست.\nzh ch sh: نوکِ زبان رو کمی به عقب برگردون.\nبه دقت گوش بده؛ تفاوتشون کمه ولی مهمه.',
        'j q x: the tongue is flat, near the teeth.\nzh ch sh: curl the tip of the tongue slightly back.\nListen closely; the difference is small but important.',
      ),
      PBlock.audio(
        'j q x',
        'j q x',
        [
          PItem('鸡', 'jī', 'مرغ', 'chicken', 'j ≈ «ج» نرم، بدونِ فوت',
              'j ≈ soft "j", no puff'),
          PItem('七', 'qī', 'هفت', 'seven', 'q ≈ «چ» با فوتِ قوی',
              'q ≈ "ch" with a strong puff'),
          PItem('西', 'xī', 'غرب', 'west', 'x ≈ بینِ «س» و «ش»، لبخند بزن',
              'x ≈ between "s" and "sh", smile'),
        ],
      ),
      PBlock.audio(
        'zh ch sh r',
        'zh ch sh r',
        [
          PItem('猪', 'zhū', 'خوک', 'pig', 'zh ≈ «ج» با زبانِ برگشته',
              'zh ≈ "j" with a curled tongue'),
          PItem('吃', 'chī', 'خوردن', 'to eat', 'ch ≈ «چ» با زبانِ برگشته و فوت',
              'ch ≈ "ch" with a curled tongue and puff'),
          PItem('书', 'shū', 'کتاب', 'book', 'sh ≈ «ش» با زبانِ برگشته',
              'sh ≈ "sh" with a curled tongue'),
          PItem('日', 'rì', 'روز / خورشید', 'day / sun',
              'r ≈ بینِ «ر» و «ژ»، زبان برگشته',
              'r ≈ between "r" and "zh", tongue curled'),
        ],
      ),
      PBlock.audio(
        'z c s',
        'z c s',
        [
          PItem('做', 'zuò', 'انجام دادن', 'to do', 'z ≈ «دز» کوتاه، بدونِ فوت',
              'z ≈ short "dz", no puff'),
          PItem('菜', 'cài', 'غذا / سبزی', 'dish / vegetable',
              'c ≈ «تس» با فوتِ قوی', 'c ≈ "ts" with a strong puff'),
          PItem('四', 'sì', 'چهار', 'four', 's ≈ «س»', 's ≈ "s"'),
        ],
      ),
      PBlock.rules('zh',
          'قاعده‌های بیشتر (ü ، -n و -ng ، علامتِ آهنگ)', 'More rules (ü, -n vs -ng, tone marks)'),
    ],
  ),
  // ۶
  PStep(
    'numbers',
    'اولین کاراکترها: اعداد',
    'First characters: numbers',
    'اعداد ساده‌ترین کاراکترها هستن و تو هر موقعیتی به کارت میان.',
    'Numbers are the simplest characters and useful everywhere.',
    [
      PBlock.text(
        'کاراکتر چطور کار می‌کنه؟',
        'How a character works',
        'هر کاراکتر = یک معنی. مثلاً 一 «یک» و 二 «دو» و 三 «سه». وقتی کاراکتر رو می‌بینی، همزمان پین‌یین و صداش رو هم یاد بگیر، نه جدا.',
        'One character = one meaning. For example 一 is "one", 二 "two", 三 "three". Learn the pinyin and the sound together with each character, not separately.',
      ),
      PBlock.audio(
        'یک تا ده',
        'One to ten',
        [
          PItem('一', 'yī', '۱', '1'),
          PItem('二', 'èr', '۲', '2'),
          PItem('三', 'sān', '۳', '3'),
          PItem('四', 'sì', '۴', '4'),
          PItem('五', 'wǔ', '۵', '5'),
          PItem('六', 'liù', '۶', '6'),
          PItem('七', 'qī', '۷', '7'),
          PItem('八', 'bā', '۸', '8'),
          PItem('九', 'jiǔ', '۹', '9'),
          PItem('十', 'shí', '۱۰', '10'),
        ],
      ),
      PBlock.script(
        'hanzi',
        'باز کردنِ درسِ کاراکترها (گروهِ «اعداد» رو انتخاب کن)',
        'Open the characters lesson (pick the "Numbers" group)',
      ),
    ],
  ),
  // ۷
  PStep(
    'common',
    'کاراکترهای پرکاربرد',
    'Common characters',
    'با همین چند کاراکتر، ساده‌ترین جمله‌ها رو می‌تونی بخونی.',
    'With these few characters you can read the simplest sentences.',
    [
      PBlock.text(
        'چی کار کنم؟',
        'What to do',
        'درسِ کاراکترها بر اساسِ موضوع دسته‌بندی شده: طبیعت، آدم‌ها، بدن، اندازه، کارها و پایه‌ای‌ها. اول گروهِ «پایه‌ای‌ها» (من، تو، او، خوب، نه، است) رو بخون و تمرین کن؛ بعد بقیه رو.',
        'The characters lesson is grouped by topic: nature, people, body, size, actions and basics. Start with the "Basics" group (I, you, he, good, not, is), then move on.',
      ),
      PBlock.audio(
        'پایه‌ای‌ها',
        'The basics',
        [
          PItem('我', 'wǒ', 'من', 'I'),
          PItem('你', 'nǐ', 'تو', 'you'),
          PItem('他', 'tā', 'او', 'he'),
          PItem('好', 'hǎo', 'خوب', 'good'),
          PItem('不', 'bù', 'نه / نیست', 'not'),
          PItem('是', 'shì', 'است', 'to be'),
        ],
      ),
      PBlock.script(
        'hanzi',
        'باز کردنِ درسِ کاراکترها و تمرین',
        'Open the characters lesson and practice',
      ),
    ],
  ),
  // ۸
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first sentences',
    'حالا همه چیز رو کنار هم می‌ذاری: صدا + آهنگ + کاراکتر.',
    'Now you put it together: sound + tone + characters.',
    [
      PBlock.audio(
        'جمله‌های روزمره',
        'Everyday phrases',
        [
          PItem('你好', 'nǐ hǎo', 'سلام', 'hello'),
          PItem('谢谢', 'xièxie', 'ممنون', 'thank you'),
          PItem('不客气', 'bú kèqi', 'خواهش می‌کنم', 'you\'re welcome'),
          PItem('对不起', 'duìbuqǐ', 'ببخشید', 'sorry'),
          PItem('再见', 'zàijiàn', 'خداحافظ', 'goodbye'),
          PItem('我爱你', 'wǒ ài nǐ', 'دوستت دارم', 'I love you'),
        ],
        bodyFa: 'هر کدوم رو بشنو، بلند تکرار کن و به آهنگ‌ها دقت کن. 你好 رو یادته؟ دو آهنگِ سوم پشتِ هم، پس اولی عملاً آهنگِ دوم خونده می‌شه (ní hǎo).',
        bodyEn: 'Listen to each one and repeat it out loud, paying attention to the tones. In 你好 two third tones sit together, so the first one is actually said with the second tone (ní hǎo).',
      ),
      PBlock.text(
        'قدمِ بعدی',
        'What next',
        'آفرین! از اینجا به بعد، مکالمه‌های سطحِ Preschool و A1 رو باز کن. هر وقت صدایی یادت رفت، برگرد به همین مسیر.',
        'Well done! From here, open the Preschool and A1 conversations. Come back to this path whenever you forget a sound.',
      ),
    ],
  ),
];
