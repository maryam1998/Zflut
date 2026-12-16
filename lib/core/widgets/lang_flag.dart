import 'dart:math' as math;

import 'package:flutter/material.dart';

/// پرچمِ گردِ هر زبان — با کد کشیده می‌شود (بدون پکیج و بدون فایلِ تصویری).
/// فقط برای نمایشِ کوچک (چیپ‌های انتخابِ زبان) طراحی شده است.
class LangFlag extends StatelessWidget {
  final String code;
  final double size;

  /// رنگ و ضخامتِ حلقه‌ی دورِ پرچم (برای جدا شدنِ پرچم‌های سفید از پس‌زمینه).
  final Color ringColor;
  final double ringWidth;

  const LangFlag({
    super.key,
    required this.code,
    this.size = 22,
    this.ringColor = const Color(0x2E000000),
    this.ringWidth = 0.8,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(size, size),
        painter: _FlagPainter(code, ringColor, ringWidth),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  final Color ringColor;
  final double ringWidth;

  const _FlagPainter(this.code, this.ringColor, this.ringWidth);

  @override
  void paint(Canvas canvas, Size size) {
    // پرچم در جعبه‌ی 60×40 کشیده می‌شود؛ بخشِ دایره‌ایِ وسطِ آن (مرکز 30,20 و شعاع 20) دیده می‌شود.
    canvas.save();
    canvas.scale(size.width / 40);
    canvas.translate(-10, 0);
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: const Offset(30, 20), radius: 20)),
    );
    _Flags.draw(canvas, code);
    canvas.restore();

    if (ringWidth > 0) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        size.width / 2 - ringWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth
          ..color = ringColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) =>
      old.code != code ||
      old.ringColor != ringColor ||
      old.ringWidth != ringWidth;
}

class _Flags {
  _Flags._();

  static void draw(Canvas c, String code) {
    switch (code) {
      case 'en':
        _en(c);
        break;
      case 'es':
        _es(c);
        break;
      case 'de':
        _de(c);
        break;
      case 'fr':
        _fr(c);
        break;
      case 'fa':
        _fa(c);
        break;
      case 'it':
        _it(c);
        break;
      case 'ar':
        _ar(c);
        break;
      case 'tr':
        _tr(c);
        break;
      case 'ru':
        _ru(c);
        break;
      case 'hi':
        _hi(c);
        break;
      case 'zh':
        _zh(c);
        break;
      case 'ja':
        _ja(c);
        break;
      case 'ko':
        _ko(c);
        break;
      case 'ckb':
        _ckb(c);
        break;
      case 'pt':
        _pt(c);
        break;
      case 'da':
        _da(c);
        break;
      default:
        _rect(c, 0, 0, 60, 40, 0xFF8A8F8D);
    }
  }

