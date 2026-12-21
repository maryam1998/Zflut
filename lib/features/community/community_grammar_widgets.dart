// 🌍 ویجت‌های «گرامرهای جامعه» که در چند صفحه استفاده می‌شوند:
//   • CommunityGrammarCard      — کارتِ فشرده‌ی گرامر (سطح، دسته، عنوان، پیش‌نمایش، ذخیره/بازدید)
//   • CommunityGrammarSection   — «از بقیه کاربران» زیرِ لیستِ هر زبانِ تبِ گرامر (۵ مورد + نمایش بیشتر)
//   • SavedCommunityGrammarList — چیپِ «گرامر» در کتابخانه (فقط گرامرهای ذخیره‌شده از جامعه؛ بدونِ Share)
//   • HomeSuggestions           — «پیشنهاد برای شما» (ردیف‌های افقیِ خودکار: ویدیو، داستان، گرامر، متن)
//
// 💰 همه‌ی این‌ها فقط D1 را می‌خوانند؛ هیچ AI/اعتباری مصرف نمی‌شود.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/community/community_api.dart';
import '../../core/constants/level_colors.dart';
import '../../core/constants/topic_images.dart' show storyTopicImageFor, TopicImage;
import '../../core/constants/supported_languages.dart' show langDisplayName;
import '../../core/models/grammar_note.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/reader_providers.dart';
import '../../core/providers/story_library_provider.dart' show SavedStory;
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import '../story/story_topic.dart' show storyCardKey;
import '../tabs/_hope_panel.dart' show autoDir, HopeCard;
import '../tabs/grammar_topic.dart' show grammarCardInfo;
import 'yt_card_bits.dart';
import 'community_share.dart' show ct, CommunityShare;
import 'community_tab.dart' show showCommunityDetail, communityRequestProvider, CommunityRequest;

String _ui(BuildContext c) => Localizations.localeOf(c).languageCode;

Widget _pill(String t, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(t, style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w800)),
    );

/// چیپِ سطحِ CEFR با رنگِ همان سطح در برنامه.
Widget communityLevelPill(String level) {
  final col = levelColor(level);
  return _pill(level, col.withOpacity(0.16), col);
}

// ───────────────────────── کارتِ فشرده ─────────────────────────
class CommunityGrammarCard extends StatelessWidget {
  final CommunityCard card;
  final VoidCallback onTap;
  final int? rank; // شماره‌ی گرد (صفحه‌ی اصلی)
  const CommunityGrammarCard({super.key, required this.card, required this.onTap, this.rank});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = _ui(context);
    final cat = card.category.isEmpty ? '' : grammarCardInfo(card.category).label(ui);
    return HopeCard(
      padding: const EdgeInsets.all(12),
      radius: 14,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rank != null)
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsetsDirectional.only(end: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.goldSoft, shape: BoxShape.circle),
                child: Text('$rank', style: TextStyle(color: c.gold, fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (card.level.isNotEmpty) communityLevelPill(card.level),
                    if (cat.isNotEmpty) _pill(cat, c.goldSoft, c.ink),
                    if (card.lang.isNotEmpty) _pill(langDisplayName(context, card.lang), c.surfaceRead, c.inkSoft),
                  ]),
                  const SizedBox(height: 6),
                  Text(card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(card.title),
                      style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                  if (card.preview.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(card.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(card.preview),
                        style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
                  ],
                  if (kShowCommunityCounters) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.bookmark_border, size: 14, color: c.inkSoft),
                    const SizedBox(width: 2),
                    Text(ct(context, 'ذخیره ${card.saves}', 'Saved ${card.saves}'),
                        style: TextStyle(color: c.inkSoft, fontSize: 11)),
                    const SizedBox(width: 12),
                    Icon(Icons.remove_red_eye_outlined, size: 14, color: c.inkSoft),
                    const SizedBox(width: 2),
                    Text(ct(context, 'بازدید ${card.views}', 'Views ${card.views}'),
                        style: TextStyle(color: c.inkSoft, fontSize: 11)),
                  ]),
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

