import 'dart:async';
import 'dart:convert' show base64Decode, base64Encode;
import 'dart:io' show Directory, File;
import 'dart:math' as math;
import 'dart:typed_data' show Int32List, Uint8List;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/analytics/ai_kind.dart';
import '../../core/tts/native_tts_bridge.dart';
import '../../core/native/native_bridge.dart';
import '../../core/providers/speech_provider.dart';
import '../../core/providers/ai_settings_provider.dart';
import '../../core/providers/app_prefs_provider.dart';
import '../../core/providers/text_prefs_provider.dart';
import '../../core/models/text_prefs.dart';
import '../../core/constants/app_fonts.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/translate/direct_ai_translate.dart';
import '../../core/translate/in_text_translation.dart';
import '../../core/translate/local_romanizer.dart' show LocalRomanizer;
import '../../core/widgets/call_icon.dart';
import '../../core/widgets/roman_line.dart' show romanLangFor;
import '../../core/translate/romanization.dart' show Romanization;
import '../../core/translate/translation_service.dart' show TranslationService;
import '../../core/utils/html_entities.dart';
import '../../core/widgets/selection_card.dart'
    show SelectableSyncText, SelectableRun;
import '../../core/storage/local_storage.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/tts/speech_controller.dart';
import '../../core/tts/speech_state.dart';
import '../../core/tts/tts_config.dart';
import '../../core/tts/voice_slots.dart';
import '../shell/widgets/spotlight_tour.dart' show SpotlightTour, TourTarget;
import 'persona_face_detect.dart';
import 'persona_jpeg.dart';
import 'persona_mouth_editor.dart';
import 'photo_talking_face.dart';
import 'self_camera_view.dart';

// ═══════════════════════════════════════════════════════════════════
// تمرین مکالمه — «شخصیتِ هوش مصنوعی» + «ویدیو کال»
//
//  • AiPersona: هر شخصیت اسم، نقش، حال‌وهوا و سناریوی خودش را دارد
//    (باریستا، مصاحبه‌گر، پزشک، دوست، یا شخصیتی که خودت می‌سازی).
//  • SpeakingCallPanel: تماسِ صوتی/تصویریِ زنده در همان صفحه‌ی چت.
//    صدایت ضبط می‌شود ← با Whisperِ روی گوشی به متن ← شخصیت جواب می‌دهد،
//    اشتباهاتت را اصلاح می‌کند و با صدا حرف می‌زند.
// این فایل مستقل است؛ اتصالش به چت در speaking_tab.dart انجام می‌شود.
// ═══════════════════════════════════════════════════════════════════

String _tr(BuildContext c, String fa, String en) =>
    Localizations.localeOf(c).languageCode == 'fa' ? fa : en;

/// قانون‌های اضافه برای پرامپت وقتی مکالمه «تماس صوتی» است.
const String kCallRules =
    '\nLIVE VOICE CALL: the learner\'s sentence comes from speech recognition, so '
    'IGNORE capitalization, punctuation and tiny spelling differences; only flag real '
    'grammar, word-choice or unnatural-phrasing mistakes. Your reply is read aloud: '
    '1-3 short spoken sentences, no emojis, lists or stage directions. If there was a '
    'FIX line, start your reply with ONE short natural spoken sentence in the target '
    'language saying the corrected version (like a friend would), then continue in '
    'character.\n'
    'STYLE (strict): you are a warm language coach on a live call. Keep every '
    'sentence short and simple (max ~12 words), natural and grammatically correct, '
    'at the learner\'s level; no long or complex sentences, no rare words. Answer '
    'what the learner actually said, then (sometimes) ask ONE short follow-up. '
    'Never repeat your own earlier sentences. Never invent a mistake: write a FIX '
    'line only for a REAL error, but never skip a real one.\n';

/// مثال‌های «چند‌نمونه‌ای» برای مدل‌های کوچکِ تماس: فرمتِ دقیقِ FIX و اینکه
/// اشتباهِ واقعی را نباید نادیده گرفت (فقط در پرامپتِ تصحیح استفاده می‌شود).
const String kCallFixExamples =
    'FORMAT EXAMPLES (for the FIX line only; never copy their content):\n'
    'Learner: "I go to park yesterday"\n'
    'FIX: I go to park yesterday => I went to the park yesterday\n\n'
    'Learner: "He don\'t like coffee"\n'
    'FIX: He don\'t like coffee => He doesn\'t like coffee\n\n'
    'Learner: "I like reading books" (correct, so NO FIX line)\n'
    'Reply only with your chat message.\n'
    'Always write the tag exactly as FIX: and the separator exactly as =>\n';

// ───────────────────────────── مدل ─────────────────────────────

class AiPersona {
  final String id;
  final String name;
  final String emoji;

  /// عکسِ دلخواه (برش‌خورده، base64 PNG)؛ خالی = از ایموجی استفاده می‌شود
  final String image;

  /// عکسِ آماده‌ی داخلِ اپ (مثلاً assets/personas/ryan.jpg) که در ویدیو کال تمام‌قاب
  /// نشان داده می‌شود و لب‌هایش حرکت می‌کنند؛ باید در kPhotoFaces ثبت شده باشد.
  final String asset;

  /// عکسِ گالریِ کاربر (نامِ فایلِ PNG در پوشه‌ی persona_photos) + مختصاتِ لبِ تشخیص‌داده‌شده
  /// (خودکار با ML Kit). هر دو پر باشند، در ویدیو کال همین عکسِ تمام‌قاب با لب‌های متحرک نشان داده می‌شود.
  final String photo;
  final Map<String, dynamic>? face;
  final int color;
  final String role;
  final String roleFa;
  final String personality;
  final String scenario;

  /// 'auto' یا A1..C2
  final String level;
  final bool builtIn;

  const AiPersona({
    required this.id,
    required this.name,
    required this.emoji,
    this.image = '',
    this.asset = '',
    this.photo = '',
    this.face,
    required this.color,
    this.role = '',
    this.roleFa = '',
    this.personality = '',
    this.scenario = '',
    this.level = 'auto',
    this.builtIn = false,
  });

  static const String jimmyId = 'jimmy';

  bool get isDefault => id == jimmyId;

  /// مشخصاتِ عکسِ سخنگو (اگر این شخصیت عکسِ آماده دارد)
  PhotoFaceSpec? get photoFace {
    if (asset.isNotEmpty) return kPhotoFaces[asset];
    final f = face;
    if (photo.isNotEmpty && f != null) return PhotoFaceSpec.fromMap('file:$photo', f);
    return null;
  }

  Color get colorValue => Color(color);

  /// جنسیتِ صدای این شخصیت: 'male' / 'female' / null (نامعلوم → همان صدای فعالِ کاربر).
  /// شخصیت‌های آماده ثابت‌اند؛ شخصیتِ سفارشی از روی ایموجی حدس زده می‌شود.
  String? get voiceGender {
    if (id == jimmyId || id == 'sofia' || id == 'alex' || id == 'maya' || id == 'lily') {
      return 'female';
    }
    if (id == 'ryan' || id == 'emma' || id == 'daniel' || id == 'drlee') {
      return 'male';
    }
    for (final f in const ['👩', '👧', '👵', '🧕', '🤶', '👸']) {
      if (emoji.contains(f)) return 'female';
    }
    for (final m in const ['👨', '🧔', '👦', '👴', '🤴', '🎅']) {
      if (emoji.contains(m)) return 'male';
    }
    return null;
  }

  static String _s(String v) =>
      v.trim().replaceAll(RegExp(r'[\s.]+$'), '').replaceAll('\n', ' ');

  String _character() {
    final b = StringBuffer('You are $name');
    if (_s(role).isNotEmpty) b.write(', ${_s(role)}');
    b.write('.');
    if (_s(personality).isNotEmpty) {
      b.write(' Personality: ${_s(personality)}.');
    }
    if (_s(scenario).isNotEmpty) b.write(' Situation: ${_s(scenario)}.');
    return b.toString();
  }

  String get _levelRule => level == 'auto' || level.isEmpty
      ? ''
      : ' Keep your own vocabulary and grammar at CEFR level $level.';

  /// جمله‌ی اولِ پرامپتِ «معلم + اصلاح». برای Jimmy دقیقاً همان متنِ قبلی.
  String coachIntro(String langLabel) => isDefault
      ? 'You are Sara, a friendly patient $langLabel coach.'
      : '${_character()} You are also a friendly, patient $langLabel coach for the '
          'learner: stay in character in the chat part of your reply.$_levelRule';

  /// جمله‌ی اولِ پرامپتِ «ادامه‌ی گفتگو». برای Jimmy دقیقاً همان متنِ قبلی.
  String partnerIntro(String langLabel) => isDefault
      ? 'You are Sara, a friendly $langLabel conversation partner.'
      : '${_character()} You are chatting with a $langLabel learner and you stay '
          'in character.$_levelRule';

  String welcomeText(String langName) {
    final r = _s(role);
    return "Hi! I'm $name${r.isEmpty ? '' : ', $r'}. Let's practice $langName "
        'together. Say or write anything to start!';
  }

  AiPersona copyWith({
    String? id,
    String? name,
    String? emoji,
    String? image,
    int? color,
    String? role,
    String? personality,
    String? scenario,
    String? level,
    bool? builtIn,
  }) =>
      AiPersona(
        id: id ?? this.id,
        name: name ?? this.name,
        emoji: emoji ?? this.emoji,
        image: image ?? this.image,
        asset: asset,
        photo: photo,
        face: face,
        color: color ?? this.color,
        role: role ?? this.role,
        roleFa: '',
        personality: personality ?? this.personality,
        scenario: scenario ?? this.scenario,
        level: level ?? this.level,
        builtIn: builtIn ?? this.builtIn,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        if (image.isNotEmpty) 'image': image,
        if (photo.isNotEmpty && face != null) 'photo': photo,
        if (photo.isNotEmpty && face != null) 'face': face,
        'color': color,
        'role': role,
        'personality': personality,
        'scenario': scenario,
        'level': level,
      };

  static AiPersona? fromJson(Map<String, dynamic> j) {
    final id = (j['id'] ?? '').toString();
    final name = (j['name'] ?? '').toString().trim();
    if (id.isEmpty || name.isEmpty) return null;
    return AiPersona(
      id: id,
      name: name,
      emoji: (j['emoji'] ?? '🙂').toString(),
      image: (j['image'] ?? '').toString(),
      photo: (j['photo'] ?? '').toString(),
      face: j['face'] is Map ? Map<String, dynamic>.from(j['face'] as Map) : null,
      color: (j['color'] as num?)?.toInt() ?? 0xFF0F766E,
      role: (j['role'] ?? '').toString(),
      personality: (j['personality'] ?? '').toString(),
      scenario: (j['scenario'] ?? '').toString(),
      level: (j['level'] ?? 'auto').toString(),
    );
  }
}

/// 🎭 صدای هم‌جنسِ شخصیت: اگر برای این زبان صدای دانلودشده‌ی هم‌جنس (برچسبِ «· F» / «· M») باشد
/// همان خوانده می‌شود؛ وگرنه (یا جنسیت نامعلوم) همان صدای فعالِ کاربر. چیزی دانلود نمی‌شود.
class PersonaVoice {
  static String? Function(String?, int)? _resolver;
  static String? Function(String?, int)? _resolverG;

  /// آخرین صدای هم‌جنسِ پیداشده برای هر (زبان، جنسیت) تا اگر فهرستِ صداها یک‌بار دیر/خالی
  /// برگشت، همان پیام با صدای دیگری (مثلاً زن به‌جای مرد) خوانده نشود.
  static final Map<String, String> _idCache = {};

  static Future<String?> _idFor(String lang, String gender) async {
    if (!NativeBridge.instance.isSupported) return null;
    try {
      final r = await NativeBridge.instance.getTtsVoices(lang: lang);
      final raw = r['voices'];
      if (raw is! List) return null;
      // 🎭 صدایی که کاربر در تنظیمات برای همین جنسیت انتخاب کرده مقدم است
      final prefId = await VoiceSlots.prefAsync(lang, gender);
      if (prefId != null) {
        for (final e in raw) {
          if (e is Map && e['downloaded'] == true && '${e['id']}' == prefId) {
            return prefId;
          }
        }
      }
      final want = gender == 'male' ? 'M' : 'F';
      // برچسب مثلِ «Chloe · US · F · low» است؛ نشانِ F/M بینِ بخش‌ها می‌آید
      final re = RegExp(r'·\s*' + want + r'(\s*·|\s*$)');
      // ⚡ سرعت: اول صدای low، اگر نبود medium، بعد بقیه (high و ...)؛
      // بینِ صداهای هم‌رده، صدای فعالِ کاربر مقدم است.
      int rank(Map e) {
        final t = '${e['tier'] ?? ''}'.toLowerCase();
        final l = '${e['label']}'.toLowerCase();
        if (t == 'low' || (t.isEmpty && l.contains('· low'))) return 0;
        if (t == 'medium' || (t.isEmpty && l.contains('· medium'))) return 1;
        return 2;
      }

      // 🎭 اگر صدای فعالِ کاربر (انتخابِ او از تنظیمات) هم‌جنسِ شخصیت است، همان خوانده شود؛
      // قبلاً اگر انتخاب ثبت نشده بود همیشه اولین صدای «low» برمی‌گشت و صدا ثابت می‌ماند.
      for (final e in raw) {
        if (e is Map &&
            e['downloaded'] == true &&
            e['active'] == true &&
            '${e['id']}'.isNotEmpty &&
            re.hasMatch('${e['label']}')) {
          return '${e['id']}';
        }
      }
      Map? best;
      var bestRank = 99;
      for (final e in raw) {
        if (e is! Map || e['downloaded'] != true || '${e['id']}'.isEmpty) {
          continue;
        }
        if (!re.hasMatch('${e['label']}')) continue;
        final r = rank(e);
        if (r < bestRank ||
            (r == bestRank && e['active'] == true && best?['active'] != true)) {
          best = e;
          bestRank = r;
        }
      }
      return best == null ? null : '${best['id']}';
    } catch (_) {
      return null;
    }
  }

  /// همان toggle(text, lang)، با صدای هم‌جنسِ شخصیت فقط برای همین متن.
  static Future<String> speak(
      SpeechController ctl, AiPersona p, String text, String lang) async {
    final old = _resolver;
    if (old != null) {
      ctl.removeChunkVoiceResolver(old);
      _resolver = null;
    }
    final oldG = _resolverG;
    if (oldG != null) {
      ctl.removeChunkVoiceResolver(oldG);
      _resolverG = null;
    }
    final g = p.voiceGender;
    if (g != null) {
      final key = '${TtsConfig.locale[lang] ?? 'en-US'}::$text';
      final ck = '$lang::$g';
      var vid = await _idFor(lang, g);
      if (vid != null) {
        _idCache[ck] = vid;
      } else {
        vid = _idCache[ck];
      }
      if (vid != null) {
        final id = vid;
        String? res(String? k, int o) => k == key ? id : null;
        _resolver = res;
        ctl.addChunkVoiceResolver(res);
      }
      // اگر موتورِ اصلی نتوانست و به صدای گوشی/آنلاین برگشت، همان جنسیت انتخاب شود
      String? resG(String? k, int o) => k == key ? 'gender:$g' : null;
      _resolverG = resG;
      ctl.addChunkVoiceResolver(resG);
    }
    return ctl.toggle(text, lang);
  }

  /// 🎧 صدای دوم (نقشِ «تو» در حالتِ گوش‌دادن): از بینِ صداهای دانلودشده‌ی همین زبان، صدایی که با صدای
  /// آواتار فرق دارد (اول جنسیتِ مخالف، بعد هر صدای دیگر؛ همیشه همان یکی برای هر زبان).
  /// false = برای این زبان فقط یک صدا دانلود شده و ناچار با همان صدای آواتار خوانده شد.
  static Future<bool> speakSecond(
      SpeechController ctl, AiPersona p, String text, String lang,
      {String? secondGender}) async {
    final id =
        await _secondIdFor(lang, p.voiceGender, secondGender: secondGender);
    if (id == null) {
      // فقط یک صدا نصب است: صدای جنسیتِ مخالف خودکار دانلود می‌شود (مثلِ تبِ «مکالمه») تا دفعه‌ی بعد
      // دو صدا داشته باشیم؛ تا آن موقع برای صدای گوشی/آنلاین راهنمای جنسیتِ مخالف داده می‌شود.
      final og = await _fetchOppositeVoice(lang, p.voiceGender,
          wantGender: secondGender);
      if (og == null) {
        await speak(ctl, p, text, lang);
        return false;
      }
      final o1 = _resolver;
      if (o1 != null) {
        ctl.removeChunkVoiceResolver(o1);
        _resolver = null;
      }
      final o2 = _resolverG;
      if (o2 != null) {
        ctl.removeChunkVoiceResolver(o2);
        _resolverG = null;
      }
      final gk = '${TtsConfig.locale[lang] ?? 'en-US'}::$text';
      String? rg(String? k, int o) => k == gk ? 'gender:$og' : null;
      _resolverG = rg;
      ctl.addChunkVoiceResolver(rg);
      await ctl.toggle(text, lang);
      return false;
    }
    final old = _resolver;
    if (old != null) {
      ctl.removeChunkVoiceResolver(old);
      _resolver = null;
    }
    final oldG = _resolverG;
    if (oldG != null) {
      ctl.removeChunkVoiceResolver(oldG);
      _resolverG = null;
    }
    final key = '${TtsConfig.locale[lang] ?? 'en-US'}::$text';
    String? res(String? k, int o) => k == key ? id : null;
    _resolver = res;
    ctl.addChunkVoiceResolver(res);
    await ctl.toggle(text, lang);
    return true;
  }

  static final Set<String> _oppAsked = <String>{};

  /// جنسیتِ مخالفِ آواتار ('male'/'female') را برمی‌گرداند و اگر صدای آن جنسیت نصب نیست،
  /// یک‌بار (سبک/متوسط اول) بی‌صدا دانلودش می‌کند و صدای فعالِ قبلیِ کاربر را پس از دانلود برمی‌گرداند.
  static Future<String?> _fetchOppositeVoice(
      String lang, String? avatarGender,
      {String? wantGender}) async {
    if (!NativeBridge.instance.isSupported) return null;
    try {
      final r = await NativeBridge.instance.getTtsVoices(lang: lang);
      final raw = r['voices'];
      if (raw is! List) return null;
      String? gOf(Map e) {
        final l = '${e['label']}';
        if (RegExp(r'·\s*F(\s*·|\s*$)').hasMatch(l)) return 'female';
        if (RegExp(r'·\s*M(\s*·|\s*$)').hasMatch(l)) return 'male';
        return null;
      }

      String? prevActive;
      String? avatarG = avatarGender;
      for (final e in raw) {
        if (e is Map && e['downloaded'] == true && e['active'] == true) {
          prevActive = '${e['id']}';
          avatarG ??= gOf(e);
        }
      }
      // 🎧 اگر اواتارِ دوم جنسیتِ خودش را دارد همان جنسیت؛ وگرنه مخالفِ اواتارِ بالا
      final want = wantGender ?? (avatarG == 'male' ? 'female' : 'male');
      final key = '$lang:$want';
      if (_oppAsked.contains(key)) return want;
      for (final allowHigh in const [false, true]) {
        for (final e in raw) {
          if (e is! Map) continue;
          if (e['downloaded'] == true || e['downloading'] == true) continue;
          if (gOf(e) != want) continue;
          final label = '${e['label']}'.toLowerCase();
          if (!allowHigh && label.contains('· high')) continue;
          final id = '${e['id']}';
          if (id.isEmpty) continue;
          _oppAsked.add(key);
          late StreamSubscription<Map<String, dynamic>> sub;
          sub = NativeBridge.instance.on('ttsModelDownloadDone').listen((d) async {
            if ('${d['lang'] ?? ''}'.trim().toLowerCase() != lang) return;
            await sub.cancel();
            try {
              if (prevActive != null && prevActive.isNotEmpty && prevActive != id) {
                await NativeBridge.instance
                    .setTtsVoice(lang: lang, voice: prevActive);
              }
            } catch (_) {}
          });
          unawaited(NativeBridge.instance
              .downloadTtsModel(lang: lang, voice: id)
              .catchError((_) => <String, dynamic>{}));
          return want;
        }
      }
      return want;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _secondIdFor(String lang, String? avatarGender,
      {String? secondGender}) async {
    if (!NativeBridge.instance.isSupported) return null;
    try {
      final r = await NativeBridge.instance.getTtsVoices(lang: lang);
      final raw = r['voices'];
      if (raw is! List) return null;
      final voices = <Map>[
        for (final e in raw)
          if (e is Map && e['downloaded'] == true && '${e['id']}'.isNotEmpty) e,
      ];
      if (voices.length < 2) return null;
      String? gOf(Map e) {
        final l = '${e['label']}';
        if (RegExp(r'·\s*F(\s*·|\s*$)').hasMatch(l)) return 'female';
        if (RegExp(r'·\s*M(\s*·|\s*$)').hasMatch(l)) return 'male';
        return null;
      }

      int rank(Map e) {
        final t = '${e['tier'] ?? ''}'.toLowerCase();
        final l = '${e['label']}'.toLowerCase();
        if (t == 'low' || (t.isEmpty && l.contains('· low'))) return 0;
        if (t == 'medium' || (t.isEmpty && l.contains('· medium'))) return 1;
        return 2;
      }

      // صدایی که آواتار همین الان با آن می‌خواند (همان قاعده‌ی speak)
      String? avatarId;
      if (avatarGender != null) {
        avatarId =
            await _idFor(lang, avatarGender) ?? _idCache['$lang::$avatarGender'];
      }
      if (avatarId == null) {
        for (final e in voices) {
          if (e['active'] == true) {
            avatarId = '${e['id']}';
            break;
          }
        }
      }
      String? avatarG = avatarGender;
      if (avatarG == null && avatarId != null) {
        for (final e in voices) {
          if ('${e['id']}' == avatarId) avatarG = gOf(e);
        }
      }
      final others = [
        for (final e in voices)
          if ('${e['id']}' != avatarId) e,
      ];
      if (others.isEmpty) return null;
      int opp(Map e) {
        final g = gOf(e);
        // 🎧 جنسیتِ اواتارِ دوم معلوم است (مثلاً دو اواتارِ زن) → صدای هم‌جنسِ خودش، نه «مخالفِ بالا»
        if (secondGender != null) return g == secondGender ? 0 : 1;
        return (g != null && avatarG != null && g != avatarG) ? 0 : 1;
      }

      // 🎭 صدای دلخواهِ جنسیتِ اواتارِ دوم (از تنظیمات) اول؛ اگر همان صدای اواتارِ بالا باشد کنار رفته است
      final prefSecond = secondGender == null
          ? null
          : await VoiceSlots.prefAsync(lang, secondGender);
      others.sort((a, b) {
        if (prefSecond != null) {
          final p1 = ('${a['id']}' == prefSecond ? 0 : 1)
              .compareTo('${b['id']}' == prefSecond ? 0 : 1);
          if (p1 != 0) return p1;
        }
        final c1 = opp(a).compareTo(opp(b));
        if (c1 != 0) return c1;
        final c2 = rank(a).compareTo(rank(b));
        if (c2 != 0) return c2;
        return '${a['id']}'.compareTo('${b['id']}');
      });
      // صدای هم‌جنسِ دیگری نصب نیست → null تا صدای هم‌جنس خودکار دانلود شود
      if (secondGender != null && gOf(others.first) != secondGender) return null;
      return '${others.first['id']}';
    } catch (_) {
      return null;
    }
  }
}

class PersonaStore {
  static const String _key = 'zflut-speaking-personas-v1';

  static const List<AiPersona> builtIns = [
    AiPersona(
      id: AiPersona.jimmyId,
      name: 'Sara',
      emoji: '👩‍🏫',
      asset: 'assets/personas/sara.jpg',
      color: 0xFF0F766E,
      role: 'your conversation coach',
      roleFa: 'مربی مکالمه',
      builtIn: true,
    ),
    AiPersona(
      id: 'ryan',
      name: 'Ryan',
      emoji: '🧔',
      asset: 'assets/personas/ryan.jpg',
      color: 0xFF1E3A5F,
      role: 'a friendly, easygoing friend on a video call',
      roleFa: 'مکالمه دوستانه',
      personality: 'warm, upbeat, curious, speaks naturally like a real friend',
      scenario: 'a relaxed video call catching up about everyday life, work and hobbies',
      builtIn: true,
    ),
    AiPersona(
      id: 'lily',
      name: 'Lily',
      emoji: '👩',
      asset: 'assets/personas/lily.jpg',
      color: 0xFF0D9488,
      role: 'a warm, easygoing podcast host who loves chatting with people',
      roleFa: 'مکالمه دوستانه و پادکستی',
      personality: 'calm, friendly, curious, speaks naturally and encourages the learner',
      scenario: 'a relaxed conversation about everyday life, interests and plans',
      builtIn: true,
    ),
    AiPersona(
      id: 'maya',
      name: 'Maya',
      emoji: '👩',
      asset: 'assets/personas/maya.jpg',
      color: 0xFFB45309,
      role: 'a friendly, confident video creator and live interpreter',
      roleFa: 'گفتگو درباره ویدئو و ترجمه زنده',
      personality: 'warm, confident, upbeat, patient and loves talking about video and languages',
      scenario: 'a casual chat about making videos, live translation and learning languages',
      builtIn: true,
    ),
    AiPersona(
      id: 'emma',
      name: 'Liam',
      emoji: '👨‍🍳',
      asset: 'assets/personas/liam.jpg',
      color: 0xFF9A3412,
      role: 'a barista in a busy coffee shop',
      roleFa: 'گفتگوی روزمره در کافه',
      personality: 'warm, chatty, patient with customers',
      scenario: 'the learner is a customer ordering drinks and snacks',
      builtIn: true,
    ),
    AiPersona(
      id: 'daniel',
      name: 'Daniel',
      emoji: '👨‍💼',
      asset: 'assets/personas/daniel.jpg',
      color: 0xFF1E3A8A,
      role: 'a professional but friendly job interviewer',
      roleFa: 'مربی مصاحبه شغلی',
      personality: 'polite, curious, asks one clear question at a time',
      scenario: 'a job interview where the learner is the candidate',
      builtIn: true,
    ),
    AiPersona(
      id: 'sofia',
      name: 'Sofia',
      emoji: '👩‍💼',
      asset: 'assets/personas/sofia.jpg',
      color: 0xFF7C3AED,
      role: 'a hotel receptionist',
      roleFa: 'پذیرش و رزرو هتل',
      personality: 'helpful, calm, very polite',
      scenario: 'the learner is a guest checking in, asking about the room and the city',
      builtIn: true,
    ),
    AiPersona(
      id: 'alex',
      name: 'Anna',
      emoji: '😎',
      asset: 'assets/personas/anna.jpg',
      color: 0xFF0E7490,
      role: 'a friendly local who just became the learner\'s friend',
      roleFa: 'گفتگوی دوستانه روزمره',
      personality: 'relaxed, funny, uses everyday casual language',
      scenario: 'an easy everyday chat about life, hobbies and plans',
      builtIn: true,
    ),
    AiPersona(
      id: 'drlee',
      name: 'Dr. Lee',
      emoji: '👨‍⚕️',
      color: 0xFFBE123C,
      role: 'a kind family doctor',
      roleFa: 'گفتگو در محیط‌های درمانی',
      personality: 'gentle, reassuring, explains things simply',
      scenario: 'the learner is a patient describing how they feel at a check-up',
      builtIn: true,
    ),
  ];

  /// اواتارِ پیش‌فرض
  static const String defaultId = 'lily';

  static Map<String, dynamic> _read(LocalStorage ls) =>
      Map<String, dynamic>.from(ls.readJson(_key));

  static List<AiPersona> custom(LocalStorage ls) {
    final raw = _read(ls)['items'];
    final out = <AiPersona>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          try {
            final p = AiPersona.fromJson(Map<String, dynamic>.from(e));
            if (p != null) out.add(p);
          } catch (_) {}
        }
      }
    }
    return out;
  }

  static List<AiPersona> all(LocalStorage ls) => [...builtIns, ...custom(ls)];

  static AiPersona byId(LocalStorage ls, String? id) {
    for (final p in all(ls)) {
      if (p.id == id) return p;
    }
    return builtIns.firstWhere((p) => p.id == defaultId);
  }

  static String activeId(LocalStorage ls) =>
      (_read(ls)['activeId'] ?? defaultId).toString();

  static AiPersona active(LocalStorage ls) => byId(ls, activeId(ls));

  static void _write(LocalStorage ls, Map<String, dynamic> m) =>
      unawaited(ls.writeJson(_key, m));

  static void setActive(LocalStorage ls, String id) {
    final m = _read(ls);
    if (m['activeId'] == id) return;
    m['activeId'] = id;
    _write(ls, m);
  }

  static void upsert(LocalStorage ls, AiPersona p) {
    final m = _read(ls);
    final list = custom(ls).where((x) => x.id != p.id).toList()..add(p);
    m['items'] = list.map((x) => x.toJson()).toList();
    _write(ls, m);
  }

  static void remove(LocalStorage ls, String id) {
    final m = _read(ls);
    m['items'] = custom(ls)
        .where((x) => x.id != id)
        .map((x) => x.toJson())
        .toList();
    if (m['activeId'] == id) m['activeId'] = defaultId;
    _write(ls, m);
  }

  /// شخصیتِ هر مکالمه‌ی ذخیره‌شده در تاریخچه (تا با باز کردنِ تاریخچه همان بماند).
  static String? forSession(LocalStorage ls, String sessionId) {
    final s = _read(ls)['sessions'];
    if (s is Map && s[sessionId] != null) return s[sessionId].toString();
    return null;
  }

  /// 🎥 موضوعِ بحثِ هر مکالمه (ویدیو/ترجمه‌ی زنده/متنِ ذره‌بین)؛ با عوض شدنِ اواتار عوض نمی‌شود.
  static String? topicFor(LocalStorage ls, String sessionId) {
    final t = _read(ls)['topics'];
    if (t is Map) {
      final v = t[sessionId];
      if (v is String && v.isNotEmpty) return v;
    }
    return null;
  }

  static void setTopic(LocalStorage ls, String sessionId, String topic) {
    if (sessionId.isEmpty || topic.isEmpty || topicFor(ls, sessionId) == topic) {
      return;
    }
    final m = _read(ls);
    final t = m['topics'] is Map
        ? Map<String, dynamic>.from(m['topics'] as Map)
        : <String, dynamic>{};
    t.remove(sessionId);
    t[sessionId] = topic;
    while (t.length > 8) {
      t.remove(t.keys.first); // فقط چند بحثِ آخر نگه داشته می‌شود
    }
    m['topics'] = t;
    _write(ls, m);
  }

  static void setForSession(LocalStorage ls, String sessionId, String pid) {
    if (sessionId.isEmpty || forSession(ls, sessionId) == pid) return;
    final m = _read(ls);
    final s = m['sessions'] is Map
        ? Map<String, dynamic>.from(m['sessions'] as Map)
        : <String, dynamic>{};
    s[sessionId] = pid;
    m['sessions'] = s;
    _write(ls, m);
  }
}

class CallFix {
  final String original;
  final String corrected;
  const CallFix(this.original, this.corrected);
}

