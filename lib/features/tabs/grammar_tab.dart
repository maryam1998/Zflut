import '../../core/constants/topic_images.dart' show grammarTopicImageFor;
import 'dart:async';
import '../../core/widgets/near_end.dart';
import '../../core/usage/free_limit.dart';
import '../../core/usage/pro_status.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../app.dart';
import '../../core/constants/supported_languages.dart' show langDisplayName;
import '../../core/models/grammar_note.dart';
import '../../core/models/saved_word.dart';
import '../../core/providers/ai_settings_provider.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/translate/translation_service.dart'
    show englishLangName, looksLikeGuardOutput;
import '../../core/providers/reader_providers.dart';
import '../../core/ai/ai_gateway.dart';
import '../../core/ai/cutoff_guard.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/utils/html_entities.dart';
import '../../core/text/grammar_card.dart';
import '../../core/widgets/ai_answer_tools.dart';
import '../../core/widgets/selection_card.dart' show SelectableSyncText;
import '../../core/constants/app_languages.dart' show CalendarSystem;
import '../../core/neural/neural_dates.dart'
    show faDigits, gregorianToJalali, kPersianMonths, kPersianMonthsLatin;
import '../../core/providers/app_prefs_provider.dart';
import '_hope_panel.dart';
import '../grammar/widgets/grammar_ask.dart';
import '../grammar/widgets/grammar_home.dart';
import '../../core/router/back_handlers.dart';
import '../story/story_topic.dart' show StoryCardInfo;
import '../story/story_topic_cards.dart';
import 'grammar_topic.dart';
import '../../core/widgets/call_icon.dart';
import '../community/community_share.dart';
import '../community/grammar_qa_actions.dart';
import '../../core/community/admin_sync.dart';
import '../community/community_share_sheet.dart' show GrammarShareRow, ShareGate;
import '../community/community_grammar_widgets.dart' show CommunityGrammarSection, SavedCommunityGrammarList;

/// تب «گرامر» — هم‌شکل GrammarPanel در Hope.
/// حالتِ خالی: عنوان + توضیح + «هنوز نکته‌ی گرامری‌ای ذخیره نکردی...»
/// چهار منبعِ گرامر
enum _Src { saved, app, user, ai }

_Src _srcOf(GrammarNote n) {
  if (n.id.startsWith('cm:')) return _Src.saved;
  if (n.fromUser) return _Src.user;
  // سؤالِ پرسیده‌شده از AI: لغت ندارد ولی پرسش و عنوان دارد
  if (n.word.isEmpty && n.title.isNotEmpty && n.sentence.isNotEmpty) {
    return _Src.ai;
  }
  return _Src.app;
}

const Map<_Src, String> _srcAsset = {
  _Src.saved: 'assets/icons/story_saved.png',
  _Src.app: 'assets/icons/grammar_app_sentence.png',
  _Src.user: 'assets/icons/grammar_user_write.png',
  _Src.ai: 'assets/icons/grammar_ai_ask.png',
};

// «جمله‌های اپ» همان 🧩 «افزودن به یادگیری گرامر» را دارد
const Map<_Src, String> _srcEmoji = {_Src.app: '🧩'};

String _srcLabel(BuildContext context, _Src s) => switch (s) {
      _Src.saved => ct(context, 'گرامرهای ذخیره‌شده', 'Saved grammar'),
      _Src.app => ct(context, 'جمله‌های داخل اپ', 'Sentences from the app'),
      _Src.user => ct(context, 'واردشده توسط کاربر', 'Added by you'),
      _Src.ai => ct(context, 'سؤال‌های گرامر با AI', 'AI grammar questions'),
    };

class GrammarTab extends ConsumerStatefulWidget {
  const GrammarTab({super.key});

  @override
  ConsumerState<GrammarTab> createState() => _GrammarTabState();
}

class _GrammarTabState extends ConsumerState<GrammarTab> {
  String? _expanded;
  bool _selectMode = false;
  final Set<String> _selected = {};
  // 🗂 مسیرِ کارت‌ها: اول زبان، بعد موضوع (null = هنوز انتخاب نشده)
  String? _lang;
  String? _topic;
  // 🏠 نمای پیش‌فرض: فهرستِ «گرامرهای من»؛ true = کارت‌های زبان/موضوع
  bool _byCategory = false;
  final _search = TextEditingController();
  String? _fLang; // فیلترِ زبان
  _Src? _fSrc; // فیلترِ منبع
  final _listKey = GlobalKey();
  static const int _kCardPage = 12;
  int _shownCards = _kCardPage; // ⚡ کارت‌ها با اسکرول اضافه می‌شوند

  static const String _kSampleSeedKey = 'zflut_free_grammar_samples_v1';

  @override
  void initState() {
    super.initState();
    BackHandlers.add(_handleBack);
    WidgetsBinding.instance.addPostFrameCallback((_) => _seedFreeSamples());
  }

  @override
  void dispose() {
    BackHandlers.remove(_handleBack);
    _search.dispose();
    super.dispose();
  }

  bool _handleBack() {
    if (!mounted) return false;
    if (_selectMode) {
      _exitSelect();
      return true;
    }
    if (_lang == null) {
      if (!_byCategory) return false;
      _toggleCategory();
      return true;
    }
    _up();
    return true;
  }

  void _toggleCategory() => setState(() {
        _byCategory = !_byCategory;
        _lang = null;
        _topic = null;
        _expanded = null;
        _shownCards = _kCardPage;
        _selectMode = false;
        _selected.clear();
      });

