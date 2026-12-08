import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/ai_settings_provider.dart';
import '../../core/providers/language_selection_provider.dart';
import '../../core/providers/speech_provider.dart';
import '../../core/providers/translation_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/widgets/selection_card.dart' show showSelectionCard;
import '../shell/widgets/my_voice_recorder.dart';
import 'alphabet_data.dart';
import 'alphabet_i18n.dart';

/// پخشِ صدای یک حرف/کلمه (همیشه از اول).
/// [card]: برای کلمه (نه تک‌حرف) کادرِ ترجمه هم باز می‌شود.
Future<void> alphaSpeak(WidgetRef ref, String text, String lang,
    {bool card = false}) async {
  if (card && text.trim().runes.length > 1) {
    unawaited(showSelectionCard(ref.context, text: text, langCode: lang));
  }
  final ctl = ref.read(speechControllerProvider.notifier);
  try {
    await ctl.stop();
    await ctl.toggle(text, lang);
  } catch (_) {}
}

/// متنِ انگلیسی را با سیستمِ ترجمه‌ی اپ به زبانِ [to] نشان می‌دهد
/// (تا آماده شدنِ ترجمه، خودِ متنِ انگلیسی دیده می‌شود).
class TrText extends ConsumerStatefulWidget {
  final String text;
  final String to;
  final TextStyle? style;
  const TrText(this.text, {super.key, required this.to, this.style});

  @override
  ConsumerState<TrText> createState() => _TrTextState();
}

class _TrTextState extends ConsumerState<TrText> {
  String? _out;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TrText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.to != widget.to) {
      _out = null;
      _load();
    }
  }

  Future<void> _load() async {
    final to = widget.to;
    if (to.isEmpty || to == 'en') return;
    final svc = ref.read(translationServiceProvider);
    final cached = svc.peekCached(widget.text, 'en', to);
    if (cached != null && cached.trim().isNotEmpty) {
      _out = cached;
      return;
    }
    final want = widget.text;
    try {
      final r = await svc.translate(
        text: want,
        targetLang: to,
        sourceLang: 'en',
        aiSettings: ref.read(aiSettingsProvider),
      );
      if (mounted && widget.text == want && r.trim().isNotEmpty) {
        setState(() => _out = r);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) =>
      Text(_out ?? widget.text, style: widget.style);
}

void showAlphaCharSheet(BuildContext context, AScript script, AChar ch) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CharSheet(script: script, ch: ch),
  );
}

class _CharSheet extends ConsumerWidget {
  final AScript script;
  final AChar ch;
  const _CharSheet({required this.script, required this.ch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final native = ref.watch(languageSelectionProvider).native;
    TextStyle small([Color? col]) =>
        TextStyle(color: col ?? c.inkSoft, fontSize: 13, height: 1.6);

    return Container(
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(ch.g,
                        style: TextStyle(
                            color: c.ink, fontSize: 64, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 18),
                    Text(ch.r,
                        style: TextStyle(
                            color: c.gold, fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: AlphaI18n.t(ui, 'listen'),
                      icon: Icon(Icons.volume_up_rounded, color: c.teal, size: 30),
                      onPressed: () => alphaSpeak(ref, ch.say, script.lang),
                    ),
                  ],
                ),
              ),
              if (ch.hasWord) ...[
                const SizedBox(height: 14),
                Text(AlphaI18n.t(ui, 'example'),
                    style: small().copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.cardBorder),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Directionality(
                              textDirection: dirOf(script.lang),
                              child: Text(ch.w!,
                                  style: TextStyle(
                                      color: c.ink,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700)),
                            ),
                            if (ch.wr != null)
                              Text(ch.wr!, style: small(c.gold)),
                            if (ch.we != null)
                              TrText(ch.we!, to: native, style: small()),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.volume_up_outlined, color: c.teal),
                        onPressed: () => alphaSpeak(ref, ch.w!, script.lang, card: true),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(AlphaI18n.t(ui, 'repeat'),
                  style: small().copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(child: Text(AlphaI18n.t(ui, 'repeatHint'), style: small())),
                  const MyVoiceRecorder(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextDirection dirOf(String lang) =>
    (lang == 'ar' || lang == 'fa') ? TextDirection.rtl : TextDirection.ltr;

/// سوئیچِ حالتِ رومنایز (همیشه / محوشونده / پنهان)
class RomanModeBar extends StatelessWidget {
  final String mode;
  final void Function(String) onChanged;
  final String ui;
  const RomanModeBar(
      {super.key, required this.mode, required this.onChanged, required this.ui});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    Widget chip(String k) {
      final on = mode == k;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(k),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? c.gold.withOpacity(0.18) : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? c.gold : c.cardBorder, width: on ? 2 : 1),
            ),
            child: Text(AlphaI18n.t(ui, k),
                style: TextStyle(
                    color: on ? c.ink : c.inkSoft,
                    fontSize: 13,
                    fontWeight: on ? FontWeight.w800 : FontWeight.w600)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AlphaI18n.t(ui, 'roman'),
            style: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(children: [
          chip('always'),
          const SizedBox(width: 6),
          chip('fade'),
          const SizedBox(width: 6),
          chip('hide'),
        ]),
        if (mode == 'fade') ...[
          const SizedBox(height: 6),
          Text(AlphaI18n.t(ui, 'fadeHint'),
              style: TextStyle(color: c.inkSoft, fontSize: 12, height: 1.6)),
        ],
      ],
    );
  }
}
