import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_data.dart';
import 'alphabet_i18n.dart';
import 'alphabet_progress.dart';
import 'alphabet_script_page.dart';
import 'alphabet_widgets.dart';

/// صفحه‌ی «الفبا و خط» — از دسته‌ی «الفبا و خط» در Preschool (تبِ دیکشنری من) باز می‌شود.
class AlphabetTab extends ConsumerWidget {
  const AlphabetTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = Localizations.localeOf(context).languageCode;
    final targets = ref.watch(languageSelectionProvider).targets;
    final prog = ref.watch(alphaProgressProvider);
    final mode = ref.watch(alphaRomanModeProvider);

    final scripts = [...kAlphabetScripts];
    // خط‌های زبان‌های انتخاب‌شده‌ی کاربر اول
    scripts.sort((a, b) {
      final ia = targets.contains(a.lang) ? 0 : 1;
      final ib = targets.contains(b.lang) ? 0 : 1;
      return ia.compareTo(ib);
    });

    final c = context.appColors;
    final children = <Widget>[
      HopeCard(
        child: RomanModeBar(
          mode: mode,
          ui: ui,
          onChanged: (v) => ref.read(alphaRomanModeProvider.notifier).set(v),
        ),
      ),
      for (final s in scripts)
        _ScriptCard(
          script: s,
          ui: ui,
          mine: targets.contains(s.lang),
          learned: s.all
              .where((ch) => (prog['${s.id}|${ch.g}'] ?? 0) >= kAlphaLearned)
              .length,
          onTap: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
                builder: (_) => AlphabetScriptPage(script: s)),
          ),
        ),
    ];

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(AlphaI18n.t(ui, 'title')),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(
              AlphaI18n.t(ui, 'intro'),
              style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7),
            ),
            for (final w in children) ...[
              const SizedBox(height: 16),
              w,
            ],
          ],
        ),
      ),
    );
  }
}

class _ScriptCard extends StatelessWidget {
  final AScript script;
  final String ui;
  final bool mine;
  final int learned;
  final VoidCallback onTap;
  const _ScriptCard({
    required this.script,
    required this.ui,
    required this.mine,
    required this.learned,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final total = script.all.length;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: HopeCard(
        borderColor: mine ? c.gold : null,
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.gold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(script.emblem,
                  style: TextStyle(
                      color: c.ink, fontSize: 28, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(script.name(ui),
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ),
                    if (mine) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.gold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(AlphaI18n.t(ui, 'yours'),
                            style: TextStyle(
                                color: c.headerTo,
                                fontSize: 10,
                                fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text(langDisplayName(context, script.lang),
                      style: TextStyle(color: c.inkSoft, fontSize: 12)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : learned / total,
                      minHeight: 6,
                      backgroundColor: c.cardBorder,
                      color: c.teal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('$learned / $total ${AlphaI18n.t(ui, 'learned')}',
                      style: TextStyle(color: c.inkSoft, fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: c.inkSoft),
          ],
        ),
      ),
    );
  }
}
