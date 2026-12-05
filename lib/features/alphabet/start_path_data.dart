// 🧭 «الفبا، خط و تلفظ» — مسیرِ قدم‌به‌قدمِ یادگیری از صفر برای هر زبان.
// چینی یک مسیرِ اختصاصیِ ۸ قدمی دارد (شکل + صدا + معنی همیشه کنارِ هم)؛ بقیه‌ی زبان‌ها مسیرِ ساخته‌شده از محتوای موجود
// (خط ← قاعده‌های تلفظ ← تمرین). هر قدم: «چرا؟» + «چی کار کنم؟» + «انجام شد».
import 'alphabet_data.dart';
import 'pronunciation_data.dart';
import 'start_path_langs.dart';
import 'start_path_model.dart';

export 'start_path_model.dart';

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
  switch (lang) {
    case 'zh':
      return _zhSteps;
    case 'ja':
      return jaSteps;
    case 'ko':
      return koSteps;
    case 'ar':
      return arSteps;
    case 'fa':
      return faSteps;
    case 'ru':
      return ruSteps;
    case 'hi':
      return hiSteps;
    case 'en':
    case 'es':
    case 'de':
    case 'fr':
    case 'it':
    case 'tr':
      return latinSteps(lang);
  }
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
// اصلِ این مسیر: هر کاراکتر همیشه با «شکل + صدا (پین‌یین) + معنی» کنارِ هم یاد گرفته می‌شود.
// شکل و صدا جدا درس داده نمی‌شوند؛ کاراکترها از همان قدمِ اول با پین‌یین دیده می‌شوند.

