// 🌍 ویجت‌های «گرامرهای جامعه» که در چند صفحه استفاده می‌شوند:
//   • CommunityGrammarCard      — کارتِ فشرده‌ی گرامر (سطح، دسته، عنوان، پیش‌نمایش، ذخیره/بازدید)
//   • CommunityGrammarSection   — «از بقیه کاربران» زیرِ لیستِ هر زبانِ تبِ گرامر (۵ مورد + نمایش بیشتر)
//   • SavedCommunityGrammarList — چیپِ «گرامر» در کتابخانه (فقط گرامرهای ذخیره‌شده از جامعه؛ بدونِ Share)
//   • HomeSuggestions           — «پیشنهاد برای شما» (ویدیوها، داستان‌ها، گرامرهای برتر؛ حداکثر ۳ گرامر)
//
// 💰 همه‌ی این‌ها فقط D1 را می‌خوانند؛ هیچ AI/اعتباری مصرف نمی‌شود.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/community/community_api.dart';
import '../../core/constants/level_colors.dart';
import '../../core/constants/supported_languages.dart' show langDisplayName;
import '../../core/models/grammar_note.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/reader_providers.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show autoDir, HopeCard;
import '../tabs/grammar_topic.dart' show grammarCardInfo;
import 'yt_card_bits.dart';
import 'community_share.dart' show ct;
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
/// ویدیوها، داستان‌ها و «گرامرهای برتر» (حداکثر ۳ مورد؛ برای زبان‌های یادگیریِ کاربر).
/// «همه» کاربر را به تبِ جامعه می‌برد. اگر هیچ محتوایی نبود (یا آفلاین)، چیزی نشان داده نمی‌شود.
class HomeSuggestions extends ConsumerStatefulWidget {
  const HomeSuggestions({super.key});

  @override
  ConsumerState<HomeSuggestions> createState() => _HomeSuggestionsState();
}

class _HomeSuggestionsState extends ConsumerState<HomeSuggestions> {
  List<CommunityCard> _videos = const [];
  List<CommunityCard> _stories = const [];
  List<CommunityCard> _grammar = const [];
  bool _loaded = false;
  String _langKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final langs = ref.read(languageSelectionProvider).targets;
    final key = langs.join(',');
    if (key != _langKey) {
      _langKey = key;
      _load(langs);
    }
  }

  Future<void> _load(List<String> langs) async {
    final res = await Future.wait([
      CommunityApi.list(kind: 'youtube', sort: 'popular', limit: 8),
      CommunityApi.list(kind: 'story', langs: langs, sort: 'popular', limit: 8, excludeMine: true),
      CommunityApi.list(kind: 'grammar', langs: langs, sort: 'popular', limit: 3, excludeMine: true),
    ]);
    if (!mounted) return;
    setState(() {
      _videos = res[0].data?.items ?? const [];
      _stories = res[1].data?.items ?? const [];
      _grammar = (res[2].data?.items ?? const []).take(3).toList(); // حداکثر ۳
      _loaded = true;
    });
  }

  void _go(String kind) {
    ref.read(communityRequestProvider.notifier).state = CommunityRequest(kind: kind);
    _goCommunity(context);
  }

  Widget _row(String title, String kind, List<CommunityCard> items) {
    final c = context.appColors;
    if (items.isEmpty) return const SizedBox.shrink();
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
          height: kind == 'youtube' ? 196 : 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final it = items[i];
              return GestureDetector(
                onTap: () => showCommunityDetail(context, it),
                onLongPress: () => showCommunityDetail(context, it, forceSheet: true),
                child: Container(
                  width: kind == 'youtube' ? 154 : 150,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.cardBorder),
                  ),
                  child: kind == 'youtube' && isYtCardUrl(it.url)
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
                    Text(kind == 'youtube' ? '▶️' : '📖', style: const TextStyle(fontSize: 18)),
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
            },
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || (_videos.isEmpty && _stories.isEmpty && _grammar.isEmpty)) {
      return const SizedBox.shrink();
    }
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(ct(context, 'پیشنهاد برای شما', 'Suggested for you'),
            style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w900)),
        _row(ct(context, 'ویدیوها', 'Videos'), 'youtube', _videos),
        _row(ct(context, 'داستان‌ها', 'Stories'), 'story', _stories),
        if (_grammar.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: ct(context, 'گرامرهای برتر', 'Top grammar'),
                    style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                TextSpan(
                    text: ct(context, '  · برای زبان‌های شما', '  · for your languages'),
                    style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
              ])),
            ),
            TextButton(
              onPressed: () => _go('grammar'),
              child: Text(ct(context, 'همه ›', 'All ›'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
            ),
          ]),
          for (var i = 0; i < _grammar.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CommunityGrammarCard(
                card: _grammar[i],
                rank: i + 1,
                onTap: () => showCommunityDetail(context, _grammar[i]),
              ),
            ),
          Text(
            ct(context, 'حداکثر ۳ مورد · با «همه» به تبِ گرامرهای جامعه می‌روی',
                'Up to 3 items · "All" opens Community grammar'),
            textAlign: TextAlign.center,
            style: TextStyle(color: c.inkSoft, fontSize: 11),
          ),
        ],
      ],
    );
  }
}

void _goCommunity(BuildContext context) => GoRouter.of(context).go('/community');
