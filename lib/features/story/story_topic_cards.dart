import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart' show AppL10nX;
import '../../core/constants/topic_images.dart';
import '../../core/providers/card_view_provider.dart';
import '../../core/providers/read_ids_provider.dart';
import '../../core/story/long_text_prep.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/topic_art/topic_art.dart';
import '../../core/usage/pro_i18n.dart';
import '../../core/utils/num_format.dart';
import '../../core/widgets/card_view_toggle.dart';
import '../../core/widgets/topic_row_card.dart';
import '../tabs/grammar_topic.dart' show kGrammarCards;
import 'story_topic.dart';

/// یک آیتمِ داخلِ کارت (داستان / یادداشت / گفتگو) و تعدادِ جمله‌هایش.
typedef TopicItem = ({String id, int sentences});

/// کلیدِ ویژه‌ی کارتِ «همه» (همه‌ی آیتم‌ها بدونِ دسته‌بندی)
const String kTopicAllKey = '__all__';

/// آیتم‌های خوانده‌شده و کارت‌های تیک‌خورده (مثلِ conv-scenarios / conv-topics)
String _seenList(String scope) => 'tc-$scope-seen';
String _cardList(String scope) => 'tc-$scope-cards';

/// ✅ وقتی کاربر آیتمی را باز می‌کند: آیتم «خوانده‌شده» و کارت‌هایش خودکار تیک می‌خورند.
void markTopicItemRead(
    WidgetRef ref, String scope, String id, Iterable<String> cards) {
  ref.read(readIdsProvider(_seenList(scope)).notifier).markRead([id]);
  ref.read(readIdsProvider(_cardList(scope)).notifier).markRead(cards);
}

final Map<String, (String, int)> _countCache = {};

/// تعدادِ جمله‌ها؛ تا وقتی [signature] عوض نشده از کش.
int sentenceCount(String id, Object signature, String Function() text) {
  final sig = signature.toString();
  final hit = _countCache[id];
  if (hit != null && hit.$1 == sig) return hit.$2;
  final n = splitSentencesText(text()).length;
  _countCache[id] = (sig, n);
  return n;
}

/// دایره‌ی «خوانده‌شد» — همان شکلِ تبِ مکالمه
class _Tick extends StatelessWidget {
  final bool on;
  final double size;
  const _Tick({required this.on, this.size = 20});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? const Color(0xFF3F9B72) : Colors.white,
          border: Border.all(
            color: on ? const Color(0xFF276E4F) : const Color(0xFFC8BE95),
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: on
            ? Icon(Icons.check, size: size * 0.55, color: Colors.white)
            : null,
      );
}

/// آیا این آیتم «خوانده‌شده» (تیک‌خورده) است؟ با تغییرِ تیک دوباره ساخته می‌شود.
bool watchTopicItemRead(WidgetRef ref, String scope, String id) =>
    ref.watch(readIdsProvider(_seenList(scope)).select((s) => s.contains(id)));

