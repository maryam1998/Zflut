// 🌍 «محتوای اشتراکیِ کاربران» — همه محتواهای عمومی را می‌بینند، جست‌وجو می‌کنند،
// در کتابخانه‌ی خودشان ذخیره می‌کنند یا گزارش می‌دهند. صاحبِ محتوا از «منتشرشده‌های من»
// آن را عمومی/خصوصی یا لغو می‌کند.
//
// 💰 دیدن/جست‌وجو/ذخیره = فقط خواندنِ دیتابیس (D1)؛ هیچ AI و هیچ اعتباری مصرف نمی‌شود.
import '../../core/widgets/ai_answer_tools.dart';
import '../../core/text/bidi.dart';
import '../../core/text/grammar_card.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/community_api.dart';
import '../../core/community/content_version.dart';
import '../../core/topic_art/story_cover.dart';
import '../../core/constants/supported_languages.dart';
import '../../core/widgets/level_chips.dart';
import '../../core/models/grammar_note.dart';
import '../../core/native/native_bridge.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/reader_providers.dart';
import '../../core/story/long_text_prep.dart' show splitSentencesText;
import '../story/story_reader_panel.dart';
import '../../core/providers/story_library_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/utils/html_entities.dart';
import '../../core/utils/youtube_stats.dart';
import '../tabs/_hope_panel.dart';
import '../tabs/grammar_topic.dart' show kGrammarCards, grammarCardInfo;
import 'community_grammar_widgets.dart';
import 'grammar_qa_actions.dart';
import 'community_share.dart';
import 'yt_card_bits.dart';
import 'yt_launch.dart';

/// درخواستِ بازشدنِ تبِ جامعه با فیلترِ آماده (از «همه»ی صفحه‌ی اصلی / تبِ گرامر).
class CommunityRequest {
  final String kind; // '' | story | grammar | youtube | text
  final String lang;
  const CommunityRequest({this.kind = '', this.lang = ''});
}

final communityRequestProvider = StateProvider<CommunityRequest?>((ref) => null);

const int _kPageSize = 15; // در هر بار نمایش (بازه‌ی ۱۰ تا ۲۰)
// 🎭 ژانرِ داستان (کلیدها = contentType سازنده‌ی داستان؛ در ستونِ category ذخیره می‌شود)
const List<(String, String, String)> _kStoryGenres = [
  ('general', 'عمومی', 'General'),
  ('news', 'خبری', 'News'),
  ('psychology', 'روان‌شناسی', 'Psychology'),
  ('children', 'کودکانه', 'Children'),
  ('funny', 'خنده‌دار', 'Funny'),
  ('mystery', 'رازآلود و ترسناک', 'Mystery & horror'),
  ('crime', 'جنایی', 'Crime'),
  ('scientific', 'علمی', 'Science'),
  ('conversational', 'مکالمه‌ای', 'Conversational'),
  ('philosophical', 'فلسفی', 'Philosophy'),
  ('metaphysical', 'ماورایی', 'Metaphysical'),
];

const List<String> _kinds = ['', 'youtube', 'story', 'grammar', 'text'];

String _kindLabel(BuildContext c, String k) {
  switch (k) {
    case 'story':
      return ct(c, 'داستان', 'Stories');
    case 'grammar':
      return ct(c, 'گرامر', 'Grammar');
    case 'youtube':
      return ct(c, 'ویدیو', 'Videos');
    case 'text':
      return ct(c, 'متن', 'Texts');
    case 'mine':
      return ct(c, 'منتشرشده‌های من', 'My shares');
    default:
      return ct(c, 'همه', 'All');
  }
}

IconData _kindIcon(String k) {
  switch (k) {
    case 'grammar':
      return Icons.text_format;
    case 'youtube':
      return Icons.smart_display_rounded;
    case 'text':
      return Icons.notes_rounded;
    default:
      return Icons.auto_stories;
  }
}

class CommunityTab extends ConsumerStatefulWidget {
  const CommunityTab({super.key});

  @override
  ConsumerState<CommunityTab> createState() => _CommunityTabState();
}

