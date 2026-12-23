import 'package:flutter/material.dart';
import '../../../core/text/rich_paste.dart';

import '../../../core/constants/supported_languages.dart';
import '../../../core/theme/app_theme_colors.dart';
import '../../community/community_share.dart' show ct;
import '../../tabs/_hope_panel.dart';

/// چهار کارتِ «ایجاد گرامر جدید».
class GrammarEntryCards extends StatelessWidget {
  final VoidCallback onAskAi;
  final VoidCallback onPaste;
  final VoidCallback onSaved;
  final VoidCallback onAppSentences;
  final int savedCount;
  const GrammarEntryCards({
    super.key,
    required this.onAskAi,
    required this.onPaste,
    required this.onSaved,
    required this.onAppSentences,
    this.savedCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, ct(context, 'ایجاد گرامر جدید', 'New grammar')),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            // «گرامرهای ذخیره‌شده» در همه‌ی زبان‌ها سمتِ راست
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/story_saved.png',
                  count: savedCount,
                  title: ct(context, 'گرامرهای ذخیره‌شده', 'Saved grammar'),
                  subtitle: ct(context, 'گرامرهایی که از دیگران ذخیره کرده‌ای',
                      'Notes you saved from others'),
                  onTap: onSaved,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/grammar_app_sentence.png',
                  title: ct(context, 'گرامرِ جمله‌های اپ', 'From app sentences'),
                  subtitle: ct(context, 'جمله‌هایی که به یادگیریِ گرامر افزوده‌ای',
                      'Sentences you added to grammar'),
                  onTap: onAppSentences,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/grammar_user_write.png',
                  title: ct(context, 'وارد کردن متن آماده', 'Paste ready text'),
                  subtitle: ct(context, 'ذخیره‌ی متنِ خودت، بدون نیاز به اینترنت',
                      'Save your own text, works offline'),
                  onTap: onPaste,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/grammar_ai_ask.png',
                  title: ct(context, 'تحلیل گرامر با AI اپ', 'Analyze with app AI'),
                  subtitle: ct(context, 'نوشتن یا پرسیدنِ سؤالِ گرامری',
                      'Write or ask a grammar question'),
                  onTap: onAskAi,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _title(BuildContext context, String t) => Text(
        t,
        style: TextStyle(
            color: context.appColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800),
      );
}

class _EntryCard extends StatelessWidget {
  final IconData? icon;
  final String? asset;
  final int count;
  final String title;
  final String subtitle;
  final String? badge;
  final bool highlight;
  final VoidCallback onTap;
  const _EntryCard({
    this.icon,
    this.asset,
    this.count = 0,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: highlight ? c.goldSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: highlight ? c.gold : c.cardBorder,
            width: highlight ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
          child: Column(
            children: [
              SizedBox(
                height: 54,
                child: Center(
                  child: asset != null
                      ? Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Image.asset(asset!,
                                width: 54, height: 54, fit: BoxFit.contain),
                            if (count > 0)
                              PositionedDirectional(
                                top: -4,
                                end: -8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: c.rose,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('$count',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ),
                          ],
                        )
                      : Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: highlight ? Colors.white : c.goldSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: c.gold, size: 24),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: c.ink,
                      fontSize: 12.5,
                      height: 1.5,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.inkSoft, fontSize: 10.5, height: 1.6)),
              if (badge != null) ...[
                const SizedBox(height: 6),
                GrammarBadge(label: badge!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// برچسبِ کوچکِ گرد (منبع، زبان، وضعیت).
class GrammarBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  const GrammarBadge({super.key, required this.label, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.goldSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: c.gold),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: c.ink, fontSize: 10.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class GrammarDraft {
  final String title;
  final String text;
  final String langCode;
  const GrammarDraft(this.title, this.text, this.langCode);
}

/// عنوانِ خودکار: اولین خطِ پُر، بدونِ نشانه‌های مارک‌داون.
String grammarAutoTitle(String text) {
  for (final line in text.split('\n')) {
    final t = line.replaceAll(RegExp(r'[#*_`>|]+|^\s*[-•]\s+'), '').trim();
    if (t.isEmpty || RegExp(r'^[-: ]+$').hasMatch(t)) continue;
    return t.length > 80 ? '${t.substring(0, 80)}…' : t;
  }
  return '';
}

/// کادرِ وارد کردن / ویرایشِ متن. هیچ درخواستی به AI یا شبکه نمی‌فرستد.
Future<GrammarDraft?> showGrammarEditor(
  BuildContext context, {
  String title = '',
  String text = '',
  required String langCode,
  bool editing = false,
}) {
  return showModalBottomSheet<GrammarDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.appColors.paper,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _EditorSheet(
        title: title, text: text, langCode: langCode, editing: editing),
  );
}

class _EditorSheet extends StatefulWidget {
  final String title;
  final String text;
  final String langCode;
  final bool editing;
  const _EditorSheet({
    required this.title,
    required this.text,
    required this.langCode,
    required this.editing,
  });

  @override
  State<_EditorSheet> createState() => _EditorSheetState();
}

class _EditorSheetState extends State<_EditorSheet> {
  late final _title = TextEditingController(text: widget.title);
  late final _text = TextEditingController(text: widget.text);
  late String _lang = widget.langCode;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  InputDecoration _deco(String hint) {
    final c = context.appColors;
    OutlineInputBorder b(Color col) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: col));
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: c.inkSoft, fontSize: 12.5),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      enabledBorder: b(c.cardBorder),
      focusedBorder: b(c.gold),
    );
  }

  /// چسباندن در جای مکان‌نما، با حفظِ جدول و بولد
  Future<void> _paste() async {
    final t = await readClipboardAsMarkdown();
    if (t.isEmpty || !mounted) return;
    final v = _text.value;
    final sel = v.selection;
    if (sel.isValid) {
      _text.value = TextEditingValue(
        text: v.text.replaceRange(sel.start, sel.end, t),
        selection: TextSelection.collapsed(offset: sel.start + t.length),
      );
    } else {
      _text.text = v.text.isEmpty ? t : '${v.text}\n$t';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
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
              Text(
                widget.editing
                    ? ct(context, 'ویرایش گرامر', 'Edit grammar')
                    : ct(context, 'وارد کردن متن آماده', 'Paste ready text'),
                style: TextStyle(
                    color: c.ink, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                style: TextStyle(color: c.ink, fontSize: 13),
                decoration: _deco(
                    ct(context, 'عنوان (اختیاری)', 'Title (optional)')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: kSupportedLanguages.any((l) => l.code == _lang)
                    ? _lang
                    : 'en',
                isExpanded: true,
                decoration: _deco(''),
                items: [
                  for (final l in kSupportedLanguages)
                    DropdownMenuItem(
                        value: l.code,
                        child: Text(langDisplayName(context, l.code),
                            style: TextStyle(color: c.ink, fontSize: 13))),
                ],
                onChanged: widget.editing ? null : (v) => _lang = v ?? _lang,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _text,
                minLines: 7,
                maxLines: 12,
                keyboardType: TextInputType.multiline,
                // «Paste» منوی لمسِ طولانی هم قالب را نگه دارد
                contextMenuBuilder: (_, field) =>
                    AdaptiveTextSelectionToolbar.buttonItems(
                  anchors: field.contextMenuAnchors,
                  buttonItems: [
                    for (final b in field.contextMenuButtonItems)
                      b.type == ContextMenuButtonType.paste
                          ? ContextMenuButtonItem(
                              type: ContextMenuButtonType.paste,
                              onPressed: () {
                                field.hideToolbar();
                                _paste();
                              },
                            )
                          : b,
                  ],
                ),
                style: TextStyle(color: c.ink, fontSize: 13, height: 1.6),
                decoration: _deco(ct(context, 'متن را اینجا Paste کن…',
                    'Paste your text here…')),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _paste,
                  icon: Icon(Icons.content_paste_rounded,
                      size: 16, color: c.teal),
                  label: Text(ct(context, 'چسباندن از کلیپ‌بورد', 'Paste'),
                      style: TextStyle(color: c.teal, fontSize: 12)),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _text,
                builder: (_, v, __) => FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.teal,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: v.text.trim().isEmpty
                      ? null
                      : () {
                          final title = _title.text.trim();
                          Navigator.of(context).pop(GrammarDraft(
                            title.isEmpty ? grammarAutoTitle(v.text) : title,
                            v.text, // متن دقیقاً همان که وارد شده
                            _lang,
                          ));
                        },
                  child: Text(ct(context, 'ذخیره', 'Save')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
