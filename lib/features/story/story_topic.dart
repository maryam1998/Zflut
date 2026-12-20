// 🗂 کارت‌های موضوعیِ «ذخیره‌شده‌ها»ی داستان‌ساز — کاملاً آفلاین و بدونِ AI.
//
// ترتیبِ تعیینِ کارت:
//  ۱) موضوعی که کاربر خودش انتخاب کرده (یا ساخته)
//  ۲) منبع: PDF، عکس، یوتیوب، اینستاگرام و…
//  ۳) ژانرِ داستان (جنایی، کودکانه، …)
//  ۴) موضوعِ متن (سلامت، خانواده، …) از روی کلمه‌ها
import '../../core/constants/dictionary_topics.dart';
import '../../core/providers/story_library_provider.dart';

class StoryCardInfo {
  final String emoji;
  final String fa;
  final String en;
  final int color;
  const StoryCardInfo(this.emoji, this.fa, this.en, this.color);
  String label(String ui) => ui == 'fa' || ui == 'ar' ? fa : en;
}

/// کارت‌های موضوعی (کاربر می‌تواند دستی هم انتخاب کند)
const Map<String, StoryCardInfo> kStoryTopicCards = {
  'health': StoryCardInfo('🩺', 'سلامتی', 'Health', 0xFFB85A72),
  'family': StoryCardInfo('👨‍👩‍👧', 'خانواده و روابط', 'Family', 0xFFD9752E),
  'food': StoryCardInfo('🍲', 'غذا', 'Food', 0xFFC99A2E),
  'travel': StoryCardInfo('✈️', 'سفر', 'Travel', 0xFF3A7CA5),
  'work': StoryCardInfo('💼', 'کار و پول', 'Work & money', 0xFF8B5E3C),
  'school': StoryCardInfo('🎓', 'تحصیل', 'Education', 0xFF7A5FA8),
  'home': StoryCardInfo('🏠', 'خانه و زندگی', 'Home & life', 0xFF2E9E7B),
  'shopping': StoryCardInfo('🛍️', 'خرید و لباس', 'Shopping', 0xFFB85A72),
  'nature': StoryCardInfo('🌿', 'طبیعت', 'Nature', 0xFF2E9E7B),
  'tech': StoryCardInfo('💻', 'فناوری', 'Technology', 0xFF3A7CA5),
  'leisure': StoryCardInfo('⚽', 'سرگرمی و ورزش', 'Fun & sports', 0xFF1B8578),
  'feelings': StoryCardInfo('💗', 'احساسات', 'Feelings', 0xFFB85A72),
  'society': StoryCardInfo('⚖️', 'جامعه و قانون', 'Society & law', 0xFF7A5FA8),
  'other': StoryCardInfo('🗂️', 'متفرقه', 'Other', 0xFF6B7280),
};

const Map<String, StoryCardInfo> _kSourceAndGenreCards = {
  'src:pdf': StoryCardInfo('📄', 'PDF', 'PDF', 0xFFB23B3B),
  'src:photo': StoryCardInfo('🖼️', 'عکس', 'Photos', 0xFF3A7CA5),
  'src:youtube': StoryCardInfo('▶️', 'یوتیوب', 'YouTube', 0xFFC62828),
  'src:instagram': StoryCardInfo('📸', 'اینستاگرام', 'Instagram', 0xFFAD3A86),
  'src:video': StoryCardInfo('🎬', 'سایر ویدیوها', 'Other videos', 0xFF7A5FA8),
  'g:news': StoryCardInfo('📰', 'خبری', 'News', 0xFF4B6584),
  'g:psychology': StoryCardInfo('🧠', 'روان‌شناسی', 'Psychology', 0xFF7A5FA8),
  'g:children': StoryCardInfo('🧸', 'کودکانه', 'Children', 0xFFD9752E),
  'g:funny': StoryCardInfo('😄', 'خنده‌دار', 'Funny', 0xFFC99A2E),
  'g:mystery': StoryCardInfo('👻', 'رازآلود و ترسناک', 'Mystery', 0xFF3D3B6E),
  'g:crime': StoryCardInfo('🕵️', 'جنایی', 'Crime', 0xFF374151),
  'g:scientific': StoryCardInfo('🔬', 'علمی', 'Science', 0xFF1B8578),
  'g:philosophical': StoryCardInfo('🤔', 'فلسفی', 'Philosophy', 0xFF8B5E3C),
  'g:metaphysical': StoryCardInfo('🌀', 'متافیزیکی', 'Metaphysical', 0xFF5B4FA8),
};

