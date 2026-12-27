import '../../../core/usage/pro_status.dart';
import '../../../core/usage/words_index.dart' show LevelAvailability;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../tabs/_hope_panel.dart' show uiContentDirection;
import 'word_voice_practice.dart';
import '../../../app.dart';
import '../../../core/widgets/level_chips.dart';
import '../../../core/models/daily_word.dart';
import '../../../core/player_sync/card_translation.dart';
import '../../../core/player_sync/player_track.dart';
import '../../../core/player_sync/sync_widgets.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/providers/my_dictionary_provider.dart';
import '../../../core/providers/read_ids_provider.dart';
import '../../../core/providers/words_filter_provider.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/widgets/locked_words_card.dart';
import '../../../core/widgets/range_card.dart';
import '../../../core/widgets/card_view_toggle.dart';
import '../../shell/widgets/shell_header.dart';
import 'word_card.dart';

/// تعدادِ لغتی که در هر «بخش» رندر می‌شود (مثل WORDS_PAGE_SIZE در Hope).
/// با رسیدنِ اسکرول به ته، بخشِ بعدی خودکار اضافه می‌شود.
const int kWordsPageSize = 60;

/// گزینه‌های مرتب‌سازیِ لیستِ لغات — همان WORD_LIST_SORT_OPTIONS در Hope
/// (sortHelpers.js): پیش‌فرض / نام الف→ی / نام ی→الف / سطح ساده→سخت / سطح سخت→ساده
enum WordListSort { byDefault, nameAsc, nameDesc, levelAsc, levelDesc }

const Map<String, int> _kLevelRank = {
  'A1': 1,
  'A2': 2,
  'B1': 3,
  'B2': 4,
  'C1': 5,
  'C2': 6,
};

class WordListView extends ConsumerStatefulWidget {
  /// شناسه‌ی لیست برای ذخیره‌ی «خوانده‌شده‌ها» ('words' / 'slang' / …)
  final String listId;

  /// لیستِ ادغام‌شده: شناسه‌ی ذخیره‌ی «خوانده‌شده»ی هر لغت (null = همان [listId])
  final String Function(DailyWord w)? listIdOf;

  /// لیست لغات (خالیه = حالت خالی)
  final List<DailyWord> words;

  /// آیا داده بارگذاری شده؟
  final bool hasAnyData;

  /// پیام حالت خالی
  /// (اگر null باشد، متنِ محلی‌شده‌ی «چیزی پیدا نشد» نشان داده می‌شود)
  final String? emptyMessage;

  /// هنوز در حال بارگذاری است؟ (به‌جای «بارگذاری نشد» چرخنده نشان بده)
  final bool loading;

  /// عنوانِ بالای لیست (مثل «لغات» در تبِ علاقه‌مندی‌های Hope)
  final String? heading;

  /// ویجتِ اضافه (مثلاً مثال‌های ⭐‌دار) درست زیرِ فیلتر/عنوان
  final Widget? afterHeading;

  /// 💎 نسخه‌ی رایگان: «کلِ لیستِ بدونِ فیلتر». لغاتِ داخلِ اپ فقط ده لغتِ رایگانِ هر دسته‌اند
  /// (بقیه اصلاً روی گوشی نیست). null = قفلی ندارد (مثلاً علاقه‌مندی‌ها).
  final List<DailyWord>? freeSource;

  /// 💎 کارتِ «لغاتِ قفل‌شده» (شمارِ کل/قفل/تفکیک) برای کاربرِ رایگان؛ null = چیزی قفل نیست.
  final LockedWordsInfo? lockedInfo;

  /// 💎 وضعیتِ هر سطح برای چیپ‌های سطح (قفل / خالی)؛ null = همه‌ی سطح‌ها عادی.
  final LevelAvailability? levelAvailability;

  /// 🗂️ حالتِ «شبکه‌ی دسته‌ها»: لیستِ لغات/بازه/مرتب‌سازی/کارتِ قفل پنهان می‌شوند و فقط
  /// فیلترِ سطح + جستجو + [afterHeading] (شبکه‌ی دسته‌ها) دیده می‌شود.
  final bool gridMode;

  /// ویجتِ بالای چیپ‌های سطح (مثلاً چیپ‌های مرحله: همه / Primary School)
  final Widget? topSlot;

  /// true = چیپ‌های سطحِ A1…C2 پنهان می‌شوند (مثلاً در نمای Primary School)
  final bool hideLevelChips;

  /// false = کنارِ کادرِ جستجو دکمه‌ی نمای کارت‌ها نیاید
  final bool showViewToggle;

