// 🧭 مدلِ داده‌ی مسیرِ «الفبا، خط و تلفظ»: قدم (PStep) ← بلوک‌های محتوا (PBlock) ← نمونه‌های صوتی (PItem).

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

/// یک کلمهٔ قابل‌ساخت در «موتور ساخت کلمه». واحدها همان کاراکترهای [text] هستند (چپ ← راست).
/// قاعده برای همهٔ زبان‌ها یکی است: اگر ترکیبِ واحدها در لیستِ کلمه‌ها بود ← درست؛ وگرنه ← «این ترکیب معنی ندارد».
class PWord {
  final String text; // مثلاً 火车
  final String roman; // huǒchē
  final String fa;
  final String en;

  /// «توضیح ساده برای کاربر»: چرا این ترکیب این معنی را می‌دهد
  final String noteFa;
  final String noteEn;
  const PWord(this.text, this.roman, this.fa, this.en,
      [this.noteFa = '', this.noteEn = '']);
}

enum PKind { text, audio, tones, toneQuiz, script, rules, build, table }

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

  /// build: کلمه‌های درست (واحدهای سازنده در [items] هستند)
  final List<PWord> words;
  const PBlock._(this.kind,
      {this.headFa = '',
      this.headEn = '',
      this.bodyFa = '',
      this.bodyEn = '',
      this.items = const [],
      this.ref = '',
      this.words = const []});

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

  /// موتورِ ساخت کلمه: [units] کاشی‌های قابل‌انتخاب (شکل + صدا + معنی)، [words] کلمه‌های درست.
  const PBlock.build(String headFa, String headEn, String bodyFa, String bodyEn,
      List<PItem> units, List<PWord> words)
      : this._(PKind.build,
            headFa: headFa,
            headEn: headEn,
            bodyFa: bodyFa,
            bodyEn: bodyEn,
            items: units,
            words: words);

  /// جدولِ «شکل | پین‌یین | معنی | توضیح ساده»؛ [ref] = 'char' (کاراکتر) یا 'word' (کلمه).
  /// توضیحِ ساده از tipFa/tipEn هر [PItem] می‌آید. لمسِ یک ردیف صدایش را پخش می‌کند.
  const PBlock.table(String headFa, String headEn, List<PItem> items,
      {String ref = 'char'})
      : this._(PKind.table,
            headFa: headFa, headEn: headEn, items: items, ref: ref);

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

