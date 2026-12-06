import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
// دو حالتِ نمایش:
//   ۱) هرم (Pyramid): ۴ نسخه (بالا/پایین/چپ/راست) برای ۴ طلقِ هرمی.
//   ۲) استوانه (Cylinder): چند نسخه (۳ تا ۱۲) دورِ یک دایره؛ برای طلقِ استوانه‌ای.
//
// کنترل‌ها: ✕ (گوشه‌ی بالا-چپ) خروج، ⚙ (گوشه‌ی بالا-راست) تنظیمات، دکمه‌ی کنارِ ⚙ = تعویضِ سریعِ حالت.
// دو بار لمسِ گوشه‌ی پایین-چپ هم خارج می‌شود.
// ═══════════════════════════════════════════════════════════════════
enum HologramMode { pyramid, cylinder }

class HologramPage extends StatefulWidget {
  /// هر بار یک نمونه‌ی تازه از چهره‌ی شخصیت می‌سازد (همان ویجتِ پنلِ تماس).
  final Widget Function() faceBuilder;

  /// false شد (تماس تمام شد/پنل بسته شد) → صفحه خودش بسته می‌شود.
  final bool Function() isAlive;

  /// قطع/وصلِ صدا (همان دکمه‌ی صدای پنل)
  final VoidCallback onToggleMute;
  final bool Function() isMuted;

  final bool fa;

  /// زیرنویسِ زنده‌ی تماس (متنِ جمله‌ی فعلی + ترجمه). null = بدونِ زیرنویس.
  final Widget Function()? subtitleBuilder;

  const HologramPage({
    super.key,
    required this.faceBuilder,
    required this.isAlive,
    required this.onToggleMute,
    required this.isMuted,
    required this.fa,
    this.subtitleBuilder,
  });

  @override
  State<HologramPage> createState() => _HologramPageState();
}

class _HologramPageState extends State<HologramPage> {
  double _size = 1.0; // ۰٫۴ … ۱٫۰ (اندازه‌ی کلِ چیدمان)
  double _gap = 0.28; // فاصله‌ی وسط (جای هرم) نسبت به ضلعِ کوتاهِ صفحه
  bool _tint = true; // رنگِ آبی-سفیدِ هولوگرافیک
  double _cut = 0.5; // سطحِ سیاه: پس‌زمینه‌ی تیره‌ی عکس تا این حد → سیاهِ مطلق
  double _edge = 0.8; // شعاعِ برشِ لبه (۱ = تمامِ کادر)
  bool _panel = false;
  bool _subs = true; // زیرنویسِ زنده
  HologramMode _mode = HologramMode.pyramid;
  int _count = 8; // تعدادِ نسخه‌ها در حالتِ استوانه (۳ … ۱۲)
  Timer? _alive;

