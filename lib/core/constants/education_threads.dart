/// 🧵 رشته‌های داستانیِ مکالمه‌های Education stage.
///
/// موضوع‌هایی که به یک «رشته» تعلق دارند، در مقطع‌های مختلف یک داستانِ پیوسته را می‌گویند
/// (همان شخصیت‌ها؛ سناریوی شماره‌ی k در هر مقطع ادامه‌ی سناریوی شماره‌ی k در مقطعِ قبلی است
/// و سطحِ زبان بالاتر می‌رود). هر مقطع تنهایی هم کامل و معنادار است.
/// وقتی کاربر چند مقطع را با هم انتخاب کند، موضوع‌های یک رشته کنارِ هم و به ترتیبِ
/// A1 → C1 چیده می‌شوند. موضوع‌هایی که اینجا نیستند مثل قبل چیده می‌شوند.
class EducationThreads {
  EducationThreads._();

  static const Map<String, String> _byTopic = {
    // 💷 پول: Emma از خریدِ ساده تا حساب بانکی
    'p-a1-at-the-supermarket': 'money',
    'p-a2-money-and-prices': 'money',
    'p-b1-banking-and-everyday-money': 'money',
    'p-b2-everyday-banking-and-money': 'money',
    'p-c1-opening-a-bank-account-and-managing-money': 'money',
    // ⚖️ مقایسه: Emma و Tom
    'p-a1-big-and-small': 'compare',
    'p-a2-comparing-things': 'compare',
  };

  /// نامِ رشته‌ی یک موضوع؛ null = موضوعِ مستقل
  static String? of(String topicId) => _byTopic[topicId];
}
