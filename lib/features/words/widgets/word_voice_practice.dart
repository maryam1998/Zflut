import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ai/word_examples.dart' show wordExamplesStoreProvider;
import '../../../core/constants/supported_languages.dart';
import '../../../core/models/daily_word.dart';
import '../../../core/practice/practice_follow.dart';
import '../../../core/providers/ai_settings_provider.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/providers/my_dictionary_provider.dart' show wordsTabTopicsProvider;
import '../../../core/providers/primary_school_provider.dart'
    show primaryTopicsProvider, primaryTopicKeyOfSid;
import '../../../core/providers/read_ids_provider.dart';
import '../../../core/providers/word_sources_provider.dart' show topicReadTarget;
import '../../../core/providers/speech_provider.dart' show speechControllerProvider;
import '../../../core/providers/translation_provider.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/translate/in_text_translation.dart';
import '../../../core/translate/translation_service.dart' show TranslationService;
import '../../../core/utils/html_entities.dart';
import '../../tabs/speaking_call.dart';
import '../../../core/practice/video_practice.dart'
    show LiveDiscussButton, VideoPracticeRequest;

// ═══════════════════════════════════════════════════════════════════
// 🎙️ «تمرین صوتی لغات» (تب‌های لغات / Vocabulary in Use / Slang)
//
// همان ویدیو کالِ AI (SpeakingCallPanel) که برای «تمرین این مکالمه» هست، ولی برای لغات:
//   1. AI لغت را می‌گوید (مثلاً "Apple").
//   2. راهنما خودکار معنیِ لغت را به اولین زبانِ انتخابی نشان می‌دهد؛ کاربر می‌گوید.
//   3. STT (گوشی، بدونِ AI) با سخت‌گیریِ کم چک می‌کند. غلط بود → همان معنی با TTS خوانده می‌شود.
//   4. زبانِ بعدی (کاربر می‌تواند چند زبان را همزمان انتخاب کند).
//   5. اگر لغت مثالِ ذخیره‌شده دارد: AI می‌گوید "Say example" و کاربر جمله را می‌خواند.
//   6. لغتِ بعدی …
// فقط لغاتِ بازه‌ی نمایش‌داده‌شده (مثلاً «لغت از ۱ تا ۶۰») تمرین می‌شوند.
// ═══════════════════════════════════════════════════════════════════

const String _kLangsKey = 'zflut-word-voice-langs-v1';
const String _kSkipSameKey = 'zflut-word-voice-skip-same-v1';

class _P {
  final String lead; // آنچه AI قبل از این نوبت می‌گوید (می‌تواند خالی باشد)
  final String leadLang;
  final String target; // آنچه کاربر باید بگوید
  final String lang; // زبانِ target
  // true = فقط گوش می‌دهد (زبانِ مبدا و مقصد یکی است): ضبطِ میکروفون و انتظارِ تلفظ ندارد
  final bool listenOnly;
  // 🎧 فقط گوش بده: true = این خط را اواتارِ دوم (پایین) می‌گوید (ترجمه)؛ false = اواتارِ اول (متنِ اصلی)
  final bool second;
  const _P(this.lead, this.leadLang, this.target, this.lang,
      {this.listenOnly = false, this.second = false});
}

/// پلِ بینِ دکمه‌ی ردیفِ «Mark range read / Clear range» و پنلِ تمرین.
class WordVoiceController {
  final ValueNotifier<int> startTick = ValueNotifier<int>(0);
  final ValueNotifier<bool> active = ValueNotifier<bool>(false);
  void start() => startTick.value++;
  void dispose() {
    startTick.dispose();
    active.dispose();
  }
}