  void _snack(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pasteNew() async {
    final targets = ref.read(languageSelectionProvider).targets;
    final d = await showGrammarEditor(context,
        langCode: _fLang ?? (targets.isEmpty ? 'en' : targets.first));
    if (d == null || !mounted) return;
    final now = DateTime.now();
    final ok = ref.read(grammarNotesProvider.notifier).importNote(GrammarNote(
          id: now.microsecondsSinceEpoch.toString(),
          word: '',
          sentence: d.title,
          markdown: d.text,
          langCode: d.langCode,
          savedAt: now,
          title: d.title,
          source: 'user',
        ));
    if (ok) {
      // تازه‌ذخیره‌شده حتماً دیده شود
      _search.clear();
      setState(() {
        _byCategory = false;
        _lang = null;
        _topic = null;
        _fLang = null;
        _fSrc = null;
      });
    }
    _snack(ok
        ? ct(context, 'ذخیره شد ✓', 'Saved ✓')
        : ct(context, 'این متن قبلاً ذخیره شده است.', 'This text is already saved.'));
  }

  Future<void> _askAi() async {
    final targets = ref.read(languageSelectionProvider).targets;
    final id = await showGrammarAsk(context,
        langCode: _fLang ?? (targets.isEmpty ? 'en' : targets.first));
    if (id == null || !mounted) return;
    _search.clear();
    setState(() {
      _byCategory = false;
      _lang = null;
      _topic = null;
      _fLang = null;
      _fSrc = null;
      _expanded = id;
    });
  }

  Future<void> _editNote(GrammarNote n) async {
    final d = await showGrammarEditor(context,
        title: _noteTitle(context, n),
        text: n.markdown,
        langCode: n.langCode,
        editing: true);
    if (d == null || !mounted) return;
    ref
        .read(grammarNotesProvider.notifier)
        .editNote(n.id, title: d.title, markdown: d.text);
  }

  /// گرامرهایی که کاربر از اشتراک‌گذاریِ دیگران ذخیره کرده
  void _showSaved() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.appColors.paper,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => Directionality(
          textDirection: uiContentDirection(context),
          child: FractionallySizedBox(
            heightFactor: 0.9,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
              child: const SavedCommunityGrammarList(),
            ),
          ),
        ),
      );

  void _showAppSentences() {
    _search.clear();
    setState(() {
      _byCategory = false;
      _lang = null;
      _topic = null;
      _fLang = null;
      _fSrc = _Src.app;
      _shownCards = _kCardPage;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _listKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 350));
      }
    });
  }

  List<Widget> _homeHeader(List<GrammarNote> notes) {
    final c = context.appColors;
    final langs = {for (final n in notes) n.langCode}.toList();
    Widget chip(String label, bool active, VoidCallback onTap) =>
        HopeChoiceChip(
          label: label,
          active: active,
          activeBorder: c.gold,
          activeFill: c.gold,
          activeText: c.headerTo,
          onTap: () => setState(() {
            onTap();
            _shownCards = _kCardPage;
          }),
        );
    OutlineInputBorder border(Color col) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: col));
    return [
      GrammarEntryCards(
        onAskAi: _askAi,
        onPaste: _pasteNew,
        onSaved: _showSaved,
        onAppSentences: _showAppSentences,
        savedCount: notes.where((n) => _srcOf(n) == _Src.saved).length,
      ),
      Row(
        // دکمه‌ی نمای کارتی در همه‌ی زبان‌ها سمتِ راست
        textDirection: TextDirection.rtl,
        children: [
          if (notes.isNotEmpty)
            HopeTextAction(
              icon: _byCategory ? Icons.view_list_rounded : Icons.grid_view_rounded,
              label: _byCategory
                  ? ct(context, 'نمای فهرست', 'List view')
                  : ct(context, 'زبان / دسته‌بندی', 'Languages / topics'),
              color: c.teal,
              onTap: _toggleCategory,
            ),
          const Spacer(),
          GrammarBadge(label: '${notes.length}'),
          const SizedBox(width: 8),
          Text(ct(context, 'گرامرهای من', 'My grammar'),
              style: TextStyle(
                  color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
      if (!_byCategory && notes.isNotEmpty) ...[
        TextField(
          key: _listKey,
          controller: _search,
          onChanged: (_) => setState(() => _shownCards = _kCardPage),
          style: TextStyle(color: c.ink, fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            prefixIcon: Icon(Icons.search, size: 20, color: c.inkSoft),
            hintText: ct(context, 'جست‌وجو در گرامرها…', 'Search grammar…'),
            hintStyle: TextStyle(color: c.inkSoft, fontSize: 12.5),
            enabledBorder: border(c.cardBorder),
            focusedBorder: border(c.gold),
          ),
        ),
        // آیکون‌های منبع: یک ردیف زیرِ کادرِ جست‌وجو، هم‌ترتیب با کارت‌های بالا
        Row(
          textDirection: TextDirection.rtl,
          children: [
            for (final s in _Src.values)
              Expanded(
                child: Center(
                  child: _SourceIcon(
                    asset: _srcAsset[s]!,
                    emoji: _srcEmoji[s],
                    tooltip: _srcLabel(context, s),
                    active: _fSrc == s,
                    onTap: () => setState(() {
                      _fSrc = _fSrc == s ? null : s;
                      _shownCards = _kCardPage;
                    }),
                  ),
                ),
              ),
          ],
        ),
        // زیرِ آیکون‌ها: «همه» و زبان‌ها
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            chip(context.l10n.review_filter_all, _fLang == null && _fSrc == null,
                () {
              _fLang = null;
              _fSrc = null;
            }),
            for (final code in langs)
              chip(langDisplayName(context, code), _fLang == code,
                  () => _fLang = _fLang == code ? null : code),
          ],
        ),
      ],
    ];
  }

  void _up() => setState(() {
        _shownCards = _kCardPage;
        if (_topic != null) {
          _topic = null;
        } else {
          _lang = null;
        }
        _expanded = null;
        _selectMode = false;
        _selected.clear();
      });

  Future<void> _changeTopic(GrammarNote note) async {
    final custom = {
      for (final n in ref.read(grammarNotesProvider))
        if (n.topic.startsWith('c:')) n.topic,
    };
    final picked = await pickStoryTopic(context, custom,
        keys: kGrammarCards.keys,
        info: grammarCardInfo,
        imageFor: grammarTopicImageFor);
    if (picked == null || !mounted) return;
    ref.read(grammarNotesProvider.notifier).setTopic(note.id, picked);
  }

  /// 🎁 کاربر رایگان (و فقط یک‌بار، وقتی هنوز هیچ یادداشتی ندارد): دو نمونه پرسش‌وپاسخ
  /// هم‌قالبِ پرامپتِ پیگیریِ AI (جواب به زبانِ مادری، مثال‌ها انگلیسی + ترجمه‌ی کوتاه، زیر ~۱۵۰ کلمه).
  void _seedFreeSamples() {
    if (!mounted || ProStatus.isPro) return;
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getString(_kSampleSeedKey) != null) return;
    unawaited(prefs.setString(_kSampleSeedKey, '1'));
    if (ref.read(grammarNotesProvider).isNotEmpty) return;
    final now = DateTime.now();
    final notifier = ref.read(grammarNotesProvider.notifier);
    // addNote جدیدترین را بالا می‌گذارد؛ پس اول نمونه‌ی دوم
    notifier.addNote(GrammarNote(
      id: 'sample-grammar-2',
      word: 'If I were you',
      sentence: 'If I were you, I would call him now.',
      markdown: '## 🧩 If I were you\n\n**جمله:** If I were you, I would call him now.'
          '\n\n**ترجمه:**\n- FA: اگر جای تو بودم، همین حالا به او زنگ می‌زدم.',
      langCode: 'en',
      savedAt: now.subtract(const Duration(minutes: 1)),
      thread: const [
        GrammarThreadItem(
          question: 'چرا بعد از I از were استفاده شده و was نیامده؟',
          answer: 'چون این جمله یک شرطِ فرضی (غیرواقعی) است: چیزی که الان درست نیست و فقط تصورش می‌کنیم. '
              'در این حالت، برای همه‌ی ضمیرها (I, he, she, it هم) از were استفاده می‌کنیم.\n\n'
              'ساختار: If + were/گذشته‌ی ساده ، would + فعل ساده\n\n'
              'If I were you, I would study more. (اگر جای تو بودم، بیشتر درس می‌خواندم.)\n'
              'If she were here, she would help us. (اگر او اینجا بود، به ما کمک می‌کرد.)\n\n'
              'نکته: در مکالمه‌ی روزمره If I was you هم شنیده می‌شود، ولی were هم درست‌تر است '
              'و هم در آزمون‌ها و نوشته‌ی رسمی همان را می‌خواهند.',
        ),
      ],
    ));
    notifier.addNote(GrammarNote(
      id: 'sample-grammar-1',
      word: 'used to',
      sentence: 'I used to live in a small village.',
      markdown: '## 🧩 used to\n\n**جمله:** I used to live in a small village.'
          '\n\n**ترجمه:**\n- FA: قبلاً در یک روستای کوچک زندگی می‌کردم.',
      langCode: 'en',
      savedAt: now,
      thread: const [
        GrammarThreadItem(
          question: 'used to با would چه فرقی دارد؟',
          answer: 'هر دو درباره‌ی گذشته‌اند، ولی used to کاربردِ بازتری دارد.\n\n'
              '۱) used to هم برای عادت‌های گذشته و هم برای حالت‌ها (زندگی کردن، داشتن، بودن) درست است:\n'
              'I used to live in a small village. (قبلاً در یک روستای کوچک زندگی می‌کردم.)\n'
              'I used to be shy. (قبلاً خجالتی بودم.)\n\n'
              '۲) would فقط برای کارهای تکرارشونده‌ی گذشته می‌آید، نه برای حالت‌ها:\n'
              'Every summer, we would swim in the river. (هر تابستان در رودخانه شنا می‌کردیم.)\n'
              'نمی‌گوییم: I would be shy.\n\n'
              'اگر مطمئن نیستی، used to انتخابِ امن‌تری است. در سؤال و منفی d حذف می‌شود: '
              'Did you use to...? / I didn\'t use to...',
        ),
      ],
    ));
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
  // کلیدِ گروه‌بندی/مرتب‌سازی (مستقل از زبان)
  static String _dayKey(DateTime d) =>
      '${d.year}/${_two(d.month)}/${_two(d.day)}';

  // برچسب‌های نمایشی بر اساس زبانِ رابط کاربری (مثل Hope: «Sun, 18 Oct 2026» و «07:52 AM»)
  // 📅 سرتیترِ روز طبقِ «تقویم» در تنظیمات: شمسی / میلادی / هر دو
  String _dayLabel(DateTime d) {
    final loc = Localizations.localeOf(context).toString();
    final cs = ref.watch(appPrefsProvider.select((p) => p.calendarSystem));
    String greg;
    try {
      greg = DateFormat.yMMMEd(loc).format(d);
    } catch (_) {
      greg = _dayKey(d);
    }
    if (cs == CalendarSystem.gregorian) return greg;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final j = gregorianToJalali(d.year, d.month, d.day);
    String wd;
    if (fa) {
      const names = ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'];
      wd = names[d.weekday - 1];
    } else {
      try {
        wd = DateFormat.E(loc).format(d);
      } catch (_) {
        wd = '';
      }
    }
    final jal = fa
        ? '$wd ${faDigits(j[2])} ${kPersianMonths[j[1] - 1]} ${faDigits(j[0])}'
        : '${wd.isEmpty ? '' : '$wd, '}${j[2]} ${kPersianMonthsLatin[j[1] - 1]} ${j[0]}';
    return cs == CalendarSystem.both ? '$jal ($greg)' : jal;
  }

  String _dateLabel(DateTime d) {
    final now = DateTime.now();
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(d.year, d.month, d.day))
        .inDays;
    if (days == 0) return ct(context, 'امروز', 'Today');
    if (days == 1) return ct(context, 'دیروز', 'Yesterday');
    return _dayLabel(d);
  }

  String _timeLabel(DateTime d) {
    final loc = Localizations.localeOf(context).toString();
    try {
      return DateFormat.jm(loc).format(d);
    } catch (_) {
      return '${_two(d.hour)}:${_two(d.minute)}';
    }
  }

  void _exitSelect() => setState(() {
        _selectMode = false;
        _selected.clear();
      });

  Future<void> _deleteSelected() async {
    if (_selected.isEmpty) return;
    final n = _selected.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(context.l10n.grammar_confirm_delete_notes('$n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.cancel_button),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.grammar_delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final notifier = ref.read(grammarNotesProvider.notifier);
    for (final id in _selected.toList()) {
      notifier.removeNote(id);
    }
    _exitSelect();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final notes = ref.watch(grammarNotesProvider);
    final savedWords = ref.watch(savedWordsProvider);

    // 🗂 زبان → موضوع → یادداشت‌ها (اگر کارتِ باز خالی شد، یک مرحله برمی‌گردیم)
    final ui = Localizations.localeOf(context).languageCode;
    final langCounts = <String, int>{};
    for (final n in notes) {
      langCounts[n.langCode] = (langCounts[n.langCode] ?? 0) + 1;
    }
    final lang = langCounts.containsKey(_lang) ? _lang : null;
    final keys = {
      for (final n in notes)
        if (n.langCode == lang) n.id: grammarCardKey(n),
    };
    final topicCounts = <String, int>{};
    for (final k in keys.values) {
      topicCounts[k] = (topicCounts[k] ?? 0) + 1;
    }
    // «همه» = همه‌ی یادداشت‌های این زبان بدونِ دسته‌بندی
    final topic = (lang != null && _topic == kTopicAllKey && keys.isNotEmpty)
        ? kTopicAllKey
        : (topicCounts.containsKey(_topic) ? _topic : null);
    // 🏠 فهرستِ اصلی: فیلترها + جست‌وجو، جدیدترین بالا
    final fLang = langCounts.containsKey(_fLang) ? _fLang : null;
    final q = _search.text.trim().toLowerCase();
    final homeList = _byCategory
        ? const <GrammarNote>[]
        : ([
            for (final n in notes)
              if ((fLang == null || n.langCode == fLang) &&
                  (_fSrc == null || _srcOf(n) == _fSrc) &&
                  (q.isEmpty ||
                      '${n.title}\n${n.word}\n${n.sentence}\n${n.markdown}'
                          .toLowerCase()
                          .contains(q)))
                n,
          ]..sort((a, b) => b.savedAt.compareTo(a.savedAt)));
    final listed = !_byCategory
        ? homeList
        : topic == null
        ? const <GrammarNote>[]
        : topic == kTopicAllKey
            ? [for (final n in notes) if (keys.containsKey(n.id)) n]
            : [for (final n in notes) if (keys[n.id] == topic) n];
    // 🕒 آخرین افزوده/ویرایشِ هر زبان و هر موضوع (برای چیدنِ جدیدترین‌ها بالا)
    final langRecent = <String, DateTime>{};
    for (final n in notes) {
      final t = n.lastChange;
      final cur = langRecent[n.langCode];
      if (cur == null || t.isAfter(cur)) langRecent[n.langCode] = t;
    }
    final topicRecent = <String, DateTime>{};
    for (final n in notes) {
      final k = keys[n.id];
      if (k == null) continue;
      final t = n.lastChange;
      final cur = topicRecent[k];
      if (cur == null || t.isAfter(cur)) topicRecent[k] = t;
    }
    StoryCardInfo langInfo(String code) {
      final name = langDisplayName(context, code);
      return StoryCardInfo('🌐', name, name, 0xFF1B8578);
    }

    // گروه‌بندی بر اساس روز (جدیدترین اول)
    final groups = <String, List<GrammarNote>>{};
    for (final n in listed) {
      groups.putIfAbsent(_dayKey(n.savedAt), () => []).add(n);
    }
    final labels = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    // فقط [_shownCards] کارتِ اول ساخته می‌شود
    final showList = !_byCategory || topic != null;
    var room = _shownCards;
    final visible = <String, List<GrammarNote>>{};
    for (final label in _byCategory ? labels : const <String>[]) {
      if (room <= 0) break;
      final part = groups[label]!.take(room).toList();
      visible[label] = part;
      room -= part.length;
    }

    Widget noteCard(GrammarNote n) => _NoteCard(
                    key: ValueKey(n.id),
                    onTopic: () => _changeTopic(n),
        onEdit: () => _editNote(n),
                    note: n,
                    timeLabel: _byCategory ? _timeLabel(n.savedAt) : _dateLabel(n.savedAt),
                    open: _expanded == n.id && !_selectMode,
                    selectMode: _selectMode,
                    selected: _selected.contains(n.id),
                    wordSaved: n.word.trim().isNotEmpty &&
                        savedWords.any((w) =>
                            w.langCode == n.langCode &&
                            normWord(w.word) == normWord(n.word)),
                    onTap: () {
                      if (!_selectMode && _expanded != n.id) {
                        markTopicItemRead(ref, 'grammar', n.id,
                            [n.langCode, '${n.langCode}/${keys[n.id] ?? grammarCardKey(n)}']);
                      }
                      setState(() {
                        if (_selectMode) {
                          if (!_selected.add(n.id)) _selected.remove(n.id);
                        } else {
                          _expanded = _expanded == n.id ? null : n.id;
                        }
                      });
                    },
                    onToggleSaved: () {
                      if (n.word.trim().isEmpty) return;
                      ref.read(savedWordsProvider.notifier).toggleSave(
                            SavedWord(
                              word: n.word,
                              langCode: n.langCode,
                              meaning: '',
                              savedAt: DateTime.now(),
                            ),
                          );
                    },
                    onDelete: () =>
                        ref.read(grammarNotesProvider.notifier).removeNote(n.id),
                  );

    return HopePanel(
      contentDirection: uiContentDirection(context),
      title: context.l10n.grammar_title,
      children: [
        ..._homeHeader(notes),
        if (notes.isEmpty)
          HopeEmptyText(context.l10n.grammar_empty_notes),
        if (lang != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _up,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(topic == null
                  ? langDisplayName(context, lang)
                  : '${langDisplayName(context, lang)} › ${topic == kTopicAllKey ? context.l10n.review_filter_all : grammarCardInfo(topic).label(ui)}'),
            ),
          ),
        if (_byCategory && notes.isNotEmpty && lang == null)
          TopicCardGrid(
            scope: 'grammar',
            fallbackIcon: Icons.translate_rounded,
            groups: {
              for (final k in langCounts.keys)
                k: [
                  for (final n in notes)
                    if (n.langCode == k) (id: n.id, sentences: 1),
                ],
            },
            info: langInfo,
            recent: langRecent,
            order: (k) => langCounts.keys.toList().indexOf(k),
            onOpen: (k) => setState(() => _lang = k),
          ),
        if (_byCategory && lang != null && topic == null)
          TopicCardGrid(
            scope: 'grammar',
            cardId: (k) => '$lang/$k',
            groups: {
              for (final k in topicCounts.keys)
                k: [
                  for (final n in notes)
                    if (keys[n.id] == k) (id: n.id, sentences: 1),
                ],
            },
            info: grammarCardInfo,
            order: grammarCardOrder,
            recent: topicRecent,
            onOpenAll: () => setState(() {
              _topic = kTopicAllKey;
              _shownCards = _kCardPage;
            }),
            onOpen: (k) => setState(() {
              _topic = k;
              _shownCards = _kCardPage;
            }),
          ),
        if (showList && listed.isNotEmpty && !_selectMode)
          Align(
            alignment: Alignment.centerRight,
            child: HopeTextAction(
              icon: Icons.checklist_rounded,
              img: 'select_delete',
              label: context.l10n.grammar_select_delete,
              color: c.rose,
              onTap: () => setState(() => _selectMode = true),
            ),
          ),
        if (showList && _selectMode)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: c.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  _selected.isNotEmpty
                      ? context.l10n.grammar_n_selected('${_selected.length}')
                      : context.l10n.grammar_select_items,
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HopeTextAction(
                      icon: Icons.checklist_rounded,
                      label: context.l10n.select_all,
                      color: c.teal,
                      onTap: () => setState(() {
                        _selected
                          ..clear()
                          ..addAll(listed.map((n) => n.id));
                      }),
                    ),
                    const SizedBox(width: 12),
                    HopeTextAction(
                      icon: Icons.delete_outline,
                      label: context.l10n.grammar_delete,
                      color: _selected.isEmpty
                          ? c.rose.withOpacity(0.5)
                          : c.rose,
                      onTap: _selected.isEmpty ? null : _deleteSelected,
                    ),
                    const SizedBox(width: 12),
                    HopeTextAction(
                      label: context.l10n.cancel_button,
                      color: c.inkSoft,
                      onTap: _exitSelect,
                    ),
                  ],
                ),
              ],
            ),
          ),
        for (final label in visible.keys)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Row(
                  children: [
                    if (_selectMode)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: GestureDetector(
                          onTap: () => setState(() {
                            final ids = groups[label]!.map((n) => n.id);
                            final all = ids.every(_selected.contains);
                            if (all) {
                              _selected.removeAll(ids);
                            } else {
                              _selected.addAll(ids);
                            }
                          }),
                          child: Icon(
                            groups[label]!
                                    .every((n) => _selected.contains(n.id))
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 18,
                            color: groups[label]!
                                    .every((n) => _selected.contains(n.id))
                                ? c.gold
                                : c.inkSoft,
                          ),
                        ),
                      ),
                    Text(
                      _dayLabel(groups[label]!.first.savedAt),
                      style: TextStyle(
                        color: c.inkSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              for (final n in visible[label]!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: noteCard(n),
                ),
            ],
          ),
        if (!_byCategory)
          for (final n in homeList.take(_shownCards)) noteCard(n),
        if (!_byCategory && notes.isNotEmpty && homeList.isEmpty)
          HopeEmptyText(ct(context, 'موردی پیدا نشد.', 'Nothing found.')),
        if (listed.length > _shownCards)
          NearEnd(onNear: () => setState(() => _shownCards += _kCardPage)),
        // 🌍 «از بقیه کاربران»: زیرِ لیستِ هر زبان/موضوع (وقتی همه‌ی نکته‌های خودت نمایش داده شد)
        if (lang != null && topic != null && !_selectMode && listed.length <= _shownCards)
          CommunityGrammarSection(
            key: ValueKey('cm-gr-$lang-$topic'),
            lang: lang,
            category: (topic == kTopicAllKey || topic.startsWith('c:')) ? '' : topic,
          ),
        if (!_byCategory &&
            fLang != null &&
            _fSrc == null &&
            q.isEmpty &&
            !_selectMode &&
            listed.length <= _shownCards)
          CommunityGrammarSection(
            key: ValueKey('cm-gr-home-$fLang'),
            lang: fLang,
            category: '',
          ),
      ],
    );
  }
}