// ───────────────────────── «از بقیه کاربران» (تبِ گرامر) ─────────────────────────
class CommunityGrammarSection extends ConsumerStatefulWidget {
  final String lang;
  final String category; // خالی = همه‌ی دسته‌ها
  const CommunityGrammarSection({super.key, required this.lang, this.category = ''});

  @override
  ConsumerState<CommunityGrammarSection> createState() => _CommunityGrammarSectionState();
}

class _CommunityGrammarSectionState extends ConsumerState<CommunityGrammarSection> {
  static const int _step = 5;
  final List<CommunityCard> _items = [];
  int _next = 0;
  bool _loading = true;
  bool _more = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void didUpdateWidget(covariant CommunityGrammarSection old) {
    super.didUpdateWidget(old);
    if (old.lang != widget.lang || old.category != widget.category) _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    final gen = ++_gen;
    if (reset) {
      setState(() {
        _loading = true;
        _items.clear();
        _next = 0;
      });
    } else {
      setState(() => _more = true);
    }
    final r = await CommunityApi.list(
      kind: 'grammar',
      lang: widget.lang,
      category: widget.category,
      sort: 'popular',
      limit: _step,
      offset: reset ? 0 : _next,
      excludeMine: true,
    );
    if (!mounted || gen != _gen) return;
    setState(() {
      _loading = false;
      _more = false;
      if (r.ok) {
        final seen = _items.map((e) => e.id).toSet();
        _items.addAll(r.data!.items.where((e) => !seen.contains(e.id)));
        _next = r.data!.next;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if (_items.isEmpty) return const SizedBox.shrink(); // آفلاین/خالی: جای خالیِ اضافه نشان نده
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Icon(Icons.groups_outlined, size: 18, color: c.gold),
            const SizedBox(width: 6),
            Expanded(
              child: Text(ct(context, 'از بقیه کاربران', 'From other users'),
                  style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
            ),
            TextButton(
              onPressed: () {
                ref.read(communityRequestProvider.notifier).state =
                    CommunityRequest(kind: 'grammar', lang: widget.lang);
                // تبِ جامعه با go_router باز می‌شود
                _goCommunity(context);
              },
              child: Text(ct(context, 'همه', 'All'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 6),
          for (final it in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CommunityGrammarCard(card: it, onTap: () => showCommunityDetail(context, it)),
            ),
          if (_next > 0)
            _more
                ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)))
                : OutlinedButton(
                    onPressed: () => _load(reset: false),
                    child: Text(ct(context, 'نمایش بیشتر', 'Show more')),
                  ),
        ],
      ),
    );
  }
}

// ───────────────────────── گرامرهای ذخیره‌شده از جامعه (کتابخانه) ─────────────────────────
class SavedCommunityGrammarList extends ConsumerStatefulWidget {
  const SavedCommunityGrammarList({super.key});

  @override
  ConsumerState<SavedCommunityGrammarList> createState() => _SavedCommunityGrammarListState();
}

class _SavedCommunityGrammarListState extends ConsumerState<SavedCommunityGrammarList> {
  final _search = TextEditingController();
  String? _open;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = _ui(context);
    final all = [
      for (final n in ref.watch(grammarNotesProvider))
        if (n.id.startsWith('cm:')) n,
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    final q = _search.text.trim().toLowerCase();
    final list = q.isEmpty
        ? all
        : [
            for (final n in all)
              if (n.word.toLowerCase().contains(q) ||
                  n.sentence.toLowerCase().contains(q) ||
                  n.markdown.toLowerCase().contains(q))
                n,
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: c.cardBorder),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            Icon(Icons.search, size: 15, color: c.inkSoft),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: c.ink, fontSize: 13),
                decoration: InputDecoration(
                  hintText: ct(context, 'جستجو در گرامرهای ذخیره‌شده…', 'Search saved grammar…'),
                  hintStyle: TextStyle(color: c.inkSoft.withOpacity(0.6), fontSize: 13),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.gold.withOpacity(0.6)),
          ),
          child: Text(
            ct(
              context,
              'فقط گرامرهایی که از «گرامرهای جامعه» ذخیره کرده‌ای اینجا می‌آید. نکته‌های خودت در تبِ گرامر هستند و از همان‌جا به اشتراک گذاشته می‌شوند.',
              'Only grammar notes you saved from Community appear here. Your own notes live in the Grammar tab, where you can share them.',
            ),
            style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.7),
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              all.isEmpty
                  ? ct(context, 'هنوز گرامری از جامعه ذخیره نکرده‌ای.', 'You have not saved any community grammar yet.')
                  : ct(context, 'چیزی پیدا نشد.', 'Nothing found.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: c.inkSoft, fontSize: 13),
            ),
          )
        else
          for (final n in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _SavedCard(
                note: n,
                ui: ui,
                open: _open == n.id,
                onTap: () => setState(() => _open = _open == n.id ? null : n.id),
              ),
            ),
      ],
    );
  }
}