/// نوارِ کوچکِ «آواتارِ فعلی + تغییر» برای داخلِ حالتِ تمرین (بدونِ رفتن به تبِ Live chat).
class PersonaChangeChip extends StatelessWidget {
  final AiPersona persona;
  final VoidCallback onTap;
  const PersonaChangeChip(
      {super.key, required this.persona, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.cardBorder),
          ),
          child: Row(
            children: [
              _EmojiAvatar(persona: persona, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  persona.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: c.ink, fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              Icon(Icons.swap_horiz_rounded, size: 18, color: c.gold),
              const SizedBox(width: 4),
              Text(
                fa ? 'تغییر آواتار' : 'Change avatar',
                style: TextStyle(
                    color: c.gold, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 🔤 آیا [text] واقعاً به خطِ زبانِ [lang] (هندی/چینی/ژاپنی/کره‌ای/روسی) نوشته شده؟
/// تا برای جمله‌ی انگلیسی/فارسی رومی‌سازیِ بی‌معنی نشان داده نشود.
bool romanScriptFits(String lang, String text) {
  switch (lang) {
    case 'zh':
      return RegExp(r'[\u3400-\u9FFF]').hasMatch(text);
    case 'ja':
      return RegExp(r'[\u3040-\u30FF\u3400-\u9FFF]').hasMatch(text);
    case 'ko':
      return RegExp(r'[\uAC00-\uD7A3\u1100-\u11FF\u3130-\u318F]').hasMatch(text);
    case 'hi':
      return RegExp(r'[\u0900-\u097F]').hasMatch(text);
    case 'ru':
      return RegExp(r'[\u0400-\u04FF]').hasMatch(text);
  }
  return false;
}

class CallTurn {
  /// متنی که شخصیت با صدا می‌گوید
  final String spoken;
  final List<CallFix> fixes;

  /// زبانِ صدای همین جمله (null = زبانِ پیش‌فرضِ پنل). برای تمرینِ چندزبانه‌ی لغات.
  final String? lang;

  /// 🎧 فقط در «حالتِ گوش‌دادن»: true = این جمله نقشِ «کاربر» در مکالمه است (با صدای دوم و حبابِ کاربر).
  final bool asUser;

  /// 📈 وقتی پاسخ واقعاً در تماس مصرف شد صدا زده می‌شود (پاسخِ از قبل گرفته‌شده‌ی پیشنهاد).
  final void Function()? onDelivered;
  const CallTurn(this.spoken, this.fixes,
      {this.lang, this.asUser = false, this.onDelivered});
}

/// یک خط از تاریخچه‌ی زیرنویسِ تماس (برای کادر شیشه‌ای اسکرول‌پذیر)
/// ارتفاعِ ثابتِ ناحیه‌ی زیرنویس روی ویدیو (بدون کادر)
const double _kCcHeight = 104;

/// تمرینِ لغات: اگر کاربر این‌قدر (۳۰ فریم × ۱۰۰ms = ۳ ثانیه) چیزی نگفت/ننوشت، یعنی بلد نیست.
const int _kWordIdleFrames = 30;

/// یک جمله‌ی تمرین (برای دکمه‌های قبلی/بعدی): جمله + پاسخِ AI که از قبل گرفته شده.
class _PItem {
  final String target;
  final Future<CallTurn?> pre;
  _PItem(this.target, this.pre);
}

/// یک جمله از گفتگوی قبلی (برای نمایشِ کمرنگ روی ویدیوی «ادامه‌ی تماس»).
class CallPastLine {
  final bool user; // true = کاربر، false = شخصیتِ AI
  final String text;
  const CallPastLine(this.user, this.text);
}

class _CcEntry {
  final bool user; // true = کاربر، false = شخصیتِ AI
  final String text;
  CallFix? fix; // اصلاحیه‌ی جمله‌ی کاربر (در صورت وجود)
  _CcEntry(this.user, this.text);
}

/// 🎧 آخرین جمله‌ی یک اواتار در زیرنویس + اینکه آخرینِ کلِ مکالمه هست یا نه.
class _CcEntryRef {
  final _CcEntry entry;
  final bool isLatest;
  const _CcEntryRef(this.entry, this.isLatest);
}

/// متنِ پاسخ بدون خط‌های «N. Instead of …» (برای خواندن با صدا).
String callSpokenBody(String text) => text
    .split('\n')
    .where((l) => !RegExp(r'^\s*\d+\.\s*Instead of\s').hasMatch(l))
    .join('\n')
    .replaceAll(RegExp(r'\s*\n\s*'), ' ')
    .trim();

// ───────────────────────────── نوار شخصیت + حالت ─────────────────────────────

class SpeakingPersonaBar extends StatelessWidget {
  final AiPersona persona;
  final bool callMode;
  final bool busy;
  final VoidCallback onPickPersona;
  final ValueChanged<bool> onModeChanged;

  /// سطحِ زبانِ گفتگو ('auto' یا A1..C2) و باز کردنِ انتخابِ آن (اختیاری).
  final String level;
  final VoidCallback? onLevelTap;

  const SpeakingPersonaBar({
    super.key,
    required this.persona,
    required this.callMode,
    required this.busy,
    required this.onPickPersona,
    required this.onModeChanged,
    this.level = 'auto',
    this.onLevelTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final role = fa && persona.roleFa.isNotEmpty ? persona.roleFa : persona.role;

    Widget seg(bool call, IconData icon, String label, {String? img}) {
      final active = callMode == call;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : () => onModeChanged(call),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (img != null)
                  CallIconImage(img, 26, opacity: active ? 1 : 0.6)
                else
                  Icon(icon,
                      size: 17, color: active ? c.headerTo : c.inkSoft),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: active ? c.headerTo : c.inkSoft,
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── مربی: آواتار + اسم + نقش + تغییر ──
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: busy ? null : onPickPersona,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [c.gold, c.gold.withOpacity(0.35)],
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: c.surface),
                          child: _EmojiAvatar(persona: persona, size: 44),
                        ),
                      ),
                      PositionedDirectional(
                        bottom: 1,
                        end: 1,
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: busy
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(color: c.surface, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(persona.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800)),
                        if (role.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(role,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: c.inkSoft, fontSize: 12)),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: c.goldSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swap_horiz_rounded,
                            size: 17, color: c.gold),
                        const SizedBox(width: 3),
                        Icon(Icons.keyboard_arrow_down_rounded,
                            size: 17, color: c.gold),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // ── سطحِ زبانِ گفتگو (A1–C2) ──
          if (onLevelTap != null) ...[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onLevelTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: c.paperDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.cardBorder),
                ),
                child: Row(
                  children: [
                    const CallIconImage('level', 26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          _tr(context, 'سطحِ زبانِ گفتگو', 'Conversation level'),
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                          level == 'auto' || level.isEmpty
                              ? _tr(context, 'خودکار', 'Auto')
                              : level,
                          style: TextStyle(
                              color: c.gold,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded,
                        size: 18, color: c.gold),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          // ── سوئیچِ چت / ویدیو کال با نشانگرِ لغزنده ──
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.paperDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.cardBorder),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: callMode
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [c.gold, c.gold.withOpacity(0.78)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: c.gold.withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    seg(false, Icons.chat_bubble_rounded,
                        _tr(context, 'چت', 'Chat'),
                        img: 'genre_chat'),
                    seg(true, Icons.videocam_rounded,
                        _tr(context, 'ویدیو کال', 'Call'),
                        img: 'genre_video_call'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final Map<String, Uint8List> _avatarBytesCache = {};

Uint8List? _avatarBytes(String b64) {
  if (b64.isEmpty) return null;
  final hit = _avatarBytesCache[b64];
  if (hit != null) return hit;
  try {
    final b = base64Decode(b64);
    if (_avatarBytesCache.length > 24) _avatarBytesCache.clear();
    _avatarBytesCache[b64] = b;
    return b;
  } catch (_) {
    return null;
  }
}

class _EmojiAvatar extends StatelessWidget {
  final AiPersona persona;
  final double size;
  const _EmojiAvatar({required this.persona, required this.size});

  @override
  Widget build(BuildContext context) {
    final base = persona.colorValue;
    final img = _avatarBytes(persona.image);
    final face = persona.photoFace;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, Color.lerp(base, Colors.black, 0.45)!],
        ),
      ),
      child: face != null && face.avatar.isNotEmpty
          ? Image.asset(face.avatar,
              width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true)
          : img != null
              ? Image.memory(img,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true)
              : Text(persona.emoji, style: TextStyle(fontSize: size * 0.52)),
    );
  }
}

/// آیا ایموجی صورت/آدمِ زردرنگ (بدونِ رنگِ پوستِ دیگر) است؟ فقط برای این‌ها دهانِ ثابت پوشانده می‌شود.
bool _yellowFaceEmoji(String e) {
  final r = e.runes.toList();
  if (r.isEmpty) return false;
  for (final c in r) {
    if (c >= 0x1F3FB && c <= 0x1F3FF) return false; // رنگِ پوستِ دیگر
  }
  final c = r.first;
  return (c >= 0x1F600 && c <= 0x1F64F) ||
      (c >= 0x1F910 && c <= 0x1F92F) ||
      (c >= 0x1F466 && c <= 0x1F469) ||
      (c >= 0x1F470 && c <= 0x1F478) ||
      (c >= 0x1F9D1 && c <= 0x1F9DD) ||
      c == 0x1F575 ||
      c == 0x1F9B8 ||
      c == 0x1F9B9;
}

/// شکلِ دهان در یک لحظه: عرض و بازشدگی نسبت به اندازه‌ی آواتار، و میزانِ لبخند (بالا رفتنِ گوشه‌ها).
class _Viseme {
  final double w; // عرض (نسبت از size)
  final double open; // بازشدگی عمودی (نسبت از size)
  final double smile; // لبخند ۰..۱
  const _Viseme(this.w, this.open, this.smile);

  static _Viseme lerp(_Viseme a, _Viseme b, double t) => _Viseme(
        a.w + (b.w - a.w) * t,
        a.open + (b.open - a.open) * t,
        a.smile + (b.smile - a.smile) * t,
      );
}

/// دهانِ متحرک: صورت «ثابت» می‌ماند و فقط یک شکلِ تو‌پُر (دهان) روی محلِ لب‌ها
/// بین حالت‌های لبخند، «او» گرد، باز و «ای» عوض می‌شود تا حالتِ حرف‌زدن بگیرد.
/// برای هر ایموجیِ صورت‌دار و هر عکسی کار می‌کند.
class _TalkingJaw extends StatelessWidget {
  final Widget child;
  final double size;
  final _Viseme? viseme; // null = ساکت (دهانی کشیده نمی‌شود)
  final double split; // محلِ دهان (نسبت از بالا)
  final double scale; // اندازه‌ی دهان نسبت به پیش‌فرض
  // رنگِ پوستِ ایموجی: وقتی داده شود، دهانِ خودِ ایموجی با این رنگ پوشانده می‌شود
  // و فقط دهانِ متحرک دیده می‌شود (لبِ ثابتِ ایموجی زیرش پیدا نباشد)
  final Color? skin;
  const _TalkingJaw({
    required this.child,
    required this.size,
    required this.viseme,
    this.split = 0.64,
    this.scale = 1.0,
    this.skin,
  });

  @override
  Widget build(BuildContext context) {
    final v = viseme;
    if (v == null) return SizedBox(width: size, height: size, child: child);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(child: child),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _MouthPainter(v, split, scale, skin),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MouthPainter extends CustomPainter {
  final _Viseme v;
  final double split;
  final double scale;
  final Color? skin;
  const _MouthPainter(this.v, this.split, this.scale, this.skin);

  @override
  void paint(Canvas canvas, Size size) {
    final box = size.width;
    final cx = box / 2;
    final cy = box * split;
    // پوشاندنِ دهانِ ثابتِ ایموجی با رنگ پوست (لبه‌ی نرم تا لکه دیده نشود)
    if (skin != null) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx, cy), width: box * 0.31, height: box * 0.125),
          Paint()
            ..color = skin!
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, box * 0.008));
    }
    final s = box * scale;
    final hw = s * v.w / 2;
    final oh = s * v.open;
    // گوشه‌ها در لبخند بالاتر می‌روند
    final cornerY = cy - s * 0.030 * v.smile;
    final sd = s * 0.020 + s * 0.030 * v.smile; // عمقِ خمِ لب‌ها
    final topCtrl = cornerY + 2 * sd;
    final botCtrl = topCtrl + 2 * oh + s * 0.012;
    final path = Path()
      ..moveTo(cx - hw, cornerY)
      ..quadraticBezierTo(cx, topCtrl, cx + hw, cornerY)
      ..quadraticBezierTo(cx, botCtrl, cx - hw, cornerY)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF4A1414));
    // دندانِ بالا فقط وقتی دهان کمی بازتر است
    if (oh > s * 0.035) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
          Rect.fromLTWH(cx - hw, cornerY, hw * 2, (topCtrl - cornerY) / 2 + oh * 0.28),
          Paint()..color = Colors.white.withOpacity(0.92));
      canvas.restore();
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF9C3F38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_MouthPainter o) =>
      o.v.w != v.w ||
      o.v.open != v.open ||
      o.v.smile != v.smile ||
      o.split != split ||
      o.scale != scale ||
      o.skin != skin;
}

// ═══════════════ دهانِ دقیقِ ایموجی (تحلیلِ پیکسلی) ═══════════════
// ایموجی یک‌بار در یک تصویر رسم می‌شود؛ جای واقعیِ دهانش از روی پیکسل‌ها پیدا و پاک
// می‌شود و دهانِ متحرک دقیقاً همان‌جا، هم‌اندازه و هم‌رنگِ دهانِ اصلی کشیده می‌شود.
// اگر تحلیل ممکن نبود (ایموجیِ غیرانسانی و …) همان روشِ قبلی استفاده می‌شود.

bool _humanFaceEmoji(String e) {
  final r = e.runes.toList();
  if (r.isEmpty) return false;
  final c = r.first;
  return (c >= 0x1F600 && c <= 0x1F64F) ||
      (c >= 0x1F910 && c <= 0x1F92F) ||
      (c >= 0x1F466 && c <= 0x1F469) ||
      (c >= 0x1F470 && c <= 0x1F478) ||
      (c >= 0x1F481 && c <= 0x1F487) ||
      (c >= 0x1F9D1 && c <= 0x1F9DD) ||
      c == 0x1F46E ||
      c == 0x1F575 ||
      c == 0x1F9B8 ||
      c == 0x1F9B9;
}

/// حالتِ دهان در یک لحظه: بازشدگیِ فک، گردیِ لب («او») و لبخند؛ همه ۰..۱
class _Talk {
  final double open;
  final double round;
  final double smile;
  const _Talk(this.open, this.round, this.smile);
  static const _Talk rest = _Talk(0, 0, 0.5);
}

class _EmojiFace {
  final ui.Image image; // ایموجی بدونِ دهان
  final double cx, cy; // مرکزِ دهانِ اصلی (نسبت از ۰ تا ۱)
  final double w; // عرضِ دهانِ اصلی
  final double stroke; // ضخامتِ خطِ لب
  final double depth; // عمقِ خمِ لبخند
  final Color lip;
  const _EmojiFace({
    required this.image,
    required this.cx,
    required this.cy,
    required this.w,
    required this.stroke,
    required this.depth,
    required this.lip,
  });
}

final Map<String, Future<_EmojiFace?>> _emojiFaceCache = {};

Future<_EmojiFace?> _emojiFaceFor(String emoji) =>
    _emojiFaceCache.putIfAbsent(emoji, () => _buildEmojiFace(emoji));

/// برچسب‌گذاریِ اجزای هم‌بندِ یک ماسکِ n×n؛ اندازه‌ی هر جزء (به ترتیبِ برچسب از ۱) در sizes می‌آید.
int _labelCells(Uint8List mask, int n, Int32List lab, List<int> sizes) {
  final stack = Int32List(n * n);
  var id = 0;
  for (var s0 = 0; s0 < n * n; s0++) {
    if (mask[s0] == 0 || lab[s0] != 0) continue;
    id++;
    var sp = 0;
    var size = 0;
    stack[sp++] = s0;
    lab[s0] = id;
    while (sp > 0) {
      final c = stack[--sp];
      size++;
      final x = c % n;
      if (x > 0 && mask[c - 1] != 0 && lab[c - 1] == 0) {
        lab[c - 1] = id;
        stack[sp++] = c - 1;
      }
      if (x < n - 1 && mask[c + 1] != 0 && lab[c + 1] == 0) {
        lab[c + 1] = id;
        stack[sp++] = c + 1;
      }
      if (c >= n && mask[c - n] != 0 && lab[c - n] == 0) {
        lab[c - n] = id;
        stack[sp++] = c - n;
      }
      if (c < n * (n - 1) && mask[c + n] != 0 && lab[c + n] == 0) {
        lab[c + n] = id;
        stack[sp++] = c + n;
      }
    }
    sizes.add(size);
  }
  return id;
}

Future<_EmojiFace?> _buildEmojiFace(String emoji) async {
  try {
    const px = 256; // اندازه‌ی تصویر
    const n = 128; // شبکه‌ی تحلیل (هر خانه ۲×۲ پیکسل)
    const st = 2;

    // ۱) رسمِ ایموجی با همان فونتِ سیستم
    final rec = ui.PictureRecorder();
    final cv = Canvas(rec, Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()));
    final tp = TextPainter(
      text: TextSpan(
          text: emoji,
          style: const TextStyle(fontSize: px * 0.83, height: 1.0)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(cv, Offset((px - tp.width) / 2, (px - tp.height) / 2));
    final img = await rec.endRecording().toImage(px, px);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bd == null) return null;
    final src = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
    int off(int c) => (((c ~/ n) * st) * px + (c % n) * st) * 4;

    // ۲) رنگِ پوست = پرتکرارترین رنگِ گرم و سیر
    final acc = <int, List<int>>{};
    for (var c = 0; c < n * n; c++) {
      final o = off(c);
      if (src[o + 3] < 250) continue;
      final r = src[o], g = src[o + 1], b = src[o + 2];
      final mx = math.max(r, math.max(g, b));
      final mn = math.min(r, math.min(g, b));
      if (mx < 140 || r != mx || g < b) continue;
      final d = mx - mn;
      final sat = d / mx;
      if (sat < 0.25 || sat > 0.85) continue;
      if ((g - b) / d >= 0.84) continue;
      final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
      final e = acc.putIfAbsent(key, () => [0, 0, 0, 0]);
      e[0]++;
      e[1] += r;
      e[2] += g;
      e[3] += b;
    }
    List<int>? top;
    for (final e in acc.values) {
      if (top == null || e[0] > top[0]) top = e;
    }
    if (top == null || top[0] < 300) return null;
    final sr = top[1] ~/ top[0], sg = top[2] ~/ top[0], sb = top[3] ~/ top[0];

    // ۳) بزرگ‌ترین ناحیه‌ی هم‌رنگِ پوست = صورت
    final skin = Uint8List(n * n);
    for (var c = 0; c < n * n; c++) {
      final o = off(c);
      if (src[o + 3] < 250) continue;
      final dr = src[o] - sr, dg = src[o + 1] - sg, db = src[o + 2] - sb;
      if (dr * dr + dg * dg + db * db < 3600) skin[c] = 1;
    }
    final lab = Int32List(n * n);
    final sizes = <int>[];
    final cn = _labelCells(skin, n, lab, sizes);
    if (cn == 0) return null;
    var bestId = 1;
    for (var k = 1; k <= cn; k++) {
      if (sizes[k - 1] > sizes[bestId - 1]) bestId = k;
    }
    var fx0 = n, fx1 = -1, fy0 = n, fy1 = -1;
    final nonBig = Uint8List(n * n);
    for (var c = 0; c < n * n; c++) {
      if (lab[c] == bestId) {
        final x = c % n, y = c ~/ n;
        if (x < fx0) fx0 = x;
        if (x > fx1) fx1 = x;
        if (y < fy0) fy0 = y;
        if (y > fy1) fy1 = y;
      } else {
        nonBig[c] = 1;
      }
    }
    if (fx1 < 0) return null;
    final fw = fx1 - fx0 + 1, fh = fy1 - fy0 + 1;
    final fcx = (fx0 + fx1) / 2;

    // ۴) حفره‌های داخلِ صورت (چشم، بینی، دهان) = اجزای غیرپوست که به لبه‌ی تصویر نمی‌رسند
    final hl = Int32List(n * n);
    final hs = <int>[];
    final hn = _labelCells(nonBig, n, hl, hs);
    final border = <int>{};
    for (var i = 0; i < n; i++) {
      border.add(hl[i]);
      border.add(hl[(n - 1) * n + i]);
      border.add(hl[i * n]);
      border.add(hl[i * n + n - 1]);
    }
    final area = List<int>.filled(hn + 1, 0);
    final x0s = List<int>.filled(hn + 1, n);
    final x1s = List<int>.filled(hn + 1, -1);
    final y0s = List<int>.filled(hn + 1, n);
    final y1s = List<int>.filled(hn + 1, -1);
    for (var c = 0; c < n * n; c++) {
      final k = hl[c];
      if (k == 0) continue;
      final x = c % n, y = c ~/ n;
      area[k]++;
      if (x < x0s[k]) x0s[k] = x;
      if (x > x1s[k]) x1s[k] = x;
      if (y < y0s[k]) y0s[k] = y;
      if (y > y1s[k]) y1s[k] = y;
    }

    // ۵) دهان = پایین‌ترین حفره‌ی پهن که وسطِ صورت و در نیمه‌ی پایینِ آن است
    var mid = 0;
    var bestY = -1.0;
    for (var k = 1; k <= hn; k++) {
      if (border.contains(k)) continue;
      final cw = x1s[k] - x0s[k] + 1;
      final ccx = (x0s[k] + x1s[k]) / 2;
      final ccy = (y0s[k] + y1s[k]) / 2;
      if (area[k] < 40 || cw < 12) continue;
      if ((ccx - fcx).abs() > fw * 0.18) continue;
      if (ccy < fy0 + fh * 0.45) continue;
      if (ccy > bestY) {
        bestY = ccy;
        mid = k;
      }
    }
    if (mid == 0) return null;
    final mx0 = x0s[mid], mx1 = x1s[mid], my0 = y0s[mid], my1 = y1s[mid];
    final mcw = mx1 - mx0 + 1, mch = my1 - my0 + 1;

    // رنگِ لب: میانگینِ پیکسل‌های تیره‌ی دهان
    var lr = 0, lg = 0, lb = 0, lc = 0;
    for (var c = 0; c < n * n; c++) {
      if (hl[c] != mid) continue;
      final o = off(c);
      if (src[o] + src[o + 1] + src[o + 2] < 450) {
        lr += src[o];
        lg += src[o + 1];
        lb += src[o + 2];
        lc++;
      }
    }
    final lip = lc >= 5
        ? Color.fromARGB(255, lr ~/ lc, lg ~/ lc, lb ~/ lc)
        : const Color(0xFF7A5048);

    // ۶) پاک‌کردنِ دهانِ اصلی (با کمی حاشیه برای لبه‌های نرم)
    final er = Uint8List(n * n);
    for (var y = math.max(0, my0 - 2); y <= math.min(n - 1, my1 + 2); y++) {
      for (var x = math.max(0, mx0 - 2); x <= math.min(n - 1, mx1 + 2); x++) {
        var hit = false;
        for (var dy = -2; dy <= 2 && !hit; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            final yy = y + dy, xx = x + dx;
            if (yy < 0 || yy >= n || xx < 0 || xx >= n) continue;
            if (hl[yy * n + xx] == mid) {
              hit = true;
              break;
            }
          }
        }
        if (hit) er[y * n + x] = 1;
      }
    }
    final outPx = Uint8List.fromList(src);
    for (var y = 0; y < px; y++) {
      for (var x = 0; x < px; x++) {
        if (er[(y >> 1) * n + (x >> 1)] == 0) continue;
        final o = (y * px + x) * 4;
        outPx[o] = sr;
        outPx[o + 1] = sg;
        outPx[o + 2] = sb;
        outPx[o + 3] = 255;
      }
    }
    final comp = Completer<ui.Image>();
    ui.decodeImageFromPixels(outPx, px, px, ui.PixelFormat.rgba8888, comp.complete);
    final clean = await comp.future;

    final wRatio = mcw / n;
    final stroke = ((area[mid] / (mcw * 1.15)) / n).clamp(0.025, 0.045).toDouble();
    final depth = math.max(0.0, math.min(mch / n - stroke, wRatio * 0.3));
    return _EmojiFace(
      image: clean,
      cx: (mx0 + mx1 + 1) / 2 / n,
      cy: (my0 + my1 + 1) / 2 / n,
      w: wRatio,
      stroke: stroke,
      depth: depth,
      lip: lip,
    );
  } catch (_) {
    return null;
  }
}

/// ایموجی (بدونِ دهان) + دهانِ متحرکِ لبخند/«او»/باز/«ای» دقیقاً روی جای دهانِ اصلی.
class _EmojiFacePainter extends CustomPainter {
  final _EmojiFace f;
  final _Talk t;
  const _EmojiFacePainter(this.f, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width, H = size.height;
    canvas.save();
    // تکانِ خیلی ظریفِ سر هم‌زمان با بازشدنِ دهان
    canvas.translate(0, t.open * W * 0.008);
    canvas.drawImageRect(
      f.image,
      Rect.fromLTWH(0, 0, f.image.width.toDouble(), f.image.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.high,
    );

    final cx = f.cx * W, cy = f.cy * H;
    final mw = f.w * W;
    final sw = f.stroke * W;
    final wf = 1 + 0.18 * (t.smile - 0.5) - 0.40 * t.round + 0.08 * t.open;
    final hw = mw * wf / 2;
    final depth = f.depth * W * (0.45 + 1.1 * t.smile) * (1 - 0.7 * t.round);
    final cornerY = cy - depth / 2;
    final upperMid = cy + depth / 2 - t.open * mw * 0.04;
    final openH = mw * 0.62 * t.open;
    final lowerMid = upperMid + openH;

    final lipPaint = Paint()
      ..color = f.lip
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final upper = Path()
      ..moveTo(cx - hw, cornerY)
      ..quadraticBezierTo(cx, 2 * upperMid - cornerY, cx + hw, cornerY);

    if (openH < 0.6) {
      // بسته: فقط یک خطِ لبخند، مثلِ خودِ ایموجی
      canvas.drawPath(upper, lipPaint);
      canvas.restore();
      return;
    }

    final mouth = Path()
      ..moveTo(cx - hw, cornerY)
      ..quadraticBezierTo(cx, 2 * upperMid - cornerY, cx + hw, cornerY)
      ..quadraticBezierTo(cx, 2 * lowerMid - cornerY, cx - hw, cornerY)
      ..close();

    canvas.save();
    canvas.clipPath(mouth);
    canvas.drawPath(
        mouth, Paint()..color = Color.lerp(f.lip, const Color(0xFF1E0A0A), 0.55)!);
    // دندانِ بالا
    if (t.round < 0.7 && openH > mw * 0.10) {
      canvas.drawRect(
          Rect.fromLTRB(cx - hw, cornerY - 2, cx + hw, upperMid + openH * 0.30),
          Paint()..color = Colors.white.withOpacity(0.95));
    }
    // زبان
    if (openH > mw * 0.22) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx, lowerMid - openH * 0.18),
              width: hw * 1.2,
              height: openH * 0.55),
          Paint()..color = const Color(0xFFE0675D));
    }
    canvas.restore();
    canvas.drawPath(mouth, lipPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EmojiFacePainter o) =>
      o.f != f ||
      o.t.open != t.open ||
      o.t.round != t.round ||
      o.t.smile != t.smile;
}

class _EmojiTalkingFace extends StatefulWidget {
  final String emoji;
  final double size;
  final _Talk? talk; // null = ساکت
  final Widget fallback; // روشِ قبلی؛ وقتی تحلیلِ ایموجی ممکن نبود
  const _EmojiTalkingFace({
    required this.emoji,
    required this.size,
    required this.talk,
    required this.fallback,
  });

  @override
  State<_EmojiTalkingFace> createState() => _EmojiTalkingFaceState();
}

class _EmojiTalkingFaceState extends State<_EmojiTalkingFace> {
  _EmojiFace? _face;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_EmojiTalkingFace old) {
    super.didUpdateWidget(old);
    if (old.emoji != widget.emoji) {
      _face = null;
      _load();
    }
  }

  Future<void> _load() async {
    final e = widget.emoji;
    final f = _humanFaceEmoji(e) ? await _emojiFaceFor(e) : null;
    if (!mounted || e != widget.emoji) return;
    setState(() => _face = f);
  }

  @override
  Widget build(BuildContext context) {
    final f = _face;
    if (f == null) return widget.fallback;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _EmojiFacePainter(f, widget.talk ?? _Talk.rest),
      ),
    );
  }
}

/// انتخابِ عکس از گالری + برشِ دایره‌ای (جابه‌جا و زوم کن) برای آواتارِ کوچک.
/// خروجی: avatar = PNG به‌صورتِ base64 و original = عکسِ اصلیِ بدونِ برش (برای ویدیو کالِ تمام‌قاب)؛ یا null.
Future<({String avatar, Uint8List original})?> _pickPersonaPhoto(
    BuildContext context) async {
  Uint8List? bytes;
  try {
    final res = await FilePicker.platform
        .pickFiles(type: FileType.image, withData: true);
    bytes = res?.files.isEmpty ?? true ? null : res!.files.first.bytes;
  } catch (_) {
    bytes = null;
  }
  if (bytes == null || !context.mounted) return null;
  final avatar = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AvatarCropDialog(bytes: bytes!),
  );
  if (avatar == null) return null;
  return (avatar: avatar, original: bytes);
}

class _AvatarCropDialog extends StatefulWidget {
  final Uint8List bytes;
  const _AvatarCropDialog({required this.bytes});

  @override
  State<_AvatarCropDialog> createState() => _AvatarCropDialogState();
}