String _noteTitle(BuildContext context, GrammarNote n) {
  if (n.title.trim().isNotEmpty) return n.title.trim();
  if (n.word.trim().isNotEmpty) return n.word;
  if (n.sentence.trim().isNotEmpty) return n.sentence.trim();
  return context.l10n.grammar_conversation_correction;
}

/// خلاصه‌ی ساده‌ی متن برای کارتِ بسته.
String _preview(GrammarNote n, String native) {
  // لغت/جمله‌ای که در عنوانِ کارت آمده دوباره نشان داده نمی‌شود
  String norm(String s) => s
      .replaceAll(RegExp(r'[*_`#"“”«».!?؟…\s]+'), '')
      .toLowerCase();
  final shown = <String>{
    norm(n.title.trim().isNotEmpty
        ? n.title
        : (n.word.trim().isNotEmpty ? n.word : n.sentence)),
  };
  final lines = <String>[];
  for (final raw in grammarSentenceBox(n.markdown, n.word, native).split('\n')) {
    final t = raw
        .replaceAll(RegExp(r'\*\*|__|`|^\s*#{1,6}\s*|\|'), ' ')
        .trim();
    if (t.isEmpty || RegExp(r'^[-: ]+$').hasMatch(t)) continue;
    // سرتیترِ «🧩 لغت/جمله»
    if (t.startsWith('🧩')) continue;
    if (lines.isEmpty && shown.contains(norm(t))) continue;
    // «**جمله:** …» وقتی همان متنِ عنوان است
    final labeled = RegExp(r'^\s*\*\*[^*]+:\*\*(.+)$').firstMatch(raw.trim());
    if (labeled != null && shown.contains(norm(labeled.group(1)!))) continue;
    lines.add(t);
    if (lines.length == 3) break;
  }
  return lines.join('\n');
}

