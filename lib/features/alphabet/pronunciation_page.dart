import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_i18n.dart';
import 'alphabet_widgets.dart';
import 'pronunciation_data.dart';
import 'pronunciation_table_data.dart';
import 'word_breakdown.dart';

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
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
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
              if (ui == 'fa' && r.fa != null)
                Text(r.fa!,
                    style: TextStyle(color: c.ink, fontSize: 14, height: 1.8))
              else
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
                            for (final b in [wordBreakdown(lang.lang, e.w, e.ipa)]
                                .whereType<String>())
                              Directionality(
                                textDirection: textDir,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2, bottom: 2),
                                  child: Text(b,
                                      style: TextStyle(
                                          color: c.teal, fontSize: 14, height: 1.5)),
                                ),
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

    // 📋 جدولِ قواعدِ تلفظ (حرف | شرط | صدا | مثال) + توضیحِ ساده زیرِ هر ردیف
    Widget table(List<PTRow> rows) {
      final note = kPronTableNotes[lang.lang];
      TextStyle head() => TextStyle(
          color: c.inkSoft, fontSize: 11.5, fontWeight: FontWeight.w800);
      Widget cell(int flex, Widget w) => Expanded(flex: flex, child: w);
      return HopeCard(
        padding: const EdgeInsets.all(12),
        borderColor: c.gold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ui == 'fa' ? 'جدولِ قواعدِ تلفظ' : 'Pronunciation table',
                style: TextStyle(
                    color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Row(children: [
              cell(2, Text(ui == 'fa' ? 'حرف' : 'Letter', style: head())),
              cell(4, Text(ui == 'fa' ? 'شرط' : 'Condition', style: head())),
              cell(2, Text(ui == 'fa' ? 'صدا' : 'Sound', style: head())),
              cell(4, Text(ui == 'fa' ? 'مثال' : 'Example', style: head())),
            ]),
            Divider(color: c.cardBorder, height: 14),
            for (final r in rows) ...[
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => alphaSpeak(ref, r.example, lang.lang),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        cell(
                            2,
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(r.letter,
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800)),
                            )),
                        cell(
                            4,
                            Padding(
                              padding: const EdgeInsets.only(left: 4, right: 4),
                              child: Text(r.cond(ui),
                                  style: TextStyle(
                                      color: c.ink, fontSize: 12.5, height: 1.5)),
                            )),
                        cell(
                            2,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.sound,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                        color: c.gold,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                                if (r.soundNote(ui).isNotEmpty)
                                  Text(r.soundNote(ui),
                                      style: TextStyle(
                                          color: c.inkSoft, fontSize: 11)),
                              ],
                            )),
                        cell(
                            4,
                            Row(children: [
                              Icon(Icons.volume_up_rounded,
                                  color: c.teal, size: 18),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(r.example,
                                          style: TextStyle(
                                              color: c.ink,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    Text(r.meaning(ui),
                                        style: TextStyle(
                                            color: c.inkSoft, fontSize: 11.5)),
                                  ],
                                ),
                              ),
                            ])),
                      ]),
                ),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 2, bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: c.teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(r.expl(ui),
                    style: TextStyle(color: c.ink, fontSize: 13, height: 1.7)),
              ),
              Divider(color: c.cardBorder, height: 14),
            ],
            if (note != null)
              Text(ui == 'fa' ? note.$1 : note.$2,
                  style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.7)),
          ],
        ),
      );
    }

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
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            Text(AlphaI18n.t(ui, 'pronHint'),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.7)),
            if (kPronTables[lang.lang] != null) ...[
              const SizedBox(height: 12),
              table(kPronTables[lang.lang]!),
            ],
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