  // ─── ابزارهای رسم ───
  static void _rect(Canvas c, double x, double y, double w, double h, int col) {
    c.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(col));
  }

  static void _circle(Canvas c, double cx, double cy, double r, int col) {
    c.drawCircle(Offset(cx, cy), r, Paint()..color = Color(col));
  }

  static void _ring(Canvas c, double cx, double cy, double r, int col, double sw) {
    c.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..color = Color(col),
    );
  }

  static void _line(Canvas c, double x1, double y1, double x2, double y2, int col, double sw) {
    c.drawLine(
      Offset(x1, y1),
      Offset(x2, y2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..color = Color(col),
    );
  }

  static void _poly(Canvas c, List<double> pts, int col) {
    final p = Path()..moveTo(pts[0], pts[1]);
    for (var i = 2; i < pts.length; i += 2) {
      p.lineTo(pts[i], pts[i + 1]);
    }
    p.close();
    c.drawPath(p, Paint()..color = Color(col));
  }

  /// نیم‌دایره؛ top=true → نیمه‌ی بالا، وگرنه نیمه‌ی پایین.
  static void _half(Canvas c, double cx, double cy, double r, bool top, int col) {
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final p = Path()..moveTo(cx - r, cy);
    p.arcTo(rect, math.pi, top ? math.pi : -math.pi, false);
    p.close();
    c.drawPath(p, Paint()..color = Color(col));
  }

  // ─── پرچم‌ها ───
  static void _en(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFF012169);
    _line(c, 0, 0, 60, 40, 0xFFFFFFFF, 7);
    _line(c, 60, 0, 0, 40, 0xFFFFFFFF, 7);
    _line(c, 0, 0, 60, 40, 0xFFC8102E, 2.4);
    _line(c, 60, 0, 0, 40, 0xFFC8102E, 2.4);
    _rect(c, 0, 14, 60, 12, 0xFFFFFFFF);
    _rect(c, 24, 0, 12, 40, 0xFFFFFFFF);
    _rect(c, 0, 16.5, 60, 7, 0xFFC8102E);
    _rect(c, 26.5, 0, 7, 40, 0xFFC8102E);
  }

  static void _es(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFAA151B);
    _rect(c, 0, 10, 60, 20, 0xFFF1BF00);
  }

  static void _de(Canvas c) {
    _rect(c, 0, 0.0, 60, 13.383, 0xFF000000);
    _rect(c, 0, 13.333, 60, 13.383, 0xFFDD0000);
    _rect(c, 0, 26.667, 60, 13.383, 0xFFFFCE00);
  }

  static void _fr(Canvas c) {
    _rect(c, 0.0, 0, 20.05, 40, 0xFF0055A4);
    _rect(c, 20.0, 0, 20.05, 40, 0xFFFFFFFF);
    _rect(c, 40.0, 0, 20.05, 40, 0xFFEF4135);
  }

  static void _fa(Canvas c) {
    _rect(c, 0, 0.0, 60, 13.383, 0xFF239F40);
    _rect(c, 0, 13.333, 60, 13.383, 0xFFFFFFFF);
    _rect(c, 0, 26.667, 60, 13.383, 0xFFDA0000);
    _circle(c, 30, 20, 3.4, 0xFFDA0000);
    _ring(c, 30, 20, 3.4, 0xFFFFFFFF, 0.7);
  }

  static void _it(Canvas c) {
    _rect(c, 0.0, 0, 20.05, 40, 0xFF009246);
    _rect(c, 20.0, 0, 20.05, 40, 0xFFFFFFFF);
    _rect(c, 40.0, 0, 20.05, 40, 0xFFCE2B37);
  }

  static void _ar(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFF006C35);
    _rect(c, 19, 14, 22, 2.2, 0xFFFFFFFF);
    _rect(c, 23, 18.5, 14, 2, 0xFFFFFFFF);
    _rect(c, 17, 26, 26, 1.8, 0xFFFFFFFF);
    _rect(c, 17, 24.4, 5, 1.6, 0xFFFFFFFF);
  }

  static void _tr(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFE30A17);
    _circle(c, 26, 20, 9.5, 0xFFFFFFFF);
    _circle(c, 28.8, 20, 7.6, 0xFFE30A17);
    _poly(c, const [37.0, 15.4, 38.08, 18.51, 41.37, 18.58, 38.75, 20.57, 39.7, 23.72, 37.0, 21.84, 34.3, 23.72, 35.25, 20.57, 32.63, 18.58, 35.92, 18.51], 0xFFFFFFFF);
  }

  static void _ru(Canvas c) {
    _rect(c, 0, 0.0, 60, 13.383, 0xFFFFFFFF);
    _rect(c, 0, 13.333, 60, 13.383, 0xFF0039A6);
    _rect(c, 0, 26.667, 60, 13.383, 0xFFD52B1E);
  }

  static void _hi(Canvas c) {
    _rect(c, 0, 0.0, 60, 13.383, 0xFFFF9933);
    _rect(c, 0, 13.333, 60, 13.383, 0xFFFFFFFF);
    _rect(c, 0, 26.667, 60, 13.383, 0xFF138808);
    _ring(c, 30, 20, 5.2, 0xFF000080, 0.7);
    _line(c, 31.2, 20.0, 35.0, 20.0, 0xFF000080, 0.5);
    _line(c, 31.04, 20.6, 34.33, 22.5, 0xFF000080, 0.5);
    _line(c, 30.6, 21.04, 32.5, 24.33, 0xFF000080, 0.5);
    _line(c, 30.0, 21.2, 30.0, 25.0, 0xFF000080, 0.5);
    _line(c, 29.4, 21.04, 27.5, 24.33, 0xFF000080, 0.5);
    _line(c, 28.96, 20.6, 25.67, 22.5, 0xFF000080, 0.5);
    _line(c, 28.8, 20.0, 25.0, 20.0, 0xFF000080, 0.5);
    _line(c, 28.96, 19.4, 25.67, 17.5, 0xFF000080, 0.5);
    _line(c, 29.4, 18.96, 27.5, 15.67, 0xFF000080, 0.5);
    _line(c, 30.0, 18.8, 30.0, 15.0, 0xFF000080, 0.5);
    _line(c, 30.6, 18.96, 32.5, 15.67, 0xFF000080, 0.5);
    _line(c, 31.04, 19.4, 34.33, 17.5, 0xFF000080, 0.5);
  }

  static void _zh(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFDE2910);
    _poly(c, const [23.0, 8.0, 24.8, 13.53, 30.61, 13.53, 25.91, 16.94, 27.7, 22.47, 23.0, 19.06, 18.3, 22.47, 20.09, 16.94, 15.39, 13.53, 21.2, 13.53], 0xFFFFDE00);
    _poly(c, const [36.0, 4.6, 36.54, 6.26, 38.28, 6.26, 36.87, 7.28, 37.41, 8.94, 36.0, 7.92, 34.59, 8.94, 35.13, 7.28, 33.72, 6.26, 35.46, 6.26], 0xFFFFDE00);
    _poly(c, const [40.0, 10.1, 40.54, 11.76, 42.28, 11.76, 40.87, 12.78, 41.41, 14.44, 40.0, 13.42, 38.59, 14.44, 39.13, 12.78, 37.72, 11.76, 39.46, 11.76], 0xFFFFDE00);
    _poly(c, const [40.0, 17.1, 40.54, 18.76, 42.28, 18.76, 40.87, 19.78, 41.41, 21.44, 40.0, 20.42, 38.59, 21.44, 39.13, 19.78, 37.72, 18.76, 39.46, 18.76], 0xFFFFDE00);
    _poly(c, const [36.0, 22.6, 36.54, 24.26, 38.28, 24.26, 36.87, 25.28, 37.41, 26.94, 36.0, 25.92, 34.59, 26.94, 35.13, 25.28, 33.72, 24.26, 35.46, 24.26], 0xFFFFDE00);
  }

  static void _ja(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFFFFFFF);
    _circle(c, 30, 20, 12, 0xFFBC002D);
  }

  static void _ko(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFFFFFFF);
    _half(c, 30, 20, 10, true, 0xFFCD2E3A);
    _half(c, 30, 20, 10, false, 0xFF0047A0);
    _circle(c, 25, 20, 5, 0xFFCD2E3A);
    _circle(c, 35, 20, 5, 0xFF0047A0);
  }

  static void _ckb(Canvas c) {
    _rect(c, 0, 0.0, 60, 13.383, 0xFFED1C24);
    _rect(c, 0, 13.333, 60, 13.383, 0xFFFFFFFF);
    _rect(c, 0, 26.667, 60, 13.383, 0xFF278E43);
    _circle(c, 30, 20, 5.6, 0xFFFEBD11);
    _line(c, 30.0, 14.6, 30.0, 11.4, 0xFFFEBD11, 1.1);
    _line(c, 31.59, 14.84, 32.53, 11.78, 0xFFFEBD11, 1.1);
    _line(c, 33.04, 15.54, 34.84, 12.89, 0xFFFEBD11, 1.1);
    _line(c, 34.22, 16.63, 36.72, 14.64, 0xFFFEBD11, 1.1);
    _line(c, 35.03, 18.03, 38.01, 16.86, 0xFFFEBD11, 1.1);
    _line(c, 35.38, 19.6, 38.58, 19.36, 0xFFFEBD11, 1.1);
    _line(c, 35.26, 21.2, 38.38, 21.91, 0xFFFEBD11, 1.1);
    _line(c, 34.68, 22.7, 37.45, 24.3, 0xFFFEBD11, 1.1);
    _line(c, 33.67, 23.96, 35.85, 26.3, 0xFFFEBD11, 1.1);
    _line(c, 32.34, 24.87, 33.73, 27.75, 0xFFFEBD11, 1.1);
    _line(c, 30.8, 25.34, 31.28, 28.5, 0xFFFEBD11, 1.1);
    _line(c, 29.2, 25.34, 28.72, 28.5, 0xFFFEBD11, 1.1);
    _line(c, 27.66, 24.87, 26.27, 27.75, 0xFFFEBD11, 1.1);
    _line(c, 26.33, 23.96, 24.15, 26.3, 0xFFFEBD11, 1.1);
    _line(c, 25.32, 22.7, 22.55, 24.3, 0xFFFEBD11, 1.1);
    _line(c, 24.74, 21.2, 21.62, 21.91, 0xFFFEBD11, 1.1);
    _line(c, 24.62, 19.6, 21.42, 19.36, 0xFFFEBD11, 1.1);
    _line(c, 24.97, 18.03, 21.99, 16.86, 0xFFFEBD11, 1.1);
    _line(c, 25.78, 16.63, 23.28, 14.64, 0xFFFEBD11, 1.1);
    _line(c, 26.96, 15.54, 25.16, 12.89, 0xFFFEBD11, 1.1);
    _line(c, 28.41, 14.84, 27.47, 11.78, 0xFFFEBD11, 1.1);
  }

  static void _pt(Canvas c) {
    _rect(c, 0, 0, 24, 40, 0xFF006600);
    _rect(c, 24, 0, 36, 40, 0xFFFF0000);
    _circle(c, 24, 20, 6.2, 0xFFFFE000);
    _rect(c, 21, 16.6, 6, 6.6, 0xFFFF0000);
    _rect(c, 22.6, 18.2, 2.8, 3.4, 0xFFFFFFFF);
  }

  static void _da(Canvas c) {
    _rect(c, 0, 0, 60, 40, 0xFFC8102E);
    _rect(c, 0, 17, 60, 6, 0xFFFFFFFF);
    _rect(c, 17, 0, 6, 40, 0xFFFFFFFF);
  }
}