class _SavedCard extends StatelessWidget {
  final GrammarNote note;
  final String ui;
  final bool open;
  final VoidCallback onTap;
  const _SavedCard({required this.note, required this.ui, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final title = note.word.trim().isNotEmpty ? note.word : note.sentence;
    final plain = note.markdown.replaceAll(RegExp(r'[#*_`>|~-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return HopeCard(
      padding: const EdgeInsets.all(12),
      radius: 14,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (note.level.isNotEmpty) communityLevelPill(note.level),
              _pill(langDisplayName(context, note.langCode), c.surfaceRead, c.inkSoft),
              _pill(ct(context, 'از جامعه', 'Community'), c.goldSoft, c.ink),
            ]),
            const SizedBox(height: 6),
            Text(title,
                maxLines: open ? 4 : 2,
                overflow: TextOverflow.ellipsis,
                textDirection: autoDir(title),
                style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
            if (!open && plain.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(plain,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: autoDir(plain),
                  style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
            ],
            if (open) ...[
              const Divider(height: 18),
              SelectableText(note.markdown.isEmpty ? '' : note.markdown,
                  textDirection: autoDir(note.markdown),
                  style: TextStyle(color: c.ink, fontSize: 13.5, height: 1.8)),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── صفحه‌ی اصلی: «پیشنهاد برای شما» ─────────────────────────
/// ویدیو، داستان و گرامر (برای زبان‌های یادگیریِ کاربر).
/// «همه» کاربر را به تبِ جامعه می‌برد. اگر هیچ محتوایی نبود (یا آفلاین)، چیزی نشان داده نمی‌شود.
class _SuggSnap {
  final int ts;
  final List<CommunityCard> videos;
  final List<CommunityCard> stories;
  final List<CommunityCard> grammar;
  final List<CommunityCard> texts;
  const _SuggSnap(this.ts, this.videos, this.stories, this.grammar, [this.texts = const []]);
}

// ⚡ کشِ «پیشنهاد برای شما»: در حافظه + SharedPreferences (برای بازشدنِ فوریِ بعدی). تازه‌سازی بی‌صدا در پس‌زمینه.
final Map<String, _SuggSnap> _suggMem = {};
const String _kSuggPrefKey = 'zflut-home-sugg-v1';
const int _kSuggFreshMs = 90 * 1000;
int _suggMutSeen = 0; // آخرین شمارنده‌ی «نوشتن» که این کش دیده (انتشار/حذف/سنجاق → کهنه)

class HomeSuggestions extends ConsumerStatefulWidget {
  const HomeSuggestions({super.key});

  @override
  ConsumerState<HomeSuggestions> createState() => _HomeSuggestionsState();
}

class _HomeSuggestionsState extends ConsumerState<HomeSuggestions> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true; // با اسکرول نابود نشود → دوباره بارگذاری/پرش نداشته باشد

  bool _admin = false; // 👑 فقط مدیرِ برنامه (تصمیم با سرور)
  bool _edit = false; // 👑 حالتِ ویرایشِ ترتیب/حذف

  @override
  void initState() {
    super.initState();
    CommunityApi.isAdmin().then((v) {
      if (mounted && v) setState(() => _admin = true);
    });
    CommunityApi.changes.addListener(_onChanged);
  }

  @override
  void dispose() {
    CommunityApi.changes.removeListener(_onChanged);
    super.dispose();
  }

  // بعد از انتشار/حذف/سنجاق، همین صفحه بدونِ بستنِ برنامه تازه می‌شود
  void _onChanged() {
    if (mounted && _langKey.isNotEmpty) {
      _load(ref.read(languageSelectionProvider).targets, _langKey);
    }
  }

  List<CommunityCard> _videos = const [];
  List<CommunityCard> _stories = const [];
  List<CommunityCard> _grammar = const [];
  List<CommunityCard> _texts = const [];
  bool _loaded = false;
  String _langKey = '';

  _SuggSnap? _readSnap(String key) {
    final m = _suggMem[key];
    if (m != null) return m;
    try {
      final raw = ref.read(sharedPrefsProvider).getString(_kSuggPrefKey);
      if (raw == null || raw.isEmpty) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['k'] != key) return null;
      List<CommunityCard> l(dynamic v) => v is List
          ? [for (final e in v) if (e is Map) CommunityCard.fromJson(Map<String, dynamic>.from(e))]
          : <CommunityCard>[];
      final s = _SuggSnap((j['t'] as num?)?.toInt() ?? 0, l(j['v']), l(j['s']), l(j['g']), l(j['x']));
      CommunityApi.seedStats(s.videos);
      _suggMem[key] = s;
      return s;
    } catch (_) {
      return null;
    }
  }

  void _writeSnap(String key, _SuggSnap s) {
    _suggMem[key] = s;
    try {
      ref.read(sharedPrefsProvider).setString(
            _kSuggPrefKey,
            jsonEncode({
              'k': key,
              't': s.ts,
              'v': [for (final c in s.videos) c.toJson()],
              's': [for (final c in s.stories) c.toJson()],
              'g': [for (final c in s.grammar) c.toJson()],
              'x': [for (final c in s.texts) c.toJson()],
            }),
          );
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final langs = ref.read(languageSelectionProvider).targets;
    final key = langs.join(',');
    if (key != _langKey) {
      _langKey = key;
      // ⚡ اول کش (فوری، بدونِ پرش)؛ بعد اگر قدیمی بود بی‌صدا تازه می‌شود
      final snap = _readSnap(key);
      if (snap != null) {
        _videos = snap.videos;
        _stories = snap.stories;
        _grammar = snap.grammar;
        _texts = snap.texts;
        _loaded = true;
      }
      final stale = snap == null ||
          _suggMutSeen != CommunityApi.mutations ||
          DateTime.now().millisecondsSinceEpoch - snap.ts > _kSuggFreshMs;
      if (stale) _load(langs, key);
    }
  }

  Future<void> _load(List<String> langs, String key) async {
    _suggMutSeen = CommunityApi.mutations;
    // 👑 مدیر: داستان/گرامری که خودش به اشتراک گذاشته هم در صفحه‌ی اول دیده شود
    final isAdm = await CommunityApi.isAdmin();
    final res = await Future.wait([
      CommunityApi.list(kind: 'youtube', sort: 'popular', limit: 8, home: true),
      CommunityApi.list(kind: 'story', langs: langs, sort: 'popular', limit: 20, excludeMine: !isAdm, home: true),
      CommunityApi.list(kind: 'grammar', langs: langs, sort: 'popular', limit: 20, excludeMine: !isAdm, home: true),
      CommunityApi.list(kind: 'text', sort: 'popular', limit: 8, home: true),
    ]);
    if (!mounted || key != _langKey) return;
    // شکستِ شبکه، لیستِ قبلی را پاک نکند
    final videos = res[0].ok ? (res[0].data?.items ?? const <CommunityCard>[]) : _videos;
    final stories = res[1].ok ? (res[1].data?.items ?? const <CommunityCard>[]) : _stories;
    final grammar = res[2].ok ? (res[2].data?.items ?? const <CommunityCard>[]) : _grammar;
    final texts = res[3].ok ? (res[3].data?.items ?? const <CommunityCard>[]) : _texts;
    if (res.any((r) => r.ok)) {
      _writeSnap(key, _SuggSnap(DateTime.now().millisecondsSinceEpoch, videos, stories, grammar, texts));
    }
    setState(() {
      _videos = videos;
      _stories = stories;
      _grammar = grammar;
      _texts = texts;
      _loaded = true;
    });
  }

  void _go(String kind) {
    ref.read(communityRequestProvider.notifier).state = CommunityRequest(kind: kind);
    _goCommunity(context);
  }

  // ───────────── 👑 ابزارِ مدیر ─────────────
  void _persist() => _writeSnap(
      _langKey, _SuggSnap(DateTime.now().millisecondsSinceEpoch, _videos, _stories, _grammar, _texts));

  List<CommunityCard> _listOf(String kind) => kind == 'youtube' ? _videos : (kind == 'story' ? _stories : (kind == 'text' ? _texts : _grammar));

  void _setList(String kind, List<CommunityCard> l) {
    if (kind == 'youtube') {
      _videos = l;
    } else if (kind == 'story') {
      _stories = l;
    } else if (kind == 'text') {
      _texts = l;
    } else {
      _grammar = l;
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  /// با انگشت جابه‌جا شد → ترتیبِ جدید (برای همه‌ی کاربران) ذخیره می‌شود.
  Future<void> _reorder(String kind, int o, int n) async {
    final list = [..._listOf(kind)];
    if (n > o) n -= 1;
    if (o == n || o < 0 || o >= list.length) return;
    final it = list.removeAt(o);
    list.insert(n, it);
    setState(() => _setList(kind, list));
    _persist();
    final r = await CommunityApi.adminOrder([for (final e in list) e.id]);
    if (!r.ok) _snack(CommunityShare.errorText(context, r.error));
  }

  /// حذف از صفحه‌ی اشتراکِ بقیه (برای صاحبِ محتوا حذف نمی‌شود).
  Future<void> _removeFromCommunity(String kind, CommunityCard it) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ct(ctx, 'این محتوا از صفحه‌ی اشتراکِ همه مخفی شود؟ (برای صاحبِ آن حذف نمی‌شود.)',
            'Hide this from the community page? (It is NOT deleted for its owner.)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'مخفی شود', 'Hide'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final r = await CommunityApi.adminHide(it.id, true);
    if (!mounted) return;
    if (!r.ok) return _snack(CommunityShare.errorText(context, r.error));
    setState(() => _setList(kind, [for (final e in _listOf(kind)) if (e.id != it.id) e]));
    _persist();
    // جایگزینِ مورد بعدی از سرور (بی‌صدا)
    _load(ref.read(languageSelectionProvider).targets, _langKey);
  }

  Widget _removeBadge(String kind, CommunityCard it) => Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _removeFromCommunity(kind, it),
          child: const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.visibility_off_outlined, size: 15, color: Colors.white),
          ),
        ),
      );

  // 🎨 کاورِ اختصاصیِ هر داستان: رنگ از شناسه، تصویر از ژانر/موضوع (آفلاین و بدونِ AI)
  static const List<List<Color>> _coverColors = [
    [Color(0xFF1B8578), Color(0xFF0F4C45)],
    [Color(0xFF7A5FA8), Color(0xFF3D3B6E)],
    [Color(0xFFD9752E), Color(0xFF8B3E1E)],
    [Color(0xFF3A7CA5), Color(0xFF1F3F63)],
    [Color(0xFFB85A72), Color(0xFF6E2A42)],
    [Color(0xFFC99A2E), Color(0xFF7A5A12)],
    [Color(0xFF2E9E7B), Color(0xFF17543F)],
    [Color(0xFF4B6584), Color(0xFF26324A)],
  ];

  Widget _storyBody(CommunityCard it) {
    final c = context.appColors;
    var hash = 0;
    for (final u in it.id.codeUnits) {
      hash = (hash * 31 + u) & 0x3fffffff;
    }
    final colors = _coverColors[hash % _coverColors.length];
    final key = storyCardKey(SavedStory(
      id: 'sugg:${it.id}',
      title: it.title,
      text: it.preview,
      langCode: it.lang,
      level: it.level,
      contentType: it.category.isEmpty ? 'story' : it.category,
      words: const [],
      createdAt: DateTime.fromMillisecondsSinceEpoch(it.created * 1000),
      source: 'ai',
    ));
    final asset = storyTopicImageFor(key) ?? storyTopicImageFor('other')!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        height: 108,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        ),
        child: Stack(children: [
          Positioned(
            left: -20 + (hash % 50).toDouble(),
            top: -30,
            child: const CircleAvatar(radius: 46, backgroundColor: Color(0x1AFFFFFF)),
          ),
          Positioned(
            right: -24,
            bottom: -34 + (hash % 20).toDouble(),
            child: const CircleAvatar(radius: 40, backgroundColor: Color(0x14FFFFFF)),
          ),
          Center(
            child: TopicImage(asset: asset, size: 70, fallbackIcon: Icons.auto_stories, fallbackColor: Colors.white),
          ),
          if (it.level.isNotEmpty)
            PositionedDirectional(bottom: 6, start: 6, child: _pill(it.level, Colors.black45, Colors.white)),
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Text(it.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textDirection: autoDir(it.title),
              style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
        ),
      ),
    ]);
  }

  // 📚 کارتِ گرامر: بدونِ کاور
  Widget _grammarBody(CommunityCard it) {
    final c = context.appColors;
    final cat = it.category.isEmpty ? '' : grammarCardInfo(it.category).label(_ui(context));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        if (it.level.isNotEmpty) ...[communityLevelPill(it.level), const SizedBox(width: 6)],
        if (cat.isNotEmpty) Flexible(child: _pill(cat, c.goldSoft, c.ink)),
      ]),
      const SizedBox(height: 6),
      Text(it.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: autoDir(it.title),
          style: TextStyle(color: c.ink, fontSize: 13.5, fontWeight: FontWeight.w800, height: 1.3)),
      const SizedBox(height: 4),
      Expanded(
        child: Text(it.preview,
            maxLines: 3,
            overflow: TextOverflow.fade,
            textDirection: autoDir(it.preview),
            style: TextStyle(color: c.inkSoft, fontSize: 11.5, height: 1.5)),
      ),
    ]);
  }

  Widget _cardBox(String kind, CommunityCard it) {
    final c = context.appColors;
    return GestureDetector(
      onTap: () => showCommunityDetail(context, it),
      onLongPress: () => showCommunityDetail(context, it, forceSheet: true),
      child: Container(
        width: kind == 'youtube' ? 154 : (kind == 'grammar' ? 230 : 150),
        padding: EdgeInsets.all(kind == 'story' ? 0 : 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.cardBorder),
        ),
        child: kind == 'story'
            ? _storyBody(it)
            : kind == 'grammar'
            ? _grammarBody(it)
            : kind == 'youtube' && isYtCardUrl(it.url)
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ytThumb(c, it.url, width: 130, height: 73),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(it.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(it.title),
                      style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
                ),
                YtStatsLine(url: it.url, size: 11),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kind == 'youtube' ? '▶️' : (kind == 'text' ? '📝' : '📖'), style: const TextStyle(fontSize: 18)),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(it.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(it.title),
                      style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3)),
                ),
              ]),
      ),
    );
  }

  Widget _row(String title, String kind, List<CommunityCard> items) {
    final c = context.appColors;
    if (items.isEmpty) return const SizedBox.shrink();
    final edit = _admin && _edit;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(title, style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800))),
          TextButton(
            onPressed: () => _go(kind),
            child: Text(ct(context, 'همه', 'All'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
          ),
        ]),
        SizedBox(
          height: kind == 'youtube' ? 196 : (kind == 'story' ? 180 : (kind == 'grammar' ? 140 : 92)),
          child: edit
              // 👑 نگه دار و بکش تا جابه‌جا شود
              ? ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: items.length,
                  onReorder: (o, n) => _reorder(kind, o, n),
                  proxyDecorator: (child, _, __) => Material(color: Colors.transparent, elevation: 6, child: child),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return Padding(
                      key: ValueKey('hs-${it.id}'),
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Stack(children: [
                        AbsorbPointer(child: _cardBox(kind, it)),
                        PositionedDirectional(top: 4, end: 4, child: _removeBadge(kind, it)),
                      ]),
                    );
                  },
                )
              : _AutoScrollRow(
                  itemCount: items.length,
                  step: (kind == 'youtube' ? 154.0 : (kind == 'grammar' ? 230.0 : 150.0)) + 10,
                  itemBuilder: (_, i) => _cardBox(kind, items[i]),
                ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // تغییرِ زبان‌های مقصد → فهرست‌ها دوباره گرفته شوند
    ref.listen(languageSelectionProvider, (_, next) {
      final key = next.targets.join(',');
      if (key != _langKey) {
        _langKey = key;
        _load(next.targets, key);
      }
    });
    if (!_loaded || (_videos.isEmpty && _stories.isEmpty && _grammar.isEmpty && _texts.isEmpty)) {
      return const SizedBox.shrink();
    }
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
            child: Text(ct(context, 'پیشنهاد برای شما', 'Suggested for you'),
                style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w900)),
          ),
          // 👑 فقط مدیر: ویرایشِ ترتیب (کشیدن با انگشت) و حذف از صفحه‌ی اشتراک
          if (_admin)
            TextButton.icon(
              onPressed: () => setState(() => _edit = !_edit),
              icon: Icon(_edit ? Icons.check_circle_outline : Icons.edit_outlined, size: 16, color: c.gold),
              label: Text(_edit ? ct(context, 'پایان', 'Done') : ct(context, 'ویرایش', 'Edit'),
                  style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
            ),
        ]),
        if (_admin && _edit)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              ct(context, 'کارت را نگه دار و بکش تا جابه‌جا شود · 👁‍🗨 = حذف از صفحه‌ی اشتراک',
                  'Press and hold a card, then drag to reorder · eye icon = remove from community'),
              style: TextStyle(color: c.inkSoft, fontSize: 11.5),
            ),
          ),
        _row(ct(context, 'ویدیوها', 'Videos'), 'youtube', _videos),
        _row(ct(context, 'داستان', 'Stories'), 'story', _stories),
        _row(ct(context, 'گرامر', 'Grammar'), 'grammar', _grammar),
        _row(ct(context, 'متن‌ها', 'Texts'), 'text', _texts),
      ],
    );
  }
}

