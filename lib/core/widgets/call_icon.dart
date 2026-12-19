import 'package:flutter/material.dart';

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
};

/// نامِ تصویرِ متناظرِ یک آیکونِ Material (null = تصویری ندارد).
String? callIconNameFor(IconData ic) => _byIcon[ic];

/// خودِ تصویر (با فال‌بکِ خالی اگر فایل پیدا نشد).
class CallIconImage extends StatelessWidget {
  final String name;
  final double size;
  final double opacity;
  const CallIconImage(this.name, this.size, {super.key, this.opacity = 1});

  @override
  Widget build(BuildContext context) {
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
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: CallIconImage(name, size * 0.84),
    );
  }
}
