import 'package:flutter/material.dart';

/// 🖼 تصویرِ اختصاصیِ کارت‌های موضوعی (جایگزینِ آیکون).
/// اگر برای موضوعی تصویر نباشد null برمی‌گردد و همان آیکونِ قبلی نشان داده می‌شود.
const String _p = 'assets/icons/topic_';

String _a(String slug) => '$_p$slug.png';

/// نامِ دقیقِ موضوع‌های مکالمه (به حروفِ کوچک) → تصویر
const Map<String, String> _kConvImages = {
  'greetings and small talk': 'greetings',
  'introducing people': 'introducing',
  'visiting an old friend': 'old_friend',
  'getting acquainted (personal questions)': 'acquainted',
  'invitations': 'invitations',
  'saying goodbye': 'goodbye',
  'politeness and compliments': 'politeness',
  'home and travel (ielts style)': 'home_travel',
  'accepting or refusing an invitation': 'accept_refuse',
  'telephone conversation': 'telephone',
  'transportation': 'transport',
  'gas station and auto repair': 'gas',
  'weather and seasons': 'weather',
  'at a restaurant / café': 'restaurant',
  'shopping (clothes and general)': 'shopping',
  'at a hotel': 'hotel',
  "health and doctor's visit": 'health_doctor',
  'asking for directions / landmarks': 'directions',
  'plans and free time (hobbies)': 'plans_leisure',
  'work and workplace': 'work',
  'time and appointments': 'time_appt',
  'expressing opinions and feelings': 'opinions',
  'asking for help and clarification': 'help',
  'travel and experiences': 'travel_exp',
  'apologies and forgiveness': 'apologies',
  'family and cultural questions': 'family_culture',
  'sports and fitness': 'sports',
  'technology and communication': 'tech_comm',
  'holidays and celebrations': 'holidays',
  'pets and animals': 'pets_animals',
  'learning a language': 'language',
  'emergency situations': 'emergency',
  'city attractions and sightseeing': 'city_attractions',
  'schools and education': 'school',
  'money and expenses': 'money',
  'books and reading': 'books',
  'environment and nature': 'environment',
  'cooking and recipes': 'cooking',
  'movies and tv series': 'movies',
  'music': 'music',
  'banking and financial services': 'bank',
  'post office and mail': 'post',
  'neighbors and community': 'neighbors',
  'future plans and dreams': 'future',
  'memories and past experiences': 'memories',
  // 🏫 Primary School ▸ A2 / B1
  'asking the way': 'p_way',
  'ordering food at a restaurant': 'p_order',
  'shopping at a store': 'p_store',
  'talking about the weather': 'p_weather',
  'how is the weather today?': 'p_weather',
  'my daily routine': 'p_routine',
  'booking a hotel room': 'p_hotel',
  'at the pharmacy': 'p_pharmacy',
  'buying clothes': 'p_clothes',
  'talking about hobbies': 'p_hobbies',
  'plans for tomorrow': 'p_tomorrow',
  'what i did last weekend': 'p_weekend',
  'asking the time and date': 'p_time',
  'a visit to the doctor': 'p_doctor',
  'making plans with friends': 'p_friends_plans',
  'phone calls and messages': 'p_phone',
  'describing people': 'p_people',
  'my home and neighborhood': 'p_home',
  'taking public transport': 'p_transit',
  'asking for help in english': 'p_help',
  'comparing things': 'p_compare',
  'talking about jobs': 'p_jobs',
  'money and prices': 'p_money',
  'birthdays and celebrations': 'p_birthday',
  'texts and short emails': 'p_texts',
  'using a computer and the internet': 'p_computer',
  'getting lost and emergencies': 'p_lost',
  'at the post office': 'p_post',
  'my first weekend job': 'p_weekend_job',
  'learning the guitar': 'p_guitar',
  'winter roads and snow fun': 'p_snow',
  'snow day': 'p_snow',
  'winter weather and snow days': 'p_snow',
  'at school': 'p_school',
  'my first phone': 'p_first_phone',
  'learning to swim': 'p_swim',
  'at the school library': 'p_library',
  'homework help': 'p_homework',
  'school subjects and timetable': 'p_timetable',
  'sports day': 'p_sports_day',
  'a school trip': 'p_trip',
  'playground games': 'p_playground',
  'what happened today?': 'p_today',
  'my best friend at school': 'p_best_friend',
};