/// مشخصاتِ کارت. موضوعِ ساخته‌ی کاربر با کلیدِ «c:نام» است.
StoryCardInfo storyCardInfo(String key) {
  if (key.startsWith('c:')) {
    final name = key.substring(2);
    return StoryCardInfo('🏷️', name, name, 0xFF1B8578);
  }
  return kStoryTopicCards[key] ??
      _kSourceAndGenreCards[key] ??
      kStoryTopicCards['other']!;
}

/// ترتیبِ نمایشِ کارت‌ها: موضوع‌های خودِ کاربر، موضوع‌ها، ژانرها، منبع‌ها، متفرقه.
int storyCardOrder(String key) {
  if (key.startsWith('c:')) return 0;
  if (key == 'other') return 1000;
  final t = kStoryTopicCards.keys.toList().indexOf(key);
  if (t >= 0) return 10 + t;
  return 100 + _kSourceAndGenreCards.keys.toList().indexOf(key);
}


/// 🗂 نوعِ محتوا برای چیپ‌های «ویدیو / داستان / متن» در ذخیره‌شده‌ها:
///  video = یوتیوب/اینستاگرام/سایر ویدیوها، story = داستانِ ساخته‌شده با AI،
///  text = متن‌های کپی/ذره‌بین، لینک، PDF و عکس.
String storyKindOf(SavedStory s) {
  if (s.contentType == 'youtube') return 'video';
  if (s.source == 'ai') return 'story';
  if (s.source.isEmpty && s.contentType != 'reading' && s.images.isEmpty) {
    return 'story'; // داستان‌های قدیمیِ AI (بدونِ فیلدِ source)
  }
  // 📖 متنِ کپی/پیست‌شده‌ای که حالتِ داستانی دارد هم در «داستان» نشان داده می‌شود
  final pasted = s.source == 'text' || (s.source.isEmpty && s.contentType == 'reading');
  if (pasted && s.images.isEmpty && _looksLikeStory(s)) return 'story';
  return 'text';
}

final Map<String, (int, bool)> _storyLikeCache = {};

bool _looksLikeStory(SavedStory s) {
  final sig = s.text.length;
  final hit = _storyLikeCache[s.id];
  if (hit != null && hit.$1 == sig) return hit.$2;
  final r = _computeStoryLike(s.text);
  _storyLikeCache[s.id] = (sig, r);
  return r;
}

/// کلمه‌های روایی (گذشته + ضمیرهای غایب) به چند زبان
const Set<String> _kNarrPast = {
  // en
  'was', 'were', 'had', 'said', 'asked', 'replied', 'went', 'came', 'saw',
  'felt', 'looked', 'walked', 'smiled', 'thought', 'knew', 'took', 'began',
  'decided', 'opened', 'turned', 'heard', 'told', 'found', 'wanted', 'ran',
  'suddenly', 'once',
  // es
  'era', 'fue', 'dijo', 'había', 'estaba', 'preguntó', 'miró', 'pensó',
  // de
  'war', 'waren', 'sagte', 'ging', 'kam', 'hatte', 'sah', 'fragte', 'dachte',
  // fr
  'était', 'étaient', 'dit', 'avait', 'alla', 'regarda', 'pensa', 'demanda',
  // fa
  'گفت', 'رفت', 'دید', 'بود', 'شد', 'آمد', 'کرد', 'پرسید', 'گرفت', 'خندید',
  // ar
  'قال', 'قالت', 'كان', 'كانت', 'ذهب', 'ذهبت', 'رأى', 'سأل', 'جاء',
};

