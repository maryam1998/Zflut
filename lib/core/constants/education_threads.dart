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
    'p-c2-managing-money-and-big-financial-decisions': 'money',
    // ⚖️ مقایسه: Emma و Tom
    'p-a1-big-and-small': 'compare',
    'p-a2-comparing-things': 'compare',
    'p-b1-choosing-between-options': 'compare',
    'p-b2-weighing-up-options-and-trade-offs': 'compare',
    'p-c1-evaluating-alternatives-and-making-decisions': 'compare',
    'p-c2-comparing-perspectives-and-making-the-call': 'compare',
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
    // 🚨 اضطراری: Mia از ایمنیِ خیابان تا مسئولیت‌پذیریِ بحران
    'p-a1-street-safety': 'emergencies',
    'p-a2-getting-lost-and-emergencies': 'emergencies',
    'p-b1-emergencies-and-lost-items': 'emergencies',
    'p-b2-emergencies-and-lost-property': 'emergencies',
    'p-c1-emergencies-and-police-reports': 'emergencies',
    'p-c2-crisis-response-and-accountability': 'emergencies',
    // 🍽️ غذا: Ella از ناهارِ مدرسه تا رستورانِ خودش
    'p-a1-lunch-at-school': 'food',
    'p-a2-ordering-food-at-a-restaurant': 'food',
    'p-b1-food-cooking-and-eating-habits': 'food',
    'p-b2-eating-out-and-dietary-needs': 'food',
    'p-c1-cooking-in-a-shared-kitchen': 'food',
    'p-c2-running-a-small-restaurant': 'food',
    // 🎓 تحصیل: Jay از کلاسِ اول تا پژوهشِ دکتری
    'p-a1-in-the-classroom': 'school',
    'p-a2-at-school': 'school',
    'p-b1-school-life-and-studies': 'school',
    'p-b2-exams-revision-and-study-skills': 'school',
    'p-c1-group-project-at-university': 'school',
    'p-c2-collaborating-on-research-and-defending-findings': 'school',
    // 🎸 موسیقی: Zoe از طبلِ کودکی تا زندگیِ هنری
    'p-a1-music-at-home': 'music',
    'p-a2-learning-the-guitar': 'music',
    'p-b1-joining-a-band': 'music',
    'p-b2-recording-and-performing': 'music',
    'p-c1-managing-a-band-and-a-career': 'music',
    'p-c2-music-craft-and-a-creative-career': 'music',
    // 💼 کار: Ben از شغلِ پدر و مادر تا رهبریِ تیم
    'p-a1-mum-and-dad-at-work': 'work',
    'p-a2-my-first-weekend-job': 'work',
    'p-b1-starting-a-new-job': 'work',
    'p-b2-meetings-deadlines-and-teamwork': 'work',
    'p-c1-promotion-pay-and-work-life-balance': 'work',
    'p-c2-leading-a-team-through-change': 'work',
    // 🏃 ورزش: Kai از بازیِ حیاط تا مربی‌گری و پایانِ دوران قهرمانی
    'p-a1-lets-play-outside': 'sport',
    'p-a2-learning-to-swim': 'sport',
    'p-b1-joining-a-running-club': 'sport',
    'p-b2-training-injury-and-recovery': 'sport',
    'p-c1-competing-and-finding-sponsors': 'sport',
    'p-c2-coaching-ethics-and-life-after-sport': 'sport',
    // 📱 فناوری: Priya از تبلتِ کودکی تا اخلاقِ دیجیتال
    'p-a1-my-tablet-and-games': 'tech',
    'p-a2-my-first-phone': 'tech',
    'p-b1-fixing-tech-problems': 'tech',
    'p-b2-online-privacy-and-scams': 'tech',
    'p-c1-launching-an-app-startup': 'tech',
    'p-c2-technology-trust-and-digital-rights': 'tech',
  };

  /// نامِ رشته‌ی یک موضوع؛ null = موضوعِ مستقل
  static String? of(String topicId) => _byTopic[topicId];
}