class _NoteCard extends ConsumerStatefulWidget {
  final GrammarNote note;
  final String timeLabel;
  final bool open;
  final bool selectMode;
  final bool selected;
  final bool wordSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;
  final VoidCallback onDelete;
  final VoidCallback onTopic;
  final VoidCallback onEdit;

  const _NoteCard({
    super.key,
    required this.onTopic,
    required this.onEdit,
    required this.note,
    required this.timeLabel,
    required this.open,
    required this.selectMode,
    required this.selected,
    required this.wordSaved,
    required this.onTap,
    required this.onToggleSaved,
    required this.onDelete,
  });

  @override
  ConsumerState<_NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends ConsumerState<_NoteCard> {
  static String _qaCategory(GrammarNote n) {
    final k = grammarCardKey(n);
    return k.startsWith('c:') ? 'other' : k; // موضوعِ دستی برای دیگران معنا ندارد
  }

  final _ctrl = TextEditingController();
  bool _loading = false;
  String _error = '';
  String _failedQ = ''; // آخرین پرسشی که جوابش نیامد (برای «تلاش دوباره»)
  int? _failedIndex;
  int? _editIndex; // اگر null نباشد، ارسال = ویرایشِ همان پرسش
  static const int _kTurnPage = 3;
  int _shownTurns = _kTurnPage; // ⚡ پرسش‌وپاسخ‌ها هم دسته‌دسته ساخته می‌شوند


  final _editCtrl = TextEditingController();

  /// زبانِ متنِ اصلیِ یادداشت: تصحیحِ مکالمه (بدون لغت) به زبانِ تمرین است،
  /// توضیحِ لغت به زبانِ مادری.
  String? get _mdLang {
    final n = widget.note;
    if (n.fromUser) {
      return isMostlyArabicScript(n.markdown) ? null : n.langCode;
    }
    // جوابِ «پرسش از AI» به زبانِ مادریِ کاربر است، نه زبانِ تمرین
    if (_srcOf(n) == _Src.ai) return null;
    return n.word.trim().isEmpty ? n.langCode : null;
  }

  /// ویرایشِ درجا (مثل تبِ مکالمه): پرسش در همان جا به کادرِ ویرایش تبدیل
  /// می‌شود؛ چیزی حذف نمی‌شود تا «ذخیره و ارسالِ مجدد» زده شود.
  void _startEdit(int i, String question) {
    if (_loading) return;
    setState(() {
      _editIndex = i;
      _editCtrl.text = question;
      _editCtrl.selection = TextSelection.collapsed(offset: question.length);
    });
  }

  void _cancelEdit() => setState(() => _editIndex = null);

  void _saveEdit() {
    final i = _editIndex;
    final q = _editCtrl.text.trim();
    if (i == null || q.isEmpty || _loading) return;
    setState(() => _editIndex = null);
    _ask(q, i);
  }

  @override
  void didUpdateWidget(covariant _NoteCard old) {
    super.didUpdateWidget(old);
    if (!widget.open) _shownTurns = _kTurnPage;
  }

  @override
  void dispose() {
    _editCtrl.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  static String _stripThink(String t) => t
      .replaceAll(
          RegExp(r'<think(ing)?>[\s\S]*?</think(ing)?>', caseSensitive: false),
          '')
      .replaceAll(RegExp(r'<think(ing)?>[\s\S]*$', caseSensitive: false), '')
      .trim();

  static final RegExp _reasoningRe = RegExp(
      r"(thinking process|here'?s a thinking|analy[sz]e the (request|text|input)|\bconstraint\s*:|the user wants me to|let me (read|think|analy[sz]e|re-?read)|^\s*okay,? (so|let'?s|the user))",
      caseSensitive: false,
      multiLine: true);

  /// پورتِ askGrammarTeacher در Hope — با تاریخچه‌ی خودِ یادداشت
  String _prompt(String question, {int? upTo}) {
    final note = widget.note;
    final sel = ref.read(languageSelectionProvider);
    final label = englishLangName(sel.native);
    final langLabel = englishLangName(note.langCode);
    // 🗄️ عمداً هیچ اطلاعاتِ شخصیِ کاربر (مثلاً «زبان‌های دیگرش») در پرامپت نیست
    // تا کشِ سراسریِ سرور (D1) بینِ همه‌ی کاربرها یک جوابِ مشترک بدهد.

    // توکن‌ها: هر پیام کوتاه می‌شود، پاسخ‌های خراب (گارد/خالی) اصلاً نمی‌روند،
    // و فقط یادداشتِ اصلی + ۲ نوبتِ آخر فرستاده می‌شود.
    String clip(String t, int n) {
      final x = t.replaceAll(RegExp(r'\s+'), ' ').trim();
      return x.length > n ? '${x.substring(0, n)}…' : x;
    }

    final base = upTo == null ? note.thread : note.thread.take(upTo).toList();
    final okThread = base
        .where((t) => t.answer.trim().isNotEmpty && !looksLikeGuardOutput(t.answer))
        .toList();
    final lastTurns =
        okThread.length > 2 ? okThread.sublist(okThread.length - 2) : okThread;
    final history = <String>[
      'Note: ${clip(note.sentence.isNotEmpty ? note.sentence : note.word, 200)}',
      'Explanation: ${clip(note.markdown, 500)}',
      for (final t in lastTurns) ...[
        'Learner: ${clip(t.question, 200)}',
        'Teacher: ${clip(t.answer, 400)}',
      ],
    ];

    return "You are a friendly $langLabel tutor in a language-learning app. "
        "Learner's native language: $label. Practicing: $langLabel.\n\n"
        "Context:\n${history.join('\n')}\n\n"
        "Learner asks: \"${clip(question, 400)}\"\n\n"
        "Answer this follow-up directly in $label, without redoing the full breakdown. "
        "Example sentences must be in $langLabel, each with a short $label translation. "
        "Format with simple Markdown: put **bold** around the key words/phrases the learner asked about, "
        "the names of grammar rules or terms, and the target word/structure inside every example sentence. "
        "Explain the rule in short numbered points (1. 2. 3.), then a bold heading for the examples "
        "followed by a bullet list (- ). No tables, no headers with #. "
        "Be concise (under ~150 words). Always finish every sentence completely.";
  }

  /// [index] = ایندکسِ پرسشی که ویرایش/رفرش می‌شود (پاسخ‌های بعدش حذف می‌شوند)؛
  /// null = پرسشِ جدید.
  Future<void> _ask([String? retryQuestion, int? index]) async {
    final question = (retryQuestion ?? _ctrl.text).trim();
    if (question.isEmpty || _loading) return;
    if (FreeLimit.blockUnlessPro()) return; // 🔒 گرامرِ AI: فقط Pro
    final target = retryQuestion == null ? null : index;
    if (retryQuestion == null) _ctrl.clear();
    _editIndex = null;
    setState(() {
      _loading = true;
      _error = '';
      _shownTurns = widget.note.thread.length + 10; // جوابِ تازه دیده شود
    });
    final noteId = widget.note.id;
    final notifier = ref.read(grammarNotesProvider.notifier);
    try {
      final svc = ref.read(translationServiceProvider);
      final ai = ref.read(aiSettingsProvider);
      // ✂️ جوابِ فارسی/عربی توکنِ زیادی می‌خورد؛ سقفِ ۶۰۰ جواب را وسطِ جمله می‌برید (و جوابِ بریده در کشِ
      // مشترکِ سرور برای همه می‌ماند). سقفِ بالاتر = کلیدِ کشِ جدید؛ مدل خودش کوتاه می‌نویسد (~۱۵۰ کلمه).
      final qPrompt = _prompt(question, upTo: target);
      var text = await aiGenerate(
        svc: svc,
        settings: ai,
        prompt: qPrompt,
        maxTokens: 1500,
        retries: 1,
        timeoutMs: 45000,
        feature: Feature.grammar, // 💎 سقفِ «کل عمر» نسخه‌ی رایگان
      );
      // اگر باز هم وسطِ جمله تمام شده بود، یک بار با سقفِ بزرگ‌تر (کلیدِ کشِ جدا) دوباره
      if (aiLooksCutOff(text)) {
        try {
          final t2 = await aiGenerate(
            svc: svc,
            settings: ai,
            prompt: qPrompt,
            maxTokens: 3000,
            retries: 0,
            timeoutMs: 45000,
            feature: Feature.grammar,
          );
          if (t2.trim().isNotEmpty && !aiLooksCutOff(t2)) text = t2;
        } catch (_) {}
      }
      // جوابِ خالی/خراب (گارد، استدلال، پژواکِ پرامپت) → خطا؛ چیزی ذخیره نمی‌شود
      if (text.trim().isEmpty || aiOutputProblem(text) != null) {
        throw Exception('bad ai output');
      }
      final item = GrammarThreadItem(question: question, answer: text);
      if (target != null) {
        notifier.replaceThreadFrom(noteId, target, item);
      } else {
        notifier.appendThread(noteId, item);
      }
      if (!mounted) return;
      setState(() {
        _failedQ = '';
        _failedIndex = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is FreeLimitException) {
        setState(() {
          _failedQ = '';
          _failedIndex = null;
          _error =
              FreeLimit.message(Localizations.localeOf(context).languageCode);
        });
        return;
      }
      setState(() {
        _failedQ = question;
        _failedIndex = target;
        _error = context.l10n.speaking_ai_no_response;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final note = widget.note;
    final open = widget.open;
    final selectMode = widget.selectMode;
    final selected = widget.selected;
    final title = _noteTitle(context, note);
    final native = ref.watch(languageSelectionProvider).native;
    final preview = open ? '' : _preview(note, native);
    // 📚 قالبِ «جمله ← ترجمه‌ی مادری»؛ پرسش‌وپاسخ‌ها زیرِ کادر
    final boxMd = note.fromUser
        ? note.markdown
        : grammarSentenceBox(note.markdown, note.word, native);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? c.gold : c.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (selectMode)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Icon(
                          selected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 18,
                          color: selected ? c.gold : c.inkSoft,
                        ),
                      ),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: note.id.startsWith('cm:')
                            ? GrammarBadge(
                                icon: Icons.people_outline_rounded,
                                label: ct(context, 'از کاربران',
                                    'From the community'),
                              )
                            : _SourceIcon(
                                asset: _srcAsset[_srcOf(note)]!,
                                emoji: _srcEmoji[_srcOf(note)],
                                tooltip: _srcLabel(context, _srcOf(note)),
                              ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GrammarBadge(
                        label: langDisplayName(context, note.langCode)),
                    const SizedBox(width: 6),
                    Text(widget.timeLabel,
                        style: TextStyle(color: c.inkSoft, fontSize: 10.5)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  textDirection: autoDir(title),
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 14.5,
                    height: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (preview.isNotEmpty)
                  Text(
                    preview,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection: autoDir(preview),
                    style: TextStyle(
                        color: c.inkSoft, fontSize: 12, height: 1.7),
                  ),
              ],
            ),
          ),
          if (!selectMode)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    children: [
                      _MiniAction(
                        icon: open ? Icons.expand_less : Icons.open_in_new,
                        label: open
                            ? ct(context, 'بستن', 'Close')
                            : ct(context, 'مشاهده', 'View'),
                        color: c.teal,
                        onTap: widget.onTap,
                      ),
                      _MiniAction(
                        icon: Icons.edit_outlined,
                        label: context.l10n.grammar_edit,
                        color: c.teal,
                        onTap: _loading ? null : widget.onEdit,
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (note.word.trim().isNotEmpty)
                        GestureDetector(
                          onTap: widget.onToggleSaved,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              widget.wordSaved
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              size: 18,
                              color: widget.wordSaved ? c.gold : c.inkSoft,
                            ),
                          ),
                        ),
                      // 👑 اشتراک فقط برای مدیر
                      if (!note.id.startsWith('cm:'))
                        ShareGate(
                          adminOnly: true,
                          child: GestureDetector(
                            onTap: !CommunityShare.isPublished(ref, 'grammar:${note.id}') &&
                                    !CommunityShare.grammarShareable(ref, note)
                                ? null
                                : () async {
                                    await CommunityShare.shareGrammar(
                                        context, ref, note);
                                    if (mounted) setState(() {});
                                  },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                CommunityShare.isPublished(ref, 'grammar:${note.id}') ? Icons.public : Icons.ios_share,
                                size: 18,
                                color: CommunityShare.isPublished(ref, 'grammar:${note.id}') ||
                                        CommunityShare.grammarShareable(
                                            ref, note)
                                    ? c.gold
                                    : c.inkSoft.withOpacity(0.35),
                              ),
                            ),
                          ),
                        ),
                      TopicItemTick(scope: 'grammar', id: note.id),
                      GestureDetector(
                        onTap: widget.onTopic,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(Icons.sell_outlined,
                              size: 18, color: c.inkSoft),
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onDelete,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child:
                              Icon(Icons.close, size: 18, color: c.inkSoft),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
                  // 🧬 🔊 بالا سمتِ راست + چیپ‌های ترجمه — هم‌شکلِ جوابِ تبِ مکالمه
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: c.goldSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          textDirection: TextDirection.ltr,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: MiniMarkdown(
                                    code: _mdLang ?? note.langCode,
                                    text: note.fromUser
                                        ? boxMd
                                        : decodeHtmlEntities(boxMd))),
                            AiBubbleActions(
                                text: boxMd, sourceLang: _mdLang),
                          ],
                        ),
                        AiAnswerTools(text: boxMd, sourceLang: _mdLang),
                      ],
                    ),
                  ),

                  // 🌍 اشتراک‌گذاری همین نکته (فقط نکته‌های خودِ کاربر؛ نه آن‌هایی که از جامعه ذخیره شده)
                  if (!note.id.startsWith('cm:')) GrammarShareRow(note: note),

                  // ═══ پرسش‌وپاسخ‌های ذخیره‌شده‌ی همین یادداشت ═══
                  for (var ti = 0;
                      ti < note.thread.length && ti < _shownTurns;
                      ti++)
                    RepaintBoundary(
                      key: ValueKey('gq-${note.id}-$ti-${note.thread[ti].question.hashCode}'),
                      child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // پرسشِ کاربر + «ویرایش» (درجا) — یا کادرِ ویرایش
                          if (_editIndex == ti)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: _editCtrl,
                                    autofocus: true,
                                    minLines: 1,
                                    maxLines: 6,
                                    style: TextStyle(
                                        color: c.ink, fontSize: 12.5),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 9),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                        borderSide:
                                            BorderSide(color: c.teal),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(8),
                                        borderSide: BorderSide(
                                            color: c.teal, width: 1.5),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      OutlinedButton(
                                        onPressed: _cancelEdit,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: c.inkSoft,
                                          side: BorderSide(
                                              color: c.cardBorder),
                                          visualDensity:
                                              VisualDensity.compact,
                                        ),
                                        child: Text(
                                            context.l10n.speaking_cancel,
                                            style: const TextStyle(
                                                fontSize: 12)),
                                      ),
                                      ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: _editCtrl,
                                        builder: (_, v, __) => FilledButton(
                                          onPressed: v.text.trim().isEmpty
                                              ? null
                                              : _saveEdit,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: c.teal,
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          child: Text(
                                              context.l10n.speaking_save_resend,
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: SelectableSyncText(
                                      code: note.langCode,
                                      id: 'grammar-q-${note.hashCode}-$ti',
                                      text: note.thread[ti].question,
                                      autoLang: true,
                                      textDirection:
                                          autoDir(note.thread[ti].question),
                                      style: TextStyle(
                                        color: c.inkSoft,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  // 👑 اشتراک و قفلِ همین پرسش‌وپاسخ (فقط مدیر)
                                  if (!note.id.startsWith('cm:'))
                                    GrammarQaActions(
                                      base: 'grammar:${note.id}',
                                      question: note.thread[ti].question,
                                      answer: note.thread[ti].answer,
                                      lang: note.langCode,
                                      word: note.word,
                                      sentence: note.sentence,
                                      markdown: note.markdown,
                                      category: _qaCategory(note),
                                      categoryLabel: grammarCardInfo(_qaCategory(note)).label(
                                          Localizations.localeOf(context).languageCode),
                                      onLockChanged: (_) async {
                                        AdminSync.grammarLocksChanged(note);
                                        return true;
                                      },
                                    ),
                                  _MiniAction(
                                    icon: Icons.edit_outlined,
                                    label: context.l10n.grammar_edit,
                                    color: c.teal,
                                    onTap: _loading
                                        ? null
                                        : () => _startEdit(
                                            ti, note.thread[ti].question),
                                  ),
                                ],
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: c.goldSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            // 🧬 🔊 بالا سمتِ راست + چیپ‌های ترجمه، همه داخلِ کادر
                            // ⚡ با باز شدنِ کیبورد کلِ صفحه دوباره ساخته می‌شود؛ این ویجت
                            // اگر متنِ جواب عوض نشده باشد دوباره ساخته نمی‌شود (جلوگیری از هنگ).
                            child: _TurnAnswer(
                              answer: note.thread[ti].answer,
                              langCode: note.langCode,
                            ),
                          ),
                          // جوابِ AI: فقط «رفرش» (آخرین جواب)، بدون «ویرایش»
                          if (ti == note.thread.length - 1)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  _MiniAction(
                                    icon: Icons.refresh,
                                    label: context.l10n.speaking_refresh,
                                    color: c.teal,
                                    onTap: _loading
                                        ? null
                                        : () => _ask(
                                            note.thread[ti].question, ti),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    ),

                  if (note.thread.length > _shownTurns)
                    NearEnd(
                      onNear: () =>
                          setState(() => _shownTurns += _kTurnPage),
                    ),

                  // ═══ کادرِ پرسش از همین یادداشت ═══
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.cardBorder)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            minLines: 1,
                            maxLines: 5,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            style: TextStyle(color: c.ink, fontSize: 12.5),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText:
                                  context.l10n.grammar_note_ask_placeholder,
                              hintStyle:
                                  TextStyle(color: c.inkSoft, fontSize: 12),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 9),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: c.cardBorder),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: c.gold),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _ctrl,
                          builder: (_, v, __) {
                            final canAsk =
                                v.text.trim().isNotEmpty && !_loading;
                            return Opacity(
                          opacity: canAsk || _loading ? 1 : 0.6,
                          child: Material(
                            color: c.gold,
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: canAsk ? () => _ask() : null,
                              child: Container(
                                constraints: const BoxConstraints(
                                    minWidth: 48, minHeight: 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                alignment: Alignment.center,
                                child: _loading
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 1.8,
                                            color: Colors.white),
                                      )
                                    : Text(
                                        context.l10n.grammar_ask,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        );
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _error,
                              style: TextStyle(color: c.rose, fontSize: 11),
                            ),
                          ),
                          if (_failedQ.isNotEmpty)
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _loading ? null : () => _ask(_failedQ, _failedIndex),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: c.teal,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.replay,
                                        size: 12, color: Colors.white),
                                    const SizedBox(width: 4),
                                    Text(
                                      context.l10n.grammar_try_again,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}


