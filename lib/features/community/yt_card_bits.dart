// 🎬 تکه‌های مشترکِ کارتِ ویدیوهای اشتراکی: تصویرِ بندانگشتی + بازدید/لایکِ خودِ یوتیوب.
// + کلیدهای نمایش (فعلاً خاموش؛ کدها حذف نشده‌اند و با true کردن برمی‌گردند).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme_colors.dart';
import '../../core/utils/link_preview.dart' show LinkThumb, youtubeIdOf;
import '../../core/utils/youtube_stats.dart';

/// شمارنده‌های «ذخیره» و «بازدیدِ» کاربرانِ داخلِ برنامه روی کارت‌ها (فعلاً مخفی).
const bool kShowCommunityCounters = false;

/// چیپِ مرتب‌سازیِ «بیشترین ذخیره» (فعلاً مخفی؛ بعد از زیاد شدنِ کاربران true شود).
const bool kShowSavedSort = false;

/// آیا این کارت ویدیوی یوتیوبِ قابلِ نمایش با تصویر و آمار است؟
bool isYtCardUrl(String url) => url.isNotEmpty && youtubeIdOf(url) != null;

/// 👁 بازدید و 👍 لایکِ یوتیوب (افقی). اگر آمار نبود چیزی نشان نمی‌دهد.
class YtStatsLine extends ConsumerWidget {
  final String url;
  final double size;
  const YtStatsLine({super.key, required this.url, this.size = 12});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    // ⚡ اول آمارِ آماده‌ی Worker (فوری)؛ وگرنه راهِ قدیمی (شبکه/کشِ محلی)
    final st = peekYoutubeStats(url) ?? ref.watch(youtubeStatsProvider(url)).valueOrNull;
    if (st == null || st.isEmpty) return const SizedBox.shrink();
    Widget stat(IconData i, int? n) => n == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr,
              children: [
                Icon(i, size: size + 2, color: c.inkSoft),
                const SizedBox(width: 3),
                Text(compactCount(n),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: c.inkSoft, fontSize: size)),
              ],
            ),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        stat(Icons.visibility_outlined, st.views),
        stat(Icons.thumb_up_off_alt_outlined, st.likes),
      ],
    );
  }
}

/// تصویرِ بندانگشتیِ ویدیو.
Widget ytThumb(AppThemeColorsExt c, String url,
        {double width = 120, double height = 68}) =>
    LinkThumb(
      url: url,
      icon: Icons.play_circle_outline,
      color: c.gold,
      width: width,
      height: height,
      showPlay: true,
    );