  const WordListView({
    this.showViewToggle = true,
    super.key,
    required this.listId,
    this.listIdOf,
    required this.words,
    required this.hasAnyData,
    this.emptyMessage,
    this.loading = false,
    this.heading,
    this.afterHeading,
    this.freeSource,
    this.lockedInfo,
    this.levelAvailability,
    this.gridMode = false,
    this.topSlot,
    this.hideLevelChips = false,
  });

  @override
  ConsumerState<WordListView> createState() => _WordListViewState();
}

class _WordListViewState extends ConsumerState<WordListView> {
  final WordVoiceController _voice = WordVoiceController();
  // کنترلرِ جستجو (برای دکمه‌ی ✕ پاک‌کردنِ متن)
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl =
        TextEditingController(text: ref.read(wordsFilterProvider).query);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _voice.dispose();
    super.dispose();
  }

  /// سمتِ چپِ فیلدِ جستجو: ✕ (وقتی متن هست). [prefix] = آیکونِ ابتدای فیلد.
  Widget? _searchSide(dynamic c, WordsFilterNotifier notifier,
      TextDirection dir, bool prefix) {
    final leftIsPrefix = dir == TextDirection.ltr;
    final search = Icon(Icons.search, color: c.inkSoft, size: 19);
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
                notifier.setQuery('');
              },
            ),
    );
  }

  // بازه‌ی دستیِ کاربر (null = خودکار)
  int? _from;
  int? _to;

  // مرزِ بالاییِ «خودکار» — با اسکرول به ته، kWordsPageSize تا زیاد می‌شود.
  int _autoTo = kWordsPageSize;

  // مرتب‌سازی (مثل Hope) + کشِ لیستِ مرتب‌شده تا identity ثابت بماند
  WordListSort _sort = WordListSort.byDefault;
  List<DailyWord>? _sortedSrc;
  WordListSort? _sortedKey;
  List<DailyWord> _sortedList = const <DailyWord>[];

  List<DailyWord> _applySort(List<DailyWord> src) {
    if (_sort == WordListSort.byDefault) return src;
    if (identical(_sortedSrc, src) && _sortedKey == _sort) return _sortedList;
    final arr = [...src];
    int rank(DailyWord w) => _kLevelRank[w.level] ?? 99;
    switch (_sort) {
      case WordListSort.nameAsc:
        arr.sort((a, b) => a.en.toLowerCase().compareTo(b.en.toLowerCase()));
        break;
      case WordListSort.nameDesc:
        arr.sort((a, b) => b.en.toLowerCase().compareTo(a.en.toLowerCase()));
        break;
      case WordListSort.levelAsc:
        arr.sort((a, b) => rank(a).compareTo(rank(b)));
        break;
      case WordListSort.levelDesc:
        arr.sort((a, b) => rank(b).compareTo(rank(a)));
        break;
      case WordListSort.byDefault:
        break;
    }
    _sortedSrc = src;
    _sortedKey = _sort;
    _sortedList = arr;
    return arr;
  }

  String _sortLabel(WordListSort m) {
    final L = context.l10n;
    switch (m) {
      case WordListSort.byDefault:
        return L.sort_default;
      case WordListSort.nameAsc:
        return L.sort_name_asc;
      case WordListSort.nameDesc:
        return L.sort_name_desc;
      case WordListSort.levelAsc:
        return L.sort_level_asc;
      case WordListSort.levelDesc:
        return L.sort_level_desc;
    }
  }

  String _sigLevel = '';
  String _sigQuery = '';

  // برای ثابت‌ماندنِ revision پلیر (identical) تا هر build دوباره ثبت نشود
  List<DailyWord> _visible = const <DailyWord>[];
  List<DailyWord>? _visibleSrc;
  int _visibleFrom = -1;
  int _visibleTo = -1;

  void _resetRange() {
    _from = null;
    _to = null;
    _autoTo = kWordsPageSize;
  }

  // 💎 فقط لغاتِ رایگان (و شخصی) — نتیجه کش می‌شود تا identityِ لیست ثابت بماند (پلیر/اسکرول)
  List<DailyWord>? _gateIn;
  List<DailyWord>? _gateFree;
  bool? _gatePro;
  List<DailyWord> _gateOut = const <DailyWord>[];
  Set<String> _gateIds = const <String>{};
  List<DailyWord>? _gateIdsSrc;

  List<DailyWord> _gate(List<DailyWord> src, bool pro) {
    final free = widget.freeSource;
    if (pro || free == null) return src;
    if (!identical(_gateIdsSrc, free)) {
      _gateIdsSrc = free;
      _gateIds = {for (final w in free) w.sid};
      _gateIn = null; // لیستِ پایه عوض شد → دوباره حساب کن
    }
    if (identical(_gateIn, src) && identical(_gateFree, free) && _gatePro == pro) {
      return _gateOut;
    }
    final out = <DailyWord>[
      for (final w in src)
        if (w.isPersonal || _gateIds.contains(w.sid)) w,
    ];
    _gateIn = src;
    _gateFree = free;
    _gatePro = pro;
    _gateOut = out;
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final L = context.l10n;
    final isPro = ref.watch(isProProvider);
    final words = _applySort(_gate(widget.words, isPro));
    final lockedInfo = isPro ? null : widget.lockedInfo;
    // 💎 چیپ‌های سطح از «ایندکسِ شمارش» می‌آیند: سطحِ بدونِ لغتِ رایگان = قفل (ولی قابلِ
    // انتخاب؛ کارتِ قفل شمارِ لغاتِ آن سطح را نشان می‌دهد)، سطحِ بدونِ هیچ لغت = کم‌رنگ.
    final avail = isPro ? null : widget.levelAvailability;
    final lockedLevels = avail?.locked ?? const <String>{};
    final emptyLevels = avail?.empty ?? const <String>{};
    final c = context.appColors;
    final sel = ref.watch(languageSelectionProvider);
    final filter = ref.watch(wordsFilterProvider);
    final notifier = ref.read(wordsFilterProvider.notifier);
    final listIdOf = widget.listIdOf;
    final readIds = listIdOf == null
        ? ref.watch(readIdsProvider(widget.listId))
        : <String>{
            ...ref.watch(readIdsProvider('words')),
            ...ref.watch(readIdsProvider('vocab-in-use')),
            ...ref.watch(readIdsProvider('slang')),
          };
    String listOf(DailyWord w) => listIdOf?.call(w) ?? widget.listId;
    void setRead(Iterable<DailyWord> items, bool value) {
      final byList = <String, List<String>>{};
      for (final w in items) {
        (byList[listOf(w)] ??= <String>[]).add(w.sid);
      }
      byList.forEach((id, ids) =>
          ref.read(readIdsProvider(id).notifier).setMany(ids, value));
    }

    // با عوض‌شدنِ سطح/جستجو، بازه به ابتدای لیست برمی‌گردد (مثل Hope)
    if (filter.levelsSig != _sigLevel || filter.query != _sigQuery) {
      _sigLevel = filter.levelsSig;
      _sigQuery = filter.query;
      _resetRange();
    }

    final total = words.length;
    final defaultTo = total == 0 ? 0 : math.min(total, _autoTo);
    final from = total == 0
        ? 1
        : (_from ?? 1).clamp(1, total).toInt();
    final to = total == 0
        ? 0
        : (_to ?? defaultTo).clamp(from, total).toInt();

    if (!identical(_visibleSrc, words) ||
        _visibleFrom != from ||
        _visibleTo != to) {
      _visible = total == 0
          ? const <DailyWord>[]
          : words.sublist(from - 1, to);
      _visibleSrc = words;
      _visibleFrom = from;
      _visibleTo = to;
    }
    final visible = _visible;

    // (علامت‌گذاریِ خودکارِ لغتِ در حال خوانش حذف شد؛ فقط دستی با تیک/«علامت‌گذاری همه»)
    final readInRange =
        visible.where((w) => readIds.contains(w.sid)).length;
    final readTotal = words.where((w) => readIds.contains(w.sid)).length;
    final hasMore = _to == null && to < total;

    // مبدأ و مقصدِ یکسان (مثلاً هر دو عربی) → هر زبان فقط یک‌بار
    final langsToShow = <String>[
      if (sel.native != 'en' && !sel.targets.contains(sel.native)) sel.native,
      ...sel.targets.where((t) => t != 'en'),
    ].toSet().toList();

    // مثل Hope: سطح‌ها، مرتب‌سازی و جستجو بخشی از خودِ محتوا هستند و
    // همراه لیست اسکرول می‌شوند (ثابت روی صفحه نمی‌مانند). برای اینکه فیلدِ
    // جستجو هنگام خالی‌شدنِ نتایج از بین نرود، یک CustomScrollView ثابت
    // داریم و فقط اسلیورِ زیرِ فیلترها عوض می‌شود.
    final filterHeader =
    Container(
              color: c.paper,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.topSlot != null) ...[
                    widget.topSlot!,
                    const SizedBox(height: 8),
                  ],
                  if (!widget.hideLevelChips)
                    LevelChipsMulti(
                      selected: filter.levels,
                      onChanged: notifier.setLevels,
                      lockedLevels: lockedLevels,
                      disabledLevels: emptyLevels,
                      selectLocked: true,
                    ),
                  const SizedBox(height: 8),
                  if (!widget.gridMode)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: PopupMenuButton<WordListSort>(
                      initialValue: _sort,
                      color: c.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onSelected: (m) => setState(() {
                        _sort = m;
                        _resetRange();
                      }),
                      itemBuilder: (_) => WordListSort.values.map((m) {
                        return PopupMenuItem<WordListSort>(
                          value: m,
                          height: 40,
                          child: Row(
                            children: [
                              if (m == _sort)
                                Icon(Icons.check, size: 16, color: c.gold)
                              else
                                const SizedBox(width: 16),
                              const SizedBox(width: 8),
                              Text(_sortLabel(m),
                                  style: TextStyle(
                                      color: c.ink, fontSize: 13.5)),
                            ],
                          ),
                        );
                      }).toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.paperDark.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.cardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort, size: 14, color: c.inkSoft),
                            const SizedBox(width: 6),
                            Text('${L.sort_label}: ${_sortLabel(_sort)}',
                                style: TextStyle(
                                    color: c.ink,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(width: 3),
                            Icon(Icons.keyboard_arrow_down,
                                size: 14, color: c.inkSoft),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // فاصله‌ی بالای جستجو فقط وقتی دکمه‌ی مرتب‌سازی دیده می‌شود
                  if (!widget.gridMode) const SizedBox(height: 8),
                  // 🗂️ دکمه‌ی نمای کارت‌ها (فقط در شبکه‌ی دسته‌ها) قبل از کادرِ جستجو
                  Row(
                    children: [
                      if (widget.gridMode && widget.showViewToggle) ...[
                        CardViewToggle(
                          size: 46,
                          scope: widget.listId.startsWith('words_primary')
                              ? 'primary'
                              : (widget.listId == 'vocab-in-use'
                                  ? 'vocab'
                                  : widget.listId),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: c.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: c.cardBorder, width: 1),
                                ),
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: notifier.setQuery,
                                  textAlign: TextAlign.start,
                                  style: TextStyle(color: c.ink, fontSize: 13.5),
                                  decoration: InputDecoration(
                                    hintText: L.phrasebook_search_words,
                                    hintStyle: TextStyle(
                                        color: c.inkSoft.withOpacity(0.55), fontSize: 13.5),
                                    // ✕ همیشه سمتِ چپِ کادر (در LTR جای 🔍 می‌نشیند، در RTL کنارِ آن)
                                    prefixIcon: _searchSide(
                                        c, notifier, Directionality.of(context), true),
                                    suffixIcon: _searchSide(
                                        c, notifier, Directionality.of(context), false),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 13),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            );

    return SyncPlayScope(
      // فقط بازه‌ی نمایش‌داده‌شده خوانده/ردیابی می‌شود (مثل Hope)
      revision: visible,
      mode: TrackMode.words,
      itemsBuilder: () {
        // ترجمه‌ی همه‌ی لغت‌ها برای پلیر/نوتیفیکیشن ثبت می‌شود (نه فقط کارت‌های دیده‌شده)
        for (final w in visible) {
          CardTranslations.register(w.en, w.lang, <String, String>{
            ...w.translations,
            if (w.fa.isNotEmpty && !w.translations.containsKey('fa'))
              'fa': w.fa,
          });
        }
        return [
          for (final w in visible) SyncItem(w.sid, w.en, lang: w.lang),
        ];
      },
      // محتوا طبقِ زبانِ رابط (فارسی/عربی RTL، بقیه LTR)؛ ShellHeader خودش RTL می‌ماند
      child: Directionality(
        textDirection: uiContentDirection(context),
        child: CustomScrollView(
        cacheExtent: 600,
        slivers: [
          const SliverToBoxAdapter(child: ShellHeader()),
          SliverToBoxAdapter(child: filterHeader),
          if (widget.afterHeading != null)
            SliverToBoxAdapter(child: widget.afterHeading!),
          if (widget.heading != null && words.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.heading!,
                    style: TextStyle(
                      color: c.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          if (words.isNotEmpty && !widget.gridMode)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: RangeCard(
                  label: widget.listId == 'favorites'
                      ? L.phrasebook_favorites_words_heading
                      : L.dictionary_range_label,
                  max: total,
                  from: from,
                  to: to,
                  readInRange: readInRange,
                  totalInRange: visible.length,
                  readTotal: readTotal,
                  onFromChanged: (v) => setState(() => _from = v),
                  onToChanged: (v) => setState(() => _to = v),
                  onMarkRead: () => setRead(visible, true),
                  onClear: () => setRead(visible, false),
                  extraAction: widget.listId == 'favorites'
                      ? null
                      : WordVoiceButton(controller: _voice),
                ),
              ),
            ),
          // 🎙️ پنلِ ویدیو کالِ تمرینِ لغاتِ بازه‌ی نمایش‌داده‌شده (با دکمه‌ی ردیفِ بالا شروع می‌شود)
          if (words.isNotEmpty &&
              !widget.gridMode &&
              widget.listId != 'favorites')
            SliverToBoxAdapter(
              child: WordVoicePractice(
                  words: visible,
                  controller: _voice,
                  listId: widget.listId,
                  listIdOf: widget.listIdOf),
            ),
          // (کاربرِ رایگان با جستجوی بی‌نتیجه هم «Nothing found» نمی‌بیند؛ کارتِ قفل
          // توضیح می‌دهد جستجو فقط روی لغاتِ رایگان است)
          if (widget.gridMode)
            const SliverToBoxAdapter(child: SizedBox.shrink())
          else if (words.isEmpty &&
              (lockedInfo == null || (widget.loading && !widget.hasAnyData)))
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(
                c: c,
                hasData: widget.hasAnyData,
                loading: widget.loading && !widget.hasAnyData,
                message: widget.emptyMessage ?? L.dialogs_no_results,
              ),
            )
          else if (words.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) {
                    if (i >= visible.length) {
                      // سنتینلِ اسکرولِ بی‌نهایت: با ورود به دید، بخشِ بعدی
                      return _LoadMoreSentinel(
                        key: ValueKey('more-$to'),
                        onVisible: () {
                          if (!mounted) return;
                          setState(() {
                            _autoTo = math.min(
                                math.max(_autoTo, to) + kWordsPageSize,
                                total);
                          });
                        },
                      );
                    }
                    final w = visible[i];
                    return WordCard(
                      key: ValueKey('word-${w.sid}'),
                      id: w.sid,
                      en: w.en,
                      fa: w.fa,
                      level: w.level,
                      pos: w.pos,
                      lang: w.lang,
                      langsToShow: w.lang == 'en'
                          ? langsToShow
                          : <String>[
                              if (!sel.targets.contains(sel.native)) sel.native,
                              ...sel.targets,
                            ].where((t) => t != w.lang).toSet().toList(),
                      isPersonal: w.isPersonal,
                      knownTranslations: w.translations,
                      isRead: readIds.contains(w.sid),
                      onToggleRead: () => ref
                          .read(readIdsProvider(listOf(w)).notifier)
                          .toggle(w.sid),
                      onRemove: w.isPersonal
                          ? () => ref
                              .read(wordsTabHiddenProvider.notifier)
                              .hide(w.en)
                          : null,
                    );
                  },
                  childCount: visible.length + (hasMore ? 1 : 0),
                ),
              ),
            ),
          // 🔒 لغاتِ قفل‌شده: کل چندتاست، چندتا رایگان است، قفل‌شده‌ها مربوط به چیست
          if (!widget.gridMode &&
              !isPro &&
              widget.freeSource != null &&
              lockedInfo != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    12, words.isEmpty ? 12 : 0, 12, 90),
                child: LockedWordsCard(
                    info: lockedInfo, emptyResults: words.isEmpty),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

/// نشانگرِ انتهای لیست: وقتی ساخته شد (یعنی کاربر به ته رسید) یک‌بار
/// onVisible را صدا می‌زند تا بخشِ بعدیِ لغات اضافه شود.
class _LoadMoreSentinel extends StatefulWidget {
  final VoidCallback onVisible;
  const _LoadMoreSentinel({super.key, required this.onVisible});

  @override
  State<_LoadMoreSentinel> createState() => _LoadMoreSentinelState();
}

class _LoadMoreSentinelState extends State<_LoadMoreSentinel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVisible();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
}

/// حالت خالی / در حال بارگذاری لیست
class _EmptyState extends StatelessWidget {
  final AppThemeColorsExt c;
  final bool hasData;
  final bool loading;
  final String message;

  const _EmptyState({
    required this.c,
    required this.hasData,
    required this.message,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: c.gold),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasData ? Icons.search_off : Icons.hourglass_empty,
              size: 38,
              color: c.inkSoft.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            Text(
              hasData ? message : context.l10n.wordlist_not_loaded,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: c.inkSoft,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
