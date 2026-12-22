import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/category_icons.dart';
import '../providers/card_view_provider.dart';
import '../utils/num_format.dart';
import 'topic_row_card.dart';
import '../constants/topic_images.dart' show TopicImage;
import '../constants/topic_icons.dart' show TopicVisual, badgeBgColor;
import '../theme/app_theme_colors.dart';
import '../usage/pro_i18n.dart';

/// 🗂️ شبکه‌ی دسته‌های تب‌های لغات (دیکشنری من / Vocab in use / Slang).
/// هم‌استایلِ کارت‌های تب مکالمه: ۳ ستون، آیکونِ گرد، نامِ دسته (حداکثر ۲ خط) و تعدادِ لغت.

/// «همه» برای هر لیست جدا: true = لیستِ کاملِ لغات (بدونِ دسته) باز است.
final categoryAllOpenProvider =
    StateProvider.family<bool, String>((ref, listId) => false);

class CategoryItem {
  /// کلیدِ دسته؛ null = کارتِ «همه»
  final String? key;
  final String label;
  final int total;

  /// تعدادِ لغاتِ بازِ کاربرِ رایگان (برای Pro = null)
  final int? free;

  /// تعدادِ لغاتِ خوانده‌شده‌ی این دسته (برای نمایشِ درصدِ پیشرفت). null = نمایش داده نشود.
  final int? read;

  /// اختیاری: اگر داده شود به‌جای «N لغت» در پایینِ کارت نشان داده می‌شود (مثلاً «۶ خط»)
  final String? footerText;

  /// false = روی این کارت دایره‌ی «خوانده‌شد» نشان داده نشود (مثلاً الفبا/تلفظ)
  final bool canRead;
  const CategoryItem({
    required this.key,
    required this.label,
    required this.total,
    this.free,
    this.read,
    this.footerText,
    this.canRead = true,
  });
}

/// 6342 → 6,342 (جداکننده‌ی هزارگان؛ در زبانِ فارسی با رقمِ فارسی: ۶,۳۴۲)
String _fmtNum(BuildContext context, int n) => fmtCount(context, n);

String _wordsUnit(BuildContext context) {
  switch (Localizations.localeOf(context).languageCode) {
    case 'fa':
      return 'لغت';
    case 'ar':
      return 'كلمة';
    case 'de':
      return 'Wörter';
    case 'es':
      return 'palabras';
    case 'fr':
      return 'mots';
    default:
      return 'words';
  }
}

String categoriesBackLabel(BuildContext context) {
  switch (Localizations.localeOf(context).languageCode) {
    case 'fa':
      return 'بازگشت به دسته‌ها';
    case 'ar':
      return 'العودة إلى الفئات';
    case 'de':
      return 'Zurück zu den Kategorien';
    case 'es':
      return 'Volver a las categorías';
    case 'fr':
      return 'Retour aux catégories';
    default:
      return 'Back to categories';
  }
}

class CategoryGrid extends StatelessWidget {
  /// 'daily' | 'slang' | 'vocab' — فقط برای انتخابِ آیکون
  final String list;
  final List<CategoryItem> items;
  final ValueChanged<String?> onTap;

  /// فاصله‌ی پایینِ شبکه (برای بخش‌های میانیِ شبکه‌ی گروه‌بندی‌شده کم می‌شود)
  final double bottomPadding;

  /// ✅ اختیاری: کلیدِ دسته‌های «خوانده‌شده». اگر داده شود، روی هر کارت دایره‌ی علامت نشان داده می‌شود.
  final Set<String>? readKeys;
  final ValueChanged<String>? onToggleRead;

  /// 🖼 اختیاری: تصویرِ اختصاصیِ هر دسته (کلید null = کارتِ «همه»). null برگردد ← همان آیکونِ قبلی.
  final String? Function(String? key)? imageFor;