/// دکمه‌ی «تمرین» کنارِ Mark range read / Clear range.
class WordVoiceButton extends StatelessWidget {
  final WordVoiceController controller;
  const WordVoiceButton({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return ValueListenableBuilder<bool>(
      valueListenable: controller.active,
      builder: (_, on, __) => Tooltip(
        message: fa ? 'تمرین مکالمه با AI' : 'Practice conversation with AI',
        child: FilledButton.icon(
          onPressed: on ? null : controller.start,
          style: FilledButton.styleFrom(
            backgroundColor: c.gold,
            foregroundColor: Colors.white,
            disabledBackgroundColor: c.goldSoft,
            disabledForegroundColor: c.gold,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          ),
          icon: const Icon(Icons.videocam_rounded, size: 17),
          label: Text(
            fa ? 'تمرین' : 'Practice',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class WordVoicePractice extends ConsumerStatefulWidget {
  /// لغاتِ بازه‌ی نمایش‌داده‌شده
  final List<DailyWord> words;
  final WordVoiceController? controller;

  /// شناسه‌ی لیستِ «خوانده‌شده‌ها» ('words' / 'slang' / …): لغتی که تمرین/گوش‌دادن به آن می‌رسد
  /// خودکار «خوانده‌شده» می‌شود (مثل پلیرِ پایین). null = علامت‌گذاری نمی‌شود.
  final String? listId;
  final String Function(DailyWord w)? listIdOf;
  const WordVoicePractice(
      {super.key, required this.words, this.controller, this.listId, this.listIdOf});

  @override
  ConsumerState<WordVoicePractice> createState() => _WordVoicePracticeState();
}

class _WordVoicePracticeState extends ConsumerState<WordVoicePractice> {
  bool _mode = false;
  int _nonce = 0;
  int _resumeNonce = -1; // == _nonce → پنلِ «ادامه‌ی تماس»: بدونِ زنگ
  late AiPersona _persona;

  // نشستِ تمرین
  List<DailyWord> _ws = const [];
  List<String> _langs = const [];
  bool _withExample = true;
  // ⇄ جابجایی نقش‌ها: false = AI لغت را می‌گوید و کاربر معنی را؛ true = AI معنی را می‌گوید و کاربر لغت را
  bool _reverse = false;
  // 🎧 «فقط گوش بده»: AI لغت ← معنی‌ها ← مثال‌ها را خودش می‌خواند؛ کاربر فقط می‌بیند و گوش می‌دهد
  bool _listen = false;
  bool _listenDone = false; // پیامِ پایان یک‌بار گفته شده
  // 🎧 اگر ترجمه (یا زبانِ مقصد) با خودِ لغت یکی بود، اواتارِ دوم آن را نخواند (انتخابِ کاربر)
  bool _skipSameTr = false;
  int _wi = 0;
  int _pi = 0;
  CallTurn? _lastTurn;
  final Map<int, Future<List<_P>>> _plans = {};
  final Map<String, String> _langOf = {};
  final Map<String, String> _trCache = {};
  // جمله‌های مثال (برای نشان‌دادنِ ترجمه‌شان زیرِ جمله در تماس)
  final Map<String, String> _exLang = {};

  bool get _fa => Localizations.localeOf(context).languageCode == 'fa';

  int _hintWi = -1;
  int _hintPi = 0;

  /// دکمه‌ی CC در پنلِ تماس (پیش‌فرض خاموش)
  bool _cc = false;

  void _onCc(bool v) {
    _cc = v;
    if (v) {
      _hlWord();
    } else {
      _follow.clear();
    }
  }

  // 🎥 ویدیو کال بالای صفحه سنجاق می‌شود + لغتِ در حالِ تمرین در لیستِ پایین هایلایت/اسکرول می‌شود
  late final ProviderContainer _pc;
  late final PracticeFollow _follow;

  /// ✅ لغتِ فعلیِ تمرین/گوش‌دادن خودکار «خوانده‌شده» می‌شود (مستقل از CC و هایلایت).
  void _markRead() {
    try {
      if (_wi < 0 || _wi >= _ws.length) return;
      final lid = widget.listIdOf?.call(_ws[_wi]) ?? widget.listId;
      if (lid == null || lid.isEmpty) return;
      _pc.read(readIdsProvider(lid).notifier).markRead([_ws[_wi].sid]);
      // ✅ کارتِ موضوعِ این لغت هم (در تب لغات) خودکار «خوانده‌شده» می‌شود
      if (lid == 'words') {
        final topic = _pc.read(wordsTabTopicsProvider)[_ws[_wi].sid];
        if (topic != null && topic.isNotEmpty) {
          _pc.read(readIdsProvider('words-topics').notifier).markRead([topic]);
        }
      } else if (lid.startsWith('words_primary_')) {
        // 🎒 Education stage: کارتِ موضوع (درصدِ پیشرفت روی کارت)
        final tk = primaryTopicKeyOfSid(
            _pc.read(primaryTopicsProvider).valueOrNull ?? const [],
            _ws[_wi].sid);
        if (tk != null) {
          _pc.read(readIdsProvider('primary-topics').notifier).markRead([tk]);
        }
      } else {
        // اسلنگ / Vocabulary in Use
        final tg = topicReadTarget(lid, _ws[_wi]);
        if (tg != null) {
          _pc.read(readIdsProvider(tg.listId).notifier).markRead([tg.topic]);
        }
      }
    } catch (_) {}
  }

  /// لغتِ فعلیِ تمرین را در لیستِ لغات هایلایت می‌کند و به آن اسکرول می‌کند.
  void _hlWord() {
    // لغت فقط وقتی CC روشن است در لیست هایلایت می‌شود (CC خاموش = لغت دیده نشود)
    if (!_cc) return;
    if (_wi < 0 || _wi >= _ws.length) return;
    final w = _ws[_wi];
    // ⛔ بدونِ اسکرولِ خودکار: ویدیو کال بالای لیست است و نباید با اسکرول از دید برود
    _follow.show([w.sid], codes: [w.lang, 'en'], lazy: true, scroll: false);
  }

  @override
  void initState() {
    super.initState();
    _persona = PersonaStore.builtIns.first;
    try {
      _skipSameTr =
          ref.read(localStorageProvider).readString(_kSkipSameKey) == '1';
    } catch (_) {}
    _pc = ProviderScope.containerOf(context, listen: false);
    _follow = PracticeFollow(_pc);
    widget.controller?.startTick.addListener(_onStartTick);
    // ↻ی کاربر روی ترجمه‌ی یک لغت → برنامه‌ی تمرینِ لغت‌های بعدی با ترجمه‌ی جدید ساخته شود
    _pinSub = TranslationService.pinEvents.stream.listen((_) {
      if (!mounted || !_mode) return;
      _trCache.clear();
      _plans.removeWhere((i, _) => i != _wi);
    });
  }

  StreamSubscription<void>? _pinSub;

  @override
  void didUpdateWidget(covariant WordVoicePractice old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.startTick.removeListener(_onStartTick);
      widget.controller?.startTick.addListener(_onStartTick);
    }
  }

  @override
  void dispose() {
    _pinSub?.cancel();
    widget.controller?.startTick.removeListener(_onStartTick);
    _follow.clear();
    super.dispose();
  }

  void _onStartTick() {
    if (!_mode && mounted) unawaited(_start());
  }

  void _setMode(bool v) {
    _mode = v;
    widget.controller?.active.value = v;
  }

  /// آواتار را همین‌جا (بدونِ رفتن به تبِ Live chat) عوض می‌کند.
  Future<void> _pickPersona() async {
    final ls = ref.read(localStorageProvider);
    final picked = await showPersonaSheet(context, ls, _persona.id);
    if (!mounted) return;
    final p = PersonaStore.byId(ls, picked ?? _persona.id);
    PersonaStore.setActive(ls, p.id);
    if (p.id == _persona.id && !_mode) {
      setState(() => _persona = p);
      return;
    }
    setState(() {
      _persona = p;
      if (_mode) {
        // تماس با آواتارِ جدید از همان جمله‌ای که تمرین می‌شد ادامه می‌یابد
        if (_hintWi >= 0) {
          _wi = _hintWi;
          _pi = _hintPi;
        }
        _lastTurn = null;
        _cc = false; // پنلِ جدید با CC خاموش شروع می‌شود
        _follow.clear();
        _nonce++;
      }
    });
  }

  String _enName(String code) {
    for (final l in kSupportedLanguages) {
      if (l.code == code) return l.enLabel;
    }
    return code;
  }

  // ───────────── انتخابِ زبان‌ها ─────────────
  List<String> _savedLangs() {
    try {
      final raw = ref.read(localStorageProvider).readJson(_kLangsKey)['langs'];
      if (raw is List) {
        return [for (final e in raw) e.toString()];
      }
    } catch (_) {}
    return const [];
  }

  /// [change] = true: 🌐 تغییرِ زبان وسطِ تماس (زبان‌های فعلی تیک‌خورده؛ دکمه «اعمال»).
  Future<({List<String> langs, bool example, bool listen})?> _pickLangs(
      {bool change = false}) {
    final c = context.appColors;
    final fa = _fa;
    final sel = ref.read(languageSelectionProvider);
    // انگلیسی هم در فهرست هست: اگر لغت انگلیسی باشد فقط گوش می‌دهی (listenOnly)،
    // و در کنارِ زبان‌های دیگر برای لغتِ انگلیسی ردّ می‌شود.
    final codes = <String>[];
    for (final x in [sel.native, ...sel.targets]) {
      if (x.isNotEmpty && !codes.contains(x)) {
        codes.add(x);
      }
    }
    for (final l in kSupportedLanguages) {
      if (!codes.contains(l.code)) {
        codes.add(l.code);
      }
    }
    final saved = (change && _langs.isNotEmpty ? _langs : _savedLangs())
        .where(codes.contains)
        .toList();
    final chosen = <String>{
      if (saved.isNotEmpty)
        ...saved
      else if (sel.native.isNotEmpty && codes.contains(sel.native))
        sel.native
      else if (codes.isNotEmpty)
        codes.first,
    };
    var example = _withExample;
    var listen = _listen;
    var skipSame = _skipSameTr;
    return showModalBottomSheet<({List<String> langs, bool example, bool listen})>(
      context: context,
      backgroundColor: c.paper,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          // 📐 ارتفاع از خودِ فضای در دسترسِ شیت گرفته می‌شود (نه از کلِ صفحه)؛
          // وگرنه وقتی شیت زیرِ هدر / بالای نوارِ پخش باز می‌شود، بالایش بیرونِ کادر می‌افتد.
          child: LayoutBuilder(
            builder: (ctx2, box) => ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: box.maxHeight.isFinite
                    ? box.maxHeight * 0.92
                    : MediaQuery.of(ctx).size.height * 0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    children: [
                      PersonaChangeChip(
                        persona: _persona,
                        onTap: () async {
                          await _pickPersona();
                          setS(() {});
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        (_reverse || listen)
                            ? (fa
                                ? 'معنی را به کدام زبان بشنوی؟'
                                : 'Hear the meaning in which language?')
                            : (fa
                                ? 'معنیِ لغت را به کدام زبان‌ها بگویی؟'
                                : 'Say the meaning in which languages?'),
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        listen
                            ? (fa
                                ? 'AI برای هر لغت: خودِ لغت، بعد معنی به همه‌ی زبان‌های تیک‌خورده، بعد مثال‌ها را می‌خواند. تو فقط می‌بینی و گوش می‌دهی.'
                                : 'For each word the AI reads the word, then its meaning in every ticked language, then the examples. You just watch and listen.')
                            : _reverse
                            ? (fa
                                ? 'AI معنی را به اولین زبانِ تیک‌خورده می‌گوید و تو لغت را (به زبانِ خودِ لغت) می‌گویی.'
                                : 'The AI says the meaning in the first ticked language; you say the word itself.')
                            : (fa
                                ? 'می‌توانی چند زبان را با هم انتخاب کنی؛ برای هر لغت به‌ترتیب همه را می‌گویی.'
                                : 'Pick one or more languages; you say each word\'s meaning in all of them, in order.'),
                        style: TextStyle(color: c.inkSoft, fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      // 🎧 فقط گوش بده (فقط موقعِ شروعِ تمرین)
                      if (!change)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding:
                              const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
                          decoration: BoxDecoration(
                            color: listen ? c.goldSoft : c.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: listen ? c.gold : c.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.headphones_rounded,
                                  size: 20, color: c.gold),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  fa
                                      ? 'فقط گوش بده (AI همه‌چیز را می‌خواند)'
                                      : 'Listen only (the AI reads everything)',
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Switch(
                                value: listen,
                                activeColor: c.gold,
                                onChanged: (v) => setS(() => listen = v),
                              ),
                            ],
                          ),
                        ),
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
                        decoration: BoxDecoration(
                          color: example ? c.goldSoft : c.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: example ? c.gold : c.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                fa
                                    ? 'جمله‌ی مثال (اگر لغت مثال دارد)'
                                    : 'Example sentence (if the word has one)',
                                style: TextStyle(
                                    color: c.ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            Switch(
                              value: example,
                              activeColor: c.gold,
                              onChanged: (v) => setS(() => example = v),
                            ),
                          ],
                        ),
                      ),
                      // 🎧 ترجمه‌ی هم‌شکلِ لغت را نخوان (شلوغ نشود)
                      if (change ? _listen : listen)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding:
                              const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
                          decoration: BoxDecoration(
                            color: skipSame ? c.goldSoft : c.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: skipSame ? c.gold : c.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  fa
                                      ? 'اگر ترجمه با خودِ لغت یکی بود، نخوان'
                                      : 'Skip the translation if it is the same as the word',
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Switch(
                                value: skipSame,
                                activeColor: c.gold,
                                onChanged: (v) => setS(() => skipSame = v),
                              ),
                            ],
                          ),
                        ),
                      for (final code in codes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: chosen.contains(code)
                                ? c.goldSoft
                                : c.surface,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setS(() {
                                if (!chosen.add(code)) chosen.remove(code);
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: chosen.contains(code)
                                          ? c.gold
                                          : c.cardBorder),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        langDisplayName(ctx, code),
                                        style: TextStyle(
                                            color: c.ink,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Icon(
                                      chosen.contains(code)
                                          ? Icons.check_circle_rounded
                                          : Icons.circle_outlined,
                                      size: 22,
                                      color: chosen.contains(code)
                                          ? c.gold
                                          : c.inkSoft,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.gold,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: chosen.isEmpty
                          ? null
                          : () {
                              _skipSameTr = skipSame;
                              try {
                                unawaited(ref
                                    .read(localStorageProvider)
                                    .writeString(
                                        _kSkipSameKey, skipSame ? '1' : '0'));
                              } catch (_) {}
                              Navigator.of(ctx).pop((
                                // ترتیبِ انتخاب = ترتیبِ فهرست
                                langs: [
                                  for (final x in codes)
                                    if (chosen.contains(x)) x
                                ],
                                example: example,
                                listen: change ? _listen : listen,
                              ));
                            },
                      icon: Icon(
                          change ? Icons.check_rounded : Icons.videocam_rounded,
                          size: 20),
                      label: Text(
                        change
                            ? (fa ? 'اعمال' : 'Apply')
                            : (fa ? 'شروع تمرین' : 'Start practice'),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────── ترجمه و ساختنِ نوبت‌های هر لغت ─────────────
  String _firstMeaning(String s) {
    final parts = s
        .split(RegExp(r'[،؛;,/\n|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? s.trim() : parts.first;
  }

  Future<String> _translate(DailyWord w, String to,
      {bool keepSame = false}) async {
    // 🔗 ترجمه‌ی ذخیره‌شده/اصلاح‌شده‌ی داخلِ کارتِ لغت (↻) اولویت دارد
    final saved = ref
        .read(translationServiceProvider)
        .peekCached(w.en, w.lang, to)
        ?.trim();
    if (saved != null && saved.isNotEmpty &&
        (keepSame || saved.toLowerCase() != w.en.trim().toLowerCase())) {
      return _firstMeaning(decodeHtmlEntities(saved));
    }
    final known = (w.translations[to] ?? '').trim();
    if (known.isNotEmpty) return _firstMeaning(known);
    if (to == 'fa' && w.lang == 'en' && w.fa.trim().isNotEmpty) {
      return _firstMeaning(w.fa);
    }
    final key = '${w.lang}|$to|${w.en}';
    final hit = _trCache[key];
    if (hit != null) return hit;
    var r = '';
    try {
      r = (await inTextTranslate(
        svc: ref.read(translationServiceProvider),
        ai: ref.read(aiSettingsProvider),
        text: w.en,
        from: w.lang,
        to: to,
      ))
          .trim();
    } catch (_) {}
    final sameAsWord = r.toLowerCase() == w.en.trim().toLowerCase();
    if (sameAsWord && !keepSame) r = '';
    r = r.isEmpty ? '' : _firstMeaning(r);
    if (r.isNotEmpty && !sameAsWord) _trCache[key] = r;
    return r;
  }

  /// برای مقایسه‌ی «ترجمه همان لغت است؟»: حروف/عددها، بدونِ حساسیت به بزرگی/کوچکی،
  /// اعراب، نیم‌فاصله و علائم.
  static String _same(String s) => s
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u200C\u200D]'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

  /// هم‌زبان بودن (بدونِ حساسیت به بزرگی/کوچکی و پسوندِ منطقه‌ای مثل en-US)
  static bool _sameLang(String a, String b) {
    String base(String x) =>
        x.toLowerCase().replaceAll('_', '-').split('-').first.trim();
    return base(a) == base(b);
  }

  Future<List<_P>> _plan(int i) {
    if (i < 0 || i >= _ws.length) return Future.value(const <_P>[]);
    return _plans[i] ??= _buildPlan(i);
  }

  Future<List<_P>> _buildPlan(int i) async {
    final w = _ws[i];
    final word = w.en.trim();
    if (word.isEmpty) return const <_P>[];
    // 🎧 فقط گوش بده: لغت ← معنی‌ها (به زبان‌های انتخابی) ← مثال‌ها؛ همه را AI می‌گوید (بدونِ ضبط)
    if (_listen) {
      final out = <_P>[_P(word, w.lang, '', w.lang, listenOnly: true)];
      // اواتارِ اول لغت را می‌گوید، اواتارِ دوم ترجمه را (حتی اگر زبان یا ترجمه با لغت یکی باشد)
      final ls = [
        for (final l in _langs)
          if (!(_skipSameTr && _sameLang(l, w.lang))) l
      ];
      final wk = _same(word);
      final trs = await Future.wait([
        for (final l in ls)
          _sameLang(l, w.lang)
              ? Future<String>.value(word)
              : _translate(w, l, keepSame: true)
      ]);
      for (var k = 0; k < ls.length; k++) {
        final t = trs[k].trim();
        if (t.isEmpty) continue;
        if (_skipSameTr && wk.isNotEmpty && _same(t) == wk) continue;
        out.add(_P(t, ls[k], '', ls[k], listenOnly: true, second: true));
      }
      if (_withExample) {
        try {
          final seen = <String>{};
          for (final e in ref
              .read(wordExamplesStoreProvider)
              .load(word, w.lang)
              .map((e) => e.text.trim())
              .where((e) => e.isNotEmpty)) {
            if (!seen.add(e.toLowerCase())) continue;
            out.add(_P(e, w.lang, '', w.lang, listenOnly: true));
            _exLang[e] = w.lang;
          }
        } catch (_) {}
      }
      return out;
    }
    // زبانِ مقصد = زبانِ خودِ لغت → نه ترجمه می‌شود نه STT چک می‌شود؛ مستقیم می‌رود سراغ زبانِ بعدی
    final langs = [for (final l in _langs) if (!_sameLang(l, w.lang)) l];
    final skippedSameLang = langs.length != _langs.length;
    // 🔇 زبانِ مبدا و مقصد یکی است (مثلاً هر دو آلمانی): کاربر تلفظِ زبانِ خودش را بلد است؛
    // AI لغت (و مثال) را فقط می‌گوید و بدونِ ضبط و انتظار می‌رود سراغِ لغتِ بعدی
    if (skippedSameLang && langs.isEmpty) {
      final same = <_P>[_P(word, w.lang, '', w.lang, listenOnly: true)];
      if (_withExample) {
        try {
          final ex = ref
              .read(wordExamplesStoreProvider)
              .load(word, w.lang)
              .map((e) => e.text.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          // همه‌ی مثال‌های ساخته‌شده (نه فقط اولی)، بدونِ تکرار
          final seen = <String>{};
          for (final e in ex) {
            if (seen.add(e.toLowerCase())) {
              same.add(_P(e, w.lang, '', w.lang, listenOnly: true));
            }
          }
        } catch (_) {}
      }
      return same;
    }
    // ⇄ حالتِ جابجا: فقط یک ترجمه (اولین زبان) لازم است؛ AI آن را می‌گوید و کاربر لغت را
    final tl = _reverse ? langs.take(1).toList() : langs;
    final trs = await Future.wait([for (final l in tl) _translate(w, l)]);
    final out = <_P>[];
    var sawSame = skippedSameLang;
    final wordKey = _same(word);
    for (var k = 0; k < tl.length; k++) {
      final t = trs[k].trim();
      if (t.isEmpty) continue;
      // ترجمه با خودِ لغت یکی است (مثلاً نامِ خاص/وام‌واژه) → تلفظش چک نمی‌شود
      if (wordKey.isNotEmpty && _same(t) == wordKey) {
        sawSame = true;
        continue;
      }
      if (_reverse) {
        out.add(_P(t, tl[k], word, w.lang));
        _langOf[word] = w.lang;
      } else {
        out.add(_P(out.isEmpty ? word : '', w.lang, t, tl[k]));
        _langOf[t] = tl[k];
      }
    }
    // ترجمه‌ای نیامد → این لغت رد می‌شود (مگر اینکه ترجمه‌ها هم‌شکلِ لغت بوده باشند؛
    // آن‌وقت فقط جمله‌ی مثال تمرین می‌شود)
    if (out.isEmpty && !sawSame) return const <_P>[];
    if (_withExample) {
      try {
        final ex = ref
            .read(wordExamplesStoreProvider)
            .load(word, w.lang)
            .map((e) => e.text.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        // همه‌ی مثال‌های ساخته‌شده‌ی لغت، یکی‌یکی (نه فقط اولی)، بدونِ تکرار
        final seen = <String>{};
        for (final e in ex) {
          if (!seen.add(e.toLowerCase())) continue;
          out.add(_P(seen.length == 1 ? 'Say example.' : 'Say another example.',
              'en', e, w.lang));
          _exLang[e.trim()] = w.lang;
          _langOf[e] = w.lang;
        }
      } catch (_) {}
    }
    return out;
  }

  /// نوبتِ فعلی (لغاتِ بدونِ ترجمه رد می‌شوند). null = تمام شد.
  Future<_P?> _peek() async {
    while (_wi < _ws.length) {
      final plan = await _plan(_wi);
      if (_pi < plan.length) return plan[_pi];
      _wi++;
      _pi = 0;
    }
    return null;
  }

  void _prefetch() {
    for (var d = 1; d <= 2; d++) {
      unawaited(_plan(_wi + d));
    }
  }

  // ───────────── شروع / پایان ─────────────
  Future<void> _start() async {
    final ws = [
      for (final w in widget.words)
        if (w.en.trim().isNotEmpty) w
    ];
    if (ws.isEmpty) return;
    _persona = PersonaStore.active(ref.read(localStorageProvider));
    final pick = await _pickLangs();
    if (pick == null || !mounted) return;
    try {
      unawaited(ref.read(localStorageProvider).writeJson(
          _kLangsKey, {'langs': pick.langs}));
    } catch (_) {}
    try {
      unawaited(ref.read(speechControllerProvider.notifier).stop());
    } catch (_) {}
    setState(() {
      _ws = ws;
      _langs = pick.langs;
      _withExample = pick.example;
      _listen = pick.listen;
      _reverse = false; // هر تمرینِ تازه با حالتِ عادی شروع می‌شود
      _reset();
      _setMode(true);
      _nonce++;
    });
  }

  /// 🌐 تغییرِ زبان‌ها با یک کلیک (مثلِ تمرینِ Talk): تماس قطع نمی‌شود؛
  /// همان لغت با زبان‌های جدید از اول تمرین می‌شود. true = تغییر کرد.
  Future<bool> _changeLangs() async {
    if (!mounted || !_mode) return false;
    final skipBefore = _skipSameTr;
    final pick = await _pickLangs(change: true);
    if (pick == null || !mounted || !_mode) return false;
    final same = pick.example == _withExample &&
        skipBefore == _skipSameTr &&
        pick.langs.length == _langs.length &&
        [for (var i = 0; i < pick.langs.length; i++)
          pick.langs[i] == _langs[i]].every((e) => e);
    if (same) return false;
    try {
      unawaited(ref.read(localStorageProvider).writeJson(
          _kLangsKey, {'langs': pick.langs}));
    } catch (_) {}
    setState(() {
      _langs = pick.langs;
      _withExample = pick.example;
      _pi = 0;
      _hintWi = -1;
      _lastTurn = null;
      _listenDone = false;
      _plans.clear();
      _langOf.clear();
    });
    return true;
  }

  /// ⇄ جابجایی نقش‌ها (مثلِ تمرینِ Talk): تماس قطع نمی‌شود؛ همان لغت با نقش‌های جدید از اول.
  void _swapRoles() {
    if (!mounted || !_mode) return;
    setState(() {
      _reverse = !_reverse;
      _pi = 0;
      _hintWi = -1;
      _lastTurn = null;
      _plans.clear();
      _langOf.clear();
    });
  }

  /// 🎧 رفتن به/برگشت از «فقط گوش بده» (پنل بعد از ساخته‌شدنِ فریمِ جدید خودش از اول وصل می‌شود).
  void _toggleListen() {
    if (!mounted || !_mode) return;
    setState(() {
      _listen = !_listen;
      _reverse = false;
      _listenDone = false;
      _pi = 0;
      _hintWi = -1;
      _lastTurn = null;
      _plans.clear();
      _langOf.clear();
    });
  }

  /// زبانِ صدای اولین جمله‌ی AI در حالتِ جابجا (معنی به اولین زبانِ انتخابی)
  String? get _revLang {
    if (!_reverse || _ws.isEmpty) return null;
    for (final l in _langs) {
      if (!_sameLang(l, _ws.first.lang)) return l;
    }
    return null;
  }

  void _reset() {
    _cc = false; // پنلِ جدید با CC خاموش شروع می‌شود
    _listenDone = false;
    _wi = 0;
    _pi = 0;
    _hintWi = -1;
    _lastTurn = null;
    _plans.clear();
    _langOf.clear();
  }

  void _end() {
    _follow.clear();
    if (_mode && mounted) setState(() => _setMode(false));
  }

  /// «ادامه‌ی تماس» بعد از قطع (زنگِ گوشی / بیرون رفتن از اپ): از همان جمله، بدونِ ریست.
  void _resumeCall() {
    if (!mounted) return;
    _follow.clear();
    setState(() {
      if (_hintWi >= 0) {
        _wi = _hintWi;
        _pi = _hintPi;
      }
      _lastTurn = null;
      _listenDone = false;
      _cc = false; // پنلِ جدید با CC خاموش شروع می‌شود
      _nonce++;
      _resumeNonce = _nonce;
    });
  }

  void _redial() {
    if (!mounted) return;
    _follow.clear();
    setState(() {
      _reset();
      _nonce++;
    });
  }

  // ───────────── کال‌بک‌های پنلِ تماس ─────────────
  String get _doneMsg => 'Great job! That was the last word.';

  /// نوبتِ بعدی؛ اگر لغت‌ها تمام شده‌اند (nx == null) دوباره از لغتِ اول شروع می‌شود
  /// (مثلِ Talk که تمام نمی‌شود) و تماس را قطع نمی‌کند.
  Future<CallTurn> _nextOrRestart(_P? nx) async {
    if (nx != null) return CallTurn(nx.lead, <CallFix>[], lang: nx.leadLang);
    _wi = 0;
    _pi = 0;
    _hintWi = -1;
    final first = await _peek();
    _prefetch();
    if (first == null) return CallTurn(_doneMsg, <CallFix>[], lang: 'en');
    _markRead();
    _hlWord();
    // پیشوندِ انگلیسی فقط وقتی صدای اولین جمله هم انگلیسی است (وگرنه با صدای زبانِ دیگر خوانده می‌شود)
    final intro = first.leadLang == 'en'
        ? "Great job! Let's go again from the first word. "
        : '';
    return CallTurn('$intro${first.lead}', <CallFix>[], lang: first.leadLang);
  }

  Future<String?> _greeting() async {
    // 🎧 در حالتِ گوش‌دادن همه‌چیز از _listenNext می‌آید (لغت، معنی‌ها، مثال‌ها)
    if (_listen) return null;
    // ⇄ زبانِ صدای پنل (langCode) با حالتِ جابجا عوض می‌شود؛ صبر تا پنل با آن دوباره ساخته شود
    if (_reverse) await WidgetsBinding.instance.endOfFrame;
    final p = await _peek();
    _prefetch();
    if (p == null) {
      return 'Sorry, I could not get the translations. Check your connection and call again.';
    }
    _markRead();
    _hlWord();
    return p.lead;
  }

  Future<CallTurn?> _reply(String text, bool retry) async {
    if (retry && _lastTurn != null) return _lastTurn;
    await _peek();
    _pi++;
    final nx = await _peek();
    _prefetch();
    if (nx != null) {
      _markRead();
      _hlWord();
    }
    final t = await _nextOrRestart(nx);
    _lastTurn = t;
    return t;
  }

  /// 🔇 نوبتِ «فقط گوش بده» (زبانِ مبدا = مقصد) گفته شد → بدونِ ضبط و انتظار، نوبتِ بعدی.
  /// 🎧 فقط گوش بده: نوبتِ بعدی (لغت، یکی از معنی‌ها، یا یک مثال)؛ بعد از آخرین لغت یک پیامِ پایان و تمام.
  Future<CallTurn?> _listenNext() async {
    final p = await _peek();
    if (p == null) {
      if (_listenDone || _ws.isEmpty) return null;
      _listenDone = true;
      return CallTurn(_doneMsg, <CallFix>[], lang: 'en');
    }
    _hintWi = _wi; // «ادامه‌ی تماس» همین نوبت را دوباره می‌گوید
    _hintPi = _pi;
    _markRead();
    _pi++;
    _prefetch();
    _hlWord();
    return CallTurn(p.lead, <CallFix>[], lang: p.leadLang, asUser: p.second);
  }

  Future<CallTurn?> _aiContinue() async {
    if (_listen) return _listenNext();
    final p = await _peek();
    if (p == null || !p.listenOnly) return null;
    _hintWi = _wi;
    _hintPi = _pi;
    _pi++;
    final nx = await _peek();
    _prefetch();
    if (nx != null) {
      _markRead();
      _hlWord();
    }
    final t = await _nextOrRestart(nx);
    _lastTurn = t;
    return t;
  }

  /// ترجمه‌ی جمله‌ی مثال به زبانِ مادری (زیرِ جمله در تماس). null = جمله‌ی مثال نیست.
  Future<String?> _exampleTr(String shown, String native) async {
    final from = _exLang[shown.trim()];
    if (from == null) return null;
    try {
      final r = (await inTextTranslate(
        svc: ref.read(translationServiceProvider),
        ai: ref.read(aiSettingsProvider),
        text: shown,
        from: from,
        to: native,
      ))
          .trim();
      return r.isEmpty ? null : decodeHtmlEntities(r);
    } catch (_) {
      return null;
    }
  }

  /// 💡 راهنما: معنی (یا جمله‌ی مثال) برای نوبتِ فعلی.
  Future<String?> _hint() async {
    final p = await _peek();
    if (p == null || p.listenOnly) return null;
    _langOf[p.target] = p.lang;
    _hlWord();
    _hintWi = _wi;
    _hintPi = _pi;
    return p.target;
  }

  String _listenLang(String target) =>
      _langOf[target] ?? (_ws.isNotEmpty ? _ws.first.lang : 'en');

  // ───────────── UI ─────────────
  Widget _panel() {
    final lang = _revLang ?? (_ws.isNotEmpty ? _ws.first.lang : 'en');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PersonaChangeChip(persona: _persona, onTap: _pickPersona),
        const SizedBox(height: 8),
        SpeakingCallPanel(
          key: ValueKey('word-practice-$_nonce'),
          persona: _persona,
          langCode: lang,
          langName: _enName(lang),
          onConnected: _greeting,
          onUserSaid: _reply,
          onEnd: _end,
          onHint: _hint,
          onAiContinue: _aiContinue,
          onRedial: _redial,
          onContinue: _resumeCall,
          resume: _resumeNonce == _nonce,
          autoHint: true,
          onPickPersona: _pickPersona, // ✎ روی اسمِ بالای ویدیو
          isExample: (t) => _exLang.containsKey(t),
          nativeTr: _exampleTr,
          onSwapRoles: _listen ? null : _swapRoles, // ⇄ جابجایی نقش‌ها (AI معنی را می‌گوید، تو لغت را)
          listenMode: _listen,
          onToggleListen: _toggleListen, // 🎧 کنارِ ⇄: رفتن به/برگشت از «فقط گوش بده» بدونِ قطعِ تماس
          onChangeLang: _changeLangs, // 🌐 تغییرِ زبان‌ها (مثلِ تمرینِ Talk)
          listenLang: _listenLang,
          onCcChanged: _onCc,
        ),
        // 💬 بحثِ آزاد با AI که این لغت‌ها در آن طبیعی به کار می‌روند (نه تکرارِ لغت‌ها)
        LiveDiscussButton(request: _discussRequest, onBefore: _end),
      ],
    );
  }

  /// لغتِ فعلی و چند لغتِ بعدیِ همین بازه (حداکثر ۱۲) به‌عنوانِ زمینه‌ی بحث.
  VideoPracticeRequest? _discussRequest() {
    if (_ws.isEmpty) return null;
    final from = _wi.clamp(0, _ws.length - 1).toInt();
    final picked = <String>[];
    for (var k = 0; k < _ws.length && picked.length < 12; k++) {
      final w = decodeHtmlEntities(_ws[(from + k) % _ws.length].en).trim();
      if (w.isNotEmpty && !picked.contains(w)) picked.add(w);
    }
    if (picked.isEmpty) return null;
    final first = _ws[from];
    return VideoPracticeRequest(
      kind: 'topic',
      source: 'words',
      title: first.category.isNotEmpty ? first.category : picked.first,
      lang: first.lang,
      content: picked.join(', '),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🎥 ویدیو کال سنجاق نیست؛ کامل بالای لیستِ لغات (داخلِ اسکرول) می‌آید
    if (!_mode) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: KeepAliveCall(child: _panel()),
    );
  }
}
