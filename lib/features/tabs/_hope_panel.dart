import '../../core/text/bidi.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/roman_line.dart'
    show RomanSpeakRow, romanSegments, romanLangFor;
import '../../core/widgets/selection_card.dart' show SelectableSyncText, SelectableRun;
import '../shell/widgets/shell_header.dart';
import '../../core/widgets/call_icon.dart';

/// اسکلتِ مشترکِ تب‌های «هم‌شکل Hope» (گرامر، تمرین مکالمه، داستان‌ساز،
/// لغات ذخیره‌شده): هدرِ شل داخلِ اسکرول، بعد عنوان + توضیح، بعد محتوا با
/// فاصله‌ی ۱۶ (معادل `flex flex-col gap-4` در Hope).
/// جهتِ محتوا بر اساسِ زبانِ رابط: فارسی/عربی → راست‌به‌چپ، بقیه → چپ‌به‌راست.
/// (خودِ اپ همیشه RTL می‌ماند؛ این فقط برای پنل‌هایی است که می‌خواهند متنِ
/// انگلیسی/اروپایی را چپ‌به‌راست نشان بدهند.)
TextDirection uiContentDirection(BuildContext context) {
  final code = Localizations.localeOf(context).languageCode;
  return (code == 'fa' || code == 'ar') ? TextDirection.rtl : TextDirection.ltr;
}

class HopePanel extends StatelessWidget {
  /// عنوانِ بزرگ (۱۸، ضخیم). اگر null باشد عنوان نشان داده نمی‌شود.
  final String? title;

  /// توضیحِ زیرِ عنوان (۱۳، رنگِ inkSoft).
  final String? intro;

  /// اندازه‌ی عنوان — گرامر/مکالمه/لغات ۱۸، داستان‌ساز ۱۶.
  final double titleSize;

  final List<Widget> children;

  /// اگر داده شود، محتوای پنل (نه هدرِ بالای صفحه) با این جهت چیده می‌شود.
  final TextDirection? contentDirection;

  const HopePanel({
    super.key,
    this.title,
    this.intro,
    this.titleSize = 18,
    required this.children,
    this.contentDirection,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final body = <Widget>[
      if (title != null || intro != null)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Text(
                title!,
                style: TextStyle(
                  color: c.ink,
                  fontSize: titleSize,
                  fontWeight: titleSize >= 18 ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            if (title != null && intro != null) const SizedBox(height: 4),
            if (intro != null)
              Text(
                intro!,
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7),
              ),
          ],
        ),
      for (final w in children) w,
    ];

    return Container(
      color: c.paper,
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: ShellHeader()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                for (var i = 0; i < body.length; i++) ...[
                  if (i > 0) const SizedBox(height: 16),
                  contentDirection == null
                      ? body[i]
                      : Directionality(
                          textDirection: contentDirection!,
                          child: body[i]),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// کارتِ سفیدِ Hope: حاشیه‌ی cardBorder، شعاع ۱۶، پدینگ ۱۶.
class HopeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? background;
  final double radius;

  const HopeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.background,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? c.surface,
        border: Border.all(color: borderColor ?? c.cardBorder, width: 1),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}

/// متنِ حالتِ خالی — دقیقاً مثل Hope: یک پاراگرافِ ساده‌ی ۱۳px با رنگِ inkSoft.
class HopeEmptyText extends StatelessWidget {
  final String text;
  const HopeEmptyText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Text(
      text,
      style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7),
    );
  }
}

/// چیپِ انتخابیِ گِرد (زبان / سطح / نوع محتوا / طول).
class HopeChoiceChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeBorder;
  final Color activeFill;
  final Color activeText;
  final Color? inactiveFill;
  final Color? inactiveBorder;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final VoidCallback onTap;