// ↔️ ردیفِ افقی با حرکتِ خودکار؛ با لمسِ کاربر متوقف می‌شود و بعد ادامه می‌دهد
class _AutoScrollRow extends StatefulWidget {
  final int itemCount;
  final double step; // عرضِ کارت + فاصله
  final IndexedWidgetBuilder itemBuilder;
  const _AutoScrollRow({required this.itemCount, required this.step, required this.itemBuilder});

  @override
  State<_AutoScrollRow> createState() => _AutoScrollRowState();
}

class _AutoScrollRowState extends State<_AutoScrollRow> {
  final ScrollController _ctrl = ScrollController();
  Timer? _timer;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _next());
  }

  void _next() {
    // تبِ پنهان، صفحه‌ی زیرِ صفحه‌ی دیگر، یا «حذفِ انیمیشن» در گوشی → حرکت نکن
    if (!mounted || _touching || !_ctrl.hasClients) return;
    if (!TickerMode.of(context) || MediaQuery.of(context).disableAnimations) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final p = _ctrl.position;
    if (p.maxScrollExtent <= 0 || p.isScrollingNotifier.value) return;
    final atEnd = p.pixels >= p.maxScrollExtent - 1;
    final target = atEnd ? 0.0 : (p.pixels + widget.step).clamp(0.0, p.maxScrollExtent).toDouble();
    _ctrl.animateTo(target, duration: const Duration(milliseconds: 700), curve: Curves.easeInOut);
  }

  void _release() {
    _touching = false;
    _start(); // بعد از برداشتنِ انگشت، دوباره ۳ ثانیه صبر
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _touching = true,
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: ListView.separated(
          controller: _ctrl,
          scrollDirection: Axis.horizontal,
          itemCount: widget.itemCount,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: widget.itemBuilder,
        ),
      );
}

void _goCommunity(BuildContext context) => GoRouter.of(context).go('/community');