  /// کلیدِ نمایشِ کارتیِ این تب (پیش‌فرض: از [list]؛ daily → words)
  final String? viewScope;
  const CategoryGrid({
    super.key,
    required this.list,
    required this.items,
    required this.onTap,
    this.bottomPadding = 90,
    this.readKeys,
    this.onToggleRead,
    this.imageFor,
    this.viewScope,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Consumer(builder: (context, ref, _) {
    final listMode = ref.watch(cardViewForProvider(
            viewScope ?? (list == 'daily' ? 'words' : list))) ==
        CardViewMode.list;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 6, 12, bottomPadding),
      child: GridView.builder(
        shrinkWrap: true,
        // بدونِ این، GridView فاصله‌ی نوارِ وضعیتِ گوشی را بالای کارت‌ها اضافه می‌کند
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
                childAspectRatio: readKeys != null ? 0.68 : 0.72,
              ),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final it = items[i];
          return _CategoryCard(
            listMode: listMode,
            // ✨ کارتِ «همه» همه‌جا آیکونِ شیکِ خودش را دارد
            imageAsset: imageFor?.call(it.key) ??
                (it.key == null ? 'assets/icons/dict_all.png' : null),
            item: it,
            visual: it.key == null
                ? kAllCategoriesVisual
                : categoryVisual(list, it.key!),
            onTap: () => onTap(it.key),
            showRead: readKeys != null && it.key != null && it.canRead,
            isRead: it.key != null && (readKeys?.contains(it.key) ?? false),
            onToggleRead: it.key == null || onToggleRead == null
                ? null
                : () => onToggleRead!(it.key!),
          );
        },
      ),
    );
    });
  }
}

