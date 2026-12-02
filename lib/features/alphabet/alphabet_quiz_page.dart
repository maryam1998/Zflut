import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show uiContentDirection;
import 'alphabet_data.dart';
import 'alphabet_i18n.dart';
import 'alphabet_progress.dart';
import 'alphabet_widgets.dart';

class _Q {
  final AChar target;
  final List<AChar> options;
  final String? tipEn; // مخصوصِ حالتِ «صداهای شبیه»
  _Q(this.target, this.options, [this.tipEn]);
}

/// mode: 1 = بشنو و حرف را پیدا کن | 2 = حرف را ببین، صدا را پیدا کن | 3 = صداهای شبیه
class AlphabetQuizPage extends ConsumerStatefulWidget {
  final AScript script;
  final int mode;
  const AlphabetQuizPage({super.key, required this.script, required this.mode});

  @override
  ConsumerState<AlphabetQuizPage> createState() => _AlphabetQuizPageState();
}

class _AlphabetQuizPageState extends ConsumerState<AlphabetQuizPage> {
  static const int _n = 10;
  final _rnd = math.Random();
  List<_Q> _qs = [];
  int _i = 0;
  int _score = 0;
  AChar? _picked;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _build();
  }

  void _build() {
    final s = widget.script;
    final prog = ref.read(alphaProgressProvider);
    int sc(AChar c) => prog['${s.id}|${c.g}'] ?? 0;
    final qs = <_Q>[];

    if (widget.mode == 3) {
      final sets = <(List<AChar>, String)>[];
      for (final st in s.sets) {
        final cs = [for (final g in st.glyphs) s.byGlyph(g)].whereType<AChar>().toList();
        if (cs.length >= 2) sets.add((cs, st.tipEn));
      }
      if (sets.isNotEmpty) {
        for (var k = 0; k < _n; k++) {
          final st = sets[_rnd.nextInt(sets.length)];
          final t = st.$1[_rnd.nextInt(st.$1.length)];
          final opts = [...st.$1]..shuffle(_rnd);
          qs.add(_Q(t, opts, st.$2));
        }
      }
    } else {
      final pool = [...s.all]..shuffle(_rnd);
      pool.sort((a, b) => sc(a).compareTo(sc(b))); // اول حرف‌های ضعیف‌تر
      final targets = pool.take(math.min(_n, pool.length)).toList()..shuffle(_rnd);
      for (final t in targets) {
        final others = s.all.where((c) => c.g != t.g && c.r != t.r).toList()
          ..shuffle(_rnd);
        final opts = <AChar>[t];
        for (final o in others) {
          if (opts.length >= 4) break;
          if (opts.every((e) => e.r != o.r)) opts.add(o);
        }
        opts.shuffle(_rnd);
        qs.add(_Q(t, opts));
      }
    }
    _qs = qs;
    _i = 0;
    _score = 0;
    _picked = null;
    _done = false;
    if (_qs.isNotEmpty && widget.mode != 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  void _play() {
    if (_i >= _qs.length) return;
    alphaSpeak(ref, _qs[_i].target.say, widget.script.lang);
  }

  void _answer(AChar a) {
    if (_picked != null) return;
    final q = _qs[_i];
    final ok = a.g == q.target.g;
    ref.read(alphaProgressProvider.notifier).record(widget.script.id, q.target.g, ok);
    setState(() {
      _picked = a;
      if (ok) _score++;
    });
    if (widget.mode == 2) alphaSpeak(ref, q.target.say, widget.script.lang);
  }

  void _next() {
    if (_i + 1 >= _qs.length) {
      setState(() => _done = true);
      return;
    }
    setState(() {
      _i++;
      _picked = null;
    });
    if (widget.mode != 2) _play();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final s = widget.script;

    Widget body;
    if (_qs.isEmpty) {
      body = Center(
        child: Text(AlphaI18n.t(ui, 'noSets'), style: TextStyle(color: c.inkSoft)),
      );
    } else if (_done) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AlphaI18n.t(ui, 'result'),
                style: TextStyle(color: c.inkSoft, fontSize: 14)),
            const SizedBox(height: 8),
            Text('$_score / ${_qs.length}',
                style: TextStyle(
                    color: c.gold, fontSize: 44, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            FilledButton(
                onPressed: () => setState(_build),
                child: Text(AlphaI18n.t(ui, 'retry'))),
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(AlphaI18n.t(ui, 'close'))),
          ],
        ),
      );
    } else {
      final q = _qs[_i];
      final answered = _picked != null;
      final ok = answered && _picked!.g == q.target.g;
      final mode2 = widget.mode == 2;

      Widget optBtn(AChar o) {
        final isT = o.g == q.target.g;
        Color border = c.cardBorder;
        Color? fill;
        if (answered) {
          if (isT) {
            border = c.teal;
            fill = c.teal.withOpacity(0.15);
          } else if (_picked!.g == o.g) {
            border = c.rose;
            fill = c.rose.withOpacity(0.12);
          }
        }
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _answer(o),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill ?? c.surface,
              border: Border.all(color: border, width: answered && isT ? 2 : 1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(mode2 ? o.r : o.g,
                  style: TextStyle(
                      color: c.ink,
                      fontSize: mode2 ? 22 : 34,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        );
      }

      body = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: (_i + 1) / _qs.length,
              minHeight: 6,
              backgroundColor: c.cardBorder,
              color: c.gold,
            ),
            const SizedBox(height: 18),
            Text(AlphaI18n.t(ui, mode2 ? 'qSound' : 'qListen'),
                textAlign: TextAlign.center,
                style: TextStyle(color: c.inkSoft, fontSize: 14)),
            const SizedBox(height: 12),
            Center(
              child: mode2
                  ? Text(q.target.g,
                      style: TextStyle(
                          color: c.ink, fontSize: 84, fontWeight: FontWeight.w700))
                  : IconButton.filledTonal(
                      iconSize: 44,
                      onPressed: _play,
                      icon: const Icon(Icons.volume_up_rounded),
                      tooltip: AlphaI18n.t(ui, 'again'),
                    ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.7,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (final o in q.options) optBtn(o)],
                ),
              ),
            ),
            if (answered) ...[
              Text(
                ok
                    ? AlphaI18n.t(ui, 'ok')
                    : '${AlphaI18n.t(ui, 'no')} ${q.target.g}  ${q.target.r}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: ok ? c.teal : c.rose,
                    fontSize: 15,
                    fontWeight: FontWeight.w800),
              ),
              if (q.tipEn != null) ...[
                const SizedBox(height: 6),
                TrText(q.tipEn!,
                    to: ui,
                    style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.6)),
              ],
              const SizedBox(height: 10),
              Row(children: [
                IconButton(
                  onPressed: () => alphaSpeak(ref, q.target.say, s.lang),
                  icon: Icon(Icons.volume_up_outlined, color: c.teal),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: _next,
                    child: Text(AlphaI18n.t(
                        ui, _i + 1 >= _qs.length ? 'finish' : 'next')),
                  ),
                ),
              ]),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text('${s.name(ui)} · ${AlphaI18n.t(ui, 'm${widget.mode}')}',
            style: const TextStyle(fontSize: 15)),
      ),
      body: Directionality(textDirection: uiContentDirection(context), child: body),
    );
  }
}
