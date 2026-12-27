import '../../core/translate/translate_hints.dart';
import '../../core/data/paid_content.dart' show PaidContent;
import '../../core/usage/free_limit.dart';
import '../../core/usage/conversations_index.dart';
import '../../core/usage/pro_i18n.dart';
import '../../core/widgets/locked_conversation_card.dart';
import '../../core/constants/level_colors.dart';
import '../../core/usage/pro_status.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/constants/education_threads.dart';
import '../../core/debug/hang_log.dart';
import '../../core/constants/topic_icons.dart';
import '../../core/constants/topic_images.dart';
import '../../core/constants/topic_titles.dart';
import '../../core/models/conversation.dart';
import '../../core/native/native_bridge.dart';
import '../../core/player_sync/playback_origin.dart';
import '../../core/player_sync/card_translation.dart';
import '../../core/player_sync/player_track.dart';
import '../../core/player_sync/sync_widgets.dart';
import '../../core/providers/conversation_provider.dart';
import '../../core/providers/card_view_provider.dart';
import '../../core/utils/num_format.dart';
import '../../core/widgets/topic_row_card.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/translation_provider.dart' show translationServiceProvider;
import '../../core/translate/known_translations.dart';
import '../../core/providers/read_ids_provider.dart';
import '../../core/router/back_handlers.dart';
import '../../core/storage/local_storage.dart'
    show sharedPrefsProvider, localStorageProvider;
import '../../core/tts/voice_slots.dart';
import '../../core/tts/speech_state.dart';
import '../../core/providers/speech_provider.dart';
import '../../core/player_sync/player_sync_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/level_chips.dart';
import '../../core/widgets/range_card.dart';
import '../../core/widgets/card_view_toggle.dart';
import '../../core/widgets/sync_item_card.dart';
import '../../core/community/community_api.dart';
import '../alphabet/alphabet_entry_card.dart';
import '../../core/stats/conv_progress.dart';
import '../studio/edu_lessons.dart';
import '../studio/studio_publish_sheet.dart';
import '../studio/studio_store.dart';
import '../shell/widgets/shell_header.dart';
import '../words/widgets/stage_chips_bar.dart' show StageChips;
import '../shell/widgets/spotlight_tour.dart' show TourTarget, SpotlightTour;
import '_hope_panel.dart' show uiContentDirection;
import 'scenario_practice.dart' show ScenarioPracticeSection;

class ConversationsTab extends ConsumerStatefulWidget {
  const ConversationsTab({super.key});

  @override
  ConsumerState<ConversationsTab> createState() => _ConversationsTabState();
}

class _ConversationsTabState extends ConsumerState<ConversationsTab> {
  String? _activeTopic;
  int? _openScenario;

  // 🎭 مکالمه‌ی واقعی بین دو نفر: «می‌شنوی» (A) = همیشه صدای مرد، «می‌گی» (B) = همیشه صدای زن.
  // هم متنِ اصلی و هم ترجمه‌ها (هر زبانی که در هدر انتخاب شده) برای هر نفر با همان جنسیت
  // و با مدلِ مخصوصِ همان زبان خوانده می‌شود. هدر عوض شد → صداها خودکار دوباره انتخاب می‌شوند.
  static const String _mainLang = 'en';
  final Map<String, ({String? male, String? female})> _langVoices = {};
  final Map<String, List<String>> _langIds = {}; // شناسه‌ی صداهای نصب‌شده (فعال اول)
  bool _voicesBusy = false;
  bool _voicesDirty = false;
  DateTime _lastVoiceLoad = DateTime.fromMillisecondsSinceEpoch(0);

  // 🎭 اگر برای یک زبان فقط صدای یک جنسیت نصب باشد (مثلاً فارسی: فقط «پویا»/«سارا»)، A و B با یک صدا
  // خوانده می‌شدند. صدای جنسیتِ ناموجود یک‌بار خودکار دانلود می‌شود و صدای فعالِ قبلیِ کاربر سرِ جایش می‌ماند.
  final Set<String> _autoVoiceAsked = <String>{}; // 'lang:gender'
  final Map<String, ({String? prevActive, String want})> _autoVoicePending = {};
  StreamSubscription<Map<String, dynamic>>? _dlSub;

  /// برچسبِ صدا نشانِ F/M دارد (مثلاً «Nicole · US · F»)؛ برای صداهای برنامه بعدش رده‌ی
  /// کیفیت هم می‌آید («Chloe · US · F · low»)، پس فقط به آخرِ برچسب تکیه نمی‌کنیم.
  static bool _isFemale(String label) =>
      RegExp(r'·\s*F(\s*·|\s*$)').hasMatch(label);
  static bool _isMale(String label) =>
      RegExp(r'·\s*M(\s*·|\s*$)').hasMatch(label);

  /// زبانِ متنِ اصلی + مبدأ + همه‌ی مقصدهای انتخاب‌شده در هدر
  Set<String> _wantedLangs() {
    final sel = ref.read(languageSelectionProvider);
    return <String>{
      _mainLang,
      for (final c in [sel.native, ...sel.targets]) c.trim().toLowerCase(),
    }..remove('');
  }

  Future<void> _loadVoices() async {
    if (!NativeBridge.instance.isSupported) return;
    if (_voicesBusy) {
      _voicesDirty = true;
      return;
    }
    _voicesBusy = true;
    try {
      do {
        _voicesDirty = false;
        final next = <String, ({String? male, String? female})>{};
        final nextIds = <String, List<String>>{};
        for (final lang in _wantedLangs()) {
          HangLog.mark('voices: $lang');
          try {
            final r = await NativeBridge.instance.getTtsVoices(lang: lang);
            final raw = r['voices'];
            final ok = <Map<String, dynamic>>[
              if (raw is List)
                for (final e in raw)
                  if (e is Map &&
                      e['downloaded'] == true &&
                      '${e['id']}'.isNotEmpty)
                    Map<String, dynamic>.from(e),
            ];
            // اگر صدای فعالِ تنظیمات همان جنسیت را دارد همان؛ وگرنه اولین صدای آن جنسیت
            String? pick(bool Function(String) isG) {
              Map<String, dynamic>? first;
              for (final v in ok) {
                if (!isG('${v['label']}')) continue;
                if (v['active'] == true) return '${v['id']}';
                first ??= v;
              }
              return first == null ? null : '${first['id']}';
            }

            final def = (male: pick(_isMale), female: pick(_isFemale));
            nextIds[lang] = [
              for (final v in ok)
                if (v['active'] == true) '${v['id']}',
              for (final v in ok)
                if (v['active'] != true) '${v['id']}',
            ];
            _autoFetchMissingGender(lang, raw, def, ok);
            // 🎭 صدای مرد (A) و زن (B) که کاربر در تنظیمات انتخاب کرده؛ نبود → پیش‌فرضِ قبلی
            final store = ref.read(localStorageProvider);
            String? prefOf(String g) {
              final id = VoiceSlots.pref(store, lang, g);
              if (id == null) return null;
              for (final v in ok) {
                if ('${v['id']}' == id) return id;
              }
              return null;
            }

            // انتخابِ مخصوصِ هر بخش مقدم است؛ بعد صدای مرد/زن
            final roleA = prefOf('a'), roleB = prefOf('b');
            var a = roleA ?? prefOf('male') ?? def.male;
            var b = roleB ?? prefOf('female') ?? def.female;
            // بخشی که انتخابِ مستقل ندارد نباید هم‌صدای بخشِ دیگر شود
            String? otherThan(String id) {
              for (final v in nextIds[lang]!) {
                if (v != id) return v;
              }
              return id;
            }

            if (a != null && a == b) {
              if (roleA != null && roleB == null) b = otherThan(a);
              if (roleB != null && roleA == null) a = otherThan(a);
            }
            next[lang] = (male: a, female: b);
            VoiceSlots.current[lang] = (a: a, b: b);
          } catch (_) {}
        }
        HangLog.mark('voices: done');
        if (!mounted) return;
        _langVoices
          ..clear()
          ..addAll(next);
        _langIds
          ..clear()
          ..addAll(nextIds);
        _lastVoiceLoad = DateTime.now();
      } while (_voicesDirty);
    } catch (_) {
    } finally {
      _voicesBusy = false;
    }
  }

  /// صدای جنسیتِ ناموجود را (اگر در فهرستِ صداهای اپ هست) یک‌بار بی‌صدا دانلود می‌کند.
  /// فقط وقتی کاربر «صدای گوشی» را انتخاب نکرده؛ مثل بقیه‌ی دانلودهای خودکارِ مدل‌ها.
  void _autoFetchMissingGender(String lang, dynamic raw,
      ({String? male, String? female}) have, List<Map<String, dynamic>> installed) {
    try {
      if (raw is! List || installed.isEmpty) return; // مدلِ اپ برای این زبان اصلاً نیست
      final pref = ref.read(sharedPrefsProvider).getString('voiceEnginePref');
      if (pref == 'phone') return;
      String? prevActive;
      for (final v in installed) {
        if (v['active'] == true) prevActive = '${v['id']}';
      }
      void want(String gender, String? haveId, bool Function(String) isG) {
        final key = '$lang:$gender';
        if (haveId != null || _autoVoiceAsked.contains(key)) return;
        // 🎭 اول صداهای سبک/متوسط (دانلودِ سریع‌تر و مطمئن‌تر)، بعد «high»
        for (final allowHigh in const [false, true]) {
          for (final e in raw) {
            if (e is! Map) continue;
            if (e['downloaded'] == true || e['downloading'] == true) continue;
            if (!isG('${e['label']}')) continue;
            if (!allowHigh &&
                '${e['label']}'.toLowerCase().contains('· high')) {
              continue;
            }
            final id = '${e['id']}';
            if (id.isEmpty) continue;
            _autoVoiceAsked.add(key);
            _autoVoicePending[lang] = (prevActive: prevActive, want: id);
            unawaited(NativeBridge.instance
                .downloadTtsModel(lang: lang, voice: id)
                .catchError((_) => <String, dynamic>{}));
            return;
          }
        }
      }

      want('male', have.male, _isMale);
      want('female', have.female, _isFemale);
    } catch (_) {}
  }