  const HopeChoiceChip({
    super.key,
    required this.label,
    required this.active,
    required this.activeBorder,
    required this.activeFill,
    required this.activeText,
    required this.onTap,
    this.inactiveFill,
    this.inactiveBorder,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        // حالتِ فعال دقیقاً مثلِ تبِ فعالِ Story (بالای صفحه): داخلِ چیپ طلایی
        // + متنِ تیره‌ی هدر — رنگ‌های activeFill/Text نادیده‌اند.
        decoration: BoxDecoration(
          color: active ? c.gold : (inactiveFill ?? c.surface),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? c.gold : (inactiveBorder ?? c.cardBorder),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? c.headerTo : c.ink,
            fontSize: fontSize,
            fontWeight: active ? FontWeight.w800 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// دکمه‌ی متنیِ کوچک با آیکون (مثل «انتخاب / حذف»، «پاک کردن گفتگو»).
class HopeTextAction extends StatelessWidget {
  final IconData? icon;
  final String? img; // تصویرِ call_<img>.webp؛ اگر باشد به‌جای آیکون
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double fontSize;

  const HopeTextAction({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
    this.img,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (img != null) ...[
              CallIconImage(img!, 22),
              const SizedBox(width: 4),
            ] else if (icon != null) ...[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// جهتِ خودکار (مثل dir="auto" در وب): اولین حرفِ قوی تعیین می‌کند.
TextDirection autoDir(String s) => textDir(s);

/// آیا متن عمدتاً با حروفِ فارسی/عربی نوشته شده؟
bool isMostlyArabicScript(String s) {
  var arabic = 0;
  var latin = 0;
  for (final r in s.runes) {
    if (r >= 0x0600 && r <= 0x06FF) {
      arabic++;
    } else if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A)) {
      latin++;
    }
  }
  return arabic > 0 && arabic >= latin;
}

/// مارک‌داونِ سبک (معادلِ MiniMarkdown وب): **bold**، *italic*، `code`،
/// عنوان (#)، لیست (- / *)، خط‌جداکننده (---).
class MiniMarkdown extends StatelessWidget {
  final String text;
  final double fontSize;

  /// اگر بدهید (زبانِ پیش‌فرضِ متن)، لمسِ لغت یا انتخابِ محدوده کادرِ پاپ‌آپِ مشترک را باز می‌کند
  /// و زبانِ هر انتخاب از روی خودِ متن تشخیص داده می‌شود.
  final String? code;

  const MiniMarkdown({super.key, required this.text, this.fontSize = 13, this.code});

  List<InlineSpan> _inline(String s, Color codeBg) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*|`(.+?)`');
    var last = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > last) spans.add(TextSpan(text: s.substring(last, m.start)));
      if (m.group(1) != null) {
        spans.add(TextSpan(
          text: m.group(1),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(
          text: m.group(2),
          style: const TextStyle(fontStyle: FontStyle.italic),
        ));
      } else {
        // **bold** داخلِ `code`: ستاره‌ها نمایش داده نشوند
        final parts = m.group(3)!.split('**');
        final paired = parts.length.isOdd;
        for (var i = 0; i < parts.length; i++) {
          final t = paired ? parts[i] : m.group(3)!;
          if (t.isNotEmpty) {
            spans.add(TextSpan(
              text: t,
              style: TextStyle(
                  fontFamily: 'monospace',
                  backgroundColor: codeBg,
                  fontWeight: paired && i.isOdd ? FontWeight.w800 : null),
            ));
          }
          if (!paired) break;
        }
      }
      last = m.end;
    }
    if (last < s.length) spans.add(TextSpan(text: s.substring(last)));
    return spans;
  }

  static final RegExp _tableSep =
      RegExp(r'^\s*\|?(\s*:?-+:?\s*\|)+(\s*:?-+:?\s*)?$');

  static List<String> _cells(String line) {
    var t = line.trim().replaceAll(r'\|', '\u0001');
    if (t.startsWith('|')) t = t.substring(1);
    if (t.endsWith('|')) t = t.substring(0, t.length - 1);
    return [for (final x in t.split('|')) x.replaceAll('\u0001', '|').trim()];
  }

  /// متنِ یک خط/خانه با قالب‌بندی، جهت و (در صورتِ [code]) انتخابِ لغت.
  Widget _rich(String body, TextDirection dir, TextStyle style, String id,
      Color codeBg) {
    if (body.isEmpty) return const SizedBox.shrink();
    final inline = _inline(body, codeBg);
    if (code != null) {
      final runs = <SelectableRun>[
        for (final s in inline)
          if (s is TextSpan) SelectableRun(s.text ?? '', s.style),
      ];
      return SelectableSyncText(
        code: code!,
        id: id,
        text: runs.map((r) => r.text).join(),
        runs: runs,
        autoLang: true,
        style: style,
        textDirection: dir,
        textAlign: TextAlign.start,
      );
    }
    return Text.rich(
      TextSpan(children: [
        for (final s in inline)
          s is TextSpan && s.text != null
              ? TextSpan(text: bidiIsolate(s.text!, dir), style: s.style)
              : s,
      ], style: style),
      textDirection: dir,
      textAlign: TextAlign.start,
    );
  }

  /// جدولِ مارک‌داون؛ ترتیبِ ستون‌ها از جهتِ کلِ جدول، متنِ هر خانه جدا.
  Widget _table(BuildContext context, List<List<String>> rows, int at) {
    final c = context.appColors;
    final cols = rows.first.length;
    final dir = autoDir(rows.map((r) => r.join(' ')).join(' '));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Directionality(
        textDirection: dir,
        child: LayoutBuilder(builder: (_, box) {
          final fit = box.maxWidth / cols;
          final width = fit < 110 ? 120.0 : fit;
          final table = Table(
            defaultColumnWidth: FixedColumnWidth(width - 0.5),
            border: TableBorder.all(color: c.cardBorder),
            children: [
              for (var r = 0; r < rows.length; r++)
                TableRow(
                  decoration:
                      r == 0 ? BoxDecoration(color: c.goldSoft) : null,
                  children: [
                    for (var k = 0; k < cols; k++)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Builder(builder: (_) {
                          final cell = k < rows[r].length ? rows[r][k] : '';
                          final d = cell.isEmpty ? dir : autoDir(cell);
                          return Directionality(
                            textDirection: d,
                            child: _rich(
                                cell,
                                d,
                                TextStyle(
                                    color: c.ink,
                                    fontSize: fontSize - 1,
                                    height: 1.6,
                                    fontWeight: r == 0
                                        ? FontWeight.w800
                                        : FontWeight.w400),
                                'md-${text.hashCode}-t$at-$r-$k',
                                c.paperDark),
                          );
                        }),
                      ),
                  ],
                ),
            ],
          );
          return SingleChildScrollView(
              scrollDirection: Axis.horizontal, child: table);
        }),
      ),
    );
  }

  /// بلوکِ کد: همیشه چپ‌به‌راست، بدونِ تغییرِ فاصله‌ها.
  Widget _codeBlock(BuildContext context, String body) {
    final c = context.appColors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.paperDark,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText(body,
              style: TextStyle(
                  color: c.ink,
                  fontFamily: 'monospace',
                  fontSize: fontSize - 1,
                  height: 1.5)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final lines = text.split(RegExp(r'\r?\n'));
    final out = <Widget>[];
    var lineNo = 0;
    for (var i = 0; i < lines.length; i++) {
      lineNo++;
      final line = lines[i].trimRight();
      // ``` بلوکِ کد
      if (line.trimLeft().startsWith('```')) {
        final block = <String>[];
        for (i++; i < lines.length; i++) {
          if (lines[i].trimLeft().startsWith('```')) break;
          block.add(lines[i]);
        }
        out.add(_codeBlock(context, block.join('\n')));
        continue;
      }
      // | جدول | (خطِ دوم: |---|---|)
      if (line.contains('|') &&
          i + 1 < lines.length &&
          lines[i + 1].contains('|') &&
          _tableSep.hasMatch(lines[i + 1].trim())) {
        final rows = <List<String>>[_cells(line)];
        final at = i;
        for (i += 2; i < lines.length && lines[i].contains('|'); i++) {
          rows.add(_cells(lines[i]));
        }
        i--;
        out.add(_table(context, rows, at));
        continue;
      }
      if (line.trim().isEmpty) {
        out.add(const SizedBox(height: 6));
        continue;
      }
      if (RegExp(r'^\s*-{3,}\s*$').hasMatch(line)) {
        out.add(Divider(height: 14, color: c.cardBorder));
        continue;
      }
      var body = line;
      var weight = FontWeight.w400;
      var size = fontSize;
      var bullet = false;
      final h = RegExp(r'^\s*#{1,6}\s+(.*)$').firstMatch(line);
      if (h != null) {
        body = h.group(1)!;
        weight = FontWeight.w800;
        size = fontSize + 1;
      } else {
        final b = RegExp(r'^\s*[-•]\s+(.*)$').firstMatch(line) ??
            RegExp(r'^\s*\*\s+(.*)$').firstMatch(line);
        if (b != null) {
          body = b.group(1)!;
          bullet = true;
        }
      }
      final dir = autoDir(body);
      final lineStyle = TextStyle(
        color: c.ink,
        fontSize: size,
        height: 1.7,
        fontWeight: weight,
      );
      final rich = _rich(
          body, dir, lineStyle, 'md-${text.hashCode}-$lineNo', c.paperDark);
      final Widget lineWidget = bullet
          ? Directionality(
              textDirection: dir,
              child: Padding(
              padding: EdgeInsetsDirectional.only(
                  start: (line.length - line.trimLeft().length)
                          .clamp(0, 8) *
                      5.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 9, left: 4, right: 4),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: c.gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: rich),
                ],
              ),
              ),
            )
          : Align(
              alignment: dir == TextDirection.rtl
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: rich,
            );
      // 🔤🔊 جمله‌های هندی/چینی/ژاپنی/کره‌ای/روسیِ داخلِ این خط (مثلاً مثال‌ها):
      // زیرِ خط، خوانشِ لاتین + دکمه‌ی پخش
      final romanRows = <Widget>[];
      for (final seg in romanSegments(body.replaceAll(RegExp(r'\*\*|__|\*|`'), ''))) {
        final rl = romanLangFor(code ?? '', seg);
        if (rl == null) continue;
        romanRows.add(RomanSpeakRow(
          key: ValueKey('rs-${text.hashCode}-$lineNo-$rl-${seg.hashCode}'),
          langCode: rl,
          text: seg,
        ));
      }
      out.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: romanRows.isEmpty
            ? lineWidget
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [lineWidget, ...romanRows],
              ),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: out,
    );
  }
}
