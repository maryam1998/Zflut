import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/supported_languages.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_i18n.dart';
import 'alphabet_table.dart';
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

/// قاعده‌های تلفظِ یک زبان: همه‌چیز در جدول؛ لمسِ کلمه صدایش را پخش می‌کند.
class PronunciationLangPage extends ConsumerWidget {
  final PLang lang;
  const PronunciationLangPage({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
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
            const SizedBox(height: 12),
            PronLangTables(lang: lang),
          ],
        ),
      ),
    );
  }
}

/// جدول‌های تلفظِ یک زبان (برای همه‌ی زبان‌ها):
///  ۱) جدولِ «حرف | شرط | صدا | مثال ...» (فقط زبان‌هایی که داده‌اش را دارند)
///  ۲) جدولِ «همه‌ی قاعده‌ها» که خودکار از قاعده‌های هر زبان ساخته می‌شود.
/// هم در صفحه‌ی «تلفظ و قاعده‌ها» و هم داخلِ صفحه‌ی یک‌جای هر زبان استفاده می‌شود.
class PronLangTables extends ConsumerWidget {
  final PLang lang;
  const PronLangTables({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final native = ref.watch(languageSelectionProvider).native;
    final textDir = dirOf(lang.lang);
    final fa = ui == 'fa';

    // 📋 جدولِ قواعدِ تلفظ: حرف | شرط | صدا | مثال | معنی | توضیح ساده برای کاربر
    Widget table(List<PTRow> rows) {
      final note = kPronTableNotes[lang.lang];
      return HopeCard(
        padding: const EdgeInsets.all(12),
        borderColor: c.gold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fa ? 'جدولِ تلفظ' : 'Pronunciation table',
                style: TextStyle(
                    color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(AlphaI18n.t(ui, 'pronHint'),
                style: TextStyle(color: c.inkSoft, fontSize: 12)),
            const SizedBox(height: 8),
            AlphaTable(
              headers: [
                fa ? 'حرف' : 'Letter',
                AlphaI18n.t(ui, 'ruleWhen'),
                AlphaI18n.t(ui, 'ruleSound'),
                fa ? 'مثال' : 'Example',
                AlphaI18n.t(ui, 'ruleMeaning'),
                AlphaI18n.t(ui, 'ruleWhy'),
              ],
              flex: const [1.1, 2.4, 1.6, 1.7, 1.7, 4],
              minWidth: 640,
              rows: [
                for (final r in rows)
                  [
                    ATCell(r.letter, ltr: true, size: 17, bold: true),
                    ATCell(r.cond(ui), size: 12.5),
                    ATCell(r.sound,
                        ltr: true,
                        size: 15,
                        bold: true,
                        color: c.gold,
                        sub: r.soundNote(ui)),
                    ATCell(r.example,
                        ltr: true,
                        size: 16,
                        bold: true,
                        speaker: true,
                        onTap: () => alphaSpeak(ref, r.example, lang.lang, card: true)),
                    ATCell(r.meaning(ui), size: 12.5),
                    ATCell(r.expl(ui), size: 12.5),
                  ],
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: 10),
              Text(fa ? note.$1 : note.$2,
                  style: TextStyle(
                      color: c.inkSoft, fontSize: 12.5, height: 1.7)),
            ],
          ],
        ),
      );
    }

    // 📋 جدولِ همه‌ی قاعده‌ها: حرف | قاعده | مثال‌ها (کلمه + تلفظ + معنی)
    Widget examples(PRule r) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in r.ex)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => alphaSpeak(ref, e.w, lang.lang, card: true),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.volume_up_rounded, color: c.teal, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Directionality(
                              textDirection: textDir,
                              child: Text(e.w,
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800)),
                            ),
                            for (final b in [wordBreakdown(lang.lang, e.w, e.ipa)]
                                .whereType<String>())
                              Directionality(
                                textDirection: textDir,
                                child: Text(b,
                                    style: TextStyle(
                                        color: c.teal,
                                        fontSize: 12.5,
                                        height: 1.4)),
                              ),
                            Text(e.ipa,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                    color: c.gold,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700)),
                            if (e.gloss.isNotEmpty)
                              TrText(e.gloss,
                                  to: native,
                                  style: TextStyle(
                                      color: c.inkSoft, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );

    Widget rulesTable() => HopeCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fa ? 'جدولِ قانون‌های صدا' : 'Sound rules table',
                  style: TextStyle(
                      color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(AlphaI18n.t(ui, 'pronHint'),
                  style: TextStyle(color: c.inkSoft, fontSize: 12)),
              const SizedBox(height: 8),
              AlphaTable(
                headers: [
                  fa ? 'حرف' : 'Letters',
                  fa ? 'قانون صدا' : 'Sound rule',
                  fa ? 'مثال‌ها (بزن تا بشنوی)' : 'Examples (tap to hear)',
                ],
                flex: const [1.3, 3.2, 4.4],
                minWidth: 540,
                rows: [
                  for (final r in lang.rules)
                    [
                      ATCell(r.letters,
                          ltr: true, size: 15, bold: true, color: c.gold),
                      ATCell('',
                          widget: (fa && r.fa != null)
                              ? Text(r.fa!,
                                  style: TextStyle(
                                      color: c.ink, fontSize: 12.5, height: 1.7))
                              : TrText(protectLetters(r.en),
                                  to: native,
                                  style: TextStyle(
                                      color: c.ink, fontSize: 12.5, height: 1.6))),
                      ATCell('', widget: examples(r)),
                    ],
                ],
              ),
            ],
          ),
        );

    final intro = kPronIntro[lang.lang];
    final introText = intro != null
        ? (fa ? intro.$1 : intro.$2)
        : (fa
            ? 'در این زبان، بعضی حروف بسته به جایشان در کلمه صدای متفاوتی می‌دهند. در جدولِ پایین ببین چرا.'
            : 'In this language, some letters make different sounds depending on where they are in a word. See why in the table below.');

    Widget knowCard() => HopeCard(
          borderColor: c.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.lightbulb_outline_rounded, color: c.gold, size: 20),
                const SizedBox(width: 8),
                Text(AlphaI18n.t(ui, 'knowTitle'),
                    style: TextStyle(
                        color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 6),
              for (var i = 1; i <= 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${fa ? ['۱', '۲', '۳', '۴'][i - 1] : '$i'}. ${AlphaI18n.t(ui, 'know$i')}',
                      style: TextStyle(
                          color: c.inkSoft, fontSize: 13, height: 1.7)),
                ),
            ],
          ),
        );

    // فقط یک جدول: اگر جدولِ دستیِ زبان هست همان؛ وگرنه جدولِ خودکارِ قانون‌های صدا.
    final Widget? main = kPronTables[lang.lang] != null
        ? table(kPronTables[lang.lang]!)
        : (lang.rules.isNotEmpty ? rulesTable() : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(introText,
            style: TextStyle(color: c.ink, fontSize: 14, height: 1.9)),
        const SizedBox(height: 10),
        knowCard(),
        if (main != null) ...[
          const SizedBox(height: 12),
          main,
        ],
      ],
    );
  }
}

/// حرف‌های تکِ داخلِ متنِ انگلیسیِ قانون (مثل i در «e, i, y») را در گیومه می‌گذارد
/// تا سیستمِ ترجمه آن‌ها را کلمه حساب نکند (مثلاً i ← «من»).
String protectLetters(String en) => en.replaceAllMapped(
    RegExp("(?<![A-Za-z_\u2019'\"/])([a-z])(?![A-Za-z_\u2019'\"/])"),
    (m) => m[1] == 'a' ? m[0]! : '"${m[1]}"');
