// 🌍 ردیفِ «معرفی‌شده توسط کاربران دیگر» — بالای کتابخانه‌ی ویدیو / داستان / متن.
//
// بدونِ تبِ جدا: همان‌جا که کاربر ویدیو، داستان یا متنِ خودش را می‌بیند، چیزهایی که
// بقیه معرفی کرده‌اند هم بالاتر هست. لمس = دیدن و ذخیره در کتابخانه‌ی خودش.
// نمایش: کارت‌های افقی (سه‌تایی) یا ردیفی — همان کلیدِ نمای کارت‌های بقیه‌ی برنامه.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/community_api.dart';
import '../../core/topic_art/story_cover.dart';
import '../../core/providers/card_view_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/card_view_toggle.dart';
import '../tabs/_hope_panel.dart' show autoDir;
import 'community_share.dart' show ct, adminOnlyBadge;
import 'community_tab.dart' show showCommunityDetail;
import 'yt_card_bits.dart';

class SharedContentStrip extends ConsumerStatefulWidget {
  /// نوعِ کتابخانه: 'video' | 'story' | 'text' | null (همه)
  final String? kind;

  /// کلیدِ نمای کارتی/ردیفی؛ اگر جای دیگری در صفحه هست (کارت‌های موضوع) false بده
  final bool showToggle;
  const SharedContentStrip({super.key, this.kind, this.showToggle = true});

  /// نمایشِ کارتیِ مخصوصِ تبِ کتابخانه
  static const String viewScope = 'story';

  @override
  ConsumerState<SharedContentStrip> createState() => _SharedContentStripState();
}

// کشِ کوتاه‌مدت تا با هر بار جابه‌جایی بینِ چیپ‌ها دوباره از سرور نخواهیم
final Map<String, (DateTime, List<CommunityCard>)> _cache = {};
int _cacheMut = 0;
const Duration _kTtl = Duration(minutes: 3); // بعد از آن، لیستِ قدیمی نمایش داده می‌شود و بی‌صدا تازه می‌شود

class _SharedContentStripState extends ConsumerState<SharedContentStrip> {
  List<CommunityCard> _items = const [];
  bool _loading = true;
  bool _all = false; // در نمای ردیفی: نمایشِ همه
  int _gen = 0;

  String get _apiKind {
    switch (widget.kind) {
      case 'video':
        return 'youtube';
      case 'story':
        return 'story';
      case 'text':
        return 'text';
      default:
        return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SharedContentStrip old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) {
      _all = false;
      _load();
    }
  }

  List<CommunityCard> _clean(List<CommunityCard> l) => [
        for (final e in l)
          // ویدیو/متنِ اشتراکی فقط از مدیر می‌آید؛ مال خودش هم در پیشنهادها بماند
          if (e.kind != 'grammar' && (!e.mine || e.kind == 'youtube' || e.kind == 'text')) e,
      ];

  Future<void> _load() async {
    final key = _apiKind;
    if (_cacheMut != CommunityApi.mutations) {
      // چیزی منتشر/حذف/سنجاق شده؛ فهرست‌های قبلی کهنه‌اند (ولی هنوز برای نمایشِ فوری نگه داشته می‌شوند)
      _cacheMut = CommunityApi.mutations;
      _cache.updateAll((_, v) => (DateTime.fromMillisecondsSinceEpoch(0), v.$2));
    }
    final hit = _cache[key];
    if (hit != null) {
      setState(() {
        _items = _clean(hit.$2);
        _loading = false;
      });
      if (DateTime.now().difference(hit.$1) < _kTtl) return;
      // ⚡ قدیمی: بدونِ چرخانک و بدونِ پرش، بی‌صدا تازه می‌شود
      final g = ++_gen;
      final r0 = await CommunityApi.list(kind: key);
      if (!mounted || g != _gen || !r0.ok) return;
      final fresh = r0.data?.items ?? const <CommunityCard>[];
      _cache[key] = (DateTime.now(), fresh);
      setState(() => _items = _clean(fresh));
      return;
    }
    final gen = ++_gen;
    setState(() => _loading = true);
    final r = await CommunityApi.list(kind: key);
    if (!mounted || gen != _gen) return;
    final list = r.data?.items ?? const <CommunityCard>[];
    if (r.ok) _cache[key] = (DateTime.now(), list);
    setState(() {
      _items = _clean(list);
      _loading = false;
    });
  }

  String get _title {
    switch (widget.kind) {
      case 'video':
        return ct(context, 'ویدیوهای پیشنهادی برای شما',
            'Suggested videos for you');
      case 'story':
        return ct(context, 'داستان‌های پیشنهادی برای شما',
            'Suggested stories for you');
      case 'text':
        return ct(context, 'متن‌های پیشنهادی برای شما',
            'Suggested texts for you');
      default:
        return ct(context, 'پیشنهاد برای شما',
            'Suggested for you');
    }
  }