  /// پایانِ دانلودِ خودکار → صدای فعالِ قبلیِ کاربر برگردد (دانلودِ یک صدا آن را «فعال» می‌کند) و صداها دوباره خوانده شوند.
  Future<void> _onVoiceDownloaded(Map<String, dynamic> d) async {
    final lang = '${d['lang'] ?? ''}'.trim().toLowerCase();
    final p = _autoVoicePending[lang];
    if (p == null) return;
    try {
      final r = await NativeBridge.instance.getTtsVoices(lang: lang);
      final list = r['voices'];
      var installed = false;
      if (list is List) {
        for (final e in list) {
          if (e is Map && '${e['id']}' == p.want && e['downloaded'] == true) {
            installed = true;
          }
        }
      }
      if (!installed) return; // رویدادِ دانلودِ دیگری بود
      _autoVoicePending.remove(lang);
      final prev = p.prevActive;
      if (prev != null && prev.isNotEmpty && prev != p.want) {
        await NativeBridge.instance.setTtsVoice(lang: lang, voice: prev);
      }
    } catch (_) {}
    if (mounted) unawaited(_loadVoices());
  }

  /// A («می‌شنوی») = مرد، B («می‌گی») = زن
  String? _voiceFor(String itemId, String lang) {
    if (!RegExp(r'^[ab]\d+$').hasMatch(itemId)) return null;
    final male = itemId.startsWith('a');
    final p = _langVoices[lang.trim().toLowerCase()];
    if (mounted &&
        (p == null ||
            (!_voicesBusy &&
                DateTime.now().difference(_lastVoiceLoad) >
                    const Duration(seconds: 2)))) {
      // زبانِ تازه (مثلاً هدر تازه عوض شده) یا صدای فعالِ تنظیمات عوض شده → دوباره بخوان
      unawaited(_loadVoices());
    }
    final own = p == null ? null : (male ? p.male : p.female);
    final other = p == null ? null : (male ? p.female : p.male);
    final v = own ?? (p == null ? null : _distinctFallback(lang, other, male));
    // صدای اختصاصیِ مرد/زن نصب نیست (یا وب/صدای گوشی است) → فقط جنسیت را اعلام کن
    // تا موتورِ صدا از بینِ صداهای گوشی/مرورگر/Edge صدای هم‌جنس را انتخاب کند.
    return v ?? (male ? 'gender:male' : 'gender:female');
  }


  /// 🎭 صدای هم‌جنس نصب نیست → به‌جای «صدای فعال برای هر دو گوینده»، یک صدای
  /// نصب‌شده‌ی دیگر (متفاوت از صدای گوینده‌ی مقابل) انتخاب می‌شود.
  String? _distinctFallback(String lang, String? other, bool male) {
    final ids = _langIds[lang.trim().toLowerCase()] ?? const <String>[];
    if (ids.isEmpty) return null;
    if (other != null) {
      for (final id in ids) {
        if (id != other) return id;
      }
      return null;
    }
    // جنسیتِ هیچ‌کدام معلوم نیست: زن = صدای فعال، مرد = صدای بعدی
    if (male) return ids.length > 1 ? ids[1] : null;
    return ids.first;
  }

  void _onVoiceChoice() => unawaited(_loadVoices());

  /// 🎭 بخشِ در حالِ پخش ('a' / 'b') — برای پخشِ کلی (دکمه‌ی ▶ پلیر)
  void _trackRole(SpeechState s) {
    if (VoiceSlots.rolePinned || s.key == null) return;
    String? id;
    final adhoc = ref.read(adhocSyncProvider);
    if (adhoc != null && adhoc.key == s.key) {
      id = adhoc.active.id;
    } else {
      for (final t in ref.read(playerSyncProvider).tracks.values) {
        if (t.key != s.key) continue;
        for (final sp in t.spans) {
          if (s.charOffset >= sp.start) id = sp.id;
        }
      }
    }
    if (id != null && RegExp(r'^[ab]\d+$').hasMatch(id)) {
      VoiceSlots.lastRole = id[0];
    }
  }

  String? _voiceForTrans(String itemId, String lang) => _voiceFor(itemId, lang);

  String? _voiceForItem(String itemId) => _voiceFor(itemId, _mainLang);
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final GlobalKey _searchKey = GlobalKey(); // با رفتن به حالتِ «بدون نتیجه» فوکوسِ کیبورد نپرد
  Set<String> _levels = <String>{};

  /// 🎒 true = «Primary School ▸ A1» (فقط موضوع‌های kind=='primary')
  bool _primary = false; // پیش‌فرض: نمای CEFR (همه‌ی سطح‌ها)

  /// 👑 «Content-to-Conversation» (فقط مدیر): درس‌های ساخته‌شده از ویدیو/ترجمه/ذره‌بین
  bool _studio = false;
  bool _isAdm = false;

  /// سه گروهِ «CEFR»، «مقطعِ تحصیلی» و «Content-to-Conversation» هم‌زمان قابلِ انتخاب‌اند.
  bool _cefr = true;
  Set<String> _studioLevels = <String>{};

  /// موضوعِ بازشده از بخشِ Content-to-Conversation است؟
  bool _activeStudio = false;
  bool _tourStudio = false;

  /// سطح‌های انتخاب‌شده‌ی گروهی که موضوع در آن است (مقطعِ تحصیلی فیلترِ سطح ندارد)
  Set<String> _groupLevels(String topic, bool studio) {
    if (studio) return _studioLevels;
    final primary = ref
        .read(allTopicsProvider)
        .any((t) => t.topic == topic && t.kind == 'primary');
    return primary ? const <String>{} : _levels;
  }

  Set<String> _levelsOf(ConversationTopic t) => t.kind == 'studio'
      ? _studioLevels
      : (t.kind == 'primary' ? const <String>{} : _levels);

  List<ConversationTopic> _studioTopics() =>
      StudioStore.topics(ref.read(localStorageProvider));

  void _onStudioChanged() {
    if (mounted) setState(() {});
  }

  /// بعد از «ذخیره در دروس»: بخشِ مدیر و همان کارت باز شود.
  void _onStudioOpen() {
    final name = StudioStore.openRequest.value;
    if (name == null || !mounted) return;
    StudioStore.openRequest.value = null;
    setState(() {
      _isAdm = true; // فقط صفحه‌ی ساختِ مدیر این درخواست را می‌فرستد
      _studio = true;
      _primary = false;
      _cefr = false;
      _studioLevels = <String>{};
      _activeStudio = true;
      _query = '';
      _searchCtrl.clear();
      _reveal = 4;
      _activeTopic = name;
      _openScenario = 0;
    });
  }