const Set<String> _kNarrPerson = {
  'he', 'she', 'his', 'her', 'him', 'they', 'their', 'them',
  'él', 'ella', 'er', 'sie', 'il', 'elle', 'ils', 'elles',
  'او', 'آنها', 'هو', 'هي',
};

bool _computeStoryLike(String text) {
  final sample = text.length > 6000 ? text.substring(0, 6000) : text;
  // لینک = متنِ خبری/مقاله، نه داستان
  if (RegExp(r'https?://|www\.', caseSensitive: false).hasMatch(sample)) {
    return false;
  }
  final lines = sample.split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return false;
  // فهرست‌ها (• / - / 1.) داستان نیستند
  final bullet = RegExp(r'^\s*([-•*▪●]|\d+[.)])\s');
  final listy = lines.where((l) => bullet.hasMatch(l)).length;
  if (listy / lines.length > 0.3) return false;

  final tokens = [
    for (final m in RegExp(r'[\p{L}\u200c]+', unicode: true)
        .allMatches(sample.toLowerCase()))
      m.group(0)!
  ];
  if (tokens.length < 40) return false;
  final sentences = RegExp(r'[.!?؟…]+').allMatches(sample).length;
  if (sentences < 4) return false;

  var past = 0, person = 0;
  for (final t in tokens) {
    if (_kNarrPast.contains(t)) {
      past++;
    } else if (_kNarrPerson.contains(t)) {
      person++;
    }
  }
  final n = tokens.length;
  return past / n >= 0.035 && (past + person) / n >= 0.07;
}

final Map<String, (String, int, String)> _cache = {};

String storyCardKey(SavedStory s) {
  if (s.topic.isNotEmpty) return s.topic;
  final src = _sourceKey(s);
  if (src != null) return src;
  final genre = 'g:${s.contentType}';
  if (_kSourceAndGenreCards.containsKey(genre)) return genre;
  // تشخیصِ متنی کمی سنگین است → تا وقتی متن/ترجمه عوض نشده از کش
  final sig = Object.hash(s.text, s.title, s.translations['en']?.length,
      s.translations['fa']?.length);
  final hit = _cache[s.id];
  if (hit != null && hit.$2 == sig) return hit.$3;
  final key = _detectTopic(s);
  _cache[s.id] = (s.id, sig, key);
  return key;
}

String? _sourceKey(SavedStory s) {
  if (s.contentType == 'youtube') {
    final m = RegExp(r'https?://([^/\s]+)', caseSensitive: false)
        .firstMatch(s.text);
    final host = (m?.group(1) ?? '').toLowerCase();
    if (host.contains('instagram.')) return 'src:instagram';
    if (host.contains('youtube.') || host.contains('youtu.be')) {
      return 'src:youtube';
    }
    return 'src:video';
  }
  if (s.source == 'pdf') return 'src:pdf';
  if (s.source == 'photo') return 'src:photo';
  // داستان‌های قدیمی: عکسِ صفحه فقط از PDF ذخیره می‌شد
  if (s.images.isNotEmpty) return 'src:pdf';
  return null;
}