class _MiniAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final col = onTap == null ? color.withOpacity(0.4) : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: col),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(
                    color: col, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}


/// جوابِ یک پرسش‌وپاسخِ گرامر. زیردرختِ ساخته‌شده کش می‌شود تا هنگامِ بازسازیِ والد
/// (مثلاً با باز شدنِ کیبورد) اگر جواب همان است، مارک‌داونِ سنگین دوباره ساخته نشود.
class _TurnAnswer extends StatefulWidget {
  final String answer;
  final String langCode;
  const _TurnAnswer({required this.answer, required this.langCode});

  @override
  State<_TurnAnswer> createState() => _TurnAnswerState();
}

class _TurnAnswerState extends State<_TurnAnswer> {
  Widget? _cache;
  String? _cacheAnswer;
  String? _cacheLang;

  @override
  Widget build(BuildContext context) {
    final a = widget.answer;
    final l = widget.langCode;
    if (_cache == null || _cacheAnswer != a || _cacheLang != l) {
      _cacheAnswer = a;
      _cacheLang = l;
      _cache = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: MiniMarkdown(code: l, text: decodeHtmlEntities(a))),
              AiBubbleActions(text: a),
            ],
          ),
          AiAnswerTools(text: a),
        ],
      );
    }
    return _cache!;
  }
}

/// آیکونِ منبعِ گرامر (به‌جای متنِ بلند)؛ با onTap نقشِ فیلتر دارد.
class _SourceIcon extends StatelessWidget {
  final String asset;
  final String? emoji;
  final String tooltip;
  final bool active;
  final VoidCallback? onTap;
  const _SourceIcon({
    required this.asset,
    required this.tooltip,
    this.emoji,
    this.active = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final size = onTap == null ? 26.0 : 34.0;
    final icon = Semantics(
      label: tooltip,
      button: onTap != null,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: onTap == null
              ? null
              : Border.all(
                  color: active ? c.gold : c.cardBorder,
                  width: active ? 2 : 1),
        ),
        child: emoji != null
            ? FittedBox(
                child: Padding(
                    padding: const EdgeInsets.all(1), child: Text(emoji!)))
            : Image.asset(asset, fit: BoxFit.contain),
      ),
    );
    if (onTap == null) return icon;
    return GestureDetector(onTap: onTap, child: icon);
  }
}