class _AvatarCropDialogState extends State<_AvatarCropDialog> {
  static const double _vp = 280;
  static const int _out = 192;
  final GlobalKey _key = GlobalKey();
  final TransformationController _tc = TransformationController();
  double? _w, _h;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final im = await decodeImageFromList(widget.bytes);
      final w = im.width.toDouble(), h = im.height.toDouble();
      im.dispose();
      final k = _vp / math.min(w, h);
      _tc.value = Matrix4.translationValues(
          -(w * k - _vp) / 2, -(h * k - _vp) / 2, 0);
      if (mounted) setState(() {
            _w = w;
            _h = h;
          });
    } catch (_) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final im = await b.toImage(pixelRatio: _out / _vp);
      final bd = await im.toByteData(format: ui.ImageByteFormat.rawRgba);
      final iw = im.width, ih = im.height;
      im.dispose();
      final jpg = bd == null
          ? null
          : encodePersonaJpeg((
              rgba: bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes),
              width: iw,
              height: ih,
            ));
      if (!mounted) return;
      Navigator.of(context).pop(jpg == null ? null : base64Encode(jpg));
    } catch (_) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final w = _w, h = _h;
    Widget body;
    if (w == null || h == null) {
      body = const SizedBox(
          width: _vp,
          height: _vp,
          child: Center(child: CircularProgressIndicator()));
    } else {
      final k = _vp / math.min(w, h);
      final cw = w * k, ch = h * k;
      body = SizedBox(
        width: _vp,
        height: _vp,
        child: Stack(
          children: [
            RepaintBoundary(
              key: _key,
              child: ClipRect(
                child: SizedBox(
                  width: _vp,
                  height: _vp,
                  child: InteractiveViewer(
                    transformationController: _tc,
                    constrained: false,
                    minScale: 1,
                    maxScale: 6,
                    boundaryMargin: EdgeInsets.zero,
                    child: SizedBox(
                      width: cw,
                      height: ch,
                      child: Image.memory(
                        widget.bytes,
                        fit: BoxFit.fill,
                        cacheWidth: w <= h
                            ? math.min(w, 1200).round()
                            : null,
                        cacheHeight: h < w
                            ? math.min(h, 1200).round()
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const IgnorePointer(
              child: CustomPaint(
                size: Size(_vp, _vp),
                painter: _CropMaskPainter(),
              ),
            ),
          ],
        ),
      );
    }
    return Dialog(
      backgroundColor: c.paper,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_tr(context, 'عکس را جابه‌جا و زوم کن', 'Move and zoom the photo'),
                style: TextStyle(
                    color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            body,
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    child: Text(_tr(context, 'لغو', 'Cancel')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: (w == null || _busy) ? null : _done,
                    child: Text(_tr(context, 'تأیید', 'OK')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CropMaskPainter extends CustomPainter {
  const _CropMaskPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect.deflate(2));
    final mask = Path.combine(
        PathOperation.difference, Path()..addRect(rect), circle);
    canvas.drawPath(mask, Paint()..color = const Color(0x99000000));
    canvas.drawPath(
        circle,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_CropMaskPainter o) => false;
}

// ───────────────────────────── انتخاب / ساخت شخصیت ─────────────────────────────

/// 🌐 Bottom Sheetِ لیستِ زبان‌ها برای تغییرِ زبانِ تمرین وسطِ ویدیو کال.
/// کدِ زبانِ انتخاب‌شده را برمی‌گرداند (یا null اگر بسته شد).
Future<String?> showCallLangSheet(
  BuildContext context, {
  required List<String> codes,
  required String current,
  required String originalCode,
  required String Function(String code) labelOf,
}) {
  final c = context.appColors;
  final fa = Localizations.localeOf(context).languageCode == 'fa';
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: c.paper,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          children: [
            Text(
              fa ? 'تغییر زبانِ تمرین' : 'Change practice language',
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              fa
                  ? 'تماس قطع نمی‌شود؛ ترجمه و صدا همین لحظه به زبانِ جدید عوض می‌شود.'
                  : 'The call stays connected; translation and voice switch to the new language right away.',
              style: TextStyle(color: c.inkSoft, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            for (final code in codes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: code == current ? c.goldSoft : c.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(ctx).pop(code),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: code == current ? c.gold : c.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              labelOf(code),
                              style: TextStyle(
                                  color: c.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (code == originalCode)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: Text(
                                fa ? 'متنِ اصلی' : 'Original',
                                style: TextStyle(
                                    color: c.inkSoft,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          if (code == current)
                            Icon(Icons.check_circle_rounded,
                                size: 20, color: c.gold),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// شناسه‌ی شخصیتِ انتخاب‌شده را برمی‌گرداند (یا null اگر فقط بسته شد).
Future<String?> showPersonaSheet(
    BuildContext context, LocalStorage ls, String activeId) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PersonaSheet(ls: ls, activeId: activeId),
  );
}

class _PersonaSheet extends StatefulWidget {
  final LocalStorage ls;
  final String activeId;
  const _PersonaSheet({required this.ls, required this.activeId});

  @override
  State<_PersonaSheet> createState() => _PersonaSheetState();
}

class _PersonaSheetState extends State<_PersonaSheet> {
  VoidCallback? _cancelTip;

  void _showTip() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _cancelTip = SpotlightTour.maybeStartVideoTour(context, 'sheet');
        }
      });

  @override
  void initState() {
    super.initState();
    _showTip();
  }

  @override
  void dispose() {
    _cancelTip?.call();
    super.dispose();
  }

  Future<void> _edit(AiPersona? initial) async {
    final res = await showModalBottomSheet<AiPersona>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PersonaEditor(initial: initial),
    );
    if (res == null || !mounted) return;
    PersonaStore.upsert(widget.ls, res);
    setState(() {});
  }

  void _delete(AiPersona p) {
    if (p.photo.isNotEmpty) unawaited(deletePersonaPhoto(p.photo));
    PersonaStore.remove(widget.ls, p.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final list = PersonaStore.all(widget.ls);
    final h = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: h * 0.86),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.cardBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _tr(context, 'هم‌صحبت هوشمند خود را انتخاب کنید', 'Choose Your AI Companion'),
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: c.inkSoft),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                children: [
                  for (final p in list)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: p.id == widget.activeId
                              ? c.gold
                              : c.cardBorder,
                          width: p.id == widget.activeId ? 2 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(context).pop(p.id),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              _EmojiAvatar(persona: p, size: 44),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        style: TextStyle(
                                            color: c.ink,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                      fa && p.roleFa.isNotEmpty
                                          ? p.roleFa
                                          : p.role,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: c.inkSoft, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: p.builtIn
                                    ? _tr(context, 'کپی و ویرایش', 'Copy & edit')
                                    : _tr(context, 'ویرایش', 'Edit'),
                                onPressed: () => _edit(p.builtIn
                                    ? p.copyWith(
                                        id: 'p${DateTime.now().microsecondsSinceEpoch}',
                                        builtIn: false,
                                        role: p.role,
                                      )
                                    : p),
                                icon: Icon(
                                    p.builtIn
                                        ? Icons.copy_outlined
                                        : Icons.edit_outlined,
                                    size: 18,
                                    color: c.teal),
                              ),
                              if (!p.builtIn)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: _tr(context, 'حذف', 'Delete'),
                                  onPressed: () => _delete(p),
                                  icon: Icon(Icons.delete_outline,
                                      size: 18, color: c.rose),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: TourTarget(id: 'vp_create', child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _edit(null),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(_tr(context, 'ایجاد هوش مصنوعی اختصاصی', 'Create Custom AI')),
                )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonaEditor extends StatefulWidget {
  final AiPersona? initial;
  const _PersonaEditor({this.initial});

  @override
  State<_PersonaEditor> createState() => _PersonaEditorState();
}

class _PersonaEditorState extends State<_PersonaEditor> {
  VoidCallback? _cancelTip;

  void _showTip() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _cancelTip = SpotlightTour.maybeStartVideoTour(context, 'editor');
        }
      });

  static const _emojis = [
    '🧑‍🏫', '👩‍🍳', '👨‍💼', '👩‍💼', '😎', '👨‍⚕️', '👩‍⚕️', '🧑‍✈️', '👩‍🎤', '🎓', '🧙', '🤖', '🐱', '🎤',
    '🙂', '😀', '😄', '🥰', '🤓', '🧐', '🤠', '🥳', '😇', '🤩', '👩‍💼', '👨‍💼', '👩‍🏫', '👨‍🍳',
    '👮', '👷', '🧑‍🚀', '🧑‍🎨', '🧑‍🔧', '🧑‍⚕️', '🦸', '🧛', '🧚', '🧞', '👽', '👻', '🐶', '🦊',
    '🐼', '🦁', '🐯', '🐸', '🐵', '🦄', '🐧', '🦉', '🐰', '🐻', '👨‍🎓', '👩‍🎓',
  ];
  static const _colors = [
    0xFF0F766E, 0xFF9A3412, 0xFF1E3A8A, 0xFF7C3AED, 0xFF0E7490, 0xFFBE123C,
    0xFF166534, 0xFF92400E,
  ];
  static const _levels = ['auto', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _personality;
  late final TextEditingController _scenario;
  late String _emoji;
  String _image = '';
  String _photo = '';
  Map<String, dynamic>? _face;
  Uint8List? _origBytes; // عکسِ اصلیِ تازه‌انتخاب‌شده (تا موقعِ «ذخیره» لب‌ها تشخیص داده شود)
  bool _saving = false;
  late final TextEditingController _emojiCtl;
  late int _color;
  late String _level;

  @override
  void initState() {
    super.initState();
    _showTip();
    final p = widget.initial;
    _name = TextEditingController(text: p?.name ?? '');
    _role = TextEditingController(text: p?.role ?? '');
    _personality = TextEditingController(text: p?.personality ?? '');
    _scenario = TextEditingController(text: p?.scenario ?? '');
    _emoji = p?.emoji ?? '🙂';
    _image = p?.image ?? '';
    _photo = p?.photo ?? '';
    _face = p?.face;
    _emojiCtl = TextEditingController(text: _emoji);
    _color = p?.color ?? _colors.first;
    _level = p?.level ?? 'auto';
  }

  @override
  void dispose() {
    _cancelTip?.call();
    _name.dispose();
    _role.dispose();
    _personality.dispose();
    _scenario.dispose();
    _emojiCtl.dispose();
    super.dispose();
  }

  void _setEmoji(String e) {
    _emoji = e;
    _emojiCtl.value = TextEditingValue(
      text: e,
      selection: TextSelection.collapsed(offset: e.length),
    );
  }

  /// هر ایموجیِ دلخواه از کیبورد: همیشه آخرین ایموجیِ تایپ‌شده می‌ماند
  void _onEmojiTyped(String v) {
    if (v.isEmpty) return;
    final last = v.characters.last.toString();
    if (RegExp(r'^[A-Za-z0-9\s]').hasMatch(last)) {
      setState(() => _setEmoji(_emoji));
      return;
    }
    setState(() => _setEmoji(last));
  }

  /// ۰ = انسان، ۱ = سگ، ۲ = گربه، null = انصراف
  Future<int?> _askFaceKind() => showDialog<int>(
        context: context,
        builder: (d) => SimpleDialog(
          title: Text(
              _tr(context, 'چهره‌ی انسان پیدا نشد. این عکسِ چیست؟',
                  'No human face found. What is in this photo?'),
              style: const TextStyle(fontSize: 15)),
          children: [
            for (final k in [
              (1, _tr(context, '🐶 سگ', '🐶 Dog')),
              (2, _tr(context, '🐱 گربه', '🐱 Cat')),
              (0, _tr(context, '🧑 انسان', '🧑 Human')),
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(d, k.$1),
                child: Text(k.$2),
              ),
          ],
        ),
      );

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    final base = widget.initial;
    var photo = _photo;
    var face = _face;
    final orig = _origBytes;
    if (_image.isEmpty) {
      if (_photo.isNotEmpty) unawaited(deletePersonaPhoto(_photo));
      photo = '';
      face = null;
    } else if (orig != null) {
      // 👄 عکسِ تازه: لب‌ها خودکار تشخیص داده می‌شوند (آفلاین، روی گوشی)
      setState(() => _saving = true);
      var r = await detectPersonaFace(orig);
      if (!mounted) return;
      // 👄 لبِ انسان پیدا شد → همه‌چیز خودکار است. فقط وقتی پیدا نشد
      // (حیوان یا عکسِ نامشخص) نوع پرسیده و جای دهان دستی مشخص می‌شود.
      if (r != null && r.face.containsKey('manual')) {
        final kind = await _askFaceKind();
        final bytes =
            kind == null ? null : await loadPersonaPhotoBytes(r.file);
        if (!mounted) return;
        final marked = bytes == null
            ? null
            : await editPersonaMouth(context, bytes, r.face, kind: kind!);
        if (!mounted) return;
        if (marked != null) {
          r = (file: r.file, face: marked);
        } else {
          unawaited(deletePersonaPhoto(r.file));
          r = null;
        }
      }
      if (_photo.isNotEmpty) unawaited(deletePersonaPhoto(_photo));
      if (r != null) {
        photo = r.file;
        face = Map<String, dynamic>.from(r.face);
      } else {
        photo = '';
        face = null;
        if (!kIsWeb) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content: Text(_tr(
                context,
                'لب‌ها در این عکس پیدا نشد؛ برای تماسِ تمام‌قاب یک عکسِ روبه‌رو و واضح انتخاب کن.',
                'Could not find the lips in this photo. Pick a clear, front-facing photo for the full-screen call.')),
          ));
        }
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(AiPersona(
      id: (base != null && !base.builtIn)
          ? base.id
          : 'p${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      emoji: _emoji,
      image: _image,
      photo: photo,
      face: face,
      color: _color,
      role: _role.text.trim(),
      personality: _personality.text.trim(),
      scenario: _scenario.text.trim(),
      level: _level,
    ));
  }

  Widget _field(AppThemeColorsExt c, TextEditingController ctl, String label,
      String hint,
      {int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctl,
        minLines: lines,
        maxLines: lines + 1,
        onChanged: (_) => setState(() {}),
        style: TextStyle(color: c.ink, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: TextStyle(color: c.inkSoft.withOpacity(0.55), fontSize: 12),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: c.cardBorder),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final preview = AiPersona(
        id: 'x', name: _name.text, emoji: _emoji, image: _image, color: _color);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9),
        decoration: BoxDecoration(
          color: c.paper,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              Row(
                children: [
                  _EmojiAvatar(persona: preview, size: 46),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.initial == null
                          ? _tr(context, 'شخصیتِ جدید', 'New persona')
                          : _tr(context, 'ویرایشِ شخصیت', 'Edit persona'),
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _field(c, _name, _tr(context, 'اسم', 'Name'), 'Emma'),
              _field(
                c,
                _role,
                _tr(context, 'نقش (به انگلیسی بهتره)', 'Role'),
                'a friendly waiter in an Italian restaurant',
              ),
              _field(
                c,
                _personality,
                _tr(context, 'شخصیت و لحن', 'Personality & tone'),
                'funny, patient, speaks slowly',
              ),
              _field(
                c,
                _scenario,
                _tr(context, 'موقعیتِ مکالمه', 'Situation'),
                'I am a tourist ordering dinner',
                lines: 2,
              ),
              Text(_tr(context, 'عکس (اختیاری)', 'Photo (optional)'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 6),
              Row(
                children: [
                  TourTarget(id: 'vp_gallery', child: OutlinedButton.icon(
                    onPressed: () async {
                      final r = await _pickPersonaPhoto(context);
                      if (r != null && mounted) {
                        setState(() {
                          _image = r.avatar;
                          _origBytes = r.original;
                        });
                      }
                    },
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(_tr(context, 'انتخاب از گالری', 'Pick from gallery')),
                  )),
                  if (_image.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        _image = '';
                        _origBytes = null;
                      }),
                      child: Text(_tr(context, 'حذف عکس', 'Remove')),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(_tr(context, 'ایموجی', 'Avatar'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 84,
                  child: TextField(
                    controller: _emojiCtl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 30),
                    onChanged: _onEmojiTyped,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: c.gold, width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: c.gold, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in _emojis)
                    GestureDetector(
                      onTap: () => setState(() => _setEmoji(e)),
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _emoji == e ? c.gold : c.cardBorder,
                            width: _emoji == e ? 2 : 1,
                          ),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(_tr(context, 'رنگ', 'Color'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final col in _colors)
                    GestureDetector(
                      onTap: () => setState(() => _color = col),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Color(col),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == col ? c.ink : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(_tr(context, 'سطحِ زبانِ شخصیت', 'Language level'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final l in _levels)
                    ChoiceChip(
                      label: Text(
                        l == 'auto' ? _tr(context, 'خودکار', 'Auto') : l,
                        style: TextStyle(
                            fontSize: 12,
                            color: _level == l ? c.headerTo : c.ink),
                      ),
                      selected: _level == l,
                      selectedColor: c.gold,
                      backgroundColor: Colors.white,
                      onSelected: (_) => setState(() => _level = l),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(_tr(context, 'انصراف', 'Cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.teal,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _name.text.trim().isEmpty ? null : _save,
                      child: Text(_tr(context, 'ذخیره', 'Save')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── پنلِ ویدیو کال ─────────────────────────────

enum _Phase { ringing, ready, recording, transcribing, thinking, speaking, error }

class SpeakingCallPanel extends ConsumerStatefulWidget {
  final AiPersona persona;

  /// زبانِ تمرین (کدِ دو حرفی) و نامِ انگلیسی‌اش
  final String langCode;
  final String langName;

  /// بعد از «وصل شدن»؛ متنِ سلامِ شخصیت (یا null)
  final Future<String?> Function() onConnected;

  /// جملهٔ کاربر → پاسخ + اصلاحات. [retry] = تلاشِ دوباره برای همان پیامِ ناموفق.
  final Future<CallTurn?> Function(String text, bool retry) onUserSaid;
  final VoidCallback onEnd;

  /// «راهنما (چی بگم؟)»: جمله‌ی انتخاب‌شده را برمی‌گرداند (یا null).
  final Future<String?> Function()? onHint;

  /// «تماس مجدد» بعد از قطع تماس.
  final VoidCallback? onRedial;

  /// «ادامه‌ی تماس» بعد از قطع تماس (جایگزینِ «رفتن به چت»): میزبان همان گفتگو را با آخرین جمله‌ی AI
  /// دوباره وصل می‌کند. null = همان «رفتن به چت» (onEnd).
  final VoidCallback? onContinue;

  /// true = بدونِ زنگ خوردن و بلافاصله وصل شود (ادامه‌ی تماس).
  final bool resume;

  /// گفتگوی قبلی (قدیمی‌ها کمرنگ، آخرین جمله‌ی AI پررنگ) برای صفحه‌ی «ادامه‌ی تماس / تماس مجدد».
  final List<CallPastLine> pastLines;

  /// true = بدونِ وصل شدن، مستقیم صفحه‌ی «تماس پایان یافت» با دو دکمه‌ی «ادامه‌ی تماس» و «تماس مجدد»
  /// (بعد از زنگِ گوشی / بیرون رفتن از اپ).
  final bool startEnded;

  /// true = بعد از هر نوبتِ AI، «راهنما» خودکار زده می‌شود و جمله‌ی بعدی برای خواندن نشان داده می‌شود.
  final bool autoHint;

  /// زبانِ گفتنِ کاربر برای هر جمله‌ی راهنما (STT و صدای تصحیح) + تشخیصِ سخت‌گیریِ کم.
  /// null = همه‌چیز به [langCode] (رفتارِ قبلی). فقط تمرینِ چندزبانه‌ی لغات از آن استفاده می‌کند.
  final String Function(String target)? listenLang;

  /// بعد از هر نوبتِ AI صدا زده می‌شود؛ اگر نوبتِ بعدیِ AI (بدونِ منتظر ماندن برای کاربر) را
  /// برگرداند، بلافاصله گفته می‌شود (برای داستان‌خوانیِ جمله‌به‌جمله). null = منتظرِ کاربر.
  final Future<CallTurn?> Function()? onAiContinue;

  /// حداقلِ شباهتِ کلمه‌به‌کلمه برای «درست» بودنِ خواندنِ جمله‌ی راهنما (پیش‌فرض ۰٫۸).
  final double practiceMatchRatio;

  /// وقتی کاربر دکمه‌ی CC را روشن/خاموش می‌کند (تمرینِ لغات از آن برای مخفی کردنِ لغت در لیست استفاده می‌کند).
  final ValueChanged<bool>? onCcChanged;

  /// زیرنویسِ زبانِ مادری برای یک جمله‌ی نمایش‌داده‌شده. تمرین در زبانِ دیگر (مثلاً آلمانی) باید
  /// همان ترجمه‌ی متنِ اصلی (و ↻ی کاربر) را نشان دهد، نه ترجمه‌ی دوباره‌ی جمله‌ی آلمانی.
  /// null برگرداند = رفتارِ پیش‌فرض.
  final Future<String?> Function(String shown, String native)? nativeTr;

  /// ⇄ «جابجایی نقش‌ها» (فقط حالتِ تمرین): میزبان نقش‌ها را عوض و ایندکس‌هایش را ریست می‌کند؛
  /// پنل بدونِ قطعِ تماس و بدونِ زنگ‌خوردن، همان لحظه از اول با نقش‌های جدید شروع می‌کند.
  /// null = دکمه نمایش داده نمی‌شود.
  final VoidCallback? onSwapRoles;

  /// 🎧 فقط داستان‌ساز: وقتی در «فقط گوش بده» دوربینِ خودم روشن است، ⇄ ردیفِ دکمه‌ها
  /// جای «من» را بین کادرِ بالا و پایین عوض می‌کند (به‌جای [onSwapRoles]).
  final bool swapMovesMe;

  /// 🌐 «تغییر زبان» (فقط حالتِ تمرین): میزبان لیستِ زبان‌ها را در Bottom Sheet نشان می‌دهد،
  /// ترجمه‌ها را آماده و زبانِ تمرین را عوض می‌کند و اگر زبان عوض شد true برمی‌گرداند.
  /// پنل بدونِ قطعِ تماس، همان لحظه جمله‌ی جاری را با ترجمه و صدای زبانِ جدید ادامه می‌دهد.
  /// null = دکمه نمایش داده نمی‌شود.
  final Future<bool> Function()? onChangeLang;

  /// ✎ «تغییر اواتار/شخصیت» روی اسمِ بالای ویدیو (فقط حالتِ تمرین): میزبان همان Bottom Sheetِ
  /// انتخابِ شخصیت را باز می‌کند؛ تماس قطع و جمله‌ی جاری ریست نمی‌شود (شخصیت از widget.persona خوانده می‌شود).
  /// null = چیپ نمایش داده نمی‌شود.
  final Future<void> Function()? onPickPersona;

  /// 📝 تمرینِ لغات: true = این جمله‌ی هدف یک «جمله‌ی مثال» است و با CC روشن ترجمه‌اش
  /// (به زبانِ مادری) زیرش نشان داده می‌شود. معنیِ خودِ لغت هرگز ترجمه نمی‌شود.
  final bool Function(String target)? isExample;

  /// 🎧 «فقط گوش بده»: AI کلِ مکالمه/لغات را خودش می‌خواند (با [onAiContinue])؛ میکروفون و نوشتن
  /// و چکِ تلفظ نیست. ▶/⏸ وسطِ صفحه، ◀ ▶ جمله‌ی قبلی/بعدی؛ آخر که رسید تماس تمام می‌شود.
  final bool listenMode;

  /// 🎧 دکمه‌ی کنارِ ⇄ در ویدیو کال: رفتن به/برگشت از «فقط گوش بده» بدونِ قطعِ تماس.
  /// میزبان باید با setState حالتش را عوض کند؛ پنل بعد از آن خودش دوباره وصل می‌شود.
  final VoidCallback? onToggleListen;

  /// 🔁 «آخرِ داستان»: بعد از هر نوبتِ AI پرسیده می‌شود؛ true = متن تمام شده و چیزی برای گفتن/خواندن
  /// نمانده. همراهِ [onAutoRestart] پنل بعد از مکثِ کوتاه خودکار از اول شروع می‌کند (بدونِ قطعِ دستیِ کاربر).
  final bool Function()? isFinished;

  /// 🔁 شروعِ دوباره‌ی خودکار از اول (فقط وقتی [isFinished] true شد و کاربر قطع نکرده است).
  final VoidCallback? onAutoRestart;

  const SpeakingCallPanel({
    super.key,
    required this.persona,
    required this.langCode,
    required this.langName,
    required this.onConnected,
    required this.onUserSaid,
    required this.onEnd,
    this.onHint,
    this.onRedial,
    this.onContinue,
    this.resume = false,
    this.pastLines = const [],
    this.startEnded = false,
    this.autoHint = false,
    this.listenLang,
    this.onAiContinue,
    this.practiceMatchRatio = 0.8,
    this.onCcChanged,
    this.nativeTr,
    this.onSwapRoles,
    this.swapMovesMe = false,
    this.onChangeLang,
    this.onPickPersona,
    this.isExample,
    this.listenMode = false,
    this.onToggleListen,
    this.isFinished,
    this.onAutoRestart,
  });

  @override
  ConsumerState<SpeakingCallPanel> createState() => _SpeakingCallPanelState();
}

class _SpeakingCallPanelState extends ConsumerState<SpeakingCallPanel>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final AudioRecorder _rec = AudioRecorder();
  final ValueNotifier<double> _level = ValueNotifier<double>(0);
  final TextEditingController _typeCtl = TextEditingController();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();
  late final SpeechController _ctl =
      ref.read(speechControllerProvider.notifier);

  _Phase _phase = _Phase.ringing;
  // سطحِ صدا را خودمان با تایمر می‌خوانیم (onAmplitudeChanged در بعضی نسخه‌ها
  // استریمِ تک‌مشترک می‌دهد و بار دوم «Stream has already been listened to» می‌داد)
  Timer? _ampSub;
  StreamSubscription<NativeEvent>? _dlSub;
  Timer? _clock;
  int _secs = 0;
  int _turn = 0; // هر بار که «نوبت» عوض می‌شود زیاد می‌شود (قطعِ حرفِ AI)
  bool _closed = false;
  bool _stopping = false;
  bool _ended = false; // کاربر دکمه‌ی قطع را زد؛ در همین صفحه می‌مانیم
  bool _hintLoading = false;
  bool _langBusy = false; // 🌐 در حال انتخاب/آماده‌سازیِ زبانِ جدید (تماس برقرار می‌ماند)
  int _swapGen = 0; // هر بار «جابجایی نقش» زده شود زیاد می‌شود (نتیجه‌ی تشخیصِ گفتارِ قدیمی دور ریخته شود)
  DateTime _thinkAt = DateTime.now(); // شروعِ «در حال فکر کردن» (برای پیامِ اتصال)
  bool _cc = true; // زیرنویس (CC) — پیش‌فرض روشن (کاربر می‌تواند خاموش کند)
  bool _endCc = false; // صفحه‌ی «تماس پایان یافت»: ترجمه‌ی جمله‌های آخر
  final Map<String, String> _trCache = {}; // متن → ترجمه به زبانِ مادری
  final List<_CcEntry> _hist = []; // تاریخچه‌ی زیرنویس
  final ScrollController _ccScroll = ScrollController();
  final FocusNode _typeFocus = FocusNode();
  final GlobalKey _videoKey = GlobalKey();
  final Set<String> _trBusy = {};
  StreamSubscription<void>? _pinSub;

  bool _handsFree = true;
  // 🎯 چک کردنِ تلفظ با STT (فقط حالتِ تمرین). خاموش = بدونِ چک، مکالمه پشتِ سرهم ادامه دارد.
  bool _checkPron = false; // پیش‌فرض خاموش (کاربر می‌تواند روشن کند)
  bool _muted = false;
  bool _showTyping = false;

  String _aiLine = '';
  String _heard = '';
  // 🎯 تمرینِ خواندنِ جمله‌ی «راهنما»: پاسخِ AI نگه داشته می‌شود تا کاربر جمله را بخواند
  String? _practiceTarget; // جمله‌ای که از راهنما انتخاب شده
  Future<CallTurn?>? _practiceFuture; // پاسخِ AI (از قبل گرفته‌شده و نگه‌داشته‌شده)
  String _practiceHeard = ''; // آنچه تشخیصِ گفتار شنید
  int _practiceState = 0; // 0 = منتظرِ خواندن، 1 = درست خواند، 2 = اشتباه خواند
  int _practiceTries = 0; // چندبار همین جمله را اشتباه خوانده (بعد از ۲ بار می‌رویم جلو)
  // 📨 «ارسالِ دوم»: اگر کاربر «ارسال» را بزند و تلفظی تشخیص داده نشود، بارِ اول فقط پیام می‌آید؛
  // با دومین «ارسال» روی همان جمله، جمله‌ی راهنما بدونِ تلفظ هم فرستاده می‌شود.
  String? _noVoiceFor;
  bool get _sendArmed =>
      _phase == _Phase.ready &&
      _practiceTarget != null &&
      _noVoiceFor == _practiceTarget;
  int _userRep = 0; // 🔁 چندبار کاربر همین لغت/جمله را (طبقِ دکمه‌ی تکرارِ پلیر) خوانده است
  // ◀ قبلی / بعدی ▶ در حالتِ تمرین: تاریخچه‌ی جمله‌های تمرین‌شده (بدونِ دست‌زدن به state‌ی صفحه‌های بیرونی)
  final List<_PItem> _pHist = [];
  int _pIdx = -1;
  // 🎧 حالتِ گوش‌دادن: تاریخچه‌ی جمله‌های خوانده‌شده (برای ◀ ▶) و اندیسِ جمله‌ی جاری
  final List<CallTurn> _lHist = [];
  int _lIdx = -1;
  bool _lPaused = false;
  String _recStep = 'perm'; // کدام مرحله‌ی شروعِ ضبط خطا داد (برای تشخیص)
  String _lastText = '';
  List<CallFix> _fixes = const [];
  String _info = '';
  String _error = '';
  String? _recPath;
  int _speechFrames = 0;
  int _silentFrames = 0;
  int _recFrames = 0;
  // 🔇 تشخیصِ تطبیقیِ سکوت (برای صداهای پس‌زمینه مثلِ تلویزیونِ اتاقِ دیگر)
  final List<double> _dbHist = <double>[]; // سطحِ صدای فریم‌های همین ضبط
  double _peakDb = -90; // اوجِ آهسته‌کاهندهٔ صدای خودِ کاربر

  bool _needModel = false;
  bool _dlRunning = false;
  double _dlFrac = 0;
  int _approxMb = 0;
  int _prevRepeatCycles = 0;
  int? _prevRepeatCustom; // تعدادِ تکرارِ دلخواهِ کاربر (خارج از چرخه‌ی ۲/۳/∞)

  bool get _sttSupported => !kIsWeb && NativeBridge.instance.isSupported;

  /// 👄 مدلِ Lip Sync فقط وقتی لازم است: تماسِ واقعی با صدای خودِ اپ (نه صدای گوشی)
  void _prepareLipSync() {
    if (widget.startEnded || kIsWeb || !NativeBridge.instance.isSupported) return;
    if (ref.read(sharedPrefsProvider).getString('voiceEnginePref') == 'phone') {
      return;
    }
    unawaited(NativeBridge.instance
        .ensureLipSync()
        .then((_) {}, onError: (_) {}));
    // ⚡ مدل از همین حالا بارگذاری شود تا جمله‌های اول هم لب‌خوانی داشته باشند
    unawaited(NativeTtsBridge.preload());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _neutralizeRepeat();
    _restoreCamChoice();
    _prepareLipSync();
    _showTyping = !_sttSupported;
    // CC پیش‌فرض روشن است؛ میزبان (مثلاً تمرینِ لغات) هم باید خبردار شود
    if (widget.onCcChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onCcChanged?.call(_cc);
      });
    }
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _phase != _Phase.ringing) setState(() => _secs++);
    });
    _typeFocus.addListener(() {
      if (_typeFocus.hasFocus) _keepAvatarVisible();
    });
    // ↻ی کاربر روی ترجمه‌ها (در متنِ اصلی) → زیرنویس‌ها فوراً با ترجمه‌ی جدید جایگزین شوند
    _pinSub = TranslationService.pinEvents.stream.listen((_) {
      if (mounted && !_closed) _prefetchTr(force: true);
    });
    for (final l in widget.pastLines) {
      _hist.add(_CcEntry(l.user, l.text));
    }
    if (widget.startEnded) {
      // تماسِ قبلی قطع شده بود: وصل نشو؛ مستقیم صفحه‌ی پایانِ تماس با دو دکمه
      _clock?.cancel();
      _closed = true;
      _ended = true;
      _endCc = _cc;
      _phase = _Phase.ready;
      return;
    }
    _introThenConnect();
  }

  VoidCallback? _cancelIntro;

  /// بارِ اولِ تمرینِ ویدیویی: اول تورِ راهنما، بعد وصل شدنِ تماس (تا صدا و میکروفون مزاحم نشوند).
  void _introThenConnect() {
    void go() {
      if (mounted && !_closed) unawaited(_connect(instant: widget.resume));
    }

    if (!widget.autoHint || widget.listenMode) return go();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closed) return;
      _cancelIntro =
          SpotlightTour.maybeStartVideoTour(context, 'video', onDone: go);
      if (_cancelIntro == null) go();
    });
  }

  /// موقع تایپ، صفحه را طوری نگه می‌دارد که اواتار همیشه بالای صفحه دیده شود.
  void _keepAvatarVisible() {
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      final ctx = _videoKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(ctx,
          alignment: 0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // برنامه به پس‌زمینه رفت → تماس قطع (میکروفون روشن نمی‌ماند)
    // تماسِ زنده: همان‌جا «تماس پایان یافت» با دکمه‌های ادامه/تماس مجدد؛ بقیه: مثلِ قبل
    if (state == AppLifecycleState.paused && !_closed) {
      if (widget.onContinue != null) {
        _endCallHere();
      } else {
        widget.onEnd();
      }
    }
  }

  @override
  void deactivate() {
    _keepCamChoice();
    super.deactivate();
  }

  /// 🎥 پنل دارد با یک پنلِ تازه عوض می‌شود (پایان و شروعِ دوباره): انتخابِ دوربین نگه داشته شود.
  /// فقط تا آخرِ همین فریم معتبر است؛ پس بستنِ تمرین، دوربین را برای دفعه‌ی بعد روشن نمی‌گذارد.
  void _keepCamChoice() {
    final choice = (
      selfCam: _selfCam,
      selfSecond: _selfIsSecond,
      pCam: _pCam,
      pBig: _pSelfBig,
      full: _pFull,
      cc: _cc,
      checkPron: _checkPron,
      handsFree: _handsFree,
      muted: _muted,
      corner: _pCorner,
    );
    _carry = choice;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (identical(_carry, choice)) _carry = null;
    });
  }

  void _restoreCamChoice() {
    final k = _carry;
    _carry = null;
    if (k == null) return;
    // 🔁 انتخاب‌های کاربر (CC، چکِ تلفظ، دست‌آزاد، بی‌صدا، گوشه‌ی کادرِ کوچک) با شروعِ دوباره ریست نشود
    _cc = k.cc;
    _checkPron = k.checkPron;
    _handsFree = k.handsFree;
    _muted = k.muted;
    _pCorner = k.corner;
    if (widget.startEnded) return;
    if (widget.listenMode) {
      _selfCam = k.selfCam;
      _selfIsSecond = k.selfSecond;
    } else {
      _pCam = k.pCam;
      _pSelfBig = k.pCam && k.pBig;
    }
    if (k.full) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPFull(listen: widget.listenMode);
      });
    }
  }

  @override
  void dispose() {
    _cancelIntro?.call();
    _closed = true;
    final fr = _pFullRoute;
    final fnav = _pNav;
    _pFullRoute = null;
    _pNav = null;
    if (fr != null && fnav != null) {
      scheduleMicrotask(() {
        try {
          if (fr.isActive) fnav.removeRoute(fr);
        } catch (_) {}
      });
    }
    _pDragN.dispose();
    _pTick.dispose();
    _pinSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _ampSub?.cancel();
    _dlSub?.cancel();
    _pulse.dispose();
    _level.dispose();
    _typeCtl.dispose();
    _typeFocus.dispose();
    _ccScroll.dispose();
    unawaited(_rec.dispose());
    _deleteFile(_recPath);
    try {
      _ctl.stop();
    } catch (_) {}
    _restoreRepeat();
    if (_phase == _Phase.transcribing) {
      unawaited(NativeBridge.instance.syncTranscribeCancel().catchError(
          (Object _) => <String, dynamic>{}));
    }
    super.dispose();
  }

  // ───────────── پخشِ صدا (تکرارِ پلیر خاموش می‌شود تا جواب‌ها تکرار نشوند) ─────────────
  static const List<int> _repeatOrder = [0, 2, 3, -1];

  void _neutralizeRepeat() {
    try {
      final cur = ref.read(speechControllerProvider).globalRepeat;
      final idx = _repeatOrder.indexOf(cur);
      if (idx > 0) {
        _prevRepeatCycles = idx;
        for (var i = 0; i < _repeatOrder.length - idx; i++) {
          _ctl.cycleRepeat();
        }
      } else if (idx < 0 && cur > 1) {
        _prevRepeatCustom = cur;
        _prevRepeatCycles = 0;
        _ctl.setRepeat(0);
      }
    } catch (_) {}
  }

  void _restoreRepeat() {
    try {
      final custom = _prevRepeatCustom;
      if (custom != null) {
        _prevRepeatCustom = null;
        _ctl.setRepeat(custom);
      }
      for (var i = 0; i < _prevRepeatCycles; i++) {
        _ctl.cycleRepeat();
      }
    } catch (_) {}
  }

  /// زبانِ گفتنِ کاربر برای جمله‌ی هدف (پیش‌فرض: زبانِ پنل).
  String _listenLcFor(String? target) {
    final f = widget.listenLang;
    if (f != null && target != null && target.isNotEmpty) {
      try {
        final l = f(target);
        if (l.isNotEmpty) return l;
      } catch (_) {}
    }
    return widget.langCode;
  }

  /// 🎧 هشدارِ «فقط یک صدا برای این زبان دانلود شده» فقط یک بار در هر تماس نشان داده شود
  bool _warnOneVoice = false;

  Future<void> _speak(String text, {String? lang, bool second = false}) async {
    final t = text.trim();
    // 🎥 نوبتِ خودِ من (تصویرِ زنده): AI صدا نمی‌دهد؛ منتظرِ خواندنِ من می‌ماند
    if (t.isNotEmpty && !_closed && _selfCam && second == _selfIsSecond) {
      await _waitMyTurn(t);
      return;
    }
    if (t.isEmpty || _muted || _closed) return;
    // 🎧 دو اواتار: کدام‌یک الان حرف می‌زند (بالا = شخصیت، پایین = نفرِ دوم)
    if (mounted && _speakSecond != second) setState(() => _speakSecond = second);
    final done = Completer<void>();
    var started = false;
    // مهلت روی «بی‌خبری» است نه کلِ متن؛ متنِ بلند وسطِ خواندن قطع نمی‌شود
    Timer? idle;
    final remove = _ctl.addListener((SpeechState s) {
      idle?.cancel();
      idle = Timer(const Duration(seconds: 90), () {
        if (!done.isCompleted) done.complete();
      });
      if (s.status == SpeechStatus.playing) started = true;
      if (started && s.status == SpeechStatus.idle && !done.isCompleted) {
        done.complete();
      }
    }, fireImmediately: false);
    final guard = Timer(const Duration(seconds: 8), () {
      if (!started && !done.isCompleted) done.complete();
    });
    try {
      await _ctl.stop();
      if (second) {
        // 🎧 صدای دومِ «تو»: صدای دانلودشده‌ی متفاوت با آواتار
        final distinct = await PersonaVoice.speakSecond(
            _ctl, widget.persona, t, lang ?? widget.langCode,
            secondGender: _secondP.voiceGender);
        if (!distinct && !_warnOneVoice && mounted) {
          _warnOneVoice = true;
          setState(() => _info = _tr(
              context,
              'برای این زبان فقط یک صدا نصب بود؛ صدای دوم در حال دانلود است و دفعه‌ی بعد دو صدای متفاوت می‌شنوی.',
              'Only one voice was installed for this language; a second voice is downloading, so next time you will hear two different voices.'));
        }
      } else {
        await PersonaVoice.speak(
            _ctl, widget.persona, t, lang ?? widget.langCode);
      }
      await done.future;
    } catch (_) {
    } finally {
      guard.cancel();
      idle?.cancel();
      try {
        remove();
      } catch (_) {}
    }
  }

  void _stopSpeaking() {
    _myTurnDone();
    try {
      _ctl.stop();
    } catch (_) {}
  }

  /// قطعِ تماس بدونِ رفتن به صفحه‌ی چت: فقط وضعیتِ تماس عوض می‌شود.
  void _endCallHere() {
    if (_ended) return;
    if (widget.onRedial == null) {
      widget.onEnd();
      return;
    }
    _turn++;
    _closed = true;
    _clock?.cancel();
    _ampSub?.cancel();
    _ampSub = null;
    _stopSpeaking();
    if (_phase == _Phase.recording) {
      unawaited(_rec.stop().then((p) => _deleteFile(p)));
      _level.value = 0;
    }
    if (_phase == _Phase.transcribing) {
      unawaited(NativeBridge.instance.syncTranscribeCancel().catchError(
          (Object _) => <String, dynamic>{}));
    }
    if (mounted) {
      setState(() {
        _ended = true;
        _endCc = _cc;
        _phase = _Phase.ready;
      });
    }
  }

  /// بعد از قطع تماس: شنیدن دوباره‌ی صدای شخصیت.
  Future<void> _replayAi(String text) async {
    final t = text.trim();
    if (t.isEmpty || !mounted) return;
    try {
      await _ctl.stop();
      await PersonaVoice.speak(_ctl, widget.persona, t, widget.langCode);
    } catch (_) {}
  }

  /// ⇄ جابجایی نقش‌ها با یک کلیک: تماس قطع نمی‌شود و منو/لایه‌ای باز نمی‌شود.
  /// نوبتِ جاری کنسل می‌شود، میزبان نقش‌ها را عوض می‌کند و تمرین از اول با نقش‌های جدید می‌آید.
  void _swapRoles() {
    final fn = widget.onSwapRoles;
    if (fn == null) return;
    // 🎥 داستان‌ساز / فقط گوش بده / دوربینِ من روشن: فقط جای من (بالا ↔ پایین) عوض می‌شود؛
    // دوربین و حالتِ ویدیویی دست‌نخورده می‌ماند.
    if (widget.swapMovesMe && widget.listenMode && _selfCam) {
      _flipSelfSide();
      return;
    }
    _restartPractice(fn);
  }

  // ───────────── 🎧 دو اواتار در حالتِ «فقط گوش بده» ─────────────
  static const String _kSecondKey = 'zflut-listen-second-persona-v1';
  AiPersona? _secondCache;
  bool _speakSecond = false; // true = الان اواتارِ پایین (نفرِ دوم) حرف می‌زند

  // ───────────── 🎥 «من جای اواتار»: تصویرِ زنده‌ی خودم در یکی از دو کادر ─────────────
  // فقط در «فقط گوش بده». نوبتِ من: AI حرف نمی‌زند؛ جمله روی کادرِ من می‌آید و خودم می‌خوانم.
  // پیش‌نمایشِ دوربین هیچ‌جا ذخیره/ارسال نمی‌شود.
  // 🔁 وقتی مکالمه تمام می‌شود و پنل دوباره ساخته می‌شود (redial)، «من جای اواتار» حفظ می‌شود
  static ({
    bool selfCam,
    bool selfSecond,
    bool pCam,
    bool pBig,
    bool full,
    bool cc,
    bool checkPron,
    bool handsFree,
    bool muted,
    int corner
  })? _carry;
  bool _selfCam = false;
  bool _selfIsSecond = false; // false = کادرِ بالا (نفرِ A)، true = کادرِ پایین
  Completer<void>? _selfTurn;

  /// صبر تا خودم جمله را بخوانم: دکمه‌ی «تمام» یا مهلتِ تخمینی (از روی طولِ جمله).
  Future<void> _waitMyTurn(String text) async {
    if (mounted && _speakSecond != _selfIsSecond) {
      setState(() => _speakSecond = _selfIsSecond);
    }
    _myTurnDone();
    final done = Completer<void>();
    _selfTurn = done;
    final words =
        text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    // زبان‌هایی مثلِ چینی/ژاپنی فاصله ندارند: از تعدادِ نویسه استفاده شود
    final secs = words <= 2
        ? (text.runes.length * 0.45 + 3)
        : (words * 0.6 + 3);
    final timer = Timer(
        Duration(milliseconds: (secs.clamp(4.0, 45.0) * 1000).round()), () {
      if (!done.isCompleted) done.complete();
    });
    try {
      await done.future;
    } finally {
      timer.cancel();
      if (identical(_selfTurn, done)) _selfTurn = null;
    }
  }

  void _myTurnDone() {
    final d = _selfTurn;
    if (d != null && !d.isCompleted) d.complete();
  }

  /// 🎥 روشن/خاموش کردنِ تصویرِ خودم؛ جمله‌ی جاری از اول با نقشِ جدید می‌آید.
  void _toggleSelfCam() {
    if (_closed || _ended || !mounted) return;
    if (_phase == _Phase.ringing || _hintLoading) return;
    setState(() {
      _selfCam = !_selfCam;
      _info = '';
    });
    if (_lHist.isNotEmpty) {
      unawaited(_listenGoto(_lIdx < 0 ? 0 : _lIdx));
    } else {
      _myTurnDone();
    }
  }

  /// ⇄ جای من بینِ کادرِ بالا و پایین عوض شود (نقشِ A ↔ B).
  void _flipSelfSide() {
    if (_closed || _ended || !mounted || !_selfCam) return;
    setState(() => _selfIsSecond = !_selfIsSecond);
    if (_lHist.isNotEmpty) {
      unawaited(_listenGoto(_lIdx < 0 ? 0 : _lIdx));
    } else {
      _myTurnDone();
    }
  }

  /// اواتارِ دومِ گفتگو (پایینِ کادر). پیش‌فرض: یک شخصیتِ آماده با جنسیتِ مخالفِ اواتارِ بالا.
  AiPersona get _secondP {
    final top = widget.persona;
    final c = _secondCache;
    if (c != null && c.id != top.id) return c;
    final ls = ref.read(localStorageProvider);
    AiPersona? pick;
    final saved = ls.readString(_kSecondKey);
    if (saved != null && saved.isNotEmpty && saved != top.id) {
      for (final p in PersonaStore.all(ls)) {
        if (p.id == saved) pick = p;
      }
    }
    if (pick == null) {
      final g = top.voiceGender;
      AiPersona? any;
      for (final p in PersonaStore.builtIns) {
        if (p.id == top.id) continue;
        any ??= p;
        if (g != null && p.voiceGender != null && p.voiceGender != g) {
          pick = p;
          break;
        }
      }
      pick ??= any;
    }
    pick ??= PersonaStore.builtIns.first;
    _secondCache = pick;
    return pick;
  }

  /// ✎ تغییرِ اواتارِ دوم (پایین): همان شیتِ انتخابِ شخصیت؛ تماس قطع نمی‌شود.
  Future<void> _pickSecond() async {
    if (_closed || _ended || !mounted || _phase == _Phase.ringing) return;
    final ls = ref.read(localStorageProvider);
    final cur = _secondP;
    final picked = await showPersonaSheet(context, ls, cur.id);
    if (!mounted) return;
    final p = PersonaStore.byId(ls, picked ?? cur.id);
    if (p.id == widget.persona.id) {
      setState(() => _info = _tr(
          context,
          'این اواتار همان اواتارِ بالاست؛ یکی دیگر انتخاب کن.',
          'That is the same as the top avatar; pick a different one.'));
      return;
    }
    unawaited(ls.writeString(_kSecondKey, p.id));
    setState(() => _secondCache = p);
  }

  /// 🎧 رفتن به/برگشت از «فقط گوش بده» با یک کلیک: تماس قطع نمی‌شود.
  /// میزبان حالتش را عوض می‌کند (setState)؛ بعد از ساخته‌شدنِ فریمِ جدید پنل از اول وصل می‌شود.
  void _toggleListenMode() {
    final fn = widget.onToggleListen;
    if (fn == null || _closed || _ended || !mounted) return;
    if (_phase == _Phase.ringing || _hintLoading) return;
    if (_pFull) _closePFull();
    if (_pCam) {
      _pCam = false;
      _pSelfBig = false;
    }
    if (widget.listenMode && _selfCam) {
      _selfCam = false; // کادرِ دوربین فقط در «فقط گوش بده» است
      _myTurnDone();
    }
    fn();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closed || _ended) return;
      _restartPractice(() {});
    });
  }

  /// 🌐 تغییر زبان با یک کلیک: تماس قطع نمی‌شود؛ فقط ترجمه و صدا به زبانِ جدید عوض می‌شود.
  Future<void> _changeLang() async {
    final fn = widget.onChangeLang;
    if (fn == null || _langBusy || _closed || _ended || !mounted) return;
    if (_phase == _Phase.ringing || _hintLoading) return;
    setState(() => _langBusy = true);
    var changed = false;
    try {
      changed = await fn();
    } catch (_) {
      changed = false;
    }
    if (mounted) setState(() => _langBusy = false);
    if (!changed || !mounted || _closed || _ended) return;
    _restartPractice(() {});
  }

  /// نوبتِ جاری کنسل می‌شود، [fn] (تغییرِ میزبان) اجرا می‌شود و پنل بدونِ قطعِ تماس دوباره وصل می‌شود.
  void _restartPractice(VoidCallback fn) {
    if (_closed || _ended || !mounted) return;
    if (_phase == _Phase.ringing || _hintLoading) return;
    _swapGen++;
    _turn++;
    _stopSpeaking();
    if (_phase == _Phase.recording) {
      _ampSub?.cancel();
      _ampSub = null;
      _stopping = true;
      unawaited(_rec.stop().then((p) => _deleteFile(p)));
      _level.value = 0;
    }
    if (_phase == _Phase.transcribing) {
      unawaited(NativeBridge.instance.syncTranscribeCancel().catchError(
          (Object _) => <String, dynamic>{}));
    }
    fn();
    setState(() {
      _practiceTarget = null;
      _practiceFuture = null;
      _practiceHeard = '';
      _practiceState = 0;
      _practiceTries = 0;
      _pHist.clear();
      _pIdx = -1;
      _lHist.clear();
      _lIdx = -1;
      _lPaused = false;
      _hist.clear();
      _aiLine = '';
      _heard = '';
      _lastText = '';
      _fixes = const [];
      _info = '';
      _error = '';
      _phase = _Phase.ready;
    });
    unawaited(_connect(instant: true));
  }

  /// «راهنما (چی بگم؟)» داخلِ ویدیو کال؛ جمله‌ی انتخابی مستقیم برای AI فرستاده می‌شود.
  Future<void> _askHint() async {
    final fn = widget.onHint;
    if (fn == null || _hintLoading || _closed) return;
    setState(() => _hintLoading = true);
    String? picked;
    try {
      picked = await fn();
    } catch (_) {
      picked = null;
    }
    if (!mounted) return;
    setState(() => _hintLoading = false);
    final t = (picked ?? '').trim();
    if (t.isEmpty || _closed) return;
    _stopSpeaking();
    if (_phase == _Phase.recording) {
      _ampSub?.cancel();
      _ampSub = null;
      _stopping = true;
      unawaited(_rec.stop().then((p) => _deleteFile(p)));
      _level.value = 0;
    }
    unawaited(_beginPractice(t));
  }

  /// بعد از تمام شدنِ حرفِ AI: در حالتِ تمرین خودکار «راهنما» زده می‌شود (بدونِ لمسِ دکمه)،
  /// وگرنه رفتارِ قبلی (میکروفونِ دست‌آزاد).
  Future<void> _afterAiTurn(int token) async {
    // 🎧 با «قبلی» به عقب رفته‌ایم: جمله‌ی بعدیِ ذخیره‌شده را بگو (نه جمله‌ی تازه از میزبان)
    if (widget.listenMode && _lIdx >= 0 && _lIdx < _lHist.length - 1) {
      if (_closed || token != _turn) return;
      unawaited(_listenGoto(_lIdx + 1));
      return;
    }
    // ◀▶ وسطِ تاریخچه‌ایم (با «قبلی» برگشتیم): جمله‌ی بعدیِ ذخیره‌شده، نه جمله‌ی تازه از بیرون
    if (widget.autoHint && _pIdx >= 0 && _pIdx < _pHist.length - 1) {
      if (_closed || token != _turn) return;
      unawaited(_gotoPractice(_pIdx + 1));
      return;
    }
    // 🔁 AI هنوز حرفِ دیگری دارد (مثلاً جمله‌ی بعدیِ داستان) → بدونِ انتظار بگو
    final cont = widget.onAiContinue;
    if (cont != null) {
      CallTurn? nx;
      try {
        nx = await cont();
      } catch (_) {
        nx = null;
      }
      // 🎧 جمله‌ای که میزبان داده حتی اگر وسطِ راه کنسل شد در تاریخچه می‌ماند (جمله‌ای گم نشود)
      if (widget.listenMode &&
          nx != null &&
          nx.spoken.trim().isNotEmpty &&
          mounted &&
          !_closed) {
        _lHist.add(nx);
        if (_lHist.length > 80) {
          _lHist.removeAt(0);
          if (_lIdx > 0) _lIdx--;
        }
        if (token != _turn) return;
        _lIdx = _lHist.length - 1;
      }
      if (!mounted || _closed || token != _turn) return;
      if (nx != null && nx.spoken.trim().isNotEmpty) {
        final say = nx;
        setState(() {
          _aiLine = say.spoken;
          _ccAdd(say.asUser, say.spoken);
          _phase = _Phase.speaking;
        });
        await _speak(say.spoken, lang: say.lang, second: say.asUser);
        if (!mounted || _closed || token != _turn) return;
        setState(() => _phase = _Phase.ready);
        return _afterAiTurn(token);
      }
    }
    // 🎧 همه‌ی جمله‌ها خوانده شد: میکروفون باز نمی‌شود. اگر چیزی گفته شده بود «تماس مجدد» خودکار
    // و پخش از اول؛ وگرنه (محتوایی نبود) تماس تمام می‌شود تا حلقه‌ی بی‌پایانِ خالی نشود.
    if (widget.listenMode) {
      if (!mounted || _closed) return;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (!mounted || _closed || token != _turn) return;
      final redial = widget.onRedial;
      if (_lHist.isNotEmpty && redial != null) {
        redial();
        return;
      }
      _endCallHere();
      return;
    }
    // 🔁 داستان تمام شد: بعد از مکثِ کوتاه خودکار از اول (کاربر لازم نیست قطع کند و دوباره بزند)
    final fin = widget.isFinished;
    final restart = widget.onAutoRestart;
    if (fin != null && restart != null && !_closed && !_ended) {
      var finished = false;
      try {
        finished = fin();
      } catch (_) {}
      if (finished) {
        await Future<void>.delayed(const Duration(milliseconds: 1800));
        if (!mounted || _closed || _ended || token != _turn) return;
        restart();
        return;
      }
    }
    final fn = widget.onHint;
    if (!widget.autoHint || fn == null || !_sttSupported) {
      if (_handsFree && _sttSupported) unawaited(_startRec());
      return;
    }
    if (_hintLoading || _closed) return;
    setState(() => _hintLoading = true);
    String? picked;
    try {
      picked = await fn();
    } catch (_) {
      picked = null;
    }
    if (!mounted) return;
    setState(() => _hintLoading = false);
    if (_closed || token != _turn) return;
    final t = (picked ?? '').trim();
    if (t.isEmpty) {
      if (_handsFree) unawaited(_startRec());
      return;
    }
    await _beginPractice(t);
  }

  // ───────────── 🎧 حالتِ گوش‌دادن ─────────────
  /// رفتن به یکی از جمله‌های خوانده‌شده (قبلی/تکرار) و ادامه از همان‌جا تا آخر.
  Future<void> _listenGoto(int i) async {
    if (_lHist.isEmpty || _closed || _ended || !mounted) return;
    final k = i < 0 ? 0 : (i > _lHist.length - 1 ? _lHist.length - 1 : i);
    _stopSpeaking();
    final token = ++_turn;
    _lIdx = k;
    final say = _lHist[k];
    setState(() {
      _lPaused = false;
      _aiLine = say.spoken;
      _ccAdd(say.asUser, say.spoken);
      _phase = _Phase.speaking;
      _info = '';
    });
    await _speak(say.spoken, lang: say.lang, second: say.asUser);
    if (!mounted || _closed || token != _turn) return;
    setState(() => _phase = _Phase.ready);
    unawaited(_afterAiTurn(token));
  }

  /// ▶/⏸ وسطِ صفحه: در حالِ گفتن = توقف؛ در توقف = همان جمله از اول و ادامه.
  Future<void> _listenToggle() async {
    if (_closed || _ended || !mounted) return;
    if (_phase == _Phase.speaking) {
      _turn++;
      _stopSpeaking();
      setState(() {
        _lPaused = true;
        _phase = _Phase.ready;
      });
      return;
    }
    if (_phase == _Phase.ready) {
      if (_lHist.isNotEmpty) {
        await _listenGoto(_lIdx < 0 ? 0 : _lIdx);
      } else {
        final token = ++_turn;
        setState(() => _lPaused = false);
        unawaited(_afterAiTurn(token));
      }
    }
  }

  // ───────────── تمرینِ خواندنِ جمله‌ی راهنما ─────────────
  /// جمله از راهنما انتخاب شد: پاسخِ AI همان لحظه در پس‌زمینه گرفته و نگه داشته می‌شود،
  /// میکروفون باز می‌شود تا کاربر جمله را بخواند؛ بعد از خواندن پاسخ پخش می‌شود.
  Future<void> _beginPractice(String t) async {
    if (!_sttSupported) {
      unawaited(_submit(t));
      return;
    }
    final old = _practiceFuture;
    if (old != null) {
      try {
        await old;
      } catch (_) {}
      if (!mounted || _closed) return;
    }
    final pre = widget.onUserSaid(t, false)
        .then<CallTurn?>((v) => v, onError: (Object _) => null);
    _turn++;
    _pHist.add(_PItem(t, pre));
    if (_pHist.length > 40) _pHist.removeAt(0);
    _pIdx = _pHist.length - 1;
    setState(() {
      _noVoiceFor = null;
      _practiceTarget = t;
      _practiceFuture = pre;
      _practiceHeard = '';
      _practiceState = 0;
      _practiceTries = 0;
      _userRep = 0;
      _phase = _Phase.ready;
      _info = '';
      _error = '';
    });
    await _startRec();
    if (mounted && !_closed) SpotlightTour.maybeStartPracticeTour(context);
  }

  /// رفتن به یکی از جمله‌های تمرین‌شده (قبلی/بعدی). پاسخِ AI همان است که قبلاً گرفته شده؛
  /// هیچ درخواستی به بیرون (onUserSaid / onHint) فرستاده نمی‌شود.
  Future<void> _gotoPractice(int i) async {
    if (i < 0 || i >= _pHist.length || _closed || _ended || !mounted) return;
    _stopSpeaking();
    if (_phase == _Phase.recording) {
      _ampSub?.cancel();
      _ampSub = null;
      _stopping = true;
      unawaited(_rec.stop().then((p) => _deleteFile(p)));
      _level.value = 0;
    }
    final it = _pHist[i];
    _turn++;
    setState(() {
      _pIdx = i;
      _noVoiceFor = null;
      _practiceTarget = it.target;
      _practiceFuture = it.pre;
      _practiceHeard = '';
      _practiceState = 0;
      _practiceTries = 0;
      _userRep = 0;
      _phase = _Phase.ready;
      _info = '';
      _error = '';
      _fixes = const [];
    });
    await _startRec();
  }

  /// سوییچِ کوچکِ زیرِ دکمه‌های تماس (همه هم‌اندازه و دقیقاً زیرِ هم).
  Widget _miniToggle(
      AppThemeColorsExt c, String label, bool value, ValueChanged<bool> onChanged,
      {String? img}) {
    return SizedBox(
      height: 28,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (img != null) ...[
            CallIconImage(img, 22),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
          const SizedBox(width: 4),
          Transform.scale(
            scale: 0.68,
            child: Switch(
              value: value,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: c.teal,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  bool get _navPhaseOk =>
      _phase == _Phase.ready ||
      _phase == _Phase.recording ||
      _phase == _Phase.speaking ||
      _phase == _Phase.error;

  bool get _canBack => widget.listenMode
      ? (_navPhaseOk && _lHist.isNotEmpty)
      : (_navPhaseOk &&
          _pHist.isNotEmpty &&
          (_practiceTarget != null ? _pIdx > 0 : _pIdx >= 0));

  bool get _canNext =>
      _navPhaseOk &&
      !_hintLoading &&
      (widget.listenMode || _practiceTarget != null || _pIdx >= 0);

  /// ◀ جمله‌ی قبلی (برای تمرینِ دوباره).
  void _practiceBack() {
    if (!_canBack) return;
    if (widget.listenMode) {
      unawaited(_listenGoto(_lIdx - 1));
      return;
    }
    unawaited(_gotoPractice(_practiceTarget != null ? _pIdx - 1 : _pIdx));
  }

  /// ▶ جمله‌ی بعدی.
  void _practiceNext() {
    if (!_canNext || _closed || _ended) return;
    // وسطِ تاریخچه: جمله‌ی بعدیِ ذخیره‌شده
    if (_pIdx >= 0 && _pIdx < _pHist.length - 1) {
      unawaited(_gotoPractice(_pIdx + 1));
      return;
    }
    // جمله‌ی فعلی هنوز خوانده نشده: ردش کن (پاسخِ AI پخش می‌شود و جمله‌ی بعدی می‌آید)
    if (_practiceTarget != null) {
      _skipPractice();
      return;
    }
    // بینِ دو نوبت (AI در حال حرف زدن است): حرفش را قطع کن و برو سراغِ جمله‌ی بعدی
    _stopSpeaking();
    final token = ++_turn;
    setState(() => _phase = _Phase.ready);
    unawaited(_afterAiTurn(token));
  }

  /// متنِ تشخیص‌داده‌شده با جمله‌ی راهنما مقایسه می‌شود.
  /// درست → پاسخِ AI؛ اشتباه → جمله‌ی درست پخش می‌شود و بعد پاسخِ AI.
  Future<void> _finishPractice(String heard) async {
    final target = _practiceTarget;
    final pre = _practiceFuture;
    if (target == null) return;
    // چکِ تلفظ خاموش: STT مقایسه نمی‌کند؛ خواندن «درست» حساب می‌شود
    final ok = !_checkPron ||
        (widget.listenLang != null
            ? _lenientMatches(target, heard)
            : _practiceMatches(target, heard, widget.practiceMatchRatio));
    final token = ++_turn;
    if (ok) {
      setState(() {
        _practiceHeard = heard;
        _practiceState = 1;
        _phase = _Phase.thinking;
        _info = '';
      });
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted || _closed || token != _turn) return;
    } else {
      setState(() {
        _practiceHeard = heard;
        _practiceState = 2;
        _phase = _Phase.speaking;
        _info = '';
      });
      // 🔁 اشتباه خواند → AI فقط «یک بار» جمله/لغت/مثالِ درست را می‌خواند و بدونِ منتظر ماندنِ
      // تلفظِ دوبارِ کاربر می‌رود سراغِ بعدی
      // (تکرارِ پلیر برای همین یک‌بارِ تصحیح خاموش می‌شود؛ تکرار مالِ خواندنِ خودِ کاربر است)
      final reps0 = _userRepeatTarget;
      if (reps0 != 0) _ctl.setRepeat(0);
      try {
        await _speak(target, lang: _listenLcFor(target));
      } finally {
        if (reps0 != 0) _ctl.setRepeat(reps0);
      }
      if (!mounted || _closed || token != _turn) return;
    }
    // 🔁 دکمه‌ی تکرارِ پلیر (۲/۳/∞) برای خواندنِ خودِ کاربر هم اعمال می‌شود:
    // تا N بار نگفته باشد، لغت/جمله‌ی بعدی نمی‌آید. ∞ = تا «بعدی» را نزند ادامه دارد.
    final reps = _userRepeatTarget;
    if (reps != 0) {
      _userRep++;
      if (reps == -1 || _userRep < reps) {
        if (ok) await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!mounted || _closed || token != _turn) return;
        setState(() {
          _practiceHeard = '';
          _practiceState = 0;
          _phase = _Phase.ready;
          _error = '';
          _info = reps == -1
              ? _tr(context, 'تکرار $_userRep — دوباره بگو (برای رفتن جلو «بعدی» را بزن)',
                  'Repeat $_userRep — say it again (tap Next to move on)')
              : _tr(context, 'تکرار $_userRep از $reps — دوباره بگو',
                  'Repeat $_userRep of $reps — say it again');
        });
        await _startRec();
        return;
      }
    }
    _userRep = 0;
    _practiceTries = 0;
    await _submit(target, pre: pre);
  }

  /// تعدادِ تکرارِ انتخاب‌شده روی پلیرِ پایین: 0 = خاموش | N = N بار | -1 = بی‌نهایت
  int get _userRepeatTarget {
    try {
      final r = ref.read(speechControllerProvider).globalRepeat;
      return (r == -1 || r >= 2) ? r : 0;
    } catch (_) {
      return 0;
    }
  }

  /// 🕒 تمرینِ لغات: کاربر ۳ ثانیه چیزی نگفت → فرض: بلد نیست.
  /// معنیِ درست با TTS گفته می‌شود و بدونِ تکرار می‌رویم سراغِ لغتِ بعدی.
  Future<void> _giveUpWord() async {
    final target = _practiceTarget;
    if (target == null || _closed || _stopping) return;
    final pre = _practiceFuture;
    _ampSub?.cancel();
    _ampSub = null;
    _stopping = true;
    unawaited(_rec.stop().then((p) => _deleteFile(p)));
    _level.value = 0;
    final token = ++_turn;
    if (!mounted) return;
    setState(() {
      _practiceHeard = '';
      _practiceState = 2;
      _phase = _Phase.speaking;
      _info = '';
    });
    await _speak(target, lang: _listenLcFor(target));
    if (!mounted || _closed || token != _turn) return;
    _practiceTries = 0;
    await _submit(target, pre: pre);
  }

  /// «رد کردن»: بدونِ تمرین، همان جمله برای AI فرستاده می‌شود.
  void _skipPractice() {
    final target = _practiceTarget;
    if (target == null) return;
    final pre = _practiceFuture;
    _stopSpeaking();
    if (_phase == _Phase.recording) {
      _ampSub?.cancel();
      _ampSub = null;
      _stopping = true;
      unawaited(_rec.stop().then((p) => _deleteFile(p)));
      _level.value = 0;
    }
    unawaited(_submit(target, pre: pre));
  }

  static List<String> _practiceTokens(String s) {
    final w = s
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll("'", '')
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    // زبان‌های بدونِ فاصله (چینی/ژاپنی…): کاراکتر به کاراکتر
    if (w.length == 1 && w.first.length > 4) return w.first.split('');
    return w;
  }

  static int _practiceDist(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      prev = cur;
    }
    return prev[b.length];
  }

  static bool _practiceSame(String a, String b) {
    if (a == b) return true;
    if (a.length < 4 || b.length < 4) return false;
    return _practiceDist(a, b) <= (a.length >= 8 ? 2 : 1);
  }

  static String _lenNorm(String s) => s
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ى', 'ی')
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u200C\u200D]'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// تشخیصِ کم‌سخت‌گیر برای تمرینِ لغات: لهجه/اشتباهِ کوچکِ STT قبول است؛
  /// اگر کاربر کلمه‌ی اضافه هم گفت ولی کلمه‌ی هدف در آن بود، درست حساب می‌شود.
  static bool _lenientMatches(String target, String heard) {
    final a = _lenNorm(target);
    final b = _lenNorm(heard);
    if (a.isEmpty) return true;
    if (b.isEmpty) return false;
    if (a == b || b.contains(a) || (b.length >= 3 && a.contains(b))) {
      return true;
    }
    final at = a.split(' ');
    final bt = b.split(' ');
    if (at.length == 1) {
      if (a.length <= 2) return false;
      final lim = math.max(1, (a.length * 0.34).floor());
      if (_practiceDist(a, b.replaceAll(' ', '')) <= lim) return true;
      for (final t in bt) {
        if (_practiceDist(a, t) <= lim) return true;
      }
      return false;
    }
    var hit = 0;
    for (final x in at) {
      final lim = x.length >= 7 ? 2 : (x.length >= 4 ? 1 : 0);
      if (bt.any((y) => _practiceDist(x, y) <= lim)) hit++;
    }
    return hit / at.length >= 0.6;
  }

  /// شباهتِ کلمه‌به‌کلمه (LCS با تحملِ اختلافِ کوچکِ تشخیصِ گفتار) ≥ ۸۰٪ = درست.
  static bool _practiceMatches(String target, String heard,
      [double ratio = 0.8]) {
    final a = _practiceTokens(target);
    final b = _practiceTokens(heard);
    if (a.isEmpty) return true;
    if (b.isEmpty) return false;
    final dp = List.generate(a.length + 1, (_) => List<int>.filled(b.length + 1, 0));
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        dp[i][j] = _practiceSame(a[i - 1], b[j - 1])
            ? dp[i - 1][j - 1] + 1
            : math.max(dp[i - 1][j], dp[i][j - 1]);
      }
    }
    return dp[a.length][b.length] / a.length >= ratio;
  }

  /// جمله‌ی تمرین: بدونِ کادر و دکمه‌ی اضافه، فقط خودِ جمله پایینِ ویدیو (تورِ برنامه توضیح می‌دهد).
  Widget _practiceLine(bool showTr, bool nativeRtl) {
    final rtl = const {'ar', 'fa', 'he', 'ur', 'ckb'}.contains(widget.langCode);
    // اگر CC روشن است، ترجمه‌ی جمله‌ی راهنما هم زیرش نشان داده می‌شود
    final tr = (_cc &&
            showTr &&
            (widget.listenLang == null ||
                (widget.isExample?.call((_practiceTarget ?? '').trim()) ??
                    false)))
        ? (_trCache[(_practiceTarget ?? '').trim()] ?? '')
        : '';
    // 📝 تمرینِ لغات: فقط برچسبِ زبان (مثلاً «Es:») همیشه دیده می‌شود؛ خودِ معنی فقط با CC روشن
    final wordMode = widget.listenLang != null;
    final langLabel = wordMode ? _langLabel(_listenLcFor(_practiceTarget)) : '';
    final showTarget = !wordMode || _cc;
    return Align(
      alignment: Alignment.bottomCenter,
      child: TourTarget(
        id: 'call_practice_line',
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.35),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (wordMode)
                        Text(
                          langLabel,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              color: const Color(0xFFFCD34D),
                              fontSize: 17 * _tp.scaleFactor,
                              fontWeight: FontWeight.w800,
                              fontFamily: _ccFontFamily,
                              fontFamilyFallback: _ccFontFallback,
                              height: 1.4,
                              shadows: _ccShadow),
                        ),
                      if (showTarget)
                        _tapText(
                          _practiceTarget ?? '',
                          lang: wordMode
                              ? _listenLcFor(_practiceTarget)
                              : widget.langCode,
                          align: TextAlign.center,
                          dir: (wordMode
                                  ? const {'ar', 'fa', 'he', 'ur', 'ckb'}
                                      .contains(_listenLcFor(_practiceTarget))
                                  : rtl)
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: TextStyle(
                              color: const Color(0xFFFCD34D),
                              fontSize: 15 * _tp.scaleFactor,
                              fontWeight: _ccBoldText
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              fontFamily: _ccFontFamily,
                              fontFamilyFallback: _ccFontFallback,
                              height: 1.4,
                              shadows: _ccShadow),
                        ),
                      // 🔤 خوانشِ لاتینِ جمله/لغتِ تمرین (هندی/چینی/ژاپنی/کره‌ای/روسی)
                      if (showTarget)
                        _ccRoman(
                          wordMode ? _listenLcFor(_practiceTarget) : widget.langCode,
                          _practiceTarget ?? '',
                          size: 12.5,
                          opacity: 0.85,
                          align: TextAlign.center,
                        ),
                      if (tr.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: _tp.langGap.toDouble()),
                          child: Text(
                            tr,
                            textAlign: TextAlign.center,
                            textDirection: nativeRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12.5 * _tp.scaleFactor,
                                fontWeight: _ccBoldTr
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontFamily: _ccFontFamily,
                                fontFamilyFallback: _ccFontFallback,
                                height: 1.35,
                                shadows: _ccShadow),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// برچسبِ زبان برای تمرینِ لغات: «es» → «Es:»
  static String _langLabel(String code) {
    final c = code.trim();
    if (c.isEmpty) return '';
    return '${c[0].toUpperCase()}${c.substring(1).toLowerCase()}:';
  }

  /// ترجمه‌ی زیرنویس به زبانِ مادریِ کاربر (همان که از بالای صفحه انتخاب شده).
  String get _nativeCode {
    try {
      return ref.read(languageSelectionProvider).native;
    } catch (_) {
      return '';
    }
  }

  /// خط جدید به تاریخچه اضافه می‌شود و کادر به پایین اسکرول می‌کند.
  void _ccAdd(bool user, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    if (_hist.isNotEmpty && _hist.last.user == user && _hist.last.text == t) {
      return;
    }
    _hist.add(_CcEntry(user, t));
    if (_hist.length > 60) _hist.removeAt(0);
    _ccToBottom();
  }

  /// کادر زیرنویس را تا آخر (جمله‌ی فعلی + ترجمه‌اش) اسکرول می‌کند.
  /// ترجمه چند لحظه بعد از جمله می‌رسد و کادر بلندتر می‌شود؛ پس بعد از آن هم صدا زده می‌شود.
  void _ccToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ccScroll.hasClients) return;
      // کادر «reverse» است (آنکرِ پایین): آفست ۰ = آخرین جمله. اگر لحظه‌ای دو کادر
      // (مثلاً تمام‌صفحه + درون‌صفحه) به یک کنترلر وصل باشند، همه را می‌بَرد پایین.
      for (final pos in List<ScrollPosition>.of(_ccScroll.positions)) {
        try {
          if (pos.pixels != 0) {
            pos.animateTo(0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut);
          }
        } catch (_) {}
      }
    });
  }

  /// ترجمه‌ی یک جمله‌ی زیرنویس به زبانِ مادری (با اولویتِ ترجمه‌ی متنِ اصلی).
  Future<String> _calcTr(String txt, String native) =>
      withAiKind('translate', () => _calcTrRaw(txt, native));

  Future<String> _calcTrRaw(String txt, String native) async {
    String r = '';
    try {
      final host = widget.nativeTr;
      if (host != null) {
        final h = (await host(txt, native))?.trim() ?? '';
        if (h.isNotEmpty) return h;
      }
      // 🎯 تماسِ زنده با AI: مثلِ تب مکالمه «AI مستقیم» (کشِ نهایی/قفل‌شده ← کشِ مشترک ← DeepSeek).
      // جواب با نشانه‌ی نهایی کش می‌شود تا تاریخچه همین را بخواند و دوباره هزینه نشود.
      r = (await directAiTranslate(
        svc: ref.read(translationServiceProvider),
        ai: ref.read(aiSettingsProvider),
        text: txt,
        from: widget.langCode,
        to: native,
      ))
          .trim();
      if (r.isNotEmpty) return r;
      // AI جواب نداد (مثلاً آفلاین): مسیرِ قبلیِ رایگان
      r = decodeHtmlEntities((await inTextTranslate(
        svc: ref.read(translationServiceProvider),
        ai: ref.read(aiSettingsProvider),
        text: txt,
        from: widget.langCode,
        to: native,
      ))
          .trim());
    } catch (_) {}
    return r;
  }

  void _prefetchTr({bool force = false}) {
    if ((!_cc && !(_ended && _endCc)) || !mounted) return;
    final native = _nativeCode;
    // (تمرینِ لغات: زبانِ پنل ممکن است با زبانِ جمله‌ی مثال فرق کند؛ میزبان خودش ترجمه می‌کند)
    final sameLang = native == widget.langCode;
    if (native.isEmpty || (sameLang && widget.isExample == null)) {
      return;
    }
    final src = _cc
        ? [
            if (!sameLang) ...[for (final e in _hist) e.text, _heard, _aiLine],
            if (widget.listenLang == null ||
                (widget.isExample?.call((_practiceTarget ?? '').trim()) ??
                    false))
              _practiceTarget ?? '',
          ]
        : (sameLang ? <String>[] : _endLastLines());
    for (final t in src) {
      final txt = t.trim();
      if (txt.isEmpty) continue;
      if (!force && (_trCache.containsKey(txt) || _trBusy.contains(txt))) {
        continue;
      }
      _trBusy.add(txt);
      unawaited(() async {
        final r = await _calcTr(txt, native);
        _trBusy.remove(txt);
        if (!mounted) return;
        if (r.isEmpty && force && (_trCache[txt] ?? '').isNotEmpty) return;
        setState(() => _trCache[txt] = (r == txt) ? '' : r);
        // ترجمه‌ی آخرین جمله رسید → کادر را دوباره تا پایین ببر تا دیده شود
        if (_hist.isNotEmpty && _hist.last.text.trim() == txt) _ccToBottom();
      }());
    }
  }

  bool _romanKick = false;

  /// 🔤 خوانشِ لاتین (پین‌یین/روماجی/…) زیرِ جمله‌ی زیرنویس یا تمرین.
  Widget _ccRoman(String lang, String text,
      {required double size,
      double opacity = 0.8,
      TextAlign align = TextAlign.start}) {
    // زبانِ جمله ممکن است با زبانِ پنل فرق کند (تمرینِ چندزبانه/حالتِ گوش‌دادن) → از روی خط تشخیص بده
    final rl = romanLangFor(lang, text);
    if (rl == null || !Romanization.langs.contains(rl)) {
      return const SizedBox.shrink();
    }
    lang = rl;
    if (!_romanKick && !Romanization.isLoaded) {
      _romanKick = true;
      Romanization.ensureLoaded().then((_) {
        if (mounted) setState(() {});
      });
    }
    final native = _nativeCode;
    return ValueListenableBuilder<int>(
      valueListenable: LocalRomanizer.updates,
      builder: (ctx, _, __) {
        final r = Romanization.lookup(lang, text, native: native);
        if (r == null || r.trim().isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: double.infinity,
              child: Text(
                r,
                textAlign: align,
                style: TextStyle(
                  color: Colors.white.withOpacity(opacity),
                  fontSize: size * _tp.scaleFactor,
                  fontStyle: FontStyle.italic,
                  fontFamily: _ccFontFamily,
                  fontFamilyFallback: _ccFontFallback,
                  height: 1.3,
                  shadows: _ccShadow,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 👆 متنِ داخلِ کادرِ ویدیو: لمسِ لغت / انتخابِ محدوده → همان کارتِ ترجمه‌ی متنِ اصلی.
  Widget _tapText(
    String text, {
    required TextStyle style,
    String? lang,
    String prefix = '',
    TextStyle? prefixStyle,
    TextAlign? align,
    TextDirection? dir,
    int? maxLines,
  }) {
    if (text.isEmpty) return const SizedBox.shrink();
    final Widget w = SelectableSyncText(
      key: ValueKey('call-tap:$prefix$text'),
      code: lang ?? widget.langCode,
      id: 'call:${text.hashCode}',
      text: '$prefix$text',
      sentence: text,
      runs: prefix.isEmpty
          ? null
          : [SelectableRun(prefix, prefixStyle), SelectableRun(text)],
      autoLang: true,
      style: style,
      textAlign: align,
      textDirection: dir,
    );
    if (maxLines == null) return w;
    final lineH = MediaQuery.textScalerOf(context).scale(style.fontSize ?? 14) *
        (style.height ?? 1.4);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: lineH * maxLines + 2),
      child: SingleChildScrollView(child: w),
    );
  }

  /// محتوای کادر شیشه‌ای زیرنویس: تاریخچه‌ی اسکرول‌پذیر؛ آخرین خط پررنگ.
  Widget _ccGlassBody(bool showTr, bool nativeRtl) {
    if (_practiceTarget != null) {
      // 📝 تمرینِ لغات: برچسبِ زبان همیشه، معنیِ لغت فقط وقتی CC روشن است (داخلِ _practiceLine)
      return _practiceLine(showTr, nativeRtl);
    }
    final dir = nativeRtl ? TextDirection.rtl : TextDirection.ltr;

    // CC خاموش: فقط اصلاحیه‌ی جمله (مثل قبل)
    if (!_cc) {
      return Align(
        alignment: AlignmentDirectional.bottomStart,
        child: _fixLine(_fixes.first, 1.0),
      );
    }

    if (_hist.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.bottomStart,
        child: Text(
          _tr(context, 'زیرنویسِ تماس این‌جا می‌آید…',
              'Call captions will appear here…'),
          style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 12 * _tp.scaleFactor,
              fontFamily: _ccFontFamily,
              fontFamilyFallback: _ccFontFallback,
              shadows: _ccShadow),
        ),
      );
    }

    final lastIdx = _hist.length - 1;
    final items = <Widget>[];
    for (var i = 0; i < _hist.length; i++) {
      final e = _hist[i];
      final cur = i == lastIdx;
      final op = cur ? 1.0 : 0.42; // جمله‌ی فعلی روشن، قبلی‌ها کم‌رنگ
      final tr = showTr ? (_trCache[e.text.trim()] ?? '') : '';
      final nameColor = e.user
          ? Colors.white.withOpacity(op * 0.85)
          : const Color(0xFFFCD34D).withOpacity(cur ? 1.0 : 0.5);
      items.add(Padding(
        // فاصله‌ی بینِ جمله‌ها = اسلایدرِ «فاصله‌ی جمله‌ها» در تنظیمات
        padding: EdgeInsets.only(top: i == 0 ? 0 : _tp.sentenceGap.toDouble()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tapText(
              e.text,
              prefix: e.user
                  ? '${_tr(context, 'تو', 'You')}: '
                  : '${widget.persona.name}: ',
              prefixStyle:
                  TextStyle(color: nameColor, fontWeight: FontWeight.w800),
              style: TextStyle(
                color: Colors.white.withOpacity(op),
                fontSize: (cur ? 14 : 12.5) * _tp.scaleFactor,
                fontWeight: _ccBoldText ? FontWeight.w700 : FontWeight.w400,
                fontFamily: _ccFontFamily,
                fontFamilyFallback: _ccFontFallback,
                height: 1.35,
                shadows: _ccShadow,
              ),
            ),
            // 🔤 خوانشِ لاتینِ جمله‌ی زیرنویس
            _ccRoman(
              widget.langCode,
              e.text,
              size: cur ? 12 : 11,
              opacity: cur ? 0.8 : 0.34,
            ),
            if (tr.isNotEmpty)
              Padding(
                // فاصله‌ی بینِ زبان‌ها = اسلایدرِ «فاصله‌ی زبان‌ها» در تنظیمات
                padding: EdgeInsets.only(top: _tp.langGap.toDouble()),
                child: Directionality(
                  textDirection: dir,
                  child: Text(
                    tr,
                    style: TextStyle(
                      color: Colors.white.withOpacity(cur ? 0.72 : 0.3),
                      fontSize: (cur ? 12 : 11) * _tp.scaleFactor,
                      fontWeight:
                          _ccBoldTr ? FontWeight.w600 : FontWeight.w400,
                      fontFamily: _ccFontFamily,
                      fontFamilyFallback: _ccFontFallback,
                      height: 1.35,
                      shadows: _ccShadow,
                    ),
                  ),
                ),
              ),
            if (e.fix != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: _fixLine(e.fix!, cur ? 1.0 : 0.45),
              ),
          ],
        ),
      ));
    }

    return ShaderMask(
      // محو شدنِ لبه‌ی بالا تا بفهمیم تاریخچه‌ی بیشتری بالا هست
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00FFFFFF), Colors.white],
        stops: [0.0, 0.14],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      // هر کادر (درون‌صفحه / تمام‌صفحه / حالتِ جابجاشده) کنترلرِ خودش را دارد و با هر ساخت
      // اگر کاربر دستی بالا نرفته باشد، همان لحظه روی آخرین جمله می‌ماند (بدونِ تأخیر).
      child: _CcAutoScroll(children: items),
    );
  }

  static const List<Shadow> _ccShadow = [
    Shadow(color: Color(0xCC000000), blurRadius: 6),
    Shadow(color: Color(0x99000000), blurRadius: 2, offset: Offset(0, 1)),
  ];

  // ── 🔗 هماهنگ با تنظیماتِ متنِ اپ ──
  TargetTextPrefs get _tp => ref.read(textPrefsProvider);

  /// نوع فونتِ انتخاب‌شده در تنظیمات (همان فونتِ بقیه‌ی اپ)
  String? get _ccFontFamily {
    final f = kAppFonts[ref.read(appPrefsProvider).font];
    return f?.faFamily;
  }

  List<String>? get _ccFontFallback {
    final f = kAppFonts[ref.read(appPrefsProvider).font];
    return f == null ? null : [f.latinFamily];
  }

  bool get _ccBoldText =>
      _tp.bold == TargetBoldMode.both || _tp.bold == TargetBoldMode.text;
  bool get _ccBoldTr =>
      _tp.bold == TargetBoldMode.both ||
      _tp.bold == TargetBoldMode.translation;

  Widget _fixLine(CallFix f, double op) => SelectableSyncText(
        key: ValueKey('call-fix:${f.original}|${f.corrected}'),
        code: widget.langCode,
        id: 'call-fix:${f.corrected.hashCode}',
        text: '${f.original}  →  ${f.corrected}',
        sentence: f.corrected,
        autoLang: true,
        runs: [
          SelectableRun(
            f.original,
            TextStyle(
              color: const Color(0xFFFCA5A5).withOpacity(op),
              decoration: TextDecoration.lineThrough,
            ),
          ),
          SelectableRun(
              '  →  ', TextStyle(color: Colors.white.withOpacity(0.7 * op))),
          SelectableRun(
            f.corrected,
            TextStyle(
              color: const Color(0xFF86EFAC).withOpacity(op),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        style: TextStyle(
          fontSize: 12 * _tp.scaleFactor,
          fontFamily: _ccFontFamily,
          fontFamilyFallback: _ccFontFallback,
        ),
      );

  /// آخرین جمله‌های شخصیت که روی صفحه‌ی «تماس پایان یافت» دیده می‌شوند.
  List<String> _endLastLines() {
    final aiLines = [
      for (final e in _hist)
        if (!e.user) e.text
    ];
    return aiLines.length > 2 ? aiLines.sublist(aiLines.length - 2) : aiLines;
  }

  Widget _endedView(AppThemeColorsExt c) {
    final native = _nativeCode;
    final nativeRtl = const ['fa', 'ar', 'he', 'ur', 'ckb'].contains(native);
    final canTr = native.isNotEmpty && native != widget.langCode;
    final showEndTr = canTr && _endCc;
    if (showEndTr) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchTr());
    }
    final p = widget.persona;
    final base = p.colorValue;
    final photoFace = p.photoFace;
    final aiLines = [
      for (final e in _hist)
        if (!e.user) e.text
    ];
    final live = widget.onContinue != null; // تماسِ زنده: قبلی‌ها کمرنگ، آخرین جمله‌ی AI پررنگ
    final lastAi = _hist.lastIndexWhere((e) => !e.user);
    final ctxEntries = <_CcEntry>[];
    if (live && lastAi > 0) {
      final from = lastAi - 3 < 0 ? 0 : lastAi - 3;
      ctxEntries.addAll(_hist.sublist(from, lastAi));
    }
    final lastLines = live
        ? (aiLines.isEmpty ? <String>[] : [aiLines.last])
        : (aiLines.length > 2 ? aiLines.sublist(aiLines.length - 2) : aiLines);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: _videoKey,
          height: 440,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(base, Colors.black, 0.35)!,
                Color.lerp(base, Colors.black, 0.8)!,
              ],
            ),
          ),
          child: Stack(
            children: [
              if (photoFace != null)
                Positioned.fill(
                  child: RepaintBoundary(child: _photoFace(photoFace)),
                )
              else ...[
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _CallBackdropPainter(p.id, base,
                          hint:
                              '${p.role} ${p.scenario} ${p.personality} ${p.name} ${p.emoji}'),
                    ),
                  ),
                ),
                Align(alignment: const Alignment(0, -0.28), child: _avatar()),
              ],
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.55),
                          Colors.transparent,
                          Colors.black.withOpacity(0.6),
                        ],
                        stops: const [0, 0.45, 1],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                top: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(p.name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.call_end,
                              color: Colors.white70, size: 13),
                          const SizedBox(width: 5),
                          Text(
                              '${_tr(context, 'تماس پایان یافت', 'Call ended')}${_secs > 0 ? ' · ${_clock2()}' : ''}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // پایین: آخرین جمله‌های شخصیت + دکمه‌ی شنیدن دوباره
              if (lastLines.isNotEmpty)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // گفتگوی قبلی (کمرنگ)
                      for (final e in ctxEntries)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Align(
                            alignment: e.user
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Text(
                              e.text,
                              textDirection: TextDirection.ltr,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign:
                                  e.user ? TextAlign.right : TextAlign.left,
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 11.5,
                                  height: 1.35,
                                  fontStyle: e.user
                                      ? FontStyle.italic
                                      : FontStyle.normal),
                            ),
                          ),
                        ),
                      for (final t in lastLines)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            textDirection: TextDirection.ltr,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _tapText(t,
                                        maxLines: 3,
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: live ? 15 : 12.5,
                                            fontWeight: live
                                                ? FontWeight.w800
                                                : FontWeight.w400,
                                            height: 1.4)),
                                    // 🔤 خوانشِ لاتینِ جمله (هندی/چینی/ژاپنی/کره‌ای/روسی)
                                    _ccRoman(widget.langCode, t,
                                        size: live ? 12.5 : 11.5,
                                        opacity: 0.8),
                                    if (showEndTr &&
                                        (_trCache[t.trim()] ?? '').isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 3),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: Text(
                                            _trCache[t.trim()]!,
                                            textDirection: nativeRtl
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                            textAlign: nativeRtl
                                                ? TextAlign.right
                                                : TextAlign.left,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.72),
                                                fontSize: 12,
                                                height: 1.4),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: _tr(context, 'شنیدن دوباره',
                                    'Listen again'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _replayAi(t),
                                icon: const Icon(Icons.volume_up_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            if (canTr &&
                Directionality.of(context) != TextDirection.rtl)
              _endCcBtn(),
            FilledButton.icon(
              onPressed: widget.onRedial,
              style: FilledButton.styleFrom(backgroundColor: c.teal),
              icon: const Icon(Icons.videocam_rounded, size: 18),
              label: Text(_tr(context, 'تماس مجدد', 'Call again')),
            ),
            OutlinedButton.icon(
              onPressed: widget.onContinue ?? widget.onEnd,
              style: OutlinedButton.styleFrom(
                  foregroundColor: c.ink,
                  side: BorderSide(color: c.cardBorder)),
              icon: Icon(
                  widget.onContinue != null
                      ? Icons.phone_in_talk_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 18),
              label: Text(widget.onContinue != null
                  ? _tr(context, 'ادامه‌ی تماس', 'Continue to call')
                  : _tr(context, 'رفتن به چت', 'Go to chat')),
            ),
            if (canTr &&
                Directionality.of(context) == TextDirection.rtl)
              _endCcBtn(),
          ],
        ),
      ],
    );
  }

  // ───────────── جریانِ تماس ─────────────
  Future<void> _connect({bool instant = false}) async {
    if (!instant) await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted || _closed) return;
    final token = ++_turn;
    _thinkAt = DateTime.now();
    setState(() => _phase = _Phase.thinking);
    String? greet;
    try {
      greet = await widget.onConnected();
    } catch (_) {}
    if (!mounted || _closed || token != _turn) return;
    final g = greet;
    if (g != null && g.trim().isNotEmpty) {
      setState(() {
        _aiLine = g;
        _ccAdd(false, g);
        _phase = _Phase.speaking;
      });
      await _speak(g);
      if (!mounted || _closed || token != _turn) return;
    }
    setState(() => _phase = _Phase.ready);
    unawaited(_afterAiTurn(token));
  }

  Future<void> _onMicTap() async {
    switch (_phase) {
      case _Phase.ready:
      case _Phase.error:
        await _startRec();
        break;
      case _Phase.recording:
        await _stopRec(send: true, byUser: true);
        break;
      case _Phase.speaking:
        _turn++; // قطعِ حرفِ AI
        _stopSpeaking();
        setState(() => _phase = _Phase.ready);
        await _startRec();
        break;
      default:
        break;
    }
  }

  /// دکمه‌ی «ارسال»: بدونِ انتظار برای سکوت، همین حالا ضبط تمام و فرستاده می‌شود.
  Future<void> _sendNow() async {
    if (_phase == _Phase.recording) {
      await _stopRec(send: true, byUser: true);
      return;
    }
    // ارسالِ دوم: بارِ قبل تلفظی تشخیص داده نشد؛ این بار همان جمله بدونِ تلفظ فرستاده می‌شود
    final t = _practiceTarget;
    if (t != null && _sendArmed && !_closed) {
      _noVoiceFor = null;
      _stopSpeaking();
      await _submit(t, pre: _practiceFuture);
    }
  }

  Future<void> _startRec() async {
    if (_closed || !mounted) return;
    if (_phase == _Phase.recording ||
        _phase == _Phase.transcribing ||
        _phase == _Phase.thinking) {
      return;
    }
    if (!_sttSupported) {
      setState(() {
        _showTyping = true;
        _info = _tr(context, 'تشخیصِ صدا فقط روی اندروید کار می‌کند؛ بنویس.',
            'Voice recognition works on Android only — type instead.');
      });
      return;
    }
    try {
      _recStep = 'perm';
      if (!await _rec.hasPermission()) {
        if (mounted) {
          setState(() => _error = _tr(context, 'اجازه‌ی میکروفون داده نشد.',
              'Microphone permission was not granted.'));
        }
        return;
      }
      _stopSpeaking();
      // بعد از حرفِ AI کمی صبر کن تا فوکوسِ صدا/میکروفون آزاد شود
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted || _closed) return;
      try {
        if (await _rec.isRecording()) await _rec.stop();
      } catch (_) {}
      var step = 'tmpdir';
      String dirPath;
      try {
        dirPath = (await getTemporaryDirectory()).path;
      } catch (_) {
        // اگر path_provider جواب نداد، پوشه‌ی temp خودِ دارت (بدونِ پلاگین)
        dirPath = Directory.systemTemp.path;
      }
      final path =
          '$dirPath/call_${DateTime.now().millisecondsSinceEpoch}.m4a';
      step = 'start';
      _recStep = step;
      // اگر تنظیماتِ پیشرفته (حذفِ اکو/نویز) روی این گوشی جواب نداد، ساده‌تر امتحان کن
      const configs = <RecordConfig>[
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 16000,
          numChannels: 1,
          echoCancel: true,
          noiseSuppress: true,
          autoGain: false,
        ),
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 16000,
          numChannels: 1,
        ),
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          numChannels: 1,
        ),
      ];
      Object? lastErr;
      var started = false;
      for (final cfg in configs) {
        try {
          await _rec.start(cfg, path: path);
          started = true;
          break;
        } catch (e) {
          lastErr = e;
          try {
            await _rec.stop();
          } catch (_) {}
          await Future<void>.delayed(const Duration(milliseconds: 200));
          if (!mounted || _closed) return;
        }
      }
      if (!started) throw lastErr ?? StateError('record start failed');
      _recPath = path;
      _speechFrames = 0;
      _silentFrames = 0;
      _recFrames = 0;
      _dbHist.clear();
      _peakDb = -90;
      _stopping = false;
      _ampSub?.cancel();
      var ampBusy = false;
      _ampSub = Timer.periodic(const Duration(milliseconds: 100), (_) async {
        if (ampBusy || _closed || !mounted || _phase != _Phase.recording) {
          return;
        }
        ampBusy = true;
        try {
          _onAmp(await _rec.getAmplitude());
        } catch (_) {
          // یک نمونه‌ی ناموفق مهم نیست؛ نمونه‌ی بعدی دوباره خوانده می‌شود
        } finally {
          ampBusy = false;
        }
      });
      if (mounted) {
        setState(() {
          _phase = _Phase.recording;
          _error = '';
          _info = '';
        });
      }
    } catch (e) {
      if (mounted) {
        var d = '[${_recStep}] ${e.runtimeType}: ${e.toString().replaceAll('\n', ' ')}';
        debugPrint('startRec failed: $d');
        if (d.length > 400) d = '${d.substring(0, 400)}…';
        setState(() => _error = _tr(
            context,
            'شروعِ ضبط ممکن نشد. (میکروفون شاید دستِ برنامه‌ی دیگری باشد)\n$d',
            'Could not start recording.\n$d'));
      }
    }
  }

  void _onAmp(Amplitude a) {
    if (_phase != _Phase.recording || _stopping) return;
    final db = a.current;
    _level.value = ((db + 55) / 55).clamp(0.0, 1.0);
    _recFrames++;
    // آستانه‌ی «حرف» = بیشینه‌ی (−۳۸ dB ، کفِ نویزِ همین ضبط + ۱۰ dB).
    // کفِ نویز = صدکِ ۲۰ام فریم‌ها؛ پس صدای ثابتِ تلویزیون/پس‌زمینه حرف حساب نمی‌شود.
    // در اتاقِ ساکت کفِ نویز پایین است و رفتار همانِ قبل (−۳۸) می‌ماند.
    _dbHist.add(db);
    // ۸ فریمِ اول (۰٫۸ ثانیه) فقط برای سنجشِ کفِ نویز است؛ تصمیمی گرفته نمی‌شود
    if (_dbHist.length < 8) return;
    final sorted = List<double>.from(_dbHist)..sort();
    final floor = sorted[(sorted.length * 0.2).floor()];
    final thr = (floor + 10).clamp(-38.0, -30.0).toDouble();
    if (_dbHist.length == 8) {
      // فریم‌های اولیه را با آستانه‌ی واقعی دوباره می‌شماریم
      for (final d in _dbHist) {
        if (d > thr) {
          _speechFrames++;
          if (d > _peakDb) _peakDb = d;
        }
      }
    } else {
      if (db > thr) _speechFrames++;
      // اوجِ صدای کاربر (آهسته کم می‌شود). سکوت = افتادن چند dB زیرِ اوج،
      // پس تلویزیونِ دورِ آرام‌تر از کاربر «ادامه‌ی حرف» حساب نمی‌شود.
      _peakDb = db > thr && db > _peakDb ? db : _peakDb - 0.05;
    }
    final silenceThr =
        _speechFrames >= 3 && _peakDb - 14 > thr ? _peakDb - 14 : thr;
    if (db > silenceThr) {
      _silentFrames = 0;
    } else {
      _silentFrames++;
    }
    // 🕒 تمرینِ لغات: ۳ ثانیه سکوت (نه حرف، نه تایپ) = «بلد نیست» → AI خودش معنی را می‌گوید
    if (widget.listenLang != null &&
        _practiceTarget != null &&
        _practiceState == 0 &&
        _speechFrames < 3 &&
        _recFrames >= _kWordIdleFrames &&
        _typeCtl.text.trim().isEmpty) {
      unawaited(_giveUpWord());
      return;
    }
    if (_handsFree) {
      if (_speechFrames >= 3 && _silentFrames >= 15) {
        unawaited(_stopRec(send: true)); // حرفت تمام شد (۱٫۵ ثانیه سکوت)
        return;
      }
      if (_speechFrames < 3 && _recFrames >= 100) {
        unawaited(_stopRec(send: false, noSpeech: true)); // ۱۰ ثانیه چیزی نگفتی
        return;
      }
    }
    if (_recFrames >= 600) unawaited(_stopRec(send: true)); // سقفِ ۶۰ ثانیه
  }

  Future<void> _stopRec(
      {required bool send, bool noSpeech = false, bool byUser = false}) async {
    if (_phase != _Phase.recording || _stopping) return;
    _stopping = true;
    _ampSub?.cancel();
    _ampSub = null;
    _level.value = 0;
    String? out;
    try {
      out = await _rec.stop();
    } catch (_) {}
    final path = out ?? _recPath;
    final heard = _speechFrames >= 3;
    if (!mounted || _closed) {
      _deleteFile(path);
      return;
    }
    if (!send || !heard || path == null) {
      _deleteFile(path);
      // 📨 تمرینِ راهنما: بارِ اول فقط پیام؛ «ارسال»ِ دوم همان جمله را بدونِ تلفظ می‌فرستد
      final pt0 = _practiceTarget;
      final armNow = send && byUser && pt0 != null;
      if (armNow && _noVoiceFor == pt0) {
        _noVoiceFor = null;
        await _submit(pt0, pre: _practiceFuture);
        return;
      }
      if (armNow) _noVoiceFor = pt0;
      setState(() {
        _phase = _Phase.ready;
        _info = armNow
            ? _tr(
                context,
                'صدایی نشنیدم؛ دوباره بگو، یا یک بار دیگر «ارسال» را بزن تا همین‌طوری فرستاده شود.',
                "I couldn't hear you — try again, or tap Send once more to send it anyway.",
              )
            : _tr(
                context,
                noSpeech
                    ? 'چیزی نشنیدم. هر وقت آماده بودی میکروفون رو بزن.'
                    : 'صدایی نشنیدم؛ دوباره امتحان کن.',
                noSpeech
                    ? "I didn't hear anything. Tap the mic when you're ready."
                    : "I couldn't hear you — try again.",
              );
      });
      return;
    }
    // چکِ تلفظ خاموش: ضبط/توقف مثلِ حالتِ عادی است ولی تشخیصِ گفتار انجام نمی‌شود
    final pt = _practiceTarget;
    if (pt != null && !_checkPron) {
      _deleteFile(path);
      await _finishPractice(pt);
      return;
    }
    setState(() {
      _phase = _Phase.transcribing;
      _info = '';
    });
    String? text;
    final swapGen = _swapGen;
    try {
      text = await _transcribe(path);
    } on _NoModel {
      _deleteFile(path);
      await _loadModelInfo();
      if (mounted) {
        setState(() {
          _needModel = true;
          _phase = _Phase.ready;
        });
        // ⬇️ بی‌صدا شروع می‌شود؛ کاربر فقط پیامِ «در حال آماده‌سازی» را می‌بیند
        unawaited(_downloadModel());
      }
      return;
    } catch (_) {
      text = null;
    }
    _deleteFile(path);
    if (!mounted || _closed) return;
    if (swapGen != _swapGen) return; // وسطِ تشخیصِ گفتار نقش‌ها عوض شد؛ نتیجه‌ی قدیمی بی‌اثر است
    final clean = _cleanTranscript(text ?? '');
    if (clean.isEmpty) {
      final pt1 = _practiceTarget;
      final arm1 = byUser && pt1 != null;
      if (arm1 && _noVoiceFor == pt1) {
        _noVoiceFor = null;
        await _submit(pt1, pre: _practiceFuture);
        return;
      }
      if (arm1) _noVoiceFor = pt1;
      setState(() {
        _phase = _Phase.ready;
        _info = arm1
            ? _tr(
                context,
                'متوجه نشدم چی گفتی؛ دوباره بگو، یا یک بار دیگر «ارسال» را بزن تا همین‌طوری فرستاده شود.',
                "I didn't catch that — say it again, or tap Send once more to send it anyway.",
              )
            : _tr(context, 'متوجه نشدم چی گفتی؛ یه بار دیگه بگو.',
                "I didn't catch that — say it once more.");
      });
      return;
    }
    if (_practiceTarget != null) {
      await _finishPractice(clean);
      return;
    }
    await _submit(clean);
  }

  String _cleanTranscript(String t) => t
      .replaceAll(RegExp(r'\[[^\]]*\]|\([^)]*\)|♪[^♪]*♪'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<void> _submit(String text,
      {bool retry = false, Future<CallTurn?>? pre}) async {
    final t = text.trim();
    if (t.isEmpty || _closed) return;
    _noVoiceFor = null;
    final token = ++_turn;
    // اگر تمرینِ راهنما بوده و کاربر چیزِ دیگری فرستاد، پاسخِ قبلیِ نگه‌داشته‌شده منتظر می‌ماند
    final stale = pre == null ? _practiceFuture : null;
    setState(() {
      _practiceTarget = null;
      _practiceFuture = null;
      _practiceHeard = '';
      _practiceState = 0;
      _userRep = 0;
      _heard = t;
      _ccAdd(true, t);
      _lastText = t;
      _thinkAt = DateTime.now();
      _phase = _Phase.thinking;
      _error = '';
      _info = '';
      _fixes = const [];
    });
    CallTurn? turn;
    try {
      if (pre != null) {
        turn = await pre;
      } else {
        if (stale != null) {
          try {
            await stale;
          } catch (_) {}
        }
        turn = await widget.onUserSaid(t, retry);
      }
    } catch (_) {
      turn = null;
    }
    if (!mounted || _closed || token != _turn) return;
    if (turn == null) {
      setState(() {
        _phase = _Phase.error;
        _error = _tr(context, 'هوش مصنوعی جواب نداد. اینترنت رو چک کن.',
            'The AI did not answer. Check your connection.');
      });
      return;
    }
    final res = turn;
    res.onDelivered?.call();
    setState(() {
      _fixes = res.fixes;
      _aiLine = res.spoken;
      for (var i = _hist.length - 1; i >= 0; i--) {
        if (_hist[i].user) {
          if (res.fixes.isNotEmpty) _hist[i].fix = res.fixes.first;
          break;
        }
      }
      _ccToBottom();
      _ccAdd(false, res.spoken);
      _phase = _Phase.speaking;
    });
    await _speak(res.spoken, lang: res.lang);
    if (!mounted || _closed || token != _turn) return;
    setState(() => _phase = _Phase.ready);
    unawaited(_afterAiTurn(token));
  }

  // ───────────── تشخیصِ گفتار (Whisperِ روی گوشی) ─────────────
  Future<String?> _pickModel() async {
    try {
      final s = await NativeBridge.instance.getWhisperStatus();
      final ms = s['models'];
      if (ms is List) {
        final ok = <String>{
          for (final m in ms)
            if (m is Map && m['downloaded'] == true) m['id'].toString(),
        };
        for (final id in const ['base', 'small', 'tiny']) {
          if (ok.contains(id)) return id;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _loadModelInfo() async {
    try {
      final s = await NativeBridge.instance.getWhisperStatus();
      final ms = s['models'];
      if (ms is List) {
        for (final m in ms) {
          if (m is Map && m['id'] == 'base') {
            _approxMb = (m['approxMb'] as num?)?.toInt() ?? 0;
          }
        }
      }
    } catch (_) {}
  }

  Future<String?> _transcribe(String path) async {
    final model = await _pickModel();
    if (model == null) throw _NoModel();
    final n = NativeBridge.instance;
    final job = 'call-${DateTime.now().microsecondsSinceEpoch}';
    final buf = StringBuffer();
    final done = Completer<String?>();
    final sub = n.events.listen((e) {
      if (e.data['job'] != job) return;
      switch (e.name) {
        case 'syncChunk':
          buf.write(' ${e.data['text'] ?? ''}');
          break;
        case 'syncDone':
          if (!done.isCompleted) done.complete(buf.toString().trim());
          break;
        case 'syncError':
          if (!done.isCompleted) done.complete(null);
          break;
      }
    });
    try {
      await n.syncTranscribe(
          job: job, path: path, lang: _listenLcFor(_practiceTarget), model: model);
      return await done.future
          .timeout(const Duration(seconds: 60), onTimeout: () => null);
    } on PlatformException catch (e) {
      if ('${e.message}'.contains('NO_MODEL')) throw _NoModel();
      return null;
    } finally {
      await sub.cancel();
    }
  }

  Future<void> _downloadModel() async {
    if (_dlRunning) return;
    final n = NativeBridge.instance;
    setState(() {
      _dlRunning = true;
      _dlFrac = 0;
      _error = '';
    });
    _dlSub?.cancel();
    _dlSub = n.events.listen((e) {
      if (e.name == 'whisperDownloadProgress') {
        final b = (e.data['bytes'] as num?)?.toDouble() ?? 0;
        final t = (e.data['total'] as num?)?.toDouble() ?? 0;
        if (mounted && t > 0) setState(() => _dlFrac = (b / t).clamp(0.0, 1.0));
      } else if (e.name == 'whisperDownloadDone') {
        _dlSub?.cancel();
        if (mounted) {
          setState(() {
            _dlRunning = false;
            _needModel = false;
            _info = _tr(context, 'دستیار صوتی آماده شد! حالا میکروفون رو بزن.',
                'Your voice assistant is ready! Tap the mic now.');
          });
        }
      } else if (e.name == 'whisperDownloadError') {
        _dlSub?.cancel();
        if (mounted) {
          setState(() {
            _dlRunning = false;
            _error = _tr(context, 'آماده‌سازی دستیار کامل نشد؛ چند دقیقه‌ی دیگه خودکار دوباره تلاش می‌شه.',
                'The assistant is not ready yet; it will retry automatically in a few minutes.');
          });
        }
      }
    });
    try {
      final r = await n.downloadWhisperModel(model: 'base');
      if (r['alreadyDownloaded'] == true && mounted) {
        _dlSub?.cancel();
        setState(() {
          _dlRunning = false;
          _needModel = false;
        });
      }
    } catch (_) {
      _dlSub?.cancel();
      if (mounted) {
        setState(() {
          _dlRunning = false;
          _error = _tr(context, 'دستیار هنوز آماده نیست؛ کمی بعد دوباره امتحان کن.', 'The assistant is not ready yet; please try again shortly.');
        });
      }
    }
  }

  void _deleteFile(String? p) {
    if (p == null || kIsWeb) return;
    try {
      File(p).deleteSync();
    } catch (_) {}
  }

  // ───────────── UI ─────────────
  String _status(BuildContext context) {
    final name = widget.persona.name;
    switch (_phase) {
      case _Phase.ringing:
        return _tr(context, 'در حال برقراری تماس…', 'Calling…');
      case _Phase.ready:
        return _tr(context, 'آماده‌ام؛ میکروفون رو بزن', 'Tap the mic to talk');
      case _Phase.recording:
        return _tr(context, 'گوش می‌دم…', 'Listening…');
      case _Phase.transcribing:
        return _tr(context, 'دارم صدات رو می‌فهمم…', 'Understanding your voice…');
      case _Phase.thinking:
        // جوابِ سرور کند شد (مثلاً سوییچ به مدلِ پشتیبان) → کاربر بداند قطع نشده
        if (DateTime.now().difference(_thinkAt).inSeconds >= 6) {
          return _tr(context, 'در حال اتصال…', 'Connecting…');
        }
        return _tr(context, 'در حال فکر کردن…', 'Thinking…');
      case _Phase.speaking:
        return _tr(context, '$name داره حرف می‌زنه', '$name is speaking');
      case _Phase.error:
        return _tr(context, 'مشکلی پیش اومد', 'Something went wrong');
    }
  }

  String _clock2() {
    final m = (_secs ~/ 60).toString().padLeft(2, '0');
    final s = (_secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _avatar({AiPersona? persona, bool active = true}) {
    final p = persona ?? widget.persona;
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _level]),
      builder: (_, __) {
        final listening = _phase == _Phase.recording;
        final speaking = _phase == _Phase.speaking && active;
        // 👄 لب فقط وقتی واقعاً صدا پخش می‌شود حرکت می‌کند (نه در مکثِ بینِ جمله‌ها/pause/قبل از شروعِ صدا)
        final talking = speaking && _ctl.isSounding;
        final ringing = _phase == _Phase.ringing;
        final wave = (math.sin(_pulse.value * math.pi * 2)).abs();
        final mouth = _mouthViseme(talking);
        final photo = _avatarBytes(p.image);
        final lv = listening
            ? _level.value
            : speaking
                ? 0.3 + 0.5 * wave
                : ringing
                    ? wave
                    : 0.0;
        Widget ring(double size, double op) => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(op.clamp(0.0, 1.0)),
              ),
            );
        return Stack(
          alignment: Alignment.center,
          children: [
            ring(150 + 46 * lv, 0.06 + 0.06 * lv),
            ring(128 + 24 * lv, 0.10 + 0.08 * lv),
            Container(
              width: 104,
              height: 104,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.85), width: 3),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(p.colorValue, Colors.white, 0.18)!,
                    Color.lerp(p.colorValue, Colors.black, 0.35)!,
                  ],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Transform.scale(
                scale: 1.0, // صورت ثابت می‌ماند؛ فقط دهان حرکت می‌کند
                child: p.photoFace != null && !kIsWeb && p.photo.isNotEmpty
                    ? _photoFace(p.photoFace!, active: active)
                    : photo != null && !kIsWeb
                    ? Image.memory(photo,
                        width: 104,
                        height: 104,
                        fit: BoxFit.cover,
                        gaplessPlayback: true)
                    : photo != null
                    ? _TalkingJaw(
                        size: 104,
                        viseme: mouth,
                        split: 0.68,
                        scale: 0.8,
                        child: Image.memory(photo,
                            width: 104,
                            height: 104,
                            fit: BoxFit.cover,
                            gaplessPlayback: true),
                      )
                    : _EmojiTalkingFace(
                        emoji: p.emoji,
                        size: 70,
                        talk: _talkShape(talking),
                        // اگر تحلیلِ پیکسلیِ ایموجی ممکن نبود، همان روشِ قبلی
                        fallback: _TalkingJaw(
                          size: 70,
                          viseme: mouth,
                          split: 0.655,
                          scale: 0.6,
                          skin: _yellowFaceEmoji(p.emoji) ? const Color(0xFFFFCA28) : null,
                          child: Center(
                            child: Text(
                              p.emoji,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 58, height: 1.0),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// شخصیتِ عکس‌دار: عکسِ تمام‌قاب + حرکتِ لب/فک هنگامِ حرف‌زدن (هر فریم دوباره ساخته می‌شود)
  Widget _photoFace(PhotoFaceSpec spec, {bool active = true}) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _level]),
      builder: (_, __) {
        final speaking = _phase == _Phase.speaking && active;
        final talking = speaking && _ctl.isSounding; // 👄 لب فقط با صدای واقعی
        return PhotoTalkingFace(
          spec: spec,
          mouth: active ? _photoMouth(talking) : null,
          speaking: talking,
          time: DateTime.now().millisecondsSinceEpoch / 1000.0,
        );
      },
    );
  }

  // ── دهانِ شخصیتِ عکس‌دار (Ryan و …): حرکتِ کوچک، نرم و نامنظم مثلِ گفتارِ واقعی ──
  double _pmOpen = 0, _pmRound = 0;
  int _pmLastMs = 0;

  /// فکِ پایین موقعِ حرفِ پیوسته کاملاً بسته نمی‌شود، دامنه‌ی هر هجا فرق دارد،
  /// بینِ عبارت‌ها مکثِ کوتاه می‌آید و مقدارها با نرم‌کننده (attack سریع/release کندتر) می‌آیند.
  MouthShape? _photoMouth(bool speaking) {
    final ms = DateTime.now().millisecondsSinceEpoch;
    final dt = _pmLastMs == 0 ? 16 : (ms - _pmLastMs).clamp(1, 80);
    _pmLastMs = ms;
    var tOpen = 0.0, tRound = 0.0;
    final level = speaking ? _ctl.voiceLevel : null;
    final pose = speaking ? _visemePose() : null;
    final viseme = speaking ? _ctl.viseme : null;
    if (speaking) {
      final seg = ms ~/ 210;
      final e = math.sin((ms % 210) / 210 * math.pi);
      // دهان همیشه مستقیم از خودِ صدا باز می‌شود؛ منتظرِ موتورِ تشخیصِ حروف نمی‌ماند
      if (level != null) {
        tOpen = 0.30 + 0.65 * math.pow(level, 0.7).toDouble();
      } else {
        // صدای گوشی/مرورگر بلندی نمی‌دهد: هجاهای پیوسته، بدونِ مکثِ ساختگی
        const amps = [0.68, 0.86, 0.62, 0.92, 0.74, 0.58, 0.80];
        tOpen = 0.25 + (amps[_visemeHash(seg + 31) % amps.length] - 0.25) * e;
      }
      if (_visemeHash(seg + 5) % 5 == 0) tRound = 0.25 * e;
      // حروف فقط شکلِ دهان را دقیق‌تر می‌کنند. «نامعلوم/سکوت» (۰ و ۱) وسطِ صدا
      // یعنی تحلیل عقب مانده → لب نباید بسته شود.
      if (pose != null && viseme != null && viseme > 1) {
        if (viseme == 2) {
          tOpen = 0.04; // p b m — لبِ بسته
        } else if (viseme == 3) {
          tOpen = math.min(tOpen, 0.25); // f v
        } else {
          tOpen = 0.5 * tOpen + 0.5 * math.max(0.3, _kVisemePose[viseme].$1);
        }
        tRound = 0.6 * pose.$2;
      }
    }
    // بسته شدنِ لب برای p/b/m باید سریع باشد
    final tau = viseme == 2 ? 15.0 : (tOpen > _pmOpen ? 30.0 : 60.0);
    final a = 1 - math.exp(-dt / tau);
    _pmOpen += (tOpen - _pmOpen) * a;
    _pmRound += (tRound - _pmRound) * (1 - math.exp(-dt / 140.0));
    if (!speaking && _pmOpen < 0.01 && _pmRound < 0.01) {
      _pmOpen = 0;
      _pmRound = 0;
      return null;
    }
    return MouthShape(_pmOpen, _pmRound);
  }

  // ── Phoneme/Viseme: (باز بودن، گردی، کشیدگی) به ترتیبِ شماره‌های LipSync.java ──
  static const List<(double, double, double)> _kVisemePose = [
    (0.0, 0.0, 0.5), // 0 نامعلوم
    (0.0, 0.0, 0.5), // 1 سکوت
    (0.0, 0.0, 0.4), // 2 p b m — لبِ بسته
    (0.12, 0.0, 0.5), // 3 f v
    (1.0, 0.0, 0.35), // 4 a
    (0.45, 0.0, 1.0), // 5 e i
    (0.70, 0.75, 0.05), // 6 o
    (0.35, 1.0, 0.0), // 7 u w
    (0.25, 0.0, 0.6), // 8 t d n l s z
    (0.28, 0.55, 0.15), // 9 sh ch r
    (0.40, 0.0, 0.4), // 10 k g h
    (0.50, 0.15, 0.4), // 11 ə
  ];
  double _vOpen = 0, _vRound = 0, _vSmile = 0.5;
  int _vLastMs = 0;

  /// حالتِ نرم‌شده‌ی دهان از روی آوا؛ null = مدل/صدای اپ در دسترس نیست (روشِ قبلی).
  (double, double, double)? _visemePose() {
    final v = _ctl.viseme;
    if (v == null || v >= _kVisemePose.length) return null;
    final t = _kVisemePose[v];
    final loud = 0.65 + 0.35 * (_ctl.voiceLevel ?? 1.0);
    final ms = DateTime.now().millisecondsSinceEpoch;
    final dt = _vLastMs == 0 ? 16 : (ms - _vLastMs).clamp(1, 80);
    _vLastMs = ms;
    final a = 1 - math.exp(-dt / (t.$1 == 0 ? 18.0 : 35.0));
    _vOpen += (t.$1 * loud - _vOpen) * a;
    _vRound += (t.$2 - _vRound) * a;
    _vSmile += (t.$3 - _vSmile) * a;
    return (_vOpen, _vRound, _vSmile);
  }

  static const List<_Viseme> _visemes = [
    _Viseme(0.30, 0.012, 1.0), // لبخندِ بسته
    _Viseme(0.13, 0.115, 0.0), // «او» گرد (دایره‌ی تو‌پُر)
    _Viseme(0.26, 0.105, 0.5), // باز
    _Viseme(0.34, 0.050, 1.0), // «ای» / لبخندِ پهن
    _Viseme(0.18, 0.090, 0.2), // «آ» کوچک
    _Viseme(0.22, 0.020, 0.7), // نیمه‌بسته
  ];

  int _visemeHash(int n) {
    var x = (n * 2654435761) & 0x7fffffff;
    x ^= x >> 13;
    return (x * 1274126177) & 0x7fffffff;
  }

  /// شکلِ دهان: هر ~۱۴۰ms به یکی از حالت‌ها (لبخند، گرد، باز، …) نرم عوض می‌شود.
  /// گاهی هم مکث می‌کند و روی لبخندِ بسته می‌ماند. null = ساکت.
  _Viseme? _mouthViseme(bool speaking) {
    if (!speaking) return null;
    final pose = _visemePose();
    if (pose != null) {
      final (open, round, smile) = pose;
      return _Viseme(0.26 + 0.08 * (smile - 0.4) - 0.13 * round,
          0.012 + 0.105 * open, smile);
    }
    final ms = DateTime.now().millisecondsSinceEpoch;
    const seg = 140;
    final i = ms ~/ seg;
    var f = (ms % seg) / seg;
    f = f * f * (3 - 2 * f);
    final a = _visemes[_visemeHash(i) % _visemes.length];
    var bi = _visemeHash(i + 1) % _visemes.length;
    if (_visemes[bi] == a) bi = (bi + 1) % _visemes.length;
    final v = _Viseme.lerp(a, _visemes[bi], f);
    final level = _ctl.voiceLevel;
    return level == null
        ? v
        : _Viseme(v.w, 0.012 + 0.11 * level, v.smile);
  }

  /// حالتِ دهانِ ایموجی: هجا‌به‌هجا (~۵.۵ هجا در ثانیه) باز و بسته می‌شود؛ هر هجا یک واکه‌ی
  /// متفاوت (آ، ای، ایی، او، اوو) و شدتِ متفاوت دارد و هر چند هجا یک مکثِ کوتاه می‌آید. null = ساکت.
  _Talk? _talkShape(bool speaking) {
    if (!speaking) return null;
    final pose = _visemePose();
    if (pose != null) return _Talk(pose.$1, pose.$2, pose.$3);
    final ms = DateTime.now().millisecondsSinceEpoch;
    const syl = 180;
    final i = ms ~/ syl;
    final ph = (ms % syl) / syl;
    final h = _visemeHash(i);
    const opens = [0.95, 0.55, 0.30, 0.70, 0.40];
    const rounds = [0.0, 0.10, 0.0, 0.85, 1.0];
    const smiles = [0.30, 0.65, 1.0, 0.10, 0.0];
    final v = h % 5;
    final stress = 0.7 + 0.3 * ((h >> 5) % 4) / 3;
    final e = math.pow(math.sin(ph * math.pi), 0.8).toDouble();
    final level = _ctl.voiceLevel;
    final open = level ?? e * stress;
    return _Talk((0.35 + 0.65 * opens[v]) * open, rounds[v] * e,
        smiles[v] * e + 0.5 * (1 - e));
  }

  /// پلک‌زدن: هر ~۳٫۵ ثانیه برای ~۱۲۰ میلی‌ثانیه
  double _blinkAmount() {
    final ms = DateTime.now().millisecondsSinceEpoch % 3600;
    if (ms > 120) return 0;
    return math.sin(ms / 120 * math.pi);
  }

  Widget _bars() {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulse, _level]),
      builder: (_, __) {
        final active =
            _phase == _Phase.recording || _phase == _Phase.speaking;
        final lv = _phase == _Phase.recording
            ? _level.value
            : (_phase == _Phase.speaking ? 0.7 : 0.0);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 11; i++)
              Container(
                width: 4,
                height: 4 +
                    (active
                        ? 22 *
                            lv *
                            (0.35 +
                                0.65 *
                                    ((math.sin(_pulse.value * math.pi * 2 +
                                                    i * 0.9) +
                                                1) /
                                            2))
                        : 0),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(active ? 0.9 : 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _typingBox(AppThemeColorsExt c) {
    return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: c.teal, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                Expanded(
                  child: TextField(
                    controller: _typeCtl,
                    focusNode: _typeFocus,
                    scrollPadding: EdgeInsets.zero,
                    minLines: 1,
                    maxLines: 3,
                    style: TextStyle(color: c.ink, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: _tr(context, 'به‌جای حرف زدن بنویس…',
                          'Type instead of speaking…'),
                      hintStyle: TextStyle(
                          color: c.inkSoft.withOpacity(0.6), fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 4),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: (_phase == _Phase.thinking ||
                          _phase == _Phase.transcribing)
                      ? null
                      : () {
                          final t = _typeCtl.text.trim();
                          if (t.isEmpty) return;
                          _typeCtl.clear();
                          _stopSpeaking();
                          if (_phase == _Phase.recording) {
                            _ampSub?.cancel();
                            _ampSub = null;
                            _stopping = true;
                            unawaited(_rec.stop().then((p) => _deleteFile(p)));
                            _level.value = 0;
                          }
                          // 📝 تمرینِ لغات: معنیِ تایپ‌شده مثلِ گفتار چک می‌شود
                          if (widget.listenLang != null &&
                              _practiceTarget != null) {
                            unawaited(_finishPractice(t));
                            return;
                          }
                          _submit(t);
                        },
                  icon: Icon(Icons.send_rounded, color: c.teal, size: 20),
                ),
              ],
            ),
          );
  }

  /// ردیفِ زیرِ کادرِ ویدیو در حالتِ تمرین: «قبلی» چپ، «ارسال» وسط، «بعدی» راست (همیشه LTR).
  Widget _practiceNavRow(AppThemeColorsExt c, bool rec) {
    Widget nav({
      required String label,
      required IconData icon,
      required bool enabled,
      required bool iconAfter,
      required VoidCallback onTap,
    }) {
      final fg = enabled ? c.ink : c.inkSoft.withOpacity(0.5);
      final navImg = callIconNameFor(icon);
      final ic = navImg != null
          ? CallIconImage(navImg, 24, opacity: enabled ? 1 : 0.4)
          : Icon(icon, size: 18, color: fg);
      return Material(
        color: const Color(0xFFEFE9D6).withOpacity(enabled ? 1 : 0.5),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: enabled ? onTap : null,
          child: Padding(
            // فقط فلش (جا برای ⇄ و 🌐 در همین ردیف)؛ برچسب به‌صورت Tooltip
            padding: EdgeInsets.symmetric(
                horizontal: navImg != null ? 11 : 13,
                vertical: navImg != null ? 8 : 11),
            child: Tooltip(message: label, child: ic),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          height: 42,
          child: Row(
            children: [
              TourTarget(
                id: 'call_back',
                child: nav(
                  label: _tr(context, 'قبلی', 'Back'),
                  icon: Icons.arrow_back_ios_new_rounded,
                  enabled: _canBack,
                  iconAfter: false,
                  onTap: _practiceBack,
                ),
              ),
              // 🎧 فقط گوش بده ⇄ تمرین (بدونِ قطعِ تماس)
              if (widget.onToggleListen != null) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                  child: TourTarget(id: 'vp_listen', child: _circleBtn(
                    icon: Icons.headphones_rounded,
                    tip: widget.listenMode
                        ? _tr(context, 'برگشت به تمرین', 'Back to practice')
                        : _tr(context, 'فقط گوش بده', 'Listen only'),
                    size: 38,
                    bg: widget.listenMode ? c.gold : c.gold.withOpacity(0.18),
                    fg: widget.listenMode ? Colors.white : c.gold,
                    onTap: _toggleListenMode,
                  )),
                ),
              ],
              // 🎥 من جای اواتار (فقط در «فقط گوش بده»)
              if (widget.listenMode) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                  child: _circleBtn(
                    icon: _selfCam
                        ? Icons.videocam_rounded
                        : Icons.videocam_outlined,
                    tip: _selfCam
                        ? _tr(context, 'برگشت به اواتار', 'Back to avatar')
                        : _tr(context, 'من جای اواتار (دوربین)',
                            'Me instead of an avatar (camera)'),
                    size: 38,
                    bg: _selfCam ? c.gold : c.gold.withOpacity(0.18),
                    fg: _selfCam ? Colors.white : c.gold,
                    onTap: _toggleSelfCam,
                  ),
                ),
              ],
              // ⛶ تمام‌صفحه (فقط در «فقط گوش بده»)
              if (widget.listenMode) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                  child: _circleBtn(
                    icon: Icons.fullscreen_rounded,
                    tip: _tr(context, 'تمام‌صفحه', 'Full screen'),
                    size: 38,
                    bg: c.gold.withOpacity(0.18),
                    fg: c.gold,
                    onTap: () {
                      if (_phase == _Phase.ringing || _hintLoading) return;
                      _openPFull(listen: true);
                    },
                  ),
                ),
              ],
              // 🎥 دوربینِ خودم (ویدیوکالِ واقعی) در تمرینِ معمولی
              if (!widget.listenMode) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                  child: TourTarget(id: 'vp_cam', child: _circleBtn(
                    icon: _pCam
                        ? Icons.videocam_rounded
                        : Icons.videocam_outlined,
                    tip: _pCam
                        ? _tr(context, 'خاموش‌کردنِ دوربین', 'Camera off')
                        : _tr(context, 'روشن‌کردنِ دوربین', 'Turn camera on'),
                    size: 38,
                    bg: _pCam ? c.gold : c.gold.withOpacity(0.18),
                    fg: _pCam ? Colors.white : c.gold,
                    onTap: _togglePracticeCam,
                  )),
                ),
              ],
              // ⇄ جابجایی نقش‌ها (فقط در تمرین)
              if (widget.onSwapRoles != null) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                  child: TourTarget(id: 'vp_swap', child: _circleBtn(
                    icon: widget.swapMovesMe && widget.listenMode
                        ? Icons.swap_vert_rounded
                        : Icons.swap_horiz_rounded,
                    tip: widget.swapMovesMe && widget.listenMode
                        ? _tr(context, 'جابجایی بالا/پایین (چه کسی بخواند)',
                            'Swap top/bottom (who reads)')
                        : _tr(context, 'جابجایی نقش‌ها', 'Swap roles'),
                    size: 38,
                    bg: c.gold.withOpacity(0.18),
                    fg: c.gold,
                    onTap: _swapRoles,
                  )),
                ),
              ],
              Expanded(
                child: Center(
                  child: rec
                      ? TourTarget(
                          id: 'call_send',
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: c.teal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(22)),
                            ),
                            onPressed: _sendNow,
                            icon: const Icon(Icons.send_rounded, size: 18),
                            label: Text(_tr(context, 'ارسال', 'Send'),
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              // 🌐 تغییرِ زبان (فقط در تمرین)
              if (widget.onChangeLang != null) ...[
                Opacity(
                  opacity:
                      (_phase == _Phase.ringing || _hintLoading || _langBusy)
                          ? 0.45
                          : 1,
                  child: TourTarget(id: 'vp_lang', child: _circleBtn(
                    icon: Icons.language_rounded,
                    tip: _tr(context, 'تغییر زبان', 'Change language'),
                    size: 38,
                    bg: c.gold.withOpacity(0.18),
                    fg: c.gold,
                    onTap: _changeLang,
                  )),
                ),
                const SizedBox(width: 6),
              ],
              TourTarget(
                id: 'call_next',
                child: nav(
                  label: _tr(context, 'بعدی', 'Next'),
                  icon: Icons.arrow_forward_ios_rounded,
                  enabled: _canNext,
                  iconAfter: true,
                  onTap: _practiceNext,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleBtn({
    required IconData icon,
    required VoidCallback onTap,
    Color bg = const Color(0xFFEFE9D6),
    Color fg = const Color(0xFF3A3A3A),
    double size = 46,
    String? tip,
  }) {
    return Tooltip(
      message: tip ?? '',
      child: Material(
        color: callIconNameFor(icon) == 'end_call' ? Colors.transparent : bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: () {
              final img = callIconNameFor(icon);
              if (img == null) return Icon(icon, size: size * 0.46, color: fg);
              final bare = img == 'end_call';
              return Center(
                child: CallIconImage(img, size * (bare ? 1.0 : 0.74),
                    opacity: icon == Icons.volume_off ? 0.4 : 1),
              );
            }(),
          ),
        ),
      ),
    );
  }

  /// دکمه‌ی CC کنار «تماس مجدد» — ترجمه‌ی جمله‌های آخرِ صفحه‌ی پایان تماس.
  Widget _endCcBtn() => _circleBtn(
        icon: _endCc
            ? Icons.closed_caption_rounded
            : Icons.closed_caption_outlined,
        tip: _tr(context, 'ترجمه', 'Translation'),
        size: 42,
        bg: _endCc ? const Color(0xFFDCFCE7) : const Color(0xFFEFE9D6),
        fg: _endCc ? const Color(0xFF16A34A) : const Color(0xFF3A3A3A),
        onTap: () {
          setState(() => _endCc = !_endCc);
          if (_endCc) _prefetchTr();
        },
      );

  // ───────────── 🎧 کادرِ دو اواتار (فقط گوش بده) ─────────────
  /// بالا: شخصیت، پایین: نفرِ دوم. هر کدام زیرنویسِ مخصوصِ خودش را در محدوده‌ی خودش دارد.
  Widget _listenStage(bool showTr, bool nativeRtl) {
    // کلیدها: با جابجاییِ بالا/پایین، کادرِ دوربین جابجا می‌شود (نه اینکه بسته و دوباره باز شود)
    final selfTop = _selfCam && !_selfIsSecond;
    final selfBottom = _selfCam && _selfIsSecond;
    return Column(
      children: [
        Expanded(
            key: ValueKey<String>(selfTop ? 'ls-self' : 'ls-a'),
            child: selfTop
                ? _selfPane(false, showTr, nativeRtl)
                : _listenPane(widget.persona, false, showTr, nativeRtl)),
        Container(height: 2, color: Colors.black),
        Expanded(
            key: ValueKey<String>(selfBottom ? 'ls-self' : 'ls-b'),
            child: selfBottom
                ? _selfPane(true, showTr, nativeRtl)
                : _listenPane(_secondP, true, showTr, nativeRtl)),
      ],
    );
  }

  /// 🎥 کادرِ «من»: تصویرِ زنده‌ی خودم + جمله‌ای که الان نوبتِ من است (و ترجمه‌اش) + «تمام ✓».
  Widget _selfPane(bool second, bool showTr, bool nativeRtl) {
    final myTurn = _phase == _Phase.speaking && _speakSecond == second;
    final line = _aiLine.trim();
    final tr = (myTurn && showTr) ? (_trCache[line] ?? '') : '';
    final dir = nativeRtl ? TextDirection.rtl : TextDirection.ltr;
    Widget chipBtn(IconData ic, String tip, VoidCallback onTap) => Tooltip(
          message: tip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                  color: Colors.black38, shape: BoxShape.circle),
              child: Icon(ic, size: 17, color: Colors.white),
            ),
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF111111))),
        Positioned.fill(
          child: SelfCameraView(
            loadingText: _tr(context, 'در حال باز کردن دوربین…',
                'Opening camera…'),
            errorText: _tr(
                context,
                'دوربین باز نشد. اجازه‌ی دوربین را در تنظیماتِ گوشی بده.',
                'Camera unavailable. Allow camera access in settings.'),
            onUnavailable: () {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || !_selfCam) return;
                // ‼️ از حالتِ ویدیویی خودکار خارج نمی‌شویم؛ فقط خودِ کاربر با دکمه خارج می‌شود
                setState(() {
                  _info = _tr(
                      context,
                      'دوربین باز نشد؛ روی کادر بزن تا دوباره امتحان شود.',
                      'Camera did not open; tap the frame to retry.');
                });
              });
            },
          ),
        ),
        // سایه تا متن‌ها روی تصویر خوانا بمانند
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 62,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.55), Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: myTurn ? 130 : 60,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
              ),
            ),
          ),
        ),
        // بالا-چپ: «من» + وضعیت
        Positioned(
          left: 14,
          top: 12,
          right: second ? 90 : 120,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_tr(context, 'من', 'You'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              if (myTurn)
                Text(_tr(context, 'نوبتِ توئه', 'Your turn'),
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        // دکمه‌ها: جابجایی بالا/پایین + برگشت به اواتار
        Positioned(
          right: second ? 12 : 84,
          top: 10,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              chipBtn(Icons.swap_vert_rounded,
                  _tr(context, 'جابجایی نقش (A ↔ B)', 'Swap my role (A ↔ B)'),
                  _flipSelfSide),
              const SizedBox(width: 6),
              chipBtn(Icons.videocam_off_rounded,
                  _tr(context, 'برگشت به اواتار', 'Back to avatar'),
                  _toggleSelfCam),
            ],
          ),
        ),
        // زمانِ تماس (فقط اگر کادرِ بالا هستم)
        if (!second)
          Positioned(
            right: 12,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                        color: Color(0xFFEF4444), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Text(_clock2(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        // پایین: جمله‌ی نوبتِ من + تمام
        if (myTurn && line.isNotEmpty)
          Positioned(
            left: 14,
            right: 14,
            bottom: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tapText(line,
                    align: TextAlign.left,
                    maxLines: 4,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14 * _tp.scaleFactor,
                        fontWeight:
                            _ccBoldText ? FontWeight.w700 : FontWeight.w400,
                        fontFamily: _ccFontFamily,
                        fontFamilyFallback: _ccFontFallback,
                        height: 1.35,
                        shadows: _ccShadow)),
                if (tr.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Directionality(
                      textDirection: dir,
                      child: Text(tr,
                          textAlign: TextAlign.left,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.72),
                              fontSize: 12 * _tp.scaleFactor,
                              fontWeight:
                                  _ccBoldTr ? FontWeight.w600 : FontWeight.w400,
                              fontFamily: _ccFontFamily,
                              fontFamilyFallback: _ccFontFallback,
                              height: 1.35,
                              shadows: _ccShadow)),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _paneStatus(AiPersona p, bool second) {
    if (_phase == _Phase.speaking) {
      return _speakSecond == second
          ? _tr(context, '${p.name} داره حرف می‌زنه', '${p.name} is speaking')
          : '';
    }
    return second ? '' : _status(context);
  }

  Widget _listenPane(AiPersona p, bool second, bool showTr, bool nativeRtl) {
    final base = p.colorValue;
    final photoFace = p.photoFace;
    final speakingNow = _phase == _Phase.speaking;
    final active = speakingNow && _speakSecond == second;
    final VoidCallback? onEdit = second
        ? () => unawaited(_pickSecond())
        : (widget.onPickPersona == null
            ? null
            : () => unawaited(widget.onPickPersona!()));
    final busy = _phase == _Phase.ringing || _closed || _ended;

    Widget shade(bool topSide, double h) => Positioned(
          left: 0,
          right: 0,
          top: topSide ? 0.0 : null,
          bottom: topSide ? null : 0.0,
          height: h,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: topSide
                      ? [Colors.black.withOpacity(0.55), Colors.transparent]
                      : [Colors.transparent, Colors.black.withOpacity(0.55)],
                ),
              ),
            ),
          ),
        );

    final nameText = Text(p.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800));

    final st = _paneStatus(p, second);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(base, Colors.black, 0.2)!,
                  Color.lerp(base, Colors.black, 0.72)!,
                ],
              ),
            ),
          ),
        ),
        if (photoFace != null) ...[
          // پس‌زمینه‌ی تارِ همان عکس در دو طرف (فقط عکسِ آماده‌ی داخلِ اپ)
          if (!photoFace.asset.startsWith('file:'))
            Positioned.fill(
              child: RepaintBoundary(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Image.asset(photoFace.asset,
                      fit: BoxFit.cover, gaplessPlayback: true),
                ),
              ),
            ),
          if (!photoFace.asset.startsWith('file:'))
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withOpacity(0.35)),
            ),
          // خودِ عکس مربعی و کامل (از پیشانی تا چانه) وسطِ پنل؛ لبه‌ها نرم محو می‌شوند
          Positioned.fill(
            child: LayoutBuilder(
              builder: (ctx, cons) => Center(
                child: SizedBox(
                  width: cons.maxHeight,
                  height: cons.maxHeight,
                  child: ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0x00FFFFFF),
                        Colors.white,
                        Colors.white,
                        Color(0x00FFFFFF),
                      ],
                      stops: [0.0, 0.1, 0.9, 1.0],
                    ).createShader(r),
                    blendMode: BlendMode.dstIn,
                    child: RepaintBoundary(
                        child: _photoFace(photoFace, active: active)),
                  ),
                ),
              ),
            ),
          ),
        ] else ...[
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CallBackdropPainter(p.id, base,
                    hint:
                        '${p.role} ${p.scenario} ${p.personality} ${p.name} ${p.emoji}'),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.2),
            child: Transform.scale(
                scale: 0.6, child: _avatar(persona: p, active: active)),
          ),
        ],
        shade(true, 62),
        shade(false, 96),
        // اسم (+ مداد برای تغییرِ اواتار) + وضعیت
        Positioned(
          left: 14,
          right: second ? 14 : 84,
          top: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onEdit != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: busy ? null : onEdit,
                  child: Tooltip(
                    message: _tr(context, 'تغییر اواتار', 'Change avatar'),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: nameText),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.22),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit_rounded,
                                size: 12, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: nameText),
                ),
              if (st.isNotEmpty)
                Text(st,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11.5)),
            ],
          ),
        ),
        // زمانِ تماس (فقط بالا)
        if (!second)
          Positioned(
            right: 12,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                        color: Color(0xFFEF4444), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Text(_clock2(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        // زیرنویسِ همین اواتار در محدوده‌ی خودش
        if (_cc)
          Positioned(
            left: 14,
            right: 14,
            bottom: 8,
            height: 78,
            child: _listenPaneCc(second, showTr, nativeRtl),
          ),
      ],
    );
  }

  /// زیرنویسِ یک اواتار: آخرین جمله‌ی خودش (+ خوانش و ترجمه)؛ اگر نوبتش نیست کم‌رنگ‌تر.
  Widget _listenPaneCc(bool second, bool showTr, bool nativeRtl) {
    _CcEntryRef? last;
    for (final e in _hist) {
      if (e.user == second) last = _CcEntryRef(e, identical(e, _hist.last));
    }
    if (last == null) return const SizedBox.shrink();
    final e = last.entry;
    final dir = nativeRtl ? TextDirection.rtl : TextDirection.ltr;
    final tr = showTr ? (_trCache[e.text.trim()] ?? '') : '';
    return ShaderMask(
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00FFFFFF), Colors.white],
        stops: [0.0, 0.14],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      child: Align(
        alignment: AlignmentDirectional.bottomStart,
        child: SingleChildScrollView(
          reverse: true,
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _tapText(
                e.text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14 * _tp.scaleFactor,
                  fontWeight: _ccBoldText ? FontWeight.w700 : FontWeight.w400,
                  fontFamily: _ccFontFamily,
                  fontFamilyFallback: _ccFontFallback,
                  height: 1.35,
                  shadows: _ccShadow,
                ),
              ),
              _ccRoman(widget.langCode, e.text,
                  size: 12, opacity: 0.8),
              if (tr.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: _tp.langGap.toDouble()),
                  child: Directionality(
                    textDirection: dir,
                    child: Text(
                      tr,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 12 * _tp.scaleFactor,
                        fontWeight:
                            _ccBoldTr ? FontWeight.w600 : FontWeight.w400,
                        fontFamily: _ccFontFamily,
                        fontFamilyFallback: _ccFontFallback,
                        height: 1.35,
                        shadows: _ccShadow,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🧑‍🏫 لایه‌ی اواتار (پس‌زمینه + اسم + زیرنویس + کادرِ «تو»). هم داخلِ صفحه و هم در تمام‌صفحه استفاده می‌شود.
  Widget _practiceAvatarStack(bool showTr, bool nativeRtl) {
    final p = widget.persona;
    final base = p.colorValue;
    final rec = _phase == _Phase.recording;
    final photoFace = p.photoFace;
    return Stack(
            children: [
              if (photoFace != null) ...[
                // شخصیتِ عکس‌دار: عکس تمام‌قابِ ویدیو است و لب‌هایش حرکت می‌کند
                Positioned.fill(
                  child: RepaintBoundary(child: _photoFace(photoFace)),
                ),
                // سایه‌ی بالا و پایین تا متن‌ها روی عکس خوانا بمانند
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 90,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 120,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.5),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                // پس‌زمینه‌ی مخصوصِ هر شخصیت
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _CallBackdropPainter(p.id, base,
                          hint: '${p.role} ${p.scenario} ${p.personality} ${p.name} ${p.emoji}'),
                    ),
                  ),
                ),
                Align(alignment: const Alignment(0, -0.28), child: _avatar()),
              ],
              // بالا: اسم + وضعیت + زمان
              Positioned(
                left: 14,
                right: 14,
                top: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.onPickPersona != null)
                            // ✎ چیپِ قابل‌لمس: اسم + مداد → همان شیتِ انتخابِ شخصیت/اواتارِ تبِ Live
                            TourTarget(id: 'vp_avatar', child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: (_phase == _Phase.ringing || _closed || _ended)
                                  ? null
                                  : () => unawaited(widget.onPickPersona!()),
                              child: Tooltip(
                                message: _tr(
                                    context, 'تغییر اواتار', 'Change avatar'),
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minHeight: 32),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(p.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800)),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.22),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.edit_rounded,
                                            size: 12, color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ))
                          else
                            Text(p.name,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                          Text(_status(context),
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 11.5)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(_clock2(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (photoFace == null)
                Align(alignment: const Alignment(0, 0.3), child: _bars()),
              // پایین: کادر شیشه‌ایِ زیرنویس + تاریخچه (اسکرول‌پذیر، ارتفاع محدود)
              // جمله‌ی فعلی پررنگ و روشن؛ جمله‌های قبلی کم‌رنگ‌تر
              // CC خاموش = هیچ متنی روی ویدیو نیست (تالک، تاریخچه‌ی مکالمه، داستان، تمرین).
              // تمرینِ لغات (listenLang != null) مثل قبل می‌ماند.
              if (_cc ||
                  (widget.listenLang != null &&
                      (_fixes.isNotEmpty || _practiceTarget != null)))
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  // ارتفاعِ ثابت و بدون کادر: متن هرقدر طولانی شود اندازه عوض نمی‌شود
                  // و (با محو شدنِ بالا) روی صورت/چانه‌ی اواتار نمی‌افتد
                  height: _kCcHeight,
                  child: _ccGlassBody(showTr, nativeRtl),
                ),
              // تصویرِ «خودت» (در حالتِ گوش‌دادن نیست)
              if (!widget.listenMode && !_pCam)
              PositionedDirectional(
                end: 10,
                top: 58,
                child: Container(
                  width: 62,
                  height: 82,
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: rec
                            ? const Color(0xFFEF4444)
                            : Colors.white24,
                        width: rec ? 2 : 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(rec ? Icons.mic : Icons.person_outline,
                          color: rec
                              ? const Color(0xFFEF4444)
                              : Colors.white54,
                          size: 26),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: ValueListenableBuilder<double>(
                          valueListenable: _level,
                          builder: (_, v, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: rec ? v : 0,
                              minHeight: 4,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation(
                                  Color(0xFF86EFAC)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(_tr(context, 'تو', 'You'),
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 10)),
                    ],
                  ),
                ),
              ),
              // ⛶ آیکونِ تمام‌صفحه (فقط با لمس؛ خودکار باز نمی‌شود)
              if (!widget.listenMode && !_pCam)
                Positioned(
                  right: 92,
                  top: 9,
                  child: Tooltip(
                    message: _pFull
                        ? _tr(context, 'خروج از تمام‌صفحه', 'Exit full screen')
                        : _tr(context, 'تمام‌صفحه', 'Full screen'),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _pFull ? _closePFull : _openPFull,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                            color: Colors.black38, shape: BoxShape.circle),
                        child: Icon(
                            _pFull
                                ? Icons.fullscreen_exit_rounded
                                : Icons.fullscreen_rounded,
                            size: 17,
                            color: Colors.white),
                      ),
                    ),
                  ),
                ),
              // 🎥 لمسِ کادرِ «تو» = روشن کردنِ دوربین (مثلِ ویدیوکال)
              if (!widget.listenMode && !_pCam)
                PositionedDirectional(
                  end: 10,
                  top: 58,
                  width: 62,
                  height: 82,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePracticeCam,
                  ),
                ),
            ],
          );
  }

  // ───────────── 🎥 تمرینِ معمولی با دوربین (مثلِ ویدیوکالِ واقعی) ─────────────
  // فقط پیش‌نمایشِ زنده است؛ هیچ‌جا ضبط/ذخیره/ارسال نمی‌شود (enableAudio = false).
  bool _pCam = false; // دوربین روشن است؟
  bool _pSelfBig = false; // true: من بزرگ، اواتار کوچک
  bool _pFull = false; // تمام‌صفحه
  int _pCorner = 1; // گوشه‌ی کادرِ کوچک: 0 بالا-چپ، 1 بالا-راست، 2 پایین-چپ، 3 پایین-راست
  final ValueNotifier<Offset?> _pDragN = ValueNotifier<Offset?>(null);
  final ValueNotifier<int> _pTick = ValueNotifier<int>(0);
  final GlobalKey _pCamKey = GlobalKey();
  final GlobalKey _pCamKeyFull = GlobalKey();
  Route<void>? _pFullRoute;
  NavigatorState? _pNav;

  void _togglePracticeCam() {
    if (_closed || _ended || !mounted || widget.listenMode) return;
    if (_phase == _Phase.ringing || _hintLoading) return;
    final turnOn = !_pCam;
    setState(() {
      _pCam = turnOn;
      if (!turnOn) {
        _pSelfBig = false;
        _pDragN.value = null;
      }
      _info = '';
    });
  }

  void _openPFull({bool listen = false}) {
    if (_pFull || _closed || _ended || !mounted) return;
    final nav = Navigator.of(context);
    final route = PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 180),
      reverseTransitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (_, __, ___) =>
          listen ? _listenFullPage() : _practiceFullPage(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    );
    _pNav = nav;
    _pFullRoute = route;
    setState(() => _pFull = true);
    nav.push<void>(route).whenComplete(() {
      if (identical(_pFullRoute, route)) {
        _pFullRoute = null;
        _pNav = null;
      }
      if (mounted && _pFull) setState(() => _pFull = false);
    });
  }

  void _closePFull() {
    final r = _pFullRoute;
    final nav = _pNav;
    _pFullRoute = null;
    _pNav = null;
    if (r != null && nav != null && r.isActive) {
      try {
        nav.removeRoute(r);
      } catch (_) {}
    }
    if (_pFull) {
      if (mounted) {
        setState(() => _pFull = false);
      } else {
        _pFull = false;
      }
    }
  }

  Widget _pSelfView(bool full) => SelfCameraView(
        key: full ? _pCamKeyFull : _pCamKey,
        loadingText:
            _tr(context, 'در حال باز کردن دوربین…', 'Opening camera…'),
        errorText: _tr(
            context,
            'دوربین باز نشد. اجازه‌ی دوربین را در تنظیماتِ گوشی بده.',
            'Camera unavailable. Allow camera access in settings.'),
        onUnavailable: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_pCam) return;
            setState(() {
              _pCam = false;
              _pSelfBig = false;
              _info = _tr(context, 'دوربین در دسترس نیست؛ به اواتار برگشتیم.',
                  'Camera unavailable; back to the avatar.');
            });
          });
        },
      );

  /// اواتارِ کوچک (وقتی تصویرِ خودم بزرگ است)
  Widget _pipAvatar(AiPersona p, Color base) {
    final photo = p.photoFace;
    if (photo != null) return RepaintBoundary(child: _photoFace(photo));
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _CallBackdropPainter(p.id, base,
                hint:
                    '${p.role} ${p.scenario} ${p.personality} ${p.name} ${p.emoji}'),
          ),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: 200, height: 200, child: _avatar()),
          ),
        ),
      ],
    );
  }

  /// تصویرِ خودم تمام‌قاب + اسم/وضعیت/زمان/زیرنویس (وقتی جای اواتار عوض شده)
  Widget _pSelfBigLayer(Widget selfW, bool showTr, bool nativeRtl) {
    final showCc = _cc ||
        (widget.listenLang != null &&
            (_fixes.isNotEmpty || _practiceTarget != null));
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF111111))),
        Positioned.fill(child: selfW),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 80,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(0.55), Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: showCc ? _kCcHeight + 40 : 60,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 14,
          top: 12,
          right: 210,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_tr(context, 'من', 'You'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              Text(_status(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.85), fontSize: 11.5)),
            ],
          ),
        ),
        Positioned(
          right: 14,
          top: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: Color(0xFFEF4444), shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(_clock2(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        if (showCc)
          Positioned(
            left: 14,
            right: 14,
            bottom: 10,
            height: _kCcHeight,
            child: _ccGlassBody(showTr, nativeRtl),
          ),
      ],
    );
  }

  /// 🎥 کادرِ ویدیوکال: یک تصویرِ بزرگ + یک کادرِ کوچکِ قابل‌کشیدن؛ لمسِ کادرِ کوچک = جابجاییِ بزرگ/کوچک.
  Widget _practiceCamStage(bool showTr, bool nativeRtl, {bool full = false}) {
    final p = widget.persona;
    final base = p.colorValue;
    final rec = _phase == _Phase.recording;
    final selfW = _pSelfView(full);
    final Widget big = _pSelfBig
        ? _pSelfBigLayer(selfW, showTr, nativeRtl)
        : _practiceAvatarStack(showTr, nativeRtl);
    final Widget small = _pSelfBig ? _pipAvatar(p, base) : selfW;
    final smallLabel = _pSelfBig ? p.name : _tr(context, 'من', 'You');

    Widget chip(IconData ic, String tip, VoidCallback onTap) => Tooltip(
          message: tip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: full ? 28 : 32,
              height: full ? 28 : 32,
              decoration: const BoxDecoration(
                  color: Colors.black38, shape: BoxShape.circle),
              child: Icon(ic, size: full ? 15 : 17, color: Colors.white),
            ),
          ),
        );

    return LayoutBuilder(builder: (ctx, cons) {
      final w = cons.maxWidth;
      final h = cons.maxHeight;
      final pw = full ? 118.0 : 104.0;
      final ph = full ? 158.0 : 140.0;
      const mx = 10.0;
      const topGap = 58.0;
      final bottomGap = _cc ? _kCcHeight + 16 : 14.0;
      Offset corner(int k) {
        final left = (k % 2 == 0) ? mx : math.max(mx, w - pw - mx);
        final top = (k < 2) ? topGap : math.max(topGap, h - ph - bottomGap);
        return Offset(left, top);
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: big),
          // دکمه‌ها: جابجایی بزرگ/کوچک + تمام‌صفحه + خاموش‌کردنِ دوربین
          Positioned(
            right: 92,
            top: 9,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                chip(
                    Icons.swap_vert_rounded,
                    _tr(context, 'جابجایی تصویرها', 'Swap views'),
                    () => setState(() => _pSelfBig = !_pSelfBig)),
                const SizedBox(width: 6),
                chip(
                    full
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    full
                        ? _tr(context, 'خروج از تمام‌صفحه', 'Exit full screen')
                        : _tr(context, 'تمام‌صفحه', 'Full screen'),
                    full ? _closePFull : _openPFull),
                const SizedBox(width: 6),
                chip(Icons.videocam_off_rounded,
                    _tr(context, 'خاموش‌کردنِ دوربین', 'Camera off'),
                    _togglePracticeCam),
              ],
            ),
          ),
          // کادرِ کوچکِ قابل‌کشیدن (در پایان به نزدیک‌ترین گوشه می‌چسبد)
          ValueListenableBuilder<Offset?>(
            valueListenable: _pDragN,
            builder: (_, drag, __) {
              final pos = drag ?? corner(_pCorner);
              return AnimatedPositioned(
                duration: drag == null
                    ? const Duration(milliseconds: 220)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                left: pos.dx,
                top: pos.dy,
                width: pw,
                height: ph,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _pSelfBig = !_pSelfBig),
                  onPanStart: (_) => _pDragN.value = corner(_pCorner),
                  onPanUpdate: (d) {
                    final cur = _pDragN.value ?? corner(_pCorner);
                    _pDragN.value = Offset(
                      (cur.dx + d.delta.dx).clamp(0.0, math.max(0.0, w - pw)).toDouble(),
                      (cur.dy + d.delta.dy).clamp(0.0, math.max(0.0, h - ph)).toDouble(),
                    );
                  },
                  onPanEnd: (_) {
                    final cur = _pDragN.value;
                    if (cur == null) return;
                    final ctr = cur + Offset(pw / 2, ph / 2);
                    var best = _pCorner;
                    var bd = double.infinity;
                    for (var k = 0; k < 4; k++) {
                      final d =
                          (corner(k) + Offset(pw / 2, ph / 2) - ctr).distance;
                      if (d < bd) {
                        bd = d;
                        best = k;
                      }
                    }
                    _pDragN.value = null;
                    setState(() => _pCorner = best);
                  },
                  onPanCancel: () => _pDragN.value = null,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: rec ? const Color(0xFFEF4444) : Colors.white38,
                          width: rec ? 2 : 1.2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black38, blurRadius: 10)
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(child: small),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 34,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.6)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 6,
                            child: IgnorePointer(
                              child: Text(smallLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                          if (rec && !_pSelfBig)
                            Positioned(
                              left: 8,
                              right: 8,
                              bottom: 0,
                              child: IgnorePointer(
                                child: ValueListenableBuilder<double>(
                                  valueListenable: _level,
                                  builder: (_, v, __) => LinearProgressIndicator(
                                    value: v,
                                    minHeight: 3,
                                    backgroundColor: Colors.white12,
                                    valueColor: const AlwaysStoppedAnimation(
                                        Color(0xFF86EFAC)),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    });
  }

  /// دکمه‌ی گردِ کوچکِ تمام‌صفحه (کم‌رنگ می‌شود وقتی onTap == null)
  Widget _fullBtn(IconData ic, VoidCallback? onTap,
          {Color bg = const Color(0x33FFFFFF),
          Color fg = Colors.white,
          double size = 34,
          String? tip}) =>
      Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Tooltip(
          message: tip ?? '',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                  color: callIconNameFor(ic) == 'end_call'
                      ? Colors.transparent
                      : bg,
                  shape: BoxShape.circle),
              child: () {
                final img = callIconNameFor(ic);
                if (img == null) return Icon(ic, color: fg, size: size * 0.5);
                return Center(
                  child: CallIconImage(
                      img, size * (img == 'end_call' ? 1.0 : 0.74),
                      opacity: ic == Icons.volume_off ? 0.4 : 1),
                );
              }(),
            ),
          ),
        ),
      );

  /// ⇄ جابجایی نقش‌ها و 🌐 تغییر زبان (اگر میزبان پشتیبانی کند) — برای هر سه حالتِ تمام‌صفحه
  List<Widget> _fullExtraBtns() {
    final busy = _phase == _Phase.ringing || _hintLoading;
    return [
      if (widget.onSwapRoles != null)
        _fullBtn(Icons.swap_horiz_rounded, busy ? null : _swapRoles,
            tip: _tr(context, 'جابجایی نقش‌ها', 'Swap roles')),
      if (widget.onChangeLang != null)
        _fullBtn(Icons.language_rounded,
            (busy || _langBusy) ? null : _changeLang,
            tip: _tr(context, 'تغییر زبان', 'Change language')),
    ];
  }

  Widget _fullCcBtn() => _fullBtn(
        _cc ? Icons.closed_caption_rounded : Icons.closed_caption_outlined,
        () {
          setState(() => _cc = !_cc);
          widget.onCcChanged?.call(_cc);
          if (_cc) _ccToBottom();
        },
        bg: _cc ? const Color(0xFFDCFCE7) : const Color(0x33FFFFFF),
        fg: _cc ? const Color(0xFF16A34A) : Colors.white,
      );

  Widget _fullVolBtn() =>
      _fullBtn(_muted ? Icons.volume_off : Icons.volume_up, () {
        setState(() => _muted = !_muted);
        if (_muted) _stopSpeaking();
      });

  /// ⛶ «فقط گوش بده» در تمام‌صفحه: دو کادر + زیرنویس + کنترل‌های پخش (فشرده، کادرِ ویدیو بزرگ‌تر)
  Widget _listenFullPage() {
    return ValueListenableBuilder<int>(
      valueListenable: _pTick,
      builder: (ctx, _, __) {
        if (!mounted || _ended || _closed || !widget.listenMode) {
          return const ColoredBox(color: Colors.black);
        }
        final base = widget.persona.colorValue;
        final native = _nativeCode;
        final nativeRtl = const ['fa', 'ar', 'he', 'ur', 'ckb'].contains(native);
        final showTr = native.isNotEmpty &&
            (native != widget.langCode || widget.isExample != null);
        final canPlay = _phase == _Phase.speaking ||
            (_phase == _Phase.ready && _lHist.isNotEmpty);
        final busy = _phase == _Phase.ringing || _hintLoading;
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            bottom: false,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(base, Colors.black, 0.2)!,
                            Color.lerp(base, Colors.black, 0.72)!,
                          ],
                        ),
                      ),
                      child: _listenStage(showTr, nativeRtl),
                    ),
                  ),
                  Container(
                    color: Colors.black,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _fullBtn(Icons.skip_previous_rounded,
                                _canBack ? _practiceBack : null,
                                size: 38),
                            _fullBtn(
                              (_phase == _Phase.speaking && !_lPaused)
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              canPlay ? _listenToggle : null,
                              bg: const Color(0xFF1B4D45),
                              size: 54,
                            ),
                            _fullBtn(Icons.skip_next_rounded,
                                _canNext ? _practiceNext : null,
                                size: 38),
                            _fullBtn(Icons.call_end, () {
                              _closePFull();
                              _endCallHere();
                            }, bg: const Color(0xFFDC2626), size: 42),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _fullVolBtn(),
                            _fullCcBtn(),
                            _fullBtn(
                              _selfCam
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_outlined,
                              busy ? null : _toggleSelfCam,
                              bg: _selfCam
                                  ? const Color(0xFFC9A227)
                                  : const Color(0x33FFFFFF),
                              tip: _tr(context, 'دوربین', 'Camera'),
                            ),
                            ..._fullExtraBtns(),
                            _fullBtn(Icons.fullscreen_exit_rounded, _closePFull,
                                tip: _tr(context, 'خروج از تمام‌صفحه',
                                    'Exit full screen')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// ⛶ صفحه‌ی تمام‌صفحه (مثلِ واتساپ): تصویر + زیرنویس + کنترل‌های فشرده
  Widget _practiceFullPage() {
    return ValueListenableBuilder<int>(
      valueListenable: _pTick,
      builder: (ctx, _, __) {
        if (!mounted || _ended || _closed || widget.listenMode) {
          return const ColoredBox(color: Colors.black);
        }
        final native = _nativeCode;
        final nativeRtl = const ['fa', 'ar', 'he', 'ur', 'ckb'].contains(native);
        final showTr = native.isNotEmpty &&
            (native != widget.langCode || widget.isExample != null);
        final rec = _phase == _Phase.recording;
        final canSend = rec || _sendArmed;
        final canMic = _phase == _Phase.ready ||
            _phase == _Phase.error ||
            _phase == _Phase.recording ||
            _phase == _Phase.speaking;
        final hintBusy = _hintLoading ||
            _phase == _Phase.ringing ||
            _phase == _Phase.thinking ||
            _phase == _Phase.transcribing;
        final camBusy = _phase == _Phase.ringing || _hintLoading;
        final base = widget.persona.colorValue;
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            bottom: false,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  Expanded(
                    child: _pCam
                        ? _practiceCamStage(showTr, nativeRtl, full: true)
                        : ClipRect(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color.lerp(base, Colors.black, 0.2)!,
                                    Color.lerp(base, Colors.black, 0.72)!,
                                  ],
                                ),
                              ),
                              child: _practiceAvatarStack(showTr, nativeRtl),
                            ),
                          ),
                  ),
                  Container(
                    color: Colors.black,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_showTyping) _typingBox(ctx.appColors),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _fullBtn(
                              rec ? Icons.stop_rounded : Icons.mic,
                              canMic ? _onMicTap : null,
                              bg: !canMic
                                  ? const Color(0x33FFFFFF)
                                  : rec
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF1B4D45),
                              size: 54,
                            ),
                            const SizedBox(width: 24),
                            _fullBtn(Icons.call_end, () {
                              _closePFull();
                              _endCallHere();
                            }, bg: const Color(0xFFDC2626), size: 46),
                          ],
                        ),
                        // «ارسال» زیرِ ضبط/قطع؛ جایش همیشه رزرو است تا اندازه‌ی کادرِ ویدیو عوض نشود
                        SizedBox(
                          height: 44,
                          child: Center(
                            child: IgnorePointer(
                              ignoring: !canSend,
                              child: AnimatedOpacity(
                                opacity: canSend ? 1 : 0,
                                duration: const Duration(milliseconds: 150),
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF1B4D45),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 22, vertical: 8),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(22)),
                                  ),
                                  onPressed: canSend ? _sendNow : null,
                                  icon: const Icon(Icons.send_rounded,
                                      size: 16),
                                  label: Text(_tr(context, 'ارسال', 'Send'),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _fullVolBtn(),
                            _fullCcBtn(),
                            _fullBtn(
                              Icons.keyboard_alt_outlined,
                              () => setState(() => _showTyping = !_showTyping),
                              bg: _showTyping
                                  ? const Color(0xFFC9A227)
                                  : const Color(0x33FFFFFF),
                              tip: _tr(context, 'نوشتن', 'Type'),
                            ),
                            if (widget.onHint != null)
                              _fullBtn(
                                _hintLoading
                                    ? Icons.more_horiz_rounded
                                    : Icons.lightbulb_outline_rounded,
                                hintBusy ? null : _askHint,
                                fg: const Color(0xFFF5C84C),
                                tip: _tr(context, 'راهنما: چی بگم؟',
                                    'Hint: what do I say?'),
                              ),
                            _fullBtn(
                              _pCam
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_outlined,
                              camBusy ? null : _togglePracticeCam,
                              bg: _pCam
                                  ? const Color(0xFFC9A227)
                                  : const Color(0x33FFFFFF),
                              tip: _tr(context, 'دوربین', 'Camera'),
                            ),
                            ..._fullExtraBtns(),
                            _fullBtn(Icons.fullscreen_exit_rounded, _closePFull,
                                tip: _tr(context, 'خروج از تمام‌صفحه',
                                    'Exit full screen')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final p = widget.persona;
    final base = p.colorValue;
    final rec = _phase == _Phase.recording;
    final canSend = rec || _sendArmed; // 📨 بعد از «ارسال»ِ بی‌صدا، دکمه می‌ماند تا ارسالِ دوم ممکن شود
    final canMic = _phase == _Phase.ready ||
        _phase == _Phase.error ||
        _phase == _Phase.recording ||
        _phase == _Phase.speaking;
    final photoFace = p.photoFace;
    // 🔗 تنظیماتِ متن/فونتِ اپ (اندازه، بولد، فاصله‌ها، نوع فونت) → زیرنویسِ تماس هم تغییر کند
    ref.watch(textPrefsProvider);
    ref.watch(appPrefsProvider);

    if (_ended) {
      if (_pFullRoute != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _closePFull());
      }
      return _endedView(c);
    }
    // ⛶ تمام‌صفحه با هر بازسازیِ پنل تازه می‌شود (وضعیت، زیرنویس، میکروفون)
    if (_pFull) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pTick.value++;
      });
    }
    if (_cc) WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchTr());
    final native = _nativeCode;
    final nativeRtl = const ['fa', 'ar', 'he', 'ur', 'ckb'].contains(native);
    // 📝 تمرینِ لغات (⇄): زبانِ پنل می‌تواند با زبانِ مادری یکی باشد ولی جمله‌ی مثال انگلیسی است
    final showTr = native.isNotEmpty &&
        (native != widget.langCode || widget.isExample != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── «ویدیو» ──
        TourTarget(id: 'vp_video', child: Container(
          key: _videoKey,
          height: widget.listenMode ? 440 : (_showTyping ? 320 : 440),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(base, Colors.black, 0.2)!,
                Color.lerp(base, Colors.black, 0.72)!,
              ],
            ),
          ),
          child: widget.listenMode
              ? (_pFull
                  ? const ColoredBox(color: Color(0xFF111111))
                  : _listenStage(showTr, nativeRtl))
              : (_pFull
                  ? const ColoredBox(color: Color(0xFF111111))
                  : (_pCam
                      ? _practiceCamStage(showTr, nativeRtl)
                      : _practiceAvatarStack(showTr, nativeRtl))),
        )),
        const SizedBox(height: 10),
        if (_showTyping && !widget.listenMode) _typingBox(c),

        // ── حالتِ تمرین: ◀ قبلی | ارسال | بعدی ▶ ──
        if (widget.autoHint)
          _practiceNavRow(c, canSend)
        else
        // ── ارسالِ فوری (فقط وقتی میکروفون باز است) ──
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: canSend
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TourTarget(
                    id: 'call_send',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 26, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                      ),
                      onPressed: _sendNow,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(_tr(context, 'ارسال', 'Send'),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                  ),
                )
              : const SizedBox(height: 0, width: double.infinity),
        ),

        // ── کنترل‌ها ── (همیشه LTR: CC سمت چپ، راهنما سمت راست؛ حتی در فارسی/عربی)
        Directionality(
          textDirection: TextDirection.ltr,
          // گوشی‌های باریک: اگر دکمه‌ها جا نشدند، کلِ ردیف کمی کوچک می‌شود (سرریز نمی‌دهد)
          child: LayoutBuilder(builder: (ctx, cons) {
          final need = 258.0 +
              (widget.onHint != null ? 38 : 0) +
              ((!widget.listenMode && !widget.autoHint) ? 44 : 0);
          return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
          width: math.max(cons.maxWidth, need),
          child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TourTarget(id: 'call_voice', child: _circleBtn(
              icon: _muted ? Icons.volume_off : Icons.volume_up,
              tip: _tr(context, 'صدای شخصیت', 'Persona voice'),
              onTap: () {
                setState(() => _muted = !_muted);
                if (_muted) _stopSpeaking();
              },
            )),
            // زیرنویس (CC) — کوچک‌تر از دکمه‌های اصلی
            TourTarget(id: 'call_cc', child: _circleBtn(
              icon: _cc
                  ? Icons.closed_caption_rounded
                  : Icons.closed_caption_outlined,
              tip: _tr(context, 'زیرنویس', 'Captions'),
              size: 38,
              bg: _cc ? const Color(0xFFDCFCE7) : const Color(0xFFEFE9D6),
              fg: _cc ? const Color(0xFF16A34A) : const Color(0xFF3A3A3A),
              onTap: () {
                setState(() => _cc = !_cc);
                widget.onCcChanged?.call(_cc);
                if (_cc) _ccToBottom();
              },
            )),
            // 🎧 حالتِ گوش‌دادن: به‌جای میکروفون ▶/⏸
            if (widget.listenMode)
              GestureDetector(
                onTap: (_phase == _Phase.speaking ||
                        (_phase == _Phase.ready && _lHist.isNotEmpty))
                    ? _listenToggle
                    : null,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_phase == _Phase.speaking ||
                            (_phase == _Phase.ready && _lHist.isNotEmpty))
                        ? c.teal
                        : c.cardBorder,
                  ),
                  child: Icon(
                    (_phase == _Phase.speaking && !_lPaused)
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
              )
            else
            // میکروفون
            TourTarget(
              id: 'call_mic',
              child: GestureDetector(
              onTap: canMic ? _onMicTap : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !canMic
                      ? c.cardBorder
                      : rec
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF1B4D45),
                  boxShadow: rec
                      ? [
                          BoxShadow(
                            color: const Color(0xFFDC2626).withOpacity(0.45),
                            blurRadius: 18,
                            spreadRadius: 3,
                          )
                        ]
                      : const [],
                ),
                child: rec
                    ? const Icon(Icons.stop_rounded,
                        size: 32, color: Colors.white)
                    : Center(
                        child: CallIconImage('mic', 48,
                            opacity: canMic ? 1 : 0.45)),
              ),
            ),
            ),
            TourTarget(id: 'call_end', child: _circleBtn(
              icon: Icons.call_end,
              bg: const Color(0xFFDC2626),
              fg: Colors.white,
              size: 50,
              tip: _tr(context, 'پایان تماس', 'End call'),
              onTap: _endCallHere,
            )),
            if (!widget.listenMode)
            TourTarget(id: 'call_type', child: _circleBtn(
              icon: Icons.keyboard_alt_outlined,
              tip: _tr(context, 'نوشتن', 'Type'),
              bg: _showTyping ? c.gold : const Color(0xFFEFE9D6),
              onTap: () {
                setState(() => _showTyping = !_showTyping);
                if (_showTyping) _keepAvatarVisible();
              },
            )),
            // 🎥 دوربینِ خودم (ویدیوکالِ زنده و بقیه‌ی پنل‌هایی که ردیفِ «قبلی/بعدی» ندارند)
            if (!widget.listenMode && !widget.autoHint)
              Opacity(
                opacity: (_phase == _Phase.ringing || _hintLoading) ? 0.45 : 1,
                child: _circleBtn(
                  icon: _pCam
                      ? Icons.videocam_rounded
                      : Icons.videocam_outlined,
                  tip: _pCam
                      ? _tr(context, 'خاموش‌کردنِ دوربین', 'Camera off')
                      : _tr(context, 'روشن‌کردنِ دوربین', 'Turn camera on'),
                  size: 38,
                  bg: _pCam ? c.gold : c.gold.withOpacity(0.18),
                  fg: _pCam ? Colors.white : c.gold,
                  onTap: _togglePracticeCam,
                ),
              ),
            // راهنما (چی بگم؟) — آیکونِ لامپِ کوچک؛ منو در پایین باز می‌شود نه روی ویدیو
            if (widget.onHint != null && !widget.listenMode)
              Opacity(
                opacity: (_hintLoading ||
                        _phase == _Phase.ringing ||
                        _phase == _Phase.thinking ||
                        _phase == _Phase.transcribing)
                    ? 0.45
                    : 1,
                child: TourTarget(id: 'call_hint', child: _circleBtn(
                  icon: _hintLoading
                      ? Icons.more_horiz_rounded
                      : Icons.lightbulb_outline_rounded,
                  tip: _tr(context, 'راهنما: چی بگم؟', 'Hint: what do I say?'),
                  size: 38,
                  bg: c.gold.withOpacity(0.18),
                  fg: c.gold,
                  onTap: () {
                    if (_hintLoading ||
                        _phase == _Phase.ringing ||
                        _phase == _Phase.thinking ||
                        _phase == _Phase.transcribing) {
                      return;
                    }
                    _askHint();
                  },
                )),
              ),
          ],
        ),
          ),
          );
          }),
        ),
        const SizedBox(height: 6),
        if (!widget.listenMode)
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _miniToggle(
                  c,
                  _tr(context, 'دست‌آزاد', 'Hands-free'),
                  _handsFree,
                  (v) => setState(() => _handsFree = v),
                  img: 'hands_free',
                ),
                // 🎯 چک کردنِ تلفظ: هم در تمرین و هم در تماسِ زنده (پیش‌فرض خاموش)
                if (widget.onHint != null) ...[
                  const SizedBox(width: 14),
                  _miniToggle(
                    c,
                    _tr(context, 'چک کردنِ تلفظ', 'Check pronunciation'),
                    _checkPron,
                    (v) => setState(() => _checkPron = v),
                    img: 'pron_check',
                  ),
                ],
              ],
            ),
          ),
        ),

        if (_info.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(_info,
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
          ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                Text(_error,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.rose, fontSize: 12)),
                if (_phase == _Phase.error && _lastText.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _submit(_lastText, retry: true),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(_tr(context, 'تلاش دوباره', 'Try again')),
                  ),
              ],
            ),
          ),

        // ── دستیار صوتی هنوز آماده نیست: بدونِ هیچ اشاره‌ای به «دانلود» ──
        if (_needModel)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.goldSoft,
              border: Border.all(color: c.gold),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _tr(
                      context,
                      'دستیار صوتی در حال آماده‌سازیِ نهایی است و تا چند دقیقه‌ی دیگه فعال می‌شه. تا اون موقع می‌تونی با دکمه‌ی کیبورد تایپ کنی و گفتگو رو ادامه بدی.',
                      'Your voice assistant is getting its final touches and will be ready in a few minutes. Meanwhile you can keep chatting by typing with the keyboard button.',
                    ),
                    style: TextStyle(color: c.ink, fontSize: 12.5, height: 1.5),
                  ),
                ),
              ],
            ),
          ),

      ],
    );
  }
}

