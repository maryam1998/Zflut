// 🛡 بازبینیِ «قابلِ اشتراک‌گذاری بودن» — کاملاً آفلاین، رایگان و بدونِ AI.
//
// یک داستانِ ذخیره‌شده در این موارد «غیرقابل اشتراک‌گذاری» است:
//  • جنسی / مستهجن
//  • سیاسی
//  • توهین یا بدگویی به کشور یا شخصِ مشهور (نام + کلمه‌ی منفی در یک جمله)
//  • کپی‌رایت (PDF و عکسِ کتاب)
//  • داستانی که AI هنگامِ ساخت برچسبِ «غیرقابل اشتراک» زده
//
// هیچ فیلدی به SavedStory اضافه نشده؛ برچسبِ AI در SharedPreferences نگه‌داری می‌شود.
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers/story_library_provider.dart';

/// نشانه‌ای که AI (در صورتِ نیاز) به آخرِ داستان اضافه می‌کند و قبل از ذخیره حذف می‌شود.
final RegExp kNoShareMarker =
    RegExp(r'\[\s*NOSHARE\s*\]', caseSensitive: false);

/// جمله‌ی راهنما برای پرامپتِ ساختِ داستان (فقط یک خط).
const String kNoShareAiHint =
    '\nIf the content includes sexual material, politics, or insults toward a '
    'real country or person, add [NOSHARE] on its own last line; otherwise add '
    'nothing.';

/// 📊 امتیازِ کیفیتِ ۱ تا ۱۰ که AI هنگامِ ساختِ داستان می‌دهد (فقط داستانِ ساخته‌شده با AI).
final RegExp kScoreMarker =
    RegExp(r'\[\s*SCORE\s*:\s*(\d{1,2})\s*\]', caseSensitive: false);

const String kQualityAiHint =
    '\nFinally, honestly rate the story from 1 to 10 based on how natural, '
    'engaging, and level-appropriate it is, and whether most required words '
    'were used naturally. Add [SCORE:N] on its own last line.';

/// حداقل امتیازِ AI و حداقل طولِ داستان برای انتشار
const int kMinShareScore = 7;
const int kMinShareWords = 300;

enum ShareBlock { none, sexual, political, insult, copyright, ai, lowQuality, tooShort }

class ShareVerdict {
  final ShareBlock block;
  const ShareVerdict(this.block);
  bool get ok => block == ShareBlock.none;

  String label(String ui) {
    final fa = ui == 'fa' || ui == 'ar';
    switch (block) {
      case ShareBlock.none:
        return '';
      case ShareBlock.sexual:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: محتوای جنسی'
            : 'Not shareable: sexual content';
      case ShareBlock.political:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: محتوای سیاسی'
            : 'Not shareable: political content';
      case ShareBlock.insult:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: بدگویی به کشور یا شخص'
            : 'Not shareable: insults a country or a person';
      case ShareBlock.copyright:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: متنِ کتاب/عکس (کپی‌رایت)'
            : 'Not shareable: book/photo text (copyright)';
      case ShareBlock.ai:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: محتوای حساس (تشخیصِ AI)'
            : 'Not shareable: sensitive content (flagged by AI)';
      case ShareBlock.lowQuality:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: کیفیتِ داستان از نظرِ AI پایین است'
            : 'Not shareable: the story quality score is too low';
      case ShareBlock.tooShort:
        return fa
            ? 'غیرقابل اشتراک‌گذاری: داستان کوتاه‌تر از $kMinShareWords کلمه است'
            : 'Not shareable: the story is shorter than $kMinShareWords words';
    }
  }
}

const String _kAiMarksKey = 'zflut-share-ai-block-v1';

class ShareGuard {
  ShareGuard._();

  // ───────────── برچسبِ AI ─────────────
  static Set<String> _aiMarks(SharedPreferences p) =>
      (p.getStringList(_kAiMarksKey) ?? const <String>[]).toSet();

  static Future<void> markAiBlocked(SharedPreferences p, String id) async {
    final s = _aiMarks(p)..add(id);
    await p.setStringList(_kAiMarksKey, s.toList());
    _cache.remove(id);
  }

  // ───────────── امتیازِ کیفیتِ AI ─────────────
  static const String _kScorePrefix = 'zflut-share-score-v1-';

