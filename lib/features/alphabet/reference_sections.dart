// 📁 مسیر: lib/features/alphabet/reference_sections.dart
// بخش ۲ «کامل (مرجع)» و بخش ۳ «تمرین». همه از اول باز است؛ هیچ قفلی نیست.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard;
import 'alphabet_widgets.dart';
import 'reference_data.dart';

/// متنِ قابلِ خواندن در یک ردیف: ستونِ مثال/کلمه/جمله، وگرنه ستونِ اول (بدونِ پرانتز).
String _sayOf(List<String> head, List<String> row) {
  var i = head.indexWhere((h) =>
      h == 'مثال' || h == 'کلمه' || h == 'جمله' || h == 'بلوک');
  if (i < 0) i = 0;
  final t = row[i].replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
  return t == '—' ? '' : t;
}

class ReferenceSection extends ConsumerWidget {
  final String lang;
  const ReferenceSection({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in kReference[lang] ?? const <RefSection>[])
          Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: HopeCard(
                child: Material(
                  type: MaterialType.transparency,
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    title: Text(s.title,
                        style: TextStyle(
                            color: c.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800)),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final n in s.notes)
                        Text(n,
                            style: TextStyle(
                                color: c.inkSoft, fontSize: 13, height: 1.8)),
                      for (final t in s.tables) ...[
                        if (t.sub.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(t.sub,
                                style: TextStyle(
                                    color: c.gold,
                                    fontWeight: FontWeight.w800)),
                          ),
                        for (final r in t.rows) _row(c, ref, t, r),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(
      AppThemeColorsExt c, WidgetRef ref, RefTable t, List<String> r) {
    final say = _sayOf(t.head, r);
    return InkWell(
      onTap: say.isEmpty ? null : () => alphaSpeak(ref, say, lang, card: true),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.cardBorder))),
        child: Row(children: [
          Expanded(
            child: Wrap(spacing: 14, runSpacing: 4, children: [
              for (var i = 0; i < r.length; i++)
                if (r[i] != '—')
                  Text(i == 0 ? r[i] : '${t.head[i]}: ${r[i]}',
                      style: TextStyle(
                          color: i == 0 ? c.ink : c.inkSoft,
                          fontSize: i == 0 ? 18 : 12.5,
                          fontWeight:
                              i == 0 ? FontWeight.w800 : FontWeight.w500)),
            ]),
          ),
          if (say.isNotEmpty)
            Icon(Icons.volume_up_rounded, size: 18, color: c.teal),
        ]),
      ),
    );
  }
}

enum _Kind { listen, read, combine }

class _Q {
  final String prompt;
  final String answer;
  const _Q(this.prompt, this.answer);
}

/// سؤال‌ها از جدول‌های کلمه ساخته می‌شوند.
List<_Q> _pool(String lang, _Kind kind) {
  final out = <String, _Q>{};
  for (final s in kReference[lang] ?? const <RefSection>[]) {
    for (final t in s.tables) {
      final w = t.head.indexOf('کلمه');
      final m = t.head.indexOf('معنی');
      final x = t.head.indexOf('توضیح');
      if (w < 0 || m < 0) continue;
      for (final r in t.rows) {
        switch (kind) {
          case _Kind.listen:
            out[r[w]] = _Q(r[w], r[w]);
          case _Kind.read:
            out[r[w]] = _Q(r[w], r[m]);
          case _Kind.combine:
            if (x >= 0 && r[x].contains('+')) out[r[w]] = _Q(r[x], r[w]);
            // آلمانی، ایتالیایی، فرانسوی و اسپانیایی: توضیحِ «+» ندارد؛ از حروفِ خودِ کلمه ساخته می‌شود
            if (const ['de', 'it', 'fr', 'es'].contains(lang)) {
              out[r[w]] = _Q(r[w].split('').join(' + '), r[w]);
            }
        }
      }
    }
  }
  return out.values.toList();
}

class ReferenceExercises extends StatelessWidget {
  final String lang;
  const ReferenceExercises({super.key, required this.lang});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final k in _Kind.values)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _Quiz(key: ValueKey('$lang|$k'), lang: lang, kind: k),
            ),
        ],
      );
}

class _Quiz extends ConsumerStatefulWidget {
  final String lang;
  final _Kind kind;
  const _Quiz({super.key, required this.lang, required this.kind});

  @override
  ConsumerState<_Quiz> createState() => _QuizState();
}

class _QuizState extends ConsumerState<_Quiz> {
  final _rnd = math.Random();
  late final List<_Q> _all = _pool(widget.lang, widget.kind);
  late _Q _q;
  late List<String> _options;
  String? _picked;

  @override
  void initState() {
    super.initState();
    if (_all.length >= 3) _next(first: true);
  }

  void _next({bool first = false}) {
    var n = _all[_rnd.nextInt(_all.length)];
    while (!first && n.answer == _q.answer) {
      n = _all[_rnd.nextInt(_all.length)];
    }
    _q = n;
    final others = {for (final e in _all) e.answer}..remove(n.answer);
    _options = [n.answer, ...(others.toList()..shuffle(_rnd)).take(2)]
      ..shuffle(_rnd);
    _picked = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_all.length < 3) return const SizedBox.shrink();
    final c = context.appColors;
    final listen = widget.kind == _Kind.listen;
    final title = switch (widget.kind) {
      _Kind.listen => 'آزمون گوش',
      _Kind.read => 'آزمون خواندن',
      _Kind.combine => 'آزمون ترکیب',
    };
    return HopeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (listen)
            IconButton(
              iconSize: 40,
              color: c.teal,
              icon: const Icon(Icons.volume_up_rounded),
              onPressed: () => alphaSpeak(ref, _q.prompt, widget.lang),
            )
          else
            Text(_q.prompt,
                textAlign: TextAlign.center,
                textDirection: const ['fa', 'ar'].contains(widget.lang)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: TextStyle(color: c.ink, fontSize: 24)),
          for (final o in _options)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.ink,
                  backgroundColor: _picked == null
                      ? null
                      : o == _q.answer
                          ? Colors.green.withOpacity(0.2)
                          : o == _picked
                              ? Colors.red.withOpacity(0.2)
                              : null,
                ),
                onPressed: () => setState(() => _picked ??= o),
                child: Text(o),
              ),
            ),
          if (_picked != null)
            TextButton(
              onPressed: () => setState(_next),
              child: const Text('بعدی'),
            ),
        ],
      ),
    );
  }
}
