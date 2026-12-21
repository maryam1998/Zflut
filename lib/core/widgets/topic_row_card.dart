import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_prefs_provider.dart';
import '../constants/topic_images.dart';
import '../theme/app_theme_colors.dart';
import '../topic_art/topic_art.dart';
import '../utils/num_format.dart';

/// ارتفاعِ هر ردیف در نمای «ردیفی» (mainAxisExtent شبکه‌ی تک‌ستونه).
const double kTopicRowExtent = 92;

/// ضریبِ اندازه‌ی کارت‌های موضوعی (تنظیمات ← اندازه‌ی کارت‌های موضوعی)؛ ۱٫۰ = پیش‌فرض.
double topicCardScaleOf(WidgetRef ref) =>
    ref.watch(appPrefsProvider.select((p) => p.topicCardScale)) / 100.0;

/// 📄 کارتِ ردیفی (نمای لیستی) — مشترک بینِ کارت‌های موضوعِ مکالمه و دسته‌های لغات.
/// آیکونِ گرد در ابتدا ، عنوان + تعداد + نوارِ پیشرفت وسط ، و دایره‌ی «خوانده‌شد/قفل» بالای انتها.
class TopicRowCard extends ConsumerWidget {
  final BoxDecoration decoration;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;

  /// «۴۲۸ جمله» یا پیلِ قفل/رایگان
  final Widget? footer;

  /// نقطه‌های رنگیِ سطح‌ها (اختیاری)
  final List<Color> dots;

  /// null = نوار نشان داده نشود
  final double? progress;
  final int progressPct;
  final Color progressColor;

  /// دایره‌ی «خوانده‌شد» یا قفل (بالای انتها)
  final Widget? badge;
  final VoidCallback onTap;

  /// تصویرِ اختصاصیِ موضوع (اگر باشد به‌جای آیکونِ گرد نشان داده می‌شود)
  final String? imageAsset;

  const TopicRowCard({
    super.key,
    required this.decoration,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.onTap,
    this.footer,
    this.dots = const [],
    this.progress,
    this.progressPct = 0,
    this.progressColor = const Color(0xFF3F9B72),
    this.badge,
    this.imageAsset,
    this.artKey,
  });

  /// کلیدِ موضوع برای تصویرِ AI (null = فقط [imageAsset])
  final String? artKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final k = topicCardScaleOf(ref);
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12 * k, vertical: 10 * k),
              decoration: decoration,
              child: Row(
                children: [
                  if (imageAsset != null && artKey != null)
                    TopicArtImage(
                      artKey: artKey!,
                      asset: imageAsset!,
                      size: 58 * k,
                      fallbackIcon: icon,
                      fallbackColor: iconColor,
                    )
                  else if (imageAsset != null)
                    TopicImage(
                      asset: imageAsset!,
                      size: 58 * k,
                      fallbackIcon: icon,
                      fallbackColor: iconColor,
                    )
                  else
                    Container(
                      width: 58 * k,
                      height: 58 * k,
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: iconBg),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 28 * k, color: iconColor),
                    ),
                  SizedBox(width: 12 * k),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                              end: badge != null ? 28 * k : 0),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.ink,
                              fontSize: 14.5 * k,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (footer != null || dots.isNotEmpty) ...[
                          SizedBox(height: 4 * k),
                          Row(
                            children: [
                              if (footer != null)
                                Flexible(
                                  child: MediaQuery(
                                    data: MediaQuery.of(context).copyWith(
                                      textScaler: TextScaler.linear(
                                          MediaQuery.textScalerOf(context)
                                                  .scale(10) /
                                              10 *
                                              k),
                                    ),
                                    child: footer!,
                                  ),
                                ),
                              if (footer != null && dots.isNotEmpty)
                                SizedBox(width: 8 * k),
                              for (final d in dots)
                                Container(
                                  width: 5 * k,
                                  height: 5 * k,
                                  margin: EdgeInsets.symmetric(horizontal: 1.5 * k),
                                  decoration:
                                      BoxDecoration(shape: BoxShape.circle, color: d),
                                ),
                            ],
                          ),
                        ],
                        if (progress != null) ...[
                          SizedBox(height: 6 * k),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: Container(
                                    height: 5 * k,
                                    color: c.inkSoft.withOpacity(0.16),
                                    alignment: AlignmentDirectional.centerStart,
                                    child: FractionallySizedBox(
                                      widthFactor: progress!.clamp(0.0, 1.0),
                                      child: Container(color: progressColor),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6 * k),
                              Text(
                                '${fmtCount(context, progressPct)}%',
                                maxLines: 1,
                                style: TextStyle(
                                  color: progressColor,
                                  fontSize: 10.5 * k,
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (badge != null)
            PositionedDirectional(
              top: 8 * k,
              end: 10 * k,
              child: Transform.scale(
                scale: k,
                alignment: AlignmentDirectional.topEnd,
                child: badge!,
              ),
            ),
        ],
      ),
    );
  }
}