  static Future<void> markAiScore(SharedPreferences p, String id, int score) =>
      p.setInt('$_kScorePrefix$id', score.clamp(1, 10).toInt());

  /// امتیازِ ثبت‌شده‌ی AI برای این داستان (null = ثبت نشده).
  static int? aiScoreOf(SharedPreferences p, String id) =>
      p.getInt('$_kScorePrefix$id');

  /// تعدادِ کلمه (برای چینی/ژاپنی/تایی که فاصله ندارند: حدودِ هر ۲ نویسه = ۱ کلمه)
  static int wordCount(String text, String lang) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    if (const {'zh', 'ja', 'th'}.contains(lang)) {
      return t.replaceAll(RegExp(r'\s+'), '').length ~/ 2;
    }
    return t.split(RegExp(r'\s+')).length;
  }

  // ───────────── بازبینیِ آفلاین ─────────────
  static final Map<String, (int, ShareBlock)> _cache = {};

  /// PDF، عکس و لینک (یوتیوب/اینستاگرام/صفحه‌ی وب) هرگز قابلِ اشتراک‌گذاری نیستند
  /// (دکمه‌ی اشتراک برایشان اصلاً نمایش داده نمی‌شود).
  static bool isSourceBlocked(SavedStory s) =>
      s.source == 'pdf' ||
      s.source == 'photo' ||
      s.source == 'link' ||
      s.contentType == 'youtube' ||
      s.images.isNotEmpty;

  static ShareVerdict check(SharedPreferences p, SavedStory s) {
    if (isSourceBlocked(s)) return const ShareVerdict(ShareBlock.copyright);
    if (_aiMarks(p).contains(s.id)) return const ShareVerdict(ShareBlock.ai);
    // داستانی که AI امتیازِ پایین داده (امتیازِ ثبت‌نشده = داستانِ قدیمی، مجاز)
    final score = p.getInt('$_kScorePrefix${s.id}');
    if (score != null && score < kMinShareScore) {
      return const ShareVerdict(ShareBlock.lowQuality);
    }
    if (wordCount(s.text, s.langCode) < kMinShareWords) {
      return const ShareVerdict(ShareBlock.tooShort);
    }
    var sig = s.text.length * 31 + s.title.length;
    for (final l in s.translations.values) {
      for (final t in l) {
        sig = (sig * 31 + t.length) & 0x3fffffff;
      }
    }
    final hit = _cache[s.id];
    if (hit != null && hit.$1 == sig) return ShareVerdict(hit.$2);
    final b = _scan(s);
    _cache[s.id] = (sig, b);
    return ShareVerdict(b);
  }

  static ShareBlock _scan(SavedStory s) {
    final parts = <String>[s.title, s.text];
    for (final l in s.translations.values) {
      parts.addAll(l);
    }
    final text = _norm(parts.join('\n'));
    if (text.trim().isEmpty) return ShareBlock.none;
    if (_sexual.hasMatch(text)) return ShareBlock.sexual;
    if (_political.hasMatch(text)) return ShareBlock.political;
    // بدگویی: در یک جمله هم «هدف» (کشور/شخصِ مشهور) و هم «کلمه‌ی منفی» باشد
    for (final sent in text.split(RegExp(r'[.!?؟!\n۔]+'))) {
      if (sent.length < 6) continue;
      if (_target.hasMatch(sent) && _negative.hasMatch(sent)) {
        return ShareBlock.insult;
      }
    }
    return ShareBlock.none;
  }

  /// بازبینیِ آفلاینِ یک متنِ دلخواه (برای گرامر/یوتیوب/اشتراکِ جامعه).
  static ShareBlock scanText(String raw) {
    final text = _norm(raw);
    if (text.trim().isEmpty) return ShareBlock.none;
    if (_sexual.hasMatch(text)) return ShareBlock.sexual;
    if (_political.hasMatch(text)) return ShareBlock.political;
    for (final sent in text.split(RegExp(r'[.!?؟!\n۔]+'))) {
      if (sent.length < 6) continue;
      if (_target.hasMatch(sent) && _negative.hasMatch(sent)) {
        return ShareBlock.insult;
      }
    }
    return ShareBlock.none;
  }

  /// نوعِ محتوا برای «محتوای اشتراکیِ کاربران» — null = قابلِ انتشار نیست.
  /// PDF/عکس/لینکِ غیریوتیوب (کپی‌رایت) و محتوایی که خودش از جامعه ذخیره شده
  /// (id با «cm:») منتشر نمی‌شوند. یوتیوب فقط به‌صورتِ لینک + عنوان.
  static String? communityKind(SavedStory s) {
    if (s.id.startsWith('cm:')) return null;
    // 🚫 ویدیو (یوتیوب) و متن‌های وارد‌شده توسطِ کاربر دیگر منتشر نمی‌شوند؛
    // فقط داستانِ ساخته‌شده با AI (و داستان‌های قدیمیِ AI که فیلدِ source نداشتند).
    if (s.contentType == 'youtube') return null;
    if (s.source == 'pdf' || s.source == 'photo' || s.source == 'link' || s.source == 'text' || s.images.isNotEmpty) {
      return null;
    }
    final isAiStory = s.source == 'ai' || (s.source.isEmpty && s.contentType != 'reading');
    return isAiStory ? 'story' : null;
  }

  static bool youtubeUrlOk(String url) {
    final h = (Uri.tryParse(url)?.host ?? '').toLowerCase().replaceFirst(RegExp(r'^(www|m)\.'), '');
    return h == 'youtube.com' || h == 'youtu.be' || h.endsWith('.youtube.com');
  }

  /// یکسان‌سازیِ حروفِ عربی/فارسی، حذفِ اعراب و نیم‌فاصله، حروفِ کوچک
  static String _norm(String t) => t
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll('\u200c', ' ')
      .replaceAll('\u200f', '')
      .toLowerCase();

  // کلمه‌ی کامل (لاتین یا فارسی) با پسوندِ اختیاری (جمع/ضمیر)
  static RegExp _words(List<String> ws, {int suffix = 3}) {
    final alt = ws
        .map((w) => RegExp.escape(_norm(w)).replaceAll(' ', r'\s+'))
        .join('|');
    return RegExp('(?<![\\p{L}\\p{N}])(?:$alt)\\p{L}{0,$suffix}(?![\\p{L}\\p{N}])',
        unicode: true);
  }

  // ───────────── جنسی ─────────────
  static final RegExp _sexual = _words(const [
    // English
    'sex', 'sexual', 'sexy', 'porn', 'porno', 'pornography', 'erotic', 'orgasm',
    'nude', 'nudes', 'horny', 'intercourse', 'rape', 'raped', 'rapist',
    'fuck', 'fucking', 'fucked', 'pussy', 'boobs', 'blowjob',
    'masturbat', 'prostitute', 'prostitution', 'slut', 'whore', 'strip club',
    'one night stand', 'make love', 'making love', 'sex scene',
    // فارسی
    'سکس', 'سکسی', 'پورن', 'پورنو', 'برهنه', 'رابطه جنسی', 'رابطه‌ی جنسی',
    'آمیزش', 'شهوت', 'شهوانی', 'تجاوز جنسی', 'فاحشه', 'روسپی', 'جنده', 'کیر',
    'ممه', 'خودارضایی', 'هم‌خوابی', 'همخوابی', 'هم خوابی',
    'عشق‌بازی', 'عشقبازی', 'بوسه داغ', 'اروتیک', 'مقاربت', 'لذت جنسی',
    'فیلم سوپر', 'فیلم‌سوپر',
    // العربية
    'سكس', 'اباحي', 'إباحي', 'جماع', 'شهوه', 'اغتصاب', 'عاهره',
    'دعاره', 'علاقه جنسيه',
  ], suffix: 2);

  // ───────────── سیاسی ─────────────
  static final RegExp _political = _words(const [
    // English
    'politics', 'political', 'politician', 'politicians', 'election',
    'elections', 'regime', 'dictator', 'dictatorship', 'propaganda', 'coup',
    'communist', 'communism', 'fascist', 'fascism', 'nazi', 'nazis', 'zionist',
    'zionism', 'terrorist', 'terrorism', 'sanctions', 'political party',
    'opposition party', 'parliament', 'protesters', 'regime change',
    'left-wing', 'right-wing', 'liberal party', 'republican party',
    'democratic party', 'government corruption', 'political prisoner',
    'human rights violation',
    // فارسی
    'سیاست', 'سیاسی', 'سیاستمدار', 'سیاست‌مدار', 'انتخابات', 'دیکتاتور',
    'دیکتاتوری', 'استبداد', 'کودتا', 'کمونیست', 'کمونیسم', 'فاشیست', 'فاشیسم',
    'نازی', 'صهیونیست', 'صهیونیستی', 'صهیونیسم', 'تروریست', 'تروریسم',
    'حزب سیاسی', 'حزب', 'پارلمان', 'تحریم‌ها', 'تحریمها', 'اعتراضات',
    'معترضان', 'رژیم حاکم', 'رژیم ایران', 'رژیم صهیونیستی', 'رژیم اسرائیل',
    'جمهوری اسلامی', 'ولایت فقیه', 'نظام حاکم', 'اپوزیسیون', 'براندازی',
    'زندانی سیاسی', 'نمایندگان مجلس', 'نماینده مجلس', 'رای‌گیری',
    // العربية
    'سياسه', 'سياسي', 'انتخابات', 'ديكتاتور', 'انقلاب سياسي', 'حزب سياسي',
    'ارهاب', 'ارهابي', ], suffix: 2);

  // ───────────── هدف: کشورها و افراد مشهور ─────────────
  static final RegExp _target = _words(const [
    // countries & nationalities (en)
    'iran', 'iranian', 'iranians', 'america', 'american', 'americans', 'usa',
    'israel', 'israeli', 'russia', 'russian', 'russians', 'china', 'chinese',
    'turkey', 'turkish', 'iraq', 'iraqi', 'saudi', 'saudi arabia', 'afghanistan',
    'afghan', 'pakistan', 'pakistani', 'india', 'indian', 'japan', 'japanese',
    'korea', 'korean', 'germany', 'german', 'france', 'french', 'england',
    'british', 'britain', 'ukraine', 'ukrainian', 'syria', 'syrian', 'lebanon',
    'palestine', 'palestinian', 'egypt', 'egyptian', 'italy', 'italian',
    'spain', 'spanish', 'canada', 'canadian', 'australia', 'brazil', 'mexico',
    'azerbaijan', 'armenia', 'armenian', 'kurdistan', 'kurds', 'arabs', 'jews',
    'jewish', 'muslims', 'christians', 'europe', 'europeans', 'africa',
    'africans', 'north korea', 'south korea', 'emirates', 'qatar', 'greece', 'greek', 'sweden', 'norway', 'netherlands', 'dutch',
    // کشورها (fa)
    'ایران', 'ایرانی', 'روس‌ها', 'روسها', 'ترک‌ها', 'ترکها', 'هندی', 'هندی‌ها', 'کره‌ای', 'کره جنوبی', 'کره شمالی', 'کردها', 'اعراب', 'عرب‌ها', 'عربها', 'مصری', 'امارات متحده', 'ایران', 'ایرانیان', 'آمریکا', 'آمریکایی', 'امریکا', 'اسرائیل',
    'اسرائیلی', 'روسیه', 'چین', 'چینی', 'ترکیه', 'عراق', 'عراقی', 'عربستان', 'سعودی', 'افغانستان', 'افغان', 'افغانی',
    'پاکستان', 'پاکستانی', 'هندی', 'ژاپن', 'ژاپنی', 'کره‌ای',
    'آلمان', 'آلمانی', 'فرانسه', 'فرانسوی', 'انگلیس', 'انگلیسی', 'بریتانیا',
    'اوکراین', 'سوریه', 'لبنان', 'فلسطین', 'فلسطینی', 'مصری', 'ایتالیا',
    'اسپانیا', 'کانادا', 'استرالیا', 'برزیل', 'مکزیک', 'آذربایجان', 'ارمنستان',
    'ارمنی', 'کردستان', 'اعراب', 'یهودی', 'یهودیان', 'مسلمان',
    'مسلمانان', 'مسیحی', 'اروپا', 'آفریقا', 'کویت', 'یونان', 'سوئد', 'نروژ', 'هلند', 'بلوچ', 'ترکمن', // کشورها (ar)
    'ايران', 'ايراني', 'امريكا', 'اسرائيل', 'روسيا', 'الصين', 'تركيا', 'العراق',
    'السعوديه', 'فلسطين', 'سوريا', 'لبنان', 'اليمن', 'الكويت', // famous people (en)
    'george bush', 'bill clinton', 'hillary clinton', 'prophet muhammad', 'allah', 'jesus christ', 'trump', 'biden', 'obama', 'putin', 'zelensky', 'netanyahu', 'khamenei',
    'khomeini', 'erdogan', 'xi jinping', 'hitler', 'stalin', 'kim jong',
    'macron', 'merkel', 'saddam', 'bin laden', 'assad',
    'messi', 'ronaldo', 'neymar', 'elon musk', 'bill gates', 'zuckerberg',
    'taylor swift', 'beyonce', 'rihanna', 'justin bieber', 'tom cruise',
    'brad pitt', 'kardashian', 'pahlavi', 'ahmadinejad', 'rouhani', 'raisi', 'mandela', 'gandhi',
    // افراد مشهور (fa)
    'پیامبر اسلام', 'حضرت محمد', 'حضرت علی', 'لیونل مسی', 'ترامپ', 'بایدن', 'اوباما', 'پوتین', 'زلنسکی', 'نتانیاهو', 'خامنه‌ای',
    'خامنه ای', 'خمینی', 'اردوغان', 'شی جین‌پینگ', 'شی جین پینگ', 'هیتلر',
    'استالین', 'کیم جونگ', 'مکرون', 'مرکل', 'صدام', 'بن لادن',
    'رونالدو', 'نیمار', 'ایلان ماسک', 'بیل گیتس', 'زاکربرگ',
    'پهلوی', 'احمدی‌نژاد', 'احمدی نژاد', 'روحانی', 'رئیسی', 'رییسی',
    'مانديلا', 'گاندی',
    // افراد مشهور (ar)
    'ترامب', 'بايدن', 'اوباما', 'بوتين', 'نتنياهو', 'خامنئي', 'خميني',
    'اردوغان', 'هتلر', 'صدام', 'بن لادن', 'الرسول', 'النبي',
  ], suffix: 3);

  // ───────────── کلمه‌های منفی / توهین ─────────────
  static final RegExp _negative = _words(const [
    // English
    'stupid', 'idiot', 'idiots', 'dumb', 'moron', 'hate', 'hates', 'hated',
    'hatred', 'evil', 'scum', 'trash', 'garbage', 'worthless', 'savage', 'savages', 'barbaric', 'backward', 'primitive', 'corrupt',
    'liar', 'liars', 'cheat',
    'cheaters', 'terrorist', 'terrorists', 'traitor', 'traitors', 'bastard', 'bastards', 'asshole', 'shit', 'curse', 'cursed', 'disgusting', 'pathetic', 'fool', 'fools',
    'ignorant', 'should die', 'must die', 'go to hell', 'wipe out', 'inferior',
    // فارسی
    'احمق', 'احمقانه', 'نادان', 'الاغ', 'بی‌شعور', 'بیشعور', 'بی شعور',
    'عوضی', 'حرامزاده', 'بی‌شرف', 'بیشرف', 'بی شرف', 'خائن', 'خیانت‌کار',
    'وطن‌فروش', 'وطن فروش', 'پلید', 'فاسد',
    'فاسدان', 'تروریست', 'وحشی',
    'عقب‌مانده', 'عقب مانده', 'عقبمانده', 'بدبخت', 'نفرت', 'متنفرم', 'منفور',
    'لعنت', 'لعنتی', 'نفرین', 'مزخرف', 'کثافت', 'آشغال', 'بی‌لیاقت', 'بیلیاقت', 'دروغگو', 'دروغ‌گو',
    'کلاهبردار', 'مفنگی', 'بی‌ارزش', 'بیارزش', 'بی ارزش', 'ننگ', 'ننگین',
    'رذل', 'کافر', 'نجس', 'بمیر', 'بمیرند', 'نابود', 'نابودشان', 'گور بابا', 'گوربابا', 'نفهم',
    // العربية
    'غبي', 'احمق', 'حقير', 'خائن', 'ارهابي', 'لعنه', 'ملعون', 'متخلف', 'همجي',
    'كراهيه', 'اكره', 'فاسد', ], suffix: 3);
}
