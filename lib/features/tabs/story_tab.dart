import '../../core/ai/cutoff_guard.dart';
import '../../core/analytics/ai_section.dart';
import '../../core/usage/pro_status.dart';
import '../shell/widgets/spotlight_tour.dart' show TourTarget, SpotlightTour;
import '../../core/usage/free_limit.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:dio/dio.dart';
import '../../core/auth/worker_auth.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// intl هم یک کلاسِ TextDirection (با LTR/RTL) دارد که با TextDirection فلاتر تداخل می‌کند
// و باعث خطای «Member not found: 'ltr'» در بیلدِ وب می‌شد.
import 'package:intl/intl.dart' hide TextDirection;

import '../../app.dart';
import '../../core/router/back_handlers.dart';
import '../../core/player_sync/playback_origin.dart';
import '../../l10n/app_localizations.dart';
import '../../core/widgets/level_chips.dart';
import '../../core/constants/app_languages.dart' show CalendarSystem;
import '../../core/constants/supported_languages.dart';
import '../../core/neural/neural_dates.dart';
import '../../core/providers/app_prefs_provider.dart';
import '../../core/providers/ai_settings_provider.dart';
import '../../core/providers/conversation_provider.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/reader_providers.dart';
import '../../core/models/language_selection.dart';
import '../../core/models/saved_word.dart';
import '../../core/models/text_prefs.dart';
import '../../core/community/community_api.dart';
import '../../core/native/native_bridge.dart';
import '../../core/providers/story_user_audio_provider.dart';
import '../story/video_player_audio.dart';
import '../story/video_transcript.dart';
import '../../core/providers/story_library_provider.dart';
import '../../core/providers/text_prefs_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/translate/translation_service.dart'
    show
        runWithConcurrencyLimit,
        kLastAiError,
        looksLikelyMistranslated,
        RetryFlag,
        ServerBusyException;
import '../../core/translate/ai_first_translator.dart' show AiFirstTranslator;
import '../../core/translate/story_ai_first.dart';
import '../../core/translate/reviewed_translate.dart'
    show isSuspiciousTranslation, reviewedTranslate;
import '../../core/web/reading_io_stub.dart'
    if (dart.library.html) '../../core/web/reading_io_web.dart';
import 'package:flutter/gestures.dart';
import '../../core/audio/story_audio_controller.dart';
import '../../core/book/book_disk.dart';
import '../../core/book/page_translate_engine.dart';
import '../../core/story/long_text_prep.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/web/ocr_block.dart';
import '../../core/widgets/feature_coach.dart';
import '../../core/widgets/feature_switch_cards.dart';
import '../story/story_i18n.dart';
import '../story/dialogue_detect.dart';
import '../../core/text/paste_format.dart';
import '../../core/text/rich_paste.dart';
import '../story/book_translate_bar.dart';
import '../story/page_translate_render.dart';
import '../story/pdf_combined_image.dart';
import '../story/pdf_fullscreen_viewer.dart';
import '../story/pdf_page_nav.dart';
import '../story/pdf_save_tools.dart';
import '../story/pdf_zoom_image.dart';
import '../story/story_page_images.dart';
import '../../core/storage/story_page_store.dart';
import '../story/srt_translator_tool.dart';
import '../story/story_audio_bar.dart';
import '../../core/topic_art/story_cover.dart';
import '../../core/constants/topic_images.dart';
import '../story/story_topic.dart';
import '../story/share_guard.dart';
import '../community/community_share_sheet.dart' show VideoShareButton;
import '../community/community_grammar_widgets.dart' show SavedCommunityGrammarList;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../story/story_topic_cards.dart';
import '../../core/utils/link_preview.dart';
import '../../core/utils/youtube_stats.dart';
import '../../core/providers/card_view_provider.dart';
import '../../core/widgets/card_view_toggle.dart';
import '../story/story_reader_panel.dart';
import '_hope_panel.dart';
import 'saved_tab.dart';

// ═══════════════════════════════════════════════════════════════════
// تب «داستان‌ساز» — هم‌شکل StoryBuilder.jsx در Hope
// عنوان، سوئیچ دوقسمتی (ساخت داستان / کتابخانه‌ی من)، کارت تنظیمات
// (زبان و سطح، نوع محتوا، طول)، کارت انتخاب لغت، دکمه‌ی «داستان بساز».
// ═══════════════════════════════════════════════════════════════════

class _Opt {
  final String key;
  final String label;
  final String prompt;
  const _Opt(this.key, this.label, this.prompt);
}

const List<_Opt> _kContentTypes = [
  _Opt('general', 'عمومی',
      'a relatable, slice-of-life short story. Focus on one simple everyday situation with a clear beginning, middle, and end. Keep the tone casual and realistic'),
  _Opt('news', 'خبری',
      'a professional news report about an entirely fictional event (invented people and places, no real names). Use an inverted pyramid structure and include one realistic quote from a witness. Keep the tone objective and journalistic'),
  _Opt('psychology', 'روان‌شناسی',
      'a character-driven story exploring a psychological theme (such as fear or self-understanding). Focus on the character\'s inner monologue and emotional arc, and show the mental struggle through their actions'),
  _Opt('children', 'کودکانه',
      "a gentle, innocent children's story, usually with an animal or toy as the main character. The conflict must be mild and resolved happily. Use simple sentences and a warm tone"),
  _Opt('funny', 'خنده‌دار',
      'a genuinely hilarious comedy that makes the reader laugh out loud. Start with a normal situation that escalates step by step into a funny chain reaction, where each mishap is the logical result of the previous one (the comedy comes from exaggeration of a believable situation, never from random or nonsensical events). Give the main character a ridiculous obsession or flaw, use snappy deadpan dialogue and one running gag that returns at the end, and finish with a surprising punchline twist. Show the humor through events and dialogue, never say that something is funny, no moral lesson, no cliches; keep the jokes understandable at the given level'),
  _Opt('mystery', 'رازآلود و ترسناک',
      'a genuinely terrifying horror story that gives the reader real chills. Open in a believable, ordinary place and time, then let dread creep in through concrete, specific wrong details (a sound that should not be there, something moved, a figure that is too still, a message from someone who cannot be there). Use sensory detail (cold air, creaking, whispers, the smell of damp, a heartbeat), isolation, a ticking sense of being watched or hunted, and a threat that gets closer scene by scene. Keep it one connected plot with a clear cause for the fear, building logically scene by scene, with the narrator frightened and vulnerable. Include at least one truly frightening moment, and end with a shocking, unsettling final twist or a chilling last line that leaves the reader uneasy. Do not make it cozy, funny, or reassuring, no happy ending, no explaining the scare away; the reader must feel scared, not just curious'),
  _Opt('crime', 'جنایی',
      'a suspenseful crime or mystery story. Focus on the investigation, the discovery of clues, and the solving of the case. Plant one fair clue early that pays off at the end, and give it a logical, satisfying ending. Avoid the cliche of a lineup of suspects'),
  _Opt('scientific', 'علمی',
      'a narrative popular-science explainer. A character meets a scientific concept through an everyday event. Explain the science accurately but simply, using analogies, without sounding like a textbook'),
  _Opt('conversational', 'مکالمه‌ای',
      'a REAL everyday spoken conversation between exactly two people (for example two friends, family members, coworkers, or a customer and a shop assistant) about an ordinary daily-life topic such as plans, food, work, a problem, a funny thing that happened, or shopping. It must sound like real people talking, NOT like a story: use natural spoken language, contractions, short turns (usually one or two short sentences), questions and answers, reactions (such as "Really?", "No way!", "Oh, I see"), a few natural fillers (well, you know, so, honestly), and normal everyday expressions and idioms suited to the level. People may interrupt, change the subject slightly, agree, disagree, joke, and ask for repetition. Give the two speakers a clear relationship and ONE clear topic or small goal that the whole conversation moves toward. Every turn must directly respond to what the previous speaker just said (answer their question, react to their news, build on their point), so the conversation stays connected and makes complete sense from start to finish. End naturally the way real chats end. Absolutely no narration, no descriptions, no "he said/she said" tags, no speaker labels, no names as labels (names may appear only inside the speech), no quotation marks, no scene-setting. Format: every paragraph is exactly one turn spoken by one person, and the two speakers strictly alternate (first, second, first, second, ...)'),
  _Opt('philosophical', 'فلسفی',
      'a thought-provoking philosophical reflection. Put a character in a situation that awakens a deep question about life, time, or reality, and end with an open question rather than a final answer'),
  _Opt('metaphysical', 'ماورایی',
      'a surreal, speculative story that bends the rules of reality (for example parallel universes or time loops). Introduce one single strange rule of reality and follow it consistently and logically through the whole story, with a clear character goal and plot; keep the reason behind it mysterious to create a sense of wonder, but never make the sentences random or disconnected'),
];

class _Len {
  final String key;
  final String label;
  final String paragraphs;
  final String hint;
  final int tokens;
  const _Len(this.key, this.label, this.paragraphs, this.hint, this.tokens);
}

const List<_Len> _kLengths = [
  _Len('short', 'کوتاه', '1-2',
      'about 150 words in total, roughly 4-6 sentences per paragraph', 700),
  _Len('medium', 'متوسط', '2-3',
      'about 300 words in total, roughly 5-8 sentences per paragraph', 1100),
  _Len('long', 'بلند', '4-6',
      'about 550 words in total, roughly 6-10 sentences per paragraph', 1800),
];

/// راهنمای کوتاهِ هر سطحِ CEFR (برای کنترلِ دقیقِ سطح با کمترین توکن)
const Map<String, String> _kLevelHints = {
  'A1': 'very short simple sentences of at most 8 words, mostly present tense, only the most common everyday words',
  'A2': 'short simple sentences of at most 12 words, simple past/present/future, everyday vocabulary',
  'B1': 'clear sentences of up to about 18 words, common tenses, simple linking words, mostly everyday vocabulary',
  'B2': 'varied sentence structures, natural phrasing, a wider vocabulary and some complex clauses',
  'C1': 'sophisticated vocabulary, complex sentences, nuance and idiom, as for an educated reader',
  'C2': 'near-native fluency: rich, precise vocabulary, subtle style, idioms and any sentence structure',
};


String _enName(String code) {
  for (final l in kSupportedLanguages) {
    if (l.code == code) return l.enLabel;
  }
  return code;
}

String _contentLabel(AppLocalizations L, String key) {
  switch (key) {
    case 'reading': return L.story_content_reading;
    case 'news': return L.story_content_news;
    case 'psychology': return L.story_content_psychology;
    case 'children': return L.story_content_children;
    case 'funny': return L.story_content_funny;
    case 'mystery': return L.story_content_mystery;
    case 'crime': return L.story_content_crime;
    case 'scientific': return L.story_content_scientific;
    case 'conversational': return L.story_content_conversational;
    case 'philosophical': return L.story_content_philosophical;
    case 'metaphysical': return L.story_content_metaphysical;
    default: return L.story_content_general;
  }
}

String _lengthLabel(AppLocalizations L, String key) {
  switch (key) {
    case 'long': return L.story_length_long;
    case 'medium': return L.story_length_medium;
    default: return L.story_length_short;
  }
}

String _stripThink(String t) => t
    .replaceAll(RegExp(r'<think>[\s\S]*?</think>', caseSensitive: false), '')
    .replaceAll(RegExp(r'<think>[\s\S]*$', caseSensitive: false), '')
    .trim();


// ───────────── کمکی‌های وارد کردنِ متن برای خوانش (پورتِ ساده‌ی Hope) ─────────────
const int _kSentencesPerParagraph = 5;
const int _kMaxImportSentences = 60000; // ≈ یک کتابِ بزرگ؛ پردازش در isolate انجام می‌شود
const int _kLongTextChars = 30000; // متن‌های بلندتر از این در isolate آماده می‌شوند
const int _kMaxWordsPerSentence = 40;

List<String> _splitSentences(String text) => splitSentencesText(text);

/// 🏷 جداکردنِ اسمِ داستان از متنِ پیست‌شده → (عنوان، بقیه‌ی متن).
/// عنوان یا خطِ «عنوان: …» / «Title: …» است، یا خطِ اولِ کوتاهی که شکلِ تیتر دارد.
/// اگر عنوانی پیدا نشد یا بعد از آن متنی نماند: ('', متنِ اصلی).
(String, String) splitPastedTitle(String raw) {
  final lines = raw.split(RegExp(r'\r\n|\r|\n|\u2028|\u2029'));
  var i = 0;
  while (i < lines.length && lines[i].trim().isEmpty) {
    i++;
  }
  if (i >= lines.length) return ('', raw);
  final rest = lines.sublist(i + 1).join('\n').trim();
  if (rest.isEmpty) return ('', raw);
  final m = RegExp(
          r'^\s*(?:عنوان|العنوان|title|titel|titre|título|titulo)\s*[:：]\s*(.+?)\s*$',
          caseSensitive: false)
      .firstMatch(lines[i]);
  var t = m != null
      ? m.group(1)!
      : (_looksLikeHeading(lines, i) && parseLabeledDialogue(raw) == null
          ? lines[i]
          : '');
  t = t
      .replaceAll(RegExp(r'[*#_]+'), '')
      .trim()
      .replaceAll(RegExp('^["“”«»\'‘’]+|["“”«»\'‘’]+\$'), '')
      .trim();
  if (t.isEmpty) return ('', raw);
  if (t.length > 120) t = t.substring(0, 120).trim();
  return (t, rest);
}

/// خطِ [i] تیتر است؟ کوتاه، بدونِ نقطه‌ی پایانِ جمله، و جدا از متنِ بعدش
/// (خطِ خالی، یا طولِ خیلی متفاوت؛ تا خطِ شکسته‌ی PDF عنوان حساب نشود).
bool _looksLikeHeading(List<String> lines, int i) {
  var line = lines[i].trim();
  // تیترِ مارک‌داون
  if (RegExp(r'^#{1,6}\s+\S').hasMatch(line)) return true;
  line = line.replaceAll('*', '').trim();
  if (line.length > 100 || line.split(RegExp(r'\s+')).length > 14) return false;
  final endsLikeSentence = RegExp(r'[.!?؟。！？…,،;؛:：]["”»’)]*$');
  if (endsLikeSentence.hasMatch(line)) return false;
  var j = i + 1;
  while (j < lines.length && lines[j].trim().isEmpty) {
    j++;
  }
  if (j >= lines.length) return false;
  final next = lines[j].replaceAll('*', '').trim();
  if (RegExp(r'^[a-z]').hasMatch(next)) return false; // ادامه‌ی همان جمله
  if (j > i + 1) return true; // بعدش خطِ خالی است
  return next.length > line.length * 1.5 ||
      (next.length < line.length * 0.6 && !endsLikeSentence.hasMatch(next));
}

/// تشخیصِ سادته‌ی زبانِ متن از روی خطِ نوشتاری.
String _detectLang(String text, String fallback) =>
    detectTextLang(text, fallback);

/// حدسِ سطحِ CEFR از روی خودِ متن (همان فرمولِ detectTextCEFRLevel در Hope).
String _detectCefr(String text) => detectTextCefr(text);

String _decodeEntities(String s) => s
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final n = int.tryParse(m[1]!);
      return n == null ? '' : String.fromCharCode(n);
    });

