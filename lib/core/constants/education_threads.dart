/// 🧵 رشته‌های داستانیِ مکالمه‌های Education stage.
///
/// موضوع‌هایی که به یک «رشته» تعلق دارند، در مقطع‌های مختلف یک داستانِ پیوسته را می‌گویند
/// (همان شخصیت‌ها؛ سناریوی شماره‌ی k در هر مقطع ادامه‌ی سناریوی شماره‌ی k در مقطعِ قبلی است
/// و سطحِ زبان بالاتر می‌رود). هر مقطع تنهایی هم کامل و معنادار است.
/// وقتی کاربر چند مقطع را با هم انتخاب کند، موضوع‌های یک رشته کنارِ هم و به ترتیبِ
/// A1 → C2 چیده می‌شوند. موضوع‌هایی که اینجا نیستند مثل قبل چیده می‌شوند.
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
    // 🩺 سلامت: Leo از سرماخوردگیِ کودکی تا تصمیم‌های درمانی
    'p-a1-my-body-hurts': 'health',
    'p-a2-a-visit-to-the-doctor': 'health',
    'p-b1-health-and-recovery': 'health',
    'p-b2-doctor-visits-and-pharmacy-advice': 'health',
    'p-c1-seeing-a-gp-and-describing-symptoms': 'health',
    'p-c2-specialist-referral-and-informed-decisions': 'health',
    // ✈️ سفر: Nora از قطارِ کودکی تا ادعای غرامت
    'p-a1-cars-buses-and-trains': 'travel',
    'p-a2-taking-public-transport': 'travel',
    'p-b1-planning-a-trip': 'travel',
    'p-b2-travel-planning-and-problems': 'travel',
    'p-c1-travelling-between-cities-and-airport-problems': 'travel',
    'p-c2-travel-disruption-rights-and-compensation': 'travel',
    // 🏠 خانه: Sam از اتاقِ کودکی تا خریدِ خانه
    'p-a1-my-house-and-rooms': 'housing',
    'p-a2-my-home-and-neighborhood': 'housing',
    'p-b1-renting-a-flat-or-room': 'housing',
    'p-b2-neighbours-noise-and-everyday-disputes': 'housing',
    'p-c1-renting-and-landlord-problems': 'housing',
    'p-c2-buying-a-home-and-settling-in': 'housing',
  };

  /// نامِ رشته‌ی یک موضوع؛ null = موضوعِ مستقل
  static String? of(String topicId) => _byTopic[topicId];
}