const Map<String, List<String>> _kFaWords = {
  'health': ['بیمار', 'دکتر', 'پزشک', 'دارو', 'درمان', 'سلامت', 'درد', 'بیمارستان', 'ورزشکار', 'رژیم', 'خواب'],
  'family': ['خانواده', 'مادر', 'پدر', 'خواهر', 'برادر', 'فرزند', 'همسر', 'ازدواج', 'مادربزرگ', 'پدربزرگ', 'دوستی'],
  'food': ['غذا', 'آشپز', 'رستوران', 'صبحانه', 'ناهار', 'شام', 'میوه', 'نوشیدنی', 'قهوه', 'آشپزخانه'],
  'travel': ['سفر', 'فرودگاه', 'هواپیما', 'قطار', 'هتل', 'بلیت', 'گردشگر', 'چمدان', 'مقصد', 'ایستگاه'],
  'work': ['شغل', 'اداره', 'شرکت', 'رئیس', 'همکار', 'حقوق', 'پول', 'بانک', 'استخدام', 'مصاحبه'],
  'school': ['مدرسه', 'دانشگاه', 'معلم', 'استاد', 'دانش‌آموز', 'دانشجو', 'امتحان', 'کلاس', 'درس', 'تحصیل'],
  'home': ['آپارتمان', 'اتاق', 'مبل', 'همسایه', 'نظافت', 'اجاره'],
  'shopping': ['خرید', 'فروشگاه', 'بازار', 'قیمت', 'لباس', 'کفش', 'مغازه', 'تخفیف'],
  'nature': ['طبیعت', 'جنگل', 'دریا', 'کوه', 'رودخانه', 'باران', 'برف', 'درخت', 'حیوان', 'گیاه'],
  'tech': ['رایانه', 'کامپیوتر', 'اینترنت', 'گوشی', 'نرم‌افزار', 'ربات', 'فناوری', 'هوش مصنوعی'],
  'leisure': ['فوتبال', 'ورزش', 'موسیقی', 'فیلم', 'سینما', 'مسابقه', 'نقاشی', 'تعطیلات'],
  'feelings': ['احساس', 'غمگین', 'خوشحال', 'ترس', 'عصبانی', 'تنهایی', 'اضطراب', 'امید'],
  'society': ['قانون', 'دادگاه', 'پلیس', 'دولت', 'جامعه', 'انتخابات', 'جرم', 'وکیل'],
};

String? _enTopic(String w) {
  for (final c in [
    w,
    if (w.endsWith('s')) w.substring(0, w.length - 1),
    if (w.endsWith('es')) w.substring(0, w.length - 2),
    if (w.endsWith('ed')) w.substring(0, w.length - 2),
    if (w.endsWith('ing')) w.substring(0, w.length - 3),
  ]) {
    final t = kDictKeywordTopic[c];
    if (t != null) return t;
  }
  return null;
}

String _detectTopic(SavedStory s) {
  String cut(String t) => t.length > 8000 ? t.substring(0, 8000) : t;
  final en = StringBuffer();
  final fa = StringBuffer();
  if (s.langCode == 'en') en.write('${cut(s.text)} ');
  if (s.langCode == 'fa') fa.write('${cut(s.text)} ');
  en.write(cut((s.translations['en'] ?? const []).join(' ')));
  fa.write(cut((s.translations['fa'] ?? const []).join(' ')));

  return detectTopicFromText(
    strong: '${s.title} ${s.words.join(' ')}',
    en: en.toString(),
    fa: '${s.title} $fa',
  );
}

/// موضوعِ یک متن از روی کلمه‌ها. [strong] (عنوان، حرف‌های خودِ کاربر) سه برابر وزن دارد.
String detectTopicFromText(
    {required String strong, required String en, required String fa}) {
  // هر کلمه‌ی متمایز یک امتیاز
  final score = <String, int>{};
  void add(String? t, int n) {
    if (t != null && t != 'other' && kStoryTopicCards.containsKey(t)) {
      score[t] = (score[t] ?? 0) + n;
    }
  }

  Iterable<String> tokens(String t) =>
      t.toLowerCase().split(RegExp(r"[^a-z']+")).where((w) => w.length > 2);
  final heavy = tokens(strong).toSet();
  for (final w in heavy) {
    add(_enTopic(w), 3);
  }
  for (final w in tokens(en).toSet().difference(heavy)) {
    add(_enTopic(w), 1);
  }
  for (final e in _kFaWords.entries) {
    for (final w in e.value) {
      if (fa.contains(w)) add(e.key, 2);
    }
  }

  var best = 'other';
  var top = 2; // حداقل ۳ امتیاز لازم است
  for (final e in score.entries) {
    // «خانه» در تقریباً هر متنی هست → وزنِ کمتر
    final v = e.key == 'home' ? (e.value * 2) ~/ 3 : e.value;
    if (v > top) {
      top = v;
      best = e.key;
    }
  }
  return best;
}
