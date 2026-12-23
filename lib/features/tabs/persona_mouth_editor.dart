import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// تنظیمِ دستیِ جای لب روی عکس (انسان یا حیوان). سه نقطه: دو گوشه‌ی دهان و وسطِ خطِ لب.
/// خروجی: مختصاتِ PhotoFaceSpec.fromMap؛ null = انصراف.
Future<Map<String, double>?> editPersonaMouth(
    BuildContext context, Uint8List photo, Map<String, double> found) {
  return showDialog<Map<String, double>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _MouthDialog(photo: photo, found: found),
  );
}

class _MouthDialog extends StatefulWidget {
  final Uint8List photo;
  final Map<String, double> found;
  const _MouthDialog({required this.photo, required this.found});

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
          Offset(widget.found['mx']! - widget.found['mhw']!, widget.found['cy']!),
          Offset(widget.found['mx']!, widget.found['sy']!),
          Offset(widget.found['mx']! + widget.found['mhw']!, widget.found['cy']!),
        ];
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
  Widget build(BuildContext context) {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return AlertDialog(
      insetPadding: const EdgeInsets.all(12),
      contentPadding: const EdgeInsets.all(12),
      title: Text(fa ? 'جای لب را مشخص کن' : 'Mark the mouth',
          style: const TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 360,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              fa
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
                    for (var i = 0; i < 3; i++) {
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
                    for (var i = 0; i < 3; i++)
                      Positioned(
                        left: p[i].dx * k - 7,
                        top: p[i].dy * k - 7,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 1 ? Colors.red : Colors.amber,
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
            onPressed: () => Navigator.pop(context, _result()),
            child: Text(fa ? 'تأیید' : 'Done')),
      ],
    );
  }
}