  static String _emoji(String k) =>
      k == 'youtube' ? '▶️' : (k == 'text' ? '📝' : '📖');

  @override
  Widget build(BuildContext context) {
    // وقتی هنوز چیزی نیست (یا آفلاین) هیچ جای خالیِ اضافه‌ای نشان نمی‌دهیم
    if (!_loading && _items.isEmpty) return const SizedBox.shrink();
    final c = context.appColors;
    final listMode = ref.watch(cardViewForProvider(SharedContentStrip.viewScope)) == CardViewMode.list;

    Widget body;
    if (_loading) {
      body = SizedBox(
        height: listMode ? 90 : 176, // هم‌اندازه‌ی خودِ کارت‌ها تا با رسیدنِ داده چیزی نپرد
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    } else if (listMode) {
      final shown = _all ? _items : _items.take(4).toList();
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final it in shown) _row(c, it),
          if (_items.length > 4)
            TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all
                  ? ct(context, 'کمتر', 'Show less')
                  : ct(context, 'نمایشِ بیشتر', 'Show more')),
            ),
        ],
      );
    } else {
      body = SizedBox(
        height: 176,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => _tile(c, _items[i]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (widget.showToggle) ...[
                const CardViewToggle(scope: SharedContentStrip.viewScope),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  _title,
                  style: TextStyle(
                      color: c.ink, fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          body,
        ],
      ),
    );
  }

  Widget _meta(AppThemeColorsExt c, CommunityCard it) => Row(
        children: [
          // 🕶 ویدیو: بدونِ نامِ منتشرکننده
          if (it.kind != 'youtube' && it.kind != 'grammar') ...[
            Icon(Icons.person_outline, size: 13, color: c.inkSoft),
            const SizedBox(width: 2),
            Flexible(
              child: Text(it.author.isEmpty ? '—' : it.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: c.inkSoft, fontSize: 11)),
            ),
          ],
          if (kShowCommunityCounters) ...[
            const SizedBox(width: 6),
            Icon(Icons.bookmark_border, size: 13, color: c.inkSoft),
            Text('${it.saves}', style: TextStyle(color: c.inkSoft, fontSize: 11)),
          ],
        ],
      );

  // کارتِ افقی (نمای کارتی)
  Widget _tile(AppThemeColorsExt c, CommunityCard it) {
    final body = _tileBody(c, it);
    if (it.audience != 'admin') return body;
    return Stack(fit: StackFit.passthrough, children: [
      body,
      PositionedDirectional(top: 2, end: 2, child: adminOnlyBadge(context)),
    ]);
  }

  Widget _tileBody(AppThemeColorsExt c, CommunityCard it) {
    return GestureDetector(
      onTap: () => showCommunityDetail(context, it),
      onLongPress: () => showCommunityDetail(context, it, forceSheet: true),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (it.kind == 'youtube' && isYtCardUrl(it.url))
              ytThumb(c, it.url, width: 134, height: 70)
            else
            Container(
              height: 70,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.goldSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_emoji(it.kind), style: const TextStyle(fontSize: 30)),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                it.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: autoDir(it.title),
                style: TextStyle(
                    color: c.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3),
              ),
            ),
            if (it.kind == 'youtube' && isYtCardUrl(it.url))
              YtStatsLine(url: it.url, size: 11)
            else
              _meta(c, it),
          ],
        ),
      ),
    );
  }

  // ردیفِ فشرده (نمای ردیفی)
  Widget _row(AppThemeColorsExt c, CommunityCard it) {
    final body = _rowBody(c, it);
    if (it.audience != 'admin') return body;
    return Stack(fit: StackFit.passthrough, children: [
      body,
      PositionedDirectional(top: 2, end: 2, child: adminOnlyBadge(context)),
    ]);
  }

  Widget _rowBody(AppThemeColorsExt c, CommunityCard it) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => showCommunityDetail(context, it),
        onLongPress: () => showCommunityDetail(context, it, forceSheet: true),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.cardBorder),
          ),
          child: Row(
            children: [
              if (it.kind == 'youtube' && isYtCardUrl(it.url))
                ytThumb(c, it.url, width: 82, height: 46)
              else
              SharedArt(
                kind: it.kind,
                title: it.title,
                question: it.question,
                generate: it.mine,
                width: 46,
                height: 46,
                fallback: Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.goldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_emoji(it.kind), style: const TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      it.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: autoDir(it.title),
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    if (it.kind == 'youtube' && isYtCardUrl(it.url))
                      YtStatsLine(url: it.url, size: 11)
                    else
                      _meta(c, it),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