  Future<void> _deleteStudio(ConversationTopic t) async {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(fa ? 'درسِ «${t.topic}» حذف شود؟' : 'Delete "${t.topic}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(fa ? 'نه' : 'No')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(fa ? 'حذف' : 'Delete')),
        ],
      ),
    );
    if (yes == true && mounted) {
      await StudioStore.delete(ref.read(localStorageProvider), t.id);
    }
  }

  /// مقاطعِ انتخاب‌شده زیرِ Education stage (چندانتخابی): 'A1' … 'C1' (شناسه‌ی موضوع‌ها p-a1-… / p-a2-…)
  Set<String> _primaryLevels = <String>{'A1'};

  static const List<String> _kStageOrder = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  /// رتبه‌ی مقطعِ یک موضوعِ primary از روی شناسه‌اش (p-a1-… → ۰)؛ برای چیدنِ ترکیبِ چند مقطع
  int _stageRank(ConversationTopic t) {
    final m = RegExp(r'^p-([a-c][12])-').firstMatch(t.id);
    final i = m == null ? -1 : _kStageOrder.indexOf(m.group(1)!.toUpperCase());
    return i < 0 ? _kStageOrder.length : i;
  }

  /// 🏫 موضوع‌های «درس و مدرسه و دانشگاه»؛ در هر مقطع بعد از موضوع‌های روزمره می‌آیند
  /// (روزمرگی بیشتر استفاده می‌شود). موضوع‌های دیگر ترتیبِ اصلیِ خود را نگه می‌دارند.
  static const Set<String> _kSchoolTopicIds = {
    'p-a1-in-the-classroom',
    'p-a1-lunch-at-school',
    'p-a1-on-the-school-bus',
    'p-a1-alphabet-and-sounds',
    'p-a1-art-time',
    'p-a2-at-school',
    'p-a2-school-subjects-and-timetable',
    'p-a2-homework-help',
    'p-a2-at-the-school-library',
    'p-a2-playground-games',
    'p-a2-a-school-trip',
    'p-a2-sports-day',
    'p-a2-my-best-friend-at-school',
    'p-a2-what-happened-today',
    'p-b1-school-life-and-studies',
    'p-b2-exams-revision-and-study-skills',
    'p-b2-university-applications-and-careers',
    'p-b2-science-lessons-and-lab-work',
    'p-b2-maths-data-and-graphs',
    'p-b2-literature-history-and-academic-writing',
    'p-b2-presentations-seminars-and-english-exams',
    'p-c1-academic-and-university-presentations',
    'p-c1-defending-a-thesis',
    'p-c1-analysing-and-critiquing-a-paper',
    'p-c1-attending-a-conference',
    'p-c1-presenting-a-research-proposal',
    'p-c1-explaining-a-complex-theory',
    'p-c1-discussing-abstract-concepts',
    'p-c1-meeting-with-a-supervisor',
    'p-c1-leading-a-seminar-discussion',
    'p-c1-master-s-admission-interview',
    'p-c1-academic-writing-tutorial',
    'p-c1-discussing-research-ethics',
    'p-c1-group-project-at-university',
    'p-c1-discussing-statistics-and-data',
    'p-c1-applying-for-a-scholarship',
    'p-c1-enrolment-visa-and-registration',
    'p-c1-asking-for-an-extension',
    'p-c1-university-counselling-and-wellbeing-services',
    'p-c1-campus-canteen-coffee-shops-and-societies',
    'p-c1-appealing-a-grade',
    'p-c2-doctoral-supervision-and-research-funding',
    'p-c2-peer-review-and-academic-publishing',
    'p-c2-collaborating-on-research-and-defending-findings',
  };

  /// لمسِ چیپِ مقطع: افزودن/برداشتن، در کنارِ گروه‌های دیگر
  /// (آخرین چیپ فقط وقتی برداشته می‌شود که گروهِ دیگری روشن باشد).
  void _toggleStage(String lv) {
    final next = _primary ? <String>{..._primaryLevels} : <String>{};
    var on = true;
    if (next.contains(lv)) {
      if (next.length > 1) {
        next.remove(lv);
      } else if (_cefr || _studio) {
        on = false;
      } else {
        return;
      }
    } else {
      next.add(lv);
    }
    setState(() {
      _primary = on;
      _primaryLevels = next;
      _rangeFrom = 1;
      _rangeTo = 9999; // بیشینه؛ با تعدادِ موضوع‌ها clamp می‌شود
    });
  }

  // ───────────── 🔍 جستجوی سراسریِ تبِ Talk ─────────────
  // متنِ مکالمه‌ها «تنبل» لود می‌شود (در لیستِ موضوع‌ها scenarios خالی است)؛
  // پس برای جستجو، متنِ همه‌ی موضوع‌ها (جمله‌های انگلیسی + فارسی، سناریوها و
  // عنوان‌ها) یک‌بار در پس‌زمینه خوانده و به یک متنِ نرمال‌شده تبدیل می‌شود.
  final Map<String, String> _blob = {}; // شناسه‌ی موضوع → متنِ قابلِ جستجو
  // ترجمه‌ها در حینِ استفاده ساخته می‌شوند؛ با هر جستجوی تازه متنِ جستجو دوباره
  // ساخته می‌شود تا ترجمه‌های جدید هم پیدا شوند.
  int _blobGen = 0;
  final Map<String, int> _blobGenOf = {};
  String _blobKey = '';
  bool _indexing = false;

  /// نرمال‌سازی برای جستجو در همه‌ی زبان‌ها: حروف کوچک، ی/ک عربی→فارسی،
  /// حذفِ اعراب/کشیده/نیم‌فاصله، ارقامِ فارسی/عربی→لاتین، یکسان‌سازیِ گیومه.
  static String _nz(String s) {
    final b = StringBuffer();
    for (final r in s.toLowerCase().runes) {
      if (r == 0x064A || r == 0x0649) {
        b.writeCharCode(0x06CC); // ي ى → ی
      } else if (r == 0x0643) {
        b.writeCharCode(0x06A9); // ك → ک
      } else if ((r >= 0x064B && r <= 0x065F) ||
          r == 0x0670 ||
          r == 0x0640 ||
          r == 0x200C ||
          r == 0x200D) {
        continue; // اعراب، کشیده، نیم‌فاصله
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0); // ۰-۹
      } else if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660); // ٠-٩
      } else if (r == 0x2018 || r == 0x2019) {
        b.write("'");
      } else {
        b.writeCharCode(r);
      }
    }
    return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// زبان‌هایی که ترجمه‌شان در کارت‌ها نشان داده می‌شود (همان منطقِ _LineRow) —
  /// جستجو باید در همین ترجمه‌ها هم بگردد، نه فقط در متنِ انگلیسی.
  List<String> _searchLangs() {
    final sel = ref.read(languageSelectionProvider);
    return <String>{
      if (sel.native != _mainLang) sel.native,
      ...sel.targets.where((l) => l != _mainLang),
      'fa', // ترجمه‌ی فارسیِ داخلِ داده‌ها
    }.where((l) => l.trim().isNotEmpty).toList();
  }

  /// ترجمه‌ی یک جمله از هر جایی که در دسترس است: داده‌ی خودِ مکالمه ← ترجمه‌های
  /// آماده‌ی اپ ← کشِ ترجمه‌های ساخته‌شده (همانی که در کارت‌ها دیده‌اید).
  void _addLineTr(StringBuffer b, ConversationLine l, List<String> langs) {
    b.write('${l.en}\n');
    if (l.fa.isNotEmpty) b.write('${l.fa}\n');
    final svc = ref.read(translationServiceProvider);
    for (final lang in langs) {
      String? tr = KnownTranslations.get(l.en, _mainLang, lang);
      if (tr == null || tr.isEmpty) {
        try {
          tr = svc.peekCached(l.en, _mainLang, lang);
        } catch (_) {}
      }
      if (tr != null && tr.isNotEmpty) b.write('$tr\n');
    }
  }

  String _buildBlob(ConversationTopic t) {
    final langs = _searchLangs();
    final b = StringBuffer()
      ..write('${t.topic}\n${topicTitle(t.topic, 'fa')}\n${topicTitle(t.topic, 'en')}\n');
    for (final s in t.scenarios) {
      b.write('${s.scenario}\n${s.context ?? ''}\n');
      for (final l in s.speakerA) {
        _addLineTr(b, l, langs);
      }
      for (final l in s.speakerB) {
        _addLineTr(b, l, langs);
      }
    }
    return _nz(b.toString());
  }

  /// متنِ موضوع‌هایی که هنوز خوانده نشده‌اند را (۴ تا ۴ تا) می‌خواند و بعد از هر
  /// دسته نتیجه‌ها را تازه می‌کند. موضوعِ قفل/بدونِ متن (کاربرِ رایگان) فقط با
  /// نامش جستجو می‌شود.
  Future<void> _ensureIndex() async {
    if (_indexing || !mounted) return;
    final key = '${ProStatus.isPro}-${PaidContent.revision.value}';
    if (key != _blobKey) {
      _blob.clear();
      _blobGenOf.clear();
      _blobKey = key;
    }
    final repo = ref.read(conversationRepoProvider);
    final todo = [
      for (final t in repo.all)
        if (t.id.isNotEmpty &&
            (!_blob.containsKey(t.id) || _blobGenOf[t.id] != _blobGen))
          t
    ];
    if (todo.isEmpty) return;
    _indexing = true;
    if (mounted) setState(() {});
    try {
      for (var i = 0; i < todo.length; i += 4) {
        await Future.wait(todo.skip(i).take(4).map((t) async {
          ConversationTopic? full;
          try {
            full = await repo.loadTopic(t);
          } catch (_) {}
          _blob[t.id] = full == null ? '' : _buildBlob(full);
          _blobGenOf[t.id] = _blobGen;
        }));
        if (!mounted) return;
        setState(() {}); // نتیجه‌ها همین‌طور که ایندکس می‌شوند پر می‌شوند
      }
    } finally {
      _indexing = false;
      if (mounted) setState(() {});
    }
  }

  bool _topicMatches(ConversationTopic t, String rawQuery, String uiLang) {
    final q = _nz(rawQuery);
    if (q.isEmpty) return true;
    final head = _nz('${t.topic} ${topicTitle(t.topic, uiLang)} '
        '${topicTitle(t.topic, 'fa')} ${topicTitle(t.topic, 'en')}');
    final body = t.kind == 'studio' ? _buildBlob(t) : (_blob[t.id] ?? '');
    // همه‌ی کلمه‌های جستجو باید جایی در عنوان/متنِ موضوع باشند
    for (final w in q.split(' ')) {
      if (w.isEmpty) continue;
      if (!head.contains(w) && !body.contains(w)) return false;
    }
    return true;
  }

  /// 💎 کاربرِ رایگان داخلِ موضوع‌های باز فقط جمله‌های A1 را می‌بیند
  /// سطح‌های سناریوی [k] (از متن؛ اگر متن داخلِ اپ نیست از ایندکس)
  Set<String> _scLevels(ConversationTopic t, ConvCounts? e, int k) {
    if (k < t.scenarios.length) {
      final s = t.scenarios[k];
      final lv = {for (final l in [...s.speakerA, ...s.speakerB]) l.level};
      if (lv.isNotEmpty) return lv;
    }
    final fromIndex = e?.scenarioLevels(k) ?? const <String>{};
    if (fromIndex.isNotEmpty) return fromIndex;
    // موضوعِ Education stage تک‌سطحی است (p-a2-… → A2)
    final stage = RegExp(r'^p-([a-c][12])-').firstMatch(t.id)?.group(1);
    if (stage != null) return {stage.toUpperCase()};
    return e?.levels.toSet() ?? const <String>{};
  }

  Set<String> get _effLevels {
    final t = _activeTopic;
    if (t != null && !ProStatus.isPro && kFreeConversationTopics.contains(t)) {
      return const <String>{kFreeConversationLevel};
    }
    return t == null ? _levels : _groupLevels(t, _activeStudio);
  }

  bool _lvOk(String l) {
    final s = _effLevels;
    return s.isEmpty || s.contains(l);
  }

  /// 🔒 آیا این موضوع، با فیلترِ سطحِ فعلی، برای کاربرِ رایگان قفل است؟
  /// موضوعِ پولی همیشه قفل است؛ موضوعِ رایگان هم وقتی فیلتر فقط سطح‌های پولی
  /// (B1, B2, …) را می‌خواهد، چون جمله‌های رایگانش فقط A1 است.
  bool _lockedFor(String topic, {bool studio = false}) {
    if (studio || ProStatus.isPro) return false;
    // 🆓 کارتی که درسِ رایگانِ مدیر دارد باز می‌شود (فقط همان درس متن دارد)
    if (ref.read(allTopicsProvider).any((t) =>
        t.topic == topic && t.kind == 'primary' && EduLessons.hasFree(t.id))) {
      return false;
    }
    if (ProStatus.topicLocked(topic)) return true;
    final lv = _groupLevels(topic, false);
    return lv.isNotEmpty && !lv.contains(kFreeConversationLevel);
  }

  /// آیا موضوع در سطح‌های انتخاب‌شده جمله دارد؟
  /// کاربرِ رایگان: از «ایندکسِ شمارش» (چون متنِ موضوع‌های پولی داخلِ اپ نیست)؛
  /// کاربرِ Pro (یا اگر ایندکس نبود): از خودِ سناریوها.
  bool _topicHasLevel(ConversationTopic t, ConversationsIndex? index) {
    // 📚 لود تنبل: متنِ موضوع‌ها هنوز لود نشده؛ شمارش از ایندکس می‌آید (برای Pro هم)
    final lv = _levelsOf(t);
    final n = t.kind == 'studio' ? null : index?.of(t.topic)?.total(lv);
    if (n != null) return n > 0;
    bool ok(String l) => lv.isEmpty || lv.contains(l);
    return t.scenarios.any((s) =>
        s.speakerA.any((l) => ok(l.level)) ||
        s.speakerB.any((l) => ok(l.level)));
  }

  int _countLines(ConversationTopic t) {
    var n = 0;
    final lv = _levelsOf(t);
    bool ok(String l) => lv.isEmpty || lv.contains(l);
    for (final s in t.scenarios) {
      n += s.speakerA.where((l) => ok(l.level)).length;
      n += s.speakerB.where((l) => ok(l.level)).length;
    }
    return n;
  }
  int _rangeFrom = 1;
  int _rangeTo = 9999; // بیشینه؛ با تعدادِ موضوع‌ها clamp می‌شود

  /// جای اسکرولِ لیستِ موضوع‌ها — وقتی موضوعی باز می‌شود ذخیره و با «بازگشت»
  /// دقیقاً همان‌جا برگردانده می‌شود (نه بالای لیست).
  ScrollController _gridScroll = ScrollController();
  double _gridOffset = 0;

  /// ⏩ نمایشِ تدریجیِ سناریوها: اول چند کارت (فوری)، بقیه در فریم‌های بعدی
  int _reveal = 4;

  /// 🎓 اولین موضوعِ بازِ (قفل‌نشده) لیست — تور همین را باز می‌کند.
  String? _tourTopic;

  void _onTourOpen() {
    if (!mounted || _activeTopic != null) return;
    final name = _tourTopic;
    if (name == null) return;
    _openTopic(name, studio: _tourStudio);
  }

  void _onTourClose() {
    if (!mounted || _activeTopic == null) return;
    _closeTopic();
  }

  @override
  void initState() {
    super.initState();
    SpotlightTour.convOpenTopic.addListener(_onTourOpen);
    SpotlightTour.convCloseTopic.addListener(_onTourClose);
    // دکمه‌ی «بازگشت» گوشی: اول از موضوعِ بازشده به لیستِ موضوع‌ها برمی‌گردد؛
    // اگر لیست باز بود، کار را به AppShell می‌سپارد (خروج از برنامه).
    BackHandlers.add(_onSystemBack);
    StudioStore.changes.addListener(_onStudioChanged);
    StudioStore.openRequest.addListener(_onStudioOpen);
    EduLessons.changes.addListener(_onStudioChanged);
    EduLessons.load(ref.read(localStorageProvider));
    unawaited(EduLessons.refresh(ref.read(localStorageProvider)));
    CommunityApi.isAdmin().then((v) {
      if (mounted && v) setState(() => _isAdm = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _onStudioOpen());
    VoiceSlots.changes.addListener(_onVoiceChoice);
    unawaited(_loadVoices()); // 🎭 صدای مرد/زن برای متنِ اصلی و زبان‌های هدر
    if (NativeBridge.instance.isSupported) {
      _dlSub = NativeBridge.instance
          .on('ttsModelDownloadDone')
          .listen((d) => unawaited(_onVoiceDownloaded(d)));
    }
    // لمسِ طولانیِ دکمه‌ی پخش از تبِ دیگر: موضوع/سناریوی در حال پخش را باز کن
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyRestore(ref.read(tabRestoreProvider));
    });
    // 🎓 بارِ اولِ ورود به تبِ مکالمه (بعد از تورِ اصلی): تورِ مکالمه
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SpotlightTour.startConv();
    });
  }

  /// بازگرداندنِ موضوع + سناریویی که پخش از آن شروع شده بود.
  void _applyRestore(PlaybackOrigin? r) {
    if (r == null || r.route != '/conversations') return;
    final t = r.extra['topic'];
    if (t is! String) return;
    final studio = _studioTopics().any((x) => x.topic == t) &&
        (r.extra['studio'] == true ||
            !ref.read(allTopicsProvider).any((x) => x.topic == t));
    if (!studio && ProStatus.topicLocked(t)) return;
    ref.read(tabRestoreProvider.notifier).state = null;
    final sc = r.extra['scenario'];
    if (_gridScroll.hasClients) _gridOffset = _gridScroll.offset;
    setState(() {
      if (studio) {
        _isAdm = true;
        _studio = true;
      }
      _activeStudio = studio;
      _reveal = 4;
      _activeTopic = t;
      _openScenario = sc is int ? sc : 0;
    });
  }

  @override
  void dispose() {
    SpotlightTour.convOpenTopic.removeListener(_onTourOpen);
    SpotlightTour.convCloseTopic.removeListener(_onTourClose);
    BackHandlers.remove(_onSystemBack);
    StudioStore.changes.removeListener(_onStudioChanged);
    StudioStore.openRequest.removeListener(_onStudioOpen);
    EduLessons.changes.removeListener(_onStudioChanged);
    _dlSub?.cancel();
    VoiceSlots.changes.removeListener(_onVoiceChoice);
    _gridScroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _onSystemBack() {
    if (!mounted || _activeTopic == null) return false;
    _closeTopic();
    return true;
  }

  void _openTopic(String topic, {bool studio = false}) {
    // 💎 موضوعِ پولی: به‌جای باز شدن، پیامِ «مخصوص Pro»
    if (_lockedFor(topic, studio: studio)) {
      FreeLimit.reportLocked();
      return;
    }
    unawaited(EduLessons.refresh(ref.read(localStorageProvider), ifStale: true));
    if (_gridScroll.hasClients) _gridOffset = _gridScroll.offset;
    setState(() {
      _reveal = 4;
      _activeTopic = topic;
      _activeStudio = studio;
      _openScenario = 0;
    });
  }

  void _closeTopic() {
    final old = _gridScroll;
    // کنترلرِ تازه با آفستِ ذخیره‌شده: لیست بدونِ پرش/چشمک در همان جا باز می‌شود
    _gridScroll = ScrollController(initialScrollOffset: _gridOffset);
    setState(() {
      _activeTopic = null;
      _openScenario = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(languageSelectionProvider, (_, __) => unawaited(_loadVoices()));
    ConvProgress.activeLevels = Set<String>.of(_effLevels);
    ref.listen<bool>(isProProvider,
        (_, __) => unawaited(EduLessons.refresh(ref.read(localStorageProvider))));
    ref.listen<SpeechState>(speechControllerProvider, (_, s) => _trackRole(s));
    ref.listen<PlaybackOrigin?>(tabRestoreProvider, (prev, next) {
      if (next != null) _applyRestore(next);
    });
    return Directionality(
      // جهتِ محتوا طبقِ زبانِ رابط؛ ShellHeader خودش RTL می‌ماند
      textDirection: uiContentDirection(context),
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final c = context.appColors;
    ref.watch(isProProvider); // با عوض شدنِ وضعیتِ Pro قفل‌ها به‌روز شوند
    final all = ref.watch(allTopicsProvider);
    var topics = [
      for (final t in all)
        if (_primary &&
            t.kind == 'primary' &&
            _primaryLevels
                .any((lv) => t.id.startsWith('p-${lv.toLowerCase()}-')))
          t,
    ];
    if (_primary) {
      // 🏫 در هر مقطع: موضوع‌های روزمره بالاتر، درس/مدرسه/دانشگاه پایین‌تر (ترتیبِ اصلی حفظ می‌شود)
      final pos0 = <String, int>{
        for (var i = 0; i < topics.length; i++) topics[i].id: i,
      };
      topics = [...topics]..sort((a, b) {
          final r = _stageRank(a).compareTo(_stageRank(b));
          if (r != 0) return r;
          final sa = _kSchoolTopicIds.contains(a.id) ? 1 : 0;
          final sb = _kSchoolTopicIds.contains(b.id) ? 1 : 0;
          if (sa != sb) return sa.compareTo(sb);
          return pos0[a.id]!.compareTo(pos0[b.id]!);
        });
    }
    if (_primary && _primaryLevels.length > 1) {
      // ترکیبِ چند مقطع: به ترتیبِ مقطع (A1 → C1) و در هر مقطع به ترتیبِ اصلی
      final order = <String, int>{
        for (var i = 0; i < topics.length; i++) topics[i].id: i,
      };
      topics = [...topics]..sort((a, b) {
          final r = _stageRank(a).compareTo(_stageRank(b));
          return r != 0 ? r : order[a.id]!.compareTo(order[b.id]!);
        });
      // 🧵 موضوع‌های یک رشته‌ی داستانی (مثلاً money) کنارِ هم، به ترتیبِ A1 → C1
      final anchor = <String, int>{};
      for (var i = 0; i < topics.length; i++) {
        final th = EducationThreads.of(topics[i].id);
        if (th != null) anchor.putIfAbsent(th, () => i);
      }
      if (anchor.isNotEmpty) {
        final pos = <String, int>{
          for (var i = 0; i < topics.length; i++) topics[i].id: i,
        };
        int keyOf(ConversationTopic t) {
          final th = EducationThreads.of(t.id);
          return th == null ? pos[t.id]! : anchor[th]!;
        }
        topics = [...topics]..sort((a, b) {
            final k = keyOf(a).compareTo(keyOf(b));
            return k != 0 ? k : pos[a.id]!.compareTo(pos[b.id]!);
          });
      }
    }
    // ترتیبِ نمایش: CEFR ← مقطعِ تحصیلی ← Content-to-Conversation
    topics = [
      if (_cefr)
        for (final t in all)
          if (t.kind != 'primary') t,
      ...topics,
      if (_studio) ..._studioTopics(),
    ];
    // 📚 شمارشِ جمله‌ی هر موضوع به‌تفکیکِ سطح (همه لازم دارند: متنِ موضوع‌ها لود تنبل است)
    final index = ref.watch(conversationsIndexProvider).valueOrNull;

    if (topics.isEmpty) {
      final loading = ref.watch(conversationLoaderProvider).isLoading;
      return ListView(
        children: [
          const ShellHeader(),
          if (_primary || _studio) _levelBar(), // چیپِ جدیدِ بدونِ محتوا: چیپ‌ها بمانند تا بشود برگشت
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: c.gold),
                    )
                  : Text(context.l10n.dialogs_no_results,
                      style: TextStyle(color: c.inkSoft, fontSize: 15)),
            ),
          ),
        ],
      );
    }

    final filtered = topics.where((t) {
      // فیلتر سطح: موضوعی که دست‌کم یک جمله‌ی هم‌سطح دارد
      if (_levelsOf(t).isNotEmpty && !_topicHasLevel(t, index)) {
        return false;
      }
      return _topicMatches(
          t, _query, Localizations.localeOf(context).languageCode);
    }).toList();

    if (_activeTopic != null) {
      final name = _activeTopic!;
      if (_activeStudio) {
        final own = _studioTopics().where((t) => t.topic == name).firstOrNull;
        if (own != null) return _buildTopicView(context, own, null);
        _activeTopic = null; // حذف شده
        return _buildTopicsGrid(context, filtered, index);
      }
      // 📚 لود تنبل: متنِ همین یک موضوع الان لود می‌شود (فایلِ کوچک)
      final loaded = ref.watch(conversationTopicProvider(name));
      var topic = loaded.valueOrNull;
      // 🆓 کارتِ پولی متنِ داخلِ اپ ندارد؛ درس‌های منتشرشده‌ی مدیر همان‌جا نشان داده می‌شوند
      if (topic == null && !loaded.isLoading) {
        topic = ref
            .read(allTopicsProvider)
            .where((t) => t.topic == name && EduLessons.count(t.id) > 0)
            .firstOrNull;
      }
      if (topic != null) {
        return _buildTopicView(context, EduLessons.merge(topic), index);
      }
      return _buildTopicLoading(context, name, loading: loaded.isLoading);
    }
    return _buildTopicsGrid(context, filtered, index);
  }

  /// دو گروهِ جدا بالای لیست موضوع‌ها (مثلِ تبِ لغات):
  ///  ۱) CEFR: [همه سطح‌ها] [A1] … [C2]  (چندانتخابی)
  ///  ۲) مقطعِ تحصیلی: [Preschool] [Primary School] …  (محتوای جدا: موضوع‌های p-a1-…)
  /// گروه‌ها هم‌زمان قابلِ انتخاب‌اند.
  Widget _levelBar() {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final fa = ui == 'fa' || ui == 'ar';
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Text(
            text,
            style: TextStyle(
              color: c.inkSoft,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TourTarget(
            id: 'cv_cefr',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
              heading(fa ? 'استاندارد CEFR' : 'CEFR level'),
              LevelChipsMulti(
                selected: _cefr ? _levels : const <String>{},
                allActive: _cefr ? null : false,
                onChanged: (s) => setState(() {
                  // زدنِ دوباره‌ی «همه» گروه را خاموش می‌کند (اگر گروهِ دیگری روشن باشد)
                  if (_cefr && _levels.isEmpty && s.isEmpty && (_primary || _studio)) {
                    _cefr = false;
                  } else {
                    _cefr = true;
                    _levels = s;
                  }
                  _rangeFrom = 1;
                  _rangeTo = 9999; // بیشینه؛ با تعدادِ موضوع‌ها clamp می‌شود
                }),
              ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TourTarget(
            id: 'cv_stage',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
              heading(fa ? 'مقطع تحصیلی' : 'Education stage'),
              StageChips(
                levelsPlusPrimary: true,
                showAll: false,
                selected: null,
                multiSelected: _primary
                    ? {for (final lv in _primaryLevels) 'P-$lv'}
                    : const <String>{},
                onSelect: (lv) {
                  if (lv != null && lv.startsWith('P-')) {
                    _toggleStage(lv.substring(2));
                  }
                },
              ),
              ],
            ),
          ),
          if (_isAdm) ...[
            const SizedBox(height: 10),
            heading('👑 Content-to-Conversation'),
            LevelChipsMulti(
              selected: _studio ? _studioLevels : const <String>{},
              allActive: _studio ? null : false,
              onChanged: (s) => setState(() {
                if (_studio &&
                    _studioLevels.isEmpty &&
                    s.isEmpty &&
                    (_cefr || _primary)) {
                  _studio = false;
                } else {
                  _studio = true;
                  _studioLevels = s;
                }
                _rangeFrom = 1;
                _rangeTo = 9999;
              }),
            ),
            if (_studio)
              heading(fa
                  ? 'برای ساخت درس، 🎓 را در ترجمه‌ی زنده، یوتیوب یا ذره‌بین بزن. حذف: کارت را نگه دار.'
                  : 'Tap 🎓 in live translation, YouTube or the magnifier to build a lesson. Long-press a card to delete.'),
          ],
          const SizedBox(height: 8),
          _searchField(),
        ],
      ),
    );
  }

  /// 🔍 جستجوی مکالمه‌ها (عنوانِ موضوع، سناریو و جمله‌ها) — مثل جستجوی تبِ لغت‌ها.
  Widget _searchField() {
    final c = context.appColors;
    final dir = Directionality.of(context);
    final leftIsPrefix = dir == TextDirection.ltr;
    final search = Icon(Icons.search, color: c.inkSoft, size: 19);
    Widget? side(bool prefix) {
      if (prefix) {
        if (!leftIsPrefix) return search;
      } else if (leftIsPrefix) {
        return null;
      }
      return ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchCtrl,
        builder: (_, v, __) => v.text.isEmpty
            ? (prefix ? search : const SizedBox.shrink())
            : IconButton(
                icon: Icon(Icons.close, color: c.inkSoft, size: 18),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _query = '';
                    _rangeFrom = 1;
                    _rangeTo = 9999; // بیشینه؛ با تعدادِ موضوع‌ها clamp می‌شود
                  });
                },
              ),
      );
    }

    return Container(
      key: _searchKey,
      height: 46,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.cardBorder, width: 1),
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) {
          // شروعِ یک جستجوی تازه → ترجمه‌هایی که تازه ساخته شده‌اند هم در ایندکس بیایند
          if (_query.trim().isEmpty && v.trim().isNotEmpty) _blobGen++;
          setState(() {
            _query = v;
            _rangeFrom = 1;
            _rangeTo = 9999; // بیشینه؛ با تعدادِ موضوع‌ها clamp می‌شود
          });
          if (v.trim().isNotEmpty) unawaited(_ensureIndex());
        },
        textAlign: TextAlign.start,
        style: TextStyle(color: c.ink, fontSize: 13.5),
        decoration: InputDecoration(
          hintText: context.l10n.phrasebook_search_conversations,
          hintStyle:
              TextStyle(color: c.inkSoft.withOpacity(0.55), fontSize: 13.5),
          prefixIcon: side(true),
          suffixIcon: side(false),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  Widget _buildTopicsGrid(BuildContext context, List<ConversationTopic> topics,
      ConversationsIndex? index) {
    final c = context.appColors;
    final total = topics.length;

    if (total == 0) {
      return ListView(
        children: [
          const ShellHeader(),
          _levelBar(),
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: (_indexing && _query.trim().isNotEmpty)
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: c.gold),
                    )
                  : Text(context.l10n.dialogs_no_results,
                      style: TextStyle(color: c.inkSoft, fontSize: 14)),
            ),
          ),
        ],
      );
    }

    final from = _rangeFrom.clamp(1, total).toInt();
    final to = _rangeTo.clamp(from, total).toInt();
    final visible = topics.sublist(from - 1, to);
    // «خوانده‌شده‌ها» روی دستگاه ذخیره می‌شوند (مثل Hope)
    final topicRead = ref.watch(readIdsProvider('conv-topics'));
    final topicReadN = ref.read(readIdsProvider('conv-topics').notifier);
    // 📊 سناریوهای دیده‌شده/خوانده‌شده — فقط برای درصدِ پیشرفتِ هر کارت
    final scenRead = ref.watch(readIdsProvider('conv-scenarios'));
    final scenSeen = ref.watch(readIdsProvider('conv-seen'));
    final readInRange = visible.where((t) => topicRead.contains(t.topic)).length;
    final readTotal = topics.where((t) => topicRead.contains(t.topic)).length;
    final isPro = ProStatus.isPro;
    // 🎓 هدفِ تور = اولین موضوعِ قفل‌نشده
    final tourIdx = visible.indexWhere(
        (t) => !_lockedFor(t.topic, studio: t.kind == 'studio'));
    _tourTopic = tourIdx >= 0 ? visible[tourIdx].topic : null;
    _tourStudio = tourIdx >= 0 && visible[tourIdx].kind == 'studio';
    // 🔒 خلاصه‌ی قفل‌ها برای بنر (فقط کاربرِ رایگان)
    ConvLockSummary? lockSum;
    if (!isPro && index != null) {
      final cefrSum = index.summary(
          visible
              .where((t) => t.kind != 'primary' && t.kind != 'studio')
              .map((t) => t.topic),
          _levels,
          isLocked: _lockedFor);
      final eduSum = index.summary(
          visible.where((t) => t.kind == 'primary').map((t) => t.topic),
          const <String>{},
          isLocked: _lockedFor);
      lockSum = ConvLockSummary(
        lockedTopics: cefrSum.lockedTopics + eduSum.lockedTopics,
        total: cefrSum.total + eduSum.total,
        locked: cefrSum.locked + eduSum.locked,
        byLevel: {
          for (final k in {...cefrSum.byLevel.keys, ...eduSum.byLevel.keys})
            k: (cefrSum.byLevel[k] ?? 0) + (eduSum.byLevel[k] ?? 0),
        },
      );
    }

    final showScripts =
        _primary && _primaryLevels.contains('A1') && _query.trim().isEmpty;
    // 🔤 کارتِ الفبا درست پیش از اولین موضوعِ مقطعِ تحصیلی
    final scriptsAt =
        math.max(0, visible.indexWhere((t) => t.kind == 'primary'));

    final listMode = ref.watch(cardViewForProvider('conv')) == CardViewMode.list;

    return ListView(
      controller: _gridScroll,
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        const ShellHeader(),
        _levelBar(),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
        RangeCard(
          label: context.l10n.dialogs_topics_label,
          max: total,
          from: from,
          to: to,
          totalInRange: visible.length,
          readInRange: readInRange,
          readTotal: readTotal,
          onFromChanged: (v) => setState(() {
            _rangeFrom = v;
            if (_rangeTo < v) _rangeTo = v;
          }),
          onToChanged: (v) => setState(() => _rangeTo = v),
          onMarkRead: () =>
              topicReadN.setMany(visible.map((t) => t.topic), true),
          onClear: () =>
              topicReadN.setMany(visible.map((t) => t.topic), false),
          extraAction: const CardViewToggle(scope: 'conv'),
        ),
        const SizedBox(height: 14),
        if (lockSum != null && lockSum.locked > 0) ...[
          LockedConversationsBanner(
            lockedTopics: lockSum.lockedTopics,
            locked: lockSum.locked,
            total: lockSum.total,
            byLevel: lockSum.byLevel,
          ),
          const SizedBox(height: 14),
        ],
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: listMode
              ? SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  mainAxisSpacing: 10,
                  mainAxisExtent: kTopicRowExtent * topicCardScaleOf(ref),
                )
              : const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.58,
                ),
          itemCount: visible.length + (showScripts ? 1 : 0),
          itemBuilder: (_, gi) {
            // 🔤 اولین کارتِ شبکه‌ی Preschool: دسته‌ی «الفبا و خط»
            if (showScripts && gi == scriptsAt) return const AlphabetEntryCard();
            final i = showScripts && gi > scriptsAt ? gi - 1 : gi;
            final topic = visible[i];
            final isStudio = topic.kind == 'studio';
            final lvSel = _levelsOf(topic);
            final visual = visualForTopic(topic.topic);
            final e = isStudio ? null : index?.of(topic.topic);
            final locked = _lockedFor(topic.topic, studio: isStudio);
            // 📊 درصدِ خواندن فقط از سناریوهای سطحِ انتخاب‌شده
            var scTotal = 0, scDone = 0;
            final base = (e?.scenarios ?? 0) > 0 ? e!.scenarios : topic.scenarios.length;
            final full = EduLessons.merge(topic);
            for (var k = 0; k < base + EduLessons.count(topic.id); k++) {
              final lv = _scLevels(k < base ? topic : full, e, k);
              final want = ConvProgress.wanted(lv, lvSel);
              if (lvSel.isNotEmpty && want.isEmpty) continue;
              scTotal++;
              if (ConvProgress.isRead(scenRead, topic.topic, k, want) ||
                  ConvProgress.isRead(scenSeen, topic.topic, k, want)) {
                scDone++;
              }
            }
            final card = _TopicCard(
              listMode: listMode,
              topic: topic,
              visual: visual,
              badgeColor: kTopicBadgeColors[i % kTopicBadgeColors.length],
              isRead: !locked && topicRead.contains(topic.topic),
              mode: locked
                  ? _CardMode.locked
                  : (isPro || isStudio ? _CardMode.open : _CardMode.free),
              lineCount: e != null
                  ? e.total(lvSel) + EduLessons.lineCount(topic.id)
                  : (isPro || isStudio ? _countLines(topic) : null),
              freeCount:
                  (e?.free(lvSel) ?? 0) + EduLessons.freeLineCount(topic.id),
              levels: e != null ? e.levels : conversationLevels(topic),
              scenariosRead: locked ? 0 : scDone,
              scenariosTotal: scTotal,
              onTap: () => _openTopic(topic.topic, studio: isStudio),
              onToggleRead: () => topicReadN.toggle(topic.topic),
            );
            if (isStudio) {
              return GestureDetector(
                  onLongPress: () => _deleteStudio(topic), child: card);
            }
            return i == tourIdx ? TourTarget(id: 'cv_topic', child: card) : card;
          },
        ),
            ],
          ),
        ),
      ],
    );
  }

  /// حالتِ «در حالِ لودِ موضوع» یا «لود نشد» (با تلاشِ دوباره).
  Widget _buildTopicLoading(BuildContext context, String name,
      {required bool loading}) {
    final c = context.appColors;
    return ListView(
      children: [
        const ShellHeader(showSuggestions: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: InkWell(
            onTap: _closeTopic,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.arrow_back, size: 18, color: c.teal),
                  const SizedBox(width: 6),
                  Text(context.l10n.dialogs_back_to_topics,
                      style: TextStyle(
                          color: c.teal,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: loading
                ? Column(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Container(
                          height: 64,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: c.inkSoft.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.2, color: c.gold),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Text(context.l10n.dialogs_no_results,
                          style: TextStyle(color: c.inkSoft, fontSize: 15)),
                      const SizedBox(height: 12),
                      IconButton(
                        icon: Icon(Icons.refresh, color: c.teal),
                        onPressed: () =>
                            ref.invalidate(conversationTopicProvider(name)),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  /// ✅ سناریو «خوانده‌شده» می‌شود و کارتِ موضوع هم بلافاصله علامت می‌خورد
  /// (دیگر لازم نیست همه‌ی سناریوهای موضوع خوانده شوند).
  void _markScenarioRead(ConversationTopic topic, int idx) {
    try {
      ref
          .read(readIdsProvider('conv-scenarios').notifier)
          .markRead(ConvProgress.keys(topic.topic, idx, _effLevels));
      ref.read(readIdsProvider('conv-topics').notifier).markRead([topic.topic]);
    } catch (_) {}
  }

  Widget _buildTopicView(BuildContext context, ConversationTopic topic,
      ConversationsIndex? index) {
    final c = context.appColors;
    // 🔒 جمله‌های قفل‌شده‌ی این موضوعِ رایگان (غیر از A1) — برای کارتِ انتهای صفحه
    final topicCounts = (ProStatus.isPro || _activeStudio || index == null)
        ? null
        : index.of(topic.topic);
    final lvSel = _groupLevels(topic.topic, _activeStudio);
    final lockedHere = topicCounts?.locked(lvSel) ?? 0;
    final visual = visualForTopic(topic.topic);
    final scenarioRead = ref.watch(readIdsProvider('conv-scenarios'));
    final scenarioReadN = ref.read(readIdsProvider('conv-scenarios').notifier);

    // سناریوی بازشده = «متنِ کاملِ» پلیر (اول «می‌شنوی»، بعد «می‌گی» — همان
    // ترتیبِ Hope). همین یک ویجتِ مشترک هایلایت/اسکرول/پرش را برای همه‌ی
    // تب‌ها یکسان انجام می‌دهد.
    // ⏩ تدریجی: حداقل ۴ کارت (و سناریوی بازشده)، بقیه ۴تا۴تا در فریم‌های بعدی
    final totalScenarios = topic.scenarios.length;
    final shownScenarios = math.min(
        totalScenarios, math.max(_reveal, (_openScenario ?? -1) + 1));
    if (shownScenarios < totalScenarios) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _reveal += 4);
      });
    }
    final openIdx = _openScenario;
    final openSc = (openIdx != null && openIdx < topic.scenarios.length)
        ? topic.scenarios[openIdx]
        : null;

    return SyncPlayScope(
      revision: openSc ?? topic,
      originExtra: {
        'topic': topic.topic,
        'scenario': openIdx,
        'studio': _activeStudio,
      },
      mode: TrackMode.lines,
      voiceForItem: _voiceForItem,
      voiceForTrans: _voiceForTrans,
      itemsBuilder: () {
        if (openSc == null) return const <SyncItem>[];
        // ترتیبِ خوانش = ترتیبِ نمایش: هر جمله‌ی «می‌شنوی» و بلافاصله جوابش «می‌گی»
        final lines = <({String id, ConversationLine line})>[
          for (var i = 0;
              i < math.max(openSc.speakerA.length, openSc.speakerB.length);
              i++) ...[
            if (i < openSc.speakerA.length && _lvOk(openSc.speakerA[i].level))
              (id: 'a$i', line: openSc.speakerA[i]),
            if (i < openSc.speakerB.length && _lvOk(openSc.speakerB[i].level))
              (id: 'b$i', line: openSc.speakerB[i]),
          ],
        ];
        // ترجمه‌ی همه‌ی خط‌ها برای پلیر/نوتیفیکیشن ثبت می‌شود (نه فقط کارت‌های دیده‌شده)
        for (var k = 0; k < lines.length; k++) {
          final l = lines[k].line;
          TranslateHints.put(l.en,
              level: l.level,
              context: k > 0 ? lines[k - 1].line.en : '',
              next: k + 1 < lines.length ? lines[k + 1].line.en : '');
          CardTranslations.register(l.en, 'en',
              <String, String>{if (l.fa.isNotEmpty) 'fa': l.fa});
        }
        return [for (final x in lines) SyncItem(x.id, x.line.en)];
      },
      child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 90),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ShellHeader(showSuggestions: false),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
        InkWell(
          onTap: _closeTopic,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(Icons.arrow_back, size: 18, color: c.teal),
                const SizedBox(width: 6),
                Text(context.l10n.dialogs_back_to_topics,
                    style: TextStyle(
                        color: c.teal,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (topicImageFor(topic.topic) != null)
              TopicImage(
                asset: topicImageFor(topic.topic)!,
                size: 40,
                fallbackIcon: visual.icon,
                fallbackColor: visual.color,
              )
            else
              Icon(visual.icon, size: 26, color: visual.color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  topicTitle(
                      topic.topic, Localizations.localeOf(context).languageCode),
                  style: TextStyle(
                      color: c.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(shownScenarios, (i) {
          final sc = topic.scenarios[i];
          if (_effLevels.isNotEmpty &&
              !(sc.speakerA.any((l) => _lvOk(l.level)) ||
                  sc.speakerB.any((l) => _lvOk(l.level)))) {
            return const SizedBox.shrink();
          }
          final isOpen = _openScenario == i;
          final scLv = _scLevels(topic, topicCounts, i);
          final want = ConvProgress.wanted(scLv, _effLevels);
          final isRead = ConvProgress.isRead(scenarioRead, topic.topic, i, want);
          final card = _ScenarioCard(
            scenario: sc,
            levelFilter: _effLevels,
            isOpen: isOpen,
            isRead: isRead,
            onToggle: () =>
                setState(() => _openScenario = isOpen ? null : i),
            onToggleRead: () {
              if (!isRead) {
                scenarioReadN.markRead(
                    ConvProgress.keys(topic.topic, i, _effLevels));
                return;
              }
              // برداشتنِ تیک فقط برای سطحِ فعلی
              for (final id in const ['conv-scenarios', 'conv-seen']) {
                final old = ref.read(readIdsProvider(id));
                final next =
                    ConvProgress.unmarked(old, topic.topic, i, scLv, want);
                final n = ref.read(readIdsProvider(id).notifier);
                n.setMany(old.difference(next), false);
                n.setMany(next.difference(old), true);
              }
            },
            onPracticeReached: () => _markScenarioRead(topic, i),
            onRetry: () =>
                ref.invalidate(conversationTopicProvider(topic.topic)),
          );
          // 👑 مدیر: انتشارِ این درس در Education stage
          if (!_activeStudio || !_isAdm) return card;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card,
              StudioPublishButton(lesson: topic, scenario: sc),
            ],
          );
        }),
        if (shownScenarios >= totalScenarios && topicCounts != null && lockedHere > 0) ...[
          const SizedBox(height: 4),
          LockedConversationCard(
            locked: lockedHere,
            total: topicCounts.total(lvSel),
            byLevel: {
              for (final lv in topicCounts.levels)
                if ((lvSel.isEmpty || lvSel.contains(lv)) &&
                    topicCounts.lockedAt(lv) > 0)
                  lv: topicCounts.lockedAt(lv),
            },
            scopeLabel: topicTitle(
                topic.topic, Localizations.localeOf(context).languageCode),
          ),
        ],
            ],
          ),
        ),
      ],
    ),
    ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// کارت موضوع
// ═══════════════════════════════════════════════════════════════════

/// open = Pro (همه‌چیز باز) · free = موضوعِ رایگان (فقط A1 باز) · locked = قفل
enum _CardMode { open, free, locked }

class _TopicCard extends StatelessWidget {
  /// true = نمای ردیفی (یک کارت در هر ردیف)
  final bool listMode;
  final ConversationTopic topic;
  final TopicVisual visual;
  final Color badgeColor;
  final bool isRead;
  final _CardMode mode;

  /// تعدادِ جمله‌ها (با فیلترِ سطحِ فعلی)؛ null = نشان داده نشود
  final int? lineCount;

  /// تعدادِ جمله‌های رایگان (فقط برای mode == free)
  final int freeCount;

  /// سطح‌هایی که موضوع دارد (نقطه‌های رنگیِ زیرِ آیکون)
  final List<String> levels;
  final VoidCallback onTap, onToggleRead;

  /// 📊 سناریوهای خوانده‌شده / کل (برای نوارِ درصدِ پیشرفت)
  final int scenariosRead;
  final int scenariosTotal;

  const _TopicCard({
    this.listMode = false,
    required this.topic,
    required this.visual,
    required this.badgeColor,
    required this.isRead,
    required this.mode,
    required this.lineCount,
    required this.freeCount,
    required this.levels,
    required this.onTap,
    required this.onToggleRead,
    this.scenariosRead = 0,
    this.scenariosTotal = 0,
  });

  static Widget _pill(
      AppThemeColorsExt c, Color color, IconData icon, String text) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.16),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withOpacity(0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 4),
            Text(text,
                style: TextStyle(
                    color: c.ink, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final locked = mode == _CardMode.locked;
    final img = topicImageFor(topic.topic);

    // فوترِ کارت: تعدادِ جمله‌ها
    Widget? footer;
    final n = lineCount;
    if (n != null && n > 0) {
      final unit = ProI18n.t(context, 'lines_unit');
      if (locked) {
        footer = _pill(c, c.gold, Icons.lock, '${fmtCount(context, n)} $unit');
      } else if (mode == _CardMode.free) {
        footer = _pill(c, c.teal, Icons.lock_open,
            ProI18n.t(context, 'free_of', {'free': freeCount, 'n': n}));
      } else {
        footer = Text('${fmtCount(context, n)} $unit',
            style: TextStyle(
                color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600));
      }
    }

    // 📊 درصدِ پیشرفت (فقط وقتی حداقل یک سناریو خوانده شده؛ کارتِ بی‌پیشرفت خلوت می‌ماند)
    double? progFrac;
    var progPct = 0;
    if (!locked && scenariosTotal > 0 && scenariosRead > 0) {
      progFrac = (scenariosRead / scenariosTotal).clamp(0.0, 1.0).toDouble();
      progPct = (progFrac * 100).round();
      if (progPct < 1) progPct = 1;
      if (progPct > 99 && progFrac < 1.0) progPct = 99;
    }
    final Color progColor =
        (progFrac != null && progFrac >= 1.0) ? const Color(0xFF3F9B72) : c.teal;

    final BoxDecoration deco = locked
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c.goldSoft.withOpacity(0.55), c.surface],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.gold.withOpacity(0.55), width: 1.1),
          )
        : BoxDecoration(
            color: isRead ? c.surfaceRead : c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isRead ? const Color(0xFFE3D2A2) : c.cardBorder,
              width: 1,
            ),
          );

    if (listMode) {
      return TopicRowCard(
        decoration: deco,
        imageAsset: img,
        icon: visual.icon,
        iconColor: locked
            ? visual.color.withOpacity(0.8)
            : (isRead ? const Color(0xFF2E7D6C) : visual.color),
        iconBg: locked
            ? c.gold.withOpacity(0.14)
            : (isRead ? c.surface.withOpacity(0.7) : badgeBgColor(visual.color)),
        title: topicTitle(topic.topic, Localizations.localeOf(context).languageCode),
        footer: footer,
        dots: [for (final lv in levels) levelColor(lv)],
        progress: progFrac,
        progressPct: progPct,
        progressColor: progColor,
        badge: locked
            ? Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.gold),
                alignment: Alignment.center,
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              )
            : GestureDetector(
                onTap: onToggleRead,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRead ? const Color(0xFF3F9B72) : Colors.white,
                    border: Border.all(
                      color: isRead
                          ? const Color(0xFF276E4F)
                          : const Color(0xFFC8BE95),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isRead
                      ? const Icon(Icons.check, size: 12, color: Colors.white)
                      : null,
                ),
              ),
        onTap: onTap,
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
              decoration: deco,
              child: Column(
                children: [
                  if (img != null)
                    TopicImage(
                      asset: img,
                      size: 56,
                      fallbackIcon: visual.icon,
                      fallbackColor: visual.color,
                    )
                  else
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: locked
                            ? c.gold.withOpacity(0.14)
                            : (isRead
                                ? c.surface.withOpacity(0.7)
                                : badgeBgColor(visual.color)),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        visual.icon,
                        size: 28,
                        color: locked
                            ? visual.color.withOpacity(0.8)
                            : (isRead
                                ? const Color(0xFF2E7D6C)
                                : visual.color),
                      ),
                    ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 5,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final lv in levels)
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: levelColor(lv),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        topicTitle(topic.topic,
                            Localizations.localeOf(context).languageCode),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.22,
                        ),
                      ),
                    ),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: 4),
                    SizedBox(height: 20, child: Center(child: footer)),
                  ],
                  if (progFrac != null) ...[
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 11,
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: Container(
                                height: 3.5,
                                color: c.inkSoft.withOpacity(0.16),
                                alignment: AlignmentDirectional.centerStart,
                                child: FractionallySizedBox(
                                  widthFactor: progFrac,
                                  child: Container(color: progColor),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${fmtCount(context, progPct)}%',
                            maxLines: 1,
                            style: TextStyle(
                              color: progColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: locked
                ? Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.gold,
                      boxShadow: [
                        BoxShadow(
                          color: c.gold.withOpacity(0.35),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child:
                        const Icon(Icons.lock, size: 12, color: Colors.white),
                  )
                : GestureDetector(
                    onTap: onToggleRead,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRead ? const Color(0xFF3F9B72) : Colors.white,
                        border: Border.all(
                          color: isRead
                              ? const Color(0xFF276E4F)
                              : const Color(0xFFC8BE95),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isRead
                          ? const Icon(Icons.check,
                              size: 11, color: Colors.white)
                          : null,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// کارت سناریو
// ═══════════════════════════════════════════════════════════════════
class _ScenarioCard extends StatelessWidget {
  final ConversationScenario scenario;
  final Set<String> levelFilter;
  final bool isOpen, isRead;
  final VoidCallback onToggle, onToggleRead;

  /// تلاشِ دوباره برای لودِ متنِ کاملِ موضوع (وقتی سناریو متن ندارد)
  final VoidCallback? onRetry;

  /// ✅ تمرین/گوش‌دادنِ ویدیو کال به آخرِ مکالمه رسید → خودکار «خوانده‌شده»
  final VoidCallback? onPracticeReached;

  const _ScenarioCard({
    required this.scenario,
    required this.levelFilter,
    required this.isOpen,
    required this.isRead,
    required this.onToggle,
    required this.onToggleRead,
    this.onRetry,
    this.onPracticeReached,
  });

  /// سناریو با فیلترِ فعلی هیچ جمله‌ای برای نمایش ندارد
  bool get _hasNoLines {
    bool ok(ConversationLine l) =>
        levelFilter.isEmpty || levelFilter.contains(l.level);
    return !(scenario.speakerA.any(ok) || scenario.speakerB.any(ok));
  }

  Widget _emptyBody(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final pro = ProStatus.isPro;
    final msg = pro
        ? (fa
            ? 'متنِ این مکالمه هنوز لود نشده است. اینترنت را بررسی کنید و دوباره تلاش کنید.'
            : 'This dialogue has not loaded yet. Check your connection and try again.')
        : (fa
            ? 'این مکالمه مخصوصِ Pro است.'
            : 'This dialogue is available with Pro.');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          Icon(pro ? Icons.cloud_off : Icons.lock, color: c.gold, size: 22),
          const SizedBox(height: 8),
          Text(msg,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.inkSoft, fontSize: 13.5)),
          if (pro && onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: onRetry,
              icon: Icon(Icons.refresh, color: c.teal, size: 18),
              label: Text(fa ? 'تلاش دوباره' : 'Retry',
                  style: TextStyle(color: c.teal)),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isRead ? c.surfaceRead : c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isRead ? const Color(0xFFE3D2A2) : c.cardBorder),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: onToggleRead,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRead
                            ? const Color(0xFF3F9B72)
                            : Colors.transparent,
                        border: Border.all(
                          color: isRead
                              ? const Color(0xFF276E4F)
                              : const Color(0xFFC8BE95),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isRead
                          ? const Icon(Icons.check,
                              size: 12, color: Colors.white)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(scenario.scenario,
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700)),
                        if (scenario.context != null) ...[
                          const SizedBox(height: 2),
                          Text(scenario.context!,
                              style: TextStyle(
                                  color: c.inkSoft, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                  Icon(isOpen ? Icons.expand_less : Icons.expand_more,
                      color: c.teal, size: 22),
                ],
              ),
            ),
          ),
          if (isOpen && _hasNoLines) ...[
            const Divider(height: 1),
            _emptyBody(context),
          ] else if (isOpen) ...[
            const Divider(height: 1),
            // 🎯 تمرینِ این مکالمه با AI (ویدیو کال) — همان قابلیتِ تاریخچه‌ی مکالمه
            ScenarioPracticeSection(
                key: ObjectKey(scenario),
                scenario: scenario,
                levelFilter: levelFilter,
                onReached: onPracticeReached),
            _DialogueBox(
                levelFilter: levelFilter,
                hear: scenario.speakerA,
                say: scenario.speakerB),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
class _DialogueBox extends ConsumerWidget {
  final Set<String> levelFilter;

  /// «می‌شنوی» (شناسه‌ی هر خط = 'a$index') و جوابش «می‌گی' (شناسه‌ی 'b$index')
  final List<ConversationLine> hear;
  final List<ConversationLine> say;

  const _DialogueBox({
    required this.levelFilter,
    required this.hear,
    required this.say,
  });

  bool _ok(ConversationLine l) =>
      levelFilter.isEmpty || levelFilter.contains(l.level);

  Widget _tagged(BuildContext context, String title, Color color, Widget row,
      {double indent = 0}) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent, bottom: 4),
      child: Container(
        padding: const EdgeInsetsDirectional.only(start: 8),
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: color, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    color: color, fontSize: 11.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            row,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final L = context.l10n;
    final n = math.max(hear.length, say.length);
    final kids = <Widget>[];
    for (var i = 0; i < n; i++) {
      final hasHear = i < hear.length && _ok(hear[i]);
      final hasSay = i < say.length && _ok(say[i]);
      if (!hasHear && !hasSay) continue;
      // 🎓 اولین خطِ نمایش‌داده‌شده هدفِ تورِ مکالمه است
      final firstLine = kids.isEmpty;
      Widget lineRow(ConversationLine l, String lid, bool tour, String prev,
          String next) {
        final row = _LineRow(line: l, id: lid, prevEn: prev, nextEn: next);
        return tour ? TourTarget(id: 'cv_line', child: row) : row;
      }

      kids.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasHear)
              _tagged(context, L.dialogs_you_hear, c.teal,
                  lineRow(hear[i], 'a$i', firstLine,
                      i > 0 && i - 1 < say.length ? say[i - 1].en : '',
                      i < say.length ? say[i].en : '')),
            // جوابِ همین جمله دقیقاً زیرِ آن (کمی تورفته)
            if (hasSay)
              _tagged(context, L.dialogs_you_say, c.gold,
                  lineRow(say[i], 'b$i', firstLine && !hasHear,
                      i < hear.length ? hear[i].en : (i > 0 ? say[i - 1].en : ''),
                      i + 1 < hear.length ? hear[i + 1].en : ''),
                  indent: 16),
          ],
        ),
      ));
    }
    if (kids.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: kids,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// هر خطِ مکالمه = همان کارتِ مشترکِ برنامه (SyncItemCard) — دقیقاً مثل لغات
// ═══════════════════════════════════════════════════════════════════
class _LineRow extends ConsumerWidget {
  final ConversationLine line;
  final String id;

  /// 🎓 خطِ قبلیِ همان مکالمه (انگلیسی) — زمینه برای ترجمه‌ی درست
  final String prevEn;

  /// 🎓 خطِ بعدیِ همان مکالمه (انگلیسی) — زمینه‌ی دوم برای ترجمه‌ی درست
  final String nextEn;
  const _LineRow({
    required this.line,
    required this.id,
    this.prevEn = '',
    this.nextEn = '',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(languageSelectionProvider);

    // 🎓 سطح + خطِ قبلی برای Worker (قبل از ساختنِ کارت؛ ترجمه‌ها بعد از build شروع می‌شوند)
    TranslateHints.put(line.en,
        level: line.level, context: prevEn, next: nextEn);

    // مبدأ و مقصدِ یکسان (مثلاً هر دو عربی) → هر زبان فقط یک‌بار
    final langsToShow = <String>[
      if (sel.native != 'en' && !sel.targets.contains(sel.native)) sel.native,
      ...sel.targets.where((t) => t != 'en'),
    ].toSet().toList();

    return SyncItemCard(
      key: ValueKey('line-$id'),
      id: id,
      en: line.en,
      level: line.level,
      langsToShow: langsToShow,
      knownTranslations: line.fa.isNotEmpty
          ? <String, String>{'fa': line.fa}
          : const <String, String>{},
      compact: true,
      aiFirst: true, // 🤖 ترجمه‌ی «اول AI» + کشِ مشترک (lib/core/translate/ai_first_translator.dart)
    );
  }
}
