import 'package:flutter/material.dart';

import '../constants/topic_images.dart';
import '../theme/app_theme_colors.dart';
import '../utils/num_format.dart';

/// ارتفاعِ هر ردیف در نمای «ردیفی» (mainAxisExtent شبکه‌ی تک‌ستونه).
const double kTopicRowExtent = 92;

/// 📄 کارتِ ردیفی (نمای لیستی) — مشترک بینِ کارت‌های موضوعِ مکالمه و دسته‌های لغات.
/// آیکونِ گرد در ابتدا ، عنوان + تعداد + نوارِ پیشرفت وسط ، و دایره‌ی «خوانده‌شد/قفل» بالای انتها.
class TopicRowCard extends StatelessWidget {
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
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: decoration,
              child: Row(
                children: [
                  if (imageAsset != null)
                    TopicImage(
                      asset: imageAsset!,
                      size: 58,
                      fallbackIcon: icon,
                      fallbackColor: iconColor,
                    )
                  else
                    Container(
                      width: 58,
                      height: 58,
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: iconBg),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 28, color: iconColor),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                              end: badge != null ? 28 : 0),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (footer != null || dots.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (footer != null) Flexible(child: footer!),
                              if (footer != null && dots.isNotEmpty)
                                const SizedBox(width: 8),
                              for (final d in dots)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  decoration:
                                      BoxDecoration(shape: BoxShape.circle, color: d),
                                ),
                            ],
                          ),
                        ],
                        if (progress != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: Container(
                                    height: 5,
                                    color: c.inkSoft.withOpacity(0.16),
                                    alignment: AlignmentDirectional.centerStart,
                                    child: FractionallySizedBox(
                                      widthFactor: progress!.clamp(0.0, 1.0),
                                      child: Container(color: progressColor),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${fmtCount(context, progressPct)}%',
                                maxLines: 1,
                                style: TextStyle(
                                  color: progressColor,
                                  fontSize: 10.5,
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
          if (badge != null) PositionedDirectional(top: 8, end: 10, child: badge!),
        ],
      ),
    );
  }
}
