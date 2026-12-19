import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';

/// 🎛 کلیدِ آیکون‌های تصویری. false = همه‌ی دکمه‌ها و عنوان‌های تنظیمات/تمرین با
/// آیکون‌های ساده‌ی Material (و ایموجی) نشان داده می‌شوند — شکلِ اولیه.
/// برگرداندنِ تصاویر: فقط همین را true کن (فایل‌های assets/icons/*.webp سر جایشان هستند).
const bool kImageIcons = false;

/// جایگزینِ ساده‌ی هر تصویرِ call_*.webp (نام → آیکونِ Material)
const Map<String, IconData> _plainCall = {
  'speaker': Icons.volume_up,
  'captions': Icons.closed_caption_rounded,
  'keyboard': Icons.keyboard_alt_outlined,
  'hint': Icons.lightbulb_outline_rounded,
  'genre_video_call': Icons.videocam_rounded,
  'genre_chat': Icons.chat_bubble_rounded,
  'translate': Icons.language_rounded,
  'auto_read': Icons.headphones_rounded,
  'end_call': Icons.call_end,
  'mic': Icons.mic,
  'fullscreen': Icons.fullscreen_rounded,
  'swap_roles': Icons.swap_horiz_rounded,
  'prev': Icons.arrow_back_ios_new_rounded,
  'next': Icons.arrow_forward_ios_rounded,
  'speed': Icons.speed,
  'select_delete': Icons.checklist_rounded,
  'clear_chat': Icons.delete_outline,
  'live_ai_chat': Icons.forum_rounded,
  'practice_this': Icons.record_voice_over_rounded,
  'history': Icons.history_rounded,
  'share': Icons.share_outlined,
  'save': Icons.bookmark_border_rounded,
};

/// جایگزینِ ساده‌ی هر تصویرِ set_*.webp
const Map<String, IconData> _plainSet = {
  'ui_language': Icons.language,
  'theme': Icons.palette_outlined,
  'font': Icons.text_fields,
  'spacing': Icons.format_line_spacing,
  'account_status': Icons.verified_user_outlined,
  'logout': Icons.logout,
  'clear_cache': Icons.cleaning_services_outlined,
  'offline_packs': Icons.inventory_2_outlined,
  'offline_words': Icons.menu_book,
  'help': Icons.help_outline,
  'intro': Icons.tips_and_updates_outlined,
};
const Map<String, String> _emojiSet = {
  'calendar': '📅',
  'reminder': '🔔',
  'tts_voice': '🔊',
  'download_voices': '📥',
  'sync_audio': '🎧',
  'bubble_buttons': '🫧',
  'live_translate': '🎙️',
  'yt_subtitles': '▶️',
  'mascot_reset': '↺',
};

/// 🖼 آیکون‌های تصویریِ دکمه‌های ویدیو کال / تمرین (assets/icons/call_*.webp).
/// اگر برای یک آیکونِ Material تصویر تعریف شده باشد، دکمه‌های پنلِ تماس
/// (_circleBtn / _fullBtn) به‌جای آیکونِ ساده همان تصویر را نشان می‌دهند.
const String _dir = 'assets/icons/call_';

String callIconPath(String name) => '$_dir$name.webp';

final Map<IconData, String> _byIcon = {
  Icons.volume_up: 'speaker',
  Icons.volume_off: 'speaker',
  Icons.closed_caption_rounded: 'captions',
  Icons.closed_caption_outlined: 'captions',
  Icons.keyboard_alt_outlined: 'keyboard',
  Icons.lightbulb_outline_rounded: 'hint',
  Icons.videocam_rounded: 'genre_video_call',
  Icons.videocam_outlined: 'genre_video_call',
  Icons.language_rounded: 'translate',
  Icons.headphones_rounded: 'auto_read',
  Icons.call_end: 'end_call',
  Icons.mic: 'mic',
  // ⛶ تمام‌صفحه · ⇄ جابجایی نقش‌ها · ⏮/⏭ قبلی و بعدی
  Icons.fullscreen_rounded: 'fullscreen',
  Icons.fullscreen_exit_rounded: 'fullscreen',
  Icons.swap_horiz_rounded: 'swap_roles',
  Icons.swap_vert_rounded: 'swap_roles',
  Icons.arrow_back_ios_new_rounded: 'prev',
  Icons.skip_previous_rounded: 'prev',
  Icons.arrow_forward_ios_rounded: 'next',
  Icons.skip_next_rounded: 'next',
};

/// نامِ تصویرِ متناظرِ یک آیکونِ Material (null = تصویری ندارد).
String? callIconNameFor(IconData ic) => kImageIcons ? _byIcon[ic] : null;

/// خودِ تصویر (با فال‌بکِ خالی اگر فایل پیدا نشد).
class CallIconImage extends StatelessWidget {
  final String name;
  final double size;
  final double opacity;
  const CallIconImage(this.name, this.size, {super.key, this.opacity = 1});

  @override
  Widget build(BuildContext context) {
    if (!kImageIcons) {
      final ic = _plainCall[name];
      if (ic == null) return const SizedBox.shrink();
      final c = context.appColors;
      final color = (name == 'mic' || name == 'end_call')
          ? Colors.white
          : (name == 'hint' ? c.gold : c.inkSoft);
      final g = Icon(ic, size: size * 0.62, color: color);
      return SizedBox(
        width: size,
        height: size,
        child: Center(
            child: opacity >= 1 ? g : Opacity(opacity: opacity, child: g)),
      );
    }
    final img = Image.asset(
      callIconPath(name),
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * 3).round(),
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
    );
    return opacity >= 1 ? img : Opacity(opacity: opacity, child: img);
  }
}

/// تصویر داخلِ دایره‌ی سفید (برای دکمه‌های رنگی مثلِ «تمرین این مکالمه»).
class CallIconBadge extends StatelessWidget {
  final String name;
  final double size;
  const CallIconBadge(this.name, this.size, {super.key});

  @override
  Widget build(BuildContext context) {
    if (!kImageIcons) {
      return Icon(_plainCall[name] ?? Icons.circle_outlined,
          size: size * 0.75, color: Colors.white);
    }
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: CallIconImage(name, size * 0.84),
    );
  }
}

/// 🖼 آیکون‌های تصویریِ تنظیمات و بخش‌ها (assets/icons/set_*.webp).
class SetIcon extends StatelessWidget {
  final String name;
  final double size;
  const SetIcon(this.name, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    if (!kImageIcons) {
      final c = context.appColors;
      final emoji = _emojiSet[name];
      if (emoji != null) {
        return Text(emoji, style: TextStyle(fontSize: size * 0.55));
      }
      final ic = _plainSet[name];
      if (ic == null) return const SizedBox.shrink();
      final color = name == 'logout'
          ? c.rose
          : (name == 'account_status' || name == 'help' || name == 'intro')
              ? c.gold
              : c.inkSoft;
      return Icon(ic, size: size * 0.6, color: color);
    }
    return Image.asset(
      'assets/icons/set_$name.webp',
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * 3).round(),
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
    );
  }
}