/// صورتِ کارتونیِ آواتار: چشم، ابرو و دهانی که موقعِ حرف‌زدن تکان می‌خورد.
class _TalkingFacePainter extends CustomPainter {
  final Color hair;
  final double mouth; // 0 = بسته .. 1 = کاملاً باز
  final double blink; // 0 = باز .. 1 = بسته
  final bool smile;
  const _TalkingFacePainter({
    required this.hair,
    required this.mouth,
    required this.blink,
    required this.smile,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // پوست
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6D3AE), Color(0xFFE8B98C)],
        ).createShader(Offset.zero & size),
    );
    // مو
    final hairPath = Path()
      ..moveTo(0, h * 0.40)
      ..quadraticBezierTo(w * 0.05, h * 0.02, w * 0.5, h * 0.0)
      ..quadraticBezierTo(w * 0.95, h * 0.02, w, h * 0.40)
      ..quadraticBezierTo(w * 0.80, h * 0.20, w * 0.5, h * 0.22)
      ..quadraticBezierTo(w * 0.20, h * 0.20, 0, h * 0.40)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = hair);
    // گونه‌ها
    final cheek = Paint()..color = const Color(0x33E57373);
    canvas.drawCircle(Offset(w * 0.22, h * 0.62), w * 0.07, cheek);
    canvas.drawCircle(Offset(w * 0.78, h * 0.62), w * 0.07, cheek);
    // ابرو
    final brow = Paint()
      ..color = hair
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;
    final browUp = h * 0.012 * mouth;
    canvas.drawLine(Offset(w * 0.24, h * 0.32 - browUp),
        Offset(w * 0.40, h * 0.31 - browUp), brow);
    canvas.drawLine(Offset(w * 0.60, h * 0.31 - browUp),
        Offset(w * 0.76, h * 0.32 - browUp), brow);
    // چشم‌ها
    final eyeH = h * 0.085 * (1 - blink * 0.92);
    final eye = Paint()..color = const Color(0xFF2B2118);
    for (final cx in [w * 0.32, w * 0.68]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx, h * 0.45),
              width: w * 0.085,
              height: eyeH.clamp(1.0, h)),
          eye);
      if (blink < 0.5) {
        canvas.drawCircle(Offset(cx + w * 0.012, h * 0.435), w * 0.013,
            Paint()..color = Colors.white);
      }
    }
    // بینی
    canvas.drawLine(
        Offset(w * 0.5, h * 0.50),
        Offset(w * 0.5, h * 0.58),
        Paint()
          ..color = const Color(0x33000000)
          ..strokeWidth = w * 0.015
          ..strokeCap = StrokeCap.round);
    // دهان
    final cx = w * 0.5;
    final cy = h * 0.74;
    if (mouth < 0.08) {
      final lip = Paint()
        ..color = const Color(0xFF8E3B2F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.028
        ..strokeCap = StrokeCap.round;
      final curve = smile ? h * 0.05 : h * 0.012;
      final path = Path()
        ..moveTo(cx - w * 0.12, cy)
        ..quadraticBezierTo(cx, cy + curve * 2, cx + w * 0.12, cy);
      canvas.drawPath(path, lip);
    } else {
      final mw = w * (0.20 + 0.06 * mouth);
      final mh = h * (0.03 + 0.17 * mouth);
      final rect =
          Rect.fromCenter(center: Offset(cx, cy + mh * 0.2), width: mw, height: mh);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(mh * 0.8));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF5A1A17));
      // دندان‌های بالا
      canvas.save();
      canvas.clipRRect(rr);
      canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width, mh * 0.28),
          Paint()..color = Colors.white);
      // زبان
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx, rect.bottom - mh * 0.12),
              width: mw * 0.6,
              height: mh * 0.45),
          Paint()..color = const Color(0xFFE0707A));
      canvas.restore();
      canvas.drawRRect(
          rr,
          Paint()
            ..color = const Color(0xFF8E3B2F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.02);
    }
  }

  @override
  bool shouldRepaint(_TalkingFacePainter o) =>
      o.mouth != mouth ||
      o.blink != blink ||
      o.smile != smile ||
      o.hair != hair;
}