/// موضوع‌های فارسیِ کوتاه (به ترتیبِ بررسی؛ «شامل بودن»)
const List<(String, String)> _kFaImages = [
  ('جنگ', 'war'),
  ('طبیعت', 'nature'),
  ('احساسات', 'feelings'),
  ('مذهب و سیاست', 'religion'),
  ('خرید', 'shopping_general'),
  ('علوم', 'science'),
  ('مسائل اجتماعی', 'social'),
  ('فناوری', 'tech'),
  ('سفر و گردشگری', 'travel'),
  ('غذا و آشپزی', 'food'),
  ('شغل', 'job'),
  ('شخصیت', 'personality'),
  ('بدن انسان', 'body'),
  ('کسب و کار', 'business'),
  ('لباس و مد', 'fashion'),
  ('جرم و قانون', 'law'),
  ('فرهنگ', 'culture'),
  ('آموزش و تحصیل', 'education'),
  ('رسانه', 'media'),
  ('حیوانات', 'animals'),
  ('خانه', 'home'),
];

final RegExp _trailingFa = RegExp(r'\s*\([^)]*[\u0600-\u06FF][^)]*\)\s*$');

/// تصویرِ کارتِ یک موضوعِ مکالمه؛ null = تصویری ندارد.
String? topicImageFor(String topic) {
  final t = topic.trim();
  final en = t.toLowerCase().replaceFirst(_trailingFa, '').trim();
  final hit = _kConvImages[en];
  if (hit != null) return _a(hit);
  if (RegExp(r'[\u0600-\u06FF]').hasMatch(t) &&
      !RegExp(r'[A-Za-z]').hasMatch(t)) {
    for (final e in _kFaImages) {
      if (t.contains(e.$1)) return _a(e.$2);
    }
  }
  return null;
}

/// تصویرِ کارت‌های «ذخیره‌شده‌ها»ی داستان (کلیدِ کارت)؛ null = تصویری ندارد.
String? storyTopicImageFor(String key) {
  const m = {
    'health': 'story_health',
    'family': 'story_family',
    'food': 'food',
    'travel': 'story_travel',
    'work': 'story_work',
    'school': 'education',
    'home': 'home',
    'shopping': 'shopping_general',
    'nature': 'nature',
    'tech': 'tech',
    'leisure': 'leisure',
    'feelings': 'feelings',
    'society': 'social',
    'other': 'story_other',
    'src:pdf': 'src_pdf',
    'src:photo': 'src_photo',
    'src:youtube': 'src_youtube',
    'src:instagram': 'src_instagram',
    'src:video': 'src_video',
    'g:news': 'news',
    'g:psychology': 'psychology',
    'g:children': 'story_children',
    'g:funny': 'story_funny',
    'g:mystery': 'story_mystery',
    'g:crime': 'story_crime',
    'g:scientific': 'science',
    'g:metaphysical': 'story_metaphysical',
  };
  final s = m[key];
  return s == null ? null : _a(s);
}

/// تصویرِ کارت‌های گرامر: کلیدِ موضوع (have, be, …) یا کدِ زبان (en, fa, …)
String? grammarTopicImageFor(String key) {
  const topics = {
    'intro': 'g_intro',
    'have': 'g_have',
    'be': 'g_be',
    'do': 'g_do',
    'future': 'g_future',
    'modal': 'g_modal',
    'conditional': 'g_conditional',
    'usedto': 'g_usedto',
    'passive': 'g_passive',
    'perfect': 'g_perfect',
    'past': 'g_past',
    'continuous': 'g_continuous',
    'subjunctive': 'g_subjunctive',
    'serestar': 'g_serestar',
    'porpara': 'g_porpara',
    'case': 'g_case',
    'article': 'g_article',
    'preposition': 'g_preposition',
    'pronoun': 'g_pronoun',
    'comparison': 'g_comparison',
    'question': 'g_question',
    'correction': 'g_correction',
    'vocab': 'g_vocab',
    'other': 'g_general',
  };
  const langs = {
    'en', 'es', 'de', 'fr', 'fa', 'it', 'ar', 'tr', //
    'ru', 'hi', 'zh', 'ja', 'ko', 'ckb', 'pt', 'da',
  };
  final t = topics[key];
  if (t != null) return _a(t);
  if (langs.contains(key)) return _a('lang_$key');
  return null;
}

/// ویجتِ تصویرِ موضوع (بدونِ دایره‌ی پس‌زمینه). اگر فایل نبود آیکونِ جایگزین.
class TopicImage extends StatelessWidget {
  final String asset;
  final double size;
  final IconData fallbackIcon;
  final Color fallbackColor;
  const TopicImage({
    super.key,
    required this.asset,
    required this.size,
    required this.fallbackIcon,
    required this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        cacheWidth: (size * 3).round(),
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) =>
            Icon(fallbackIcon, size: size * 0.5, color: fallbackColor),
      ),
    );
  }
}
