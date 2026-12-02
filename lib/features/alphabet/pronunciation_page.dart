import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_i18n.dart';
import 'alphabet_widgets.dart';
import 'pronunciation_data.dart';

/// «تلفظ و قاعده‌ها»: فهرستِ زبان‌ها؛ زبان‌های انتخاب‌شده‌ی کاربر بالاتر می‌آیند.
class PronunciationHomePage extends ConsumerWidget {
  const PronunciationHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final targets = ref.watch(languageSelectionProvider).targets;
    final langs = [...kPronLangs];
    langs.sort((a, b) =>
        (targets.contains(a.lang) ? 0 : 1).compareTo(targets.contains(b.lang) ? 0 : 1));

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(AlphaI18n.t(ui, 'pronTitle')),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(AlphaI18n.t(ui, 'pronIntro'),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7)),
            for (final l in langs) ...[
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(builder: (_) => PronunciationLangPage(lang: l)),
                ),
                child: HopeCard(
                  borderColor: targets.contains(l.lang) ? c.gold : null,
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(langDisplayName(context, l.lang),
                              style: TextStyle(
                                  color: c.ink, fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                              AlphaI18n.t(ui, 'rulesCount')
                                  .replaceAll('{n}', '${l.rules.length}'),
                              style: TextStyle(color: c.inkSoft, fontSize: 12)),
                        ],
                      ),
                    ),
                    if (targets.contains(l.lang))
                      Container(
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                            color: c.gold, borderRadius: BorderRadius.circular(8)),
                        child: Text(AlphaI18n.t(ui, 'yours'),
                            style: TextStyle(
                                color: c.headerTo,
                                fontSize: 10,
                                fontWeight: FontWeight.w800)),
                      ),
                    Icon(Icons.chevron_right_rounded, color: c.inkSoft),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// قاعده‌های تلفظِ یک زبان: هر قاعده با کلمه‌های نمونه؛ لمسِ کلمه صدایش را پخش می‌کند.
class PronunciationLangPage extends ConsumerWidget {
  final PLang lang;
  const PronunciationLangPage({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final native = ref.watch(languageSelectionProvider).native;
    final textDir = dirOf(lang.lang);

    Widget rule(PRule r) => HopeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.gold.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Directionality(
                  textDirection: textDir,
                  child: Text(r.letters,
                      style: TextStyle(
                          color: c.ink, fontSize: 20, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 10),
              TrText(r.en,
                  to: native,
                  style: TextStyle(color: c.ink, fontSize: 14, height: 1.6)),
              const SizedBox(height: 8),
              for (final e in r.ex)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => alphaSpeak(ref, e.w, lang.lang),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Icon(Icons.volume_up_rounded, color: c.teal, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Directionality(
                              textDirection: textDir,
                              child: Text(e.w,
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700)),
                            ),
                            Text(e.ipa,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(color: c.inkSoft, fontSize: 13)),
                            if (e.gloss.isNotEmpty)
                              TrText(e.gloss,
                                  to: native,
                                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(langDisplayName(context, lang.lang)),
      ),
      body: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(AlphaI18n.t(ui, 'pronHint'),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7)),
            for (final r in lang.rules) ...[
              const SizedBox(height: 12),
              rule(r),
            ],
          ],
        ),
      ),
    );
  }
}
