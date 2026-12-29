import '../../core/text/paste_format.dart';
import '../../core/analytics/ai_section.dart';
import '../../core/widgets/roman_line.dart';
import '../shell/widgets/tour_extras.dart';
import '../../core/text/bidi.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/audio/story_audio_controller.dart';
import '../../core/constants/supported_languages.dart' show dirFor;
import '../../core/models/text_prefs.dart';
import '../../core/player_sync/playback_origin.dart'
    show revealActiveTickProvider;
import '../../core/player_sync/player_track.dart' show SyncItem, TrackMode;
import '../../core/player_sync/sync_widgets.dart'
    show SyncAnchor, SyncPlayScope, SyncSpeakButton, syncReportTranslation;
import '../../core/providers/ai_settings_provider.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/tts/dialogue_voices.dart';
import '../../core/providers/reader_providers.dart' show savedWordsProvider;
import '../../core/providers/story_user_audio_provider.dart';
import '../../core/providers/text_prefs_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import '../../core/translate/known_translations.dart';
import '../../core/translate/shared_translations.dart';
import '../../core/translate/ai_first_translator.dart' show AiFirstTranslator;
import '../../core/translate/story_ai_first.dart';
import '../../core/translate/translation_service.dart'
    show TranslationService, looksLikelyMistranslated;
import '../../core/widgets/selection_card.dart'
    show SelectableRun, SelectableSyncText;
import '../../core/widgets/sync_item_card.dart' show NeuralPathButton;
import '../../core/widgets/translation_alt_row.dart';
import '../reader/widgets/neural_path_dialog.dart' show showNeuralPath;
import '../tabs/_hope_panel.dart'
    show HopeChoiceChip, autoDir, uiContentDirection;
import 'story_i18n.dart';
import 'story_voice_practice.dart';
import 'word_equivalents.dart';
import 'word_highlight.dart';

// ═══════════════════════════════════════════════════════════════════
// پنل خواندنِ داستان — هم‌شکل StoryReaderPanel.jsx در Hope
//   • بالا: عنوان + ✏️ ویرایشِ متن + 🔖 ذخیره در کتابخانه
//   • جستجو داخلِ متنِ داستان (هر زبانی)
//   • نمایشِ ترجمه: هیچ / پاراگراف‌به‌پاراگراف / جمله‌به‌جمله
//   • برای هر جمله (یا پاراگراف) و هر ترجمه: 🧬 🔊 و ↻
//   • پایین: یادداشت‌های من
// ═══════════════════════════════════════════════════════════════════

const String _kModeKey = 'zflut-story-trans-mode';
const Color _kTrColor = Color(0xFF0F5C34);

class _P {
  final String text;
  final List<String> sents;
  final int firstGi;
  const _P(this.text, this.sents, this.firstGi);
}

class _ParaUpdate {
  final String lang;
  final int pi;
  final String text;
  const _ParaUpdate(this.lang, this.pi, this.text);
}

class _Job {
  final String lang;
  final String src;
  final String key;
  const _Job(this.lang, this.src, this.key);
}

class _Hit {
  final int pi;
  final int gi;
  final String text;
  const _Hit(this.pi, this.gi, this.text);
}

class StoryReaderPanel extends ConsumerStatefulWidget {
  /// شناسه‌ی یکتا (برای کلیدِ دکمه‌های 🔊)
  final String aiPart; // قسمتِ اپ برای انتخابِ مدل
  final String storyId;
  final String title;

  /// متنِ نمایشی؛ پاراگراف‌ها با خطِ خالی جدا می‌شوند
  final String text;

  /// متنِ کاملِ داستان برای ویرایش (اگر null باشد همان [text])
  final String? fullText;
  final String langCode;

  /// زبان‌های ترجمه (بدونِ زبانِ خودِ متن)
  final List<String> targetLangs;

  /// ترجمه‌های آماده‌ی هر پاراگراف (کد زبان → لیست) — فقط برای پُر کردنِ اولیه
  final Map<String, List<String>> paraTranslations;
  final List<String> Function(String) splitSentences;

  final StoryAudioController? audio;
  final Widget? audioBar;

  /// دکمه‌ی 🔖: null = نمایش داده نمی‌شود
  final VoidCallback? onSave;
  final bool saved;

  /// دکمه‌ی ✏️: null = نمایش داده نمی‌شود
  final ValueChanged<String>? onTextEdited;

  /// یادداشت‌ها: null = بخشِ یادداشت نمایش داده نمی‌شود
  final ValueChanged<String>? onNotesChanged;
  final String notes;

  /// وقتی کاربر ↻ روی یک پاراگراف می‌زند
  final void Function(String lang, int paraIdx, String text)?
      onParagraphRetranslated;

  /// کشیدنِ برچسبِ زبانِ یک ترجمه روی ترجمه‌ی دیگر → جابه‌جایی (from به جای to)
  final void Function(String from, String to)? onReorderLangs;

  /// لغت‌هایی که هنگامِ ساختِ داستان انتخاب شده‌اند؛ داخلِ متن بولد می‌شوند (توسطِ خودِ اپ)
  final List<String> highlightWords;

  /// 🎭 داستانِ مکالمه‌ای: گوینده‌ی اول = صدای مرد، گوینده‌ی دوم = صدای زن
  /// (هم برای متنِ اصلی و هم برای ترجمه‌ها، مثلِ تبِ «مکالمه»)
  final bool dialogue;

  /// 🎙️ دکمه‌ی «حالتِ تمرین» (ویدیو کالِ AI) نشان داده شود؟ (داستان‌ساز و داستان‌های ذخیره‌شده)
  final bool enablePractice;
  final bool freeAiOnly; // PDF: بدونِ DeepSeek

  /// سطحِ داستان و انتخابِ سطحِ بعدی بعد از «چند درصد فهمیدی؟» (اختیاری)
  final String level;
  final ValueChanged<String>? onLevelUp;

  const StoryReaderPanel({
    super.key,
    this.aiPart = 'text',
    required this.storyId,
    required this.title,
    required this.text,
    required this.langCode,
    required this.targetLangs,
    required this.splitSentences,
    this.fullText,
    this.paraTranslations = const {},
    this.audio,
    this.audioBar,
    this.onSave,
    this.saved = false,
    this.onTextEdited,
    this.onNotesChanged,
    this.notes = '',
    this.onParagraphRetranslated,
    this.onReorderLangs,
    this.highlightWords = const [],
    this.dialogue = false,
    this.enablePractice = false,
    this.freeAiOnly = false,
    this.level = 'B1',
    this.onLevelUp,
  });

  @override
  ConsumerState<StoryReaderPanel> createState() => _StoryReaderPanelState();
}

class _StoryReaderPanelState extends ConsumerState<StoryReaderPanel> {
  /// 0 = هیچ، 1 = پاراگراف‌به‌پاراگراف، 2 = جمله‌به‌جمله
  int _mode = 2;

  final _searchCtrl = TextEditingController();
  final _editCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _editing = false;
  Timer? _notesTimer;
  Timer? _flashTimer;
  int _flashGi = -1;
  int? _lastActive;
  String _sig = '';

  // ثبتِ متنِ داستان در پلیرِ همگام (هایلایت + اسکرولِ خودکارِ 🔊 و پلیرِ پایین)
  Object _scopeRev = Object();
  String _scopeSig = '';

  final Map<String, String> _tr = {};
  final Set<String> _inflight = {};
  final Set<String> _failed = {};
  /// پاراگراف‌هایی که ترجمه‌ی ذخیره‌شده (بازبینی‌شده) دارند ولی تعدادِ جمله‌هایشان با مبدأ نمی‌خواند:
  /// در حالتِ جمله‌به‌جمله به‌جای ترجمه‌ی دوباره‌ی جمله‌ها، همان ترجمه‌ی ذخیره‌شده نشان داده می‌شود.
  final Set<String> _paraOnly = {};
  /// آخرین متنِ ذخیره‌شده‌ای که برای هر پاراگراف seed شده (برای تشخیصِ تغییرِ ترجمه‌ی ذخیره‌شده)
  final Map<String, String> _seeded = {};
  final Set<String> _retrying = {};
  final Map<int, GlobalKey> _pk = {};