class _CategoryCard extends StatelessWidget {
  final bool listMode;
  final String? imageAsset;
  final CategoryItem item;
  final TopicVisual visual;
  final VoidCallback onTap;
  final bool showRead;
  final bool isRead;
  final VoidCallback? onToggleRead;
  const _CategoryCard({
    this.listMode = false,
    this.imageAsset,
    required this.item,
    required this.visual,
    required this.onTap,
    this.showRead = false,
    this.isRead = false,
    this.onToggleRead,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final Color color = visual.color;
    final IconData icon = visual.icon;
    final free = item.free;
    final fullyLocked = free != null && free <= 0 && item.total > 0;
    final partial = free != null && free > 0 && free < item.total;

    Widget footer;
    if (item.footerText != null) {
      footer = Text(
        localizeDigits(context, item.footerText!),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
      );
    } else if (fullyLocked) {
      footer = _pill(c, c.gold, Icons.lock, _fmtNum(context, item.total));
    } else if (partial) {
      footer = _pill(c, c.teal, Icons.lock_open,
          ProI18n.t(context, 'free_of', {'free': _fmtNum(context, free!), 'n': _fmtNum(context, item.total)}));
    } else {
      footer = Text(
        '${_fmtNum(context, item.total)} ${_wordsUnit(context)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
      );
    }

    // 📊 درصدِ خوانده‌شده (فقط وقتی حداقل یک لغت خوانده شده؛ کارتِ بی‌پیشرفت خلوت می‌ماند)
    (double, int)? progress;
    final rd = item.read;
    if (!fullyLocked && rd != null && rd > 0) {
      final denom = (free != null && free > 0) ? free : item.total;
      if (denom > 0) {
        final frac = (rd / denom).clamp(0.0, 1.0).toDouble();
        var pct = (frac * 100).round();
        if (pct < 1) pct = 1;
        if (pct > 99 && frac < 1.0) pct = 99;
        progress = (frac, pct);
      }
    }

    final BoxDecoration deco = fullyLocked
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c.goldSoft.withOpacity(0.55), c.surface],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.gold.withOpacity(0.55), width: 1.1),
          )
        : BoxDecoration(
            color: (showRead && isRead) ? c.surfaceRead : c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: (showRead && isRead)
                    ? const Color(0xFFE3D2A2)
                    : c.cardBorder,
                width: 1),
          );

    if (listMode) {
      return TopicRowCard(
        decoration: deco,
        icon: icon,
        iconColor: fullyLocked ? color.withOpacity(0.8) : color,
        iconBg: fullyLocked ? c.gold.withOpacity(0.14) : badgeBgColor(color),
        title: item.label,
        imageAsset: imageAsset,
        footer: footer,
        progress: progress?.$1,
        progressPct: progress?.$2 ?? 0,
        progressColor:
            (progress != null && progress.$1 >= 1.0) ? const Color(0xFF3F9B72) : c.teal,
        badge: fullyLocked
            ? Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.gold),
                alignment: Alignment.center,
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              )
            : (showRead
                ? GestureDetector(
                    onTap: onToggleRead,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRead ? const Color(0xFF3F9B72) : Colors.white,
                        border: Border.all(
                          color: isRead
                              ? const Color(0xFF276E4F)
                              : const Color(0xFFC8BE95),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isRead
                          ? const Icon(Icons.check, size: 12, color: Colors.white)
                          : null,
                    ),
                  )
                : null),
        onTap: onTap,
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
              decoration: deco,
              child: Column(
                children: [
                  if (imageAsset != null)
                    TopicImage(
                      asset: imageAsset!,
                      size: 48,
                      fallbackIcon: icon,
                      fallbackColor: color,
                    )
                  else
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fullyLocked
                            ? c.gold.withOpacity(0.14)
                            : badgeBgColor(color),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon,
                          size: 24,
                          color: fullyLocked ? color.withOpacity(0.8) : color),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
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
                  if (progress != null) ...[
                    const SizedBox(height: 3),
                    _ProgressRow(
                      fraction: progress.$1,
                      percent: progress.$2,
                      track: c.inkSoft.withOpacity(0.16),
                      fill: progress.$1 >= 1.0
                          ? const Color(0xFF3F9B72)
                          : c.teal,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (fullyLocked)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.gold,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              ),
            )
          else if (showRead)
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: onToggleRead,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRead ? const Color(0xFF3F9B72) : Colors.white,
                    border: Border.all(
                      color: isRead
                          ? const Color(0xFF276E4F)
                          : const Color(0xFFC8BE95),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isRead
                      ? const Icon(Icons.check, size: 11, color: Colors.white)
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pill(dynamic c, Color color, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: color, fontSize: 10.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// نوارِ باریکِ پیشرفت + درصد (زیرِ تعدادِ لغاتِ کارت)
class _ProgressRow extends StatelessWidget {
  final double fraction;
  final int percent;
  final Color track;
  final Color fill;
  const _ProgressRow({
    required this.fraction,
    required this.percent,
    required this.track,
    required this.fill,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 11,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Container(
                height: 3.5,
                color: track,
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(color: fill),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '${fmtCount(context, percent)}%',
            maxLines: 1,
            style: TextStyle(
              color: fill,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// نوارِ «بازگشت به دسته‌ها» + نامِ دسته‌ی بازشده (بالای لیستِ لغات)
class CategoryBackBar extends StatelessWidget {
  final String list;
  final String? categoryKey;
  final String label;
  final VoidCallback onBack;

  /// 🖼 اختیاری: تصویرِ دسته (به‌جای آیکونِ گرد) کنارِ نامِ دسته‌ی بازشده
  final String? imageAsset;
  const CategoryBackBar({
    super.key,
    required this.list,
    required this.categoryKey,
    required this.label,
    required this.onBack,
    this.imageAsset,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final v = categoryKey == null
        ? kAllCategoriesVisual
        : categoryVisual(list, categoryKey!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back, size: 18, color: c.teal),
                  const SizedBox(width: 6),
                  Text(categoriesBackLabel(context),
                      style: TextStyle(
                          color: c.teal,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (imageAsset != null || categoryKey == null)
            TopicImage(
              asset: imageAsset ?? 'assets/icons/dict_all.png',
              size: 30,
              fallbackIcon: v.icon,
              fallbackColor: v.color,
            )
          else
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeBgColor(v.color),
              ),
              alignment: Alignment.center,
              child: Icon(v.icon, size: 16, color: v.color),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: c.ink, fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
