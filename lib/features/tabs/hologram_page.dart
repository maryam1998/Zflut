import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════════════
// 🔮 حالتِ هولوگرام (هرمِ شیشه‌ای / Pepper's ghost)
//
// موبایل را رو به بالا روی میز بگذار، یک هرمِ پلاستیکیِ شفاف (سرِ باریکش پایین) را وسطِ صفحه
// بگذار و اتاق را تاریک کن؛ شخصیت وسطِ هرم شناور دیده می‌شود.
//
// چهار نسخه‌ی هم‌زمانِ شخصیت دورِ مرکز چیده می‌شود؛ پاهای هر نسخه به سمتِ مرکز است
// (فقط چرخش، بدونِ آینه). پس‌زمینه سیاهِ خالص است (روی OLED نامرئی می‌شود).
// صدا/لب/انیمیشن همان پنلِ تماس است؛ این صفحه فقط چهار بار آن را نشان می‌دهد.
//
// کنترل‌ها: ✕ (گوشه‌ی بالا-چپ) خروج، ⚙ (گوشه‌ی بالا-راست) تنظیمات. دو بار لمسِ گوشه‌ها هم خارج می‌شود.
// ═══════════════════════════════════════════════════════════════════
class HologramPage extends StatefulWidget {
  /// هر بار یک نمونه‌ی تازه از چهره‌ی شخصیت می‌سازد (همان ویجتِ پنلِ تماس).
  final Widget Function() faceBuilder;

  /// false شد (تماس تمام شد/پنل بسته شد) → صفحه خودش بسته می‌شود.
  final bool Function() isAlive;

  /// قطع/وصلِ صدا (همان دکمه‌ی صدای پنل)
  final VoidCallback onToggleMute;
  final bool Function() isMuted;

  final bool fa;

  const HologramPage({
    super.key,
    required this.faceBuilder,
    required this.isAlive,
    required this.onToggleMute,
    required this.isMuted,
    required this.fa,
  });

  @override
  State<HologramPage> createState() => _HologramPageState();
}

class _HologramPageState extends State<HologramPage> {
  double _size = 1.0; // ۰٫۴ … ۱٫۰ (اندازه‌ی کلِ چیدمان)
  double _gap = 0.28; // فاصله‌ی وسط (جای هرم) نسبت به ضلعِ کوتاهِ صفحه
  bool _tint = true; // رنگِ آبی-سفیدِ هولوگرافیک
  bool _panel = false;
  Timer? _alive;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _alive = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      if (!widget.isAlive()) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _alive?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  static const List<double> _gray = <double>[
    // خاکستری ← آبیِ روشن (R×0.55، G×0.92، B×1.0)
    0.164, 0.323, 0.063, 0, 0,
    0.275, 0.540, 0.105, 0, 0,
    0.299, 0.587, 0.114, 0, 0,
    0, 0, 0, 1, 0,
  ];

  Widget _copy(double s, int quarterTurns) {
    Widget f = SizedBox(width: s, height: s, child: widget.faceBuilder());
    // لبه‌ها نرم محو می‌شوند تا پس‌زمینه‌ی عکس با سیاهیِ صفحه یکی شود
    f = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const RadialGradient(
        colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
        stops: [0.0, 0.58, 0.98],
      ).createShader(r),
      child: f,
    );
    if (_tint) {
      f = ColorFiltered(colorFilter: const ColorFilter.matrix(_gray), child: f);
    }
    return RepaintBoundary(
      child: RotatedBox(quarterTurns: quarterTurns, child: f),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fa = widget.fa;
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final m = (w < h ? w : h) * _size;
        final gap = m * _gap;
        final s = (m - gap) / 2; // ضلعِ هر نسخه
        final cx = w / 2, cy = h / 2;
        return Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
            // بالا: سر بالا، پا به مرکز
            Positioned(
              left: cx - s / 2,
              top: cy - gap / 2 - s,
              child: _copy(s, 0),
            ),
            // پایین: ۱۸۰°
            Positioned(
              left: cx - s / 2,
              top: cy + gap / 2,
              child: _copy(s, 2),
            ),
            // چپ: پا به سمتِ راست (مرکز)
            Positioned(
              left: cx - gap / 2 - s,
              top: cy - s / 2,
              child: _copy(s, 3),
            ),
            // راست: پا به سمتِ چپ (مرکز)
            Positioned(
              left: cx + gap / 2,
              top: cy - s / 2,
              child: _copy(s, 1),
            ),
            // لمسِ دوباره‌ی گوشه‌ی پایین-چپ = خروج (وقتی دستت به دکمه‌ها نمی‌رسد)
            Positioned(
              left: 0,
              bottom: 0,
              width: 90,
              height: 90,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            // ✕ و ⚙
            Positioned(
              left: 8,
              top: mq.padding.top + 8,
              child: _btn(Icons.close_rounded, () => Navigator.of(context).pop()),
            ),
            Positioned(
              right: 8,
              top: mq.padding.top + 8,
              child: _btn(Icons.tune_rounded,
                  () => setState(() => _panel = !_panel)),
            ),
            if (_panel)
              Positioned(
                left: 12,
                right: 12,
                bottom: mq.padding.bottom + 12,
                child: _settings(fa),
              ),
          ],
        );
      }),
    );
  }

  Widget _btn(IconData ic, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
              color: Color(0x33FFFFFF), shape: BoxShape.circle),
          child: Icon(ic, color: Colors.white70, size: 22),
        ),
      );

  Widget _settings(bool fa) {
    Widget row(String label, double v, double min, double max,
            ValueChanged<double> on) =>
        Row(
          children: [
            SizedBox(
              width: 92,
              child: Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ),
            Expanded(
              child: Slider(
                value: v.clamp(min, max),
                min: min,
                max: max,
                onChanged: (x) => setState(() => on(x)),
              ),
            ),
          ],
        );
    return Directionality(
      textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        decoration: BoxDecoration(
          color: const Color(0xE6101010),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(fa ? 'اندازه' : 'Size', _size, 0.4, 1.0, (x) => _size = x),
            row(fa ? 'جای هرم' : 'Pyramid gap', _gap, 0.1, 0.6,
                (x) => _gap = x),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Switch(
                        value: _tint,
                        onChanged: (x) => setState(() => _tint = x),
                      ),
                      Text(fa ? 'رنگِ هولوگرام' : 'Hologram tint',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12.5)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    widget.onToggleMute();
                    setState(() {});
                  },
                  child: Icon(
                    widget.isMuted() ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