/// متنِ اصلیِ یک صفحه‌ی وب (بدونِ منو/فوتر/اسکریپت).
String _extractMainBodyText(String html) {
  var h = html;
  for (final tag in [
    'script', 'style', 'noscript', 'nav', 'header', 'footer', 'aside',
    'form', 'svg', 'iframe'
  ]) {
    h = h.replaceAll(
        RegExp('<$tag[\\s\\S]*?</$tag>', caseSensitive: false), ' ');
  }
  h = h.replaceAll(RegExp(r'<!--[\s\S]*?-->'), ' ');
  for (final tag in ['article', 'main']) {
    final m = RegExp('<$tag[\\s\\S]*?</$tag>', caseSensitive: false)
        .firstMatch(h);
    if (m != null &&
        m.group(0)!.replaceAll(RegExp(r'<[^>]+>'), ' ').trim().length > 200) {
      h = m.group(0)!;
      break;
    }
  }
  final blocks = RegExp(r'<(p|h1|h2|h3|li)[^>]*>([\s\S]*?)</\1>',
          caseSensitive: false)
      .allMatches(h)
      .map((m) => _decodeEntities(m.group(2)!.replaceAll(RegExp(r'<[^>]+>'), ' '))
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim())
      .where((e) => e.length > 1)
      .toList();
  if (blocks.isNotEmpty) {
    return blocks
        .map((b) => RegExp(r'[.!?؟。！:]$').hasMatch(b) ? b : '$b.')
        .join(' ');
  }
  return _decodeEntities(h.replaceAll(RegExp(r'<[^>]+>'), ' '))
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class _Match {
  final String word;
  final bool saved;
  const _Match(this.word, this.saved);
}

class StoryTab extends ConsumerStatefulWidget {
  const StoryTab({super.key});

  @override
  ConsumerState<StoryTab> createState() => _StoryTabState();
}

class _StoryTabState extends ConsumerState<StoryTab> {
  bool _showLibrary = false;
  bool _showSaved = false;
  bool _showImport = false; // زیرتبِ «ایمپورت و خواندن» (PDF / عکس / لینک / متن / SRT)

  String _storyLang = 'en';
  bool _langTouched = false;
  String _level = 'B1';
  String _contentType = 'general';
  String _length = 'medium';

  final List<String> _words = [];
  final _custom = TextEditingController();
  final _query = TextEditingController();
  // زومِ مشترکِ عکسِ اصلی و ترجمه‌ی PDF
  final TransformationController _pdfZoom = TransformationController();
  final TransformationController _pdfZoomT = TransformationController(); // زومِ مستقلِ عکسِ ترجمه
  bool _translating = false;
  String _note = '';
  // 🔄 ↻ کنارِ نوتِ «ترجمه‌ی لغتِ واردشده» (ترجمه‌ی تازه‌ی AI؛ سقفِ روزانه و رای‌گیریِ ۳ نفره)
  String _noteRaw = '';
  String _noteWord = '';
  String _noteLang = '';
  bool _noteSaved = false;
  bool _noteBusy = false;

  bool _generating = false;
  String _error = '';
  SavedStory? _result;

  // زبان‌های ترجمه‌ی همزمانِ داستان
  bool _storyTranslating = false;

  // وارد کردنِ لینک / متن برای خوانش
  bool _showLink = false;
  bool _showPaste = false;
  bool _linkBusy = false;
  String _importError = '';
  // متنِ واردشده برای خوانش (تدریجی ترجمه می‌شه؛ کپی/پیست و لینک خودکار ذخیره می‌شن)
  static const int _kParaPage = 15;
  SavedStory? _reading;
  int _visibleParas = _kParaPage;
  final Map<String, List<String>> _readTrans = {};
  bool _readTranslating = false;
  // 🧠 متنِ واردشده از «کپی‌پیست/لینک» → ترجمه‌ی اولِ AI (دسته‌ای + کش)؛ PDF/عکس مثل قبل
  bool _readAiFirst = false;
  bool _readSaved = false;
  String _readNotes = '';

  bool _pdfReadBusy = false;
  bool _imgReadBusy = false;
  String _importProgress = '';

  // نمایشگرِ PDF با عکسِ اصلی + ترجمه (موتورِ ترجمه‌ی صفحه‌ها)
  bool _pdfViewBusy = false;
  PdfDocHandle? _pdfDoc;
  String _pdfTitle = '';
  String _pdfDocKey = '';
  int _pdfIndex = 0;
  bool _pdfPageBusy = false;
  bool _pdfShowOrig = false;
  // فقط چند صفحه‌ی اطرافِ صفحه‌ی فعلی در حافظه می‌مانند (بقیه حذف می‌شوند)
  final Map<int, Uint8List> _pdfImages = {};
  static const int _kPdfKeepImages = 6;
  final Map<int, String> _pdfTexts = {};
  final Map<int, String> _pdfTrans = {};
  String? _pdfViewLang; // زبانی که کاربر برای دیدنِ عکسِ ترجمه‌شده انتخاب کرده
  // حالتِ نمایشِ صفحه: both = اصلی بالا + ترجمه پایین، orig = فقط اصلی، trans = فقط ترجمه
  String _pdfMode = 'both';
  bool _pdfSaving = false;
  PdfDocHandle? _pdfStorySavedDoc; // PDFی که با دکمه‌ی 🔖 در داستان‌ساز ذخیره شده
  // موتورِ ترجمه‌ی صفحه‌ها: صف، کشِ دیسکی، تلاشِ دوباره، پیشرفتِ ماندگار
  PageTranslateEngine? _pdfEngine;
  int _pdfEngineToken = 0;
  OcrSession? _pdfOcr;
  Uint8List? _pdfCurTrans; // عکسِ ترجمه‌شده‌ی صفحه‌ی فعلی
  int _pdfCurTransFor = -1;
  final BookDisk _bookDisk = createBookDisk();
  // کشِ ساده برای کارهای سنگینِ بازسازی‌شونده در هر build
  String? _parasSrc;
  List<String> _parasCache = const [];
  String? _sentSrc;
  List<String> _sentCache = const [];
  final _linkCtrl = TextEditingController();
  final _pasteCtrl = TextEditingController();
  String _pastePrev = '';

  /// مثلِ بخشِ گرامر: بعد از چسباندن، قالبِ کلیپ‌بورد (بولد/تیتر/خط‌ها) برگردانده می‌شود.
  Future<void> _onPasteChanged() async {
    final old = _pastePrev;
    final now = _pasteCtrl.text;
    _pastePrev = now;
    setState(() {});
    if (now.length - old.length < 20) return;
    final clip =
        (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (clip.length < 20 || old.contains(clip) || !now.contains(clip)) return;
    final md = await readClipboardAsMarkdown();
    if (!mounted || _pasteCtrl.text != now || md.isEmpty || md.trim() == clip) {
      return;
    }
    final end = now.indexOf(clip) + md.length;
    final next = now.replaceFirst(clip, md);
    _pastePrev = next;
    _pasteCtrl.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: end),
    );
  }

  // صوتِ آپلودیِ هر داستان (کلید = id داستان) + همگام‌سازیِ هایلایت با متن
  final Map<String, StoryAudioController> _audioCtrls = {};
  final Map<String, List<TapGestureRecognizer>> _tapRecs = {};
  final Map<String, int> _lastScrolled = {};
  final Map<String, List<GlobalKey>> _paraKeys = {};

  Set<String> _libLevels = <String>{}; // خالی = همه سطوح
  final _libSearch = TextEditingController();
  bool _libFavOnly = false;
  String? _libKind; // null = همه | video | story | text
  String? _openStoryId;
  // 🗂 کارتِ موضوعیِ بازشده (null = صفحه‌ی کارت‌ها)
  String? _libTopic;
  // منبعِ متنِ واردشده (pdf / photo / link / text)
  String _importSource = 'text';
  // کتابِ بلندِ کتابخانه: تعدادِ پاراگرافِ نمایان (برای جلوگیری از ساختنِ کلِ متن یک‌جا)
  static const int _kLibParaPage = 20;
  final Map<String, int> _libVisible = {};

  @override
  void initState() {
    super.initState();
    BackHandlers.add(_handleBack);
    // لمسِ طولانیِ دکمه‌ی پخش از تبِ دیگر: داستانِ در حال پخش را باز کن
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPlayRestore(ref.read(tabRestoreProvider));
    });
    unawaited(cleanOcrTemp());
    // 🎓 بارِ اولِ ورود به تب: تورِ معرفیِ داستان‌ساز
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SpotlightTour.startStory();
    });
    final d = ref.read(storyDraftProvider);
    if (d != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumeDraft(d);
      });
    } else {
      _seedFreeDefaults();
    }
  }

  /// 🎁 کاربر رایگان: ژانر (خنده‌دار) و چند لغتِ آماده از اول در صفحه هست؛
  /// با زدنِ «داستان بساز» همان لغات در داستان می‌آیند.
  static const Map<String, List<String>> _kFreeStarterWords = {
    'en': ['suitcase', 'neighbor', 'borrow', 'hilarious', 'surprise', 'lost'],
    'es': ['maleta', 'vecino', 'prestar', 'divertido', 'sorpresa', 'perdido'],
    'de': ['Koffer', 'Nachbar', 'leihen', 'lustig', 'Überraschung', 'verloren'],
  };

  void _seedFreeDefaults() {
    if (ProStatus.isPro || _words.isNotEmpty) return;
    final targets = ref.read(languageSelectionProvider).targets;
    final lang = (targets.isNotEmpty && _kFreeStarterWords.containsKey(targets.first))
        ? targets.first
        : 'en';
    _storyLang = lang;
    _langTouched = true;
    _contentType = 'funny';
    _words.addAll(_kFreeStarterWords[lang]!);
  }

  /// بازگرداندنِ داستانِ (ذخیره‌شده/ساخته‌شده) که پخش از آن شروع شده بود.
  void _applyPlayRestore(PlaybackOrigin? r) {
    if (r == null || r.route != '/story') return;
    final id = r.extra['storyId'];
    if (id is! String) return;
    ref.read(tabRestoreProvider.notifier).state = null;
    if (!mounted || _libGet(id) == null) return;
    final paras = r.extra['paras'];
    setState(() {
      _showLibrary = true;
      _showSaved = false;
      _showImport = false;
      _clearCreateView();
      _libLevels = <String>{};
      _libFavOnly = false;
      _libKind = null;
      _libSearch.clear();
      if (paras is int && paras > (_libVisible[id] ?? 0)) {
        _libVisible[id] = paras;
      }
      _openStoryId = id;
      _libTopic = storyCardKey(_libGet(id)!);
    });
    unawaited(_retryEmptyParas(id));
  }

  /// دکمه‌ی «بازگشت» گوشی: اول داستانِ بازشده/خوانده‌شده و زیرصفحه‌ی کتابخانه/ذخیره‌شده‌ها بسته می‌شوند.
  bool _handleBack() {
    if (!mounted) return false;
    if (_openStoryId != null) {
      setState(() => _openStoryId = null);
      return true;
    }
    if (_reading != null) {
      _readingClose();
      return true;
    }
    if (_showLibrary && _libTopic != null) {
      setState(() {
        _libTopic = null;
        _openStoryId = null;
      });
      return true;
    }
    if (_showLibrary || _showSaved || _showImport) {
      setState(() {
        _showLibrary = false;
        _showSaved = false;
        _showImport = false;
      });
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    BackHandlers.remove(_handleBack);
    _custom.dispose();
    _pdfZoom.dispose();
    _pdfZoomT.dispose();
    _query.dispose();
    _libSearch.dispose();
    _linkCtrl.dispose();
    _pasteCtrl.dispose();
    _disposePdfEngine();
    final ocrToClose = _pdfOcr;
    _pdfOcr = null;
    if (ocrToClose != null) unawaited(ocrToClose.close());
    _pdfDoc?.dispose();
    for (final l in _tapRecs.values) {
      for (final r in l) {
        r.dispose();
      }
    }
    for (final a in _audioCtrls.values) {
      a.dispose();
    }
    _video?.dispose();
    super.dispose();
  }

  void _consumeDraft(StoryDraft d) {
    setState(() {
      _showLibrary = false;
      _showSaved = false;
      _showImport = false;
      _storyLang = d.langCode;
      _langTouched = true;
      for (final w in d.words) {
        if (!_words.contains(w)) _words.add(w);
      }
    });
    ref.read(storyDraftProvider.notifier).state = null;
  }

  String _activeLang(List<String> targets) {
    if (_langTouched) return _storyLang;
    return targets.isNotEmpty ? targets.first : 'en';
  }

  // ───────────── افزودن لغت ─────────────
  Future<void> _addCustom(String lang) async {
    final raw = _custom.text.trim();
    if (raw.isEmpty || _translating) return;
    setState(() {
      _translating = true;
      _note = '';
      _noteRaw = '';
    });
    var word = raw;
    try {
      final svc = ref.read(translationServiceProvider);
      String norm(String x) => x
          .replaceAll(RegExp(r'[\s\u200c\u200f\u200e?؟!¡¿.,،;؛:"«»]+'), ' ')
          .trim()
          .toLowerCase();
      // حدسِ زبانِ مبدأ از روی رسم‌الخط (فارسی/عربی). «auto» گوگل برای جمله‌های
      // محاوره‌ای فارسی گاهی همان متن را برمی‌گرداند.
      final hasArabicScript = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
      final guessedSrc =
          (hasArabicScript && lang != 'ar' && lang != 'fa' && lang != 'ckb') ? 'fa' : 'auto';
      // ✅ فقط سرویس‌های ترجمه (آفلاین ML Kit + مترجم‌های آنلاین)؛ بدونِ بازبین/AI
      // (aiSettings عمداً null است تا هیچ مرحله‌ی AI اجرا نشود).
      var t = (await svc.translate(
        text: raw,
        targetLang: lang,
        sourceLang: guessedSrc,
      ))
          .trim();
      // ترجمه نشده (خروجی ≈ ورودی) → کش را دور بزن و دوباره با مترجم‌های آفلاین/آنلاین تلاش کن
      if (guessedSrc != lang && (t.isEmpty || norm(t) == norm(raw))) {
        try {
          final r = (await svc.retranslate(
            text: raw,
            targetLang: lang,
            sourceLang: guessedSrc == 'auto' ? 'en' : guessedSrc,
          ))
              .trim();
          if (r.isNotEmpty && norm(r) != norm(raw)) t = r;
        } catch (_) {}
      }
      if (t.isNotEmpty) word = t;
    } catch (_) {}
    if (!mounted) return;
    // لغت/جمله‌ی واردشده در «ذخیره برای داستان بعدی» هم ذخیره می‌شود
    final savedNotifier = ref.read(savedWordsProvider.notifier);
    var savedHere = false;
    if (!savedNotifier.isSaved(word, lang)) {
      savedHere = true;
      savedNotifier.toggleSave(SavedWord(
        word: word,
        langCode: lang,
        meaning: word != raw ? raw : '',
        savedAt: DateTime.now(),
      ));
    }
    setState(() {
      _translating = false;
      if (!_words.contains(word)) _words.add(word);
      _custom.clear();
      _note = word != raw ? '«$raw» ← «$word»' : '';
      _noteRaw = word != raw ? raw : '';
      _noteWord = word != raw ? word : '';
      _noteLang = lang;
      _noteSaved = savedHere;
    });
  }

  /// ↻ ترجمه‌ی تازه‌ی لغتِ واردشده (reviewedTranslate با fresh): سقفِ روزانه‌ی هر متن، تأییدِ هوشمند
  /// (همان ترجمه → بدونِ AI) و فقط به‌عنوان «رای» برای کشِ مشترک.
  Future<void> _refreshNote() async {
    if (_noteBusy || _noteRaw.isEmpty) return;
    final raw = _noteRaw;
    final old = _noteWord;
    final lang = _noteLang;
    setState(() => _noteBusy = true);
    final hasArabicScript = RegExp(r'[\u0600-\u06FF]').hasMatch(raw);
    final from = (hasArabicScript && lang != 'ar' && lang != 'fa' && lang != 'ckb') ? 'fa' : 'auto';
    var nw = old;
    try {
      nw = (await reviewedTranslate(
        svc: ref.read(translationServiceProvider),
        ai: ref.read(aiSettingsProvider),
        text: raw,
        from: from,
        to: lang,
        fresh: true,
        previous: old,
      ))
          .trim();
    } catch (_) {}
    if (!mounted) return;
    if (nw.isEmpty || nw == old || nw.toLowerCase() == raw.toLowerCase()) {
      setState(() => _noteBusy = false);
      return;
    }
    // لغتِ قبلی را (اگر همین ورودی ذخیره‌اش کرده بود) با تازه عوض کن
    final sn = ref.read(savedWordsProvider.notifier);
    var savedHere = _noteSaved;
    if (_noteSaved && sn.isSaved(old, lang)) {
      sn.toggleSave(SavedWord(
          word: old, langCode: lang, meaning: '', savedAt: DateTime.now()));
      savedHere = false;
    }
    if (!sn.isSaved(nw, lang)) {
      savedHere = true;
      sn.toggleSave(SavedWord(
          word: nw, langCode: lang, meaning: raw, savedAt: DateTime.now()));
    }
    setState(() {
      _noteBusy = false;
      final i = _words.indexOf(old);
      if (i >= 0) {
        _words[i] = nw;
      } else if (!_words.contains(nw)) {
        _words.add(nw);
      }
      _noteWord = nw;
      _noteSaved = savedHere;
      _note = '«$raw» ← «$nw»';
    });
  }

  void _toggleWord(String w) {
    setState(() {
      if (!_words.remove(w)) _words.add(w);
    });
  }

  List<_Match> _matches(String lang) {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final out = <_Match>[];
    final seen = <String>{};
    for (final w in ref.read(savedWordsProvider)) {
      if (w.langCode == lang && w.word.toLowerCase().contains(q)) {
        if (seen.add(w.word.toLowerCase())) out.add(_Match(w.word, true));
      }
    }
    if (lang == 'en' || lang == 'fa') {
      for (final d in ref.read(allDailyWordsProvider)) {
        final t = lang == 'en' ? d.en : d.fa;
        if (t.isEmpty || !t.toLowerCase().contains(q)) continue;
        if (seen.add(t.toLowerCase())) out.add(_Match(t, false));
        if (out.length >= 40) break;
      }
    }
    return out;
  }

  // ───────────── ساخت داستان ─────────────
  final GlobalKey _generateKey = GlobalKey();

  /// اولین بار که «ساخت داستان» زده می‌شود، دکمه روشن و توضیح داده می‌شود.
  Future<void> _generateWithCoach(String lang) async {
    if (_words.isEmpty || _generating) return;
    if (FreeLimit.blockUnlessPro()) return; // 🔒 داستان‌ساز: فقط Pro
    final go = await showFeatureCoach(context, ref,
        id: CoachId.generateStory, target: _generateKey);
    if (!go || !mounted) return;
    await _generate(lang);
  }

  // ───────────── سقفِ روزانه‌ی ساختِ داستان (۳ تا در روز، به وقتِ محلیِ گوشی) ─────────────
  static const int _kDailyStoryLimit = 3;
  static const String _kDailyStoryKey = 'zflut-story-daily-v1';

  String _todayKey() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  int _dailyStoriesUsed() {
    final raw = ref.read(sharedPrefsProvider).getString(_kDailyStoryKey) ?? '';
    final parts = raw.split('|');
    if (parts.length != 2 || parts[0] != _todayKey()) return 0;
    return int.tryParse(parts[1]) ?? 0;
  }

  Future<void> _bumpDailyStories(SharedPreferences prefs, int used) =>
      prefs.setString(_kDailyStoryKey, '${_todayKey()}|${used + 1}');

  Future<void> _generate(String lang) async {
    if (_words.isEmpty || _generating) return;
    if (FreeLimit.blockUnlessPro()) return; // 🔒 داستان‌ساز: فقط Pro
    if (_dailyStoriesUsed() >= _kDailyStoryLimit) {
      setState(() => _error = 'سرور شلوغ است، لطفاً بعداً دوباره امتحان کنید.');
      return;
    }
    _clearCreateView();
    setState(() {
      _generating = true;
      _error = '';
    });
    final ct = _kContentTypes.firstWhere((c) => c.key == _contentType);
    final ln = _kLengths.firstWhere((l) => l.key == _length);
    final langLabel = _enName(lang);
    final lvHint = _kLevelHints[_level] ?? '';
    // 🎭 مکالمه‌ای: طول بر حسبِ «نوبتِ گفتن» است (هر پاراگراف = یک نوبت)، نه پاراگرافِ چندجمله‌ای
    final isConv = _contentType == 'conversational';
    final convTurns = _length == 'long'
        ? '28-36'
        : (_length == 'medium' ? '16-22' : '8-12');
    final lenLine = isConv
        ? 'Length: $convTurns turns in total (each turn is its own paragraph and '
            'has only 1-2 short sentences).\n'
        : 'Length: ${ln.paragraphs} paragraphs, about '
            '${const {'short': 150, 'medium': 300, 'long': 550}[_length] ?? 300} words.\n';
    final prompt = 'Write ${ct.prompt} in $langLabel at CEFR level $_level'
        '${lvHint.isEmpty ? '' : ' ($lvHint)'}.\n'
        'The genre is the most important requirement: it must be unmistakable from '
        'the very first sentence and fully delivered at any level; simplify only '
        'the language, never the genre.\n'
        'The story should feel natural and enjoyable — like a story a real writer '
        'would tell, not a textbook exercise.\n'
        'It should have a clear beginning, middle, and end, with characters and '
        'events that make sense together.\n'
        'Weave these words/phrases into the story naturally: ${_words.join(', ')}. '
        "If a word doesn't fit or makes the story meaningless, don't use it and "
        "don't lower the story's quality. However, at least 2 or 3 of the selected "
        "words must be used in the story so it stays connected to the user's words.\n"
        '$lenLine'
        'Output format: the very first line must be exactly "TITLE: <title>" where '
        'the title is a short, fitting name for this story (2-6 words, written in '
        '$langLabel, no quotes, not just its first sentence). Then a blank line, '
        'then the story itself — no notes, no word list. Plain '
        'text only: paragraphs separated by a blank line, no markdown.'
        '$kNoShareAiHint'
        '$kQualityAiHint';
    try {
      final raw = await ref.read(translationServiceProvider).callAI(
            prompt: prompt,
            // زبان‌های غیرلاتین (فارسی/عربی/چینی/…) توکنِ بیشتری لازم دارند
            maxTokens: ((const {'fa', 'ar', 'ckb', 'ru', 'hi', 'zh', 'ja', 'ko'}
                            .contains(lang))
                        ? ln.tokens * 1.6
                        : ln.tokens.toDouble())
                    .round()
                    .clamp(300, 4096)
                    .toInt(),
            retries: 1,
            settings: ref.read(aiSettingsProvider),
            timeoutMs: 90000,
            feature: Feature.story, // 💎 سقفِ «کل عمر» نسخه‌ی رایگان
          );
      var text = _stripThink(raw);
      // 🛡 برچسبِ AI برای محتوای حساس (جنسی/سیاسی/بدگویی) → غیرقابل اشتراک‌گذاری
      final aiNoShare = kNoShareMarker.hasMatch(text);
      text = text.replaceAll(kNoShareMarker, '').trim();
      // 📊 امتیازِ کیفیتِ AI (۱ تا ۱۰) — از متن حذف و جدا نگه‌داری می‌شود
      final scoreMatch = kScoreMarker.firstMatch(text);
      final aiScore =
          scoreMatch == null ? null : int.tryParse(scoreMatch.group(1)!);
      text = text.replaceAll(kScoreMarker, '').trim();
      if (text.isEmpty) throw Exception('empty');
      var title = '';
      final m = RegExp(r'^\s*TITLE:\s*(.+)$',
              multiLine: true, caseSensitive: false)
          .firstMatch(text);
      if (m != null) {
        title = m.group(1)!.replaceAll('*', '').trim();
        text = text.replaceFirst(m.group(0)!, '').trim();
      }
      text = text
          .replaceAll('**', '')
          .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
          .trim();
      // ✂️ اگر سقفِ توکن تمام شده و داستان وسطِ جمله بریده، جمله‌ی ناقصِ آخر حذف می‌شود (بدونِ تماسِ دوباره)
      text = trimIncompleteTail(text);
      if (title.isEmpty) {
        // عنوان را AI نمی‌سازد (صرفه‌جویی در توکن): چند کلمه‌ی اولِ متن، بدونِ علامت‌های دورش
        final first = text.split(RegExp(r'\s+')).take(6).join(' ');
        title = first
            .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '')
            .trim();
        if (title.isEmpty) title = first;
      }
      final story = SavedStory(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        text: text,
        langCode: lang,
        level: _level,
        contentType: _contentType,
        words: List<String>.from(_words),
        createdAt: DateTime.now(),
        source: 'ai',
      );
      if (!mounted) return;
      if (aiNoShare) {
        unawaited(
            ShareGuard.markAiBlocked(ref.read(sharedPrefsProvider), story.id));
      }
      final prefs = ref.read(sharedPrefsProvider);
      unawaited(_bumpDailyStories(prefs, _dailyStoriesUsed()));
      if (aiScore != null) {
        unawaited(ShareGuard.markAiScore(prefs, story.id, aiScore));
      }
      _finishStory(story);
      // 🌍 انتشارِ خودکار حذف شد؛ کاربرِ Pro با دکمه‌ی اشتراک‌گذاری خودش تصمیم می‌گیرد.
    } catch (e) {
      if (!mounted) return;
      if (e is FreeLimitException) {
        setState(() => _error =
            FreeLimit.message(Localizations.localeOf(context).languageCode));
        return;
      }
      if (e is ServerBusyException) {
        setState(() => _error = e.message);
        return;
      }
      setState(() => _error =
          'ساخت داستان انجام نشد. اینترنتت رو چک کن و دوباره امتحان کن.'
          '${kLastAiError.isEmpty ? '' : '\n($kLastAiError)'}');
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }


  // ───────────── ذخیره + ترجمه‌ی همزمانِ داستان ─────────────
  /// زبان‌های ترجمه = «وصل به هدرِ زبان»: زبانِ مادری (اگر جزو مقصدها نباشد) اول،
  /// بعد زبان‌های مقصد به همان ترتیبی که در هدر (ترتیب نمایش ترجمه‌ها) چیده شده.
  Set<String> _effectiveTransLangs() {
    final sel = ref.read(languageSelectionProvider);
    return _orderedTransLangs(sel);
  }

  Set<String> _orderedTransLangs(LanguageSelection sel) {
    final out = <String>{};
    if (sel.native.isNotEmpty && !sel.targets.contains(sel.native)) {
      out.add(sel.native);
    }
    out.addAll(sel.targets);
    return out;
  }

  /// ترجمه‌ی ناموفق (خالی / عیناً همان متن مبدأ / مشکوک) را «ترجمه» حساب نمی‌کند:
  /// رشته‌ی خالی برمی‌گردد تا متنِ انگلیسی به‌جای ترجمه ذخیره نشود و بعداً دوباره ترجمه شود.
  String _okTr(String src, String out, String lang, String srcLang) {
    final t = out.trim();
    if (t.isEmpty || t.toLowerCase() == src.trim().toLowerCase()) return '';
    if (looksLikelyMistranslated(src, t, lang, sourceLang: srcLang)) return '';
    return t;
  }

  void _finishStory(SavedStory story) {
    ref.read(storyLibraryProvider.notifier).add(story);
    setState(() {
      _result = story;
      _reading = null;
      _readTrans.clear();
    });
    unawaited(_translateStory(story));
  }

  Future<void> _translateStory(SavedStory story, {bool aiFirst = true}) =>
      withAiSection(aiPartOfSource(story.source), () => _translateStoryTagged(story, aiFirst: aiFirst));

  Future<void> _translateStoryTagged(SavedStory story, {bool aiFirst = true}) async {
    final langs =
        _effectiveTransLangs().where((l) => l != story.langCode).toList();
    if (langs.isEmpty) return;
    final paras = story.text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (paras.isEmpty) return;
    if (mounted) setState(() => _storyTranslating = true);
    final result = <String, List<String>>{
      for (final code in langs) code: List<String>.filled(paras.length, ''),
    };
    // 💾 ذخیره‌ی تدریجی: هر پاراگراف که تمام شد (حداکثر هر ~۱ ثانیه یک‌بار) در داستان ذخیره می‌شود؛
    // نه یک‌جا در پایانِ کار. فقط جاهای پُرشده نوشته می‌شود و ترجمه‌ی قبلیِ همان متن حفظ می‌ماند.
    var lastFlush = DateTime.fromMillisecondsSinceEpoch(0);
    var dirty = false;
    var textChanged = false;
    void flush({bool force = false}) {
      if (!dirty || textChanged || !mounted) return;
      final now = DateTime.now();
      if (!force && now.difference(lastFlush).inMilliseconds < 1000) return;
      final cur = _libGet(story.id);
      if (cur == null) return;
      if (cur.text != story.text) {
        textChanged = true; // متن در این فاصله ویرایش شده؛ ترجمه‌ی متنِ قدیمی نوشته نشود
        return;
      }
      lastFlush = now;
      dirty = false;
      final map = <String, List<String>>{
        for (final e in cur.translations.entries)
          e.key: List<String>.from(e.value),
      };
      for (final e in result.entries) {
        final list = map.putIfAbsent(e.key, () => <String>[]);
        while (list.length < paras.length) {
          list.add('');
        }
        for (var i = 0; i < paras.length; i++) {
          if (e.value[i].isNotEmpty) list[i] = e.value[i];
        }
      }
      _libPut(cur.copyWith(translations: map));
    }

    try {
      final svc = ref.read(translationServiceProvider);
      final ai = ref.read(aiSettingsProvider);
      for (final code in langs) {
        // ۰) 🧠 اولِ AI (DeepSeek): تکراری‌ها یک‌بار، کشِ گوشی رایگان، بقیه دسته‌ای در کمترین درخواست
        final aiDone = <int>{};
        final aiAsked = <int>{};
        final freeOnly = !aiFirst || story.source == 'pdf'; // 📄 PDF/عکس
        if (ai.baseUrl.isNotEmpty) {
          final r0 = await StoryAiFirst.run(
            freeOnly: freeOnly,
            svc: svc,
            base: ai.baseUrl,
            from: story.langCode,
            to: code,
            paras: paras,
            accept: (s, o) => _okTr(s, o, code, story.langCode),
            onResult: (i, t) {
              result[code]![i] = t;
              dirty = true;
              flush();
            },
            cancelled: () => !mounted,
          );
          aiDone.addAll(r0.resolved);
          aiAsked.addAll(r0.aiAnswered);
          flush(force: true);
        }
        // ۱) ترجمه‌ی رایگان (کش ← ML Kit ← مترجم‌های آنلاین) برای باقی‌مانده؛ هر پاراگراف که تمام شد ذخیره می‌شود
        final suspects = <int>[];
        final todo = <int>[
          for (var i = 0; i < paras.length; i++)
            if (!aiDone.contains(i)) i,
        ];
        await runWithConcurrencyLimit<int, String>(
          todo,
          3,
          (i, _) async {
            final p = paras[i];
            var raw = '';
            var r = '';
            try {
              raw = (await svc.translate(
                text: p,
                targetLang: code,
                sourceLang: story.langCode,
              ))
                  .trim();
              r = _okTr(p, raw, code, story.langCode);
            } catch (_) {
              r = '';
            }
            if (r.isEmpty ||
                isSuspiciousTranslation(p, raw, story.langCode, code)) {
              suspects.add(i);
            }
            if (r.isNotEmpty) {
              result[code]![i] = r;
              dirty = true;
              flush();
            }
            return r;
          },
        );
        flush(force: true);

        // ۲) فقط مشکوک‌ها → AI، دسته‌ای (چند پاراگراف در «یک» درخواست)؛ نتیجه‌ی هر گروه فوری ذخیره می‌شود
        suspects.removeWhere(aiAsked.contains); // AI همین‌ها را همین الان جواب داده؛ دوباره پولی نمی‌شود
        if (suspects.isEmpty || !mounted) continue;
        suspects.sort();
        const group = 6; // هر بار حداکثر ۶ پاراگراف → نتیجه زود می‌رسد و ذخیره می‌شود
        for (var g = 0; g < suspects.length && mounted; g += group) {
          final idxs = suspects.sublist(
              g, g + group > suspects.length ? suspects.length : g + group);
          List<String?> outs;
          try {
            outs = await AiFirstTranslator.translateStoryBatch(
              base: ai.baseUrl,
              from: story.langCode,
              to: code,
              texts: [for (final i in idxs) paras[i]],
              freeOnly: freeOnly,
            );
          } catch (_) {
            break;
          }
          for (var k = 0; k < idxs.length; k++) {
            final i = idxs[k];
            final o = (k < outs.length ? outs[k] : null)?.trim() ?? '';
            if (o.isEmpty) continue;
            var good = _okTr(paras[i], o, code, story.langCode);
            // فیلترِ سخت‌گیر رد کرد ولی خروجیِ AI غیرخالی و هم‌اندازه‌ی منطقی است → خالی نگذار
            if (good.isEmpty &&
                o.toLowerCase() != paras[i].trim().toLowerCase() &&
                o.length >= paras[i].length * 0.3 &&
                o.length <= paras[i].length * 3.5) {
              good = o;
            }
            if (good.isEmpty) continue;
            result[code]![i] = good;
            dirty = true;
            // برای دفعه‌های بعد (کش گوشی) هم نگه داشته می‌شود
            unawaited(svc.cachePut(paras[i], story.langCode, code, good));
          }
          flush(force: true);
        }
      }
    } finally {
      flush(force: true);
      if (mounted) setState(() => _storyTranslating = false);
    }
  }

  // ───────────── وارد کردنِ متن برای خوانش ─────────────
  List<String> _paras(SavedStory s) {
    // این تابع در هر build صدا زده می‌شود؛ برای متنِ بلند نتیجه کش می‌شود
    if (identical(s.text, _parasSrc)) return _parasCache;
    final out = s.text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    _parasSrc = s.text;
    _parasCache = out;
    return out;
  }

  void _importForReading(String raw,
      {bool progressive = false,
      String preNote = '',
      bool? aiFirst,
      bool autoSave = false,
      String title = '',
      bool keepLines = false}) {
    var bold = <String, List<List<int>>>{};
    var lines = <String>[];
    if (keepLines) {
      final parsed = PasteFormat.parse(raw);
      lines = parsed.$1;
      bold = parsed.$2;
      raw = lines.join('\n\n');
    }
    if (aiFirst != null) _readAiFirst = aiFirst; // null = ویرایشِ متنِ فعلی؛ همان حالتِ قبلی
    // متنِ بلند (مثلاً کتابِ ۴۰۰ صفحه‌ای) در isolateِ جدا آماده می‌شود تا UI قفل نشود
    if (!progressive && raw.length >= _kLongTextChars) {
      unawaited(_importLongForReading(raw,
          preNote: preNote,
          autoSave: autoSave,
          title: title,
          keepLines: keepLines,
          bold: bold));
      return;
    }
    var sentences = _splitSentences(raw);
    if (sentences.isEmpty) {
      setState(() => _importError = 'متنی برای خوندن پیدا نشد');
      return;
    }
    var note = '';
    if (sentences.length > _kMaxImportSentences) {
      sentences = sentences.sublist(0, _kMaxImportSentences);
      note = 'توجه: چون متن زیاد بود، فقط بخشی از اون آماده‌ی خوانش شد';
    }
    final lang = _detectLang(
        raw, _activeLang(ref.read(languageSelectionProvider).targets));
    final paras = <String>[];
    // 🎭 متنِ مکالمه‌ایِ برچسب‌دار («نام: جمله»): هر نوبت یک پاراگراف + حالتِ «مکالمه‌ای»
    // (تمرینِ ویدیو کال: یکی AI، یکی کاربر؛ و دو صدا در خوانش)
    final dlg = parseLabeledDialogue(raw);
    if (dlg != null) {
      for (final t in dlg.take(_kMaxImportSentences)) {
        paras.add('${t.name}: ${t.text}');
      }
    } else if (keepLines) {
      paras.addAll(lines); // هر خط همان‌طور که پیست شده
    } else {
      for (var i = 0; i < sentences.length; i += _kSentencesPerParagraph) {
        final end = i + _kSentencesPerParagraph > sentences.length
            ? sentences.length
            : i + _kSentencesPerParagraph;
        paras.add(sentences.sublist(i, end).join(' '));
      }
    }
    final story = SavedStory(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.isNotEmpty
          ? title
          : sentences.first.split(RegExp(r'\s+')).take(6).join(' '),
      text: paras.join('\n\n'),
      langCode: lang,
      level: _detectCefr(raw),
      contentType: dlg != null ? 'conversational' : 'reading',
      words: const [],
      createdAt: DateTime.now(),
    );
    if (keepLines) unawaited(PasteFormat.register(paras, bold));
    _beginReading(story, note.isEmpty ? preNote : note,
        progressive: progressive, autoSave: autoSave);
  }

  /// نسخه‌ی ناهمگامِ متنِ بلند: شکستن به جمله/پاراگراف، تشخیصِ زبان و سطح
  /// همه در یک isolate انجام می‌شود؛ ترد اصلی فقط نتیجه را می‌گیرد.
  Future<void> _importLongForReading(String raw,
      {String preNote = '',
      bool autoSave = false,
      String title = '',
      bool keepLines = false,
      Map<String, List<List<int>>> bold = const {}}) async {
    final fallback = _activeLang(ref.read(languageSelectionProvider).targets);
    if (mounted) {
      setState(() {
        _importError = '';
        _importProgress = 'در حال آماده‌سازیِ متنِ بزرگ...';
      });
    }
    Map<String, Object?> r;
    try {
      r = await compute(prepareLongText, <String, Object?>{
        'raw': raw,
        'fallback': fallback,
        'maxSentences': _kMaxImportSentences,
        'keepLines': keepLines,
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _importProgress = '';
          _importError =
              'آماده‌سازیِ این متن انجام نشد — حافظه‌ی گوشی کم بود؛ متنِ کوتاه‌تری امتحان کن';
        });
      }
      return;
    }
    if (!mounted) return;
    final paras = ((r['paras'] as List?) ?? const []).cast<String>();
    setState(() => _importProgress = '');
    if (paras.isEmpty) {
      setState(() => _importError = 'متنی برای خوندن پیدا نشد');
      return;
    }
    if (keepLines) await PasteFormat.register(paras, bold);
    if (!mounted) return;
    final story = SavedStory(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.isNotEmpty ? title : (r['title'] ?? '').toString(),
      text: paras.join('\n\n'),
      langCode: (r['lang'] ?? fallback).toString(),
      level: (r['level'] ?? 'B1').toString(),
      contentType: 'reading',
      words: const [],
      createdAt: DateTime.now(),
    );
    _beginReading(
      story,
      r['truncated'] == true
          ? 'توجه: چون متن زیاد بود، فقط بخشی از اون آماده‌ی خوانش شد'
          : preNote,
      progressive: false,
      autoSave: autoSave,
    );
  }

  void _beginReading(SavedStory story, String note,
      {required bool progressive, bool autoSave = false}) {
    story = story.copyWith(source: _importSource);
    // 💾 کپی/پیست و لینک: متن خودکار در «ذخیره‌شده‌ها» (روی گوشی) ذخیره می‌شود.
    // اگر همین متن قبلاً ذخیره شده بود، ردیفِ تکراری ساخته نمی‌شود و ترجمه‌ها/یادداشتِ قبلی
    // دوباره استفاده می‌شوند (ترجمه‌ی دوباره لازم نیست).
    SavedStory? dup;
    if (autoSave && !progressive) {
      for (final e in ref.read(storyLibraryProvider)) {
        if (e.text.length == story.text.length &&
            e.langCode == story.langCode &&
            e.text == story.text) {
          dup = e;
          break;
        }
      }
      if (dup != null) {
        story = SavedStory(
          id: dup.id,
          title: story.title,
          text: story.text,
          langCode: story.langCode,
          level: story.level,
          contentType: story.contentType,
          words: story.words,
          createdAt: dup.createdAt,
          source: story.source,
          topic: dup.topic,
        );
      }
    }
    final dupF = dup;
    final paras = _paras(story);
    // در حالتِ تدریجی (OCRِ چند عکس) ترجمه‌های پاراگراف‌های بدونِ تغییر حفظ می‌شن
    var keep = 0;
    if (progressive && _reading != null) {
      final old = _paras(_reading!);
      while (keep < old.length && keep < paras.length && old[keep] == paras[keep]) {
        keep++;
      }
    }
    setState(() {
      _importError = note;
      _error = '';
      _storyLang = story.langCode;
      _langTouched = true;
      _level = story.level;
      _result = null;
      _reading = story;
      _readSaved = false;
      if (progressive) {
        for (final l in _readTrans.values) {
          if (l.length > keep) l.removeRange(keep, l.length);
        }
      } else {
        _readTrans.clear();
        _visibleParas = _kParaPage;
      }
      if (dupF != null) {
        for (final e in dupF.translations.entries) {
          _readTrans[e.key] = List<String>.from(e.value);
        }
        _readNotes = dupF.notes;
        _readSaved = true;
      } else if (autoSave) {
        _readNotes = ''; // متنِ تازه → یادداشتِ متنِ قبلی همراهش ذخیره نشود
      }
    });
    if (autoSave && dupF == null) _readingSave();
    unawaited(_translateReading());
  }

  /// ترجمه‌هایی که بعد از ذخیره‌ی (خودکار یا دستیِ) متنِ واردشده می‌رسند، در نسخه‌ی
  /// ذخیره‌شده هم نوشته می‌شوند تا دفعه‌ی بعد دوباره ترجمه لازم نباشد.
  void _syncReadingSaved() {
    final s = _reading;
    if (s == null || !_readSaved) return;
    final cur = _libGet(s.id);
    if (cur == null) return;
    final map = <String, List<String>>{
      for (final e in cur.translations.entries) e.key: e.value,
    };
    var changed = false;
    for (final e in _readTrans.entries) {
      final old = map[e.key];
      if (old == null || old.length <= e.value.length) {
        map[e.key] = List<String>.from(e.value);
        changed = true;
      }
    }
    if (changed) _libPut(cur.copyWith(translations: map));
  }

  bool _readingNeedsMore(SavedStory s, List<String> langs, int upto) {
    for (final code in langs) {
      if ((_readTrans[code]?.length ?? 0) < upto) return true;
    }
    return false;
  }

  /// ترجمه‌ی تدریجی — فقط پاراگراف‌های نمایان‌شده (مثلِ PARAGRAPH_PAGE_SIZE در Hope)
  Future<void> _translateReading() =>
      withAiSection(aiPartOfSource(_reading?.source), () => _translateReadingTagged());

  Future<void> _translateReadingTagged() async {
    final s = _reading;
    if (s == null || _readTranslating) return;
    final paras = _paras(s);
    final langs =
        _effectiveTransLangs().where((l) => l != s.langCode).toList();
    final upto = _visibleParas > paras.length ? paras.length : _visibleParas;
    if (langs.isEmpty || !_readingNeedsMore(s, langs, upto)) return;
    setState(() => _readTranslating = true);
    try {
      final svc = ref.read(translationServiceProvider);
      final ai = ref.read(aiSettingsProvider);
      for (final code in langs) {
        final list = _readTrans.putIfAbsent(code, () => <String>[]);
        final start = list.length;
        if (start >= upto) continue;
        final slice = paras.sublist(start, upto);
        final out = List<String>.filled(slice.length, '');
        // 🧠 متنِ کپی‌پیست/لینک: اولِ AI (DeepSeek) — تکراری‌ها یک‌بار، کشِ گوشی رایگان، بقیه دسته‌ای
        final aiDone = <int>{};
        final aiAsked = <int>{};
        final freeOnly = !_readAiFirst || s.source == 'pdf';
        if (ai.baseUrl.isNotEmpty) {
          final r0 = await StoryAiFirst.run(
            freeOnly: freeOnly,
            svc: svc,
            base: ai.baseUrl,
            from: s.langCode,
            to: code,
            paras: slice,
            accept: (a, o) => _okTr(a, o, code, s.langCode),
            onResult: (i, t) => out[i] = t,
            cancelled: () => !mounted || _reading?.id != s.id,
          );
          aiDone.addAll(r0.resolved);
          aiAsked.addAll(r0.aiAnswered);
        }
        // باقی‌مانده (یا PDF/عکس) با مسیرِ قبلی؛ مواردی که AI همین الان جواب داده دوباره AI نمی‌خورند
        final todo = <int>[
          for (var i = 0; i < slice.length; i++)
            if (!aiDone.contains(i)) i,
        ];
        final freeOut = await runWithConcurrencyLimit<int, String>(
          todo,
          3,
          (i, _) async {
            final p = slice[i];
            try {
              final r = await svc.translate(
                text: p,
                targetLang: code,
                sourceLang: s.langCode,
                aiSettings: (freeOnly || aiAsked.contains(i)) ? null : ai,
              );
              return _okTr(p, r, code, s.langCode);
            } catch (_) {
              return '';
            }
          },
        );
        for (var k = 0; k < todo.length; k++) {
          out[todo[k]] = freeOut[k];
        }
        if (!mounted || _reading?.id != s.id) return;
        // اگر در این فاصله لیست تغییر کرده (OCR تدریجی)، نتیجه کنار گذاشته می‌شه
        if (list.length == start) {
          setState(() => list.addAll(out));
          _syncReadingSaved();
        }
      }
    } finally {
      if (mounted) {
        setState(() => _readTranslating = false);
        final cur = _reading;
        if (cur != null) {
          final ps = _paras(cur);
          final ls =
              _effectiveTransLangs().where((l) => l != cur.langCode).toList();
          final up = _visibleParas > ps.length ? ps.length : _visibleParas;
          if (_readingNeedsMore(cur, ls, up)) unawaited(_translateReading());
        }
      }
    }
  }

  void _readingShowMore() {
    setState(() => _visibleParas += _kParaPage);
    unawaited(_translateReading());
  }

  void _readingSave() {
    final s = _reading;
    if (s == null) return;
    final langs = _effectiveTransLangs();
    ref.read(storyLibraryProvider.notifier).add(s.copyWith(
        notes: _readNotes,
        translations: {
          for (final e in _readTrans.entries)
            if (langs.contains(e.key)) e.key: List<String>.from(e.value),
        }));
    setState(() => _readSaved = true);
  }

  /// پاک‌کردنِ نمایشِ داستانِ قبلی در بخشِ «ساخت داستان» (داستان‌ها در
  /// «ذخیره‌شده‌ها» خوانده می‌شوند؛ بخشِ ساخت هر بار خالی شروع می‌شود).
  void _clearCreateView() {
    final r = _result?.id ?? _reading?.id;
    if (r != null) {
      unawaited(_audioCtrls[r]?.pause() ?? Future<void>.value());
      _lastScrolled.remove(r);
    }
    _result = null;
    _reading = null;
    _readTrans.clear();
    _readSaved = false;
    _readNotes = '';
    _importError = '';
    _error = '';
  }

  void _readingClose() => setState(() {
        _reading = null;
        _readTrans.clear();
        _readSaved = false;
        _readNotes = '';
      });

  Widget _readingCard(AppThemeColorsExt c) {
    final s = _reading!;
    final paras = _paras(s);
    final shown = _visibleParas > paras.length ? paras.length : _visibleParas;
    final langs =
        _effectiveTransLangs().where((l) => l != s.langCode).toList();
    final trans = <String, List<String>>{
      for (final e in _readTrans.entries)
        if (langs.contains(e.key)) e.key: e.value,
    };
    final bar = _audioBar(s);
    final ctrl = _audioCtrls[s.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoryReaderPanel(
          key: ValueKey('rd-${s.id}'),
          aiPart: aiPartOfSource(s.source),
          storyId: s.id,
          title: s.title,
          text: paras.take(shown).join('\n\n'),
          fullText: s.text,
          langCode: s.langCode,
          targetLangs: langs,
          paraTranslations: trans,
          highlightWords: s.words,
          freeAiOnly: s.source == 'pdf',
          dialogue: s.contentType == 'conversational', // 🎭 دو صدا (مرد/زن)
          enablePractice: true,
          level: s.level,
          onLevelUp: (lv) => setState(() => _level = lv),
          splitSentences: _splitSentences,
          onReorderLangs: _moveTransLang,
          audio: ctrl,
          audioBar: bar,
          saved: _readSaved,
          onSave: _readSaved ? null : _readingSave,
          onTextEdited: (t) => _importForReading(t, keepLines: true),
          notes: _readNotes,
          onNotesChanged: (v) {
            _readNotes = v;
            if (_readSaved) _libNotes(s.id, v);
          },
          onParagraphRetranslated: (lang, idx, t) {
            final list = _readTrans[lang];
            if (list != null && idx < list.length) {
              setState(() => list[idx] = t);
              _syncReadingSaved();
            }
          },
        ),
        if (_readTranslating)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('در حال ترجمه...',
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
          ),
        if (shown < paras.length)
          Center(
            child: HopeTextAction(
              label: 'نمایش بیشتر ($shown از ${paras.length} پاراگراف)',
              color: c.teal,
              onTap: _readingShowMore,
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: HopeTextAction(label: 'بستن', color: c.rose, onTap: _readingClose),
        ),
      ],
    );
  }

  void _importPasted() {
    final raw = _pasteCtrl.text.trim();
    if (raw.isEmpty) return;
    unawaited(_importPastedGated(raw));
  }

  Future<void> _importPastedGated(String raw) async {
    if (!await FreeLimit.useOrBlock(Feature.storyImport)) return; // 📥 ۲ بارِ رایگان
    if (!mounted) return;
    setState(() => _importError = '');
    _importSource = 'text';
    // 🏷 اگر متنِ پیست‌شده با «عنوان: ...» شروع شده، همان اسمِ داستان است و داخلِ متن نمی‌ماند
    final split = splitPastedTitle(raw);
    final pastedTitle = split.$1;
    raw = split.$2;
    final capped = !ProStatus.isPro && raw.length > kFreeImportChars;
    if (capped) raw = _freeCut(raw);
    _importForReading(raw,
        aiFirst: true,
        autoSave: true,
        keepLines: true,
        preNote: capped ? _freeCutNote : '',
        title: pastedTitle);
    _pasteCtrl.clear();
    setState(() => _showPaste = false);
  }


  // ───────────── PDF / عکس ─────────────

  /// 📥 رایگان: متنِ ایمپورتی (چسباندن/لینک) به [kFreeImportChars] کاراکتر بریده می‌شود (سرِ مرزِ کلمه).
  String _freeCut(String s) {
    if (s.length <= kFreeImportChars) return s;
    var cut = s.substring(0, kFreeImportChars);
    final sp = cut.lastIndexOf(RegExp(r'\s'));
    if (sp > kFreeImportChars ~/ 2) cut = cut.substring(0, sp);
    return cut.trimRight();
  }

  String get _freeCutNote =>
      'نسخه‌ی رایگان: فقط $kFreeImportChars کاراکترِ اولِ متن وارد شد؛ برای متنِ کامل Pro بگیر';

  String _ioError(Object e, String fallback) {
    if (e is UnsupportedError) {
      final m = e.message ?? '';
      if (m.startsWith('ocr-script')) {
        return 'خوندنِ متن از عکس برای این زبان روی گوشی پشتیبانی نمی‌شه '
            '(OCRِ گوشی فقط لاتین، چینی، ژاپنی، کره‌ای و دوناگری رو می‌خونه). '
            'متن رو کپی/پیست کن یا PDFِ متنی وارد کن.';
      }
      return 'این قابلیت روی این دستگاه پشتیبانی نمی‌شه.';
    }
    return fallback;
  }

  // ───────────── صوتِ آپلودی ─────────────
  List<String> _sentencesOf(String text) {
    if (identical(text, _sentSrc)) return _sentCache;
    final out = <String>[
      for (final p in text.split(RegExp(r'\n\s*\n')))
        if (p.trim().isNotEmpty) ..._splitSentences(p.trim()),
    ];
    _sentSrc = text;
    _sentCache = out;
    return out;
  }

  StoryAudioController _ctrlFor(SavedStory s) {
    final sents = _sentencesOf(s.text);
    final ex = _audioCtrls[s.id];
    if (ex != null) {
      ex.langCode = s.langCode;
      ex.updateSentences(sents);
      return ex;
    }
    final c = StoryAudioController(
      storyKey: s.id,
      sentences: sents,
      prefs: ref.read(sharedPrefsProvider),
      langCode: s.langCode,
    );
    _audioCtrls[s.id] = c;
    return c;
  }

  Widget _audioBar(SavedStory s) => StoryAudioBar(ctrl: _ctrlFor(s));

  String _readingLang() =>
      _activeLang(ref.read(languageSelectionProvider).targets);

  Future<void> _importPdfForReading() async {
    if (_pdfReadBusy) return;
    if (FreeLimit.blockIfExhausted(Feature.storyImport)) return; // 📥
    List<PickedFile> files;
    try {
      files = await pickFiles(accept: 'application/pdf');
    } catch (e) {
      setState(() => _importError = _ioError(e, 'انتخابِ فایل انجام نشد'));
      return;
    }
    if (files.isEmpty) return;
    if (!await FreeLimit.useOrBlock(Feature.storyImport)) return; // 📥 ۲ بارِ رایگان
    if (!mounted) return;
    final f = files.first;
    setState(() {
      _pdfReadBusy = true;
      _importError = '';
      _importProgress = '';
    });
    PdfDocHandle? doc;
    try {
      doc = await PdfDocHandle.open(f.bytes);
      final totalPages = doc.pageCount;
      if (!ProStatus.isPro) doc.pageLimit = kFreeImportPdfPages; // 📥 رایگان: ۳ صفحه‌ی اول
      final pdfLimited = doc.pageCount < totalPages;
      // متنِ هر صفحه از isolateِ جدا می‌آید؛ اینجا فقط جمع می‌کنیم (شکستن به جمله
      // بعداً یک‌جا و در isolate انجام می‌شود).
      final buf = StringBuffer();
      var truncated = false;
      final pc = doc.pageCount;
      for (var i = 0; i < pc; i++) {
        final t = await doc.pageText(i);
        if (!mounted) return;
        if (t.isNotEmpty) {
          buf.write(t);
          buf.write(' ');
        }
        if (i % 4 == 0 || i == pc - 1) {
          setState(() => _importProgress = 'صفحه‌ی ${i + 1} از $pc...');
        }
        if (buf.length > 6000000) {
          truncated = true;
          break;
        }
      }
      if (!mounted) return;
      final all = buf.toString();
      if (all.trim().isEmpty) {
        setState(() => _importError =
            'متنی از این PDF استخراج نشد — شاید این فایل اسکن/عکسه، نه متنِ واقعی');
        return;
      }
      _importSource = 'pdf';
      _importForReading(
        all,
        aiFirst: false,
        preNote: truncated
            ? 'توجه: چون فایل بزرگ بود، فقط بخشی از متنش خونده و آماده‌ی خوانش شد'
            : pdfLimited
                ? 'نسخه‌ی رایگان: فقط $kFreeImportPdfPages صفحه‌ی اولِ PDF خوانده شد؛ برای کلِ فایل Pro بگیر'
                : '',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _importError = _ioError(e,
            'خوندنِ این PDF مشکل داشت — فایل ممکنه خراب یا رمزگذاری‌شده باشه، یا اینترنت قطع باشه'));
      }
    } finally {
      doc?.dispose();
      if (mounted) {
        setState(() {
          _pdfReadBusy = false;
          _importProgress = '';
        });
      }
    }
  }

  Future<void> _importImagesForReading() async {
    if (_imgReadBusy) return;
    if (FreeLimit.blockIfExhausted(Feature.storyImport)) return; // 📥
    List<PickedFile> files;
    try {
      // 📥 رایگان: فقط ۱ عکس
      files = await pickFiles(accept: 'image/*', multiple: ProStatus.isPro);
    } catch (e) {
      setState(() => _importError = _ioError(e, 'انتخابِ فایل انجام نشد'));
      return;
    }
    if (files.isEmpty) return;
    if (!ProStatus.isPro && files.length > kFreeImportImages) {
      files = files.sublist(0, kFreeImportImages);
    }
    if (!await FreeLimit.useOrBlock(Feature.storyImport)) return; // 📥 ۲ بارِ رایگان
    if (!mounted) return;
    setState(() {
      _imgReadBusy = true;
      _importError = '';
    });
    final lang = _readingLang();
    final texts = <String>[];
    OcrSession? ocr;
    try {
      ocr = await OcrSession.open(lang);
      for (var i = 0; i < files.length; i++) {
        if (mounted) {
          setState(() => _importProgress =
              'عکسِ ${i + 1} از ${files.length} (بار اول ممکنه کمی طول بکشه)...');
        }
        final text = await ocr.recognize(files[i].bytes);
        if (text.isNotEmpty && mounted) {
          texts.add(text);
          // هر عکس همین‌که آماده شد نشون داده می‌شه (مثلِ Hope)
          _importSource = 'photo';
          _importForReading(texts.join(' '),
              progressive: texts.length > 1, aiFirst: false);
        }
      }
      if (!mounted) return;
      if (texts.isEmpty) {
        setState(() => _importError = 'متنی تو این عکس‌ها تشخیص داده نشد');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _importError = _ioError(e,
            'خوندنِ متن از این عکس‌ها مشکل داشت — اینترنتت رو چک کن و دوباره امتحان کن'));
      }
    } finally {
      await ocr?.close();
      if (mounted) {
        setState(() {
          _imgReadBusy = false;
          _importProgress = '';
        });
      }
    }
  }

  // ───── PDF با عکسِ اصلی + ترجمه‌ی همین‌جا ─────
  /// متنِ خامِ یک صفحه را به پاراگراف‌های چندجمله‌ای می‌شکند (مثلِ وارد کردنِ متن)
  String _chunkParas(String raw) {
    final sentences = _splitSentences(raw);
    if (sentences.isEmpty) return raw.trim();
    final chunks = <String>[];
    for (var k = 0; k < sentences.length; k += _kSentencesPerParagraph) {
      final end = k + _kSentencesPerParagraph > sentences.length
          ? sentences.length
          : k + _kSentencesPerParagraph;
      chunks.add(sentences.sublist(k, end).join(' '));
    }
    return chunks.join('\n\n');
  }

  /// شناسه‌ی پایدارِ فایل (اندازه + هشِ ۶۴KB اول و آخر) تا اگر همان PDF دوباره
  /// باز شد، ترجمه‌های قبلی از دیسک برگردند و ترجمه از اول شروع نشود.
  String _docKeyFor(PickedFile f) {
    final b = f.bytes;
    final n = b.length;
    var h = 0x811c9dc5;
    void feed(int from, int to) {
      for (var i = from; i < to; i++) {
        h ^= b[i];
        h = (h * 0x01000193) & 0xFFFFFFFF;
      }
    }

    feed(0, n < 65536 ? n : 65536);
    if (n > 131072) feed(n - 65536, n);
    return 'pdf_${n}_${h.toRadixString(36)}';
  }

  Future<void> _openPdfView() async {
    if (_pdfViewBusy) return;
    if (FreeLimit.blockIfExhausted(Feature.storyImport)) return; // 📥
    List<PickedFile> files;
    try {
      files = await pickFiles(accept: 'application/pdf');
    } catch (e) {
      setState(() => _importError = _ioError(e, 'انتخابِ فایل انجام نشد'));
      return;
    }
    if (files.isEmpty) return;
    if (!await FreeLimit.useOrBlock(Feature.storyImport)) return; // 📥 ۲ بارِ رایگان
    if (!mounted) return;
    final f = files.first;
    setState(() {
      _pdfViewBusy = true;
      _importError = '';
    });
    try {
      final doc = await PdfDocHandle.open(f.bytes);
      if (!ProStatus.isPro) doc.pageLimit = kFreeImportPdfPages; // 📥 رایگان: ۳ صفحه‌ی اول
      if (!mounted) {
        doc.dispose();
        return;
      }
      _closePdfView(notify: false);
      final key = _docKeyFor(f);
      setState(() {
        _pdfDoc = doc;
        _pdfTitle = f.name;
        _pdfDocKey = key;
        _pdfIndex = 0;
        _pdfShowOrig = false;
      });
      unawaited(_loadPdfPage(0));
      // ترجمه‌ی عکسی فقط برای صفحه‌ی فعلی و چند صفحه‌ی بعد شروع می‌شود.
      // ترجمه‌ی کلِ کتاب فقط با انتخابِ صریحِ کاربر (نوارِ ترجمه) انجام می‌شود.
      unawaited(_buildPdfEngine(activate: true));
      unawaited(_bookDisk.trim(maxBytes: 300 * 1024 * 1024, keepDoc: key));
    } catch (_) {
      if (mounted) {
        setState(() => _importError =
            'این PDF باز نشد — فایل ممکنه خراب یا رمزگذاری‌شده باشه، یا حافظه‌ی گوشی کم باشه');
      }
    } finally {
      if (mounted) setState(() => _pdfViewBusy = false);
    }
  }

  void _disposePdfEngine() {
    final e = _pdfEngine;
    if (e != null) {
      e.removeListener(_onPdfEngineChanged);
      e.dispose();
    }
    _pdfEngine = null;
    _pdfCurTrans = null;
    _pdfCurTransFor = -1;
  }

  void _closePdfView({bool notify = true}) {
    _pdfEngineToken++;
    _disposePdfEngine();
    final ocr = _pdfOcr;
    _pdfOcr = null;
    if (ocr != null) unawaited(ocr.close());
    _pdfDoc?.dispose();
    _pdfDoc = null;
    _pdfImages.clear();
    _pdfTexts.clear();
    _pdfTrans.clear();
    _pdfViewLang = null;
    _pdfDocKey = '';
    _pdfIndex = 0;
    if (notify && mounted) setState(() {});
  }

  String _pdfTransSigNow() =>
      'v3|${(_effectiveTransLangs().toList()..sort()).join(',')}|${_pdfViewLang ?? ''}';

  /// بعد از عوض‌شدنِ زبانِ ترجمه، موتورِ جدیدی با امضای جدید ساخته می‌شود
  /// (اگر قبلاً برای همین زبان ترجمه شده بود، صفحه‌ها از دیسک فوراً برمی‌گردند).
  void _restartPdfTransIfOpen() {
    if (_pdfDoc == null) return;
    Future.microtask(() {
      if (mounted && _pdfDoc != null) {
        unawaited(_buildPdfEngine(activate: true));
      }
    });
  }

  Future<void> _buildPdfEngine({bool activate = true}) async {
    final doc = _pdfDoc;
    if (doc == null) return;
    final token = ++_pdfEngineToken;
    _disposePdfEngine();
    final lang = _readingLang();
    final style = Theme.of(context).textTheme.bodyMedium;
    final eng = PageTranslateEngine(
      docKey: _pdfDocKey,
      sig: _pdfTransSigNow(),
      pageCount: doc.pageCount,
      disk: _bookDisk,
      worker: (i) => _translatePdfPage(doc, i, lang, style),
    );
    await eng.init();
    if (!mounted || _pdfDoc != doc || token != _pdfEngineToken) {
      eng.dispose();
      return;
    }
    eng.addListener(_onPdfEngineChanged);
    setState(() => _pdfEngine = eng);
    if (activate) eng.activate(page: _pdfIndex);
    unawaited(_refreshPdfTrans());
  }

  /// ترجمه‌ی کاملِ «یک» صفحه: رندر ← OCR ← ترجمه‌ی بلوک‌ها ← ساختنِ عکس.
  /// null = صفحه متنی ندارد. خطای PageTranslateFatal = توقفِ کلِ موتور.
  Future<Uint8List?> _translatePdfPage(
      PdfDocHandle doc, int i, String lang, TextStyle? style) =>
      withAiSection('pdf', () => _translatePdfPageTagged(doc, i, lang, style));

  Future<Uint8List?> _translatePdfPageTagged(
      PdfDocHandle doc, int i, String lang, TextStyle? style) async {
    if (!mounted || _pdfDoc != doc) throw StateError('closed');
    final ocr = _pdfOcr ??= await OcrSession.open(lang);
    final svc = ref.read(translationServiceProvider);
    final ai = ref.read(aiSettingsProvider);
    final base = await doc.renderPage(i, scale: 2.0);
    List<OcrBlock> blocks;
    try {
      blocks = await ocr.recognizeBlocks(base);
    } on UnsupportedError catch (e) {
      throw PageTranslateFatal(_ioError(e, 'OCR برای این زبان پشتیبانی نمی‌شه'));
    }
    if (blocks.isEmpty) return null; // فقط عکسه → همان عکسِ اصلی
    final pageLang = _detectLang(blocks.map((b) => b.text).join(' '), lang);
    final targets =
        _effectiveTransLangs().where((l) => l != pageLang).toList();
    if (targets.isEmpty) {
      throw const PageTranslateFatal(
          'زبانِ ترجمه با زبانِ متنِ صفحه یکیه — از تنظیماتِ ترجمه یه زبانِ دیگه انتخاب کن');
    }
    final target = (_pdfViewLang != null && targets.contains(_pdfViewLang))
        ? _pdfViewLang!
        : targets.first;
    // 📄 اول AIِ رایگان (دسته‌ای)، باقی‌مانده با ML Kit/آنلاین
    final freeAi = List<String>.filled(blocks.length, '');
    await StoryAiFirst.run(
      svc: svc,
      base: ai.baseUrl,
      from: pageLang,
      to: target,
      paras: [for (final b in blocks) b.text],
      accept: (s, o) => _okTr(s, o, target, pageLang),
      onResult: (n, t) => freeAi[n] = t,
      cancelled: () => !mounted || _pdfDoc != doc,
      freeOnly: true,
    );
    var n = 0;
    final slots = {for (final b in blocks) b: n++};
    final trs = await runWithConcurrencyLimit<OcrBlock, String>(
      blocks,
      3,
      (b, _) async {
        final ready = freeAi[slots[b]!];
        if (ready.isNotEmpty) return ready;
        try {
          final t = (await svc.translate(
            text: b.text,
            targetLang: target,
            sourceLang: pageLang,
          ))
              .trim();
          return t == b.text.trim() ? '' : t;
        } catch (_) {
          return '';
        }
      },
    );
    if (trs.every((t) => t.isEmpty)) {
      throw StateError('translate-failed'); // موتور تا ۳ بار دوباره تلاش می‌کند
    }
    return renderTranslatedPage(
      pageImage: base,
      blocks: blocks,
      translations: trs,
      rtl: const {'fa', 'ar', 'ur', 'he', 'ckb'}.contains(target),
      // جهتِ مبدأ و مقصد فرق دارد (مثلاً انگلیسی ← فارسی): ستون‌ها هم آینه می‌شوند
      mirror: const {'fa', 'ar', 'ur', 'he', 'ckb'}.contains(target) !=
          const {'fa', 'ar', 'ur', 'he', 'ckb'}.contains(pageLang),
      baseStyle: style,
    );
  }

  void _onPdfEngineChanged() {
    if (!mounted) return;
    final e = _pdfEngine;
    if (e == null) return;
    if (_pdfCurTransFor != _pdfIndex &&
        e.statusOf(_pdfIndex) == PageStatus.done) {
      unawaited(_refreshPdfTrans());
    }
  }

  /// عکسِ ترجمه‌شده‌ی صفحه‌ی فعلی را (از RAM یا دیسک) برای نمایش می‌آورد.
  Future<void> _refreshPdfTrans() async {
    final e = _pdfEngine;
    final idx = _pdfIndex;
    if (e == null) return;
    final img = await e.imageFor(idx);
    if (!mounted || _pdfEngine != e || _pdfIndex != idx) return;
    if (img == null && _pdfCurTrans == null) return;
    setState(() {
      _pdfCurTrans = img;
      _pdfCurTransFor = img == null ? -1 : idx;
    });
  }

  Future<void> _loadPdfPage(int i) async {
    final doc = _pdfDoc;
    if (doc == null || i < 0 || i >= doc.pageCount) return;
    setState(() {
      _pdfIndex = i;
      _pdfZoom.value = Matrix4.identity();
      _pdfZoomT.value = Matrix4.identity();
      _pdfPageBusy = true;
      _pdfCurTrans = null;
      _pdfCurTransFor = -1;
    });
    _pdfEngine?.focusOn(i);
    unawaited(_refreshPdfTrans());
    try {
      if (!_pdfImages.containsKey(i)) {
        _pdfImages[i] = await doc.renderPage(i);
        // حافظه: فقط چند صفحه‌ی نزدیک به صفحه‌ی فعلی نگه داشته می‌شود
        while (_pdfImages.length > _kPdfKeepImages) {
          var far = _pdfImages.keys.first;
          for (final k in _pdfImages.keys) {
            if ((k - i).abs() > (far - i).abs()) far = k;
          }
          if (far == i) break;
          _pdfImages.remove(far);
        }
        if (mounted && _pdfDoc == doc && _pdfIndex == i) setState(() {});
      }
      if (!_pdfTexts.containsKey(i)) {
        final t = await _pdfPageTextSmart(doc, i);
        if (!mounted || _pdfDoc != doc) return;
        _pdfTexts[i] = t;
      }
    } catch (_) {
      _pdfTexts[i] ??= '';
    } finally {
      if (mounted && _pdfDoc == doc) setState(() => _pdfPageBusy = false);
    }
  }

  /// متنِ صفحه‌ی PDF: اول لایه‌ی متنیِ خودِ فایل. اگر آن لایه خراب باشد (کلمه‌ها بدونِ فاصله به هم
  /// چسبیده‌اند) یا خیلی کم‌متن باشد (بقیه‌ی صفحه عکس است — مثلاً فقط پانویس/حقوقِ نشر لایه‌ی متنی دارد)،
  /// صفحه رندر می‌شود و با OCR خوانده می‌شود تا متن و ترجمه‌ی کلِ صفحه بیاید، نه فقط همان تکه.
  Future<String> _pdfPageTextSmart(PdfDocHandle doc, int i) async {
    final layer = await doc.pageText(i);
    final trimmed = layer.trim();
    final spaceless = _pdfTextLooksSpaceless(trimmed);
    final sparse = trimmed.length < 400;
    if (!spaceless && !sparse) return layer;
    if (!spaceless && trimmed.isNotEmpty) {
      // لایه‌ی متنیِ غیرلاتین (فارسی/عربی/…) سالم است؛ OCRِ لاتین آن را خراب می‌کرد
      final lt = RegExp(r'\p{L}', unicode: true).allMatches(trimmed).length;
      final la = RegExp(r'[A-Za-z]').allMatches(trimmed).length;
      if (lt > 0 && la < lt * 0.5) return layer;
    }
    try {
      final ocr = _pdfOcr ??= await OcrSession.open(_readingLang());
      final base = await doc.renderPage(i, scale: 2.0);
      if (!mounted || _pdfDoc != doc) return layer;
      final o = (await ocr.recognize(base)).trim();
      if (o.isEmpty) return layer;
      if (spaceless) return o;
      return o.length > trimmed.length * 1.3 ? o : layer;
    } catch (_) {
      return layer;
    }
  }

  /// آیا متنِ لاتینِ استخراج‌شده «بدونِ فاصله» است؟ (میانگینِ طولِ کلمه‌ها غیرعادی بلند)
  bool _pdfTextLooksSpaceless(String t) {
    if (t.isEmpty) return false;
    final letters = RegExp(r'\p{L}', unicode: true).allMatches(t).length;
    if (letters < 30) return false;
    final latin = RegExp(r'[A-Za-z]').allMatches(t).length;
    if (latin < letters * 0.7) return false; // چینی/ژاپنی/فارسی… به‌طورِ طبیعی فاصله‌ی کم دارند
    var words = 0;
    for (final w in t.split(RegExp(r'\s+'))) {
      if (RegExp(r'[A-Za-z]').hasMatch(w)) words++;
    }
    if (words == 0) return false;
    return latin / words > 11.5;
  }

  Future<void> _importLink() async {
    var raw = _linkCtrl.text.trim();
    if (raw.isEmpty || _linkBusy) return;
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(raw)) {
      raw = 'https://$raw';
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      setState(() =>
          _importError = 'این لینک معتبر نیست — لطفاً آدرسِ کامل صفحه رو وارد کن');
      return;
    }
    if (RegExp(r'(^|\.)(youtube\.com|youtu\.be)$').hasMatch(uri.host)) {
      setState(() => _importError =
          'لینکِ یوتیوب پشتیبانی نمی‌شه — متنِ ویدیوها استخراج نمی‌شه.');
      return;
    }
    setState(() {
      _linkBusy = true;
      _importError = '';
    });
    if (!await FreeLimit.useOrBlock(Feature.storyImport)) { // 📥 ۲ بارِ رایگان
      if (mounted) setState(() => _linkBusy = false);
      return;
    }
    try {
      final dio = Dio(BaseOptions(
        responseType: ResponseType.plain,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
      ));
      var html = '';
      try {
        final r = await dio.get<String>(uri.toString());
        html = r.data ?? '';
      } catch (_) {
        // احتمالاً CORS — می‌ریم سراغ پراکسیِ بک‌اند
      }
      if (html.isEmpty) {
        final base = ref.read(aiSettingsProvider).baseUrl;
        await WorkerAuth.ensureFresh();
        final r = await dio.get<String>(
            '$base/api/fetch-url?url=${Uri.encodeComponent(uri.toString())}',
            options: Options(headers: WorkerAuth.headers));
        html = r.data ?? '';
      }
      var body = _extractMainBodyText(html);
      if (body.isEmpty) {
        if (mounted) {
          setState(() => _importError =
              'متنی از این صفحه استخراج نشد — شاید محتوای سایت با جاوااسکریپت ساخته می‌شه');
        }
        return;
      }
      if (!mounted) return;
      _importSource = 'link';
      final linkCapped = !ProStatus.isPro && body.length > kFreeImportChars;
      if (linkCapped) body = _freeCut(body);
      _importForReading(body,
          aiFirst: true, autoSave: true, preNote: linkCapped ? _freeCutNote : '');
      _linkCtrl.clear();
      setState(() => _showLink = false);
    } catch (_) {
      if (mounted) {
        setState(() => _importError =
            'این لینک قابلِ خوندن نبود — یا سایت اجازه‌ی دسترسی نمی‌ده، یا آدرس اشتباهه. از کپی/پیستِ متن استفاده کن.');
      }
    } finally {
      if (mounted) setState(() => _linkBusy = false);
    }
  }

  Future<void> _confirmDelete(SavedStory s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(context.l10n.story_delete_confirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.cancel_button),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.library_delete),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(storyLibraryProvider.notifier).remove(s.id);
  }

  // ───────────── UI ─────────────
  InputDecoration _fieldDeco(AppThemeColorsExt c, String hint) {
    OutlineInputBorder b(Color col) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: col),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: c.inkSoft.withOpacity(0.6), fontSize: 13),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      enabledBorder: b(c.cardBorder),
      focusedBorder: b(c.teal),
      disabledBorder: b(c.cardBorder),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_video != null && _openStoryId != _video!.storyId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _openStoryId != _video?.storyId) _stopVideo();
      });
    }
    final c = context.appColors;
    final sel = ref.watch(languageSelectionProvider);
    final stories = ref.watch(storyLibraryProvider);
    // برای بازسازیِ فهرستِ نتایجِ جستجو وقتی لغات ذخیره‌شده تغییر کنند
    ref.watch(savedWordsProvider);

    // اگه کاربر زبانِ مادری رو عوض کرد (و زبانِ ترجمه رو دستی انتخاب نکرده)
    ref.listen(languageSelectionProvider, (prev, next) {
      if (prev != null &&
          (prev.native != next.native ||
              prev.targets.join(',') != next.targets.join(','))) {
        _restartPdfTransIfOpen();
      }
    });
    ref.listen<PlaybackOrigin?>(tabRestoreProvider, (prev, next) {
      if (next != null) _applyPlayRestore(next);
    });
    ref.listen<StoryDraft?>(storyDraftProvider, (prev, next) {
      if (next == null) return;
      Future.microtask(() {
        if (mounted) _consumeDraft(next);
      });
    });

    final lang = _activeLang(sel.targets);
    final options = <String>[...sel.targets];
    if (options.isEmpty) options.add('en');
    if (!options.contains(lang)) options.add(lang);

    return HopePanel(
      contentDirection: uiContentDirection(context),
      title: context.l10n.story_builder_title,
      titleSize: 16,
      children: [
        _modeSwitch(c, stories.length),
        if (_showSaved)
          const SavedTab(embedded: true)
        else if (_showLibrary)
          ..._libraryChildren(c, stories)
        else if (_showImport) ...[
          // زیرتبِ ایمپورت: همان ویجت‌های قبلی، بدونِ هیچ تغییری در منطق
          _translationLangsCard(c),
          ..._importSection(c),
          if (_reading != null) _readingCard(c),
        ] else ...[
          TourTarget(id: 'st_settings', child: _settingsCard(c, lang, options)),
          TourTarget(id: 'st_words', child: _wordsCard(c, lang)),
          TourTarget(id: 'st_trans', child: _translationLangsCard(c)),
          TourTarget(id: 'st_generate', child: _generateButton(c, lang)),
          if (_error.isNotEmpty)
            Text(_error, style: TextStyle(color: c.rose, fontSize: 13)),
          if (_result != null) _resultCard(c, _result!),
          // اگر ایمپورتی وقتی کاربر در این تب بود تمام شد، خواندنش همین‌جا هم دیده می‌شود
          if (_reading != null) _readingCard(c),
        ],
      ],
    );
  }

  static const Map<String, String> _kImportLabels = {
    'fa': 'ایمپورت و خواندن',
    'en': 'Import & read',
    'es': 'Importar y leer',
    'de': 'Import & Lesen',
    'fr': 'Importer & lire',
    'ar': 'استيراد وقراءة',
  };

  String _importLabel(BuildContext context) =>
      _kImportLabels[Localizations.localeOf(context).languageCode] ??
      _kImportLabels['en']!;

  Widget _modeSwitch(AppThemeColorsExt c, int count) {
    // چهار حالت (کارت‌های آیکون‌دار، دو ردیف):
    // 0 = ساخت داستان، 1 = کتابخانه، 2 = ذخیره برای داستان بعدی، 3 = ایمپورت و خواندن
    final cur = _showLibrary ? 1 : (_showSaved ? 2 : (_showImport ? 3 : 0));
    // ترتیبِ نمایش: ساخت | ایمپورت | ذخیره‌شده‌ها | ذخیره برای داستان بعدی
    const order = [0, 3, 1, 2];
    final items = <FeatureCardItem>[
      FeatureCardItem(
        icon: Icons.auto_fix_high,
        imageAsset: 'assets/icons/sub_story.png',
        title: context.l10n.story_mode_create,
        subtitle: FeatureCardTexts.of(context, 'story_create'),
        ai: true,
      ),
      FeatureCardItem(
        icon: Icons.upload_file_outlined,
        imageAsset: 'assets/icons/story_import_read.png',
        title: _importLabel(context),
        subtitle: FeatureCardTexts.of(context, 'story_import'),
      ),
      FeatureCardItem(
        icon: Icons.local_library_outlined,
        imageAsset: 'assets/icons/story_saved.png',
        title: context.l10n.story_mode_saved_library,
        subtitle: FeatureCardTexts.of(context, 'story_library'),
        count: count > 0 ? count : null,
      ),
      FeatureCardItem(
        icon: Icons.bookmark_outline,
        imageAsset: 'assets/icons/story_next.png',
        title: context.l10n.story_mode_saved_words,
        subtitle: FeatureCardTexts.of(context, 'story_saved'),
      ),
    ];
    return TourTarget(
      id: 'st_modes',
      child: FeatureSwitchCards(
      items: items,
      selected: order.indexOf(cur),
      onSelect: (i) {
        final mode = order[i];
        setState(() {
          _showLibrary = mode == 1;
          _showSaved = mode == 2;
          _showImport = mode == 3;
          if (mode == 3) SpotlightTour.startImport(); // 🎓 بارِ اول: تورِ ایمپورت
          // هر بار که به «ساخت داستان» می‌آییم یا از آن می‌رویم، داستانِ قبلی پاک می‌شود
          _clearCreateView();
        });
      },
    ));
  }

  Widget _settingsCard(
      AppThemeColorsExt c, String lang, List<String> options) {
    Widget label(String t, {double top = 10}) => Padding(
          padding: EdgeInsets.only(top: top, bottom: 6),
          child: Text(t, style: TextStyle(color: c.inkSoft, fontSize: 12)),
        );

    return HopeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.story_lang_level_section,
              style: TextStyle(
                  color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (options.length > 1) ...[
            Text(
              context.l10n.story_lang_pick_hint,
              style: TextStyle(color: c.inkSoft, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final code in options)
                  HopeChoiceChip(
                    label: langDisplayName(context, code),
                    active: lang == code,
                    activeBorder: c.gold,
                    activeFill: c.goldSoft,
                    activeText: c.ink,
                    fontSize: 13,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    onTap: () => setState(() {
                      _storyLang = code;
                      _langTouched = true;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 6),
          ] else
            Text(
              context.l10n.story_lang_single_note(langDisplayName(context, lang)),
              style: TextStyle(color: c.inkSoft, fontSize: 12),
            ),
          label(context.l10n.story_level_label, top: 4),
          LevelChips(
            selected: _level,
            includeAll: false,
            wrap: true,
            onSelect: (lv) => setState(() => _level = lv),
          ),
          label(context.l10n.story_content_type_label),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _kContentTypes)
                HopeChoiceChip(
                  label: _contentLabel(context.l10n, t.key),
                  active: _contentType == t.key,
                  activeBorder: c.rose,
                  activeFill: c.rose,
                  activeText: Colors.white,
                  onTap: () => setState(() => _contentType = t.key),
                ),
            ],
          ),
          label(context.l10n.story_length_label),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in _kLengths)
                HopeChoiceChip(
                  label: _lengthLabel(context.l10n, l.key),
                  active: _length == l.key,
                  activeBorder: c.gold,
                  activeFill: c.gold,
                  activeText: Colors.white,
                  onTap: () => setState(() => _length = l.key),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wordsCard(AppThemeColorsExt c, String lang) {
    final matches = _matches(lang);
    return HopeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.story_words_section,
              style: TextStyle(
                  color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _custom,
                  enabled: !_translating,
                  style: TextStyle(color: c.ink, fontSize: 13),
                  onSubmitted: (_) => _addCustom(lang),
                  decoration: _fieldDeco(
                    c,
                    context.l10n.story_word_input_placeholder(langDisplayName(context, lang)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Opacity(
                opacity: _translating ? 0.6 : 1,
                child: Material(
                  color: c.gold,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _translating ? null : () => _addCustom(lang),
                    child: SizedBox(
                      width: 42,
                      height: 40,
                      child: Center(
                        child: _translating
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: c.headerTo,
                                ),
                              )
                            : Icon(Icons.add, size: 18, color: c.headerTo),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_note,
                        style: TextStyle(color: c.inkSoft, fontSize: 11)),
                  ),
                  if (_noteRaw.isNotEmpty)
                    InkResponse(
                      onTap: _noteBusy ? null : _refreshNote,
                      radius: 16,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: _noteBusy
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
                ],
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: c.ink, fontSize: 13),
            decoration: _fieldDeco(
              c,
              context.l10n.story_vocab_search_placeholder,
            ).copyWith(
              // ✕ سمتِ چپِ کادر
              prefixIcon: _query.text.isEmpty ||
                      Directionality.of(context) != TextDirection.ltr
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close, size: 16, color: c.inkSoft),
                      onPressed: () => setState(_query.clear),
                    ),
              suffixIcon: _query.text.isEmpty ||
                      Directionality.of(context) == TextDirection.ltr
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close, size: 16, color: c.inkSoft),
                      onPressed: () => setState(_query.clear),
                    ),
            ),
          ),
          if (matches.isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 140),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in matches)
                      GestureDetector(
                        onTap: () => _toggleWord(m.word),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: _words.contains(m.word)
                                ? c.goldSoft
                                : (m.saved ? Colors.white : c.paper),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _words.contains(m.word)
                                  ? c.gold
                                  : (m.saved ? c.teal : c.cardBorder),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (m.saved) ...[
                                Icon(Icons.bookmark, size: 12, color: c.teal),
                                const SizedBox(width: 4),
                              ],
                              Text(m.word,
                                  textDirection: autoDir(m.word),
                                  style:
                                      TextStyle(color: c.ink, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (_words.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.cardBorder)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in _words)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: c.gold,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(w,
                                  textDirection: autoDir(w),
                                  style: TextStyle(
                                      color: c.headerTo, fontSize: 12)),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => _toggleWord(w),
                                child: Icon(Icons.close,
                                    size: 13, color: c.headerTo),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setState(_words.clear),
                    child: Text(
                      context.l10n.clear_all_words,
                      style: TextStyle(
                        color: c.rose,
                        fontSize: 11,
                        decoration: TextDecoration.underline,
                        decorationColor: c.rose,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }


  // ───────────── کارتِ زبان‌های ترجمه‌ی همزمان (وصل به هدرِ زبان) ─────────────
  Widget _translationLangsCard(AppThemeColorsExt c) {
    final sel = ref.watch(languageSelectionProvider);
    final notifier = ref.read(languageSelectionProvider.notifier);
    final selected = sel.targets.toSet();
    void afterChange() {
      if (_reading != null) unawaited(_translateReading());
      _restartPdfTransIfOpen();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.paperDark.withOpacity(0.35),
        border: Border.all(color: c.cardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n.story_translate_langs_question,
            style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.7),
          ),
          Row(
            children: [
              HopeTextAction(
                label: context.l10n.select_all,
                color: c.teal,
                onTap: () {
                  final all = <String>[
                    ...sel.targets,
                    for (final l in kSupportedLanguages)
                      if (!sel.targets.contains(l.code)) l.code,
                  ];
                  unawaited(notifier.setTargets(all));
                  afterChange();
                },
              ),
              const SizedBox(width: 14),
              HopeTextAction(
                label: context.l10n.clear_all_words,
                color: c.rose,
                onTap: () {
                  // حداقل یک زبانِ مقصد باید بماند (مثلِ هدر)
                  if (sel.targets.isNotEmpty) {
                    unawaited(notifier.setTargets([sel.targets.first]));
                  }
                  afterChange();
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in kSupportedLanguages)
                HopeChoiceChip(
                  label: langDisplayName(context, l.code),
                  active: selected.contains(l.code),
                  activeBorder: c.gold,
                  activeFill: c.goldSoft,
                  activeText: c.ink,
                  fontSize: 13,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  onTap: () {
                    unawaited(notifier.toggleTarget(l.code));
                    afterChange();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// جابه‌جایی ترتیبِ ترجمه‌ها (با کشیدنِ برچسبِ زبان در متنِ داستان) — همان ترتیبِ هدر
  void _moveTransLang(String from, String to) {
    final t = ref.read(languageSelectionProvider).targets;
    final fi = t.indexOf(from);
    final ti = t.indexOf(to);
    if (fi < 0 || ti < 0 || fi == ti) return;
    unawaited(ref
        .read(languageSelectionProvider.notifier)
        .reorderTargets(fi, ti > fi ? ti + 1 : ti));
  }

  // ───────────── وارد کردنِ لینک / متن برای خوانش ─────────────
  Widget _importButton(AppThemeColorsExt c,
      {required String emoji, required String label, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: c.cardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                    color: c.teal, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryBtn(AppThemeColorsExt c, String label, VoidCallback? onTap,
      {bool busy = false}) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: c.gold,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy) ...[
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: c.headerTo),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(label,
                    style: TextStyle(
                        color: c.headerTo,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _pdfViewer(AppThemeColorsExt c) {
    final doc = _pdfDoc!;
    final i = _pdfIndex;
    final img = _pdfImages[i];
    final tImg = _pdfCurTransFor == i ? _pdfCurTrans : null;
    final orig = _pdfTexts[i] ?? '';
    final lang = _readingLang();
    final viewPageLang = _detectLang(orig, lang);
    final viewTargets =
        _effectiveTransLangs().where((l) => l != viewPageLang).toList();
    return HopeCard(
      padding: const EdgeInsets.fromLTRB(3, 10, 3, 10), // کناره‌ی کم‌تر = صفحه‌ی بزرگ‌تر
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$_pdfTitle — ${stTr(context, 'pageOf', n: i + 1, m: doc.pageCount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      color: c.ink, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              HopeTextAction(
                  label: stTr(context, 'close'), color: c.rose, onTap: _closePdfView),
            ],
          ),
          const SizedBox(height: 6),
          _pdfModeSelector(c),
          const SizedBox(height: 8),
          _pdfImagesBox(c, img, tImg, i),
          const SizedBox(height: 6),
          _pdfSaveRow(c, img, tImg, i),
          const SizedBox(height: 8),
          // دکمه‌های صفحه‌ی قبل/بعد درست زیرِ عکس (بدونِ نیاز به اسکرول)
          PdfPageNavBar(
            index: i,
            count: doc.pageCount,
            busy: _pdfPageBusy,
            onGo: (p) => _loadPdfPage(p),
          ),
          const SizedBox(height: 8),
          if (_pdfEngine != null)
            BookTranslateBar(
              key: ValueKey('bk-${identityHashCode(_pdfEngine)}'),
              engine: _pdfEngine!,
              currentPage: i,
              onJump: (p) => _loadPdfPage(p),
            ),
          const SizedBox(height: 6),
          if (viewTargets.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final l in viewTargets)
                    HopeChoiceChip(
                      label: langDisplayName(context, l),
                      active: (_pdfViewLang != null &&
                              viewTargets.contains(_pdfViewLang))
                          ? _pdfViewLang == l
                          : viewTargets.first == l,
                      activeBorder: c.gold,
                      activeFill: c.goldSoft,
                      activeText: c.ink,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      onTap: () {
                        setState(() => _pdfViewLang = l);
                        _restartPdfTransIfOpen();
                      },
                    ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          if (!_pdfTexts.containsKey(i))
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(stTr(context, 'reading'),
                      style: TextStyle(color: c.inkSoft, fontSize: 12)),
                ],
              ),
            )
          else if (orig.trim().isEmpty)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.goldSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                stTr(context, 'noText'),
                style: TextStyle(color: c.inkSoft, fontSize: 12),
              ),
            )
          else
            Builder(builder: (_) {
              final pageLang = _detectLang(orig, lang);
              return StoryReaderPanel(
                key: ValueKey('pdf-${_pdfTitle.hashCode}-$i'),
                aiPart: 'pdf',
                storyId: 'pdf${_pdfTitle.hashCode}-$i',
                freeAiOnly: true,
                title: stTr(context, 'pageText', n: i + 1),
                text: _chunkParas(orig),
                langCode: pageLang,
                targetLangs: _effectiveTransLangs()
                    .where((l) => l != pageLang)
                    .toList(),
                splitSentences: _splitSentences,
          onReorderLangs: _moveTransLang,
                // 🔖 همان دکمه‌ی ذخیره‌ی داستان‌ساز: کلِ PDF (متنِ همه‌ی صفحه‌ها + ترجمه) را در ذخیره‌شده‌ها می‌گذارد
                saved: _pdfStorySavedDoc == doc,
                onSave: _pdfSaving || _pdfStorySavedDoc == doc
                    ? null
                    : _savePdfWholeToStories,
              );
            }),
        ],
      ),
    );
  }

  // ───── ذخیره‌ی عکس / PDF ─────
  void _pdfSnack(String msg) {
    if (!mounted) return;
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(SnackBar(content: Text(msg)));
  }

  String get _pdfBaseName {
    var n = _pdfTitle.trim();
    if (n.toLowerCase().endsWith('.pdf')) n = n.substring(0, n.length - 4);
    n = n.replaceAll(RegExp(r'[\/:*?"<>|]'), '_');
    return n.isEmpty ? 'page' : n;
  }

  Widget _pdfSaveRow(
      AppThemeColorsExt c, Uint8List? img, Uint8List? tImg, int page) {
    final busy = _pdfSaving;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 6,
      children: [
        // فقط عکسِ ترجمه‌شده‌ی همین صفحه → گوشی
        HopeTextAction(
          icon: Icons.translate_rounded,
          label: busy ? stTr(context, 'saving') : stTr(context, 'saveTrans'),
          color: c.teal,
          onTap: busy ? null : () => _savePdfTranslatedImage(tImg, page),
        ),
        // عکسِ اصلی + عکسِ ترجمه + متنِ زیرش (و ترجمه‌اش) با هم، در یک عکس → گوشی
        HopeTextAction(
          icon: Icons.bookmark_add_rounded,
          label: busy ? stTr(context, 'saving') : stTr(context, 'saveBoth'),
          color: c.rose,
          onTap: busy ? null : () => _savePdfPageAll(img, tImg, page),
        ),
        HopeTextAction(
          icon: Icons.picture_as_pdf_rounded,
          label: busy ? stTr(context, 'savingPdf') : stTr(context, 'savePdf'),
          color: c.gold,
          onTap: busy ? null : _savePdfFile,
        ),
      ],
    );
  }

  /// «ذخیره‌ی ترجمه»: عکسِ ترجمه‌شده‌ی همین صفحه در گوشی.
  Future<void> _savePdfTranslatedImage(Uint8List? tImg, int page) async {
    if (_pdfDoc == null || _pdfSaving) return;
    setState(() => _pdfSaving = true);
    try {
      final bytes = tImg ?? await _pdfEngine?.imageFor(page);
      if (bytes == null) {
        _pdfSnack(stTr(context, 'transNotReady'));
        return;
      }
      final ok = await saveBytesToDevice(
        fileName: '${_pdfBaseName}_p${page + 1}_translated.png',
        bytes: bytes,
        ext: 'png',
      );
      if (ok) _pdfSnack(stTr(context, 'imgSaved'));
    } catch (_) {
      _pdfSnack(stTr(context, 'imgSaveFail'));
    } finally {
      if (mounted) setState(() => _pdfSaving = false);
    }
  }

  /// «ذخیره در داستان‌ساز»: متنِ همه‌ی صفحه‌های این PDFِ عکس‌دار (با OCR برای صفحه‌های عکسی) یک‌جا
  /// در «ذخیره‌شده‌ها» ذخیره می‌شود و ترجمه‌ی هر پاراگراف زیرِ آن می‌آید (مثلِ کپی/پیستِ متن).
  Future<void> _savePdfWholeToStories() async {
    final doc = _pdfDoc;
    if (doc == null || _pdfSaving) return;
    setState(() => _pdfSaving = true);
    _pdfSnack(stTr(context, 'readingAllPages'));
    try {
      final buf = StringBuffer();
      for (var p = 0; p < doc.pageCount; p++) {
        var t = _pdfTexts[p];
        if (t == null) {
          t = await _pdfPageTextSmart(doc, p);
          if (!mounted || _pdfDoc != doc) return;
          _pdfTexts[p] = t;
        }
        if (t.trim().isNotEmpty) {
          buf.write(t.trim());
          buf.write('\n\n');
        }
      }
      _pdfSnack('در حال ذخیره‌ی عکسِ صفحه‌ها…');
      final ok = await _saveTextAsStory(buf.toString(),
          title: _pdfBaseName,
          translate: true,
          imagePages: [for (var p = 0; p < doc.pageCount; p++) p]);
      if (ok && mounted) setState(() => _pdfStorySavedDoc = doc);
      _pdfSnack(ok
          ? stTr(context, 'textSavedAll')
          : stTr(context, 'noTextFound'));
    } catch (_) {
      _pdfSnack(stTr(context, 'saveTextFail'));
    } finally {
      if (mounted) setState(() => _pdfSaving = false);
    }
  }

  /// «ذخیره»: عکسِ اصلیِ صفحه + عکسِ ترجمه‌شده + متنِ استخراج‌شده و ترجمه‌اش، همه در «یک» عکس؛
  /// و همان متن (با ترجمه) در کتابخانه‌ی داستان‌ساز.
  Future<void> _savePdfPageAll(
      Uint8List? img, Uint8List? tImg, int page) =>
      withAiSection('pdf', () => _savePdfPageAllTagged(img, tImg, page));

  Future<void> _savePdfPageAllTagged(
      Uint8List? img, Uint8List? tImg, int page) async {
    final doc = _pdfDoc;
    if (doc == null || _pdfSaving) return;
    setState(() => _pdfSaving = true);
    try {
      final base = img ?? await doc.renderPage(page, scale: 2.0);
      final trans = tImg ?? await _pdfEngine?.imageFor(page);
      var text = _pdfTexts[page];
      text ??= await doc.pageText(page);
      final lang = _readingLang();
      final pageLang = _detectLang(text, lang);
      final targets =
          _effectiveTransLangs().where((l) => l != pageLang).toList();
      final target = targets.isEmpty
          ? null
          : ((_pdfViewLang != null && targets.contains(_pdfViewLang))
              ? _pdfViewLang!
              : targets.first);
      const rtlLangs = {'fa', 'ar', 'ur', 'he', 'ckb'};
      final paras = _chunkParas(text)
          .split(RegExp(r'\n\s*\n'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      var trs = List<String>.filled(paras.length, '');
      if (target != null && paras.isNotEmpty) {
        final svc = ref.read(translationServiceProvider);
        final ai = ref.read(aiSettingsProvider);
        trs = await runWithConcurrencyLimit<String, String>(
          paras,
          3,
          (p, _) async {
            try {
              return (await svc.translate(
                text: p,
                targetLang: target,
                sourceLang: pageLang,
                aiSettings: ai,
              ))
                  .trim();
            } catch (_) {
              return '';
            }
          },
        );
      }
      if (!mounted || _pdfDoc != doc) return;
      final png = await buildCombinedPageImage(
        orig: base,
        trans: trans,
        paragraphs: paras,
        translations: trs,
        srcRtl: rtlLangs.contains(pageLang),
        dstRtl: target != null && rtlLangs.contains(target),
        baseStyle: Theme.of(context).textTheme.bodyMedium,
      );
      final ok = await saveBytesToDevice(
        fileName: '${_pdfBaseName}_p${page + 1}.png',
        bytes: png,
        ext: 'png',
      );
      // همین صفحه (عکسِ اصلی + ترجمه + متن و ترجمه‌اش) در کتابخانه‌ی داستان‌ساز هم ذخیره می‌شود
      if (ok && (text.trim().isNotEmpty || trans != null)) {
        await _saveTextAsStory(
            text.trim().isNotEmpty ? text : '$_pdfBaseName — ${page + 1}',
            title: '$_pdfBaseName — صفحه‌ی ${page + 1}',
            translate: text.trim().isNotEmpty,
            imagePages: [page]);
      }
      if (ok) _pdfSnack(stTr(context, 'savedOk'));
    } catch (e) {
      _pdfSnack(stTr(context, 'saveFail'));
    } finally {
      if (mounted) setState(() => _pdfSaving = false);
    }
  }

  /// نمایشگرِ تمام‌صفحه (زومِ آزاد) با حالت‌های اصلی / ترجمه / متن
  void _openPdfFullscreen(String mode, int page) {
    showPdfFullscreen(
      context,
      orig: _pdfImages[page],
      trans: _pdfCurTransFor == page ? _pdfCurTrans : null,
      text: _pdfTexts[page] ?? '',
      title: '$_pdfTitle — صفحه‌ی ${page + 1}',
      initial: mode,
      onSaveText: () => _saveTextAsStory(_pdfTexts[page] ?? '',
          title: '$_pdfBaseName — صفحه‌ی ${page + 1}',
          translate: true,
          imagePages: [page]),
    );
  }

  /// «ذخیره‌ی متن»: متنِ استخراج‌شده‌ی همین صفحه (یا همه‌ی صفحه‌ها) در کتابخانه‌ی داستان‌ساز ذخیره می‌شود.
  Future<void> _savePdfTextToStories(int page) async {
    final doc = _pdfDoc;
    if (doc == null) return;
    var scope = 'page';
    if (doc.pageCount > 1) {
      final r = await _askChoice(stTr(context, 'whichText'), {
        'page': stTr(context, 'onlyThisPage'),
        'all': stTr(context, 'allPages'),
      });
      if (r == null) return;
      scope = r;
    }
    if (scope == 'page') {
      var t = _pdfTexts[page];
      t ??= await doc.pageText(page);
      final ok = await _saveTextAsStory(t,
          title: '$_pdfBaseName — صفحه‌ی ${page + 1}',
          translate: true,
          imagePages: [page]);
      _pdfSnack(ok
          ? stTr(context, 'textSavedPage')
          : stTr(context, 'noTextPage'));
      return;
    }
    setState(() => _pdfSaving = true);
    try {
      final buf = StringBuffer();
      for (var p = 0; p < doc.pageCount; p++) {
        final t = _pdfTexts[p] ?? await doc.pageText(p);
        if (!mounted || _pdfDoc != doc) return;
        if (t.trim().isNotEmpty) {
          buf.write(t.trim());
          buf.write('\n\n');
        }
      }
      final ok = await _saveTextAsStory(buf.toString(),
          title: _pdfBaseName,
          imagePages: [for (var p = 0; p < doc.pageCount; p++) p]);
      _pdfSnack(ok
          ? stTr(context, 'textSavedAll')
          : stTr(context, 'noTextFound'));
    } catch (e) {
      _pdfSnack(stTr(context, 'saveTextFail'));
    } finally {
      if (mounted) setState(() => _pdfSaving = false);
    }
  }

  Future<bool> _saveTextAsStory(String raw,
      {required String title,
      bool translate = false,
      List<int> imagePages = const []}) async {
    if (raw.trim().isEmpty) return false;
    final lang = _detectLang(raw, _readingLang());
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    // 🖼 عکسِ صفحه‌ها (اصلی + ترجمه‌شده) کنارِ متنِ داستان ذخیره می‌شود
    final images = imagePages.isEmpty
        ? const <String>[]
        : await _persistPdfPageImages(id, imagePages);
    final story = SavedStory(
      id: id,
      title: title,
      text: _chunkParas(raw),
      langCode: lang,
      level: _detectCefr(raw),
      contentType: 'reading',
      words: const [],
      createdAt: DateTime.now(),
      images: images,
      source: 'pdf',
    );
    ref.read(storyLibraryProvider.notifier).add(story);
    if (translate) unawaited(_translateStory(story, aiFirst: false)); // PDF/عکس: سیستمِ قبلی
    return true;
  }

  /// عکسِ اصلیِ صفحه‌ها (+ عکسِ ترجمه‌شده‌ی آن‌هایی که ترجمه‌شان آماده است) را روی دیسک می‌نویسد.
  /// نام‌های ذخیره‌شده را برمی‌گرداند (مثل o0, t0, o1 …).
  Future<List<String>> _persistPdfPageImages(String id, List<int> pages) async {
    final doc = _pdfDoc;
    if (doc == null) return const [];
    final out = <String>[];
    for (final p in pages) {
      if (p < 0 || p >= doc.pageCount) continue;
      try {
        final o = _pdfImages[p] ?? await doc.renderPage(p, scale: 2.0);
        if (!mounted || _pdfDoc != doc) break;
        if (await StoryPageStore.put(id, StoryPageStore.origName(p), o)) {
          out.add(StoryPageStore.origName(p));
        }
        final t = (_pdfCurTransFor == p ? _pdfCurTrans : null) ??
            await _pdfEngine?.imageFor(p);
        if (t != null &&
            await StoryPageStore.put(id, StoryPageStore.transName(p), t)) {
          out.add(StoryPageStore.transName(p));
        }
      } catch (_) {}
    }
    return out;
  }

  Future<String?> _askChoice(String title, Map<String, String> options) {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title, style: const TextStyle(fontSize: 15)),
        children: [
          for (final e in options.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, e.key),
              child: Text(e.value, style: const TextStyle(fontSize: 14)),
            ),
        ],
      ),
    );
  }

  /// ذخیره‌ی عکسِ همین صفحه (اصلی یا ترجمه‌شده، بسته به حالتِ نمایش)
  Future<void> _savePdfPageImage(
      Uint8List? img, Uint8List? tImg, int page) async {
    String which;
    if (_pdfMode == 'orig') {
      which = 'orig';
    } else if (_pdfMode == 'trans') {
      which = 'trans';
    } else {
      final r = await _askChoice(stTr(context, 'whichImage'),
          {'orig': stTr(context, 'imgOrig'), 'trans': stTr(context, 'imgTrans')});
      if (r == null) return;
      which = r;
    }
    final bytes = which == 'trans' ? tImg : img;
    if (bytes == null) {
      _pdfSnack(which == 'trans'
          ? stTr(context, 'transNotReady')
          : stTr(context, 'imgNotReady'));
      return;
    }
    try {
      final ok = await saveBytesToDevice(
        fileName:
            '${_pdfBaseName}_p${page + 1}${which == 'trans' ? '_translated' : ''}.png',
        bytes: bytes,
        ext: 'png',
      );
      if (ok) _pdfSnack(stTr(context, 'imgSaved'));
    } catch (e) {
      _pdfSnack(stTr(context, 'imgSaveFail'));
    }
  }

  /// ساختن و ذخیره‌ی PDF از همه‌ی صفحه‌ها (اصلی یا ترجمه‌شده)
  Future<void> _savePdfFile() async {
    final doc = _pdfDoc;
    if (doc == null || _pdfSaving) return;
    String which;
    if (_pdfMode == 'orig') {
      which = 'orig';
    } else if (_pdfMode == 'trans') {
      which = 'trans';
    } else {
      final r = await _askChoice(stTr(context, 'whichPdf'),
          {'trans': stTr(context, 'pdfTrans'), 'orig': stTr(context, 'pdfOrig')});
      if (r == null) return;
      which = r;
    }
    setState(() => _pdfSaving = true);
    try {
      final imgs = <Uint8List>[];
      var missing = 0;
      for (var p = 0; p < doc.pageCount; p++) {
        Uint8List? b;
        if (which == 'trans') {
          b = await _pdfEngine?.imageFor(p);
          if (b == null) missing++;
        }
        b ??= await doc.renderPage(p, scale: 2.0);
        imgs.add(b);
        if (!mounted || _pdfDoc != doc) return;
      }
      final pdf = await imagesToPdf(imgs);
      final ok = await saveBytesToDevice(
        fileName: '$_pdfBaseName${which == 'trans' ? '_translated' : ''}.pdf',
        bytes: pdf,
        ext: 'pdf',
      );
      if (ok) {
        _pdfSnack(missing > 0
            ? stTr(context, 'pdfSavedMissing', n: missing)
            : stTr(context, 'pdfSaved'));
      }
    } catch (e) {
      _pdfSnack(stTr(context, 'pdfFail'));
    } finally {
      if (mounted) setState(() => _pdfSaving = false);
    }
  }

  /// انتخابِ حالتِ نمایشِ صفحه: هر دو (اصلی بالا، ترجمه پایین) · فقط ترجمه · فقط اصلی.
  Widget _pdfModeSelector(AppThemeColorsExt c) {
    Widget seg(String mode, IconData icon, String label, {bool? active, String? goTo}) {
      final on = active ?? (_pdfMode == mode);
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _pdfMode = goTo ?? mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: on ? c.teal : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: on ? Colors.white : c.teal),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: on ? Colors.white : c.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.goldSoft.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.cardBorder),
      ),
      child: Row(
        children: [
          seg('both', Icons.view_agenda_outlined, stTr(context, 'segBoth')),
          // یک دکمه برای دو حالت: هر کلیک بین «دیدنِ ترجمه» و «دیدنِ اصلی» جابه‌جا می‌کند
          if (_pdfMode == 'trans')
            seg('trans', Icons.image_outlined, stTr(context, 'segSeeOrig'),
                active: true, goTo: 'orig')
          else
            seg('orig', Icons.translate_rounded, stTr(context, 'segSeeTrans'),
                active: _pdfMode == 'orig', goTo: 'trans'),
        ],
      ),
    );
  }

  /// عکسِ اصلیِ صفحه و/یا عکسِ ترجمه‌شده؛ هر دو قابل زوم و چرخش جداگانه (دو انگشت / دوبار لمس).
  Widget _pdfImagesBox(
      AppThemeColorsExt c, Uint8List? img, Uint8List? tImg, int page) {
    Widget frame(Widget child) => ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 120),
            decoration: BoxDecoration(border: Border.all(color: c.cardBorder)),
            child: child,
          ),
        );

    final orig = frame(img == null
        ? const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          )
        : ZoomablePageImage(
            bytes: img,
            label: stTr(context, 'segOrig'),
            accent: c.gold,
            controller: _pdfZoom,
            onExpand: () => _openPdfFullscreen('orig', page)));

    Widget trans() {
      if (tImg != null) {
        return frame(
            ZoomablePageImage(
                bytes: tImg,
                label: stTr(context, 'segTrans'),
                accent: c.teal,
                controller: _pdfZoomT,
                onExpand: () => _openPdfFullscreen('trans', page)));
      }
      final e = _pdfEngine;
      final st = e?.statusOf(page);
      final String msg;
      if (e == null) {
        msg = stTr(context, 'msgStart');
      } else if (st == PageStatus.working || (e.active && st == PageStatus.pending)) {
        msg = stTr(context, 'msgWorking');
      } else if (st == PageStatus.failed) {
        msg = stTr(context, 'msgFailed');
      } else if (st == PageStatus.empty) {
        msg = stTr(context, 'msgEmpty');
      } else {
        msg = stTr(context, 'msgNotReady');
      }
      return frame(Padding(
        padding: const EdgeInsets.all(22),
        child: Center(
          child: Text(msg,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
        ),
      ));
    }

    switch (_pdfMode) {
      case 'orig':
        return orig;
      case 'trans':
        return trans();
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [orig, const SizedBox(height: 8), trans()],
        );
    }
  }

  List<Widget> _importSection(AppThemeColorsExt c) {
    final L = context.l10n;
    final busyAny = _pdfReadBusy || _imgReadBusy || _pdfViewBusy;
    String lbl(bool busy, String idle) =>
        busy ? (_importProgress.isEmpty ? L.story_busy_processing : _importProgress) : idle;
    return [
      TourTarget(
        id: 'imp_pdf',
        child: _importButton(
          c,
          emoji: '📖',
          label: lbl(_pdfReadBusy, L.story_import_pdf),
          onTap: busyAny ? () {} : _importPdfForReading,
        ),
      ),
      TourTarget(
        id: 'imp_img',
        child: _importButton(
          c,
          emoji: '🖼️',
          label: lbl(_imgReadBusy, L.story_import_images),
          onTap: busyAny ? () {} : _importImagesForReading,
        ),
      ),
      TourTarget(
        id: 'imp_view',
        child: _importButton(
          c,
          emoji: '📑',
          label: _pdfViewBusy
              ? L.story_pdf_opening
              : L.story_pdf_view_btn,
          onTap: busyAny ? () {} : _openPdfView,
        ),
      ),
      if (_pdfDoc != null) _pdfViewer(c),
      TourTarget(
        id: 'imp_link',
        child: _importButton(
          c,
          emoji: '🔗',
          label: _showLink ? L.story_link_close : L.story_link_open,
          onTap: () => setState(() => _showLink = !_showLink),
        ),
      ),
      if (_showLink)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _linkCtrl,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              style: TextStyle(color: c.ink, fontSize: 13),
              decoration: _fieldDeco(c, 'https://example.com/article'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 4),
            Text(
              L.story_link_note,
              style: TextStyle(color: c.inkSoft, fontSize: 10.5),
            ),
            const SizedBox(height: 6),
            _primaryBtn(
              c,
              _linkBusy ? L.story_link_fetching : L.story_link_fetch_btn,
              _linkCtrl.text.trim().isEmpty || _linkBusy ? null : _importLink,
              busy: _linkBusy,
            ),
          ],
        ),
      TourTarget(
        id: 'imp_paste',
        child: _importButton(
          c,
          emoji: '📋',
          label: _showPaste ? L.story_paste_close : L.story_paste_open,
          onTap: () => setState(() => _showPaste = !_showPaste),
        ),
      ),
      if (_showPaste)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _pasteCtrl,
              minLines: 5,
              maxLines: 10,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: c.ink, fontSize: 13, height: 1.6),
              decoration: _fieldDeco(c, L.story_paste_hint),
              onChanged: (_) => _onPasteChanged(),
            ),
            const SizedBox(height: 6),
            _primaryBtn(
              c,
              '📖 ${L.story_prepare_reading}',
              _pasteCtrl.text.trim().isEmpty ? null : _importPasted,
            ),
          ],
        ),
      if (_importError.isNotEmpty)
        Text(_importError, style: TextStyle(color: c.rose, fontSize: 12)),
      const TourTarget(id: 'imp_srt', child: SrtTranslatorTool()),
    ];
  }

  Widget _generateButton(AppThemeColorsExt c, String lang) {
    final disabled = _words.isEmpty || _generating;
    return KeyedSubtree(
      key: _generateKey,
      child: Opacity(
      opacity: disabled ? 0.6 : 1,
      child: Material(
        color: c.gold,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: disabled ? null : () => _generateWithCoach(lang),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_generating)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: c.headerTo),
                  )
                else
                  Icon(Icons.auto_awesome, size: 18, color: c.headerTo),
                const SizedBox(width: 8),
                Text(
                  _generating
                      ? context.l10n.story_generating_btn
                      : context.l10n.story_generate_btn,
                  style: TextStyle(
                    color: c.headerTo,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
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

  Widget _resultCard(AppThemeColorsExt c, SavedStory s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _libPanel(c, s),
        if (_storyTranslating)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('در حال ترجمه‌ی داستان...',
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
          ),
      ],
    );
  }

  // ───────────── پنلِ داستانِ ذخیره‌شده (کتابخانه / نتیجه‌ی ساخت) ─────────────
  SavedStory? _libGet(String id) {
    for (final e in ref.read(storyLibraryProvider)) {
      if (e.id == id) return e;
    }
    return null;
  }

  void _libPut(SavedStory updated) {
    ref.read(storyLibraryProvider.notifier).update(updated);
    if (mounted && _result?.id == updated.id) {
      setState(() => _result = updated);
    }
  }

  void _libNotes(String id, String v) {
    final cur = _libGet(id);
    if (cur == null || cur.notes == v) return;
    _libPut(cur.copyWith(notes: v));
  }

  void _libEdit(String id, String t) {
    final cur = _libGet(id);
    if (cur == null) return;
    _libPut(cur.copyWith(
      text: t,
      langCode: _detectLang(t, cur.langCode),
      translations: const {},
    ));
  }

  // ───────────── 🔁 پاراگراف‌های ترجمه‌نشده (خالی) در داستانِ ذخیره‌شده ─────────────
  // وقتی داستان باز می‌شود، هر پاراگرافِ خالی یک‌بار دیگر ترجمه می‌شود؛ ولی فقط اگر Flag «تلاش شد»
  // اجازه بدهد (شکست → ۲ ساعت، شکستِ دوباره → ۲۴ ساعت؛ روی دیسک ذخیره است). نتیجه‌ها دسته‌ای و با یک
  // به‌روزرسانی اعمال می‌شوند (نه یکی‌یکی).
  final Set<String> _emptyRetryRunning = <String>{};

  Future<void> _retryEmptyParas(String id) =>
      withAiSection(aiPartOfSource(_libGet(id)?.source), () => _retryEmptyParasTagged(id));

  Future<void> _retryEmptyParasTagged(String id) async {
    if (!mounted || _emptyRetryRunning.contains(id)) return;
    final s0 = _libGet(id);
    if (s0 == null) return;
    final langs =
        _effectiveTransLangs().where((l) => l != s0.langCode).toList();
    final paras = _paras(s0);
    // فقط زبان‌هایی که قبلاً برای این داستان ترجمه شده (لیستشان هست) و بعضی پاراگراف‌هایشان خالی مانده
    final todo = <String, List<int>>{};
    for (final code in langs) {
      final list = s0.translations[code];
      if (list == null || list.isEmpty) continue;
      for (var i = 0; i < paras.length; i++) {
        final empty = i >= list.length || list[i].trim().isEmpty;
        if (!empty) continue;
        final key = RetryFlag.keyFor('story', paras[i], '$id|$code|$i');
        if (RetryFlag.blocked(key)) continue;
        todo.putIfAbsent(code, () => <int>[]).add(i);
      }
    }
    if (todo.isEmpty) return;
    _emptyRetryRunning.add(id);
    try {
      final svc = ref.read(translationServiceProvider);
      final ai = ref.read(aiSettingsProvider);
      final fills = <String, Map<int, String>>{};
      for (final e in todo.entries) {
        final code = e.key;
        final out = await runWithConcurrencyLimit<int, String>(
          e.value,
          3,
          (i, _) async {
            final p = paras[i];
            final key = RetryFlag.keyFor('story', p, '$id|$code|$i');
            var r = '';
            try {
              r = _okTr(
                  p,
                  await svc.translate(
                    text: p,
                    targetLang: code,
                    sourceLang: s0.langCode,
                    aiSettings: ai,
                  ),
                  code,
                  s0.langCode);
            } catch (_) {
              r = '';
            }
            if (r.isEmpty) {
              RetryFlag.failed(key);
            } else {
              RetryFlag.succeeded(key);
            }
            return r;
          },
        );
        final m = <int, String>{};
        for (var k = 0; k < e.value.length; k++) {
          if (out[k].isNotEmpty) m[e.value[k]] = out[k];
        }
        if (m.isNotEmpty) fills[code] = m;
      }
      if (!mounted || fills.isEmpty) return;
      // داستان ممکن است در این فاصله عوض شده باشد؛ نسخه‌ی تازه را بخوان و فقط جاهای هنوز-خالی را پر کن
      final cur = _libGet(id);
      if (cur == null || cur.text != s0.text) return;
      final map = <String, List<String>>{
        for (final e in cur.translations.entries)
          e.key: List<String>.from(e.value),
      };
      var changed = false;
      for (final e in fills.entries) {
        final list = map.putIfAbsent(e.key, () => <String>[]);
        e.value.forEach((i, t) {
          while (list.length <= i) {
            list.add('');
          }
          if (list[i].trim().isEmpty) {
            list[i] = t;
            changed = true;
          }
        });
      }
      if (changed) _libPut(cur.copyWith(translations: map));
    } finally {
      _emptyRetryRunning.remove(id);
    }
  }

  void _libParaTr(String id, String lang, int idx, String t) {
    final cur = _libGet(id);
    if (cur == null) return;
    final map = <String, List<String>>{
      for (final e in cur.translations.entries)
        e.key: List<String>.from(e.value),
    };
    final list = map.putIfAbsent(lang, () => <String>[]);
    while (list.length <= idx) {
      list.add('');
    }
    list[idx] = t;
    _libPut(cur.copyWith(translations: map));
  }

  // ───────────── 👑 متنِ ویدیو (فقط مدیر) ─────────────
  bool _isAdmin = false;
  DateTime? _adminCheckedAt;
  final Set<String> _capBusy = <String>{};

  void _checkAdmin() {
    if (_isAdmin) return;
    final now = DateTime.now();
    if (_adminCheckedAt != null && now.difference(_adminCheckedAt!).inMinutes < 2) return;
    _adminCheckedAt = now;
    CommunityApi.isAdmin().then((v) {
      if (v && mounted) setState(() => _isAdmin = true);
    }).catchError((_) {});
  }

  Future<void> _fetchTranscript(SavedStory s, String videoId) async {
    if (_capBusy.contains(s.id)) return;
    setState(() => _capBusy.add(s.id));
    var error = '';
    try {
      final res = await NativeBridge.instance.ytCaptions(videoId: videoId);
      final body = transcriptFromCues(res['cues']);
      final cur = _libGet(s.id);
      if (body.isEmpty) {
        error = (res['error'] ?? '').toString();
        if (error.isEmpty) error = 'empty';
      } else if (cur != null && mounted) {
        final lang = (res['lang'] ?? '').toString().split('-').first.toLowerCase();
        _libPut(cur.copyWith(
          text: '${splitVideoText(cur.text).$1}\n\n$body',
          langCode: lang.isEmpty ? cur.langCode : lang,
          translations: const {},
        ));
        _openStoryId = s.id;
      }
    } catch (e) {
      error = '$e';
    }
    if (!mounted) return;
    setState(() => _capBusy.remove(s.id));
    if (error.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error == 'no_captions'
            ? 'این ویدیو زیرنویس ندارد'
            : 'زیرنویس دریافت نشد: $error'),
      ));
    }
  }

  // ───────────── 👑 صدای اصلیِ ویدیو ─────────────
  VideoAudioController? _video;

  void _stopVideo({bool rebuild = true}) {
    final v = _video;
    if (v == null) return;
    _video = null;
    final audio = ref.read(storyUserAudioProvider.notifier);
    if (identical(audio.state, v)) {
      ref.read(storyPlaybackModeProvider.notifier).state = 'tts';
      audio.state = null;
    }
    if (rebuild && mounted) setState(() {});
    // بعد از بازسازی، تا شنونده‌های قبلی جدا شده باشند
    WidgetsBinding.instance.addPostFrameCallback((_) => v.dispose());
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _startVideo(SavedStory s, String videoId) async {
    if (_capBusy.contains(s.id)) return;
    _stopVideo();
    setState(() => _capBusy.add(s.id));
    Object? cues;
    var error = '';
    try {
      final res = await NativeBridge.instance.ytCaptions(videoId: videoId);
      cues = res['cues'];
      error = (res['error'] ?? '').toString();
    } catch (e) {
      error = '$e';
    }
    if (!mounted) return;
    setState(() => _capBusy.remove(s.id));
    final cur = _libGet(s.id);
    if (cur == null || _openStoryId != s.id) return;
    final v = VideoAudioController(
      storyId: s.id,
      videoId: videoId,
      cues: cues,
      sentences: _sentencesOf(splitVideoText(cur.text).$2),
      prefs: ref.read(sharedPrefsProvider),
      langCode: cur.langCode,
      onClose: _stopVideo,
      onError: (code) {
        _stopVideo();
        _videoMessage(code == 101 || code == 150
            ? 'صاحبِ این ویدیو پخش داخلِ برنامه‌های دیگر را بسته است'
            : 'ویدیو پخش نشد (خطای $code)');
      },
    );
    // بدونِ زمان‌بندی هم پخش می‌شود؛ فقط هایلایت و پرش روی جمله‌ها ندارد
    if (!v.matched) {
      _videoMessage(error.isEmpty
          ? 'زمانِ جمله‌ها با متن جور نشد؛ فقط صدا پخش می‌شود'
          : 'زمانِ جمله‌ها دریافت نشد؛ فقط صدا پخش می‌شود');
    }
    ref.read(storyPlaybackModeProvider.notifier).state = 'user';
    ref.read(storyUserAudioProvider.notifier).state = v;
    setState(() => _video = v);
    v.show(context);
  }

  void _videoMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// دکمه‌ی زیرِ کارتِ لینک‌دار: «ذخیره‌ی زیرنویس» یا (اگر متن ذخیره شده) «متن / بستن».
  Widget _transcriptButton(AppThemeColorsExt c, SavedStory s, String link) {
    _checkAdmin();
    if (!_isAdmin) return const SizedBox.shrink();
    final hasText = splitVideoText(s.text).$2.isNotEmpty;
    final videoId = youtubeIdOf(link);
    if (!hasText && videoId == null) return const SizedBox.shrink();
    final open = _openStoryId == s.id;
    final busy = _capBusy.contains(s.id);
    final playing = _video?.storyId == s.id;
    final textButton = Align(
      alignment: AlignmentDirectional.centerStart,
      child: HopeTextAction(
        label: busy
            ? '⏳ در حال دریافت زیرنویس…'
            : hasText
                ? (open ? '▲ بستن متن' : '📖 متن ویدیو')
                : '📝 ذخیره‌ی زیرنویس',
        color: c.teal,
        onTap: () {
          if (busy) return;
          if (hasText) {
            if (playing) _stopVideo();
            setState(() => _openStoryId = open ? null : s.id);
          } else {
            unawaited(_fetchTranscript(s, videoId!));
          }
        },
      ),
    );
    if (!open || !hasText || busy || videoId == null) return textButton;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        textButton,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: HopeTextAction(
            label: playing ? '⏹ توقفِ صدای ویدیو' : '🎧 صدای اصلیِ ویدیو',
            color: c.teal,
            onTap: () {
              if (playing) {
                _stopVideo();
              } else {
                unawaited(_startVideo(s, videoId));
              }
            },
          ),
        ),
      ],
    );
  }

  // متنِ بدونِ سرصفحه‌ی لینک؛ کش می‌شود تا با هر build رشته‌ی تازه ساخته نشود.
  final Map<String, (String, SavedStory)> _videoViews = {};
  Widget _videoPanel(AppThemeColorsExt c, SavedStory s) {
    final parts = splitVideoText(s.text);
    final hit = _videoViews[s.id];
    final body = hit != null && identical(hit.$1, s.text) ? hit.$2.text : parts.$2;
    final view = s.copyWith(text: body);
    _videoViews[s.id] = (s.text, view);
    return _libPanel(c, view, header: parts.$1);
  }

  Widget _libPanel(AppThemeColorsExt c, SavedStory s, {String? header}) {
    // متنِ ویدیو ویرایش شد → زمانِ جمله‌ها دوباره حساب شود
    if (_video?.storyId == s.id) _video!.updateSentences(_sentencesOf(s.text));
    // زبان‌های ترجمه = انتخابِ فعلیِ کاربر (زبانِ مادری/کارتِ زبان‌های ترجمه)؛
    // قبلاً اگر داستان ترجمه‌ی ذخیره‌شده داشت، فقط همان زبان‌های قدیمی نشان داده می‌شد
    // و زبانِ جدید هیچ‌وقت نمی‌آمد. اگر انتخابی نبود، به زبان‌های ذخیره‌شده برمی‌گردد.
    final effLangs = _effectiveTransLangs().where((l) => l != s.langCode);
    final langs = (effLangs.isNotEmpty
            ? effLangs.toList()
            : s.translations.keys.where((l) => l != s.langCode).toList())
        .toList();
    final video = _video?.storyId == s.id ? _video : null;
    final bar = video == null ? _audioBar(s) : const SizedBox.shrink();
    final ctrl = video ?? _audioCtrls[s.id];
    // کتاب‌های بلند صفحه‌صفحه نشان داده می‌شوند؛ ساختنِ هزاران پاراگراف یک‌جا UI را قفل می‌کرد
    final allParas = _paras(s);
    final bigBook = allParas.length > _kLibParaPage + 10;
    final shown = bigBook
        ? ((_libVisible[s.id] ?? _kLibParaPage) > allParas.length
            ? allParas.length
            : (_libVisible[s.id] ?? _kLibParaPage))
        : allParas.length;
    final panel = StoryReaderPanel(
      key: ValueKey('lib-${s.id}'),
      aiPart: aiPartOfSource(s.source),
      storyId: s.id,
      title: s.title,
      text: bigBook ? allParas.take(shown).join('\n\n') : s.text,
      fullText: s.text,
      langCode: s.langCode,
      targetLangs: langs,
      paraTranslations: s.translations,
      highlightWords: s.words,
      dialogue: s.contentType == 'conversational', // 🎭 دو صدا (مرد/زن)
      enablePractice: true,
      level: s.level,
      onLevelUp: (lv) => setState(() => _level = lv),
      splitSentences: _splitSentences,
      onReorderLangs: _moveTransLang,
      audio: ctrl,
      audioBar: bar,
      saved: true,
      onSave: () {},
      onTextEdited: (t) =>
          _libEdit(s.id, header == null ? t : '$header\n\n$t'),
      notes: s.notes,
      onNotesChanged: (v) => _libNotes(s.id, v),
      onParagraphRetranslated: (lang, idx, t) =>
          _libParaTr(s.id, lang, idx, t),
    );
    final pagePics = s.images.isEmpty
        ? null
        : StoryPageImages(
            key: ValueKey('pics-${s.id}'),
            storyId: s.id,
            title: s.title,
            images: s.images,
            colors: c,
          );
    if (!bigBook || shown >= allParas.length) {
      if (pagePics == null) return panel;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [panel, pagePics],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel,
        if (pagePics != null) pagePics,
        Center(
          child: HopeTextAction(
            label: 'نمایش بیشتر ($shown از ${allParas.length} پاراگراف)',
            color: c.teal,
            onTap: () => setState(
                () => _libVisible[s.id] = shown + _kLibParaPage),
          ),
        ),
      ],
    );
  }

  Widget _storyBody(AppThemeColorsExt c, String text,
      [Map<String, List<String>> translations = const {}, String? storyKey]) {
    final tp = ref.watch(textPrefsProvider);
    final ctrl = storyKey == null ? null : _audioCtrls[storyKey];
    if (ctrl == null) {
      return _storyBodyInner(c, tp, text, translations, null, storyKey);
    }
    // وقتی صدا وصل است، با هر تغییرِ خطِ فعال بدنه دوباره ساخته می‌شود (هایلایت + اسکرول)
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) => _storyBodyInner(
          c, tp, text, translations, ctrl.hasAudio ? ctrl : null, storyKey),
    );
  }

  Widget _storyBodyInner(AppThemeColorsExt c, TargetTextPrefs tp, String text,
      Map<String, List<String>> translations,
      StoryAudioController? audio, String? storyKey) {
    final paras = text
        .split(RegExp(r'\n\s*\n'))
        .where((p) => p.trim().isNotEmpty)
        .toList();
    // ✅ تنظیماتِ «اندازه و بولدِ متن»
    final boldText = tp.bold == TargetBoldMode.both || tp.bold == TargetBoldMode.text;
    final boldTr = tp.bold == TargetBoldMode.both || tp.bold == TargetBoldMode.translation;

    // ریسه‌های قبلیِ تپِ همین بدنه دور ریخته می‌شن (با هر ساختِ دوباره تازه ساخته می‌شن)
    final recKey = storyKey ?? '_';
    final recs = _tapRecs.putIfAbsent(recKey, () => <TapGestureRecognizer>[]);
    for (final r in recs) {
      r.dispose();
    }
    recs.clear();

    final keys = storyKey == null
        ? null
        : (_paraKeys[storyKey] = List.generate(paras.length, (_) => GlobalKey()));

    // پاراگرافِ شاملِ جمله‌ی فعال (برای اسکرولِ خودکار)
    int activeParaIdx = -1;
    var sentCounter = 0;
    final paraSents = <List<String>>[];
    for (var i = 0; i < paras.length; i++) {
      final ss = audio == null ? const <String>[] : _splitSentences(paras[i].trim());
      paraSents.add(ss);
      if (audio != null &&
          activeParaIdx < 0 &&
          audio.activeIndex < sentCounter + ss.length) {
        activeParaIdx = i;
      }
      sentCounter += ss.length;
    }
    if (audio != null && storyKey != null && activeParaIdx >= 0 &&
        keys != null &&
        _lastScrolled[storyKey] != audio.activeIndex) {
      final was = _lastScrolled[storyKey];
      _lastScrolled[storyKey] = audio.activeIndex;
      // فقط وقتی واقعاً در حالِ پخش/ناوبری هستیم (نه اولین ساخت)
      if (was != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = keys[activeParaIdx].currentContext;
          if (ctx != null && ctx.mounted) {
            Scrollable.ensureVisible(ctx,
                alignment: 0.25,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut);
          }
        });
      }
    }

    Widget paraText(int i) {
      final baseStyle = TextStyle(
        color: c.ink,
        fontSize: 14 * tp.scaleFactor,
        height: 1.9,
        fontWeight: boldText ? FontWeight.w700 : FontWeight.w400,
      );
      if (audio == null) {
        return Text(paras[i].trim(),
            textDirection: autoDir(paras[i]), style: baseStyle);
      }
      var before = 0;
      for (var k = 0; k < i; k++) {
        before += paraSents[k].length;
      }
      final spans = <InlineSpan>[];
      for (var k = 0; k < paraSents[i].length; k++) {
        final gi = before + k;
        final rec = TapGestureRecognizer()..onTap = () => audio.setActiveLine(gi);
        recs.add(rec);
        final on = gi == audio.activeIndex;
        spans.add(TextSpan(
          text: '${paraSents[i][k]}${k == paraSents[i].length - 1 ? '' : ' '}',
          recognizer: rec,
          style: on
              ? TextStyle(
                  backgroundColor: c.gold.withOpacity(0.28),
                  fontWeight: FontWeight.w700)
              : null,
        ));
      }
      return Text.rich(TextSpan(children: spans, style: baseStyle),
          textDirection: autoDir(paras[i]));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paras.length; i++)
          Padding(
            key: keys?[i],
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                paraText(i),
                for (final e in translations.entries)
                  if (i < e.value.length && e.value[i].trim().isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        e.value[i].trim(),
                        textDirection: dirFor(e.key),
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 13 * tp.scaleFactor,
                          height: 1.8,
                          fontWeight: boldTr ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }

  /// چیپ‌های «ویدیو / داستان / متن» — لمسِ دوباره = برگشت به همه
  Widget _kindChips(AppThemeColorsExt c, String ui) {
    final fa = ui == 'fa' || ui == 'ar';
    final items = <(String, String, String)>[
      ('video', '▶️', fa ? 'ویدیو' : 'Video'),
      ('story', '📖', fa ? 'داستان' : 'Story'),
      ('text', '📝', fa ? 'متن' : 'Text'),
      ('grammar', '🔤', fa ? 'گرامر' : 'Grammar'), // فقط گرامرهای ذخیره‌شده از جامعه
    ];
    // 🖼 آیکونِ آمادهٔ هر نوع
    const kindImg = {
      'video': 'assets/icons/topic_src_video.png',
      'story': 'assets/icons/story_create.png',
      'text': 'assets/icons/topic_p_texts.png',
    };
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: GestureDetector(
                onTap: () => setState(
                    () => _libKind = _libKind == it.$1 ? null : it.$1),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _libKind == it.$1 ? c.gold : Colors.white,
                    border: Border.all(
                        color: _libKind == it.$1 ? c.gold : c.cardBorder),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (kindImg[it.$1] == null)
                        Icon(Icons.text_format,
                            size: 26,
                            color: _libKind == it.$1 ? Colors.white : c.gold)
                      else
                        Image.asset(
                          kindImg[it.$1]!,
                          width: 28,
                          height: 28,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(it.$2),
                        ),
                      const SizedBox(width: 6),
                      Text(
                        it.$3,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _libKind == it.$1 ? Colors.white : c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── کتابخانه‌ی من ─────────────
  List<Widget> _libraryChildren(
      AppThemeColorsExt c, List<SavedStory> stories) {
    // 🔤 چیپِ «گرامر»: فقط گرامرهایی که از جامعه ذخیره شده‌اند (بدونِ دکمه‌ی اشتراک)
    if (_libKind == 'grammar') {
      return [
        _kindChips(c, Localizations.localeOf(context).languageCode),
        const SizedBox(height: 10),
        const SavedCommunityGrammarList(),
      ];
    }
    final hasCmGrammar =
        ref.read(grammarNotesProvider).any((n) => n.id.startsWith('cm:'));
    final q = _libSearch.text.trim().toLowerCase();
    final shown = stories.where((s) {
      if (_libFavOnly && stories.length > 1 && !s.favorite) return false;
      if (_libLevels.isNotEmpty && !_libLevels.contains(s.level)) return false;
      if (_libKind != null && storyKindOf(s) != _libKind) return false;
      if (q.isEmpty) return true;
      return s.title.toLowerCase().contains(q) ||
          _lowerText(s).contains(q) ||
          s.words.any((w) => w.toLowerCase().contains(q));
    }).toList();

    // 🗂 کارت‌های موضوعی؛ هنگامِ جستجو یا «علاقه‌مندی‌ها» فهرستِ ساده نشان داده می‌شود
    final flat = q.isNotEmpty || _libFavOnly;
    final keys = {for (final s in shown) s.id: storyCardKey(s)};
    final counts = <String, int>{};
    for (final k in keys.values) {
      counts[k] = (counts[k] ?? 0) + 1;
    }
    // «همه» = همه‌ی داستان‌ها بدونِ دسته‌بندی
    final allOpen = !flat && _libTopic == kTopicAllKey && shown.isNotEmpty;
    final openTopic = allOpen
        ? kTopicAllKey
        : (!flat && counts.containsKey(_libTopic) ? _libTopic : null);
    final listed = (flat || allOpen)
        ? shown
        : [for (final s in shown) if (keys[s.id] == openTopic) s];
    // 🕒 جدیدترین‌ها بالا: آخرین زمانِ افزوده‌شدنِ هر کارت
    final topicRecent = <String, DateTime>{};
    for (final s in shown) {
      final k = keys[s.id]!;
      final cur = topicRecent[k];
      if (cur == null || s.createdAt.isAfter(cur)) topicRecent[k] = s.createdAt;
    }
    final ui = Localizations.localeOf(context).languageCode;
    final kindChips = _kindChips(c, ui);
    final gridShown = stories.isNotEmpty &&
        shown.isNotEmpty &&
        !flat &&
        openTopic == null;

    return [
      if (stories.length > 1)
        Row(
          children: [
            Expanded(
              child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: c.cardBorder),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, size: 15, color: c.inkSoft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _libSearch,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: c.ink, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: context.l10n.library_search_placeholder,
                        hintStyle: TextStyle(
                            color: c.inkSoft.withOpacity(0.6), fontSize: 13),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_libSearch.text.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(_libSearch.clear),
                      child: Icon(Icons.close, size: 15, color: c.inkSoft),
                    ),
                ],
              ),
            ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: context.l10n.library_favorite_aria,
              child: InkWell(
                onTap: () => setState(() => _libFavOnly = !_libFavOnly),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _libFavOnly ? const Color(0x33F5C518) : Colors.white,
                    border: Border.all(
                        color: _libFavOnly ? const Color(0xFFF5C518) : c.cardBorder),
                  ),
                  child: Icon(
                    _libFavOnly ? Icons.star : Icons.star_border,
                    size: 20,
                    color: _libFavOnly ? const Color(0xFFF5C518) : c.inkSoft,
                  ),
                ),
              ),
            ),
          ],
        ),
      // سطح‌ها همیشه نشان داده می‌شوند (مثل LevelFilterRow در Hope)
      LevelChipsMulti(
        selected: _libLevels,
        onChanged: (v) => setState(() => _libLevels = v),
      ),
      // چیپ‌های نوع (ویدیو/داستان/متن): کنارِ آیکونِ کارت‌ها؛ اگر کارت‌ها دیده نمی‌شوند جدا
      if ((stories.length > 1 || hasCmGrammar) && !gridShown) kindChips,
      if (stories.isEmpty)
        HopeEmptyText(context.l10n.library_empty)
      else if (shown.isEmpty)
        HopeEmptyText(context.l10n.reader_nothing_found)
      else if (!flat && openTopic == null)
        TopicCardGrid(
          scope: 'story',
          art: _libKind != 'video',
          toolbar: kindChips,
          groups: {
            for (final k in counts.keys)
              k: [
                for (final s in shown)
                  if (keys[s.id] == k)
                    (
                      id: s.id,
                      sentences:
                          sentenceCount(s.id, s.text.length, () => s.text),
                    ),
              ],
          },
          recent: topicRecent,
          onOpenAll: () => setState(() => _libTopic = kTopicAllKey),
          onOpen: (k) => setState(() => _libTopic = k),
        )
      else ...[
        if (openTopic != null)
          Row(children: [
            // 🗂 کارتیِ دوستونه ⇄ ردیفی (همان کلیدِ سراسریِ cardViewProvider)
            const CardViewToggle(scope: 'story'),
            Expanded(
              child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _libTopic = null;
                _openStoryId = null;
              }),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(
                  openTopic == kTopicAllKey
                      ? '🗂️ ${context.l10n.review_filter_all} (${listed.length})'
                      : '${storyCardInfo(openTopic).emoji} ${storyCardInfo(openTopic).label(ui)} (${listed.length})'),
            ),
          )),
          ]),
        // ⚡ هر کارت یک فرزندِ جدا در لیستِ اسکرول است و فقط وقتی روی صفحه می‌آید ساخته
        // می‌شود (قبلاً همه‌ی کارت‌ها یک‌جا در یک Column ساخته می‌شدند → کندی با ۴۰+ متن).
        ..._libItems(
          c,
          listed,
          grid: !flat &&
              openTopic != null &&
              ref.watch(cardViewForProvider('story')) == CardViewMode.grid,
        ),
      ],
    ];
  }

  // ───────────── نمایشِ محتوای خودِ کاربر داخلِ یک موضوع ─────────────
  /// grid = کارتیِ دوستونه (بندانگشتیِ ویدیو بالا) ، وگرنه همان ردیف‌های قبلی.
  /// داستان/متنی که باز شده (پنلِ خواندن) تمام‌عرض می‌شود و بعدش دوباره دوستونه.
  List<Widget> _libItems(AppThemeColorsExt c, List<SavedStory> listed,
      {required bool grid}) {
    Widget single(SavedStory s) => RepaintBoundary(
          key: ValueKey('lib-card-${s.id}'),
          child: Builder(builder: (_) => _storyCard(c, s)),
        );
    if (!grid) return [for (final s in listed) single(s)];

    Widget pair(SavedStory a, SavedStory? b) => RepaintBoundary(
          key: ValueKey('lib-row-${a.id}'),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _storyGridCard(c, a)),
                const SizedBox(width: 10),
                Expanded(
                    child: b == null
                        ? const SizedBox.shrink()
                        : _storyGridCard(c, b)),
              ],
            ),
          ),
        );

    final out = <Widget>[];
    SavedStory? pending;
    for (final s in listed) {
      final expanded =
          (_linkOf(s) == null || _isAdmin) && _openStoryId == s.id;
      if (expanded) {
        if (pending != null) {
          out.add(pair(pending, null));
          pending = null;
        }
        out.add(single(s));
      } else if (pending == null) {
        pending = s;
      } else {
        out.add(pair(pending, s));
        pending = null;
      }
    }
    if (pending != null) out.add(pair(pending, null));
    return out;
  }

  /// 🃏 کارتِ فشرده‌ی دوستونه: ویدیو = بندانگشتی ۱۶:۹ ، داستان/متن = کادرِ آیکون‌دار.
  Widget _storyGridCard(AppThemeColorsExt c, SavedStory s) {
    final link = _linkOf(s);
    final isText = storyKindOf(s) == 'text';
    final tone = Color(storyCardInfo(storyCardKey(s)).color);

    Widget gi(IconData i, VoidCallback f, Color col) => GestureDetector(
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(i, size: 18, color: col),
          ),
        );

    return Consumer(
      builder: (_, r, __) {
        final read = watchTopicItemRead(r, 'story', s.id);
        var t = s.title.trim();
        if (link != null &&
            (t.isEmpty ||
                RegExp(r'^https?://', caseSensitive: false).hasMatch(t))) {
          t = r.watch(linkPreviewProvider(link)).valueOrNull?.title ??
              (t.isEmpty ? link : t);
        }
        return HopeCard(
          padding: const EdgeInsets.all(8),
          radius: 14,
          background: read ? c.surfaceRead : null,
          borderColor: read ? const Color(0xFFE3D2A2) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                  onTap: () {
                    markTopicItemRead(ref, 'story', s.id, [storyCardKey(s)]);
                    if (link != null) {
                      _openLink(link);
                    } else {
                      setState(() => _openStoryId = s.id);
                      unawaited(_retryEmptyParas(s.id));
                    }
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (link != null)
                        AspectRatio(
                          aspectRatio: 16 / 9,
                          child: FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: LinkThumb(
                              url: link,
                              icon: _linkIcon(link),
                              color: tone,
                              width: 240,
                              height: 135,
                              showPlay: youtubeIdOf(link) != null,
                            ),
                          ),
                        )
                      else if (s.source == 'lens' &&
                          storyTopicImageFor(storyCardKey(s)) != null)
                        // 🔍 متنِ ذره‌بین: فقط آیکونِ موضوعیِ آماده
                        SizedBox(
                          height: 64,
                          child: Image.asset(
                              storyTopicImageFor(storyCardKey(s))!),
                        )
                      else
                        StoryCover(
                          title: t,
                          background: c.goldSoft,
                          iconColor: c.gold,
                          icon: isText
                              ? Icons.description_outlined
                              : Icons.menu_book_outlined,
                        ),
                      const SizedBox(height: 6),
                      Text(
                        t,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(t),
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        link != null
                            ? '${_sourceOf(s)} · ${langDisplayName(context, s.langCode)}'
                            : '${langDisplayName(context, s.langCode)} · ${s.level}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: link != null ? c.gold : c.inkSoft,
                          fontSize: 10.5,
                          fontWeight:
                              link != null ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              if (link != null) _transcriptButton(c, s, link),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TopicItemTick(scope: 'story', id: s.id),
                      gi(Icons.sell_outlined, () => _changeTopic(s.id),
                          c.inkSoft.withOpacity(0.6)),
                      GestureDetector(
                        onTap: () => ref
                            .read(storyLibraryProvider.notifier)
                            .toggleFavorite(s.id),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            s.favorite ? Icons.star : Icons.star_border,
                            size: 20,
                            color: s.favorite
                                ? const Color(0xFFF5C518)
                                : c.inkSoft.withOpacity(0.6),
                          ),
                        ),
                      ),
                      VideoShareButton(story: s), // 🌍 اشتراک: Pro (داستان/گرامر) و مدیر (ویدیو/متن)
                      gi(Icons.close, () => _confirmDelete(s), c.inkSoft),
                      // 👁 بازدید و 👍 لایکِ یوتیوب (کنارِ ضربدر؛ چشم بالا، لایک زیرش)
                      if (link != null && youtubeIdOf(link) != null) ...[
                        const SizedBox(width: 2),
                        _ytStats(c, link, small: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// متنِ کوچک‌شده برای جستجو — برای هر داستان یک‌بار حساب و نگه‌داری می‌شود
  /// (قبلاً با هر حرفِ جستجو متنِ کاملِ همه‌ی داستان‌ها دوباره کوچک می‌شد).
  final Map<String, (String, String)> _lowerCache = {};
  String _lowerText(SavedStory s) {
    final hit = _lowerCache[s.id];
    if (hit != null && identical(hit.$1, s.text)) return hit.$2;
    final low = s.text.toLowerCase();
    _lowerCache[s.id] = (s.text, low);
    return low;
  }

  /// لینکِ ذخیره‌شده (اینستاگرام/یوتیوب/…) — خط اولِ متنِ داستان‌های لینکی.
  // ⚡ لینک و نامِ منبع برای هر متن یک‌بار حساب می‌شود (نه با هر ساختِ کارت هنگامِ اسکرول).
  final Map<String, (String, String?)> _linkCache = {};
  String? _linkOf(SavedStory s) {
    if (s.contentType != 'youtube') return null;
    final hit = _linkCache[s.id];
    if (hit != null && identical(hit.$1, s.text)) return hit.$2;
    final link = _findLink(s);
    _linkCache[s.id] = (s.text, link);
    return link;
  }

  String? _findLink(SavedStory s) {
    for (final line in s.text.split('\n')) {
      final t = line.trim();
      if (RegExp(r'^https?://', caseSensitive: false).hasMatch(t)) return t;
    }
    return null;
  }

  /// نامِ برنامه‌ی مبدأ — اول از روی دامنه‌ی لینک (یوتیوب → «YouTube»، نه نامِ کانال)،
  /// وگرنه خط دومِ متن.
  static String? _appFromUrl(String url) {
    var h = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    h = h.replaceFirst(RegExp(r'^(www|m|vm|vt|mobile)\.'), '');
    if (h.isEmpty) return null;
    bool ends(String d) => h == d || h.endsWith('.$d');
    if (ends('instagram.com')) return 'Instagram';
    if (ends('tiktok.com')) return 'TikTok';
    if (ends('youtube.com') || h == 'youtu.be') return 'YouTube';
    if (h == 't.me' || ends('telegram.me') || ends('telegram.org')) return 'Telegram';
    if (ends('facebook.com') || h == 'fb.watch' || h == 'fb.me') return 'Facebook';
    if (h == 'x.com' || ends('twitter.com')) return 'X';
    if (ends('snapchat.com')) return 'Snapchat';
    if (ends('reddit.com') || h == 'redd.it') return 'Reddit';
    if (ends('vimeo.com')) return 'Vimeo';
    if (ends('twitch.tv')) return 'Twitch';
    if (ends('linkedin.com')) return 'LinkedIn';
    if (ends('pinterest.com') || h == 'pin.it') return 'Pinterest';
    if (ends('spotify.com')) return 'Spotify';
    return h;
  }

  String _sourceOf(SavedStory s) {
    final link = _linkOf(s);
    final byUrl = link == null ? null : _appFromUrl(link);
    if (byUrl != null) return byUrl;
    // فقط اولِ متن لازم است (خطِ دوم)، نه کلِ آن
    final head = s.text.length > 600 ? s.text.substring(0, 600) : s.text;
    final ls = head.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return ls.length > 1 && !RegExp(r'^https?://', caseSensitive: false).hasMatch(ls[1])
        ? ls[1]
        : _contentLabel(context.l10n, s.contentType);
  }

  /// تاریخ و ساعتِ ذخیره، بر اساس زبانِ رابط و «تقویم» در تنظیمات (شمسی / میلادی / هر دو)
  String _savedAtLabel(DateTime d) {
    final ui = Localizations.localeOf(context).languageCode;
    final loc = Localizations.localeOf(context).toString();
    final cs = ref.read(appPrefsProvider).calendarSystem;
    final faUi = ui == 'fa' || ui == 'ar';
    String two(int n) => n.toString().padLeft(2, '0');
    String nm(Object n) => faUi ? faDigits(n) : n.toString();

    final j = gregorianToJalali(d.year, d.month, d.day);
    final jal = faUi
        ? '${nm(j[2])} ${kPersianMonths[j[1] - 1]} ${nm(j[0])}'
        : '${j[2]} ${kPersianMonthsLatin[j[1] - 1]} ${j[0]}';

    String greg;
    if (ui == 'fa') {
      greg = '${nm(d.day)} ${kFaGregorianMonths[d.month - 1]} ${nm(d.year)}';
    } else {
      try {
        greg = DateFormat.yMMMd(loc).format(d);
      } catch (_) {
        greg = '${d.year}/${two(d.month)}/${two(d.day)}';
      }
    }
    final time = nm('${two(d.hour)}:${two(d.minute)}');
    final date = cs == CalendarSystem.gregorian
        ? greg
        : (cs == CalendarSystem.both ? '$jal ($greg)' : jal);
    return '$date  $time';
  }

  IconData _linkIcon(String url) {
    final app = _appFromUrl(url);
    if (app == 'YouTube') return Icons.smart_display_rounded;
    if (app == 'Instagram') return Icons.camera_alt_rounded;
    return Icons.link_rounded;
  }

  Future<void> _openLink(String url) async {
    try {
      await NativeBridge.instance.openExternal(url: url);
    } catch (_) {}
  }

  /// تغییرِ دستیِ موضوعِ داستان (یا ساختنِ موضوعِ تازه)
  Future<void> _changeTopic(String id) async {
    final custom = {
      for (final e in ref.read(storyLibraryProvider))
        if (e.topic.startsWith('c:')) e.topic,
    };
    final picked = await pickStoryTopic(context, custom);
    if (picked == null || !mounted) return;
    final cur = _libGet(id);
    if (cur == null) return;
    final next = cur.copyWith(topic: picked);
    _libPut(next);
    // داستان همراهِ کارتِ تازه‌اش باز می‌ماند
    setState(() {
      if (_libTopic != null && _libTopic != kTopicAllKey) {
        _libTopic = storyCardKey(next);
      }
    });
  }

  /// 👁 بازدید و 👍 لایکِ ویدیوی یوتیوب (زیرِ دکمه‌ی باز کردن). تا رسیدنِ عدد
  /// (یا اگر نشد) چیزی نشان نمی‌دهد.
  Widget _ytStats(AppThemeColorsExt c, String link, {bool small = false}) {
    return Consumer(builder: (_, r, __) {
      final st = r.watch(youtubeStatsProvider(link)).valueOrNull;
      if (st == null || st.isEmpty) return const SizedBox.shrink();
      Widget line(IconData i, int? n) => n == null
          ? const SizedBox.shrink()
          : Padding(
              padding: EdgeInsets.only(top: small ? 0 : 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: [
                  Icon(i, size: small ? 9 : 13, color: const Color(0xFF757575)),
                  SizedBox(width: small ? 2 : 3),
                  Text(
                    compactCount(n),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: const Color(0xFF757575),
                      fontSize: small ? 8.5 : 11,
                      height: small ? 1.15 : null,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          line(Icons.visibility_outlined, st.views),
          line(Icons.thumb_up_off_alt_outlined, st.likes),
        ],
      );
    });
  }

  Widget _storyCard(AppThemeColorsExt c, SavedStory s) {
    final link = _linkOf(s);
    final open = (link == null || _isAdmin) && _openStoryId == s.id;
    final dateTime = _savedAtLabel(s.createdAt);
    // ✅ خوانده‌شده → همان رنگِ کارت‌های موضوعیِ خوانده‌شده
    return Consumer(
      builder: (_, r, child) {
        final read = watchTopicItemRead(r, 'story', s.id);
        return HopeCard(
          padding: const EdgeInsets.all(12),
          radius: 14,
          background: read ? c.surfaceRead : null,
          borderColor: read ? const Color(0xFFE3D2A2) : null,
          child: child!,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 📅 تاریخ و ساعتِ ذخیره (مثل Hope)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Icon(Icons.event, size: 12, color: c.inkSoft),
                const SizedBox(width: 4),
                Text(
                  dateTime,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: c.inkSoft, fontSize: 10.5),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: link != null
                ? () {
                    markTopicItemRead(ref, 'story', s.id, [storyCardKey(s)]);
                    _openLink(link);
                  }
                : () {
                    if (!open) {
                      markTopicItemRead(ref, 'story', s.id, [storyCardKey(s)]);
                    }
                    setState(() => _openStoryId = open ? null : s.id);
                    if (!open) unawaited(_retryEmptyParas(s.id));
                  },
            child: Row(
              children: [
                // 🖼 عکسِ لینک (یوتیوب/اینستاگرام/…) تا کاربر ترغیب شود ادامه بدهد
                if (link != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: LinkThumb(
                      url: link,
                      icon: _linkIcon(link),
                      color: Color(storyCardInfo(storyCardKey(s)).color),
                      showPlay: youtubeIdOf(link) != null,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Consumer(builder: (_, r, __) {
                        var t = s.title.trim();
                        if (link != null &&
                            (t.isEmpty || RegExp(r'^https?://', caseSensitive: false).hasMatch(t))) {
                          t = r.watch(linkPreviewProvider(link)).valueOrNull?.title ??
                              (t.isEmpty ? link : t);
                        }
                        return Text(
                          t,
                          maxLines: link != null ? 3 : null,
                          overflow: link != null ? TextOverflow.ellipsis : null,
                          textDirection: autoDir(t),
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      }),
                      Text(
                        link != null
                            ? '${_sourceOf(s)} · ${langDisplayName(context, s.langCode)}'
                            : '${langDisplayName(context, s.langCode)} · ${s.level} · '
                                '${_contentLabel(context.l10n, s.contentType)}',
                        style: TextStyle(
                          color: link != null ? c.gold : c.inkSoft,
                          fontSize: 11,
                          fontWeight:
                              link != null ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                TopicItemTick(scope: 'story', id: s.id),
                GestureDetector(
                  onTap: () => _changeTopic(s.id),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.sell_outlined,
                        size: 18, color: c.inkSoft.withOpacity(0.6)),
                  ),
                ),
                GestureDetector(
                  onTap: () =>
                      ref.read(storyLibraryProvider.notifier).toggleFavorite(s.id),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      s.favorite ? Icons.star : Icons.star_border,
                      size: 20,
                      color: s.favorite
                          ? const Color(0xFFF5C518)
                          : c.inkSoft.withOpacity(0.6),
                    ),
                  ),
                ),
                VideoShareButton(story: s, size: 18), // 🌍 اشتراک: Pro (داستان/گرامر) و مدیر (ویدیو/متن)
                GestureDetector(
                  onTap: () => _confirmDelete(s),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 18, color: c.inkSoft),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      link != null
                          ? Icons.open_in_new
                          : (open
                              ? Icons.keyboard_arrow_down
                              : Icons.chevron_left),
                      size: 20,
                      color: c.inkSoft,
                    ),
                    // 👁 بازدید و 👍 لایکِ یوتیوب (عددِ لحظه‌ی ذخیره؛ هر چند روز به‌روز می‌شود)
                    if (link != null && youtubeIdOf(link) != null)
                      _ytStats(c, link),
                  ],
                ),
              ],
            ),
          ),
          if (link != null) _transcriptButton(c, s, link),
          if (open)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.cardBorder)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  link == null ? _libPanel(c, s) : _videoPanel(c, s),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
