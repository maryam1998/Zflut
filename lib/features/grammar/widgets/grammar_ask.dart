import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ai/ai_gateway.dart';
import '../../../core/ai/cutoff_guard.dart';
import '../../../core/constants/supported_languages.dart';
import '../../../core/models/grammar_note.dart';
import '../../../core/providers/ai_settings_provider.dart';
import '../../../core/providers/language_selection_provider.dart';
import '../../../core/providers/reader_providers.dart';
import '../../../core/providers/translation_provider.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../../core/translate/translation_service.dart'
    show englishLangName;
import '../../../core/usage/free_limit.dart';
import '../../community/community_share.dart' show ct;
import '../../tabs/_hope_panel.dart';

const int _kMaxQuestion = 1500;

/// «تحلیل گرامر با AI اپ». خروجی: شناسه‌ی یادداشتِ ذخیره‌شده (یا قبلیِ مشابه).
Future<String?> showGrammarAsk(BuildContext context,
        {required String langCode}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.appColors.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AskSheet(langCode: langCode),
    );

class _AskSheet extends ConsumerStatefulWidget {
  final String langCode;
  const _AskSheet({required this.langCode});

  @override
  ConsumerState<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends ConsumerState<_AskSheet> {
  final _q = TextEditingController();
  late String _lang = kSupportedLanguages.any((l) => l.code == widget.langCode)
      ? widget.langCode
      : 'en';
  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _q.text.trim();
    if (q.isEmpty || _loading) return;
    String key(String s) =>
        s.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    // تکراری: بدونِ درخواستِ دوباره، همان قبلی باز می‌شود
    for (final n in ref.read(grammarNotesProvider)) {
      if (!n.fromUser && n.langCode == _lang && key(n.sentence) == key(q)) {
        Navigator.of(context).pop(n.id);
        return;
      }
    }
    if (FreeLimit.blockUnlessPro()) return; // 🔒 گرامرِ AI: فقط Pro
    setState(() {
      _loading = true;
      _error = '';
    });
    // قبل از await گرفته می‌شود تا با بستنِ پنجره هم جواب ذخیره شود
    final notifier = ref.read(grammarNotesProvider.notifier);
    final svc = ref.read(translationServiceProvider);
    final ai = ref.read(aiSettingsProvider);
    final native = englishLangName(ref.read(languageSelectionProvider).native);
    final target = englishLangName(_lang);
    final lang = _lang;
    final prompt = 'You are a friendly $target grammar tutor in a '
        "language-learning app. Learner's native language: $native.\n\n"
        'The learner sent this word, sentence, text or grammar question:\n'
        '"""$q"""\n\n'
        'Give a clear grammar analysis or answer in $native. Examples must be '
        'in $target, each with a short $native translation. Use simple '
        'Markdown: ## headings, numbered points, bullet lists (- ) and **bold** '
        'for key structures. Use a small Markdown table when comparing forms. '
        'No code blocks. Be concise (under ~250 words) and finish every sentence.';
    try {
      Future<String> ask(int maxTokens, int retries) => aiGenerate(
            svc: svc,
            settings: ai,
            prompt: prompt,
            maxTokens: maxTokens,
            retries: retries,
            timeoutMs: 45000,
            feature: Feature.grammar,
          );
      var text = await ask(1500, 1);
      if (aiLooksCutOff(text)) {
        try {
          final t2 = await ask(3000, 0);
          if (t2.trim().isNotEmpty && !aiLooksCutOff(t2)) text = t2;
        } catch (_) {}
      }
      final now = DateTime.now();
      final id = now.microsecondsSinceEpoch.toString();
      notifier.addNote(GrammarNote(
        id: id,
        word: '',
        sentence: q,
        markdown: text,
        langCode: lang,
        savedAt: now,
        title: q.length > 80 ? '${q.substring(0, 80)}…' : q,
      ));
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is FreeLimitException
            ? FreeLimit.message(Localizations.localeOf(context).languageCode)
            : ct(context, 'پاسخی دریافت نشد. اینترنت را بررسی کن و دوباره بزن.',
                'No response. Check your connection and try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    OutlineInputBorder b(Color col) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: col));
    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.inkSoft, fontSize: 12.5),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          enabledBorder: b(c.cardBorder),
          disabledBorder: b(c.cardBorder),
          focusedBorder: b(c.gold),
        );
    return Directionality(
      textDirection: uiContentDirection(context),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ct(context, 'تحلیل گرامر با AI اپ', 'Analyze with app AI'),
                  style: TextStyle(
                      color: c.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _lang,
                isExpanded: true,
                decoration: deco(''),
                items: [
                  for (final l in kSupportedLanguages)
                    DropdownMenuItem(
                        value: l.code,
                        child: Text(langDisplayName(context, l.code),
                            style: TextStyle(color: c.ink, fontSize: 13))),
                ],
                onChanged: _loading ? null : (v) => _lang = v ?? _lang,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _q,
                enabled: !_loading,
                minLines: 4,
                maxLines: 8,
                maxLength: _kMaxQuestion,
                style: TextStyle(color: c.ink, fontSize: 13, height: 1.6),
                decoration: deco(ct(
                    context,
                    'جمله، کلمه یا سؤالِ گرامری‌ات را بنویس…\nمثلاً: تفاوت Present Perfect و Past Simple چیست؟',
                    'Write a sentence, word or grammar question…')),
              ),
              if (_error.isNotEmpty) ...[
                Text(_error, style: TextStyle(color: c.rose, fontSize: 12)),
                const SizedBox(height: 8),
              ],
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _q,
                builder: (_, v, __) => FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.teal,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _loading || v.text.trim().isEmpty ? null : _run,
                  icon: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome, size: 18),
                  label: Text(_loading
                      ? ct(context, 'در حال تحلیل…', 'Analyzing…')
                      : ct(context, 'تحلیل و ذخیره', 'Analyze and save')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
