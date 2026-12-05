import 'package:flutter/material.dart';

import '../../core/theme/app_theme_colors.dart';

/// یک خانه‌ی جدول.
class ATCell {
  final String text;
  final bool ltr; // متنِ لاتین/چینی همیشه چپ‌به‌راست
  final double size;
  final bool bold;
  final Color? color;
  final String sub; // خطِ کوچکِ زیرِ متن (اختیاری)
  final bool speaker; // آیکنِ بلندگو کنارِ متن
  final VoidCallback? onTap;

  /// ویجتِ دلخواه به‌جای متن (مثلاً متنِ ترجمه‌شونده یا چند مثال زیرِ هم)
  final Widget? widget;
  const ATCell(
    this.text, {
    this.ltr = false,
    this.size = 13,
    this.bold = false,
    this.color,
    this.sub = '',
    this.speaker = false,
    this.onTap,
    this.widget,
  });
}

/// جدولِ واقعی با خط‌های جداکننده. اگر عرضِ صفحه کم باشد، به‌صورت افقی اسکرول می‌شود.
/// [flex] نسبتِ عرضِ ستون‌هاست و [minWidth] کمترین عرضِ کلِ جدول.
class AlphaTable extends StatelessWidget {
  final List<String> headers;
  final List<List<ATCell>> rows;
  final List<double> flex;
  final double minWidth;
  const AlphaTable({
    super.key,
    required this.headers,
    required this.rows,
    required this.flex,
    this.minWidth = 480,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    Widget pad(Widget w) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: w);

    Widget cell(ATCell x) {
      Widget text = x.widget ??
          Text(x.text,
              style: TextStyle(
                  color: x.color ?? c.ink,
                  fontSize: x.size,
                  height: 1.6,
                  fontWeight: x.bold ? FontWeight.w800 : FontWeight.w500));
      if (x.ltr && x.widget == null) {
        text = Directionality(textDirection: TextDirection.ltr, child: text);
      }
      Widget body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (x.speaker)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.volume_up_rounded, color: c.teal, size: 16),
              const SizedBox(width: 4),
              Flexible(child: text),
            ])
          else
            text,
          if (x.sub.isNotEmpty)
            Text(x.sub, style: TextStyle(color: c.inkSoft, fontSize: 11)),
        ],
      );
      if (x.onTap != null) {
        body = InkWell(onTap: x.onTap, child: body);
      }
      return pad(body);
    }

    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth.isFinite
          ? (box.maxWidth > minWidth ? box.maxWidth : minWidth)
          : minWidth;
      final table = Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(color: c.cardBorder, width: 1),
        columnWidths: {
          for (var i = 0; i < flex.length; i++) i: FlexColumnWidth(flex[i]),
        },
        children: [
          TableRow(
            decoration: BoxDecoration(color: c.gold.withOpacity(0.14)),
            children: [
              for (final h in headers)
                pad(Text(h,
                    style: TextStyle(
                        color: c.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800))),
            ],
          ),
          for (final r in rows) TableRow(children: [for (final x in r) cell(x)]),
        ],
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: w, child: table),
        ),
      );
    });
  }
}
