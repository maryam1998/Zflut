import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show uiContentDirection, HopeCard;
import 'alphabet_data.dart';
import 'alphabet_i18n.dart';
import 'alphabet_progress.dart';
import 'alphabet_quiz_page.dart';
import 'alphabet_widgets.dart';

class AlphabetScriptPage extends ConsumerWidget {
  final AScript script;
  const AlphabetScriptPage({super.key, required this.script});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final prog = ref.watch(alphaProgressProvider);
    final mode = ref.watch(alphaRomanModeProvider);

    void quiz(int m) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AlphabetQuizPage(script: script, mode: m)));

    Widget modeBtn(int m, IconData icon) => InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => quiz(m),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.cardBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              Icon(icon, color: c.teal, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(AlphaI18n.t(ui, 'm$m'),
                    style: TextStyle(
                        color: c.ink, fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Icon(Icons.play_arrow_rounded, color: c.gold),
            ]),
          ),
        );

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(script.name(ui)),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            if (script.intro(ui) != null) ...[
              HopeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, sec) in script.intro(ui)!.indexed) ...[
                      if (i > 0) const SizedBox(height: 14),
                      Text(sec.$1,
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(sec.$2,
                          style: TextStyle(
                              color: c.inkSoft, fontSize: 13, height: 1.7)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            HopeCard(
              child: RomanModeBar(
                mode: mode,
                ui: ui,
                onChanged: (v) => ref.read(alphaRomanModeProvider.notifier).set(v),
              ),
            ),
            const SizedBox(height: 16),
            Text(AlphaI18n.t(ui, 'practice'),
                style: TextStyle(
                    color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            modeBtn(1, Icons.hearing_rounded),
            const SizedBox(height: 8),
            modeBtn(2, Icons.visibility_outlined),
            const SizedBox(height: 8),
            modeBtn(3, Icons.compare_arrows_rounded),
            const SizedBox(height: 20),
            Text(AlphaI18n.t(ui, 'lessons'),
                style: TextStyle(
                    color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
            for (final g in script.groups) ...[
              const SizedBox(height: 12),
              Text(g.title(ui),
                  style: TextStyle(
                      color: c.inkSoft, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Directionality(
                textDirection: dirOf(script.lang),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final ch in g.chars)
                      _Cell(
                        ch: ch,
                        score: prog['${script.id}|${ch.g}'] ?? 0,
                        showRoman:
                            alphaShowRoman(mode, prog['${script.id}|${ch.g}'] ?? 0),
                        onTap: () => showAlphaCharSheet(context, script, ch),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final AChar ch;
  final int score;
  final bool showRoman;
  final VoidCallback onTap;
  const _Cell(
      {required this.ch,
      required this.score,
      required this.showRoman,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final learned = score >= kAlphaLearned;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 66,
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: learned ? c.teal.withOpacity(0.12) : c.surface,
          border: Border.all(
              color: learned ? c.teal : c.cardBorder, width: learned ? 1.5 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(ch.g,
                    style: TextStyle(
                        color: c.ink, fontSize: 28, fontWeight: FontWeight.w700)),
              ),
            ),
            SizedBox(
              height: 16,
              child: showRoman
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(ch.r,
                          style: TextStyle(color: c.gold, fontSize: 12)),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