  // ⚡ فقط جمله‌های نزدیکِ صفحه ساخته می‌شوند (مثل تبِ مکالمه که هر بار بخشِ کوچکی را
  // می‌سازد). بقیه وقتی کاربر به ته متن نزدیک می‌شود اضافه می‌شوند.
  static const int _kFirstSents = 12;
  static const int _kGrowSents = 10;
  static const double _kGrowAhead = 500;
  int _shownSents = _kFirstSents;
  bool _hasMore = false;
  bool _growQueued = false;
  final GlobalKey _moreKey = GlobalKey();
  ScrollPosition? _scrollPos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = Scrollable.maybeOf(context)?.position;
    if (identical(pos, _scrollPos)) return;
    _scrollPos?.removeListener(_queueGrow);
    _scrollPos = pos?..addListener(_queueGrow);
  }

  /// بعد از همین فریم بررسی می‌کند که انتهای متنِ ساخته‌شده نزدیکِ صفحه است یا نه.
  void _queueGrow() {
    if (_growQueued || !_hasMore) return;
    _growQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _growQueued = false;
      if (!mounted || !_hasMore) return;
      final box = _moreKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top > MediaQuery.of(context).size.height + _kGrowAhead) return;
      setState(() => _shownSents += _kGrowSents);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// اسکرول به پاراگراف؛ اگر هنوز ساخته نشده، اول تا آنجا نشان داده می‌شود.
  void _scrollToPara(int pi, double alignment) {
    void go() {
      final ctx = _pk[pi]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx,
            alignment: alignment,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut);
      }
    }

    final paras = _structure();
    if (pi >= paras.length) return;
    final need = paras[pi].firstGi + paras[pi].sents.length;
    if (need > _shownSents && mounted) {
      setState(() => _shownSents = need + _kGrowSents);
      WidgetsBinding.instance.addPostFrameCallback((_) => go());
    } else {
      go();
    }
  }

  static String _k(String lang, String src) => '$lang\u0001$src';

  // ───────────── بولدِ معادلِ لغت‌های انتخابی داخلِ ترجمه‌ها (توسط خودِ اپ، نه AI) ─────────────
  // لغت‌های بولدِ متنِ داستان (highlightWords) را داخلِ ترجمه‌ی هر زبان هم پیدا و بولد می‌کند.
  // معادل‌ها به ترتیبِ سرعت: ۱) دیکشنریِ اپ و لغاتِ ذخیره‌شده (آفلاین، فوری)
  // ۲) ترجمه‌ی تک‌لغت (کش‌دار) ۳) ترجمه‌ی لغت «داخلِ همان جمله» — دو مرحله‌ی آخر فقط وقتی لازم است
  // که معادلِ مرحله‌های قبل داخلِ ترجمه پیدا نشده باشد و پس‌زمینه و پشتِ‌هم اجرا می‌شوند.
  final Map<String, List<String>> _eqWord = {}; // 'from>to|word' ← معادل‌ها
  final Map<String, List<String>> _eqCtx = {}; // 'to␁src␁word' ← معادلِ داخلِ جمله
  final Set<String> _eqTried = {};
  final Set<String> _eqQueued = {};
  final List<Future<void> Function()> _eqQueue = [];
  bool _eqPumping = false;
  int _eqVer = 0;
  int _eqMemoVer = -1;
  final Map<String, List<SelectableRun>?> _eqMemo = {};

  static const TextStyle _eqBold = TextStyle(fontWeight: FontWeight.w900);

  // ⚡ نتیجه‌های بولدِ معادل پشت‌سرهم می‌آیند؛ به‌جای یک setState برای هر کدام (که کلِ پنل را
  // دوباره می‌ساخت و اسکرول را هنگ می‌کرد)، همه با هم و حداکثر هر ~۲ ثانیه یک‌بار اعمال می‌شوند.
  Timer? _eqFlushTimer;
  void _eqMarkDirty() {
    _eqVer++;
    if (_eqFlushTimer != null) return;
    _eqFlushTimer = Timer(const Duration(milliseconds: 2000), () {
      _eqFlushTimer = null;
      if (mounted) setState(() {});
    });
  }

  List<String> _eqCandidates(String w, String lang, String src) {
    final lw = w.toLowerCase().trim();
    final out = <String>[];
    final k = KnownTranslations.get(w, widget.langCode, lang);
    if (k != null && k.trim().isNotEmpty) out.add(k);
    try {
      for (final sw in ref.read(savedWordsProvider)) {
        if (sw.langCode != widget.langCode) continue;
        if (sw.word.toLowerCase().trim() != lw) continue;
        final tr = sw.translations[lang];
        if (tr != null && tr.trim().isNotEmpty) out.add(tr);
      }
    } catch (_) {}
    out.addAll(_eqWord['${widget.langCode}>$lang|$lw'] ?? const <String>[]);
    out.addAll(_eqCtx['$lang\u0001$src\u0001$lw'] ?? const <String>[]);
    return out;
  }

  /// تکه‌های ترجمه با معادلِ لغت‌های انتخابی بولد؛ null = چیزی برای بولد نیست.
  List<SelectableRun>? _eqRuns(String lang, String src, String t) {
    // ⛔ بولدِ خودکارِ معادلِ لغت‌ها داخلِ ترجمه برداشته شد (بدونِ ترجمه‌ی پس‌زمینه)
    return null;
    // ignore: dead_code
    if (widget.highlightWords.isEmpty || t.isEmpty) return null;
    if (_eqMemoVer != _eqVer) {
      _eqMemo.clear();
      _eqMemoVer = _eqVer;
    }
    final mk =
        '$lang\u0001$src\u0001${t.hashCode}\u0001${Object.hashAll(widget.highlightWords)}';
    if (_eqMemo.containsKey(mk)) return _eqMemo[mk];
    final byWord = <String, List<String>>{};
    for (final w in widget.highlightWords) {
      if (sourceForms(src, w, widget.langCode).isEmpty) continue; // این لغت در این جمله نیست
      byWord[w] = _eqCandidates(w, lang, src);
    }
    if (byWord.isEmpty) {
      _eqMemo[mk] = null;
      return null;
    }
    final res = equivalentRuns(
        text: t, lang: lang, equivByWord: byWord, boldStyle: _eqBold);
    final missing = [
      for (final w in byWord.keys)
        if (!res.matched.contains(w)) w,
    ];
    if (missing.isNotEmpty) _eqSchedule(lang, src, missing);
    _eqMemo[mk] = res.runs;
    return res.runs;
  }

  void _eqSchedule(String lang, String src, List<String> missing) {
    final job = '$lang\u0001$src\u0001${missing.join('\u0002')}';
    if (!_eqQueued.add(job)) return;
    _eqQueue.add(() => _eqRun(lang, src, missing));
    if (_eqPumping) return;
    _eqPumping = true;
    Future<void>(() async {
      try {
        // ⏳ بولدِ معادلِ لغت‌ها کارِ پس‌زمینه است: بعد از باز شدنِ داستان شروع شود تا UI قفل نشود
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        while (mounted && _eqQueue.isNotEmpty) {
          final f = _eqQueue.removeAt(0);
          try {
            await f();
          } catch (_) {}
          // به UI فرصتِ نفس‌کشیدن بده
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      } finally {
        _eqPumping = false;
      }
    });
  }

  bool _eqMatchedNow(String lang, String src, String w) {
    final t = _tr[_k(lang, src)];
    if (t == null || t.isEmpty) return true; // ترجمه‌ای نیست/عوض شده؛ کاری نمی‌ماند
    final r = equivalentRuns(
      text: t,
      lang: lang,
      equivByWord: {w: _eqCandidates(w, lang, src)},
      boldStyle: _eqBold,
    );
    return r.matched.contains(w);
  }

  /// جمله‌ای از [src] که [form] در آن است (برای ترجمه‌ی لغت داخلِ جمله؛ نه کلِ پاراگراف).
  String? _eqSentenceWith(String src, String form) {
    final lf = form.toLowerCase();
    List<String> ss;
    try {
      ss = widget.splitSentences(src);
    } catch (_) {
      ss = const [];
    }
    if (ss.isEmpty) ss = [src];
    for (final x in ss) {
      if (x.toLowerCase().contains(lf)) return x;
    }
    return src.length <= 300 ? src : null;
  }

  Future<void> _eqRun(String lang, String src, List<String> missing) =>
      withAiSection(widget.aiPart, () => _eqRunTagged(lang, src, missing));

  Future<void> _eqRunTagged(String lang, String src, List<String> missing) async {
    final svc = ref.read(translationServiceProvider);
    // بولدِ معادلِ لغت فقط با مترجم‌های رایگان/ML Kit/کش؛ AI صدا زده نمی‌شود
    const ai = null;
    for (final w in missing) {
      if (!mounted) return;
      if (_eqMatchedNow(lang, src, w)) continue;
      final lw = w.toLowerCase().trim();

      // مرحله‌ی ۲: ترجمه‌ی تک‌لغت (در کشِ ترجمه می‌ماند و برای همه‌ی جمله‌ها مشترک است)
      final wk = '${widget.langCode}>$lang|$lw';
      if (_eqTried.add('w|$wk')) {
        var r = '';
        try {
          r = (await svc.translate(
            text: w,
            targetLang: lang,
            sourceLang: widget.langCode,
            aiSettings: ai,
          ))
              .trim();
        } catch (_) {}
        if (!mounted) return;
        if (r.isNotEmpty && r.toLowerCase() != lw) {
          _eqWord[wk] = [r];
          _eqMarkDirty();
        }
        if (_eqMatchedNow(lang, src, w)) continue;
      }

      // مرحله‌ی ۳: معادلِ لغت «داخلِ همین جمله» (ترجمه با نشانگرِ ⟦ ⟧ و برداشتنِ همان تکه)
      final ck = '$lang\u0001$src\u0001$lw';
      if (_eqTried.add('c|$ck')) {
        final forms = sourceForms(src, w, widget.langCode);
        if (forms.isEmpty) continue;
        final sent = _eqSentenceWith(src, forms.first);
        if (sent == null) continue;
        String? r;
        try {
          r = await svc.translateWordInContext(
            sentenceText: sent,
            word: forms.first,
            sourceLang: widget.langCode,
            targetLang: lang,
            aiSettings: ai,
          );
        } catch (_) {}
        if (!mounted) return;
        if (r != null && r.trim().isNotEmpty) {
          _eqCtx[ck] = [r!];
          _eqMarkDirty();
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    PasteFormat.load().then((_) {
      if (mounted) setState(() {});
    });
    _pc = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) => _registerAudio());
    try {
      final v = ref.read(sharedPrefsProvider).getInt(_kModeKey);
      if (v != null && v >= 0 && v <= 2) _mode = v;
    } catch (_) {}
    _notesCtrl.text = widget.notes;
    _seed();
    _sig = _signature();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensure());
    _dvEnsure();
  }

  // ───────────── 🎭 دو صدا برای داستانِ مکالمه‌ای ─────────────
  DialogueVoices? _dv;

  void _dvEnsure() {
    if (!widget.dialogue || _dv != null) return;
    _dv = DialogueVoices(
      ref: ref,
      mainLang: () => widget.langCode,
      isMounted: () => mounted,
    )..start();
  }

  String _spkSig = '';
  List<bool> _spkMaleBySent = const []; // اندیسِ جمله ← true = مرد (گوینده‌ی اول)
  List<int> _spkParaFirstGi = const []; // اندیسِ پاراگراف ← اندیسِ اولین جمله‌اش

  static final RegExp _spkLabel = RegExp(
      r"^\s*(?:\*\*)?(\p{L}[\p{L}\p{N}'’\-]*(?:\s\p{L}[\p{L}\p{N}'’\-]*){0,2})(?:\*\*)?\s*[:：]\s*\S",
      unicode: true);
  static final RegExp _spkOpenQuote = RegExp('^\\s*[“"«„]');

  /// گوینده‌ی هر «جمله»:
  ///  • اگر متن «نام: جمله» برچسب دارد (۲ تا ۳ نامِ متفاوت) بر اساسِ نام؛
  ///  • وگرنه نوبتِ گفتگو با هر پاراگراف، هر خطِ جدید (حتی بدونِ خطِ خالی)، یا هر جمله‌ای که با
  ///    گیومه‌ی بازشو شروع شود عوض می‌شود و گوینده‌ها به‌نوبت می‌آیند (۱ مرد، ۲ زن، ۳ مرد، …).
  void _spkEnsure() {
    final sig = '${widget.text.hashCode}';
    if (sig == _spkSig) return;
    final paras = _structure();

    // نوبت‌های هر جمله (شماره‌ی نوبت از ۰) + برچسب‌ها
    final turnOf = <int>[];
    final labelOfSent = <String?>[];
    final names = <String>[];
    var labeledLines = 0;
    var totalLines = 0;
    var turn = -1;
    for (final p in paras) {
      turn++; // هر پاراگراف = نوبتِ تازه
      var cursor = 0;
      var first = true;
      for (final sent in p.sents) {
        final at = p.text.indexOf(sent.trim(), cursor);
        var newTurn = false;
        if (!first) {
          if (at > cursor && p.text.substring(cursor, at).contains('\n')) {
            newTurn = true;
          } else if (_spkOpenQuote.hasMatch(sent)) {
            newTurn = true;
          }
        }
        if (newTurn) turn++;
        String? label;
        if (first || newTurn) {
          totalLines++;
          final m = _spkLabel.firstMatch(sent);
          label = m?.group(1)?.toLowerCase();
          if (label != null) {
            labeledLines++;
            if (!names.contains(label)) names.add(label);
          }
        }
        turnOf.add(turn);
        labelOfSent.add(label);
        if (at >= 0) cursor = at + sent.trim().length;
        first = false;
      }
    }

    final useLabels = totalLines >= 2 &&
        labeledLines >= 2 &&
        labeledLines * 10 >= totalLines * 6 &&
        names.length >= 2 &&
        names.length <= 3;

    final male = <bool>[];
    var prevTurn = -1;
    var cur = true;
    for (var i = 0; i < turnOf.length; i++) {
      if (useLabels) {
        final n = labelOfSent[i];
        if (n != null) cur = names.indexOf(n).isEven;
      } else if (turnOf[i] != prevTurn) {
        cur = turnOf[i].isEven;
      }
      prevTurn = turnOf[i];
      male.add(cur);
    }
    _spkSig = sig;
    _spkMaleBySent = male;
    _spkParaFirstGi = [for (final p in paras) p.firstGi];
  }

  /// شناسه‌ی آیتم ('<id>-s<gi>' یا '<id>-p<pi>') ← صدای مرد/زن برای همان زبان
  String? _dialogueVoice(String itemId, String lang) {
    if (!widget.dialogue) return null;
    _dvEnsure();
    final dv = _dv;
    if (dv == null) return null;
    final m = RegExp(r'-([sp])(\d+)$').firstMatch(itemId);
    if (m == null) return null;
    _spkEnsure();
    final n = int.tryParse(m.group(2)!) ?? -1;
    final gi = m.group(1) == 'p'
        ? (n >= 0 && n < _spkParaFirstGi.length ? _spkParaFirstGi[n] : -1)
        : n;
    if (gi < 0 || gi >= _spkMaleBySent.length) return null;
    return dv.voiceFor(male: _spkMaleBySent[gi], lang: lang);
  }

  // ثبتِ صوتِ آپلودیِ این داستان در پلیرِ اصلیِ پایین (معادلِ onUserAudioStateChange در Hope)
  late final ProviderContainer _pc;

  void _registerAudio() {
    if (!mounted) return;
    final a = widget.audio;
    if (a == null) return;
    if (!identical(_pc.read(storyUserAudioProvider), a)) {
      _pc.read(storyPlaybackModeProvider.notifier).state = 'tts';
      _pc.read(storyUserAudioProvider.notifier).state = a;
    }
  }

  @override
  void didUpdateWidget(covariant StoryReaderPanel old) {
    super.didUpdateWidget(old);
    if (!identical(old.audio, widget.audio)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _registerAudio());
    }
    final s = _signature();
    if (s != _sig) {
      _sig = s;
      _seed();
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensure());
    }
    if (old.notes != widget.notes && widget.notes != _notesCtrl.text) {
      _notesCtrl.text = widget.notes;
    }
  }

  @override
  void dispose() {
    _eqFlushTimer?.cancel();
    _dv?.dispose();
    _dv = null;
    final a = widget.audio;
    final pc = _pc;
    Future.microtask(() {
      try {
        if (a != null && identical(pc.read(storyUserAudioProvider), a)) {
          pc.read(storyUserAudioProvider.notifier).state = null;
          pc.read(storyPlaybackModeProvider.notifier).state = 'tts';
        }
      } catch (_) {}
    });
    _notesTimer?.cancel();
    _flashTimer?.cancel();
    _searchCtrl.dispose();
    _editCtrl.dispose();
    _scrollPos?.removeListener(_queueGrow);
    _notesCtrl.dispose();
    super.dispose();
  }

  String _signature() {
    var n = 0;
    for (final e in widget.paraTranslations.entries) {
      for (final v in e.value) {
        n += v.length + 1;
      }
    }
    return '${widget.text.hashCode}|${widget.langCode}|'
        '${widget.targetLangs.join(',')}|$n';
  }

  // ───────────── ساختارِ متن ─────────────
  // ⚡ جمله‌بندیِ متن فقط وقتی متن عوض شود (قبلاً با هر بازسازی دوباره حساب می‌شد).
  String? _structText;
  List<_P> _structCache = const [];

  List<_P> _structure() {
    if (_structText == widget.text) return _structCache;
    final out = <_P>[];
    var gi = 0;
    for (final raw in widget.text.split(RegExp(r'\n\s*\n'))) {
      final p = raw.trim();
      if (p.isEmpty) continue;
      var ss = widget.splitSentences(p);
      if (ss.isEmpty) ss = [p];
      out.add(_P(p, ss, gi));
      gi += ss.length;
    }
    _structText = widget.text;
    _structCache = out;
    return out;
  }

  List<String> get _langs =>
      widget.targetLangs.where((l) => l != widget.langCode).toList();

  /// 🔗 تمرینِ ویدیو کال (practice): همان ترجمه‌ای که همین‌جا زیرِ جمله/پاراگراف نشان داده می‌شود
  /// (ترجمه‌ی ذخیره‌شده‌ی داستان + ↻ی کاربر). null = اینجا ترجمه‌ای برایش نیست.
  String? _practiceTr(String lang, String src) {
    String norm(String x) =>
        x.replaceAll('*', '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final want = norm(src);
    if (want.isEmpty) return null;
    String? hit(String key) {
      final t = _tr[key]?.trim() ?? '';
      if (t.isEmpty) return null;
      if (norm(t).toLowerCase() == want.toLowerCase()) return null;
      return t;
    }

    final label = RegExp(r'^\s*[^\s:：]{1,24}\s*[:：]\s*');
    for (final p in _structure()) {
      for (final s in p.sents) {
        final ns = norm(s);
        if (ns == want || norm(s.replaceFirst(label, '')) == want) {
          final r = hit(_k(lang, s));
          if (r != null) return r;
        }
      }
      if (norm(p.text) == want) {
        final r = hit(_k(lang, p.text));
        if (r != null) return r;
      }
    }
    return null;
  }

  // ───────────── ترجمه ─────────────
  /// ترجمه‌های آماده‌ی پاراگراف را (و اگر تعدادِ جمله‌ها برابر بود، جمله‌به‌جمله) در کش می‌گذارد
  void _seed() {
    final paras = _structure();
    for (final lang in _langs) {
      final list = widget.paraTranslations[lang];
      if (list == null) continue;
      for (var i = 0; i < paras.length && i < list.length; i++) {
        final t = list[i].trim();
        if (t.isEmpty) continue;
        // ترجمه‌ی قدیمیِ ناموفق (همان متن مبدأ) ترجمه حساب نمی‌شود → دوباره ترجمه می‌شود
        if (t.toLowerCase() == paras[i].text.trim().toLowerCase()) continue;
        final pk = _k(lang, paras[i].text);
        // ✅ ترجمه‌ی ذخیره‌شده‌ی داستان (که ممکن است AI بازبینی کرده باشد) بر ترجمه‌ی موقتِ
        // رایگان مقدم است: اگر تازه یا عوض‌شده بود، جایگزین می‌شود (نه فقط putIfAbsent).
        final changed = _seeded[pk] != t;
        _seeded[pk] = t;
        if (changed) {
          _tr[pk] = t;
          _failed.remove(pk);
        } else {
          _tr.putIfAbsent(pk, () => t);
        }
        // ترجمه‌ی پاراگراف هرگز با شماره بین جمله‌ها تقسیم نمی‌شود (جابه‌جا می‌شد)
        final sents = paras[i].sents;
        if (sents.length == 1) {
          final sk = _k(lang, sents[0]);
          if (changed) {
            _tr[sk] = t;
            _failed.remove(sk);
          } else {
            _tr.putIfAbsent(sk, () => t);
          }
        }
      }
    }
  }

  void _ensure() {
    if (!mounted || _mode == 0) return;
    final langs = _langs;
    if (langs.isEmpty) return;
    final paras = _structure();
    final jobs = <_Job>[];
    final svc = ref.read(translationServiceProvider);
    var fromCache = false;
    for (final lang in langs) {
      for (final p in paras) {
        // ترجمه‌ی ذخیره‌شده‌ی پاراگراف (بازبینی‌شده) → جمله‌ها دوباره با موتورِ رایگان ترجمه نمی‌شوند
        if (_mode == 2 &&
            p.sents.length > 1 &&
            _paraOnly.contains(_k(lang, p.text)) &&
            _tr.containsKey(_k(lang, p.text))) {
          continue;
        }
        for (final src in (_mode == 1 ? [p.text] : p.sents)) {
        final key = _k(lang, src);
        if (_tr.containsKey(key) ||
            _inflight.contains(key) ||
            _failed.contains(key)) {
          continue;
        }
        // ترجمه‌ی درستِ ذخیره‌شده روی گوشی (مثلاً از ↻ در حالتِ جمله‌به‌جمله) → فوری، بدونِ فلیکر
        final hit = svc.peekCached(src, widget.langCode, lang)?.trim() ?? '';
        if (hit.isNotEmpty &&
            hit != src.trim() &&
            AiFirstTranslator.isAiFinal(svc, src, widget.langCode, lang)) {
          _tr[key] = hit;
          fromCache = true;
          continue;
        }
        _inflight.add(key);
        jobs.add(_Job(lang, src, key));
        }
      }
    }
    if (fromCache) setState(() {});
    if (jobs.isNotEmpty) unawaited(_run(jobs));
  }

  /// کشِ مشترکِ همه‌ی کاربرها (ترجمه‌های اصلاح‌شده): یک درخواستِ گروهی برای هر زبان.
  /// مواردِ پیداشده همین‌جا پُر و روی گوشی ذخیره می‌شوند؛ بقیه برای ترجمه‌ی عادی برمی‌گردند.
  Future<List<_Job>> _applyShared(
      TranslationService svc, String baseUrl, List<_Job> jobs) async {
    final byLang = <String, List<_Job>>{};
    for (final j in jobs) {
      byLang.putIfAbsent(j.lang, () => []).add(j);
    }
    final left = <_Job>[];
    for (final e in byLang.entries) {
      final found = await SharedTranslations.fetchMany(
          baseUrl, widget.langCode, e.key, [for (final j in e.value) j.src]);
      if (!mounted) return const [];
      final hits = <_Job, String>{};
      for (final j in e.value) {
        final r = found[j.src];
        if (r != null && r.isNotEmpty) {
          hits[j] = r;
        } else {
          left.add(j);
        }
      }
      if (hits.isEmpty) continue;
      for (final h in hits.entries) {
        unawaited(AiFirstTranslator.putAiFinal(
            svc, h.key.src, widget.langCode, e.key, h.value));
      }
      setState(() {
        for (final h in hits.entries) {
          _inflight.remove(h.key.key);
          _failed.remove(h.key.key);
          _tr[h.key.key] = h.value;
          _linkUnits(e.key, h.key.src, h.value, overwrite: false);
        }
      });
    }
    return left;
  }

  Future<void> _run(List<_Job> allJobs) =>
      withAiSection(widget.aiPart, () => _runTagged(allJobs));

  Future<void> _runTagged(List<_Job> allJobs) async {
    final svc = ref.read(translationServiceProvider);
    final ai = ref.read(aiSettingsProvider);
    var jobs = allJobs;
    try {
      jobs = await _applyShared(svc, ai.baseUrl, allJobs);
    } catch (_) {
      jobs = allJobs;
    }
    if (!mounted) return;

    // نتیجه‌ها دسته‌ای و حداکثر هر ۲۵۰ms یک‌بار اعمال می‌شوند (به‌جای یک setState برای هر جمله)
    final buf = <MapEntry<_Job, String>>[];
    Timer? flushT;
    void flush() {
      flushT?.cancel();
      flushT = null;
      if (buf.isEmpty) return;
      final items = List<MapEntry<_Job, String>>.of(buf);
      buf.clear();
      if (!mounted) return;
      setState(() {
        for (final e in items) {
          final j = e.key;
          final r = e.value;
          _inflight.remove(j.key);
          if (r.isEmpty || r == j.src.trim()) {
            _failed.add(j.key);
          } else {
            _tr[j.key] = r;
            _linkUnits(j.lang, j.src, r, overwrite: false);
          }
        }
      });
    }

    // 🧠 اول AI (DeepSeek)، دسته‌ای؛ فقط حل‌نشده‌ها به مسیرِ رایگان می‌روند
    final byLang = <String, List<_Job>>{};
    for (final j in jobs) {
      byLang.putIfAbsent(j.lang, () => []).add(j);
    }
    final rest = <_Job>[];
    for (final e in byLang.entries) {
      final list = e.value;
      var done = <int>{};
      try {
        final res = await StoryAiFirst.run(
          freeOnly: widget.freeAiOnly,
          svc: svc,
          base: ai.baseUrl,
          from: widget.langCode,
          to: e.key,
          paras: [for (final j in list) j.src],
          accept: (s, o) => looksLikelyMistranslated(s, o, e.key,
                  sourceLang: widget.langCode)
              ? ''
              : o.trim(),
          onResult: (i, t) {
            buf.add(MapEntry(list[i], t));
            flushT ??= Timer(const Duration(milliseconds: 250), flush);
          },
          cancelled: () => !mounted,
        );
        done = res.resolved;
      } catch (_) {}
      if (!mounted) return;
      for (var i = 0; i < list.length; i++) {
        if (!done.contains(i)) rest.add(list[i]);
      }
    }
    jobs = rest;

    var next = 0;
    Future<void> worker() async {
      while (mounted) {
        final i = next++;
        if (i >= jobs.length) return;
        final j = jobs[i];
        var r = '';
        try {
          // پشتیبان: AI جواب نداد → کش ← ML Kit ← مترجم‌های رایگان
          r = (await svc.translate(
            text: j.src,
            targetLang: j.lang,
            sourceLang: widget.langCode,
          ))
              .trim();
        } catch (_) {}
        if (!mounted) return;
        buf.add(MapEntry(j, r));
        flushT ??= Timer(const Duration(milliseconds: 250), flush);
      }
    }

    try {
      await Future.wait([worker(), worker(), worker()]);
    } finally {
      flush();
      flushT?.cancel();
    }
  }

  static const Set<String> _noSpaceLangs = {'zh', 'ja'};

  /// اتصالِ ترجمه‌ی جمله‌ها و پاراگراف‌ها به هم (باید داخلِ setState صدا زده شود):
  ///  • اگر [src] یک جمله است و همه‌ی جمله‌های آن پاراگراف ترجمه دارند → ترجمه‌ی پاراگراف
  ///    از کنارِ هم گذاشتنِ ترجمه‌ی جمله‌ها ساخته می‌شود (و روی گوشی کش می‌شود)
  ///  • اگر [src] یک پاراگراف است و تعدادِ جمله‌های ترجمه با مبدأ برابر است → ترجمه‌ی
  ///    هر جمله از روی آن پر می‌شود (و کش می‌شود)
  /// [overwrite] = true (↻ کاربر): جایگزینِ ترجمه‌ی قبلیِ حالتِ دیگر؛ false: فقط جای خالی را پر می‌کند.
  /// خروجی: پاراگراف‌هایی که (فقط در حالتِ overwrite) تغییر کرده‌اند تا در داستان ذخیره شوند.
  List<_ParaUpdate> _linkUnits(String lang, String src, String tr,
      {required bool overwrite}) {
    final updates = <_ParaUpdate>[];
    final svc = ref.read(translationServiceProvider);
    final paras = _structure();
    for (var pi = 0; pi < paras.length; pi++) {
      final p = paras[pi];
      if (p.sents.length < 2) continue;

      if (p.sents.contains(src)) {
        // جمله → پاراگراف
        final parts = <String>[];
        var complete = true;
        for (final s in p.sents) {
          final t = _tr[_k(lang, s)]?.trim() ?? '';
          if (t.isEmpty) {
            complete = false;
            break;
          }
          parts.add(t);
        }
        if (!complete) continue;
        final pk = _k(lang, p.text);
        if (!overwrite && _tr.containsKey(pk)) continue;
        final joined = parts.join(_noSpaceLangs.contains(lang) ? '' : ' ');
        _tr[pk] = joined;
        _failed.remove(pk);
        unawaited(svc.cachePut(p.text, widget.langCode, lang, joined));
        if (overwrite) updates.add(_ParaUpdate(lang, pi, joined));
      }
    }
    return updates;
  }

  Future<void> _retry(String lang, String src, {int? paraIdx}) async {
    final key = _k(lang, src);
    if (_retrying.contains(key)) return;
    setState(() => _retrying.add(key));
    final before = _tr[key]?.trim();
    try {
      final r = (await ref.read(translationServiceProvider).retranslate(
                text: src,
                targetLang: lang,
                sourceLang: widget.langCode,
                aiSettings: ref.read(aiSettingsProvider),
                previous: before,
                keepPrevious: true,
                freeOnly: widget.freeAiOnly,
              ))
          .trim();
      if (!mounted) return;
      if (before != null && before.isNotEmpty && r == before) {
        // 🗂️ ترجمه همان قبلی ماند (تأیید / سقفِ روزانه / نتیجه‌ی جدید «گزینه‌ی دوم» شد)
        setState(() => _failed.remove(key));
      } else if (r.isNotEmpty && r != src.trim()) {
        var linked = const <_ParaUpdate>[];
        setState(() {
          _tr[key] = r;
          _failed.remove(key);
          // ↻ در یک حالت = اصلاحِ دستیِ کاربر → در حالتِ دیگر هم همین ترجمه جایگزین می‌شود
          linked = _linkUnits(lang, src, r, overwrite: true);
        });
        if (paraIdx != null) {
          widget.onParagraphRetranslated?.call(lang, paraIdx, r);
        }
        // پاراگرافِ ساخته‌شده از جمله‌ها هم در داستان ذخیره می‌شود
        for (final u in linked) {
          if (u.pi == paraIdx && u.lang == lang) continue;
          widget.onParagraphRetranslated?.call(u.lang, u.pi, u.text);
        }
        // 🔒 ↻ فقط روی گوشیِ خودِ کاربر قفل می‌شود (خودِ retranslate این کار را می‌کند)؛
        // به سرور فقط اگر AI تأیید کرده باشد و آن هم فقط به‌عنوان پیشنهاد (داخلِ سرویس).
      } else if (!_tr.containsKey(key)) {
        setState(() => _failed.add(key));
      }
    } catch (_) {
      if (mounted && !_tr.containsKey(key)) setState(() => _failed.add(key));
    } finally {
      if (mounted) setState(() => _retrying.remove(key));
    }
  }

  /// 🗂️ کاربر «گزینه‌ی دوم» را برگزید → همان کاری که ↻ با ترجمه‌ی جدید می‌کرد.
  Future<void> _chooseAlt(String lang, String src, {int? paraIdx}) async {
    final key = _k(lang, src);
    final v = (await ref
            .read(translationServiceProvider)
            .chooseAlternative(src, widget.langCode, lang))
        ?.trim();
    if (!mounted || v == null || v.isEmpty) return;
    var linked = const <_ParaUpdate>[];
    setState(() {
      _tr[key] = v;
      _failed.remove(key);
      linked = _linkUnits(lang, src, v, overwrite: true);
    });
    if (paraIdx != null) {
      widget.onParagraphRetranslated?.call(lang, paraIdx, v);
    }
    for (final u in linked) {
      if (u.pi == paraIdx && u.lang == lang) continue;
      widget.onParagraphRetranslated?.call(u.lang, u.pi, u.text);
    }
  }

  void _setMode(int m) {
    if (m == _mode) return;
    setState(() => _mode = m);
    try {
      ref.read(sharedPrefsProvider).setInt(_kModeKey, m);
    } catch (_) {}
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensure());
  }

  // ───────────── ویرایش / یادداشت / جستجو ─────────────
  void _toggleEdit() {
    setState(() {
      if (_editing) {
        _editing = false;
      } else {
        _editCtrl.text = widget.fullText ?? widget.text;
        _editing = true;
      }
    });
  }

  void _applyEdit() {
    final t = _editCtrl.text.trim();
    if (t.isEmpty) return;
    setState(() => _editing = false);
    widget.onTextEdited?.call(t);
  }

  void _onNotes(String v) {
    _notesTimer?.cancel();
    _notesTimer = Timer(const Duration(milliseconds: 600), () {
      widget.onNotesChanged?.call(v);
    });
  }

  List<_Hit> _hits(List<_P> paras) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final out = <_Hit>[];
    for (var pi = 0; pi < paras.length; pi++) {
      final p = paras[pi];
      for (var si = 0; si < p.sents.length; si++) {
        final s = p.sents[si];
        var hit = s.toLowerCase().contains(q);
        if (!hit) {
          for (final lang in _langs) {
            final t = _tr[_k(lang, s)];
            if (t != null && t.toLowerCase().contains(q)) {
              hit = true;
              break;
            }
          }
        }
        if (hit) out.add(_Hit(pi, p.firstGi + si, s));
        if (out.length >= 30) return out;
      }
    }
    return out;
  }

  void _jumpTo(_Hit h) {
    FocusScope.of(context).unfocus();
    setState(() => _flashGi = h.gi);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _flashGi = -1);
    });
    _scrollToPara(h.pi, 0.2);
  }

  /// آیتم‌های پلیر: جمله‌به‌جمله (حالتِ ۲) یا پاراگراف‌به‌پاراگراف (حالتِ ۰ و ۱)
  /// — همان شناسه‌هایی که ردیف‌ها برای هایلایت/اسکرول استفاده می‌کنند.
  List<SyncItem> _syncItems() {
    final out = <SyncItem>[];
    final paras = _structure();
    for (var pi = 0; pi < paras.length; pi++) {
      final p = paras[pi];
      if (_mode == 2) {
        for (var si = 0; si < p.sents.length; si++) {
          out.add(SyncItem('${widget.storyId}-s${p.firstGi + si}', p.sents[si]));
        }
      } else {
        out.add(SyncItem('${widget.storyId}-p$pi', p.text));
      }
    }
    return out;
  }

  void _revealAudioLine() {
    final a = widget.audio;
    if (!mounted || a == null || !a.hasAudio) return;
    final paras = _structure();
    for (var i = 0; i < paras.length; i++) {
      if (a.activeIndex < paras[i].firstGi + paras[i].sents.length) {
        _scrollToPara(i, 0.25);
        return;
      }
    }
  }

  // ───────────── ساخت ─────────────
  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
    // ref.watch فقط همین‌جا (داخلِ build) — نه داخلِ builderِ فرزند
    final tp = ref.watch(textPrefsProvider);
    // 🎭 هدرِ زبان عوض شد → صدای مرد/زنِ زبان‌های تازه دوباره پیدا شود
    if (widget.dialogue) {
      ref.listen(languageSelectionProvider,
          (_, __) => unawaited(_dv?.load() ?? Future<void>.value()));
    }
    // لمسِ طولانیِ دکمه‌ی پخش (صدای اپلودی): به پاراگرافِ در حال خواندن برو
    ref.listen<int>(revealActiveTickProvider, (prev, next) {
      if (prev != next) _revealAudioLine();
    });
    if (audio == null) return _card(context, tp, null);
    // با هر تغییرِ خطِ فعالِ صدا، هایلایت و اسکرول به‌روز می‌شود
    return ListenableBuilder(
      listenable: audio,
      builder: (ctx, _) => _card(ctx, tp, audio.hasAudio ? audio : null),
    );
  }

  Widget _card(
      BuildContext context, TargetTextPrefs tp, StoryAudioController? audio) {
    final c = context.appColors;
    final paras = _structure();
    final hits = _hits(paras);
    final q = _searchCtrl.text.trim();

    // اسکرولِ خودکار به پاراگرافِ جمله‌ی فعالِ صدا
    if (audio != null && _lastActive != audio.activeIndex) {
      final was = _lastActive;
      _lastActive = audio.activeIndex;
      if (was != null) {
        var pi = -1;
        for (var i = 0; i < paras.length; i++) {
          if (audio.activeIndex < paras[i].firstGi + paras[i].sents.length) {
            pi = i;
            break;
          }
        }
        if (pi >= 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _scrollToPara(pi, 0.25);
          });
        }
      }
    }

    final hasEdit = widget.onTextEdited != null;
    final hasSave = widget.onSave != null || widget.saved;

    final sig = '${widget.storyId}|${widget.text.hashCode}|$_mode|'
        '${widget.langCode}|$_editing';
    if (sig != _scopeSig) {
      _scopeSig = sig;
      _scopeRev = Object();
    }

    return SyncPlayScope(
      revision: _scopeRev,
      originExtra: {
        'storyId': widget.storyId,
        'paras': widget.text.split('\n\n').length,
      },
      mode: TrackMode.lines,
      mainCode: widget.langCode,
      voiceForItem: widget.dialogue
          ? (id) => _dialogueVoice(id, widget.langCode)
          : null,
      voiceForTrans: widget.dialogue ? _dialogueVoice : null,
      itemsBuilder: () => _editing ? const <SyncItem>[] : _syncItems(),
      child: Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: c.cardBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── سرتیتر: عنوان | ✏️ | 🔖 ──
            // (این پنل همیشه RTL است؛ پس اولین فرزند = راست‌ترین)
            Row(
              children: [
                if (hasEdit)
                  _HeadIcon(
                    icon: _editing ? Icons.close : Icons.edit_outlined,
                    color: _editing ? c.rose : c.teal,
                    tooltip: _editing
                        ? context.l10n.reader_cancel_editing
                        : context.l10n.reader_edit_text,
                    onTap: _toggleEdit,
                  ),
                if (hasSave)
                  _HeadIcon(
                    icon: widget.saved ? Icons.bookmark_added : Icons.bookmark_border,
                    color: widget.saved ? c.teal : c.gold,
                    tooltip:
                        widget.saved
                            ? context.l10n.grammar_saved
                            : context.l10n.reader_save_story,
                    onTap: widget.saved ? null : widget.onSave,
                  ),
                if (hasEdit || hasSave) const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: autoDir(widget.title),
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!_editing) ...[
              // ── جستجو ──
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: c.cardBorder),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(color: c.ink, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: context.l10n.reader_search_placeholder,
                          hintStyle: TextStyle(
                              color: c.inkSoft.withOpacity(0.6), fontSize: 13),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (q.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(_searchCtrl.clear),
                        child: Icon(Icons.close, size: 16, color: c.inkSoft),
                      )
                    else
                      Icon(Icons.search, size: 18, color: c.inkSoft),
                  ],
                ),
              ),
              if (q.isNotEmpty) ...[
                const SizedBox(height: 6),
                if (hits.isEmpty)
                  Text(context.l10n.reader_nothing_found,
                      style: TextStyle(color: c.inkSoft, fontSize: 12))
                else ...[
                  Text(context.l10n.reader_n_results('${hits.length}'),
                      style: TextStyle(color: c.inkSoft, fontSize: 11)),
                  for (final h in hits)
                    GestureDetector(
                      onTap: () => _jumpTo(h),
                      child: Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.paper,
                          border: Border.all(color: c.cardBorder),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          bidiIsolate(h.text),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: autoDir(h.text),
                          style: TextStyle(color: c.ink, fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ],
              const SizedBox(height: 12),

              // ── نمایشِ ترجمه ──
              // زبانِ رابطِ چپ‌به‌راست (انگلیسی/آلمانی/…) ← عنوان و دکمه‌ها چپ‌چین؛ فارسی/عربی ← راست‌چین.
              // سه دکمه همیشه در «یک» ردیف (اگر جا نشد کوچک می‌شوند).
              Builder(builder: (ctx) {
                final dir = uiContentDirection(ctx);
                final left = dir == TextDirection.ltr;
                return Directionality(
                  textDirection: dir,
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ctx.l10n.reader_translation_display,
                        textDirection: dir,
                        style: TextStyle(color: c.inkSoft, fontSize: 13)),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: dir,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment:
                            left ? Alignment.centerLeft : Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final m in [
                              [2, stTr(ctx, 'modeSentence')],
                              [1, stTr(ctx, 'modeParagraph')],
                              [0, stTr(ctx, 'modeNone')],
                            ]) ...[
                              HopeChoiceChip(
                                label: m[1] as String,
                                active: _mode == m[0],
                                activeBorder: c.teal,
                                activeFill: c.teal,
                                activeText: Colors.white,
                                onTap: () => _setMode(m[0] as int),
                              ),
                              if (m[0] != 0) const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  ),
                );
              }),
              if (widget.enablePractice) ...[
                const SizedBox(height: 12),
                StoryVoicePractice(
                  key: ValueKey('practice-${widget.storyId}'),
                  storyId: widget.storyId,
                  title: widget.title,
                  text: widget.text,
                  langCode: widget.langCode,
                  level: widget.level,
                  dialogue: widget.dialogue,
                  splitSentences: widget.splitSentences,
                  onLevelUp: widget.onLevelUp,
                  readerTr: _practiceTr,
                ),
              ],
              if (widget.audioBar != null) ...[
                const SizedBox(height: 12),
                widget.audioBar!,
              ],
              const SizedBox(height: 12),
              ..._body(c, tp, paras, audio),
            ] else
              _editBox(c),

            if (widget.onNotesChanged != null && !_editing) ..._notes(c),
          ],
        ),
      ),
    ),
    );
  }

  Widget _editBox(AppThemeColorsExt c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.reader_edit_hint,
          style: TextStyle(color: c.inkSoft, fontSize: 12),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _editCtrl,
          minLines: 8,
          maxLines: 16,
          textDirection: autoDir(_editCtrl.text),
          style: TextStyle(color: c.ink, fontSize: 13, height: 1.7),
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: c.cardBorder),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _applyEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(context.l10n.reader_apply_edit,
                      style: TextStyle(
                          color: c.headerTo,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _toggleEdit,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                decoration: BoxDecoration(
                  border: Border.all(color: c.cardBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(context.l10n.cancel_button,
                    style: TextStyle(color: c.ink, fontSize: 13)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _notes(AppThemeColorsExt c) => [
        const SizedBox(height: 14),
        Divider(color: c.cardBorder, height: 1),
        const SizedBox(height: 12),
        Text(context.l10n.reader_notes_title,
            style: TextStyle(
                color: c.ink, fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          controller: _notesCtrl,
          onChanged: _onNotes,
          minLines: 4,
          maxLines: 12,
          textDirection: autoDir(_notesCtrl.text),
          style: TextStyle(color: c.ink, fontSize: 13, height: 1.7),
          decoration: InputDecoration(
            hintText: context.l10n.reader_notes_placeholder,
            hintStyle:
                TextStyle(color: c.inkSoft.withOpacity(0.6), fontSize: 13),
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: c.cardBorder),
            ),
          ),
        ),
      ];

  // ───────────── بدنه ─────────────
  List<Widget> _body(
      AppThemeColorsExt c, TargetTextPrefs tp, List<_P> paras, StoryAudioController? audio) {
    final boldText =
        tp.bold == TargetBoldMode.both || tp.bold == TargetBoldMode.text;
    final out = <Widget>[];
    final total =
        paras.isEmpty ? 0 : paras.last.firstGi + paras.last.sents.length;
    _hasMore = total > _shownSents;
    for (var pi = 0; pi < paras.length; pi++) {
      final p = paras[pi];
      if (p.firstGi >= _shownSents) break;
      final key = _pk.putIfAbsent(pi, () => GlobalKey());
      final rows = <Widget>[];

      if (_mode == 2) {
        // زبان‌هایی که ترجمه‌ی ذخیره‌شده‌ی پاراگراف دارند (و جمله‌به‌جمله تقسیم نمی‌شوند)
        final poLangs = <String>{
          if (p.sents.length > 1)
            for (final l in _langs)
              if (_paraOnly.contains(_k(l, p.text)) &&
                  _tr.containsKey(_k(l, p.text)))
                l,
        };
        for (var si = 0; si < p.sents.length; si++) {
          final gi = p.firstGi + si;
          if (gi >= _shownSents) break;
          rows.add(_unit(
            c, tp,
            skipLangs: poLangs,
            paraTrSrc: si == p.sents.length - 1 ? p.text : null,
            paraTrIdx: pi,
            src: p.sents[si],
            id: '${widget.storyId}-s$gi',
            active: (audio != null && audio.activeIndex == gi) ||
                _flashGi == gi,
            seekTo: gi,
            audio: audio,
            boldText: boldText,
            showTr: true,
            paraIdx: null,
          ));
        }
      } else {
        final last = p.firstGi + p.sents.length;
        final act = (audio != null &&
                audio.activeIndex >= p.firstGi &&
                audio.activeIndex < last) ||
            (_flashGi >= p.firstGi && _flashGi < last);
        rows.add(_unit(
          c, tp,
          src: p.text,
          id: '${widget.storyId}-p$pi',
          active: act,
          seekTo: p.firstGi,
          audio: audio,
          boldText: boldText,
          showTr: _mode == 1,
          paraIdx: pi,
        ));
      }

      // ⚡ هر پاراگراف لایه‌ی جدا دارد؛ هایلایت/انیمیشنِ یک خط کلِ داستان را دوباره نمی‌کشد
      out.add(RepaintBoundary(
        child: Padding(
          key: key,
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          ),
        ),
      ));
    }
    if (_hasMore) {
      _queueGrow();
      // آیکونِ ثابت (نه چرخنده) تا وقتی کاربر آن‌جا نیست فریمِ بی‌جهت کشیده نشود
      out.add(Padding(
        key: _moreKey,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Icon(Icons.more_horiz, size: 20, color: c.inkSoft),
      ));
    }
    return out;
  }

  /// فاصله‌های تکراری/ناخواسته‌ی متنِ PDF (چند فاصله‌ی پشت‌سرهم، فاصله‌ی NBSP، فاصله‌ی ته/اول خط)
  /// را یکی می‌کند تا justify فاصله‌ی اضافه بین کلمه‌ها نسازد. فقط برای نمایش.
  static String _tidy(String t) => t
      .replaceAll(RegExp(r'[ \t\u00A0\u2000-\u200A\u202F]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .trim();

  /// یک جمله (یا پاراگراف) + ترجمه‌هایش
  Widget _unit(
    AppThemeColorsExt c,
    TargetTextPrefs tp, {
    required String src,
    required String id,
    required bool active,
    required int seekTo,
    required StoryAudioController? audio,
    required bool boldText,
    required bool showTr,
    required int? paraIdx,
    Set<String> skipLangs = const {},
    String? paraTrSrc,
    int? paraTrIdx,
  }) {
    final dir = autoDir(src);
    final rtl = dir == TextDirection.rtl;
    final shownText = _tidy(src);
    // 🅱️ متنِ پیست‌شده: فقط همان جاهایی بولد که در متنِ اصلی بولد بود
    final fmt = PasteFormat.ranges(shownText);
    List<SelectableRun>? pasteRuns;
    if (fmt != null && fmt.isNotEmpty) {
      pasteRuns = [];
      var at = 0;
      for (final r in fmt) {
        if (r[0] < at || r[1] > shownText.length) continue;
        if (r[0] > at) {
          pasteRuns.add(SelectableRun(shownText.substring(at, r[0])));
        }
        pasteRuns.add(SelectableRun(shownText.substring(r[0], r[1]),
            const TextStyle(fontWeight: FontWeight.w800)));
        at = r[1];
      }
      if (at < shownText.length) {
        pasteRuns.add(SelectableRun(shownText.substring(at)));
      }
    }
    return SyncAnchor(
      code: widget.langCode,
      id: id,
      child: Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: active ? c.gold.withOpacity(0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableSyncText(
                    code: widget.langCode,
                    id: id,
                    text: shownText,
                    sentence: shownText,
                    // ⛔ بولدِ خودکارِ لغت‌های داستان برداشته شد
                    runs: pasteRuns,
                    style: TextStyle(
                      color: c.ink,
                      fontSize: 15 * tp.scaleFactor,
                      height: 1.9,
                      fontWeight: fmt == null && boldText
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                    textDirection: dir,
                    textAlign: TextAlign.justify,
                  ),
                ),
              ),
              if (audio != null)
                InkWell(
                  onTap: () => audio.setActiveLine(seekTo),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.my_location, size: 16, color: c.teal),
                  ),
                ),
              NeuralPathButton(
                onTap: () => showNeuralPath(
                  context,
                  word: src,
                  langCode: widget.langCode,
                ),
              ),
              SyncSpeakButton(
                code: widget.langCode,
                id: id,
                text: src,
                color: c.gold,
                size: 20,
                padding: const EdgeInsets.all(4),
              ),
            ],
          ),
          RomanLine(langCode: widget.langCode, text: shownText, leftInset: 0),
          if (showTr)
            for (final lang in _langs)
              if (!skipLangs.contains(lang))
                _trRow(c, tp, lang, src, id, paraIdx)
              else if (paraTrSrc != null)
                _trRow(c, tp, lang, paraTrSrc, id, paraTrIdx),
        ],
      ),
    ),
    );
  }

  Widget _trRow(
      AppThemeColorsExt c, TargetTextPrefs tp, String lang, String src, String id, int? paraIdx) {
    final key = _k(lang, src);
    final t = _tr[key];
    if (t != null && t.isNotEmpty) noteTranslationShown(); // 🎓
    final eqRuns = t == null ? null : _eqRuns(lang, src, t);
    final failed = _failed.contains(key);
    final busy = _retrying.contains(key);
    final dir = dirFor(lang);
    final rtl = dir == TextDirection.rtl;
    final boldTr =
        tp.bold == TargetBoldMode.both || tp.bold == TargetBoldMode.translation;

    Widget tagBox({bool lifted = false}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: c.paperDark,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: c.cardBorder, width: 0.6),
            boxShadow: lifted
                ? [BoxShadow(color: Colors.black26, blurRadius: 6)]
                : null,
          ),
          child: Text(
            lang.toUpperCase(),
            style: TextStyle(
              color: c.gold,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        );

    final tag = widget.onReorderLangs == null
        ? Padding(padding: const EdgeInsets.only(top: 3), child: tagBox())
        : LongPressDraggable<String>(
            data: lang,
            feedback: Material(
              color: Colors.transparent,
              child: tagBox(lifted: true),
            ),
            childWhenDragging: Opacity(
              opacity: 0.3,
              child: Padding(
                  padding: const EdgeInsets.only(top: 3), child: tagBox()),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 3, 6, 6),
              child: tagBox(),
            ),
          );

    // 🗂️ ↻ ترجمه‌ی قبلی را نگه داشته و جدید «گزینه‌ی دوم» شده
    Widget? altRow;
    if (t != null) {
      final svc = ref.read(translationServiceProvider);
      final alt = svc.alternative(src, lang);
      if (alt != null && alt.trim() != t.trim()) {
        altRow = Padding(
          padding: const EdgeInsets.only(left: 36, right: 8),
          child: TranslationAltRow(
            alt: alt,
            textDirection: dir,
            onChoose: () => _chooseAlt(lang, src, paraIdx: paraIdx),
            onDismiss: () async {
              await svc.dismissAlternative(src, lang);
              if (mounted) setState(() {});
            },
          ),
        );
      }
    }

    // Builder: contextِ زیرِ SyncPlayScope لازم است (گزارشِ ترجمه به پلیر)
    return Builder(builder: (bctx) {
      if (t != null) syncReportTranslation(bctx, ref, lang, id, t);
      final row = SyncAnchor(
        code: lang,
        id: id,
        child: Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
      Row(
        textDirection: TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              textDirection: dir,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tag,
                const SizedBox(width: 10),
                Expanded(
                  child: t != null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SelectableSyncText(
                              code: lang,
                              id: id,
                              text: t,
                              sentence: t,
                              runs: eqRuns,
                              style: TextStyle(
                                color: _kTrColor,
                                fontSize: 15 * tp.scaleFactor,
                                height: 1.7,
                                fontWeight:
                                    boldTr ? FontWeight.w600 : FontWeight.w400,
                              ),
                              textDirection: dir,
                              textAlign: TextAlign.justify,
                            ),
                            RomanLine(langCode: lang, text: t, leftInset: 0),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            failed
                                ? context.l10n.reader_not_translated_retry
                                : context.l10n.grammar_translating,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              color: failed ? c.rose : c.inkSoft,
                              fontSize: 12,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          // از راست به چپ: 🔊 ← 🧬 ← رفرش
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              onTap: busy ? null : () => _retry(lang, src, paraIdx: paraIdx),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: busy
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 1.6, color: c.inkSoft),
                      )
                    : Icon(Icons.refresh,
                        size: 16, color: c.inkSoft.withOpacity(0.7)),
              ),
            ),
          ),
          if (t != null)
            NeuralPathButton(
              onTap: () => showNeuralPath(
                context,
                word: t,
                langCode: lang,
                baseText: src,
              ),
            ),
          if (t != null)
            SyncSpeakButton(
              code: lang,
              id: id,
              text: t,
              color: c.gold,
              size: 16,
              padding: const EdgeInsets.all(5),
            ),
        ],
      ),
          if (altRow != null) altRow,
        ],
      ),
        ),
      );
      if (widget.onReorderLangs == null) return row;
      return DragTarget<String>(
        onWillAcceptWithDetails: (d) => d.data != lang,
        onAcceptWithDetails: (d) => widget.onReorderLangs!(d.data, lang),
        builder: (context, cand, _) => DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: cand.isNotEmpty ? c.gold : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: row,
        ),
      );
    });
  }
}

class _HeadIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;
  const _HeadIcon({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}
