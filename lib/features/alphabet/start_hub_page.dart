import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_i18n.dart';
import 'start_path_data.dart';
import 'start_path_progress.dart';
import 'start_step_page.dart';

/// «الفبا، خط و تلفظ» — تنها کارتِ ورودی؛ فهرستِ زبان‌ها (زبان‌های انتخاب‌شده‌ی کاربر اول).
/// هر زبان یک مسیرِ قدم‌به‌قدم دارد که خط و تلفظ و قاعده‌ها را به‌ترتیب کنارِ هم می‌آورد.
class StartHubPage extends ConsumerWidget {
  const StartHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final targets = ref.watch(languageSelectionProvider).targets;
    final done = ref.watch(startPathDoneProvider);

    final langs = startHubLangs();
    langs.sort((a, b) =>
        (targets.contains(a) ? 0 : 1).compareTo(targets.contains(b) ? 0 : 1));

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(AlphaI18n.t(ui, 'hubTitle')),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            Text(AlphaI18n.t(ui, 'hubIntro'),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.8)),
            for (final l in langs) ...[
              const SizedBox(height: 12),
              _LangRow(
                lang: l,
                ui: ui,
                mine: targets.contains(l),
                doneCount: [
                  for (final s in pathFor(l))
                    if (done.contains('$l|${s.id}')) s
                ].length,
                total: pathFor(l).length,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LangRow extends StatelessWidget {
  final String lang;
  final String ui;
  final bool mine;
  final int doneCount;
  final int total;
  const _LangRow({
    required this.lang,
    required this.ui,
    required this.mine,
    required this.doneCount,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => StartPathPage(lang: lang)),
      ),
      child: HopeCard(
        borderColor: mine ? c.gold : null,
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(langDisplayName(context, lang),
                    style: TextStyle(
                        color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : doneCount / total,
                    minHeight: 6,
                    backgroundColor: c.cardBorder,
                    color: c.teal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                    AlphaI18n.t(ui, 'stepsDone')
                        .replaceAll('{i}', '$doneCount')
                        .replaceAll('{n}', '$total'),
                    style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.inkSoft),
        ]),
      ),
    );
  }
}

/// مسیرِ یک زبان: لیستِ قدم‌ها؛ قدمِ بعدی با حاشیه‌ی طلایی مشخص است.
class StartPathPage extends ConsumerWidget {
  final String lang;
  const StartPathPage({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final done = ref.watch(startPathDoneProvider);
    final steps = pathFor(lang);
    final next = steps.indexWhere((s) => !done.contains('$lang|${s.id}'));
    final doneCount = steps.where((s) => done.contains('$lang|${s.id}')).length;

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(langDisplayName(context, lang)),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            Text(AlphaI18n.t(ui, 'pathIntro'),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.8)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: steps.isEmpty ? 0 : doneCount / steps.length,
                minHeight: 8,
                backgroundColor: c.cardBorder,
                color: c.teal,
              ),
            ),
            const SizedBox(height: 4),
            Text(
                AlphaI18n.t(ui, 'stepsDone')
                    .replaceAll('{i}', '$doneCount')
                    .replaceAll('{n}', '${steps.length}'),
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
            for (var i = 0; i < steps.length; i++) ...[
              const SizedBox(height: 12),
              _StepTile(
                index: i,
                step: steps[i],
                ui: ui,
                done: done.contains('$lang|${steps[i].id}'),
                isNext: i == next,
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StartStepPage(
                        lang: lang,
                        step: steps[i],
                        index: i,
                        total: steps.length),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final int index;
  final PStep step;
  final String ui;
  final bool done;
  final bool isNext;
  final VoidCallback onTap;
  const _StepTile({
    required this.index,
    required this.step,
    required this.ui,
    required this.done,
    required this.isNext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: HopeCard(
        borderColor: isNext ? c.gold : null,
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? c.teal : c.gold.withOpacity(0.18),
            ),
            child: done
                ? const Icon(Icons.check_rounded, color: Colors.white)
                : Text('${index + 1}',
                    style: TextStyle(
                        color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title(ui),
                    style: TextStyle(
                        color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(step.why(ui),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.5)),
                if (isNext)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(AlphaI18n.t(ui, 'nextStep'),
                        style: TextStyle(
                            color: c.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.inkSoft),
        ]),
      ),
    );
  }
}