class _CommunityTabState extends ConsumerState<CommunityTab> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _kind = ''; // '' | story | grammar | youtube | text | mine
  String _q = '';
  String _sort = 'popular'; // popular | new | saved
  Set<String> _levels = {};
  String _lang = '';
  String _category = '';
  List<CommunityCard> _items = [];
  int _next = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _gen = 0; // جلوگیری از پاسخ‌های دیررسیده
  bool _dirty = false; // جزئیات چیزی را عوض کرد (عمومی/خصوصی/لغو)
  bool _admin = false; // 👑 فقط مدیرِ برنامه (تصمیم با سرور)

  @override
  void initState() {
    super.initState();
    CommunityApi.isAdmin().then((v) {
      if (mounted && v) setState(() => _admin = true);
    });
    ContentVersion.watch();
    ContentVersion.value.addListener(_onVersion);
    // درخواستِ فیلترِ آماده (مثلاً «همه»ی گرامرهای برتر)
    final req = ref.read(communityRequestProvider);
    if (req != null) {
      _kind = req.kind;
      _lang = req.lang;
      Future.microtask(() {
        if (mounted) ref.read(communityRequestProvider.notifier).state = null;
      });
    }
    _load();
  }

  @override
  void dispose() {
    ContentVersion.value.removeListener(_onVersion);
    ContentVersion.unwatch();
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    if (_kind == 'mine') {
      final r = await CommunityApi.mine();
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        _error = r.error;
        _items = r.data ?? [];
        _next = 0;
      });
      return;
    }
    // ⚡ اول آخرین فهرستِ ذخیره‌شده (آنی، بدونِ چرخانک)؛ همزمان از سرور تازه می‌شود
    var shownCache = false;
    String? cachedSig;
    if (_q.isEmpty) {
      final c = await CommunityApi.peekList(
        kind: _kind,
        lang: _lang,
        levels: _levels.toList(),
        category: (_kind == 'grammar' || _kind == 'story') ? _category : '',
        sort: _sort,
        limit: _kPageSize,
      );
      if (!mounted || gen != _gen) return;
      if (c != null) {
        shownCache = true;
        cachedSig = c.sig;
        setState(() {
          _loading = false;
          _error = null;
          _items = c.items;
          _next = c.next;
        });
      }
    }
    // 🔢 اول بررسیِ کوچکِ نسخه؛ اگر عوض نشده، چیزی دانلود نمی‌شود
    await ContentVersion.check();
    if (!mounted || gen != _gen) return;
    if (shownCache && cachedSig!.isNotEmpty && cachedSig == CommunityApi.cacheSig) return;
    final r = await _fetch(0);
    if (!mounted || gen != _gen) return;
    // شکستِ شبکه وقتی فهرستِ ذخیره‌شده نمایش داده شده، آن را پاک نکند
    if (shownCache && !r.ok) return;
    setState(() {
      _loading = false;
      _error = r.error;
      _items = r.data?.items ?? [];
      _next = r.data?.next ?? 0;
    });
  }

  /// نسخه عوض شد در حالی که صفحه باز است → تازه‌سازیِ بی‌صدا (بدونِ چرخانک).
  Future<void> _onVersion() async {
    if (!mounted || _loading || _kind == 'mine') return; // _load خودش نسخه را می‌سنجد
    final gen = ++_gen;
    _loadingMore = false;
    final r = await _fetch(0);
    if (!mounted || gen != _gen || !r.ok) return;
    setState(() {
      _error = null;
      _items = r.data!.items;
      _next = r.data!.next;
    });
  }

  Future<CommunityResult<({List<CommunityCard> items, int next})>> _fetch(int offset) =>
      CommunityApi.list(
        kind: _kind,
        q: _q,
        lang: _lang,
        levels: _levels.toList(),
        category: (_kind == 'grammar' || _kind == 'story') ? _category : '',
        sort: _sort,
        offset: offset,
        limit: _kPageSize,
      );

  Future<void> _more() async {
    if (_loadingMore || _next == 0 || _kind == 'mine') return;
    final gen = _gen;
    setState(() => _loadingMore = true);
    final r = await _fetch(_next);
    if (!mounted || gen != _gen) return;
    setState(() {
      _loadingMore = false;
      if (r.ok) {
        final seen = _items.map((e) => e.id).toSet();
        _items = [..._items, ...r.data!.items.where((e) => !seen.contains(e.id))];
        _next = r.data!.next;
      }
    });
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      final q = v.trim();
      if (q == _q) return;
      _q = q;
      if (_kind != 'mine') _load();
    });
  }

  void _pickKind(String k) {
    if (k == _kind) return;
    _kind = k;
    _category = ''; // دسته‌ی گرامر و ژانرِ داستان از هم جدایند
    _load();
  }

  Widget _filters(AppThemeColorsExt c) {
    Widget dd<T>({required T value, required List<DropdownMenuItem<T>> items, required ValueChanged<T?> onChanged}) =>
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.cardBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isDense: true,
              isExpanded: true,
              style: TextStyle(color: c.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
              items: items,
              onChanged: onChanged,
            ),
          ),
        );
    final ui = Localizations.localeOf(context).languageCode;
    final fa = ui == 'fa' || ui == 'ar';
    final sorts = <(String, String)>[
      ('popular', ct(context, 'محبوب‌ترین', 'Most popular')),
      ('new', ct(context, 'جدیدترین', 'Newest')),
      if (kShowSavedSort) ('saved', ct(context, 'بیشترین ذخیره', 'Most saved')),
      if (_admin) ('hidden', ct(context, '🙈 مخفی‌شده‌ها', '🙈 Hidden')),
    ];
    final cats = [for (final k in kGrammarCards.keys) if (k != 'correction') k];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ↕ مرتب‌سازی
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final s0 in sorts)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(s0.$2,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _sort == s0.$1 ? Colors.white : c.ink)),
                    selected: _sort == s0.$1,
                    selectedColor: c.teal,
                    backgroundColor: c.surface,
                    side: BorderSide(color: _sort == s0.$1 ? c.teal : c.cardBorder),
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) {
                      if (_sort == s0.$1) return;
                      _sort = s0.$1;
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // 🌐 زبان + 🗂 دسته
        Row(children: [
          Expanded(
            child: dd<String>(
              value: _lang,
              items: [
                DropdownMenuItem(value: '', child: Text(ct(context, 'همه‌ی زبان‌ها', 'All languages'))),
                for (final l in kSupportedLanguages)
                  DropdownMenuItem(value: l.code, child: Text(fa ? l.faLabel : l.enLabel)),
              ],
              onChanged: (v) {
                _lang = v ?? '';
                _load();
              },
            ),
          ),
          if (_kind == 'story') ...[
            const SizedBox(width: 8),
            Expanded(
              child: dd<String>(
                value: _category,
                items: [
                  DropdownMenuItem(value: '', child: Text(ct(context, 'همه‌ی ژانرها', 'All genres'))),
                  for (final g in _kStoryGenres)
                    DropdownMenuItem(
                        value: g.$1,
                        child: Text(fa ? g.$2 : g.$3, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  _category = v ?? '';
                  _load();
                },
              ),
            ),
          ],
          if (_kind == 'grammar') ...[
            const SizedBox(width: 8),
            Expanded(
              child: dd<String>(
                value: _category,
                items: [
                  DropdownMenuItem(value: '', child: Text(ct(context, 'همه‌ی دسته‌ها', 'All categories'))),
                  for (final k in cats)
                    DropdownMenuItem(
                        value: k,
                        child: Text(grammarCardInfo(k).label(ui), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  _category = v ?? '';
                  _load();
                },
              ),
            ),
          ],
        ]),
        const SizedBox(height: 4),
        // 🎚 سطح (چندتایی؛ خالی = همه)
        LevelChipsMulti(
          selected: _levels,
          onChanged: (v) {
            _levels = v;
            _load();
          },
        ),
      ],
    );
  }

  List<CommunityCard> get _shown {
    if (_kind != 'mine' || _q.isEmpty) return _items;
    final q = _q.toLowerCase();
    return _items.where((e) => e.title.toLowerCase().contains(q)).toList();
  }

  /// ▶ ویدیو: لمس = مستقیم یوتیوب + زیرنویسِ خودکار؛ لمسِ طولانی = صفحه‌ی جزئیات (ذخیره / ابزارِ مدیر / لغوِ انتشار).
  Future<void> _openCard(CommunityCard card) async {
    if (card.kind == 'youtube' && card.url.trim().isNotEmpty) {
      await openYoutubeWithSubtitles(context, card.url);
      return;
    }
    await _openSheet(card);
  }

  Future<void> _openSheet(CommunityCard card) async {
    _dirty = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DetailSheet(card: card, onChanged: () => _dirty = true),
    );
    if (_dirty && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final list = _shown;

    return HopePanel(
      title: ct(context, 'محتوای پیشنهادی', 'Suggested content'),
      children: [
        // 🔍 جست‌وجو
        TextField(
          controller: _search,
          onChanged: _onSearch,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: c.ink, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            hintText: ct(context, 'جست‌وجو در محتوای پیشنهادی…', 'Search suggested content…'),
            hintStyle: TextStyle(color: c.inkSoft, fontSize: 13),
            prefixIcon: Icon(Icons.search, color: c.inkSoft, size: 20),
            filled: true,
            fillColor: c.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: c.cardBorder),
            ),
          ),
        ),
        // 🏷 نوع
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in [..._kinds, 'mine'])
              ChoiceChip(
                label: Text(_kindLabel(context, k),
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _kind == k ? Colors.white : c.ink)),
                selected: _kind == k,
                selectedColor: c.gold,
                backgroundColor: c.surface,
                side: BorderSide(color: _kind == k ? c.gold : c.cardBorder),
                showCheckmark: false,
                onSelected: (_) => _pickKind(k),
              ),
          ],
        ),
        if (_kind != 'mine') _filters(c),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          HopeCard(
            child: Column(children: [
              Text(CommunityShare.errorText(context, _error),
                  textAlign: TextAlign.center, style: TextStyle(color: c.inkSoft, fontSize: 13)),
              const SizedBox(height: 8),
              TextButton(onPressed: _load, child: Text(ct(context, 'تلاش دوباره', 'Retry'))),
            ]),
          )
        else if (list.isEmpty)
          HopeCard(
            child: Center(
              child: Text(
                _kind == 'mine'
                    ? ct(context, 'هنوز چیزی منتشر نکرده‌ای. دکمه‌ی اشتراک‌گذاری کنارِ داستان‌ها و یادداشت‌های گرامرت را بزن.',
                        'You have not shared anything yet. Tap the share button next to your stories and grammar notes.')
                    : ct(context, 'هنوز محتوایی منتشر نشده.', 'Nothing has been shared yet.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.8),
              ),
            ),
          )
        else
          Column(
            children: [
              for (final it in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: it.kind == 'grammar' && !it.mine
                      ? CommunityGrammarCard(card: it, onTap: () => _openCard(it))
                      : _CardTile(card: it, onTap: () => _openCard(it), onLongPress: () => _openSheet(it)),
                ),
              if (_next > 0 && _kind != 'mine')
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _loadingMore
                      ? const Center(child: CircularProgressIndicator())
                      : OutlinedButton(
                          onPressed: _more,
                          child: Text(ct(context, 'نمایش بیشتر', 'Show more')),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class _CardTile extends StatelessWidget {
  final CommunityCard card;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _CardTile({required this.card, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    Widget chip(String t, {Color? bg, Color? fg}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: bg ?? c.goldSoft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(t, style: TextStyle(color: fg ?? c.ink, fontSize: 10.5, fontWeight: FontWeight.w700)),
        );

    return HopeCard(
      padding: const EdgeInsets.all(12),
      radius: 14,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (card.audience == 'admin') ...[
              Align(alignment: AlignmentDirectional.centerStart, child: adminOnlyBadge(context)),
              const SizedBox(height: 6),
            ],
            Row(children: [
              Icon(_kindIcon(card.kind), size: 16, color: c.gold),
              const SizedBox(width: 6),
              chip(_kindLabel(context, card.kind)),
              if (card.lang.isNotEmpty) ...[const SizedBox(width: 4), chip(card.lang.toUpperCase())],
              if (card.level.isNotEmpty) ...[const SizedBox(width: 4), chip(card.level)],
              if (card.pinned > 0) ...[const SizedBox(width: 4), chip('📌')],
              const Spacer(),
              if (card.mine)
                chip(
                  card.hidden
                      ? ct(context, 'مخفی (گزارش)', 'Hidden')
                      : card.isPublic
                          ? ct(context, 'عمومی', 'Public')
                          : ct(context, 'خصوصی', 'Private'),
                  bg: card.hidden ? c.rose.withOpacity(0.18) : (card.isPublic ? c.teal.withOpacity(0.18) : c.surfaceRead),
                ),
            ]),
            const SizedBox(height: 8),
            SharedArt(
                kind: card.kind,
                title: card.title,
                question: card.question,
                generate: card.mine),
            if (card.kind == 'youtube' && isYtCardUrl(card.url))
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ytThumb(c, card.url),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(card.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(card.title),
                        style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    YtStatsLine(url: card.url),
                  ]),
                ),
              ])
            else
              Text(card.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: autoDir(card.title),
                  style: TextStyle(color: c.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
            if (card.kind == 'grammar' && isGrammarSentenceNote(card.preview))
              Consumer(builder: (context, ref, _) {
                final tr = grammarPreviewTranslation(card.preview, ref.watch(languageSelectionProvider).native);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (tr.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(tr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(tr),
                        style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
                  ],
                  if (card.question.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('💬 ${bidiIsolate(card.question, autoDir(card.question))}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textDirection: autoDir(card.question),
                        style: TextStyle(color: c.ink, fontSize: 13, height: 1.6, fontWeight: FontWeight.w700)),
                  ],
                ]);
              })
            else if (card.preview.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(bidiIsolate(card.kind == 'grammar' ? grammarOrder(card.preview) : card.preview, autoDir(card.preview)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: autoDir(card.preview),
                  style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
            ],
            const SizedBox(height: 8),
            Row(children: [
              if (card.kind != 'youtube' && card.kind != 'grammar') ...[ // 🕶 ویدیو: بدونِ نامِ منتشرکننده
                Icon(Icons.person_outline, size: 14, color: c.inkSoft),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(card.author.isEmpty ? '—' : card.author,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(color: c.inkSoft, fontSize: 11)),
                ),
              ],
              const Spacer(),
              if (kShowCommunityCounters) ...[
                Icon(Icons.bookmark_border, size: 14, color: c.inkSoft),
                const SizedBox(width: 2),
                Text('${card.saves}', style: TextStyle(color: c.inkSoft, fontSize: 11)),
                const SizedBox(width: 10),
                Icon(Icons.remove_red_eye_outlined, size: 14, color: c.inkSoft),
                const SizedBox(width: 2),
                Text('${card.views}', style: TextStyle(color: c.inkSoft, fontSize: 11)),
              ],
            ]),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── جزئیات ─────────────────────────
class _DetailSheet extends ConsumerStatefulWidget {
  final CommunityCard card;
  final VoidCallback onChanged;
  const _DetailSheet({required this.card, required this.onChanged});

  @override
  ConsumerState<_DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends ConsumerState<_DetailSheet> {
  CommunityItem? _item;
  String? _error;
  bool _busy = false;
  String _msg = '';
  bool _msgErr = false;
  late CommunityCard _card = widget.card;
  bool _admin = false; // 👑 فقط مدیرِ برنامه

  @override
  void initState() {
    super.initState();
    _load();
    CommunityApi.isAdmin().then((v) {
      if (mounted && v) setState(() => _admin = true);
    });
  }

  Future<void> _load() async {
    final r = await CommunityApi.item(widget.card.id, known: widget.card);
    if (!mounted) return;
    setState(() {
      _item = r.data;
      _error = r.error;
      if (r.data != null) _card = r.data!.card;
    });
  }

  void _say(String m, {bool err = false}) {
    if (!mounted) return;
    setState(() {
      _msg = m;
      _msgErr = err;
    });
  }

  bool get _saved {
    final id = 'cm:${_card.id}';
    if (_card.kind == 'grammar') {
      return ref.read(grammarNotesProvider).any((n) => n.id == id);
    }
    return ref.read(storyLibraryProvider).any((s) => s.id == id);
  }

  // ✏️ ویرایشِ عنوان (فقط مدیر). در موردِ «تکی» متنِ پرسش هم همان می‌شود.
  Future<void> _editTitle() async {
    final it = _item;
    if (it == null) return;
    final single = _card.mine && _card.clientId.contains(':q');
    final thread = it.body['thread'];
    final old = single && thread is List && thread.isNotEmpty && thread.first is Map
        ? ((thread.first as Map)['question'] ?? _card.title).toString()
        : _card.title;
    final ctl = TextEditingController(text: old);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ct(ctx, 'ویرایشِ عنوان', 'Edit title'), style: const TextStyle(fontSize: 15)),
        content: TextField(controller: ctl, autofocus: true, minLines: 1, maxLines: 4),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'ذخیره', 'Save'))),
        ],
      ),
    );
    final title = ctl.text.trim();
    if (ok != true || title.isEmpty || !mounted) return;
    final r = single && thread is List && thread.isNotEmpty && thread.first is Map
        ? await CommunityApi.publish(
            clientId: _card.clientId,
            kind: 'grammar',
            title: title,
            body: {
              ...it.body,
              'thread': [
                {...Map<String, dynamic>.from(thread.first as Map), 'question': title}
              ],
            },
            lang: _card.lang,
            level: _card.level,
            category: _card.category,
            public: _card.isPublic,
            author: _card.author,
          )
        : await CommunityApi.adminEdit(_card.id, title, null);
    if (!mounted) return;
    if (!r.ok) {
      _say(CommunityShare.errorText(context, r.error), err: true);
      return;
    }
    widget.onChanged();
    await _load();
  }

  // 💾 ذخیره در کتابخانه‌ی خودم — کاملاً محلی، بدونِ AI
  Future<void> _save() async {
    final it = _item;
    if (it == null || _busy) return;
    if (_saved) {
      _say(ct(context, 'این مورد از قبل در کتابخانه‌ات هست.', 'Already in your library.'));
      return;
    }
    final b = it.body;
    final id = 'cm:${_card.id}';
    if (_card.kind == 'grammar') {
      final thread = <GrammarThreadItem>[
        if (b['thread'] is List)
          for (final t in b['thread'] as List)
            if (t is Map) GrammarThreadItem.fromJson(Map<String, dynamic>.from(t)),
      ];
      ref.read(grammarNotesProvider.notifier).addNote(GrammarNote(
            id: id,
            word: (b['word'] ?? '').toString(),
            sentence: (b['sentence'] ?? '').toString(),
            markdown: (b['markdown'] ?? '').toString(),
            langCode: _card.lang.isEmpty ? 'en' : _card.lang,
            savedAt: DateTime.now(),
            thread: thread,
            level: _card.level,
          ));
      // اگر همان لغت از قبل بوده، addNote چیزی اضافه نمی‌کند
      if (!ref.read(grammarNotesProvider).any((n) => n.id == id)) {
        _say(ct(context, 'این لغت/عبارت از قبل در یادداشت‌های گرامرت هست.',
            'This word is already in your grammar notes.'));
        return;
      }
    } else {
      final translations = <String, List<String>>{};
      final tr = b['translations'];
      if (tr is Map) {
        tr.forEach((k, v) {
          if (v is List) translations[k.toString()] = [for (final x in v) x.toString()];
        });
      }
      final isYt = _card.kind == 'youtube';
      final url = (b['url'] ?? '').toString();
      ref.read(storyLibraryProvider.notifier).add(SavedStory(
            id: id,
            title: _card.title,
            text: isYt ? url : (b['text'] ?? '').toString(),
            langCode: _card.lang.isEmpty ? 'en' : _card.lang,
            level: _card.level.isEmpty ? 'B1' : _card.level,
            contentType: isYt ? 'youtube' : 'story',
            words: [if (b['words'] is List) for (final w in b['words'] as List) w.toString()],
            createdAt: DateTime.now(),
            translations: translations,
            source: _card.kind == 'text' ? 'text' : 'ai',
          ));
    }
    unawaited(CommunityApi.markSaved(_card.id)); // فقط شمارنده
    _say(ct(context, 'در کتابخانه‌ی تو ذخیره شد ✓', 'Saved to your library ✓'));
    setState(() {});
  }

  Future<void> _report() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ct(ctx, 'گزارش این محتوا', 'Report this content')),
        children: [
          for (final e in {
            'inappropriate': ct(ctx, 'نامناسب (جنسی/سیاسی/توهین)', 'Inappropriate'),
            'copyright': ct(ctx, 'نقضِ کپی‌رایت', 'Copyright'),
            'wrong': ct(ctx, 'اشتباه یا بی‌کیفیت', 'Wrong or low quality'),
            'spam': ct(ctx, 'اسپم', 'Spam'),
            'other': ct(ctx, 'سایر', 'Other'),
          }.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(e.key),
              child: Text(e.value),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    final r = await CommunityApi.report(_card.id, reason);
    if (!mounted) return;
    setState(() => _busy = false);
    _say(
      r.ok
          ? ct(context, 'گزارشت ثبت شد؛ ممنون.', 'Report sent — thank you.')
          : (r.error == 'own_item'
              ? ct(context, 'محتوای خودت را نمی‌شود گزارش داد.', 'You cannot report your own content.')
              : CommunityShare.errorText(context, r.error)),
      err: !r.ok,
    );
  }

  Future<void> _toggleVisibility() async {
    setState(() => _busy = true);
    final r = await CommunityApi.setVisibility(id: _card.id, public: !_card.isPublic);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    await _load();
    _say(_card.isPublic
        ? ct(context, 'عمومی شد ✓', 'Now public ✓')
        : ct(context, 'خصوصی شد؛ فقط خودت می‌بینی.', 'Now private.'));
  }

  // 👑 سنجاق در «جدیدترین» و «محبوب‌ترین»
  Future<void> _adminPin() async {
    setState(() => _busy = true);
    final r = await CommunityApi.adminPin(_card.id, _card.pinned == 0);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    await _load();
    _say(_card.pinned > 0
        ? ct(context, 'در بالای «جدیدترین» و «محبوب‌ترین» سنجاق شد ✓', 'Pinned to the top of Newest and Popular ✓')
        : ct(context, 'سنجاق برداشته شد.', 'Unpinned.'));
  }

  // 👑 انتخاب/برداشتن برای «پیشنهاد برای شما» (صفحه‌ی اول)
  Future<void> _adminHome() async {
    setState(() => _busy = true);
    final r = await CommunityApi.adminHome(_card.id, _card.homeRank == 0);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    await _load();
    _say(_card.homeRank > 0
        ? ct(context, 'به «پیشنهاد برای شما» اضافه شد ✓ (ترتیب را در صفحه‌ی اول با کشیدن عوض کن)',
            'Added to “Suggested for you” ✓ (drag to reorder on the home page)')
        : ct(context, 'از «پیشنهاد برای شما» برداشته شد.', 'Removed from “Suggested for you”.'));
  }

  // 👑 مخاطبِ محتوا: هر دو / فقط رایگان / فقط Pro
  Future<void> _adminAudience(String pick) async {
    if (_busy || pick == _card.audience) return;
    setState(() => _busy = true);
    final r = await CommunityApi.adminAudience(_card.id, pick);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    await _load();
    _say(ct(context, 'مخاطبِ محتوا ذخیره شد ✓', 'Audience saved ✓'));
  }

  // 👑 مخفی/آشکار کردن از صفحه‌ی اشتراک (برای صاحبِ محتوا حذف نمی‌شود)
  Future<void> _adminHide() async {
    final hide = !_card.adminHidden;
    if (hide) {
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
    }
    setState(() => _busy = true);
    final r = await CommunityApi.adminHide(_card.id, hide);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }

  // 👑 حذفِ همیشگی از سرور (برای همه؛ برگشت‌ناپذیر)
  Future<void> _adminDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ct(ctx, 'این محتوا برای همیشه حذف شود؟ (برگشت‌ناپذیر است.)',
            'Delete this permanently? (This cannot be undone.)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'حذف همیشگی', 'Delete'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final r = await CommunityApi.adminDelete(_card.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok) return _say(CommunityShare.errorText(context, r.error), err: true);
    widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _unshare() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ct(ctx, 'انتشار لغو و از بخشِ اشتراکی حذف شود؟ (نسخه‌ی خودت در کتابخانه می‌ماند.)',
            'Unshare and remove from the community? (Your own copy stays in your library.)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ct(ctx, 'انصراف', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ct(ctx, 'لغوِ انتشار', 'Unshare'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final r = await CommunityApi.delete(id: _card.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.ok && r.error != 'not_found') return _say(CommunityShare.errorText(context, r.error), err: true);
    // وضعیتِ محلیِ دکمه‌ی اشتراک پاک شود
    try {
      await CommunityShare.forgetServerId(ref, _card.id);
    } catch (_) {}
    widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }

  Widget _aiBox(AppThemeColorsExt c, String md) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: c.goldSoft, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MiniMarkdown(text: decodeHtmlEntities(md), code: _card.lang.isEmpty ? null : _card.lang),
            // 🌐 ترجمه به زبان‌های انتخابیِ کاربر (مثلِ تبِ گرامر)
            AiAnswerTools(
                text: md,
                sourceLang: grammarAnswerLang(md, ref.read(languageSelectionProvider).native)),
          ],
        ),
      );

  Widget _body(AppThemeColorsExt c) {
    final it = _item!;
    final b = it.body;
    if (_card.kind == 'youtube') {
      final url = (b['url'] ?? '').toString();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SelectableText(url, textDirection: TextDirection.ltr, style: TextStyle(color: c.teal, fontSize: 13)),
        const SizedBox(height: 8),
        // 👁 بازدید و 👍 لایکِ خودِ یوتیوب
        if (url.isNotEmpty)
          Consumer(builder: (_, r, __) {
            final st = r.watch(youtubeStatsProvider(url)).valueOrNull;
            if (st == null || st.isEmpty) return const SizedBox.shrink();
            Widget stat(IconData i, int? n) => n == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: [
                      Icon(i, size: 15, color: c.inkSoft),
                      const SizedBox(width: 4),
                      Text(compactCount(n), style: TextStyle(color: c.inkSoft, fontSize: 12.5)),
                    ]),
                  );
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(textDirection: TextDirection.ltr, children: [
                stat(Icons.visibility_outlined, st.views),
                stat(Icons.thumb_up_off_alt_outlined, st.likes),
              ]),
            );
          }),
        OutlinedButton.icon(
          onPressed: url.isEmpty
              ? null
              : () async {
                  try {
                    await NativeBridge.instance.openExternal(url: url);
                  } catch (_) {}
                },
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(ct(context, 'باز کردن در یوتیوب', 'Open in YouTube')),
        ),
      ]);
    }
    if (_card.kind == 'grammar') {
      final thread = <Map<String, dynamic>>[
        if (b['thread'] is List)
          for (final t in b['thread'] as List)
            if (t is Map) Map<String, dynamic>.from(t),
      ];
      final md = (b['markdown'] ?? '').toString();
      final word = (b['word'] ?? '').toString();
      // قالب: جمله ← ترجمه (داخلِ کادر) ← پرسش ← پاسخ
      final sentenceNote = isGrammarSentenceNote(md);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!sentenceNote && (b['sentence'] ?? '').toString().trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SelectableText((b['sentence']).toString(),
                textDirection: autoDir((b['sentence']).toString()),
                style: TextStyle(color: c.inkSoft, fontSize: 13, fontStyle: FontStyle.italic)),
          ),
        // 🎨 همان کادرِ طلاییِ تبِ گرامر
        _aiBox(c, sentenceNote ? grammarSentenceBox(md, word, ref.watch(languageSelectionProvider).native) : grammarOrder(md)),
        for (final t in thread) ...[
          const SizedBox(height: 10),
          Text('💬 ${(t['question'] ?? '').toString()}',
              textDirection: autoDir((t['question'] ?? '').toString()),
              style: TextStyle(color: c.ink, fontSize: 14, height: 1.6, fontWeight: FontWeight.w700)),
          // 👑 اشتراک و خصوصیِ همین پرسش‌وپاسخ (فقط مدیر؛ موردِ «تکی» خودش پنل دارد)
          if (_admin && !_card.clientId.contains(':q'))
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: GrammarQaActions(
                base: _card.mine && _card.clientId.startsWith('grammar:')
                    ? _card.clientId
                    : 'grammar:cm${_card.id}',
                question: (t['question'] ?? '').toString(),
                answer: (t['answer'] ?? '').toString(),
                lang: _card.lang,
                word: word,
                sentence: (b['sentence'] ?? '').toString(),
                markdown: md,
                category: _card.category,
              ),
            ),
          if ((t['answer'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            _aiBox(c, (t['answer'] ?? '').toString()),
          ],
        ],
      ]);
    }
    // story / text — همان خوانشگرِ داستان‌ها (ترجمه‌ی جمله‌به‌جمله، کادرِ سفید):
    // زبان‌های ترجمه = زبان‌های انتخابیِ کاربر (مادری + مقصدها)، به‌جز زبانِ خودِ داستان.
    // ترجمه‌ها اول از ترجمه‌های ذخیره‌شده‌ی خودِ داستان، بعد کشِ گوشی، بعد کشِ مشترکِ همه‌ی کاربرها
    // می‌آیند و فقط جمله‌ی بی‌ترجمه به مترجم می‌رود (همان سیستمِ کشِ تبِ داستان).
    final sel = ref.watch(languageSelectionProvider);
    final storyLang = _card.lang.isEmpty ? 'en' : _card.lang;
    final langs = <String>{
      if (sel.native.isNotEmpty && !sel.targets.contains(sel.native)) sel.native,
      ...sel.targets,
    }.where((l) => l != storyLang).toList();
    final trans = <String, List<String>>{};
    final trAll = b['translations'];
    if (trAll is Map) {
      trAll.forEach((k, v) {
        if (v is List) trans[k.toString()] = [for (final x in v) x.toString()];
      });
    }
    return StoryReaderPanel(
      key: ValueKey('cm-${_card.id}'),
      storyId: 'cm:${_card.id}',
      title: '', // عنوان همین‌جا بالای برگه هست
      text: (b['text'] ?? '').toString(),
      langCode: storyLang,
      targetLangs: langs,
      paraTranslations: trans,
      highlightWords: [if (b['words'] is List) for (final w in b['words'] as List) w.toString()],
      dialogue: _card.category == 'conversational',
      level: _card.level.isEmpty ? 'B1' : _card.level,
      splitSentences: splitSentencesText,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Row(children: [
                Icon(_kindIcon(_card.kind), color: c.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(_card.title),
                      style: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                if (_admin && _card.kind == 'grammar' && _item != null)
                  IconButton(
                    icon: Icon(Icons.edit_outlined, size: 20, color: c.teal),
                    tooltip: ct(context, 'ویرایشِ عنوان', 'Edit title'),
                    onPressed: _editTitle,
                  ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                if (_card.kind != 'youtube' && _card.kind != 'grammar') ...[
                  Icon(Icons.person_outline, size: 14, color: c.inkSoft),
                  const SizedBox(width: 3),
                  Text(_card.author.isEmpty ? '—' : _card.author,
                      textDirection: TextDirection.ltr, style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
                ],
                const Spacer(),
                if (kShowCommunityCounters) ...[
                  Icon(Icons.bookmark_border, size: 14, color: c.inkSoft),
                  Text(' ${_card.saves}', style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
                ],
              ]),
            ),
            const Divider(height: 16),
            Expanded(
              child: _item == null && _error == null
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(CommunityShare.errorText(context, _error),
                                textAlign: TextAlign.center, style: TextStyle(color: c.inkSoft)),
                          ),
                        )
                      : ListView(
                          controller: scroll,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          children: [_body(c)],
                        ),
            ),
            if (_msg.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(_msg,
                    style: TextStyle(
                        color: _msgErr ? c.rose : c.teal, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            // 🔘 دکمه‌ها: کوچک و هر سه در یک ردیف (ذخیره | خصوصی/عمومی | لغوِ انتشار)
            Padding(
              padding: EdgeInsets.fromLTRB(10, 4, 10, _card.kind == 'grammar' ? 0 : 8),
              child: Builder(builder: (_) {
                Widget lbl(String t, {Color? color}) => FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(t, maxLines: 1, style: TextStyle(fontSize: 11.5, color: color)),
                    );
                const compact = VisualDensity(horizontal: -2, vertical: -2);
                const pad = EdgeInsets.symmetric(horizontal: 6, vertical: 6);
                final outStyle = OutlinedButton.styleFrom(
                    visualDensity: compact, padding: pad, minimumSize: const Size(0, 34));
                return Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // 📚 گرامر: ذخیره فقط یک آیکونِ کوچک
                    if (_card.kind == 'grammar' && (!_card.mine || _item != null))
                      IconButton(
                        onPressed: (_item == null || _busy) ? null : _save,
                        visualDensity: compact,
                        tooltip: _saved
                            ? ct(context, 'ذخیره شد', 'Saved')
                            : ct(context, 'ذخیره', 'Save'),
                        icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                            size: 22, color: c.gold),
                      ),
                    if (_card.kind != 'grammar' && (!_card.mine || _item != null))
                      Expanded(
                        flex: 11,
                        child: FilledButton.icon(
                          onPressed: (_item == null || _busy) ? null : _save,
                          style: FilledButton.styleFrom(
                              backgroundColor: c.gold,
                              visualDensity: compact,
                              padding: pad,
                              minimumSize: const Size(0, 34)),
                          icon: Icon(_saved ? Icons.check : Icons.bookmark_add_outlined, size: 15),
                          label: lbl(_saved
                              ? ct(context, 'ذخیره شد', 'Saved')
                              : ct(context, 'ذخیره', 'Save')),
                        ),
                      ),
                    if (_card.mine) ...[
                      // داستان: عمومی/خصوصی فقط برای مدیر
                      if (_admin || (_card.kind != 'story' && _card.kind != 'grammar')) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 9,
                          child: OutlinedButton.icon(
                            onPressed: _busy || _card.hidden ? null : _toggleVisibility,
                            style: outStyle,
                            icon: Icon(_card.isPublic ? Icons.lock_outline : Icons.public, size: 15),
                            label: lbl(_card.isPublic
                                ? ct(context, 'خصوصی', 'Private')
                                : ct(context, 'عمومی', 'Public')),
                          ),
                        ),
                      ],
                      // داستانِ عمومی را فقط مدیر حذف می‌کند
                      if (_admin || _card.kind != 'story' || !_card.isPublic) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 8,
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _unshare,
                            style: outStyle,
                            icon: Icon(Icons.link_off, size: 15, color: c.rose),
                            label: lbl(ct(context, 'لغوِ انتشار', 'Unshare'), color: c.rose),
                          ),
                        ),
                      ],
                    ] else if (_card.kind != 'grammar') ...[
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 6,
                        child: TextButton.icon(
                          onPressed: _busy ? null : _report,
                          style: TextButton.styleFrom(
                              visualDensity: compact, padding: pad, minimumSize: const Size(0, 34)),
                          icon: Icon(Icons.flag_outlined, size: 15, color: c.inkSoft),
                          label: lbl(ct(context, 'گزارش', 'Report'), color: c.inkSoft),
                        ),
                      ),
                    ],
                  ],
                );
              }),
            ),
            // 👑 ابزارِ مدیر (فقط برای مدیرِ برنامه دیده می‌شود)
            if (_admin && _item != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Builder(builder: (_) {
                  final rose = context.appColors.rose;
                  final st = OutlinedButton.styleFrom(
                      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      minimumSize: const Size(0, 34));
                  Widget btn(IconData ic, String t, VoidCallback? f, {Color? col}) => Expanded(
                        child: OutlinedButton.icon(
                          onPressed: f,
                          style: st,
                          icon: Icon(ic, size: 15, color: col),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(t, maxLines: 1, style: TextStyle(fontSize: 11.5, color: col)),
                          ),
                        ),
                      );
                  final gold = context.appColors.gold;
                  ButtonSegment<String> seg(String v, String t) => ButtonSegment<String>(
                        value: v,
                        label: Text(t, maxLines: 1, style: const TextStyle(fontSize: 11.5)),
                      );
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      btn(
                        _card.pinned > 0 ? Icons.push_pin : Icons.push_pin_outlined,
                        _card.pinned > 0
                            ? ct(context, 'برداشتن سنجاق', 'Unpin')
                            : ct(context, 'سنجاق', 'Pin'),
                        (_busy || _card.adminHidden) ? null : _adminPin,
                      ),
                      const SizedBox(width: 6),
                      btn(
                        _card.homeRank > 0 ? Icons.star : Icons.star_border,
                        ct(context, 'صفحه اول', 'Home'),
                        (_busy || _card.adminHidden) ? null : _adminHome,
                      ),
                      const SizedBox(width: 6),
                      btn(
                        _card.adminHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        _card.adminHidden ? ct(context, 'نمایش', 'Show') : ct(context, 'پنهان', 'Hide'),
                        _busy ? null : _adminHide,
                        col: _card.adminHidden ? null : rose,
                      ),
                      const SizedBox(width: 6),
                      btn(
                        Icons.delete_outline,
                        ct(context, 'حذف', 'Delete'),
                        _busy ? null : _adminDelete,
                        col: rose,
                      ),
                    ]),
                    const SizedBox(height: 6),
                    // 👥 مخاطب: هر سه گزینه همیشه دیده می‌شوند
                    SegmentedButton<String>(
                      segments: [
                        seg('all', ct(context, 'هر دو', 'Both')),
                        seg('free', ct(context, 'رایگان', 'Free')),
                        seg('pro', 'Pro'),
                        seg('admin', ct(context, 'مدیر', 'Admin')),
                      ],
                      selected: {_card.audience},
                      onSelectionChanged:
                          (_busy || _card.adminHidden) ? null : (v) => _adminAudience(v.first),
                      style: SegmentedButton.styleFrom(
                        visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
                        selectedBackgroundColor: gold,
                        selectedForegroundColor: Colors.white,
                      ),
                    ),
                  ]);
                }),
              ),
          ]),
        ),
    );
  }
}

/// 📄 باز کردنِ جزئیاتِ یک محتوای اشتراکی (برای استفاده از بیرونِ این تب:
/// ردیفِ «معرفی‌شده توسط کاربران» در کتابخانه). ذخیره در کتابخانه‌ی خودش انجام می‌شود.
Future<void> showCommunityDetail(BuildContext context, CommunityCard card,
    {VoidCallback? onChanged, bool forceSheet = false}) {
  // ▶ ویدیوی یوتیوب: مستقیم یوتیوب + زیرنویسِ خودکار (لمسِ طولانی با forceSheet صفحه‌ی جزئیات را باز می‌کند)
  if (!forceSheet && card.kind == 'youtube' && card.url.trim().isNotEmpty) {
    return openYoutubeWithSubtitles(context, card.url);
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // زمینه‌ی سفید برای همه‌ی انواع (نه کرمی)
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _DetailSheet(card: card, onChanged: onChanged ?? () {}),
  );
}
