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
  // 🧸 Preschool ▸ A1
  'how is the weather today?': 'pre_weather',
  'please, thank you and sorry': 'pre_please',
  'hello and goodbye': 'pre_hello',
  'name and age': 'pre_name_age',
  'introducing yourself': 'pre_intro',
  'asking permission: can i ...?': 'pre_permission',
  'my morning': 'pre_morning',
  'my house and rooms': 'pre_house',
  'my family': 'pre_family',
  'snack time': 'pre_snack',
  'getting dressed': 'pre_dressed',
  'washing hands and brushing teeth': 'pre_wash',
  'where is it?': 'pre_where',
  'what is this?': 'pre_what',
  'colors and numbers': 'pre_colors',
  'days of the week': 'pre_days',
  'my birthday': 'pre_birthday',
  'park and zoo': 'pre_park_zoo',
  'toys and playing in the yard': 'pre_toys_yard',
  'animals i know': 'pre_animals',
  'asking for water, food or help': 'pre_water_help',
  'my body hurts / at the doctor': 'pre_doctor',
  'how do you feel?': 'pre_feelings',
  'bedtime': 'pre_bedtime',
  'at the supermarket': 'pre_supermarket',
  "i want / i don't want": 'pre_want',
  'people who help us': 'pre_helpers',
  'making friends': 'pre_friends',
  'at the beach': 'pre_beach',
  'tidy-up time': 'pre_tidy',
  'seasons and clothes': 'pre_seasons',
  'big and small': 'pre_big_small',
  'on the farm': 'pre_farm',
  'my five senses': 'pre_senses',
  'my pet': 'pre_pet',
  'fruits and vegetables': 'pre_fruits',
  'simon says': 'pre_simon',
  'what time is it?': 'pre_time',
  'street safety': 'pre_street',
  'cars, buses and trains': 'pre_vehicles',
  'shapes': 'pre_shapes',
  'songs and rhymes': 'pre_songs',
  'books and stories': 'pre_books',
  'sports': 'pre_sports',
  // 🎓 Lower Secondary ▸ B1
  'planning a trip': 'ls_trip',
  'health and recovery': 'ls_health',
  'technology and online life': 'ls_tech',
  'our community and our planet': 'ls_planet',
  'achieving goals and improving yourself': 'ls_goals',
  'culture, traditions and community life': 'ls_culture',
  'journeys and holiday accommodation': 'ls_journeys',
  'renting a flat or room': 'ls_rent',
  'at the airport: problems and delays': 'ls_airport',
  'returning an item and making a complaint': 'ls_return',
  'sports, fitness and healthy habits': 'ls_sports',
  'food, cooking and eating habits': 'ls_food',
  'movies, music and books': 'ls_media',
  'starting a new job': 'ls_new_job',
  'fixing tech problems': 'ls_fix_tech',
  'telling a story: an unexpected event': 'ls_story',
  'relationships and feelings': 'ls_relationships',
  'plans, suggestions and solutions': 'ls_plans',
  'personality and character traits': 'ls_personality',
  'part-time jobs and interviews': 'ls_parttime',
  'idioms and everyday expressions': 'ls_idioms',
  'accidents and opportunities': 'ls_accidents',
  'longer conversations: giving opinions': 'ls_lc_opinions',
  'phrasal verbs in daily life': 'ls_pv_daily',
  'what was happening at the time': 'ls_happening',
  'banking and everyday money': 'ls_bank',
  'talking about the news': 'ls_news',
  'giving and following instructions': 'ls_instructions',
  'choosing between options': 'ls_choose',
  'joining a running club': 'ls_running',
  'joining a band': 'ls_band',
  'phrasal verbs: home and school': 'ls_pv_school',
  'phrasal verbs: going out and travel': 'ls_pv_travel',
  'idioms: study, work and money': 'ls_idm_money',
  'idioms: feelings and friendship': 'ls_idm_feelings',
  'longer conversations: problems and decisions': 'ls_lc_problems',
  'longer conversations: sharing experiences': 'ls_lc_sharing',
  'emergencies and lost items': 'ls_emergency',
  'winter driving and road safety': 'ls_winter_driving',
  'memories and past habits': 'ls_memories',
  'school life and studies': 'ls_school_life',
  // 🎓 Upper Secondary ▸ B2
  'settling into a new country': 'us_settling',
  'global issues and debates': 'us_global',
  'media, social networks and critical thinking': 'us_media',
  'big-city life: pros and cons': 'us_bigcity',
  'ai and the future of work': 'us_ai',
  'work and everyday responsibilities abroad': 'us_work_abroad',
  'migration, culture and identity': 'us_migration',
  'news and current events analysis': 'us_news',
  'business negotiations': 'us_business',
  'economic and social issues': 'us_economy',
  'presenting and defending an idea': 'us_presenting',
  'environmental policy and the green economy': 'us_environment',
  'advanced collocations for discussion and writing': 'us_collocations',
  'idioms for opinions, work and challenges': 'us_idioms',
  'phrasal verbs for work, ideas and problems': 'us_pv_work',
  'exams, revision and study skills': 'us_exams',
  'university applications and careers': 'us_university',
  'science lessons and lab work': 'us_science',
  'maths, data and graphs': 'us_maths',
  'literature, history and academic writing': 'us_literature',
  'presentations, seminars and english exams': 'us_seminar',
  'work and study (ielts style)': 'us_ielts_work',
  'technology and the environment (ielts style)': 'us_ielts_tech',
  'health and lifestyle (ielts style)': 'us_ielts_health',
  'free time and media (ielts style)': 'us_ielts_media',
  'people and community (ielts style)': 'us_ielts_people',
  'third conditional and regrets': 'us_g_third_cond',
  'wishes and hypothesising': 'us_g_wishes',
  'reported speech and reporting verbs': 'us_g_reported',
  'inversion and emphasis': 'us_g_inversion',
  'modal perfects: speculating about the past': 'us_g_modal_perf',
  'future perfect and planning ahead': 'us_g_fut_perf',
  'relative and participle clauses': 'us_g_relative',
  'getting services done: have something done': 'us_g_have_done',
  'agreeing and disagreeing politely': 'us_agree',
  'summarising and paraphrasing': 'us_summarise',
  'persuading and convincing': 'us_persuade',
  'formal complaints and formal emails': 'us_complaint',
  'eating out and dietary needs': 'us_eating_out',
  'emergencies and lost property': 'us_emergency',
  'travel planning and problems': 'us_travel_plan',
  'everyday banking and money': 'us_banking',
  'driving in winter and icy roads': 'us_icy_roads',
  'road accidents, insurance and the garage': 'us_accidents',
  'neighbours, noise and everyday disputes': 'us_neighbours',
  'changing plans and making arrangements': 'us_arrangements',
  'online shopping, deliveries and refunds': 'us_online_shop',
  "doctor's visits and pharmacy advice": 'us_doctor',
  'friendships, misunderstandings and making up': 'us_friendship',
  'recording and performing': 'us_recording',
  'weighing up options and trade-offs': 'us_tradeoffs',
  'meetings, deadlines and teamwork': 'us_meetings',
  'training, injury and recovery': 'us_training',
  'online privacy and scams': 'us_privacy',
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
final RegExp _trailingLatin = RegExp(r'\s*\([A-Za-z][^)]*\)\s*$');

/// تصویرِ کارتِ یک موضوعِ مکالمه؛ null = تصویری ندارد.
String? topicImageFor(String topic) {
  final t = topic.trim();
  final en = t.toLowerCase().replaceFirst(_trailingFa, '').trim();
  final hit = _kConvImages[en];
  if (hit != null) return _a(hit);
  // «طبیعت (Nature)» ← بخشِ لاتینِ آخرِ پرانتز حذف می‌شود تا نامِ فارسی تطبیق بخورد
  final fa = t.replaceFirst(_trailingLatin, '').trim();
  if (RegExp(r'[\u0600-\u06FF]').hasMatch(fa) &&
      !RegExp(r'[A-Za-z]').hasMatch(fa)) {
    for (final e in _kFaImages) {
      if (fa.contains(e.$1)) return _a(e.$2);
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
