import 'package:flutter/material.dart';

/// آیکون اختصاصی هر موضوع + رنگ
class TopicVisual {
  final IconData icon;
  final Color color;
  const TopicVisual(this.icon, this.color);
}

const _teal = Color(0xFF1B8578);
const _gold = Color(0xFFC99A2E);
const _purple = Color(0xFF7A5FA8);
const _rose = Color(0xFFB85A72);
const _blue = Color(0xFF3A7CA5);
const _green = Color(0xFF2E9E7B);
const _orange = Color(0xFFD9752E);
const _brown = Color(0xFF8B5E3C);

TopicVisual visualForTopic(String topic) {
  final t = topic.toLowerCase();

  // ❄️ مکالمه‌های هم‌موضوعِ زمستان/جاده (A1 → B2) و موضوع‌های روزمره‌ی B2
  if (t.contains('snow day')) return const TopicVisual(Icons.ac_unit_rounded, _blue);
  if (t.contains('winter roads and snow fun')) return const TopicVisual(Icons.snowing, _teal);
  if (t.contains('winter driving and road safety')) return const TopicVisual(Icons.directions_car_rounded, _orange);
  if (t.contains('driving in winter and icy roads')) return const TopicVisual(Icons.directions_car_filled_rounded, _teal);
  if (t.contains('road accidents, insurance and the garage')) return const TopicVisual(Icons.car_crash_rounded, _rose);
  if (t.contains('neighbours, noise and everyday disputes')) return const TopicVisual(Icons.volume_up_rounded, _brown);
  if (t.contains('changing plans and making arrangements')) return const TopicVisual(Icons.edit_calendar_rounded, _blue);
  if (t.contains('online shopping, deliveries and refunds')) return const TopicVisual(Icons.local_shipping_rounded, _orange);
  if (t.contains('visits and pharmacy advice')) return const TopicVisual(Icons.medication_rounded, _rose);
  if (t.contains('friendships, misunderstandings and making up')) return const TopicVisual(Icons.diversity_1_rounded, _purple);

  if (t.contains('winter storms and community resilience')) return const TopicVisual(Icons.thunderstorm_rounded, _blue);
  if (t.contains('mountain roads and the ethics of risk')) return const TopicVisual(Icons.landscape_rounded, _brown);
  if (t.contains('accident aftermath, liability and road safety')) return const TopicVisual(Icons.traffic_rounded, _rose);
  // ═══ Upper Secondary ▸ B2 (آیکونِ اختصاصیِ هر موضوع؛ قبل از قاعده‌های عمومی) ═══
  if (t.contains('exams, revision and study skills')) return const TopicVisual(Icons.fact_check_rounded, _purple);
  if (t.contains('university applications and careers')) return const TopicVisual(Icons.workspace_premium_rounded, _blue);
  if (t.contains('media, social networks and critical thinking')) return const TopicVisual(Icons.share_rounded, _rose);
  if (t.contains('global issues and debates')) return const TopicVisual(Icons.public_rounded, _teal);
  if (t.contains('science lessons and lab work')) return const TopicVisual(Icons.science_rounded, _green);
  if (t.contains('maths, data and graphs')) return const TopicVisual(Icons.bar_chart_rounded, _gold);
  if (t.contains('literature, history and academic writing')) return const TopicVisual(Icons.history_edu_rounded, _brown);
  if (t.contains('presentations, seminars and english exams')) return const TopicVisual(Icons.slideshow_rounded, _orange);
  if (t.contains('settling into a new country')) return const TopicVisual(Icons.flight_land_rounded, _blue);
  if (t.contains('work and everyday responsibilities abroad')) return const TopicVisual(Icons.business_center_rounded, _teal);
  if (t.contains('ai and the future of work')) return const TopicVisual(Icons.smart_toy_rounded, _purple);
  if (t.contains('big-city life')) return const TopicVisual(Icons.location_city_rounded, _blue);
  if (t.contains('business negotiations')) return const TopicVisual(Icons.handshake_rounded, _green);
  if (t.contains('news and current events analysis')) return const TopicVisual(Icons.newspaper_rounded, _rose);
  if (t.contains('migration, culture and identity')) return const TopicVisual(Icons.diversity_3_rounded, _orange);
  if (t.contains('environmental policy and the green economy')) return const TopicVisual(Icons.eco_rounded, _green);
  if (t.contains('presenting and defending an idea')) return const TopicVisual(Icons.campaign_rounded, _gold);
  if (t.contains('economic and social issues')) return const TopicVisual(Icons.show_chart_rounded, _teal);
  if (t.contains('phrasal verbs for work')) return const TopicVisual(Icons.sync_alt_rounded, _blue);
  if (t.contains('idioms for opinions')) return const TopicVisual(Icons.format_quote_rounded, _purple);
  if (t.contains('advanced collocations')) return const TopicVisual(Icons.link_rounded, _teal);
  if (t.contains('work and study (ielts')) return const TopicVisual(Icons.cast_for_education_rounded, _blue);
  if (t.contains('technology and the environment (ielts')) return const TopicVisual(Icons.eco_rounded, _green);
  if (t.contains('health and lifestyle (ielts')) return const TopicVisual(Icons.self_improvement_rounded, _rose);
  if (t.contains('free time and media (ielts')) return const TopicVisual(Icons.movie_rounded, _purple);
  if (t.contains('people and community (ielts')) return const TopicVisual(Icons.groups_rounded, _orange);
  if (t.contains('third conditional and regrets')) return const TopicVisual(Icons.replay_rounded, _brown);
  if (t.contains('wishes and hypothesising')) return const TopicVisual(Icons.auto_awesome_rounded, _gold);
  if (t.contains('reported speech and reporting verbs')) return const TopicVisual(Icons.speaker_notes_rounded, _blue);
  if (t.contains('inversion and emphasis')) return const TopicVisual(Icons.priority_high_rounded, _rose);
  if (t.contains('modal perfects')) return const TopicVisual(Icons.psychology_alt_rounded, _purple);
  if (t.contains('future perfect and planning ahead')) return const TopicVisual(Icons.event_available_rounded, _teal);
  if (t.contains('relative and participle clauses')) return const TopicVisual(Icons.account_tree_rounded, _green);
  if (t.contains('getting services done')) return const TopicVisual(Icons.handyman_rounded, _orange);
  if (t.contains('agreeing and disagreeing politely')) return const TopicVisual(Icons.thumbs_up_down_rounded, _teal);
  if (t.contains('summarising and paraphrasing')) return const TopicVisual(Icons.notes_rounded, _gold);
  if (t.contains('persuading and convincing')) return const TopicVisual(Icons.lightbulb_rounded, _orange);
  if (t.contains('formal complaints and formal emails')) return const TopicVisual(Icons.mark_email_unread_rounded, _rose);

  // 🎤 موضوع‌های «(IELTS style)» (قبل از قاعده‌های عمومی)
  if (t.contains('ielts')) return const TopicVisual(Icons.record_voice_over_rounded, _purple);

  // ═══ Primary School ▸ B2 (موضوع‌های زندگی روزمره) ═══
  if (t.contains('eating out and dietary')) return const TopicVisual(Icons.restaurant_menu_rounded, _orange);
  if (t.contains('emergencies and lost property')) return const TopicVisual(Icons.emergency_rounded, _rose);
  if (t.contains('travel planning and problems')) return const TopicVisual(Icons.luggage_rounded, _blue);
  if (t.contains('everyday banking and money')) return const TopicVisual(Icons.account_balance_wallet_rounded, _green);

  // ═══ Primary School ▸ C1 (موضوع‌های زندگی روزمره) ═══
  if (t.contains('renting and landlord')) return const TopicVisual(Icons.apartment_rounded, _teal);
  if (t.contains('emergencies and police')) return const TopicVisual(Icons.local_police_rounded, _rose);
  if (t.contains('dealing with authorities')) return const TopicVisual(Icons.account_balance_rounded, _blue);
  if (t.contains('hobbies, sport and fitness')) return const TopicVisual(Icons.fitness_center_rounded, _orange);
  if (t.contains('environment and sustainability')) return const TopicVisual(Icons.eco_rounded, _green);

  // ═══ Primary School ▸ A2 / B1 (پول، پست، اضطراری، فناوری) ═══
  if (t.contains('money and prices')) return const TopicVisual(Icons.payments_rounded, _green);
  if (t.contains('at the post office')) return const TopicVisual(Icons.local_post_office_rounded, _blue);
  if (t.contains('getting lost and emergencies')) return const TopicVisual(Icons.emergency_rounded, _rose);
  if (t.contains('using a computer and the internet')) return const TopicVisual(Icons.laptop_mac_rounded, _purple);
  if (t.contains('banking and everyday money')) return const TopicVisual(Icons.account_balance_rounded, _teal);
  if (t.contains('emergencies and lost items')) return const TopicVisual(Icons.emergency_rounded, _rose);

  // ═══ Postgraduate / Doctorate ▸ C2 ═══
  if (t.contains('doctoral supervision')) return const TopicVisual(Icons.school_rounded, _purple);
  if (t.contains('peer review and academic')) return const TopicVisual(Icons.rate_review_rounded, _blue);
  if (t.contains('debating ethics')) return const TopicVisual(Icons.balance_rounded, _brown);
  if (t.contains('negotiating contracts')) return const TopicVisual(Icons.gavel_rounded, _gold);
  if (t.contains('nuance, irony')) return const TopicVisual(Icons.psychology_alt_rounded, _rose);

  // ═══ Primary School ▸ A2 (قبل از قاعده‌های عمومیِ روزمره) ═══
  if (t.contains('my best friend at school')) return const TopicVisual(Icons.people_alt_rounded, _rose);
  if (t.contains('school subjects')) return const TopicVisual(Icons.calendar_view_week_rounded, _blue);
  if (t.contains('homework help')) return const TopicVisual(Icons.edit_note_rounded, _gold);
  if (t.contains('school library')) return const TopicVisual(Icons.local_library_rounded, _brown);
  if (t.contains('playground games')) return const TopicVisual(Icons.toys_rounded, _orange);
  if (t.contains('a school trip')) return const TopicVisual(Icons.directions_bus_rounded, _green);
  if (t.contains('sports day')) return const TopicVisual(Icons.emoji_events_rounded, _orange);
  if (t.contains('what happened today')) return const TopicVisual(Icons.chat_bubble_rounded, _teal);
  if (t.contains('shopping at a store')) return const TopicVisual(Icons.shopping_bag_rounded, _purple);
  if (t.contains('ordering food')) return const TopicVisual(Icons.restaurant_rounded, _orange);
  if (t.contains('asking the way')) return const TopicVisual(Icons.explore_rounded, _teal);
  if (t.contains('booking a hotel')) return const TopicVisual(Icons.hotel_rounded, _blue);
  if (t.contains('my daily routine')) return const TopicVisual(Icons.alarm_rounded, _gold);
  if (t.contains('talking about the weather')) return const TopicVisual(Icons.wb_sunny_rounded, _gold);
  if (t.contains('talking about hobbies')) return const TopicVisual(Icons.palette_rounded, _rose);
  if (t.contains('buying clothes')) return const TopicVisual(Icons.checkroom_rounded, _purple);
  if (t.contains('at the pharmacy')) return const TopicVisual(Icons.local_pharmacy_rounded, _green);
  if (t.contains('asking the time')) return const TopicVisual(Icons.schedule_rounded, _blue);

  if (t.contains('at school')) return const TopicVisual(Icons.school_rounded, _purple);
  if (t.contains('last weekend')) return const TopicVisual(Icons.history_rounded, _brown);
  if (t.contains('plans for tomorrow')) return const TopicVisual(Icons.event_rounded, _blue);
  if (t.contains('phone calls and messages')) return const TopicVisual(Icons.phone_in_talk_rounded, _teal);
  if (t.contains('making plans with friends')) return const TopicVisual(Icons.groups_rounded, _green);
  if (t.contains('visit to the doctor')) return const TopicVisual(Icons.medical_services_rounded, _rose);
  if (t.contains('public transport')) return const TopicVisual(Icons.directions_transit_rounded, _orange);
  if (t.contains('my home and neighborhood')) return const TopicVisual(Icons.home_rounded, _brown);
  if (t.contains('describing people')) return const TopicVisual(Icons.face_rounded, _purple);
  if (t.contains('talking about jobs')) return const TopicVisual(Icons.work_rounded, _blue);
  if (t.contains('comparing things')) return const TopicVisual(Icons.compare_arrows_rounded, _teal);
  if (t.contains('asking for help in english')) return const TopicVisual(Icons.translate_rounded, _gold);
  if (t.contains('texts and short emails')) return const TopicVisual(Icons.mail_rounded, _blue);
  if (t.contains('birthdays and celebrations')) return const TopicVisual(Icons.cake_rounded, _rose);

  // ═══ Lower Secondary ▸ B1 ═══
  if (t.contains('memories and past habits')) return const TopicVisual(Icons.history_edu_rounded, _brown);
  if (t.contains('what was happening at the time')) return const TopicVisual(Icons.hourglass_bottom_rounded, _gold);
  if (t.contains('returning an item')) return const TopicVisual(Icons.assignment_return_rounded, _rose);
  if (t.contains('at the airport')) return const TopicVisual(Icons.flight_takeoff_rounded, _blue);
  if (t.contains('renting a flat')) return const TopicVisual(Icons.apartment_rounded, _teal);
  if (t.contains('talking about the news')) return const TopicVisual(Icons.newspaper_rounded, _purple);
  if (t.contains('food, cooking')) return const TopicVisual(Icons.restaurant_menu_rounded, _orange);
  if (t.contains('sports, fitness')) return const TopicVisual(Icons.directions_run_rounded, _green);
  if (t.contains('movies, music and books')) return const TopicVisual(Icons.theaters_rounded, _purple);
  if (t.contains('giving and following instructions')) return const TopicVisual(Icons.checklist_rounded, _teal);
  if (t.contains('relationships and feelings')) return const TopicVisual(Icons.diversity_1_rounded, _rose);
  if (t.contains('unexpected event')) return const TopicVisual(Icons.bolt_rounded, _gold);
  if (t.contains('planning a trip')) return const TopicVisual(Icons.luggage_rounded, _blue);

  // ═══ Primary School ▸ A1 ═══
  if (t.contains('at the supermarket')) return const TopicVisual(Icons.shopping_cart_rounded, _orange);
  if (t.contains('lunch at school')) return const TopicVisual(Icons.lunch_dining_rounded, _green);
  if (t.contains('bedtime')) return const TopicVisual(Icons.bedtime_rounded, _purple);
  if (t.contains('on the school bus')) return const TopicVisual(Icons.directions_bus_rounded, _gold);
  if (t.contains('at the beach')) return const TopicVisual(Icons.beach_access_rounded, _blue);
  if (t.contains('making friends')) return const TopicVisual(Icons.people_alt_rounded, _rose);
  if (t.contains('people who help us')) return const TopicVisual(Icons.volunteer_activism_rounded, _teal);
  if (t.contains('big and small')) return const TopicVisual(Icons.swap_vert_rounded, _brown);
  if (t.contains('seasons and clothes')) return const TopicVisual(Icons.checkroom_rounded, _blue);
  if (t.contains('art time')) return const TopicVisual(Icons.brush_rounded, _rose);
  if (t.contains('tidy-up time')) return const TopicVisual(Icons.cleaning_services_rounded, _green);
  if (t.contains('my pet')) return const TopicVisual(Icons.pets_rounded, _brown);
  if (t.contains('my five senses')) return const TopicVisual(Icons.visibility_rounded, _purple);
  if (t.contains('on the farm')) return const TopicVisual(Icons.agriculture_rounded, _green);
  if (t.contains('what time is it')) return const TopicVisual(Icons.schedule_rounded, _gold);
  if (t.contains('simon says')) return const TopicVisual(Icons.sports_handball_rounded, _orange);
  if (t.contains('hello and goodbye')) return const TopicVisual(Icons.waving_hand_rounded, _teal);
  if (t.contains('in the classroom')) return const TopicVisual(Icons.school_rounded, _purple);
  if (t.contains('my body hurts')) return const TopicVisual(Icons.healing_rounded, _rose);
  if (t.contains('my house and rooms')) return const TopicVisual(Icons.house_rounded, _brown);
  if (t.contains('getting dressed')) return const TopicVisual(Icons.checkroom_rounded, _purple);
  if (t.contains('my morning')) return const TopicVisual(Icons.wb_twilight_rounded, _gold);
  if (t.contains('washing hands')) return const TopicVisual(Icons.clean_hands_rounded, _blue);
  if (t.contains('snack time')) return const TopicVisual(Icons.bakery_dining_rounded, _orange);
  if (t.contains('park and zoo')) return const TopicVisual(Icons.park_rounded, _green);
  if (t.contains('please, thank you')) return const TopicVisual(Icons.favorite_rounded, _rose);
  if (t.contains('days of the week')) return const TopicVisual(Icons.calendar_month_rounded, _teal);
  if (t.contains('toys and playing')) return const TopicVisual(Icons.toys_rounded, _orange);
  if (t.contains('weather today')) return const TopicVisual(Icons.wb_sunny_rounded, _gold);
  if (t.contains('introducing yourself')) return const TopicVisual(Icons.waving_hand_rounded, _teal);
  if (t.contains('name and age')) return const TopicVisual(Icons.badge_rounded, _blue);
  if (t.contains('my family')) return const TopicVisual(Icons.family_restroom_rounded, _purple);
  if (t.contains('what is this')) return const TopicVisual(Icons.help_outline_rounded, _gold);
  if (t.contains('colors and numbers')) return const TopicVisual(Icons.palette_rounded, _rose);
  if (t.contains('animals i know')) return const TopicVisual(Icons.pets_rounded, _brown);
  if (t.contains('how do you feel')) return const TopicVisual(Icons.mood_rounded, _rose);
  if (t.contains('water, food or help')) return const TopicVisual(Icons.local_drink_rounded, _blue);
  if (t.startsWith('i want')) return const TopicVisual(Icons.thumbs_up_down_rounded, _green);

  // ═══ روزمره ═══
  if (t.contains('greetings')) return const TopicVisual(Icons.waving_hand_rounded, _teal);
  if (t.contains('introducing people')) return const TopicVisual(Icons.person_add_alt_1_rounded, _purple);
  if (t.contains('visiting an old friend')) return const TopicVisual(Icons.cottage_rounded, _brown);
  if (t.contains('getting acquainted')) return const TopicVisual(Icons.person_search_rounded, _blue);
  if (t.contains('accepting or refusing')) return const TopicVisual(Icons.mark_email_read_rounded, _green);
  if (t.contains('invitations')) return const TopicVisual(Icons.mail_rounded, _gold);
  if (t.contains('saying goodbye')) return const TopicVisual(Icons.door_front_door_rounded, _rose);
  if (t.contains('telephone')) return const TopicVisual(Icons.call_rounded, _teal);
  if (t.contains('transportation')) return const TopicVisual(Icons.directions_bus_rounded, _orange);
  if (t.contains('gas station')) return const TopicVisual(Icons.local_gas_station_rounded, _rose);
  if (t.contains('weather')) return const TopicVisual(Icons.wb_sunny_rounded, _gold);
  if (t.contains('restaurant') || t.contains('café') || t.contains('cafe')) return const TopicVisual(Icons.restaurant_rounded, _orange);
  if (t.contains('shopping (clothes')) return const TopicVisual(Icons.checkroom_rounded, _purple);
  if (t.contains('at a hotel')) return const TopicVisual(Icons.hotel_rounded, _blue);
  if (t.contains('health and doctor')) return const TopicVisual(Icons.medical_services_rounded, _rose);
  if (t.contains('directions') || t.contains('landmarks')) return const TopicVisual(Icons.explore_rounded, _teal);
  if (t.contains('plans and free time') || t.contains('hobbies')) return const TopicVisual(Icons.event_available_rounded, _purple);
  if (t.contains('work and workplace')) return const TopicVisual(Icons.work_rounded, _blue);
  if (t.contains('time and appointments')) return const TopicVisual(Icons.schedule_rounded, _gold);
  if (t.contains('expressing opinions')) return const TopicVisual(Icons.emoji_emotions_rounded, _rose);
  if (t.contains('asking for help')) return const TopicVisual(Icons.help_rounded, _teal);
  if (t.contains('politeness and compliments')) return const TopicVisual(Icons.volunteer_activism_rounded, _rose);
  if (t.contains('travel and experiences')) return const TopicVisual(Icons.travel_explore_rounded, _blue);
  if (t.contains('apologies and forgiveness')) return const TopicVisual(Icons.handshake_rounded, _green);
  if (t.contains('family and cultural')) return const TopicVisual(Icons.family_restroom_rounded, _purple);
  if (t.contains('sports and fitness')) return const TopicVisual(Icons.fitness_center_rounded, _orange);
  if (t.contains('technology and communication')) return const TopicVisual(Icons.devices_other_rounded, _blue);
  if (t.contains('holidays and celebrations')) return const TopicVisual(Icons.celebration_rounded, _gold);
  if (t.contains('pets and animals')) return const TopicVisual(Icons.pets_rounded, _brown);
  if (t.contains('learning a language')) return const TopicVisual(Icons.translate_rounded, _teal);
  if (t.contains('emergency')) return const TopicVisual(Icons.emergency_rounded, _rose);
  if (t.contains('city attractions')) return const TopicVisual(Icons.location_city_rounded, _blue);
  if (t.contains('schools and education')) return const TopicVisual(Icons.school_rounded, _purple);
  if (t.contains('money and expenses')) return const TopicVisual(Icons.account_balance_wallet_rounded, _green);
  if (t.contains('books and reading')) return const TopicVisual(Icons.menu_book_rounded, _brown);
  if (t.contains('environment and nature')) return const TopicVisual(Icons.eco_rounded, _green);
  if (t.contains('cooking and recipes')) return const TopicVisual(Icons.restaurant_menu_rounded, _orange);
  if (t.contains('movies and tv')) return const TopicVisual(Icons.movie_rounded, _purple);
  if (t == 'music' || t.contains('|music|')) return const TopicVisual(Icons.music_note_rounded, _rose);
  if (t.contains('banking and financial')) return const TopicVisual(Icons.account_balance_rounded, _teal);
  if (t.contains('post office')) return const TopicVisual(Icons.local_post_office_rounded, _blue);
  if (t.contains('neighbors and community')) return const TopicVisual(Icons.diversity_3_rounded, _green);
  if (t.contains('future plans and dreams')) return const TopicVisual(Icons.rocket_launch_rounded, _purple);
  if (t.contains('memories and past')) return const TopicVisual(Icons.history_rounded, _brown);

  // ═══ فارسی ═══
  if (topic.contains('طبیعت')) return const TopicVisual(Icons.park_rounded, _green);
  if (topic.contains('احساسات')) return const TopicVisual(Icons.mood_rounded, _rose);
  if (topic.contains('مذهب و سیاست')) return const TopicVisual(Icons.how_to_vote_rounded, _purple);
  if (topic.contains('خرید')) return const TopicVisual(Icons.shopping_cart_rounded, _orange);
  if (topic.contains('علوم')) return const TopicVisual(Icons.science_rounded, _blue);
  if (topic.contains('مسائل اجتماعی')) return const TopicVisual(Icons.public_rounded, _teal);
  if (topic.contains('فناوری')) return const TopicVisual(Icons.memory_rounded, _purple);
  if (topic.contains('سفر و گردشگری')) return const TopicVisual(Icons.flight_takeoff_rounded, _blue);
  if (topic.contains('غذا و آشپزی')) return const TopicVisual(Icons.soup_kitchen_rounded, _orange);
  if (topic.contains('جنگ')) return const TopicVisual(Icons.shield_rounded, _brown);
  if (topic.contains('شغل')) return const TopicVisual(Icons.badge_rounded, _blue);
  if (topic.contains('شخصیت')) return const TopicVisual(Icons.fingerprint_rounded, _rose);
  if (topic.contains('بدن انسان')) return const TopicVisual(Icons.accessibility_new_rounded, _teal);
  if (topic.contains('کسب و کار')) return const TopicVisual(Icons.business_center_rounded, _green);
  if (topic.contains('لباس و مد')) return const TopicVisual(Icons.dry_cleaning_rounded, _purple);
  if (topic.contains('جرم و قانون')) return const TopicVisual(Icons.gavel_rounded, _brown);
  if (topic.contains('فرهنگ')) return const TopicVisual(Icons.theater_comedy_rounded, _rose);
  if (topic.contains('آموزش و تحصیل')) return const TopicVisual(Icons.school_rounded, _purple);
  if (topic.contains('رسانه')) return const TopicVisual(Icons.newspaper_rounded, _blue);
  if (topic.contains('حیوانات')) return const TopicVisual(Icons.pets_rounded, _brown);
  if (topic.contains('خانه')) return const TopicVisual(Icons.cottage_rounded, _orange);

  // 🧭 آیکون اختصاصیِ موضوع‌های Education stage (فقط وقتی قانونِ بالا چیزی پیدا نکرده؛ تطبیقِ دقیقِ نام)
  if (t == "asking permission: can i ...?") return const TopicVisual(Icons.pan_tool_rounded, _blue);
  if (t == "where is it?") return const TopicVisual(Icons.pin_drop_rounded, _rose);
  if (t == "my birthday") return const TopicVisual(Icons.cake_rounded, _rose);
  if (t == "fruits and vegetables") return const TopicVisual(Icons.eco_rounded, _green);
  if (t == "shapes") return const TopicVisual(Icons.category_rounded, _purple);
  if (t == "cars, buses and trains") return const TopicVisual(Icons.directions_bus_rounded, _orange);
  if (t == "street safety") return const TopicVisual(Icons.traffic_rounded, _rose);
  if (t == "sports") return const TopicVisual(Icons.sports_soccer_rounded, _green);
  if (t == "books and stories") return const TopicVisual(Icons.menu_book_rounded, _brown);
  if (t == "alphabet and sounds") return const TopicVisual(Icons.sort_by_alpha_rounded, _blue);
  if (t == "songs and rhymes") return const TopicVisual(Icons.queue_music_rounded, _purple);
  if (t == "talking on the phone") return const TopicVisual(Icons.phone_in_talk_rounded, _teal);
  if (t == "helping at home") return const TopicVisual(Icons.cleaning_services_rounded, _orange);
  if (t == "holidays and parties") return const TopicVisual(Icons.celebration_rounded, _gold);
  if (t == "music at home") return const TopicVisual(Icons.music_note_rounded, _rose);
  if (t == "mum and dad at work") return const TopicVisual(Icons.work_rounded, _blue);
  if (t == "let's play outside") return const TopicVisual(Icons.sports_soccer_rounded, _green);
  if (t == "my tablet and games") return const TopicVisual(Icons.tablet_android_rounded, _purple);
  if (t == "learning the guitar") return const TopicVisual(Icons.library_music_rounded, _rose);
  if (t == "my first weekend job") return const TopicVisual(Icons.work_rounded, _blue);
  if (t == "learning to swim") return const TopicVisual(Icons.pool_rounded, _teal);
  if (t == "my first phone") return const TopicVisual(Icons.phone_android_rounded, _purple);
  if (t == "school life and studies") return const TopicVisual(Icons.school_rounded, _purple);
  if (t == "technology and online life") return const TopicVisual(Icons.memory_rounded, _purple);
  if (t == "health and recovery") return const TopicVisual(Icons.healing_rounded, _green);
  if (t == "plans, suggestions and solutions") return const TopicVisual(Icons.lightbulb_rounded, _gold);
  if (t == "our community and our planet") return const TopicVisual(Icons.public_rounded, _teal);
  if (t == "part-time jobs and interviews") return const TopicVisual(Icons.badge_rounded, _blue);
  if (t == "personality and character traits") return const TopicVisual(Icons.fingerprint_rounded, _rose);
  if (t == "achieving goals and improving yourself") return const TopicVisual(Icons.trending_up_rounded, _green);
  if (t == "phrasal verbs in daily life") return const TopicVisual(Icons.sync_alt_rounded, _orange);
  if (t == "idioms and everyday expressions") return const TopicVisual(Icons.format_quote_rounded, _purple);
  if (t == "journeys and holiday accommodation") return const TopicVisual(Icons.hotel_rounded, _blue);
  if (t == "accidents and opportunities") return const TopicVisual(Icons.warning_amber_rounded, _orange);
  if (t == "culture, traditions and community life") return const TopicVisual(Icons.theater_comedy_rounded, _rose);
  if (t == "longer conversations: sharing experiences") return const TopicVisual(Icons.forum_rounded, _teal);
  if (t == "longer conversations: giving opinions") return const TopicVisual(Icons.record_voice_over_rounded, _blue);
  if (t == "longer conversations: problems and decisions") return const TopicVisual(Icons.alt_route_rounded, _orange);
  if (t == "phrasal verbs: home and school") return const TopicVisual(Icons.sync_alt_rounded, _green);
  if (t == "phrasal verbs: going out and travel") return const TopicVisual(Icons.sync_alt_rounded, _blue);
  if (t == "idioms: feelings and friendship") return const TopicVisual(Icons.format_quote_rounded, _rose);
  if (t == "idioms: study, work and money") return const TopicVisual(Icons.format_quote_rounded, _gold);
  if (t == "choosing between options") return const TopicVisual(Icons.compare_arrows_rounded, _blue);
  if (t == "joining a band") return const TopicVisual(Icons.library_music_rounded, _rose);
  if (t == "starting a new job") return const TopicVisual(Icons.work_rounded, _blue);
  if (t == "joining a running club") return const TopicVisual(Icons.directions_run_rounded, _green);
  if (t == "fixing tech problems") return const TopicVisual(Icons.build_rounded, _orange);
  if (t == "recording and performing") return const TopicVisual(Icons.mic_rounded, _rose);
  if (t == "weighing up options and trade-offs") return const TopicVisual(Icons.balance_rounded, _blue);
  if (t == "meetings, deadlines and teamwork") return const TopicVisual(Icons.groups_rounded, _teal);
  if (t == "training, injury and recovery") return const TopicVisual(Icons.fitness_center_rounded, _green);
  if (t == "online privacy and scams") return const TopicVisual(Icons.security_rounded, _rose);
  if (t == "academic and university presentations") return const TopicVisual(Icons.slideshow_rounded, _purple);
  if (t == "defending a thesis") return const TopicVisual(Icons.history_edu_rounded, _brown);
  if (t == "analysing and critiquing a paper") return const TopicVisual(Icons.article_rounded, _blue);
  if (t == "specialist interview") return const TopicVisual(Icons.person_search_rounded, _teal);
  if (t == "professional negotiation") return const TopicVisual(Icons.handshake_rounded, _green);
  if (t == "attending a conference") return const TopicVisual(Icons.groups_rounded, _purple);
  if (t == "presenting a research proposal") return const TopicVisual(Icons.science_rounded, _blue);
  if (t == "explaining a complex theory") return const TopicVisual(Icons.psychology_rounded, _purple);
  if (t == "discussing abstract concepts") return const TopicVisual(Icons.bubble_chart_rounded, _teal);
  if (t == "managing workplace disagreements") return const TopicVisual(Icons.diversity_3_rounded, _orange);
  if (t == "meeting with a supervisor") return const TopicVisual(Icons.assignment_ind_rounded, _blue);
  if (t == "leading a seminar discussion") return const TopicVisual(Icons.forum_rounded, _purple);
  if (t == "master's admission interview") return const TopicVisual(Icons.school_rounded, _gold);
  if (t == "academic writing tutorial") return const TopicVisual(Icons.edit_note_rounded, _brown);
  if (t == "giving and receiving feedback") return const TopicVisual(Icons.rate_review_rounded, _teal);
  if (t == "discussing research ethics") return const TopicVisual(Icons.gavel_rounded, _brown);
  if (t == "debating a controversial issue") return const TopicVisual(Icons.record_voice_over_rounded, _rose);
  if (t == "group project at university") return const TopicVisual(Icons.groups_rounded, _green);
  if (t == "leading a meeting") return const TopicVisual(Icons.groups_rounded, _blue);
  if (t == "discussing statistics and data") return const TopicVisual(Icons.bar_chart_rounded, _blue);
  if (t == "applying for a scholarship") return const TopicVisual(Icons.emoji_events_rounded, _gold);
  if (t == "formal and informal situations") return const TopicVisual(Icons.swap_horiz_rounded, _purple);
  if (t == "cooking in a shared kitchen") return const TopicVisual(Icons.kitchen_rounded, _orange);
  if (t == "living with flatmates") return const TopicVisual(Icons.home_work_rounded, _brown);
  if (t == "opening a bank account and managing money") return const TopicVisual(Icons.account_balance_wallet_rounded, _green);
  if (t == "enrolment, visa and registration") return const TopicVisual(Icons.assignment_rounded, _blue);
  if (t == "asking for an extension") return const TopicVisual(Icons.hourglass_bottom_rounded, _orange);
  if (t == "seeing a gp and describing symptoms") return const TopicVisual(Icons.medical_services_rounded, _rose);
  if (t == "university counselling and wellbeing services") return const TopicVisual(Icons.self_improvement_rounded, _teal);
  if (t == "campus canteen, coffee shops and societies") return const TopicVisual(Icons.coffee_rounded, _brown);
  if (t == "career fair, cv and cover letter") return const TopicVisual(Icons.description_rounded, _blue);
  if (t == "internship and placement interview") return const TopicVisual(Icons.business_center_rounded, _green);
  if (t == "small talk and networking at events") return const TopicVisual(Icons.diversity_1_rounded, _teal);
  if (t == "it help and wi-fi problems") return const TopicVisual(Icons.wifi_rounded, _blue);
  if (t == "complaining effectively") return const TopicVisual(Icons.report_problem_rounded, _orange);
  if (t == "appealing a grade") return const TopicVisual(Icons.fact_check_rounded, _purple);
  if (t == "travelling between cities and airport problems") return const TopicVisual(Icons.flight_takeoff_rounded, _blue);
  if (t == "phone calls with customer service") return const TopicVisual(Icons.support_agent_rounded, _teal);
  if (t == "informal chat with friends") return const TopicVisual(Icons.chat_bubble_rounded, _green);
  if (t == "resignation, contract renewal and appraisal") return const TopicVisual(Icons.assignment_turned_in_rounded, _brown);
  if (t == "formal emails and letters") return const TopicVisual(Icons.mail_rounded, _blue);
  if (t == "formal speaking and etiquette") return const TopicVisual(Icons.campaign_rounded, _purple);
  if (t == "switching between formal and informal") return const TopicVisual(Icons.swap_horiz_rounded, _teal);
  if (t == "evaluating alternatives and making decisions") return const TopicVisual(Icons.alt_route_rounded, _purple);
  if (t == "managing a band and a career") return const TopicVisual(Icons.library_music_rounded, _rose);
  if (t == "promotion, pay and work-life balance") return const TopicVisual(Icons.trending_up_rounded, _green);
  if (t == "competing and finding sponsors") return const TopicVisual(Icons.emoji_events_rounded, _gold);
  if (t == "launching an app with a friend") return const TopicVisual(Icons.rocket_launch_rounded, _purple);
  if (t == "specialist referral and informed decisions") return const TopicVisual(Icons.local_hospital_rounded, _rose);
  if (t == "travel disruption, rights and compensation") return const TopicVisual(Icons.flight_land_rounded, _orange);
  if (t == "buying a home and settling in") return const TopicVisual(Icons.house_rounded, _orange);
  if (t == "crisis response and accountability") return const TopicVisual(Icons.emergency_rounded, _rose);
  if (t == "collaborating on research and defending findings") return const TopicVisual(Icons.science_rounded, _teal);
  if (t == "comparing perspectives and making the call") return const TopicVisual(Icons.compare_arrows_rounded, _purple);
  if (t == "managing money and big financial decisions") return const TopicVisual(Icons.payments_rounded, _green);
  if (t == "music, craft and a creative career") return const TopicVisual(Icons.piano_rounded, _rose);
  if (t == "leading a team through change") return const TopicVisual(Icons.groups_rounded, _blue);
  if (t == "coaching, ethics and life after sport") return const TopicVisual(Icons.sports_score_rounded, _green);
  if (t == "technology, trust and digital rights") return const TopicVisual(Icons.privacy_tip_rounded, _purple);

  return const TopicVisual(Icons.chat_bubble_outline_rounded, _teal);
}

/// پس‌زمینه‌ی ملایم آیکون
Color badgeBgColor(Color color) => color.withOpacity(0.12);

/// ۴ رنگ ملایم برای پس‌زمینه‌ی کارت
const List<Color> kTopicBadgeColors = [
  Color(0xFFEAF4F1),
  Color(0xFFFBF0DA),
  Color(0xFFF3ECFB),
  Color(0xFFFBE9E4),
];