/// تیکِ هر آیتمِ داخلِ کارت (با لمس روشن/خاموش می‌شود)
class TopicItemTick extends ConsumerWidget {
  final String scope;
  final String id;
  const TopicItemTick({super.key, required this.scope, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(readIdsProvider(_seenList(scope))).contains(id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          ref.read(readIdsProvider(_seenList(scope)).notifier).toggle(id),
      child: Padding(padding: const EdgeInsets.all(4), child: _Tick(on: on)),
    );
  }
}

const Map<String, IconData> _kIcons = {
  'health': Icons.medical_services_rounded,
  'family': Icons.family_restroom_rounded,
  'food': Icons.restaurant_rounded,
  'travel': Icons.flight_takeoff_rounded,
  'work': Icons.work_rounded,
  'school': Icons.school_rounded,
  'home': Icons.home_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'nature': Icons.park_rounded,
  'tech': Icons.devices_rounded,
  'leisure': Icons.sports_soccer_rounded,
  'feelings': Icons.favorite_rounded,
  'society': Icons.gavel_rounded,
  'other': Icons.folder_rounded,
  'src:pdf': Icons.picture_as_pdf_rounded,
  'src:photo': Icons.photo_library_rounded,
  'src:youtube': Icons.smart_display_rounded,
  'src:instagram': Icons.camera_alt_rounded,
  'src:video': Icons.movie_rounded,
  'g:news': Icons.newspaper_rounded,
  'g:psychology': Icons.psychology_rounded,
  'g:children': Icons.child_care_rounded,
  'g:funny': Icons.sentiment_very_satisfied_rounded,
  'g:mystery': Icons.nights_stay_rounded,
  'g:crime': Icons.search_rounded,
  'g:scientific': Icons.science_rounded,
  'g:philosophical': Icons.lightbulb_rounded,
  'g:metaphysical': Icons.auto_awesome_rounded,
  'discuss': Icons.ondemand_video_rounded,
  'intro': Icons.waving_hand_rounded,
  'have': Icons.pan_tool_rounded,
  'be': Icons.drag_handle_rounded,
  'do': Icons.handyman_rounded,
  'future': Icons.update_rounded,
  'modal': Icons.traffic_rounded,
  'conditional': Icons.call_split_rounded,
  'usedto': Icons.repeat_rounded,
  'passive': Icons.swap_horiz_rounded,
  'perfect': Icons.task_alt_rounded,
  'past': Icons.history_rounded,
  'continuous': Icons.hourglass_bottom_rounded,
  'subjunctive': Icons.cloud_rounded,
  'serestar': Icons.balance_rounded,
  'porpara': Icons.gps_fixed_rounded,
  'case': Icons.view_module_rounded,
  'article': Icons.abc_rounded,
  'preposition': Icons.place_rounded,
  'pronoun': Icons.person_rounded,
  'comparison': Icons.bar_chart_rounded,
  'question': Icons.help_rounded,
  'correction': Icons.record_voice_over_rounded,
  'vocab': Icons.menu_book_rounded,
};

/// کارت‌های موضوعیِ مشترک — همان قالبِ کارت‌های تبِ مکالمه
/// (تیک، تعدادِ جمله، نوارِ پیشرفت، نمای سه‌تایی/ردیفی).
class TopicCardGrid extends ConsumerWidget {
  final String scope; // story / grammar / chat
  final Map<String, List<TopicItem>> groups;
  final ValueChanged<String> onOpen;
  final StoryCardInfo Function(String) info;
  final int Function(String) order;

  /// کلیدِ ذخیره‌ی تیکِ کارت (در گرامر: زبان/موضوع)
  final String Function(String) cardId;
  final IconData? fallbackIcon;

  /// ویجتِ اختیاری (مثلاً چیپ‌های فیلتر) کنارِ آیکونِ نمای کارت‌ها
  final Widget? toolbar;

  /// آخرین زمانِ افزوده/ویرایشِ هر کارت؛ اگر داده شود کارت‌ها جدیدترین‌اول چیده می‌شوند
  /// (تا کاربر بفهمد چیزِ تازه را کجا گذاشته).
  final Map<String, DateTime>? recent;

  /// اگر داده شود، اولین کارت «همه» است و با لمسش این تابع صدا زده می‌شود
  /// (نمایشِ همه‌ی آیتم‌ها بدونِ دسته‌بندی).
  final VoidCallback? onOpenAll;

  const TopicCardGrid({
    super.key,
    required this.scope,
    required this.groups,
    required this.onOpen,
    this.info = storyCardInfo,
    this.order = storyCardOrder,
    this.cardId = _same,
    this.fallbackIcon,
    this.toolbar,
    this.recent,
    this.onOpenAll,
    this.art = true,
  });

  /// false = بدونِ تصویرِ AI (مثلاً فیلترِ «ویدیو»)
  final bool art;