class _NoModel implements Exception {}


/// پس‌زمینه‌ی ویدیو کال؛ برای هر شخصیت یک صحنه‌ی جدا (کلاس، آشپزخانه، دفتر، لابیِ هتل، نئون، کلینیک).
class _CallBackdropPainter extends CustomPainter {
  final String id;
  final Color base;
  final String hint; // نقش/سناریو/ایموجیِ شخصیت؛ برای انتخابِ صحنه‌ی شخصیت‌های ساخته‌شده
  const _CallBackdropPainter(this.id, this.base, {this.hint = ''});

  Color _l(double t) => Color.lerp(base, Colors.white, t)!;
  Color _d(double t) => Color.lerp(base, Colors.black, t)!;

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  /// موضوعِ صحنه: برای شخصیت‌های آماده همان id؛ برای شخصیت‌های ساخته‌شده از روی نقش/سناریو/ایموجی حدس زده می‌شود.
  String get _scene {
    switch (id) {
      case 'jimmy':
      case 'emma':
      case 'daniel':
      case 'sofia':
      case 'alex':
      case 'drlee':
        return id;
    }
    final t = hint.toLowerCase();
    bool has(List<String> k) => k.any((e) => t.contains(e));
    if (has(['doctor', 'nurse', 'clinic', 'hospital', 'pharmac', 'medical', 'دکتر', 'پزشک', 'پرستار', 'بیمارستان', 'کلینیک', 'داروخانه', '⚕', '🩺', '💊'])) return 'drlee';
    if (has(['barista', 'coffee', 'cafe', 'café', 'chef', 'restaurant', 'waiter', 'waitress', 'baker', 'kitchen', 'کافه', 'قهوه', 'آشپز', 'رستوران', 'گارسون', '🍳', '☕', '🍕', '🍰'])) return 'emma';
    if (has(['airport', 'flight', 'tour guide', 'traveler', 'traveller', 'passport', 'airline', 'سفر', 'فرودگاه', 'پرواز', 'مسافر', 'گردشگر', '✈', '🧳', '🛫', '🗺'])) return 'travel';
    if (has(['beach', 'ocean', 'seaside', 'surf', 'island', 'sailor', 'دریا', 'ساحل', 'جزیره', '🏖', '🌊', '🏄', '⛵'])) return 'beach';
    if (has(['hiking', 'hiker', 'mountain', 'nature', 'forest', 'camping', 'garden', 'farm', 'کوه', 'طبیعت', 'باغ', 'جنگل', 'کمپ', '🌲', '🏔', '🌳', '🏕', '🌿'])) return 'nature';
    if (has(['developer', 'programmer', 'software', 'engineer', 'computer', 'hacker', 'startup', 'scientist', 'laborator', 'technolog', 'برنامه', 'مهندس', 'کامپیوتر', 'فناوری', 'دانشمند', 'آزمایشگاه', '💻', '🔬', '🧪'])) return 'tech';
    if (has(['library', 'librarian', 'writer', 'author', 'poet', 'novel', 'کتابخانه', 'کتاب', 'نویسنده', 'شاعر', '📚', '📖', '✍'])) return 'library';
    if (has(['music', 'singer', 'concert', 'party', 'gamer', 'موسیقی', 'خواننده', 'پارتی', 'گیم', '🎵', '🎸', '🎤', '🎧', '🎮'])) return 'alex';
    if (has(['hotel', 'reception', 'concierge', 'resort', 'هتل', 'پذیرش', '🏨', '🛎'])) return 'sofia';
    if (has(['interview', 'manager', 'boss', 'office', 'business', 'company', 'recruit', 'مصاحبه', 'مدیر', 'شرکت', 'دفتر', '💼', '👔'])) return 'daniel';
    if (has(['teacher', 'tutor', 'professor', 'school', 'lecturer', 'classroom', 'معلم', 'استاد', 'مدرس', 'کلاس', 'مدرسه', 'دانشگاه', '🏫', '🎓'])) return 'jimmy';
    return 'room';
  }