const List<PStep> _zhSteps = [
  // ۱
  PStep(
    'map',
    'چینی چطور کار می‌کنه؟',
    'How does Chinese work?',
    'اول تصویرِ کلی رو ببین. بقیهٔ قدم‌ها فقط پر کردنِ همین تصویره.',
    'See the big picture first. The other steps only fill it in.',
    [
      PBlock.text(
        'هر کاراکتر، سه چیز',
        'Every character has three things',
        'چینی الفبا نداره. کلمه‌ها از «کاراکتر» ساخته می‌شن. هر کاراکتر سه چیز داره و همیشه هر سه رو با هم یاد می‌گیری:\n\n۱) شکل: 火\n۲) صدا (پین‌یین): huǒ\n۳) معنی: آتش\n\nپین‌یین یعنی نوشتنِ صدای چینی با حروفِ لاتین. فقط برای یادگیریِ تلفظه؛ خودِ چینی‌ها با اون نمی‌نویسن.',
        'Chinese has no alphabet. Words are built from characters. Every character has three things, and you always learn all three together:\n\n1) Shape: 火\n2) Sound (pinyin): huǒ\n3) Meaning: fire\n\nPinyin writes Chinese sounds with Latin letters. It is only a pronunciation aid; Chinese people do not write with it.',
      ),
      PBlock.audio(
        'دو کاراکتر رو بشنو',
        'Hear two characters',
        [
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('车', 'chē', 'وسیله / ماشین', 'vehicle', 'این شکل، چرخ و ارابه را نشان می‌دهد. یعنی هر وسیلهٔ نقلیه.', 'This shape shows a wheel and a cart. It means any vehicle.'),
        ],
      ),
      PBlock.text(
        'کاراکتر + کاراکتر = کلمه',
        'Character + character = word',
        '火 (آتش) + 车 (وسیله) = 火车 (قطار)\n\nدو نکته:\n• بین کاراکترهای یک کلمه فاصله نیست: 火车، نه 火 车.\n• ترتیب مهمه و از چپ به راسته.\n\nبعضی کاراکترها تنهایی کلمه‌ان (火). بعضی فقط تکه‌ای از کلمه‌ان (们 = نشانهٔ جمع).',
        '火 (fire) + 车 (vehicle) = 火车 (train)\n\nTwo points:\n• There is no space between the characters of a word: 火车, not 火 车.\n• Order matters, left to right.\n\nSome characters are words by themselves (火). Others are only part of a word (们 = plural marker).',
      ),
      PBlock.build(
        'خودت امتحان کن',
        'Try it yourself',
        'کاشی‌ها رو از چپ به راست بزن. اگه ترکیب یک کلمهٔ واقعی باشه، تأیید می‌شه. وگرنه می‌نویسه «این ترکیب معنی ندارد».',
        'Tap the tiles from left to right. A real word is confirmed. Otherwise it says the combination has no meaning.',
        [
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('车', 'chē', 'وسیله', 'vehicle', 'این شکل، چرخ و ارابه را نشان می‌دهد. یعنی هر وسیلهٔ نقلیه.', 'This shape shows a wheel and a cart. It means any vehicle.'),
          PItem('山', 'shān', 'کوه', 'mountain', 'این شکل، سه قلهٔ کوه است. یعنی کوه.', 'This shape is three mountain peaks. It means mountain.'),
        ],
        [
          PWord('火车', 'huǒchē', 'قطار', 'train', '«آتش» + «وسیله» = وسیله‌ای که با آتش (بخار) حرکت می‌کند = قطار.', '\"fire\" + \"vehicle\" = a vehicle moved by fire (steam) = train.'),
          PWord('火山', 'huǒshān', 'آتشفشان', 'volcano', '«آتش» + «کوه» = کوه آتشی = آتشفشان.', '\"fire\" + \"mountain\" = a fiery mountain = volcano.'),
        ],
      ),
      PBlock.text(
        'نقشهٔ ۸ قدم',
        'The 8-step map',
        'قدم ۲ تا ۴: صداها و آهنگ‌ها (با کاراکترِ نمونه)\nقدم ۵ و ۶: کاراکترها و ساختنِ کلمه\nقدم ۷: اعداد و کاراکترهای پایه\nقدم ۸: اولین جمله‌ها',
        'Steps 2-4: sounds and tones (with sample characters)\nSteps 5-6: characters and building words\nStep 7: numbers and basic characters\nStep 8: your first sentences',
      ),
    ],
  ),
  // ۲
  PStep(
    'sounds',
    'صداهای ساده',
    'The easy sounds',
    'این صداها شبیهِ فارسی‌ان. با اینا سریع اعتماد به نفس پیدا می‌کنی.',
    'These are close to sounds you already know, so you build confidence quickly.',
    [
      PBlock.text(
        'هر هجا سه تکه داره',
        'Every syllable has three parts',
        'مثلاً 好 (خوب):  hǎo\n• h = شروع‌کننده (صدای اول)\n• ao = پایان (بقیهٔ صدا)\n• ˇ = علامتِ آهنگ (آهنگِ سوم)\n\nحروف مثلِ انگلیسی نیستن. مثلاً q شبیهِ «چ» خونده می‌شه، نه «ک».',
        'Example: 好 (good):  hǎo\n• h = initial (first sound)\n• ao = final (rest of the sound)\n• ˇ = tone mark (third tone)\n\nThe letters do not sound like English. For example q sounds like \"ch\", not \"k\".',
      ),
      PBlock.text(
        'تمرینِ «فوت»',
        'The \"puff of air\" test',
        'دستت رو جلوی دهنت بگیر.\n• برای p و t و k باید هوا محکم به دستت بخوره.\n• برای b و d و g تقریباً نباید بخوره.\nچینی این دو دسته رو فقط با همین فرق جدا می‌کنه.',
        'Hold your hand in front of your mouth.\n• For p, t, k you must feel a strong puff.\n• For b, d, g you should feel almost none.\nChinese tells these two groups apart only by this difference.',
      ),
      PBlock.audio(
        'بدونِ فوت: b d g',
        'No puff: b d g',
        [
          PItem('爸', 'bà', 'بابا', 'dad', 'b ≈ «ب»', 'b ≈ English \"b\"'),
          PItem('大', 'dà', 'بزرگ', 'big', 'd ≈ «د»', 'd ≈ English \"d\"'),
          PItem('个', 'gè', 'عددِ شمارش', 'measure word', 'g ≈ «گ»',
              'g ≈ English \"g\"'),
        ],
      ),
      PBlock.audio(
        'با فوتِ قوی: p t k',
        'Strong puff: p t k',
        [
          PItem('怕', 'pà', 'ترسیدن', 'to fear', 'p ≈ «پ» با فوت',
              'p ≈ \"p\" with a puff'),
          PItem('他', 'tā', 'او', 'he', 't ≈ «ت» با فوت', 't ≈ \"t\" with a puff'),
          PItem('看', 'kàn', 'نگاه کردن', 'to look', 'k ≈ «ک» با فوت',
              'k ≈ \"k\" with a puff'),
        ],
      ),
      PBlock.audio(
        'صداهای آشنا',
        'Familiar sounds',
        [
          PItem('妈', 'mā', 'مامان', 'mom', 'm ≈ «م»', 'm ≈ English \"m\"'),
          PItem('你', 'nǐ', 'تو', 'you', 'n ≈ «ن»', 'n ≈ English \"n\"'),
          PItem('飞', 'fēi', 'پرواز کردن', 'to fly', 'f ≈ «ف»',
              'f ≈ English \"f\"'),
          PItem('来', 'lái', 'آمدن', 'to come', 'l ≈ «ل»', 'l ≈ English \"l\"'),
          PItem('好', 'hǎo', 'خوب', 'good', 'h ≈ «خ» ملایم',
              'h ≈ a soft, throaty \"h\"'),
          PItem('四', 'sì', 'چهار', 'four', 's ≈ «س»', 's ≈ English \"s\"'),
          PItem('书', 'shū', 'کتاب', 'book', 'sh ≈ «ش»', 'sh ≈ English \"sh\"'),
        ],
      ),
      PBlock.audio(
        'صدادارها',
        'Vowels',
        [
          PItem('爸', 'bà', 'بابا', 'dad', 'a ≈ «آ»', 'a ≈ \"ah\"'),
          PItem('我', 'wǒ', 'من', 'I', 'o ≈ «اُ» گرد', 'o ≈ a rounded \"o\"'),
          PItem('鹅', 'é', 'غاز', 'goose',
              'e: بینِ «اِ» و «اُ»، از ته دهان؛ فقط با گوش',
              'e: between \"uh\" and \"eh\", from the back of the mouth; learn by ear'),
          PItem('一', 'yī', 'یک', 'one', 'i ≈ «ای» کوتاه', 'i ≈ short \"ee\"'),
          PItem('五', 'wǔ', 'پنج', 'five', 'u ≈ «او» کوتاه', 'u ≈ short \"oo\"'),
          PItem('鱼', 'yú', 'ماهی', 'fish', 'ü: لب‌ها رو گرد کن و «ای» بگو',
              'ü: round your lips and say \"ee\"'),
        ],
        bodyFa: 'معادل‌های فارسی تقریبی‌ان. گوش دادن و تکرارِ چندبارهٔ هر کلمه مهم‌تره.',
        bodyEn: 'The comparisons are approximate. Listening and repeating each word matters more.',
      ),
    ],
  ),
  // ۳
  PStep(
    'tones',
    'چهار آهنگ',
    'The four tones',
    'تو چینی آهنگ جزوِ خودِ کلمه‌ست. آهنگِ غلط یعنی معنیِ غلط.',
    'In Chinese the tone is part of the word. A wrong tone means a wrong meaning.',
    [
      PBlock.text(
        'یک هجا، چهار کلمه',
        'One syllable, four words',
        'هجای ma با چهار آهنگ چهار معنی داره: مامان، کنف، اسب، دشنام دادن.\nپایین هر آهنگ رو لمس کن، بشنو و شکلِ خط رو دنبال کن.',
        'The syllable ma has four meanings with four tones: mom, hemp, horse, to scold.\nTap each tone below, listen, and follow the line.',
      ),
      PBlock.tones(),
      PBlock.text(
        'چطور حسش کنم؟',
        'How to feel them',
        '• آهنگ ۱ (mā): بلند و صاف، مثل نگه‌داشتنِ یک نت\n• آهنگ ۲ (má): بالا می‌ره، مثل «آره؟» با تعجب\n• آهنگ ۳ (mǎ): کمی پایین و بعد بالا، مثل «هممم؟» با تردید\n• آهنگ ۴ (mà): تند پایین میاد، مثل «نه!» قاطع',
        '• Tone 1 (mā): high and flat, like holding one note\n• Tone 2 (má): rises, like asking \"what?\" in surprise\n• Tone 3 (mǎ): dips then rises, like a doubtful \"hmm?\"\n• Tone 4 (mà): falls sharply, like a firm \"no!\"',
      ),
      PBlock.toneQuiz(),
    ],
  ),
  // ۴
  PStep(
    'hard',
    'صداهای سخت',
    'The harder sounds',
    'این صداها معادلِ مستقیمِ فارسی ندارن. بیشترین اشتباه اینجا پیش میاد.',
    'These sounds have no direct Persian match. Most mistakes happen here.',
    [
      PBlock.text(
        'دو گروهِ قاطی‌شدنی',
        'Two groups people mix up',
        '• j q x: زبان صاف و نزدیکِ دندون‌هاست.\n• zh ch sh: نوکِ زبان رو کمی به عقب برگردون.\nتفاوتشون کمه ولی مهمه. دقیق گوش بده.',
        '• j q x: the tongue is flat, near the teeth.\n• zh ch sh: curl the tip of the tongue slightly back.\nThe difference is small but important. Listen closely.',
      ),
      PBlock.audio(
        'j q x',
        'j q x',
        [
          PItem('鸡', 'jī', 'مرغ', 'chicken', 'j ≈ «ج» نرم، بدونِ فوت',
              'j ≈ soft \"j\", no puff'),
          PItem('七', 'qī', 'هفت', 'seven', 'q ≈ «چ» با فوتِ قوی',
              'q ≈ \"ch\" with a strong puff'),
          PItem('西', 'xī', 'غرب', 'west', 'x ≈ بینِ «س» و «ش»، لبخند بزن',
              'x ≈ between \"s\" and \"sh\", smile'),
        ],
      ),
      PBlock.audio(
        'zh ch sh r',
        'zh ch sh r',
        [
          PItem('猪', 'zhū', 'خوک', 'pig', 'zh ≈ «ج» با زبانِ برگشته',
              'zh ≈ \"j\" with a curled tongue'),
          PItem('吃', 'chī', 'خوردن', 'to eat', 'ch ≈ «چ» با زبانِ برگشته و فوت',
              'ch ≈ \"ch\" with a curled tongue and puff'),
          PItem('书', 'shū', 'کتاب', 'book', 'sh ≈ «ش» با زبانِ برگشته',
              'sh ≈ \"sh\" with a curled tongue'),
          PItem('日', 'rì', 'روز / خورشید', 'day / sun',
              'r ≈ بینِ «ر» و «ژ»، زبان برگشته',
              'r ≈ between \"r\" and \"zh\", tongue curled'),
        ],
      ),
      PBlock.audio(
        'z c s',
        'z c s',
        [
          PItem('做', 'zuò', 'انجام دادن', 'to do', 'z ≈ «دز» کوتاه، بدونِ فوت',
              'z ≈ short \"dz\", no puff'),
          PItem('菜', 'cài', 'غذا / سبزی', 'dish / vegetable',
              'c ≈ «تس» با فوتِ قوی', 'c ≈ \"ts\" with a strong puff'),
          PItem('四', 'sì', 'چهار', 'four', 's ≈ «س»', 's ≈ \"s\"'),
        ],
      ),
      PBlock.rules('zh', 'قاعده‌های بیشتر (ü ، -n و -ng ، علامتِ آهنگ)',
          'More rules (ü, -n vs -ng, tone marks)'),
    ],
  ),
  // ۵
  PStep(
    'words1',
    'کاراکتر و ساختنِ کلمه (۱)',
    'Characters and building words (1)',
    'حالا شکل، صدا و معنی رو کنارِ هم می‌بینی و با کاراکترها کلمه می‌سازی.',
    'Now you see shape, sound and meaning together and build words from characters.',
    [
      PBlock.text(
        'سه کار، به این ترتیب',
        'Three things, in this order',
        '۱) هر کاراکتر رو با شکل، صدا، معنی و توضیحِ ساده‌اش بخون و بشنو.\n۲) بعد بگو «حالا دو کاراکتر را کنار هم بگذار» و دو کاشی بچین.\n۳) اگه کلمهٔ واقعی باشه، معنی و دلیلِ ترکیب نشون داده می‌شه. اگه نباشه، می‌نویسه «این ترکیب معنی ندارد. دوباره امتحان کن.»\n\nیادت باشه: یک کاراکتر می‌تونه تو چند کلمه بیاد. مثلاً 电 (برق) تو چهار کلمهٔ این قدم هست.',
        '1) Read and hear each character with its shape, sound, meaning and simple explanation.\n2) Now put two characters side by side.\n3) A real word shows its meaning and why the parts combine. If it is not a word, it says the combination has no meaning. Try again.\n\nRemember: one character can appear in many words. For example 电 (electricity) appears in four words of this step.',
      ),
      PBlock.table(
        '۱) کاراکترها',
        '1) The characters',
        [
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('车', 'chē', 'وسیله', 'vehicle', 'این شکل، چرخ و ارابه را نشان می‌دهد. یعنی هر وسیلهٔ نقلیه.', 'This shape shows a wheel and a cart. It means any vehicle.'),
          PItem('电', 'diàn', 'برق', 'electricity', 'این شکل از «باران» + «رعد» آمده. یعنی برق/الکتریسیته.', 'This shape comes from \"rain\" + \"thunder\". It means electricity.'),
          PItem('话', 'huà', 'گفتار', 'speech', 'این شکل از «گفتار» + «زبان (عضو دهان)» آمده. یعنی حرف زدن.', 'This shape comes from \"speech\" + \"tongue\". It means to speak.'),
          PItem('你', 'nǐ', 'تو', 'you', 'این شکل از «آدم» + «تو» آمده. یعنی «تو/شما».', 'This shape comes from \"person\" + \"you\". It means \"you\".'),
          PItem('好', 'hǎo', 'خوب', 'good', 'این شکل از «زن» + «فرزند» آمده. یعنی «خوب».', 'This shape comes from \"woman\" + \"child\". It means \"good\".'),
          PItem('脑', 'nǎo', 'مغز', 'brain', 'این شکل از «گوشت» + «سر» آمده. یعنی مغز.', 'This shape comes from \"flesh\" + \"head\". It means brain.'),
          PItem('视', 'shì', 'دیدن', 'to look', 'این شکل از «نشان دادن» + «دیدن» آمده. یعنی دیدن.', 'This shape comes from \"to show\" + \"to see\". It means to look.'),
          PItem('影', 'yǐng', 'تصویر', 'image', 'این شکل از «نور خورشید» + «خط‌های سایه» آمده. یعنی تصویر/سایه.', 'This shape comes from \"sunlight\" + \"shadow strokes\". It means image/shadow.'),
          PItem('大', 'dà', 'بزرگ', 'big', 'این شکل، آدمی است که دست‌هایش را باز کرده. یعنی بزرگ.', 'This shape is a person with arms spread wide. It means big.'),
          PItem('门', 'mén', 'در', 'door', 'این شکل، دو لنگهٔ در است. یعنی در.', 'This shape is the two leaves of a door. It means door.'),
          PItem('吃', 'chī', 'خوردن', 'to eat', 'این شکل از «دهان» + «چیزی» آمده. یعنی خوردن.', 'This shape comes from \"mouth\" + \"something\". It means to eat.'),
          PItem('饭', 'fàn', 'غذا', 'meal', 'این شکل از «غذا» + «برگشتن» آمده. یعنی غذا/برنج.', 'This shape comes from \"food\" + \"to return\". It means meal/rice.'),
        ],
        ref: 'char',
      ),
      PBlock.build(
        '۲) کلمه بساز (۸ کلمه پیدا کن)',
        '2) Build words (find 8)',
        '',
        '',
        [
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('车', 'chē', 'وسیله', 'vehicle', 'این شکل، چرخ و ارابه را نشان می‌دهد. یعنی هر وسیلهٔ نقلیه.', 'This shape shows a wheel and a cart. It means any vehicle.'),
          PItem('电', 'diàn', 'برق', 'electricity', 'این شکل از «باران» + «رعد» آمده. یعنی برق/الکتریسیته.', 'This shape comes from \"rain\" + \"thunder\". It means electricity.'),
          PItem('话', 'huà', 'گفتار', 'speech', 'این شکل از «گفتار» + «زبان (عضو دهان)» آمده. یعنی حرف زدن.', 'This shape comes from \"speech\" + \"tongue\". It means to speak.'),
          PItem('你', 'nǐ', 'تو', 'you', 'این شکل از «آدم» + «تو» آمده. یعنی «تو/شما».', 'This shape comes from \"person\" + \"you\". It means \"you\".'),
          PItem('好', 'hǎo', 'خوب', 'good', 'این شکل از «زن» + «فرزند» آمده. یعنی «خوب».', 'This shape comes from \"woman\" + \"child\". It means \"good\".'),
          PItem('脑', 'nǎo', 'مغز', 'brain', 'این شکل از «گوشت» + «سر» آمده. یعنی مغز.', 'This shape comes from \"flesh\" + \"head\". It means brain.'),
          PItem('视', 'shì', 'دیدن', 'to look', 'این شکل از «نشان دادن» + «دیدن» آمده. یعنی دیدن.', 'This shape comes from \"to show\" + \"to see\". It means to look.'),
          PItem('影', 'yǐng', 'تصویر', 'image', 'این شکل از «نور خورشید» + «خط‌های سایه» آمده. یعنی تصویر/سایه.', 'This shape comes from \"sunlight\" + \"shadow strokes\". It means image/shadow.'),
          PItem('大', 'dà', 'بزرگ', 'big', 'این شکل، آدمی است که دست‌هایش را باز کرده. یعنی بزرگ.', 'This shape is a person with arms spread wide. It means big.'),
          PItem('门', 'mén', 'در', 'door', 'این شکل، دو لنگهٔ در است. یعنی در.', 'This shape is the two leaves of a door. It means door.'),
          PItem('吃', 'chī', 'خوردن', 'to eat', 'این شکل از «دهان» + «چیزی» آمده. یعنی خوردن.', 'This shape comes from \"mouth\" + \"something\". It means to eat.'),
          PItem('饭', 'fàn', 'غذا', 'meal', 'این شکل از «غذا» + «برگشتن» آمده. یعنی غذا/برنج.', 'This shape comes from \"food\" + \"to return\". It means meal/rice.'),
        ],
        [
          PWord('火车', 'huǒchē', 'قطار', 'train', '«آتش» + «وسیله» = وسیله‌ای که با آتش (بخار) حرکت می‌کند = قطار.', '\"fire\" + \"vehicle\" = a vehicle moved by fire (steam) = train.'),
          PWord('电话', 'diànhuà', 'تلفن', 'telephone', '«برق» + «گفتار» = گفتار با برق = تلفن.', '\"electricity\" + \"speech\" = speech by electricity = telephone.'),
          PWord('你好', 'nǐ hǎo', 'سلام', 'hello', '«تو» + «خوب» = تو خوبی؟ = سلام.', '\"you\" + \"good\" = are you well? = hello.'),
          PWord('电脑', 'diànnǎo', 'کامپیوتر', 'computer', '«برق» + «مغز» = مغز برقی = کامپیوتر.', '\"electricity\" + \"brain\" = an electric brain = computer.'),
          PWord('电视', 'diànshì', 'تلویزیون', 'television', '«برق» + «دیدن» = دیدن با برق = تلویزیون.', '\"electricity\" + \"to see\" = seeing by electricity = television.'),
          PWord('电影', 'diànyǐng', 'فیلم', 'movie', '«برق» + «تصویر» = تصویر برقی = فیلم.', '\"electricity\" + \"image\" = an electric image = movie.'),
          PWord('大门', 'dàmén', 'درِ بزرگ', 'main gate', '«بزرگ» + «در» = در بزرگ.', '\"big\" + \"door\" = a big door.'),
          PWord('吃饭', 'chīfàn', 'غذا خوردن', 'to eat a meal', '«خوردن» + «غذا» = غذا خوردن.', '\"to eat\" + \"meal\" = to eat a meal.'),
        ],
      ),
      PBlock.table(
        '۳) کلمه‌ها رو بشنو',
        '3) Hear the words',
        [
          PItem('火车', 'huǒchē', 'قطار', 'train', '«آتش» + «وسیله» = وسیله‌ای که با آتش (بخار) حرکت می‌کند = قطار.', '\"fire\" + \"vehicle\" = a vehicle moved by fire (steam) = train.'),
          PItem('电话', 'diànhuà', 'تلفن', 'telephone', '«برق» + «گفتار» = گفتار با برق = تلفن.', '\"electricity\" + \"speech\" = speech by electricity = telephone.'),
          PItem('你好', 'nǐ hǎo', 'سلام', 'hello', '«تو» + «خوب» = تو خوبی؟ = سلام.', '\"you\" + \"good\" = are you well? = hello.'),
          PItem('电脑', 'diànnǎo', 'کامپیوتر', 'computer', '«برق» + «مغز» = مغز برقی = کامپیوتر.', '\"electricity\" + \"brain\" = an electric brain = computer.'),
          PItem('电视', 'diànshì', 'تلویزیون', 'television', '«برق» + «دیدن» = دیدن با برق = تلویزیون.', '\"electricity\" + \"to see\" = seeing by electricity = television.'),
          PItem('电影', 'diànyǐng', 'فیلم', 'movie', '«برق» + «تصویر» = تصویر برقی = فیلم.', '\"electricity\" + \"image\" = an electric image = movie.'),
          PItem('大门', 'dàmén', 'درِ بزرگ', 'main gate', '«بزرگ» + «در» = در بزرگ.', '\"big\" + \"door\" = a big door.'),
          PItem('吃饭', 'chīfàn', 'غذا خوردن', 'to eat a meal', '«خوردن» + «غذا» = غذا خوردن.', '\"to eat\" + \"meal\" = to eat a meal.'),
        ],
        ref: 'word',
      ),
    ],
  ),
  // ۶
  PStep(
    'words2',
    'کاراکتر و ساختنِ کلمه (۲)',
    'Characters and building words (2)',
    'همین کار با کاراکترهای تازه. اینجا می‌بینی یک کاراکتر (مثلِ 机) تو چند کلمه برمی‌گرده.',
    'The same thing with new characters. You will see one character (like 机) return in several words.',
    [
      PBlock.table(
        '۱) کاراکترها',
        '1) The characters',
        [
          PItem('上', 'shàng', 'بالا / رفتن', 'up / to go', 'این شکل، چیزی بالای یک خط است. یعنی بالا/رفتن.', 'This shape is something above a line. It means up/to go.'),
          PItem('学', 'xué', 'یاد گرفتن', 'to learn', 'این شکل از «فرزند» + «سرپناه» آمده؛ بچه‌ای که زیر سقف درس می‌گیرد. یعنی یاد گرفتن.', 'This shape comes from \"child\" + \"roof\"; a child learning under a roof. It means to learn.'),
          PItem('中', 'zhōng', 'مرکز', 'center', 'این شکل، خطی است که از وسط یک شکل رد شده. یعنی مرکز.', 'This shape is a line passing through the middle of a box. It means center.'),
          PItem('国', 'guó', 'کشور', 'country', 'این شکل از «حصار» + «جواهر» آمده. یعنی کشور.', 'This shape comes from \"enclosure\" + \"jewel\". It means country.'),
          PItem('飞', 'fēi', 'پریدن', 'to fly', 'این شکل، دو بال است. یعنی پریدن.', 'This shape is two wings. It means to fly.'),
          PItem('机', 'jī', 'دستگاه', 'machine', 'این شکل از «درخت (چوب)» + «میز کوچک» آمده؛ ابزاری ساخته‌شده از چوب. یعنی دستگاه.', 'This shape comes from \"tree (wood)\" + \"small table\"; a tool made of wood. It means machine.'),
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('山', 'shān', 'کوه', 'mountain', 'این شکل، سه قلهٔ کوه است. یعنی کوه.', 'This shape is three mountain peaks. It means mountain.'),
          PItem('水', 'shuǐ', 'آب', 'water', 'این شکل، جریان آب است. یعنی آب.', 'This shape is flowing water. It means water.'),
          PItem('果', 'guǒ', 'میوه', 'fruit', 'این شکل، میوه‌ای روی درخت است. یعنی میوه.', 'This shape is a fruit on a tree. It means fruit.'),
          PItem('书', 'shū', 'کتاب', 'book', 'این شکل، قلم روی کاغذ است. یعنی کتاب.', 'This shape is a pen on paper. It means book.'),
          PItem('包', 'bāo', 'کیف', 'bag', 'این شکل، چیزی پیچیده‌شده است. یعنی کیف/بسته.', 'This shape is something wrapped up. It means bag/package.'),
          PItem('手', 'shǒu', 'دست', 'hand', 'این شکل، پنج انگشت است. یعنی دست.', 'This shape is five fingers. It means hand.'),
        ],
        ref: 'char',
      ),
      PBlock.build(
        '۲) کلمه بساز (۷ کلمه پیدا کن)',
        '2) Build words (find 7)',
        'راهنما: 机 تو دو کلمه هست. 火 هم دوباره اومده.',
        'Hint: 机 is in two words. 火 is back again too.',
        [
          PItem('上', 'shàng', 'بالا / رفتن', 'up / to go', 'این شکل، چیزی بالای یک خط است. یعنی بالا/رفتن.', 'This shape is something above a line. It means up/to go.'),
          PItem('学', 'xué', 'یاد گرفتن', 'to learn', 'این شکل از «فرزند» + «سرپناه» آمده؛ بچه‌ای که زیر سقف درس می‌گیرد. یعنی یاد گرفتن.', 'This shape comes from \"child\" + \"roof\"; a child learning under a roof. It means to learn.'),
          PItem('中', 'zhōng', 'مرکز', 'center', 'این شکل، خطی است که از وسط یک شکل رد شده. یعنی مرکز.', 'This shape is a line passing through the middle of a box. It means center.'),
          PItem('国', 'guó', 'کشور', 'country', 'این شکل از «حصار» + «جواهر» آمده. یعنی کشور.', 'This shape comes from \"enclosure\" + \"jewel\". It means country.'),
          PItem('飞', 'fēi', 'پریدن', 'to fly', 'این شکل، دو بال است. یعنی پریدن.', 'This shape is two wings. It means to fly.'),
          PItem('机', 'jī', 'دستگاه', 'machine', 'این شکل از «درخت (چوب)» + «میز کوچک» آمده؛ ابزاری ساخته‌شده از چوب. یعنی دستگاه.', 'This shape comes from \"tree (wood)\" + \"small table\"; a tool made of wood. It means machine.'),
          PItem('火', 'huǒ', 'آتش', 'fire', 'این شکل، تصویر شعلهٔ آتش است. خودش تنهایی یعنی «آتش».', 'This shape is a picture of a flame. By itself it means \"fire\".'),
          PItem('山', 'shān', 'کوه', 'mountain', 'این شکل، سه قلهٔ کوه است. یعنی کوه.', 'This shape is three mountain peaks. It means mountain.'),
          PItem('水', 'shuǐ', 'آب', 'water', 'این شکل، جریان آب است. یعنی آب.', 'This shape is flowing water. It means water.'),
          PItem('果', 'guǒ', 'میوه', 'fruit', 'این شکل، میوه‌ای روی درخت است. یعنی میوه.', 'This shape is a fruit on a tree. It means fruit.'),
          PItem('书', 'shū', 'کتاب', 'book', 'این شکل، قلم روی کاغذ است. یعنی کتاب.', 'This shape is a pen on paper. It means book.'),
          PItem('包', 'bāo', 'کیف', 'bag', 'این شکل، چیزی پیچیده‌شده است. یعنی کیف/بسته.', 'This shape is something wrapped up. It means bag/package.'),
          PItem('手', 'shǒu', 'دست', 'hand', 'این شکل، پنج انگشت است. یعنی دست.', 'This shape is five fingers. It means hand.'),
        ],
        [
          PWord('上学', 'shàngxué', 'به مدرسه رفتن', 'to go to school', '«رفتن» + «مدرسه» = به مدرسه رفتن.', '\"to go\" + \"school\" = to go to school.'),
          PWord('中国', 'Zhōngguó', 'چین', 'China', '«مرکز» + «کشور» = کشور مرکزی = چین.', '\"center\" + \"country\" = the central country = China.'),
          PWord('飞机', 'fēijī', 'هواپیما', 'airplane', '«پریدن» + «دستگاه» = دستگاه پرنده = هواپیما.', '\"to fly\" + \"machine\" = a flying machine = airplane.'),
          PWord('火山', 'huǒshān', 'آتشفشان', 'volcano', '«آتش» + «کوه» = کوه آتشی = آتشفشان.', '\"fire\" + \"mountain\" = a fiery mountain = volcano.'),
          PWord('水果', 'shuǐguǒ', 'میوه', 'fruit', '«آب» + «میوه» = میوهٔ آبی = میوه.', '\"water\" + \"fruit\" = watery fruit = fruit.'),
          PWord('书包', 'shūbāo', 'کوله‌پشتی', 'backpack', '«کتاب» + «کیف» = کیف کتاب = کوله‌پشتی.', '\"book\" + \"bag\" = a book bag = backpack.'),
          PWord('手机', 'shǒujī', 'تلفن همراه', 'mobile phone', '«دست» + «دستگاه» = دستگاه دستی = تلفن همراه.', '\"hand\" + \"machine\" = a handheld machine = mobile phone.'),
        ],
      ),
      PBlock.table(
        '۳) کلمه‌ها رو بشنو',
        '3) Hear the words',
        [
          PItem('上学', 'shàngxué', 'به مدرسه رفتن', 'to go to school', '«رفتن» + «مدرسه» = به مدرسه رفتن.', '\"to go\" + \"school\" = to go to school.'),
          PItem('中国', 'Zhōngguó', 'چین', 'China', '«مرکز» + «کشور» = کشور مرکزی = چین.', '\"center\" + \"country\" = the central country = China.'),
          PItem('飞机', 'fēijī', 'هواپیما', 'airplane', '«پریدن» + «دستگاه» = دستگاه پرنده = هواپیما.', '\"to fly\" + \"machine\" = a flying machine = airplane.'),
          PItem('火山', 'huǒshān', 'آتشفشان', 'volcano', '«آتش» + «کوه» = کوه آتشی = آتشفشان.', '\"fire\" + \"mountain\" = a fiery mountain = volcano.'),
          PItem('水果', 'shuǐguǒ', 'میوه', 'fruit', '«آب» + «میوه» = میوهٔ آبی = میوه.', '\"water\" + \"fruit\" = watery fruit = fruit.'),
          PItem('书包', 'shūbāo', 'کوله‌پشتی', 'backpack', '«کتاب» + «کیف» = کیف کتاب = کوله‌پشتی.', '\"book\" + \"bag\" = a book bag = backpack.'),
          PItem('手机', 'shǒujī', 'تلفن همراه', 'mobile phone', '«دست» + «دستگاه» = دستگاه دستی = تلفن همراه.', '\"hand\" + \"machine\" = a handheld machine = mobile phone.'),
        ],
        ref: 'word',
      ),
    ],
  ),
  // ۷
  PStep(
    'numbers',
    'اعداد و کاراکترهای پایه',
    'Numbers and basic characters',
    'اعداد ساده‌ترین کاراکترها هستن و همه‌جا به کارت میان.',
    'Numbers are the simplest characters and useful everywhere.',
    [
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
      PBlock.audio(
        'کاراکترهای پایه',
        'Basic characters',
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
        'تمرینِ بیشتر با کاراکترها (اختیاری)',
        'More character practice (optional)',
      ),
    ],
  ),
  // ۸
  PStep(
    'phrases',
    'اولین جمله‌ها',
    'Your first sentences',
    'حالا همه‌چیز رو کنارِ هم می‌ذاری: صدا + آهنگ + کاراکتر.',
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
        bodyFa: 'هر کدوم رو بشنو، بلند تکرار کن و به آهنگ‌ها دقت کن. تو 你好 دو آهنگِ سوم پشتِ هم میان؛ پس اولی عملاً آهنگِ دوم خونده می‌شه (ní hǎo).',
        bodyEn: 'Listen to each one and repeat it out loud, paying attention to the tones. In 你好 two third tones sit together, so the first one is actually said with the second tone (ní hǎo).',
      ),
      PBlock.text(
        'قدمِ بعدی',
        'What next',
        'آفرین! از اینجا مکالمه‌های سطحِ Preschool و A1 رو باز کن. هر وقت صدایی یادت رفت، به همین مسیر برگرد.',
        'Well done! From here, open the Preschool and A1 conversations. Come back to this path whenever you forget a sound.',
      ),
    ],
  ),
];
