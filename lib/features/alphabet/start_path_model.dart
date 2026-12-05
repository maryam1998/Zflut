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