  void _cloud(Canvas c, Offset o, double sc, double op) {
    final p = _fill(Colors.white.withOpacity(op));
    c.drawCircle(o + Offset(-18 * sc, 4 * sc), 12 * sc, p);
    c.drawCircle(o + Offset(0, -4 * sc), 17 * sc, p);
    c.drawCircle(o + Offset(20 * sc, 3 * sc), 13 * sc, p);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(o.dx - 30 * sc, o.dy + 2 * sc, 62 * sc, 14 * sc),
            Radius.circular(7 * sc)),
        p);
  }

  void _plant(Canvas c, Offset b, double sc) {
    final leaf = _fill(const Color(0xFF3E8E5A).withOpacity(0.78));
    final leaf2 = _fill(const Color(0xFF2F7048).withOpacity(0.78));
    for (var i = 0; i < 7; i++) {
      c.save();
      c.translate(b.dx, b.dy - 26 * sc);
      c.rotate(-1.25 + i * 0.42);
      c.drawOval(Rect.fromLTWH(-7 * sc, -62 * sc, 14 * sc, 62 * sc),
          i.isEven ? leaf : leaf2);
      c.restore();
    }
    c.drawPath(
        Path()
          ..moveTo(b.dx - 22 * sc, b.dy - 28 * sc)
          ..lineTo(b.dx + 22 * sc, b.dy - 28 * sc)
          ..lineTo(b.dx + 16 * sc, b.dy)
          ..lineTo(b.dx - 16 * sc, b.dy)
          ..close(),
        _fill(const Color(0xFFC9784A).withOpacity(0.88)));
    c.drawRect(Rect.fromLTWH(b.dx - 24 * sc, b.dy - 32 * sc, 48 * sc, 6 * sc),
        _fill(const Color(0xFFD98A5B).withOpacity(0.92)));
  }

  void _pine(Canvas c, Offset b, double sc) {
    c.drawRect(Rect.fromLTWH(b.dx - 3 * sc, b.dy - 10 * sc, 6 * sc, 14 * sc),
        _fill(const Color(0xFF5A3A24).withOpacity(0.85)));
    for (var i = 0; i < 3; i++) {
      final y = b.dy - 10 * sc - i * 18 * sc;
      final wd = (26 - i * 6) * sc;
      c.drawPath(
          Path()
            ..moveTo(b.dx - wd, y)
            ..lineTo(b.dx, y - 28 * sc)
            ..lineTo(b.dx + wd, y)
            ..close(),
          _fill(const Color(0xFF1F5D3C).withOpacity(0.88)));
    }
  }

  Path _ridge(Size s, double base, double amp, double phase, double freq) {
    final p = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width + 6; x += 6) {
      final y = base +
          amp * math.sin(x / s.width * freq * math.pi + phase) +
          amp * 0.45 * math.sin(x / s.width * freq * 2.3 * math.pi + phase * 1.7);
      p.lineTo(x, y);
    }
    p.lineTo(s.width, s.height);
    p.close();
    return p;
  }

  void _glow(Canvas c, Offset o, double r, Color col, double op) {
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = ui.Gradient.radial(o, r, [
          col.withOpacity(op),
          col.withOpacity(0),
        ]),
    );
  }

  void _bokeh(Canvas c, Size s, int n, int seed, double opMax) {
    final r = math.Random(seed);
    for (var i = 0; i < n; i++) {
      final o = Offset(r.nextDouble() * s.width, r.nextDouble() * s.height);
      final rad = 6 + r.nextDouble() * 22;
      c.drawCircle(o, rad,
          _fill(Colors.white.withOpacity(0.03 + r.nextDouble() * opMax)));
    }
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    switch (_scene) {
      case 'jimmy': // کلاسِ درس
        _glow(canvas, Offset(w * 0.85, h * 0.2), h * 0.55, Colors.white, 0.22);
        // تخته
        final board = RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.12, h * 0.17, w * 0.62, h * 0.34),
            const Radius.circular(8));
        canvas.drawRRect(board, _fill(_d(0.55).withOpacity(0.55)));
        canvas.drawRRect(board, _line(const Color(0xFFD6B98C).withOpacity(0.55), 4));
        final ch = _line(Colors.white.withOpacity(0.28), 2);
        canvas.drawLine(Offset(w * 0.17, h * 0.24), Offset(w * 0.42, h * 0.24), ch);
        canvas.drawLine(Offset(w * 0.17, h * 0.30), Offset(w * 0.56, h * 0.30), ch);
        canvas.drawLine(Offset(w * 0.17, h * 0.36), Offset(w * 0.34, h * 0.36), ch);
        final sq = Path()
          ..moveTo(w * 0.52, h * 0.38)
          ..quadraticBezierTo(w * 0.58, h * 0.30, w * 0.64, h * 0.38)
          ..quadraticBezierTo(w * 0.68, h * 0.45, w * 0.60, h * 0.45);
        canvas.drawPath(sq, ch);
        // پنجره + پرتوِ نور
        final win = Rect.fromLTWH(w * 0.80, h * 0.10, w * 0.15, h * 0.28);
        canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)),
            _fill(Colors.white.withOpacity(0.18)));
        canvas.drawLine(win.topCenter, win.bottomCenter, _line(Colors.white38, 2));
        canvas.drawLine(win.centerLeft, win.centerRight, _line(Colors.white38, 2));
        final beam = Path()
          ..moveTo(win.left, win.bottom)
          ..lineTo(win.right, win.bottom)
          ..lineTo(w * 0.55, h * 0.95)
          ..lineTo(w * 0.25, h * 0.95)
          ..close();
        canvas.drawPath(beam, _fill(Colors.white.withOpacity(0.05)));
        // قفسه‌ی کتاب
        final r = math.Random(3);
        var x = 0.0;
        while (x < w * 0.22) {
          final bw = 7 + r.nextDouble() * 7, bh = 26 + r.nextDouble() * 22;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(w * 0.04 + x, h * 0.62 - bh, bw, bh),
                  const Radius.circular(2)),
              _fill(_l(0.2 + r.nextDouble() * 0.3).withOpacity(0.35)));
          x += bw + 2;
        }
        canvas.drawLine(Offset(w * 0.03, h * 0.62), Offset(w * 0.28, h * 0.62),
            _line(Colors.white24, 3));
        break;

      case 'emma': // آشپزخانه
        final tile = _line(Colors.white.withOpacity(0.07), 1);
        for (var x = 0.0; x < w; x += 34) {
          canvas.drawLine(Offset(x, h * 0.34), Offset(x, h), tile);
        }
        for (var y = h * 0.34; y < h; y += 34) {
          canvas.drawLine(Offset(0, y), Offset(w, y), tile);
        }
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.34),
            _fill(_d(0.35).withOpacity(0.35)));
        // قفسه و شیشه‌های ادویه
        canvas.drawRect(Rect.fromLTWH(w * 0.05, h * 0.20, w * 0.38, 5),
            _fill(const Color(0xFFD6A86B).withOpacity(0.6)));
        final jars = [0.07, 0.15, 0.23, 0.31, 0.37];
        for (var i = 0; i < jars.length; i++) {
          final jh = 20 + (i % 3) * 7.0;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(w * jars[i], h * 0.20 - jh, 16, jh),
                  const Radius.circular(4)),
              _fill(Colors.white.withOpacity(0.16 + 0.04 * (i % 2))));
        }
        // لامپ‌های آویز
        for (final lx in [0.70, 0.88]) {
          canvas.drawLine(Offset(w * lx, 0), Offset(w * lx, h * 0.12),
              _line(Colors.white38, 1.5));
          final lamp = Path()
            ..moveTo(w * lx - 16, h * 0.17)
            ..quadraticBezierTo(w * lx, h * 0.07, w * lx + 16, h * 0.17)
            ..close();
          canvas.drawPath(lamp, _fill(const Color(0xFFFFD27A).withOpacity(0.85)));
          _glow(canvas, Offset(w * lx, h * 0.19), 70, const Color(0xFFFFD27A), 0.35);
        }
        // پیشخوان
        canvas.drawRect(Rect.fromLTWH(0, h * 0.86, w, h * 0.14),
            _fill(_d(0.45).withOpacity(0.55)));
        canvas.drawLine(Offset(0, h * 0.86), Offset(w, h * 0.86),
            _line(Colors.white.withOpacity(0.25), 2));
        break;

      case 'daniel': // دفتر کار با منظره‌ی شهر
        _glow(canvas, Offset(w * 0.2, h * 0.18), h * 0.5,
            const Color(0xFFFFB86B), 0.28);
        final r = math.Random(11);
        var x = -10.0;
        while (x < w) {
          final bw = 28 + r.nextDouble() * 34;
          final bh = h * (0.22 + r.nextDouble() * 0.30);
          final top = h * 0.74 - bh;
          canvas.drawRect(Rect.fromLTWH(x, top, bw, h), _fill(_d(0.5).withOpacity(0.7)));
          for (var wy = top + 8; wy < h * 0.72; wy += 12) {
            for (var wx = x + 5; wx < x + bw - 6; wx += 9) {
              if (r.nextDouble() > 0.55) {
                canvas.drawRect(Rect.fromLTWH(wx, wy, 4, 6),
                    _fill(const Color(0xFFFFE29A).withOpacity(0.55)));
              }
            }
          }
          x += bw + 3;
        }
        // قابِ پنجره‌ی شیشه‌ای
        final f = _line(Colors.white.withOpacity(0.22), 3);
        canvas.drawRect(Rect.fromLTWH(6, 6, w - 12, h * 0.74), f);
        canvas.drawLine(Offset(w * 0.33, 6), Offset(w * 0.33, h * 0.74 + 6), f);
        canvas.drawLine(Offset(w * 0.66, 6), Offset(w * 0.66, h * 0.74 + 6), f);
        // میز
        canvas.drawRect(Rect.fromLTWH(0, h * 0.88, w, h * 0.12),
            _fill(Colors.black.withOpacity(0.35)));
        break;

      case 'sofia': // لابیِ هتل
        _glow(canvas, Offset(w * 0.5, h * 0.05), h * 0.6,
            const Color(0xFFFFD98A), 0.30);
        final arch = _line(const Color(0xFFE9C46A).withOpacity(0.45), 3);
        for (var i = 0; i < 3; i++) {
          final cx = w * (0.17 + i * 0.33);
          final aw = w * 0.26;
          final p = Path()
            ..moveTo(cx - aw / 2, h * 0.80)
            ..lineTo(cx - aw / 2, h * 0.38)
            ..arcToPoint(Offset(cx + aw / 2, h * 0.38),
                radius: Radius.circular(aw / 2))
            ..lineTo(cx + aw / 2, h * 0.80);
          canvas.drawPath(p, _fill(Colors.white.withOpacity(0.05)));
          canvas.drawPath(p, arch);
        }
        // لوستر
        canvas.drawLine(Offset(w * 0.5, 0), Offset(w * 0.5, h * 0.08),
            _line(const Color(0xFFE9C46A), 1.5));
        for (var i = -3; i <= 3; i++) {
          canvas.drawCircle(Offset(w * 0.5 + i * 11, h * 0.10 + (i.abs()) * 5),
              3.2, _fill(const Color(0xFFFFE9A8)));
        }
        // کف مرمر
        final floor = Rect.fromLTWH(0, h * 0.80, w, h * 0.20);
        canvas.drawRect(
            floor,
            Paint()
              ..shader = ui.Gradient.linear(floor.topCenter, floor.bottomCenter, [
                Colors.white.withOpacity(0.16),
                Colors.black.withOpacity(0.25),
              ]));
        for (var i = 1; i < 6; i++) {
          canvas.drawLine(Offset(w * i / 6, h * 0.80), Offset(w * (i - 3) / 3 + w * 0.5, h),
              _line(Colors.white.withOpacity(0.06), 1));
        }
        _bokeh(canvas, s, 14, 5, 0.07);
        break;

      case 'alex': // نئون و موسیقی
        final r = math.Random(21);
        for (var i = 0; i < 4; i++) {
          final y = h * (0.12 + i * 0.16);
          canvas.drawLine(Offset(-10, y + 40), Offset(w + 10, y - 40),
              _line(Colors.white.withOpacity(0.05), 14));
        }
        final neon = [const Color(0xFFFF4FD8), const Color(0xFF38E8FF), const Color(0xFFB6FF3B)];
        for (var i = 0; i < 3; i++) {
          final o = Offset(w * (0.18 + i * 0.32), h * (0.26 + (i % 2) * 0.18));
          _glow(canvas, o, 70, neon[i], 0.25);
          canvas.drawCircle(o, 38 + i * 8.0, _line(neon[i].withOpacity(0.7), 3));
        }
        // اکولایزر
        final bw = w / 28;
        for (var i = 0; i < 26; i++) {
          final bh = 14 + r.nextDouble() * 60;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(6 + i * bw, h - bh, bw - 3, bh),
                  const Radius.circular(3)),
              _fill(neon[i % 3].withOpacity(0.38)));
        }
        break;

      case 'drlee': // کلینیک
        _glow(canvas, Offset(w * 0.5, h * 0.35), h * 0.7, Colors.white, 0.14);
        // پنجره‌ی کرکره‌ای
        final win = Rect.fromLTWH(w * 0.06, h * 0.12, w * 0.30, h * 0.34);
        canvas.drawRRect(RRect.fromRectAndRadius(win, const Radius.circular(6)),
            _fill(Colors.white.withOpacity(0.14)));
        for (var y = win.top + 6; y < win.bottom; y += 9) {
          canvas.drawLine(Offset(win.left + 4, y), Offset(win.right - 4, y),
              _line(Colors.white.withOpacity(0.22), 3));
        }
        // صلیبِ پزشکی
        final cc = Offset(w * 0.84, h * 0.22);
        final cp = _fill(Colors.white.withOpacity(0.18));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: cc, width: 16, height: 54),
                const Radius.circular(4)),
            cp);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(center: cc, width: 54, height: 16),
                const Radius.circular(4)),
            cp);
        // ضربان قلب
        final y0 = h * 0.62;
        final ecg = Path()..moveTo(0, y0);
        for (var x = 0.0; x < w; x += 120) {
          ecg
            ..lineTo(x + 30, y0)
            ..lineTo(x + 40, y0 - 10)
            ..lineTo(x + 50, y0 + 6)
            ..lineTo(x + 60, y0 - 34)
            ..lineTo(x + 70, y0 + 20)
            ..lineTo(x + 80, y0)
            ..lineTo(x + 120, y0);
        }
        canvas.drawPath(ecg, _line(Colors.white.withOpacity(0.16), 2.5));
        _bokeh(canvas, s, 8, 9, 0.05);
        break;

      case 'nature': // کوه و دشت
        final sky = Rect.fromLTWH(0, 0, w, h);
        canvas.drawRect(
            sky,
            Paint()
              ..shader = ui.Gradient.linear(sky.topCenter, sky.bottomCenter, [
                const Color(0xFF9FD8FF).withOpacity(0.45),
                const Color(0xFFFFE9C2).withOpacity(0.18),
              ]));
        _glow(canvas, Offset(w * 0.82, h * 0.16), h * 0.45,
            const Color(0xFFFFF1B8), 0.55);
        canvas.drawCircle(Offset(w * 0.82, h * 0.16), 22,
            _fill(const Color(0xFFFFF4C2).withOpacity(0.9)));
        _cloud(canvas, Offset(w * 0.22, h * 0.13), 1.0, 0.45);
        _cloud(canvas, Offset(w * 0.55, h * 0.24), 0.7, 0.32);
        canvas.drawPath(_ridge(s, h * 0.58, 26, 0.4, 2.0),
            _fill(const Color(0xFF6C8FB0).withOpacity(0.45)));
        canvas.drawPath(_ridge(s, h * 0.68, 20, 2.1, 2.6),
            _fill(const Color(0xFF3E8E5A).withOpacity(0.50)));
        canvas.drawPath(_ridge(s, h * 0.80, 14, 4.0, 3.2),
            _fill(const Color(0xFF2F7048).withOpacity(0.70)));
        for (final t in [
          [0.07, 0.80, 1.2],
          [0.16, 0.84, 0.9],
          [0.90, 0.78, 1.3],
          [0.80, 0.84, 0.85],
        ]) {
          _pine(canvas, Offset(w * t[0], h * t[1]), t[2]);
        }
        break;

      case 'beach': // ساحل
        final bsky = Rect.fromLTWH(0, 0, w, h * 0.52);
        canvas.drawRect(
            bsky,
            Paint()
              ..shader = ui.Gradient.linear(bsky.topCenter, bsky.bottomCenter, [
                const Color(0xFF7CC8FF).withOpacity(0.45),
                const Color(0xFFFFE1B0).withOpacity(0.30),
              ]));
        _glow(canvas, Offset(w * 0.2, h * 0.2), h * 0.5,
            const Color(0xFFFFF1B8), 0.55);
        canvas.drawCircle(Offset(w * 0.2, h * 0.2), 20,
            _fill(const Color(0xFFFFF4C2).withOpacity(0.92)));
        _cloud(canvas, Offset(w * 0.62, h * 0.14), 0.9, 0.40);
        final sea = Rect.fromLTWH(0, h * 0.50, w, h * 0.30);
        canvas.drawRect(
            sea,
            Paint()
              ..shader = ui.Gradient.linear(sea.topCenter, sea.bottomCenter, [
                const Color(0xFF2FA4D8).withOpacity(0.55),
                const Color(0xFF14708F).withOpacity(0.70),
              ]));
        for (var k = 0; k < 6; k++) {
          final wy = h * (0.54 + k * 0.042);
          final wp = Path()..moveTo(0, wy);
          for (var x = 0.0; x <= w; x += 8) {
            wp.lineTo(x, wy + 3 * math.sin(x / 22 + k * 1.3));
          }
          canvas.drawPath(wp, _line(Colors.white.withOpacity(0.16), 1.6));
        }
        // قایق بادبانی
        canvas.drawPath(
            Path()
              ..moveTo(w * 0.72, h * 0.50)
              ..lineTo(w * 0.72, h * 0.40)
              ..lineTo(w * 0.78, h * 0.50)
              ..close(),
            _fill(Colors.white.withOpacity(0.85)));
        canvas.drawLine(Offset(w * 0.69, h * 0.505), Offset(w * 0.79, h * 0.505),
            _line(Colors.white.withOpacity(0.8), 3));
        final sand = Rect.fromLTWH(0, h * 0.78, w, h * 0.22);
        canvas.drawRect(
            sand,
            Paint()
              ..shader = ui.Gradient.linear(sand.topCenter, sand.bottomCenter, [
                const Color(0xFFF1D7A0).withOpacity(0.55),
                const Color(0xFFC9A66B).withOpacity(0.65),
              ]));
        // نخل
        final trunk = Path()
          ..moveTo(w * 0.90, h * 0.92)
          ..quadraticBezierTo(w * 0.95, h * 0.70, w * 0.88, h * 0.50);
        canvas.drawPath(trunk, _line(const Color(0xFF8A5A3B).withOpacity(0.85), 7));
        for (var i = -3; i <= 3; i++) {
          final leaf = Path()
            ..moveTo(w * 0.88, h * 0.50)
            ..quadraticBezierTo(w * 0.88 + i * 12, h * 0.50 - 26,
                w * 0.88 + i * 24, h * 0.52 + i.abs() * 7);
          canvas.drawPath(leaf, _line(const Color(0xFF2F8A55).withOpacity(0.85), 5));
        }
        break;

      case 'travel': // سالنِ فرودگاه
        final tw = Rect.fromLTWH(6, 6, w - 12, h * 0.62);
        canvas.drawRect(
            tw,
            Paint()
              ..shader = ui.Gradient.linear(tw.topCenter, tw.bottomCenter, [
                const Color(0xFF6DB8F2).withOpacity(0.50),
                const Color(0xFFFFE6B8).withOpacity(0.30),
              ]));
        canvas.save();
        canvas.clipRect(tw);
        _cloud(canvas, Offset(w * 0.20, h * 0.30), 1.3, 0.35);
        _cloud(canvas, Offset(w * 0.55, h * 0.50), 1.0, 0.28);
        canvas.drawLine(Offset(w * 0.30, h * 0.40), Offset(w * 0.70, h * 0.22),
            _line(Colors.white.withOpacity(0.22), 3));
        canvas.save();
        canvas.translate(w * 0.74, h * 0.20);
        canvas.rotate(-0.34);
        final pf = _fill(Colors.white.withOpacity(0.88));
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 76, height: 13), pf);
        canvas.drawPath(
            Path()
              ..moveTo(-6, 0)
              ..lineTo(8, -24)
              ..lineTo(17, -24)
              ..lineTo(10, 0)
              ..close(),
            pf);
        canvas.drawPath(
            Path()
              ..moveTo(-6, 0)
              ..lineTo(8, 24)
              ..lineTo(17, 24)
              ..lineTo(10, 0)
              ..close(),
            pf);
        canvas.drawPath(
            Path()
              ..moveTo(-32, 0)
              ..lineTo(-40, -15)
              ..lineTo(-31, -15)
              ..lineTo(-22, 0)
              ..close(),
            pf);
        canvas.restore();
        canvas.restore();
        final tf = _line(Colors.white.withOpacity(0.30), 3);
        canvas.drawRect(tw, tf);
        canvas.drawLine(Offset(w * 0.33, 6), Offset(w * 0.33, tw.bottom), tf);
        canvas.drawLine(Offset(w * 0.66, 6), Offset(w * 0.66, tw.bottom), tf);
        final tfl = Rect.fromLTWH(0, h * 0.68, w, h * 0.32);
        canvas.drawRect(
            tfl,
            Paint()
              ..shader = ui.Gradient.linear(tfl.topCenter, tfl.bottomCenter, [
                Colors.white.withOpacity(0.16),
                Colors.black.withOpacity(0.30),
              ]));
        // چمدان‌ها
        void suitcase(double x, double y, double sw, double sh, Color c) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, y - sh, sw, sh), const Radius.circular(6)),
              _fill(c.withOpacity(0.80)));
          canvas.drawLine(Offset(x + sw * 0.5, y - sh), Offset(x + sw * 0.5, y - sh - 12),
              _line(Colors.white.withOpacity(0.6), 3));
          canvas.drawLine(Offset(x + sw * 0.3, y - sh * 0.9), Offset(x + sw * 0.3, y - sh * 0.1),
              _line(Colors.black.withOpacity(0.18), 2));
          canvas.drawLine(Offset(x + sw * 0.7, y - sh * 0.9), Offset(x + sw * 0.7, y - sh * 0.1),
              _line(Colors.black.withOpacity(0.18), 2));
        }
        suitcase(w * 0.05, h * 0.94, 46, 62, const Color(0xFFE76F51));
        suitcase(w * 0.17, h * 0.94, 36, 46, const Color(0xFF2A9D8F));
        suitcase(w * 0.82, h * 0.94, 44, 56, const Color(0xFFE9C46A));
        break;

      case 'tech': // محیطِ فناوری و کد
        final gl = _line(Colors.white.withOpacity(0.05), 1);
        for (var x = 0.0; x < w; x += 28) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), gl);
        }
        for (var y = 0.0; y < h; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(w, y), gl);
        }
        _glow(canvas, Offset(w * 0.15, h * 0.3), h * 0.5, const Color(0xFF38E8FF), 0.22);
        _glow(canvas, Offset(w * 0.88, h * 0.25), h * 0.5, const Color(0xFFB57BFF), 0.22);
        final tr = math.Random(17);
        final neonT = [const Color(0xFF38E8FF), const Color(0xFF7CFFB2), const Color(0xFFFF7AD9)];
        for (final m in [
          Rect.fromLTWH(w * 0.04, h * 0.13, w * 0.24, h * 0.22),
          Rect.fromLTWH(w * 0.72, h * 0.11, w * 0.24, h * 0.24),
        ]) {
          canvas.drawRRect(RRect.fromRectAndRadius(m, const Radius.circular(8)),
              _fill(Colors.black.withOpacity(0.45)));
          canvas.drawRRect(RRect.fromRectAndRadius(m, const Radius.circular(8)),
              _line(const Color(0xFF38E8FF).withOpacity(0.50), 2));
          var ly = m.top + 12;
          while (ly < m.bottom - 8) {
            final ind = (tr.nextInt(3)) * 10.0;
            final lw = 14 + tr.nextDouble() * math.max(4.0, m.width - 40 - ind);
            canvas.drawLine(Offset(m.left + 12 + ind, ly),
                Offset(m.left + 12 + ind + lw, ly),
                _line(neonT[tr.nextInt(3)].withOpacity(0.65), 3));
            ly += 12;
          }
        }
        // ردِ مدار
        final cp = _line(const Color(0xFF38E8FF).withOpacity(0.20), 2);
        canvas.drawPath(
            Path()
              ..moveTo(0, h * 0.58)
              ..lineTo(w * 0.22, h * 0.58)
              ..lineTo(w * 0.28, h * 0.66)
              ..lineTo(w * 0.40, h * 0.66),
            cp);
        canvas.drawPath(
            Path()
              ..moveTo(w, h * 0.62)
              ..lineTo(w * 0.80, h * 0.62)
              ..lineTo(w * 0.74, h * 0.70)
              ..lineTo(w * 0.62, h * 0.70),
            cp);
        canvas.drawCircle(Offset(w * 0.40, h * 0.66), 4, _fill(const Color(0xFF38E8FF).withOpacity(0.8)));
        canvas.drawCircle(Offset(w * 0.62, h * 0.70), 4, _fill(const Color(0xFFB57BFF).withOpacity(0.8)));
        canvas.drawRect(Rect.fromLTWH(0, h * 0.88, w, h * 0.12),
            _fill(Colors.black.withOpacity(0.35)));
        break;

      case 'library': // کتابخانه
        _glow(canvas, Offset(w * 0.5, h * 0.04), h * 0.65, const Color(0xFFFFD98A), 0.30);
        final lr = math.Random(29);
        for (final x0 in [8.0, w * 0.74]) {
          final sw0 = w * 0.26 - 8;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(x0 - 4, h * 0.06, sw0 + 8, h * 0.80),
                  const Radius.circular(6)),
              _fill(const Color(0xFF5A3A24).withOpacity(0.45)));
          for (var row = 0; row < 4; row++) {
            final by = h * (0.22 + row * 0.19);
            var bx = x0;
            while (bx < x0 + sw0 - 8) {
              final bw = 7 + lr.nextDouble() * 7;
              final bh = 24 + lr.nextDouble() * 22;
              canvas.drawRRect(
                  RRect.fromRectAndRadius(
                      Rect.fromLTWH(bx, by - bh, bw, bh), const Radius.circular(2)),
                  _fill(_l(0.15 + lr.nextDouble() * 0.55).withOpacity(0.55)));
              bx += bw + 1.5;
            }
            canvas.drawRect(Rect.fromLTWH(x0 - 2, by, sw0 + 4, 5),
                _fill(const Color(0xFFD6A86B).withOpacity(0.75)));
          }
        }
        // لامپِ مطالعه
        canvas.drawLine(Offset(w * 0.5, 0), Offset(w * 0.5, h * 0.07),
            _line(const Color(0xFFE9C46A), 1.5));
        canvas.drawPath(
            Path()
              ..moveTo(w * 0.5 - 22, h * 0.12)
              ..quadraticBezierTo(w * 0.5, h * 0.04, w * 0.5 + 22, h * 0.12)
              ..close(),
            _fill(const Color(0xFF2A9D8F).withOpacity(0.85)));
        canvas.drawRect(Rect.fromLTWH(0, h * 0.88, w, h * 0.12),
            _fill(const Color(0xFF3B2616).withOpacity(0.45)));
        break;

      default: // اتاقِ دنج؛ شخصیت‌های ساخته‌شده توسط کاربر (وقتی موضوعِ دیگری تشخیص داده نشود)
        final wall = Rect.fromLTWH(0, 0, w, h * 0.74);
        canvas.drawRect(
            wall,
            Paint()
              ..shader = ui.Gradient.linear(wall.topCenter, wall.bottomCenter, [
                _l(0.16).withOpacity(0.30),
                _d(0.10).withOpacity(0.0),
              ]));
        _glow(canvas, Offset(w * 0.74, h * 0.24), h * 0.55,
            const Color(0xFFFFE9B8), 0.30);
        // پنجره
        final win = Rect.fromLTWH(w * 0.62, h * 0.09, w * 0.26, h * 0.34);
        final wr = RRect.fromRectAndRadius(win, const Radius.circular(8));
        canvas.drawRRect(
            wr,
            Paint()
              ..shader = ui.Gradient.linear(win.topCenter, win.bottomCenter, [
                const Color(0xFF9FD3FF).withOpacity(0.55),
                const Color(0xFFFFE2A8).withOpacity(0.45),
              ]));
        canvas.save();
        canvas.clipRRect(wr);
        _cloud(canvas, Offset(win.left + win.width * 0.35, win.top + win.height * 0.38), 0.8, 0.50);
        canvas.restore();
        canvas.drawRRect(wr, _line(Colors.white.withOpacity(0.55), 4));
        canvas.drawLine(win.topCenter, win.bottomCenter, _line(Colors.white.withOpacity(0.50), 3));
        canvas.drawLine(win.centerLeft, win.centerRight, _line(Colors.white.withOpacity(0.50), 3));
        for (final cx0 in [win.left - 20, win.right - 4]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(cx0, win.top - 10, 24, win.height + 28),
                  const Radius.circular(6)),
              _fill(_d(0.30).withOpacity(0.50)));
        }
        canvas.drawLine(Offset(win.left - 26, win.top - 10), Offset(win.right + 26, win.top - 10),
            _line(const Color(0xFFD6B98C).withOpacity(0.75), 3));
        // قاب عکس
        final fr = Rect.fromLTWH(w * 0.07, h * 0.09, 50, 38);
        canvas.drawRRect(RRect.fromRectAndRadius(fr, const Radius.circular(3)),
            _fill(Colors.white.withOpacity(0.14)));
        canvas.drawRRect(RRect.fromRectAndRadius(fr, const Radius.circular(3)),
            _line(const Color(0xFFD6B98C).withOpacity(0.75), 3));
        canvas.drawPath(
            Path()
              ..moveTo(fr.left + 6, fr.bottom - 6)
              ..lineTo(fr.left + 20, fr.top + 16)
              ..lineTo(fr.left + 30, fr.bottom - 12)
              ..lineTo(fr.left + 36, fr.top + 22)
              ..lineTo(fr.right - 6, fr.bottom - 6)
              ..close(),
            _fill(Colors.white.withOpacity(0.28)));
        // قفسه‌ی شناور با کتاب و گلدان
        final shelfY = h * 0.33;
        final rb = math.Random(id.hashCode & 0xFFFF);
        var bx = w * 0.06;
        while (bx < w * 0.20) {
          final bw = 8 + rb.nextDouble() * 6;
          final bh = 22 + rb.nextDouble() * 16;
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromLTWH(bx, shelfY - bh, bw, bh), const Radius.circular(2)),
              _fill(_l(0.25 + rb.nextDouble() * 0.45).withOpacity(0.55)));
          bx += bw + 2;
        }
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(w * 0.24, shelfY - 16, 15, 16), const Radius.circular(4)),
            _fill(const Color(0xFFC9784A).withOpacity(0.85)));
        canvas.drawCircle(Offset(w * 0.24 + 7.5, shelfY - 22), 8,
            _fill(const Color(0xFF3E8E5A).withOpacity(0.80)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(w * 0.045, shelfY, w * 0.26, 6), const Radius.circular(3)),
            _fill(const Color(0xFFD6A86B).withOpacity(0.75)));
        // کفِ چوبی
        final floor = Rect.fromLTWH(0, h * 0.74, w, h * 0.26);
        canvas.drawRect(
            floor,
            Paint()
              ..shader = ui.Gradient.linear(floor.topCenter, floor.bottomCenter, [
                const Color(0xFF8A5A3B).withOpacity(0.45),
                const Color(0xFF4A2E1E).withOpacity(0.65),
              ]));
        for (final fy in [0.80, 0.87, 0.95]) {
          canvas.drawLine(Offset(0, h * fy), Offset(w, h * fy),
              _line(Colors.black.withOpacity(0.10), 1.5));
        }
        canvas.drawLine(Offset(0, h * 0.74), Offset(w, h * 0.74),
            _line(Colors.white.withOpacity(0.20), 3));
        canvas.drawOval(
            Rect.fromCenter(center: Offset(w * 0.5, h * 0.93), width: w * 0.72, height: 34),
            _fill(_l(0.30).withOpacity(0.25)));
        // گیاه و چراغِ ایستاده
        _plant(canvas, Offset(w * 0.10, h * 0.93), 1.3);
        canvas.drawLine(Offset(w * 0.93, h * 0.94), Offset(w * 0.93, h * 0.52),
            _line(const Color(0xFFD6B98C).withOpacity(0.75), 3));
        canvas.drawPath(
            Path()
              ..moveTo(w * 0.93 - 20, h * 0.54)
              ..lineTo(w * 0.93 + 20, h * 0.54)
              ..lineTo(w * 0.93 + 12, h * 0.46)
              ..lineTo(w * 0.93 - 12, h * 0.46)
              ..close(),
            _fill(const Color(0xFFFFD27A).withOpacity(0.90)));
        _glow(canvas, Offset(w * 0.93, h * 0.54), 80, const Color(0xFFFFD27A), 0.30);
        _bokeh(canvas, s, 8, id.hashCode & 0xFFFF, 0.05);
    }
    // سایه‌ی پایین برای خوانایی زیرنویس
    canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, h * 0.5), Offset(0, h), [
            Colors.black.withOpacity(0),
            Colors.black.withOpacity(0.38),
          ]));
  }

  @override
  bool shouldRepaint(covariant _CallBackdropPainter old) =>
      old.id != id || old.base != base || old.hint != hint;
}