  static String _same(String k) => k;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final listMode = ref.watch(cardViewForProvider(scope)) == CardViewMode.list;
    final seen = ref.watch(readIdsProvider(_seenList(scope)));
    final ticked = ref.watch(readIdsProvider(_cardList(scope)));
    final cards = ref.read(readIdsProvider(_cardList(scope)).notifier);
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final r = recent;
        if (r != null) {
          final ta = r[a];
          final tb = r[b];
          if (ta != null && tb != null) {
            final d = tb.compareTo(ta); // جدیدتر اول
            if (d != 0) return d;
          } else if (ta != null) {
            return -1;
          } else if (tb != null) {
            return 1;
          }
        }
        return order(a).compareTo(order(b));
      });
    // 📏 «اندازه‌ی کارت‌های موضوعی» روی شبکه‌ی سه‌تاییِ ذخیره‌شده‌ها
    final gridScale = scope == 'story' ? topicCardScaleOf(ref) : 1.0;
    final hasAll = onOpenAll != null && keys.isNotEmpty;
    if (hasAll) keys.insert(0, kTopicAllKey);
    final allItems = hasAll
        ? [for (final l in groups.values) ...l]
        : const <TopicItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (toolbar == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CardViewToggle(scope: scope),
          )
        else
          Row(
            children: [
              CardViewToggle(scope: scope),
              const SizedBox(width: 8),
              Expanded(child: toolbar!),
            ],
          ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: listMode
              ? SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  mainAxisSpacing: 10,
                  mainAxisExtent: kTopicRowExtent * topicCardScaleOf(ref),
                )
              : SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.58 / gridScale,
                ),
          itemCount: keys.length,
          itemBuilder: (_, i) {
            final k = keys[i];
            final isAll = k == kTopicAllKey;
            final items = isAll ? allItems : groups[k]!;
            final data = isAll
                ? StoryCardInfo('🗂️', context.l10n.review_filter_all,
                    context.l10n.review_filter_all, 0xFF1B8578)
                : info(k);
            final icon = isAll
                ? Icons.apps_rounded
                : (_kIcons[k] ?? fallbackIcon ?? Icons.label_rounded);
            final img = isAll
                ? 'assets/icons/dict_all.png' // ✨ آیکونِ شیکِ «همه» (به‌جای مربع‌ها)
                : ((scope == 'story' || scope == 'chat')
                    ? storyTopicImageFor(k)
                    : (scope == 'grammar' ? grammarTopicImageFor(k) : null));
            final color = Color(data.color);
            // 🎨 تصویرِ AI فقط برای داستان و گرامر (کارت‌های زبان و فیلترِ ویدیو مثلِ قبل)
            // 🔍 کارتی که فقط متنِ ذره‌بین دارد → آیکونِ آماده، بدونِ تصویرِ AI
            final String? artKey = isAll ||
                    !art ||
                    !topicArtEligible(k) ||
                    items.every((e) => e.id.startsWith('lens:'))
                ? null
                : scope == 'story'
                    ? k
                    : scope == 'grammar'
                        ? (kGrammarCards.containsKey(k)
                            ? 'gr:$k'
                            : (k.startsWith('c:') ? k : null))
                        : null;
            final isRead = !isAll && ticked.contains(cardId(k));
            final sentences = items.fold<int>(0, (n, e) => n + e.sentences);
            final done = items.where((e) => seen.contains(e.id)).length;
            final double? frac = done > 0 ? done / items.length : null;
            var pct = frac == null ? 0 : (frac * 100).round();
            if (frac != null && pct < 1) pct = 1;
            if (frac != null && frac < 1 && pct > 99) pct = 99;
            final progColor = (frac != null && frac >= 1)
                ? const Color(0xFF3F9B72)
                : c.teal;
            final footer = Text(
              '${fmtCount(context, sentences)} ${ProI18n.t(context, 'lines_unit')}',
              maxLines: 1,
              style: TextStyle(
                  color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
            );
            final deco = BoxDecoration(
              color: isRead ? c.surfaceRead : c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: isRead ? const Color(0xFFE3D2A2) : c.cardBorder),
            );
            final iconColor = isRead ? const Color(0xFF2E7D6C) : color;
            final iconBg = isRead
                ? c.surface.withOpacity(0.7)
                : color.withOpacity(0.14);
            final tick = isAll
                ? null
                : GestureDetector(
                    onTap: () => cards.toggle(cardId(k)),
                    child: _Tick(on: isRead, size: listMode ? 22 : 20),
                  );

            if (listMode) {
              return TopicRowCard(
                decoration: deco,
                imageAsset: img,
                artKey: artKey,
                icon: icon,
                iconColor: iconColor,
                iconBg: iconBg,
                title: data.label(ui),
                footer: footer,
                progress: frac,
                progressPct: pct,
                progressColor: progColor,
                badge: tick,
                onTap: () => isAll ? onOpenAll!() : onOpen(k),
              );
            }
            final card = GestureDetector(
              onTap: () => isAll ? onOpenAll!() : onOpen(k),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
                      decoration: deco,
                      child: Column(
                        children: [
                          if (img != null && artKey != null)
                            TopicArtImage(
                              artKey: artKey,
                              asset: img,
                              size: 56,
                              fallbackIcon: icon,
                              fallbackColor: iconColor,
                            )
                          else if (img != null)
                            TopicImage(
                              asset: img,
                              size: 56,
                              fallbackIcon: icon,
                              fallbackColor: iconColor,
                            )
                          else
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: iconBg),
                              alignment: Alignment.center,
                              child: Icon(icon, size: 28, color: iconColor),
                            ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Text(
                                data.label(ui),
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
                          const SizedBox(height: 4),
                          SizedBox(height: 20, child: Center(child: footer)),
                          if (frac != null) ...[
                            const SizedBox(height: 3),
                            SizedBox(
                              height: 11,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(2),
                                      child: LinearProgressIndicator(
                                        value: frac,
                                        minHeight: 3.5,
                                        color: progColor,
                                        backgroundColor:
                                            c.inkSoft.withOpacity(0.16),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${fmtCount(context, pct)}%',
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
                  if (tick != null) Positioned(top: 4, right: 4, child: tick),
                ],
              ),
            );
            if (gridScale == 1.0) return card;
            // کلِ کارت (تصویر، متن، تیک) به یک نسبت بزرگ/کوچک می‌شود
            return LayoutBuilder(
              builder: (_, box) => FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: box.maxWidth / gridScale,
                  height: box.maxHeight / gridScale,
                  child: card,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// انتخابِ موضوعِ یک داستان یا ساختنِ موضوعِ تازه.
/// خروجی: کلیدِ کارت، '' = تشخیصِ خودکار، null = انصراف.
Future<String?> pickStoryTopic(
  BuildContext context,
  Set<String> customKeys, {
  Iterable<String>? keys,
  StoryCardInfo Function(String) info = storyCardInfo,

  /// تصویرِ هر موضوع به‌جای ایموجی (پیش‌فرض: تصویرهای داستان/مکالمه)؛ null = همان ایموجی
  String? Function(String)? imageFor,
}) async {
  final ui = Localizations.localeOf(context).languageCode;
  final rtl = ui == 'fa' || ui == 'ar';
  final name = TextEditingController();
  final imgOf = imageFor ?? storyTopicImageFor;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: Text(rtl ? '✨ خودکار' : '✨ Auto'),
                    onPressed: () => Navigator.pop(ctx, ''),
                  ),
                  for (final k in [...customKeys, ...keys ?? kStoryTopicCards.keys])
                    Builder(builder: (_) {
                      final img = k.startsWith('c:') ? null : imgOf(k);
                      final i = info(k);
                      return ActionChip(
                        avatar: img == null
                            ? null
                            : TopicImage(
                                asset: img,
                                size: 30,
                                fallbackIcon: Icons.label_rounded,
                                fallbackColor: Color(i.color),
                              ),
                        label: Text(img == null
                            ? '${i.emoji} ${i.label(ui)}'
                            : i.label(ui)),
                        onPressed: () => Navigator.pop(ctx, k),
                      );
                    }),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                maxLength: 30,
                decoration: InputDecoration(
                  hintText: rtl ? 'موضوعِ تازه‌ی خودم…' : 'My new topic…',
                  counterText: '',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add_circle),
                    onPressed: () {
                      final n = name.text.trim();
                      if (n.isNotEmpty) Navigator.pop(ctx, 'c:$n');
                    },
                  ),
                ),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) Navigator.pop(ctx, 'c:${v.trim()}');
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
