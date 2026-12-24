import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// تنظیمِ دستیِ جای لب روی عکس (انسان یا حیوان). سه نقطه: دو گوشه‌ی دهان و وسطِ خطِ لب.
/// خروجی: مختصاتِ PhotoFaceSpec.fromMap؛ null = انصراف.
/// [kind]: ۰ = انسان، ۱ = سگ، ۲ = گربه (حیوان یک نقطه‌ی چهارم هم دارد: نوکِ فکِ پایین).
Future<Map<String, double>?> editPersonaMouth(
    BuildContext context, Uint8List photo, Map<String, double> found,
    {int kind = 0}) {
  return showDialog<Map<String, double>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _MouthDialog(photo: photo, found: found, kind: kind),
  );
}

class _MouthDialog extends StatefulWidget {
  final Uint8List photo;
  final Map<String, double> found;
  final int kind;
  const _MouthDialog(
      {required this.photo, required this.found, required this.kind});

  @override
  State<_MouthDialog> createState() => _MouthDialogState();
}

class _MouthDialogState extends State<_MouthDialog> {
  late final double w = widget.found['w']!, h = widget.found['h']!;
  late final bool manual = widget.found.containsKey('manual');

  // مختصات به پیکسلِ عکس: گوشه‌ی چپ، وسط، گوشه‌ی راست
  late final List<Offset> p = manual
      ? [Offset(w * 0.36, h * 0.62), Offset(w * 0.5, h * 0.65), Offset(w * 0.64, h * 0.62)]
      : [
          Offset(widget.found['mx']! - widget.found['mhw']!,
              widget.found['cy']! - (widget.found['tl'] ?? 0) / 2),
          Offset(widget.found['mx']!, widget.found['sy']!),
          Offset(widget.found['mx']! + widget.found['mhw']!,
              widget.found['cy']! + (widget.found['tl'] ?? 0) / 2),
        ];
  late final bool animal = widget.kind != 0;
  bool moved = false;
  int drag = 0;

  Map<String, double> _result() {
    if (!manual && !moved) return widget.found; // تشخیصِ خودکار دست‌نخورده
    final a = p[0].dx <= p[2].dx ? p[0] : p[2];
    final b = p[0].dx <= p[2].dx ? p[2] : p[0];
    final hw = math.max(8.0, (b.dx - a.dx) / 2);
    final mx = (a.dx + b.dx) / 2;
    final cy = (a.dy + b.dy) / 2;
    final sy = p[1].dy;
    return {
      'w': w,
      'h': h,
      'mx': mx,
      'mhw': hw,
      'cy': cy,
      'sy': sy,
      'tl': b.dy - a.dy, // کجیِ دهان
      'pl': math.max(0.0, mx - 1.55 * hw),
      'pr': math.min(w, mx + 1.55 * hw),
      'pt': math.max(0.0, math.min(cy, sy) - 0.55 * hw),
      'pb': math.min(h - 1, math.max(cy, sy) + 1.4 * hw),
      'mo': (manual ? 0.45 : 0.30) * hw,
      'fx': widget.found['fx'] ?? mx,
      'fy': widget.found['fy'] ?? math.max(0.0, cy - 0.8 * hw),
      'z': widget.found['z'] ?? 1.045,
    };
  }

  @override
  void initState() {
    super.initState();
    if (animal) p.add(Offset(w * 0.5, h * 0.76)); // نوکِ فکِ پایین
  }

  /// مختصاتِ دهانِ سگ/گربه از روی چهار نقطه
  Map<String, double> _animalResult() {
    final a = p[0].dx <= p[2].dx ? p[0] : p[2];
    final b = p[0].dx <= p[2].dx ? p[2] : p[0];
    final hw = math.max(8.0, (b.dx - a.dx) / 2);
    final mx = (a.dx + b.dx) / 2;
    final cy = (a.dy + b.dy) / 2;
    final sy = p[1].dy;
    final jaw = math.max(p[3].dy - sy, 0.35 * hw);
    final chin = sy + jaw;
    final mo = (jaw * (widget.kind == 1 ? 0.60 : 0.65))
        .clamp(0.25 * hw, (widget.kind == 1 ? 0.75 : 0.90) * hw)
        .toDouble();
    return {
      'w': w,
      'h': h,
      'mx': mx,
      'mhw': hw,
      'cy': cy,
      'sy': sy,
      'pl': math.max(0.0, mx - 1.7 * hw),
      'pr': math.min(w, mx + 1.7 * hw),
      'pt': math.max(0.0, math.min(cy, sy) - 0.9 * hw),
      'pb': math.min(h - 1, chin + math.max(0.9 * jaw, 2 * mo)),
      'mo': mo,
      'fx': mx,
      'fy': math.max(0.0, cy - 0.9 * hw),
      'z': 1.045,
      'kind': widget.kind.toDouble(),
      'chin': chin,
    };
  }

  @override
  Widget build(BuildContext context) {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return AlertDialog(
      insetPadding: const EdgeInsets.all(12),
      contentPadding: const EdgeInsets.all(12),
      title: Text(
          animal
              ? (fa ? 'دهان و فک را مشخص کن' : 'Mark the mouth and jaw')
              : (fa ? 'جای لب را مشخص کن' : 'Mark the mouth'),
          style: const TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 360,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              animal
                  ? (fa
                      ? 'زرد: دو گوشه‌ی دهان. قرمز: وسطِ خطِ دهان، زیرِ بینی. آبی: نوکِ فکِ پایین (چانه).'
                      : 'Yellow: mouth corners. Red: middle of the mouth line, under the nose. Blue: tip of the lower jaw (chin).')
                  : fa
                  ? 'دو نقطه‌ی زرد را روی گوشه‌های دهان و نقطه‌ی قرمز را وسطِ خطِ بینِ دو لب بکش.'
                  : 'Drag the yellow dots to the mouth corners and the red dot to the middle of the lip line.',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          Flexible(
            child: AspectRatio(
              aspectRatio: w / h,
              child: LayoutBuilder(builder: (_, c) {
                final k = c.maxWidth / w;
                return GestureDetector(
                  // نزدیک‌ترین نقطه به انگشت جابه‌جا می‌شود (نسبی، تا زیرِ انگشت پنهان نشود)
                  onPanStart: (d) {
                    final at = d.localPosition / k;
                    for (var i = 0; i < p.length; i++) {
                      if ((p[i] - at).distance < (p[drag] - at).distance) drag = i;
                    }
                  },
                  onPanUpdate: (d) => setState(() {
                    moved = true;
                    final n = p[drag] + d.delta / k;
                    p[drag] = Offset(n.dx.clamp(0.0, w), n.dy.clamp(0.0, h));
                  }),
                  child: Stack(children: [
                    Positioned.fill(
                        child: Image.memory(widget.photo, fit: BoxFit.fill)),
                    for (var i = 0; i < p.length; i++)
                      Positioned(
                        left: p[i].dx * k - 7,
                        top: p[i].dy * k - 7,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 1
                                ? Colors.red
                                : i == 3
                                    ? Colors.blue
                                    : Colors.amber,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ]),
                );
              }),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(fa ? 'انصراف' : 'Cancel')),
        FilledButton(
            onPressed: () =>
                Navigator.pop(context, animal ? _animalResult() : _result()),
            child: Text(fa ? 'تأیید' : 'Done')),
      ],
    );
  }
}