  static const String _kMode = 'holo_mode';
  static const String _kCount = 'holo_count';

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final m = sp.getString(_kMode);
      final c = sp.getInt(_kCount);
      if (!mounted) return;
      setState(() {
        if (m == 'cylinder') _mode = HologramMode.cylinder;
        if (c != null) _count = c.clamp(3, 12);
      });
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
          _kMode, _mode == HologramMode.cylinder ? 'cylinder' : 'pyramid');
      await sp.setInt(_kCount, _count);
    } catch (_) {}
  }

  void _setMode(HologramMode m) {
    setState(() => _mode = m);
    _savePrefs();
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadPrefs();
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

  // رنگِ آبی-سفیدِ هولوگرافیک (ضریبِ R/G/B) + «سطحِ سیاه»:
  // هرچه روشنایی زیرِ _cut باشد دقیقاً 000000 می‌شود (پس‌زمینه‌ی تیره‌ی عکس محو می‌شود)،
  // و بالاتر از آن کشیده می‌شود تا چهره روشن بماند.
  List<double> _matrix() {
    final k = 1.0 / (1.0 - _cut);
    final o = -_cut * k * 255.0;
    if (_tint) {
      const tr = 0.55, tg = 0.92, tb = 1.0;
      List<double> row(double t) =>
          [0.299 * t * k, 0.587 * t * k, 0.114 * t * k, 0, t * o];
      return <double>[...row(tr), ...row(tg), ...row(tb), 0, 0, 0, 1, 0];
    }
    return <double>[
      k, 0, 0, 0, o, //
      0, k, 0, 0, o,
      0, 0, k, 0, o,
      0, 0, 0, 1, 0,
    ];
  }

  Widget _copy(double s, int quarterTurns, {double? angle}) {
    Widget f = SizedBox(width: s, height: s, child: widget.faceBuilder());
    // لبه‌ها نرم محو می‌شوند تا پس‌زمینه‌ی عکس با سیاهیِ صفحه یکی شود
    f = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => RadialGradient(
        colors: const [Colors.white, Colors.white, Color(0x00FFFFFF)],
        stops: [0.0, _edge * 0.82, _edge],
      ).createShader(r),
      child: f,
    );
    f = ColorFiltered(colorFilter: ColorFilter.matrix(_matrix()), child: f);
    return RepaintBoundary(
      child: angle != null
          ? Transform.rotate(angle: angle, child: f)
          : RotatedBox(quarterTurns: quarterTurns, child: f),
    );
  }

  // حالتِ استوانه: n نسخه دورِ دایره؛ پای هر نسخه به سمتِ مرکز (فقط چرخش، بدونِ آینه)
  List<Widget> _cylinderCopies(double w, double h, double m) {
    final n = _count;
    final g = m * _gap / 2; // شعاعِ فضای خالیِ وسط (جای استوانه)
    final sinA = math.sin(math.pi / n);
    // ضلعِ هر نسخه: هم داخلِ کادر بماند، هم نسخه‌های کناری زیادی روی هم نیفتند
    final sFit = m / 2 - g;
    final sChord = (2 * 1.1 * g * sinA) / (1 - 1.1 * sinA);
    final s = math.max(24.0, math.min(sFit, sChord));
    final d = g + s / 2; // فاصله‌ی مرکزِ هر نسخه تا مرکزِ صفحه
    final cx = w / 2, cy = h / 2;
    return List<Widget>.generate(n, (i) {
      final a = 2 * math.pi * i / n; // i=0 بالا، ساعت‌گرد
      return Positioned(
        left: cx + d * math.sin(a) - s / 2,
        top: cy - d * math.cos(a) - s / 2,
        child: _copy(s, 0, angle: a),
      );
    });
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
            if (_mode == HologramMode.cylinder)
              ..._cylinderCopies(w, h, m)
            else ...[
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
            ],
            // 💬 زیرنویسِ زنده (پایینِ صفحه، بیرون از ناحیه‌ی هولوگرام)
            if (widget.subtitleBuilder != null && _subs && !_panel)
              Positioned(
                left: 16,
                right: 16,
                bottom: mq.padding.bottom + 14,
                child: IgnorePointer(
                  child: _LiveSubtitle(builder: widget.subtitleBuilder!),
                ),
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
              right: 56,
              top: mq.padding.top + 8,
              child: _btn(
                  _mode == HologramMode.pyramid
                      ? Icons.change_history_rounded
                      : Icons.circle_outlined,
                  () => _setMode(_mode == HologramMode.pyramid
                      ? HologramMode.cylinder
                      : HologramMode.pyramid)),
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
    Widget modeChip(String label, IconData ic, HologramMode m) {
      final on = _mode == m;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setMode(m),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: on ? const Color(0x3300B7FF) : const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: on ? const Color(0xFF4FC3F7) : Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ic, size: 16, color: on ? Colors.white : Colors.white54),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: on ? Colors.white : Colors.white60,
                        fontSize: 12.5)),
              ),
            ],
          ),
        ),
      );
    }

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
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: modeChip(fa ? 'هرم (۴ تصویر)' : 'Pyramid (4)',
                        Icons.change_history_rounded, HologramMode.pyramid),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: modeChip(fa ? 'استوانه (دایره‌ای)' : 'Cylinder',
                        Icons.circle_outlined, HologramMode.cylinder),
                  ),
                ],
              ),
            ),
            row(fa ? 'اندازه' : 'Size', _size, 0.4, 1.0, (x) => _size = x),
            row(
                _mode == HologramMode.pyramid
                    ? (fa ? 'جای هرم' : 'Pyramid gap')
                    : (fa ? 'جای استوانه' : 'Cylinder gap'),
                _gap,
                0.1,
                0.6,
                (x) => _gap = x),
            row(fa ? 'سیاهیِ پس‌زمینه' : 'Black level', _cut, 0.0, 0.85,
                (x) => _cut = x),
            row(fa ? 'برشِ لبه' : 'Edge crop', _edge, 0.5, 1.0,
                (x) => _edge = x),
            if (_mode == HologramMode.cylinder)
              Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                        (fa ? 'تعداد تصویر: ' : 'Copies: ') + '$_count',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12.5)),
                  ),
                  Expanded(
                    child: Slider(
                      value: _count.toDouble(),
                      min: 3,
                      max: 12,
                      divisions: 9,
                      onChanged: (x) => setState(() => _count = x.round()),
                      onChangeEnd: (_) => _savePrefs(),
                    ),
                  ),
                ],
              ),
            if (widget.subtitleBuilder != null)
              Row(
                children: [
                  Switch(
                    value: _subs,
                    onChanged: (x) => setState(() => _subs = x),
                  ),
                  Text(fa ? 'زیرنویس' : 'Subtitles',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5)),
                ],
              ),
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

/// زیرنویسِ زنده: فقط خودش هر ~۲۵۰ms دوباره ساخته می‌شود (نسخه‌های چهره دوباره‌سازی نمی‌شوند).
class _LiveSubtitle extends StatefulWidget {
  final Widget Function() builder;
  const _LiveSubtitle({required this.builder});

  @override
  State<_LiveSubtitle> createState() => _LiveSubtitleState();
}

class _LiveSubtitleState extends State<_LiveSubtitle> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder();
}