/// 📜 کادرِ زیرنویسِ اسکرول‌پذیر که همیشه روی آخرین جمله می‌ماند.
/// - کنترلرِ مستقل (جابجاییِ تصویر/تمام‌صفحه کنترلرِ مشترک را به هم نمی‌ریزد)
/// - reverse: از پایین شروع می‌شود
/// - هر بار که ساخته شود (جمله‌ی جدید، ترجمه‌ی رسیده، جابجاییِ تصویرها) در همان فریم می‌چسبد پایین،
///   مگر اینکه کاربر عمداً تاریخچه را بالا برده باشد.
class _CcAutoScroll extends StatefulWidget {
  final List<Widget> children;
  const _CcAutoScroll({required this.children});

  @override
  State<_CcAutoScroll> createState() => _CcAutoScrollState();
}

class _CcAutoScrollState extends State<_CcAutoScroll> {
  final ScrollController _ctl = ScrollController();
  bool _pinned = true;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _snap() {
    if (!mounted || !_pinned || !_ctl.hasClients) return;
    final pos = _ctl.position;
    if (pos.pixels > 0.5) pos.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _snap());
    return LayoutBuilder(
      builder: (ctx, cons) => NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollEndNotification ||
              (n is ScrollUpdateNotification && n.dragDetails != null)) {
            _pinned = n.metrics.pixels <= 24;
          }
          return false;
        },
        child: SingleChildScrollView(
          controller: _ctl,
          reverse: true,
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: cons.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widget.children,
            ),
          ),
        ),
      ),
    );
  }
}
