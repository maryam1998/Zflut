import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_i18n.dart';
import 'reference_data.dart';
import 'reference_sections.dart';
import 'start_path_data.dart';
import 'start_step_page.dart';

/// «الفبا، خط و تلفظ» — تنها کارتِ ورودی؛ فهرستِ زبان‌ها (زبان‌های انتخاب‌شده‌ی کاربر اول).
/// هر زبان یک صفحه‌ی یک‌جا دارد که خط، تلفظ و قاعده‌ها را همه در جدول و کنارِ هم می‌آورد.
class StartHubPage extends ConsumerWidget {
  const StartHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final targets = ref.watch(languageSelectionProvider).targets;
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
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _header(AppThemeColorsExt c, String text) => Padding(
      padding: const EdgeInsets.only(top: 30),
      child: Text(text,
          style: TextStyle(
              color: c.ink, fontSize: 22, fontWeight: FontWeight.w900)),
    );

class _LangRow extends StatelessWidget {
  final String lang;
  final String ui;
  final bool mine;
  const _LangRow({
    required this.lang,
    required this.ui,
    required this.mine,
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
                const SizedBox(height: 3),
                Text(AlphaI18n.t(ui, 'hubRowDesc'),
                    style: TextStyle(color: c.inkSoft, fontSize: 12.5)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: c.gold,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(AlphaI18n.t(ui, 'startBtn'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

/// صفحه‌ی یک زبان: خط، صداها، قاعده‌های تلفظ و کلمه‌ها، همه یک‌جا و در جدول.
class StartPathPage extends ConsumerWidget {
  final String lang;
  const StartPathPage({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;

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
            if (kReference.containsKey(lang)) _header(c, 'بخش ۱: پایه'),
            StartPathContent(lang: lang),
            if (kReference.containsKey(lang)) ...[
              _header(c, 'بخش ۲: کامل (مرجع)'),
              ReferenceSection(lang: lang),
              _header(c, 'بخش ۳: تمرین'),
              ReferenceExercises(lang: lang),
            ],
          ],
        ),
      ),
    );
  }
}
