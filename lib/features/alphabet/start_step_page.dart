import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/language_selection_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../tabs/_hope_panel.dart' show HopeCard, uiContentDirection;
import 'alphabet_data.dart';
import 'alphabet_i18n.dart';
import 'alphabet_script_page.dart';
import 'alphabet_table.dart';
import 'alphabet_widgets.dart';
import 'pronunciation_data.dart';
import 'pronunciation_page.dart';
import 'start_five_steps.dart';
import 'start_path_data.dart';
import 'start_path_progress.dart';

/// یک قدم از مسیر: «چرا؟» ← محتوا (بشنو/تمرین کن) ← «انجام شد».
class StartStepPage extends ConsumerWidget {
  final String lang;
  final PStep step;
  final int index;
  final int total;
  const StartStepPage({
    super.key,
    required this.lang,
    required this.step,
    required this.index,
    required this.total,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final done = ref.watch(startPathDoneProvider).contains('$lang|${step.id}');

    return Scaffold(
      backgroundColor: c.paper,
      appBar: AppBar(
        backgroundColor: c.headerFrom,
        foregroundColor: c.headerText,
        title: Text(AlphaI18n.t(ui, 'stepOf')
            .replaceAll('{i}', '${index + 1}')
            .replaceAll('{n}', '$total')),
      ),
      body: StartLangScope(
        lang: lang,
        child: Directionality(
        textDirection: uiContentDirection(context),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            Text(step.title(ui),
                style: TextStyle(
                    color: c.ink, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            HopeCard(
              borderColor: c.gold,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, color: c.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AlphaI18n.t(ui, 'why'),
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(step.why(ui),
                            style: TextStyle(
                                color: c.inkSoft, fontSize: 13, height: 1.7)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (final b in step.blocks) ...[
              const SizedBox(height: 14),
              _Block(block: b, ui: ui),
            ],
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: done ? c.teal : c.gold,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: Icon(done ? Icons.check_circle : Icons.check_rounded),
                label: Text(
                    AlphaI18n.t(ui, done ? 'stepDone' : 'markDone'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                onPressed: () {
                  ref
                      .read(startPathDoneProvider.notifier)
                      .set(lang, step.id, !done);
                  if (!done) Navigator.of(context).maybePop();
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Block extends ConsumerWidget {
  final PBlock block;
  final String ui;
  const _Block({required this.block, required this.ui});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    switch (block.kind) {
      case PKind.text:
        return HopeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (block.head(ui).isNotEmpty) ...[
                Text(block.head(ui),
                    style: TextStyle(
                        color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
              ],
              Text(block.body(ui),
                  style: TextStyle(color: c.ink, fontSize: 14, height: 1.9)),
            ],
          ),
        );
      case PKind.audio:
        return _AudioTable(block: block, ui: ui);
      case PKind.tones:
        return const _ToneDiagram();
      case PKind.toneQuiz:
        return const _ToneQuiz();
      case PKind.build:
        return _WordBuilder(block: block, ui: ui);
      case PKind.table:
        return _ItemTable(block: block, ui: ui);
      case PKind.script:
        AScript? s;
        for (final x in kAlphabetScripts) {
          if (x.id == block.ref) s = x;
        }
        if (s == null) return const SizedBox.shrink();
        return _ScriptTable(script: s, ui: ui);
      case PKind.rules:
        PLang? p;
        for (final x in kPronLangs) {
          if (x.lang == block.ref) p = x;
        }
        if (p == null) return const SizedBox.shrink();
        return PronLangTables(lang: p);
    }
  }
}

class _LinkButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _LinkButton(
      {required this.icon, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.gold),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Icon(icon, color: c.gold, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: c.ink, fontSize: 14, fontWeight: FontWeight.w700)),
          ),
          Icon(Icons.chevron_right_rounded, color: c.inkSoft),
        ]),
      ),
    );
  }
}

/// سلولِ «نماد/کلمه» با آیکنِ بلندگو؛ برای زبان‌های راست‌به‌چپ جهتِ متن درست می‌ماند.
ATCell _symbolCell(
    WidgetRef ref, Color ink, String text, String lang, double size,
    {String sub = '', String? say}) {
  void speak() => alphaSpeak(ref, say ?? text, lang, card: true);
  if (dirOf(lang) == TextDirection.rtl) {
    return ATCell('',
        speaker: true,
        sub: sub,
        onTap: speak,
        widget: Directionality(
          textDirection: TextDirection.rtl,
          child: Text(text,
              style: TextStyle(
                  color: ink,
                  fontSize: size,
                  height: 1.5,
                  fontWeight: FontWeight.w800)),
        ));
  }
  return ATCell(text,
      ltr: true,
      size: size,
      bold: true,
      speaker: true,
      sub: sub,
      onTap: speak);
}

// ───────────────────────── جدولِ بلوکِ «بشنو» ─────────────────────────
// ستون‌ها: متن | خوانش | معنی | توضیح. ستونی که در همه‌ی ردیف‌ها خالی است نمایش داده نمی‌شود.

class _AudioTable extends ConsumerWidget {
  final PBlock block;
  final String ui;
  const _AudioTable({required this.block, required this.ui});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final lang = StartLangScope.of(context);
    final fa = ui == 'fa';
    final items = block.items;
    String meaning(PItem e) => fa ? e.fa : e.en;
    String tip(PItem e) => fa ? e.tipFa : e.tipEn;
    final hasRoman = items.any((e) => e.roman.isNotEmpty);
    final hasMeaning = items.any((e) => meaning(e).isNotEmpty);
    final hasTip = items.any((e) => tip(e).isNotEmpty);

    final headers = <String>[
      fa ? 'متن' : 'Text',
      if (hasRoman) fa ? 'خوانش' : 'Reading',
      if (hasMeaning) fa ? 'معنی' : 'Meaning',
      if (hasTip) fa ? 'توضیح ساده برای کاربر' : 'Simple explanation',
    ];
    final flex = <double>[
      1.8,
      if (hasRoman) 1.8,
      if (hasMeaning) 1.8,
      if (hasTip) 4,
    ];
    final minWidth = 150.0 + (headers.length - 1) * 120.0;

    return HopeCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(block.head(ui),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(AlphaI18n.t(ui, 'tapToHear'),
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
          if (block.body(ui).isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(block.body(ui),
                style: TextStyle(color: c.inkSoft, fontSize: 12.5, height: 1.7)),
          ],
          const SizedBox(height: 8),
          AlphaTable(
            headers: headers,
            flex: flex,
            minWidth: minWidth,
            rows: [
              for (final it in items)
                [
                  _symbolCell(ref, c.ink, it.text, lang, 20),
                  if (hasRoman)
                    ATCell(it.roman,
                        ltr: true, size: 14, bold: true, color: c.gold),
                  if (hasMeaning) ATCell(meaning(it), size: 13),
                  if (hasTip) ATCell(tip(it), size: 12.5),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── جدولِ حرف‌های یک خط ─────────────────────────
// برای هر گروهِ حرف‌ها یک جدول: حرف | خوانش | کلمه‌ی نمونه | معنی. پایینش دکمه‌ی تمرین‌ها.

class _ScriptTable extends ConsumerWidget {
  final AScript script;
  final String ui;
  const _ScriptTable({required this.script, required this.ui});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final fa = ui == 'fa';
    final native = ref.watch(languageSelectionProvider).native;

    Widget group(AGroup g) {
      final hasWord = g.chars.any((x) => x.hasWord);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(g.title(ui),
                style: TextStyle(
                    color: c.inkSoft, fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          AlphaTable(
            headers: [
              fa ? 'حرف' : 'Letter',
              fa ? 'خوانش' : 'Sound',
              if (hasWord) fa ? 'کلمه‌ی نمونه' : 'Example word',
              if (hasWord) fa ? 'معنی' : 'Meaning',
            ],
            flex: [1.4, 1.4, if (hasWord) 2.4, if (hasWord) 2],
            minWidth: hasWord ? 440 : 260,
            rows: [
              for (final ch in g.chars)
                [
                  _symbolCell(ref, c.ink, ch.g, script.lang, 24, say: ch.say),
                  ATCell(ch.r, ltr: true, size: 14, bold: true, color: c.gold),
                  if (hasWord)
                    ch.hasWord
                        ? _symbolCell(ref, c.ink, ch.w!, script.lang, 17,
                            sub: ch.wr ?? '')
                        : const ATCell(''),
                  if (hasWord)
                    ch.hasWord && (ch.we ?? '').isNotEmpty
                        ? ATCell('',
                            widget: TrText(ch.we!,
                                to: native,
                                style: TextStyle(color: c.ink, fontSize: 12.5)))
                        : const ATCell(''),
                ],
            ],
          ),
        ],
      );
    }

    return HopeCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(script.name(ui),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(AlphaI18n.t(ui, 'tapToHear'),
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
          for (final g in script.groups) group(g),
          const SizedBox(height: 12),
          _LinkButton(
            icon: Icons.translate_rounded,
            text: '${AlphaI18n.t(ui, 'practice')}: ${script.name(ui)}',
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                  builder: (_) => AlphabetScriptPage(script: script)),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── موتورِ ساخت کلمه ─────────────────────────
// قاعده (برای همه‌ی زبان‌ها یکی است): کاربر واحدها را از چپ به راست می‌چیند.
// اگر ترکیب در لیستِ کلمه‌ها بود ← درست (صدا پخش می‌شود)؛ وگرنه ← «این ترکیب معنی ندارد».

const Map<String, Map<String, String>> _kBuildI18n = {
  'hint': {
    'fa': 'حالا دو کاراکتر را کنار هم بگذار. کاشی‌ها را از چپ به راست بزن.',
    'en': 'Tap the tiles in order, left to right, to build a word.',
  },
  'one': {
    'fa': 'یک کاراکتر. کاراکترِ بعدی را اضافه کن.',
    'en': 'One character. Add the next one.',
  },
  'ok': {
    'fa': 'درسته! این یک کلمه است',
    'en': 'Correct! This is a word',
  },
  'no': {
    'fa': 'این ترکیب معنی ندارد. دوباره امتحان کن.',
    'en': 'This combination has no meaning. Try again.',
  },
  'found': {
    'fa': 'کلمه‌های پیدا‌شده',
    'en': 'Words found',
  },
  'undo': {'fa': 'پاک کردنِ آخری', 'en': 'Undo'},
  'clear': {'fa': 'همه را پاک کن', 'en': 'Clear'},
  'listen': {'fa': 'بشنو', 'en': 'Listen'},
  'done': {
    'fa': 'آفرین! همه‌ی کلمه‌ها را پیدا کردی.',
    'en': 'Well done! You found every word.',
  },
};

String _bt(String ui, String k) =>
    (_kBuildI18n[k]?[ui] ?? _kBuildI18n[k]?['en'] ?? k);

class _WordBuilder extends ConsumerStatefulWidget {
  final PBlock block;
  final String ui;
  const _WordBuilder({required this.block, required this.ui});

  @override
  ConsumerState<_WordBuilder> createState() => _WordBuilderState();
}

class _WordBuilderState extends ConsumerState<_WordBuilder> {
  final List<PItem> _picked = <PItem>[];
  final Set<String> _found = <String>{};

  String get _joined => _picked.map((e) => e.text).join();

  PWord? get _hit {
    if (_picked.length < 2) return null;
    final t = _joined;
    for (final w in widget.block.words) {
      if (w.text == t) return w;
    }
    return null;
  }

  void _add(PItem it) {
    final lang = StartLangScope.of(context);
    setState(() => _picked.add(it));
    final w = _hit;
    if (w != null) {
      setState(() => _found.add(w.text));
      alphaSpeak(ref, w.text, lang);
    } else if (_picked.length == 1) {
      alphaSpeak(ref, it.text, lang);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = widget.ui;
    final b = widget.block;
    final lang = StartLangScope.of(context);
    final hit = _hit;
    final bad = _picked.length >= 2 && hit == null;
    final allDone = b.words.isNotEmpty && _found.length >= b.words.length;

    final Color border = hit != null ? c.teal : (bad ? c.rose : c.cardBorder);
    final Color fill = hit != null
        ? c.teal.withOpacity(0.12)
        : (bad ? c.rose.withOpacity(0.10) : c.surface);

    String status;
    Color statusColor = c.inkSoft;
    if (hit != null) {
      final m = ui == 'fa' ? hit.fa : hit.en;
      final n = ui == 'fa' ? hit.noteFa : hit.noteEn;
      status = '${_bt(ui, 'ok')}: ${hit.roman} = $m' + (n.isEmpty ? '' : '\n$n');
      statusColor = c.teal;
    } else if (bad) {
      status = _bt(ui, 'no');
      statusColor = c.rose;
    } else if (_picked.length == 1) {
      final it = _picked.first;
      final m = ui == 'fa' ? it.fa : it.en;
      final tp = ui == 'fa' ? it.tipFa : it.tipEn;
      status = '${it.roman} = $m' +
          (tp.isEmpty ? '' : '\n$tp') +
          '\n${_bt(ui, 'one')}';
    } else {
      status = _bt(ui, 'hint');
    }

    return HopeCard(
      borderColor: c.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.extension_rounded, color: c.gold, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(b.head(ui),
                  style: TextStyle(
                      color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ]),
          if (b.body(ui).isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(b.body(ui),
                style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.8)),
          ],
          const SizedBox(height: 12),
          // جای چیدنِ کلمه (همیشه چپ ← راست)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: fill,
                border: Border.all(color: border, width: 1.5),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: _picked.isEmpty
                  ? Icon(Icons.touch_app_rounded,
                      color: c.inkSoft.withOpacity(0.5), size: 28)
                  : Text(_joined,
                      style: TextStyle(
                          color: c.ink,
                          fontSize: 38,
                          fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 8),
          Text(status,
              style: TextStyle(
                  color: statusColor,
                  fontSize: 13.5,
                  height: 1.6,
                  fontWeight: hit != null || bad
                      ? FontWeight.w800
                      : FontWeight.w500)),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final it in b.items)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _add(it),
                    child: Container(
                      width: 72,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border.all(color: c.cardBorder),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(children: [
                        Text(it.text,
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 26,
                                fontWeight: FontWeight.w700)),
                        Text(it.roman,
                            style: TextStyle(
                                color: c.gold,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(ui == 'fa' ? it.fa : it.en,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(color: c.inkSoft, fontSize: 11)),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _picked.isEmpty
                    ? null
                    : () => setState(() => _picked.removeLast()),
                icon: const Icon(Icons.backspace_outlined, size: 18),
                label: Text(_bt(ui, 'undo'),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _picked.isEmpty ? null : () => setState(_picked.clear),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(_bt(ui, 'clear'),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ]),
          if (b.words.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('${_bt(ui, 'found')}: ${_found.length} / ${b.words.length}',
                style: TextStyle(
                    color: c.ink, fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in b.words)
                  if (_found.contains(w.text))
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => alphaSpeak(ref, w.text, lang, card: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.teal.withOpacity(0.12),
                          border: Border.all(color: c.teal),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.volume_up_rounded,
                              color: c.teal, size: 16),
                          const SizedBox(width: 6),
                          Text(w.text,
                              style: TextStyle(
                                  color: c.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 6),
                          Text(ui == 'fa' ? w.fa : w.en,
                              style:
                                  TextStyle(color: c.inkSoft, fontSize: 12)),
                        ]),
                      ),
                    ),
              ],
            ),
            if (allDone) ...[
              const SizedBox(height: 8),
              Text(_bt(ui, 'done'),
                  style: TextStyle(
                      color: c.teal, fontSize: 13, fontWeight: FontWeight.w800)),
            ],
          ],
        ],
      ),
    );
  }
}


// ───────────────────────── جدولِ کاراکترها / کلمه‌ها ─────────────────────────

// ───────────────────────── جدولِ نشانه‌ها (ژاپنی / اسپانیایی) ─────────────────────────
// ستون‌ها: نشانه | صدا | مثال (لمس = شنیدن) | معنی. مثال در tipFa/tipEn: «مثال|خوانش|معنی|صدا».

class _SignTable extends ConsumerWidget {
  final PBlock block;
  final String ui;
  const _SignTable({required this.block, required this.ui});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final lang = StartLangScope.of(context);
    final fa = ui == 'fa';
    List<String> parts(PItem it) {
      final p = (fa ? it.tipFa : it.tipEn).split('|');
      while (p.length < 4) {
        p.add('');
      }
      return p;
    }

    return HopeCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(block.head(ui),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(AlphaI18n.t(ui, 'tapToHear'),
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
          const SizedBox(height: 8),
          AlphaTable(
            headers: [
              fa ? 'نشانه' : 'Sign',
              fa ? 'صدا' : 'Sound',
              fa ? 'مثال' : 'Example',
              fa ? 'معنی' : 'Meaning',
            ],
            flex: const [1.3, 1.6, 2.4, 2],
            minWidth: 460,
            rows: [
              for (final it in block.items)
                () {
                  final p = parts(it);
                  return [
                    _symbolCell(ref, c.ink, it.text, lang, 24,
                        say: lang == 'ja' ? null : p[0]),
                    ATCell(p[3].isNotEmpty ? p[3] : it.roman,
                        size: 14, bold: true, color: c.gold),
                    ATCell(p[0],
                        ltr: true,
                        size: 17,
                        bold: true,
                        speaker: true,
                        sub: p[1],
                        onTap: () => alphaSpeak(ref, p[0], lang, card: true)),
                    ATCell(p[2], size: 13),
                  ];
                }(),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemTable extends ConsumerWidget {
  final PBlock block;
  final String ui;
  const _ItemTable({required this.block, required this.ui});

  /// فهرستِ کاراکترهای تک‌حرفیِ یک مسیر (برای ستونِ «ساختار» در جدولِ کلمه‌ها).
  static final Map<String, Map<String, PItem>> _charCache = {};
  static Map<String, PItem> _chars(String lang) {
    return _charCache.putIfAbsent(lang, () {
      final out = <String, PItem>{};
      for (final st in pathFor(lang)) {
        for (final b in st.blocks) {
          for (final it in b.items) {
            if (it.text.runes.length == 1 && !out.containsKey(it.text)) {
              out[it.text] = it;
            }
          }
        }
      }
      return out;
    });
  }

  /// «火 (آتش) + 车 (وسیله)»؛ اگر یکی از کاراکترها پیدا نشد، خالی برمی‌گردد.
  static String _structure(String lang, PItem w, bool fa) {
    final idx = _chars(lang);
    final parts = <String>[];
    for (final r in w.text.runes) {
      final ch = String.fromCharCode(r);
      final it = idx[ch];
      if (it == null) return '';
      parts.add('$ch (${fa ? it.fa : it.en})');
    }
    return parts.length < 2 ? '' : parts.join(' + ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (block.ref == 'sign') return _SignTable(block: block, ui: ui);
    final c = context.appColors;
    final lang = StartLangScope.of(context);
    final isWord = block.ref == 'word';
    final fa = ui == 'fa';
    final structure = <String>[
      if (isWord) for (final it in block.items) _structure(lang, it, fa),
    ];
    final hasStructure = structure.any((e) => e.isNotEmpty);
    final headers = [
      fa ? (isWord ? 'کلمه' : 'کاراکتر') : (isWord ? 'Word' : 'Character'),
      fa ? 'پین‌یین' : 'Pinyin',
      fa ? 'معنی' : 'Meaning',
      if (hasStructure) fa ? 'ساختار (کاراکتر ۱ + کاراکتر ۲)' : 'Structure (char 1 + char 2)',
      fa ? 'توضیح ساده برای کاربر' : 'Simple explanation',
    ];
    return HopeCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(block.head(ui),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(AlphaI18n.t(ui, 'tapToHear'),
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
          const SizedBox(height: 8),
          AlphaTable(
            headers: headers,
            flex: [1.5, 1.4, 1.6, if (hasStructure) 2.4, 4],
            minWidth: hasStructure ? 600 : 470,
            rows: [
              for (var i = 0; i < block.items.length; i++)
                [
                  ATCell(block.items[i].text,
                      ltr: true,
                      size: isWord ? 20 : 24,
                      bold: true,
                      speaker: true,
                      onTap: () => alphaSpeak(ref, block.items[i].text, lang, card: true)),
                  ATCell(block.items[i].roman,
                      ltr: true, size: 14, bold: true, color: c.gold),
                  ATCell(fa ? block.items[i].fa : block.items[i].en, size: 13),
                  if (hasStructure) ATCell(structure[i], size: 12.5),
                  ATCell(fa ? block.items[i].tipFa : block.items[i].tipEn,
                      size: 12.5),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── صفحه‌ی یک‌جای هر زبان ─────────────────────────
// همه‌ی قدم‌های یک زبان پشتِ هم، بدونِ قدم‌به‌قدم و بدونِ «انجام شد»؛ هر چیز که جدول می‌شود، جدول است.

/// عنوان‌هایی از متن‌های راهنما که فقط به «قدم‌ها» اشاره می‌کنند و در صفحه‌ی یک‌جا معنی ندارند.
const Set<String> _kStepOnlyTexts = {'The 8-step map', 'The order', 'What next'};

String _num(String ui, int n) {
  if (ui != 'fa') return '$n';
  const d = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return '$n'.split('').map((e) => d[int.parse(e)]).join();
}

class StartPathContent extends ConsumerWidget {
  final String lang;
  const StartPathContent({super.key, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final seenScripts = <String>{};
    final seenRules = <String>{};
    final children = <Widget>[];
    var n = 0;

    for (final step in fiveSteps(lang)) {
      final blocks = <Widget>[];
      final pool = <PItem>[];
      for (final b in step.blocks) {
        if (b.kind == PKind.text && _kStepOnlyTexts.contains(b.headEn)) continue;
        if (b.kind == PKind.script && !seenScripts.add(b.ref)) continue;
        if (b.kind == PKind.rules && !seenRules.add(b.ref)) continue;
        if (b.kind == PKind.audio || b.kind == PKind.table) pool.addAll(b.items);
        blocks.add(const SizedBox(height: 12));
        blocks.add(_Block(block: b, ui: ui));
      }
      if (blocks.isEmpty) continue;
      n++;
      children.add(const SizedBox(height: 26));
      final done =
          ref.watch(startPathDoneProvider).contains('$lang|${step.id}');
      children.add(Row(children: [
        Expanded(
          child: Text(
              AlphaI18n.t(ui, 'stepLabel').replaceAll('{n}', _num(ui, n)),
              style: TextStyle(
                  color: c.gold, fontSize: 13, fontWeight: FontWeight.w800)),
        ),
        // ✓ وضعیتِ قدم (اختیاری؛ هیچ قدمی قفل نیست)
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(
              done ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: done ? c.teal : c.inkSoft),
          onPressed: () => ref
              .read(startPathDoneProvider.notifier)
              .set(lang, step.id, !done),
        ),
      ]));
      children.add(const SizedBox(height: 2));
      children.add(Text(step.title(ui),
          style: TextStyle(
              color: c.ink, fontSize: 20, fontWeight: FontWeight.w800)));
      children.add(const SizedBox(height: 4));
      children.add(Text(step.why(ui),
          style: TextStyle(color: c.inkSoft, fontSize: 13, height: 1.8)));
      children.addAll(blocks);
      final quiz = _StepQuiz.pool(pool);
      if (quiz.length >= 3) {
        children.add(const SizedBox(height: 12));
        children.add(_StepQuiz(
            key: ValueKey('quiz|$lang|$n'), items: quiz, listen: n == 1));
      }
    }

    return StartLangScope(
      lang: lang,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

// ───────────────────────── تمرینِ سه‌گزینه‌ای بعد از هر قدم ─────────────────────────
// از خودِ ردیف‌های جدولِ همان قدم ساخته می‌شود؛ پس برای همه‌ی زبان‌ها کار می‌کند.
// قدم ۱: صدا را می‌شنوی و یکی از سه متن را انتخاب می‌کنی. قدم‌های دیگر: متن را می‌بینی و
// معنی (یا اگر معنی نبود، خوانش) را انتخاب می‌کنی.

class _StepQuiz extends ConsumerStatefulWidget {
  final List<PItem> items;
  final bool listen;
  const _StepQuiz({super.key, required this.items, required this.listen});

  /// ردیف‌های یکتا (بر اساس متن) با حداقلِ اطلاعاتِ لازم برای ساختنِ سؤال.
  static List<PItem> pool(List<PItem> all) {
    final seen = <String>{};
    final out = <PItem>[];
    for (final it in all) {
      if (it.text.isEmpty || !seen.add(it.text)) continue;
      out.add(it);
    }
    return out;
  }

  @override
  ConsumerState<_StepQuiz> createState() => _StepQuizState();
}

class _StepQuizState extends ConsumerState<_StepQuiz> {
  final math.Random _rnd = math.Random();
  late PItem _target;
  late List<String> _options;
  late String _answer;
  late String _kind; // hear | mean | read
  int? _picked;
  bool _started = false;

  String _meaning(PItem e, String ui) => ui == 'fa' ? e.fa : e.en;

  void _next(String ui, String lang) {
    final items = widget.items;
    String kind;
    if (widget.listen) {
      kind = 'hear';
    } else {
      final withMeaning = items.where((e) => _meaning(e, ui).isNotEmpty).toList();
      final distinct = withMeaning.map((e) => _meaning(e, ui)).toSet();
      kind = distinct.length >= 3 ? 'mean' : 'read';
    }
    String valueOf(PItem e) => kind == 'hear'
        ? e.text
        : kind == 'mean'
            ? _meaning(e, ui)
            : e.roman;
    final candidates = items.where((e) => valueOf(e).isNotEmpty).toList();
    final distinctVals = candidates.map(valueOf).toSet();
    if (distinctVals.length < 3) {
      setState(() => _started = false);
      return;
    }
    final target = candidates[_rnd.nextInt(candidates.length)];
    final answer = valueOf(target);
    final opts = <String>{answer};
    var guard = 0;
    while (opts.length < 3 && guard++ < 200) {
      opts.add(valueOf(candidates[_rnd.nextInt(candidates.length)]));
    }
    final list = opts.toList()..shuffle(_rnd);
    setState(() {
      _target = target;
      _answer = answer;
      _options = list;
      _kind = kind;
      _picked = null;
      _started = true;
    });
    if (kind == 'hear') alphaSpeak(ref, target.text, lang);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final lang = StartLangScope.of(context);
    final rtl = dirOf(lang) == TextDirection.rtl;

    Widget bigButton(IconData icon, String label, VoidCallback f) => SizedBox(
          height: 44,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: c.gold,
              foregroundColor: Colors.white,
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(icon),
            label: Text(label,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            onPressed: f,
          ),
        );

    Widget body;
    if (!_started) {
      body = bigButton(Icons.play_arrow_rounded, AlphaI18n.t(ui, 'quizStart').replaceAll(RegExp(r'\s*\(.*\)'), ''),
          () => _next(ui, lang));
    } else {
      final String q = AlphaI18n.t(
          ui, _kind == 'hear' ? 'quizHear' : (_kind == 'mean' ? 'quizMean' : 'quizRead'));
      Widget option(int i) {
        final o = _options[i];
        Color border = c.cardBorder;
        Color fill = c.surface;
        if (_picked != null) {
          if (o == _answer) {
            border = c.teal;
            fill = c.teal.withOpacity(0.14);
          } else if (i == _picked) {
            border = c.rose;
            fill = c.rose.withOpacity(0.12);
          }
        }
        final isText = _kind == 'hear';
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_picked != null) return;
            setState(() => _picked = i);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(color: border, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Directionality(
              textDirection: (isText && rtl) ? TextDirection.rtl : TextDirection.ltr,
              child: Text(o,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: c.ink,
                      fontSize: isText ? 22 : 15,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        );
      }

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_kind == 'hear')
            bigButton(Icons.volume_up_rounded, AlphaI18n.t(ui, 'again'),
                () => alphaSpeak(ref, _target.text, lang))
          else
            InkWell(
              onTap: () => alphaSpeak(ref, _target.text, lang),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.volume_up_rounded, color: c.teal, size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Directionality(
                      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(_target.text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 28,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Text(q,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.ink, fontSize: 14)),
          const SizedBox(height: 8),
          for (var i = 0; i < _options.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            option(i),
          ],
          if (_picked != null) ...[
            const SizedBox(height: 10),
            Text(
              _options[_picked!] == _answer
                  ? AlphaI18n.t(ui, 'ok')
                  : '${AlphaI18n.t(ui, 'no')} $_answer',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: _options[_picked!] == _answer ? c.teal : c.rose,
                  fontSize: 14,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            bigButton(Icons.arrow_forward_rounded, AlphaI18n.t(ui, 'quizNext'),
                () => _next(ui, lang)),
          ],
        ],
      );
    }

    return HopeCard(
      borderColor: c.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AlphaI18n.t(ui, 'practice'),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }
}

/// کدِ زبانِ مسیر را به ویجت‌های داخلِ قدم می‌رساند (برای پخشِ صدا با زبانِ درست).
class StartLangScope extends InheritedWidget {
  final String lang;
  const StartLangScope({super.key, required this.lang, required super.child});

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StartLangScope>()?.lang ??
      'zh';

  @override
  bool updateShouldNotify(StartLangScope old) => old.lang != lang;
}

// ───────────────────────── آهنگ‌های چینی: نمودار ─────────────────────────

const List<String> _kToneWords = ['妈', '麻', '马', '骂'];
const List<String> _kTonePinyin = ['mā', 'má', 'mǎ', 'mà'];

class _ToneDiagram extends ConsumerWidget {
  const _ToneDiagram();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final meanings = ui == 'fa'
        ? const ['مامان', 'کنف', 'اسب', 'دشنام دادن']
        : const ['mom', 'hemp', 'horse', 'to scold'];
    return HopeCard(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => alphaSpeak(ref, _kToneWords[i], 'zh'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 64,
                          child: CustomPaint(
                              painter: _TonePainter(i, c.teal, c.cardBorder)),
                        ),
                        const SizedBox(height: 6),
                        Text(_kToneWords[i],
                            style: TextStyle(
                                color: c.ink,
                                fontSize: 24,
                                fontWeight: FontWeight.w700)),
                        Text(_kTonePinyin[i],
                            style: TextStyle(
                                color: c.gold,
                                fontSize: 15,
                                fontWeight: FontWeight.w800)),
                        Text(meanings[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.inkSoft, fontSize: 11.5)),
                        const SizedBox(height: 2),
                        Icon(Icons.volume_up_rounded, color: c.teal, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TonePainter extends CustomPainter {
  final int tone; // 0..3
  final Color line;
  final Color grid;
  _TonePainter(this.tone, this.line, this.grid);

  // نقطه‌ها: x از ۰ تا ۱ ، y از ۰ (بالا) تا ۱ (پایین)
  static const List<List<Offset>> _pts = [
    [Offset(0, 0.12), Offset(1, 0.12)],
    [Offset(0, 0.62), Offset(1, 0.12)],
    [Offset(0, 0.38), Offset(0.4, 0.92), Offset(1, 0.3)],
    [Offset(0, 0.08), Offset(1, 0.92)],
  ];

  @override
  void paint(Canvas canvas, Size s) {
    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final y in [0.12, 0.5, 0.92]) {
      canvas.drawLine(Offset(0, s.height * y), Offset(s.width, s.height * y), g);
    }
    final p = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pts = _pts[tone];
    final path = Path()
      ..moveTo(pts.first.dx * s.width * 0.9 + s.width * 0.05,
          pts.first.dy * s.height);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx * s.width * 0.9 + s.width * 0.05, o.dy * s.height);
    }
    canvas.drawPath(path, p);
    final e = pts.last;
    canvas.drawCircle(
        Offset(e.dx * s.width * 0.9 + s.width * 0.05, e.dy * s.height),
        4.5,
        Paint()..color = line);
  }

  @override
  bool shouldRepaint(_TonePainter old) => old.tone != tone;
}

// ───────────────────────── آزمونِ گوشیِ آهنگ‌ها ─────────────────────────

class _ToneQuiz extends ConsumerStatefulWidget {
  const _ToneQuiz();

  @override
  ConsumerState<_ToneQuiz> createState() => _ToneQuizState();
}

class _ToneQuizState extends ConsumerState<_ToneQuiz> {
  static const int _rounds = 5;
  final math.Random _rnd = math.Random();
  int _round = 0;
  int _score = 0;
  int _target = 0;
  int? _picked;
  bool _started = false;

  void _play() => alphaSpeak(ref, _kToneWords[_target], 'zh');

  void _next() {
    setState(() {
      _target = _rnd.nextInt(4);
      _picked = null;
      _started = true;
    });
    _play();
  }

  void _restart() {
    _round = 0;
    _score = 0;
    _next();
  }

  void _pick(int i) {
    if (_picked != null) return;
    setState(() {
      _picked = i;
      if (i == _target) _score++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final finished = _started && _round >= _rounds;

    Widget body;
    if (!_started) {
      body = _bigButton(
          c, Icons.play_arrow_rounded, AlphaI18n.t(ui, 'quizStart'), _restart);
    } else if (finished) {
      body = Column(children: [
        Text('${AlphaI18n.t(ui, 'result')}: $_score / $_rounds',
            style: TextStyle(
                color: c.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _bigButton(c, Icons.replay_rounded, AlphaI18n.t(ui, 'retry'), _restart),
      ]);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_round + 1} / $_rounds',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.inkSoft, fontSize: 12)),
          const SizedBox(height: 8),
          _bigButton(
              c, Icons.volume_up_rounded, AlphaI18n.t(ui, 'again'), _play),
          const SizedBox(height: 10),
          Text(AlphaI18n.t(ui, 'toneQ'),
              textAlign: TextAlign.center,
              style: TextStyle(color: c.ink, fontSize: 14)),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _option(c, i),
                    ),
                  ),
              ],
            ),
          ),
          if (_picked != null) ...[
            const SizedBox(height: 10),
            Text(
              _picked == _target
                  ? AlphaI18n.t(ui, 'ok')
                  : '${AlphaI18n.t(ui, 'no')} ${_kTonePinyin[_target]}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: _picked == _target ? c.teal : c.rose,
                  fontSize: 14,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            _bigButton(c, Icons.arrow_forward_rounded, AlphaI18n.t(ui, 'next'),
                () {
              setState(() => _round++);
              if (_round < _rounds) _next();
            }),
          ],
        ],
      );
    }

    return HopeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AlphaI18n.t(ui, 'toneQuizTitle'),
              style: TextStyle(
                  color: c.ink, fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }

  Widget _option(AppThemeColorsExt c, int i) {
    Color border = c.cardBorder;
    Color fill = c.surface;
    if (_picked != null) {
      if (i == _target) {
        border = c.teal;
        fill = c.teal.withOpacity(0.14);
      } else if (i == _picked) {
        border = c.rose;
        fill = c.rose.withOpacity(0.12);
      }
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _pick(i),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(_kTonePinyin[i],
            style: TextStyle(
                color: c.ink, fontSize: 18, fontWeight: FontWeight.w800)),
      ),
    );
  }

  Widget _bigButton(AppThemeColorsExt c, IconData icon, String label, VoidCallback f) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.gold,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
        label: Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        onPressed: f,
      ),
    );
  }
}
