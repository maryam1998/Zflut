import 'package:flutter/material.dart';
import '../../../core/text/rich_paste.dart';
import 'package:flutter/services.dart';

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
                  onTap: onSaved,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _EntryCard(
                  emoji: '🧩',
                  title: ct(context, 'گرامرِ جمله‌های اپ', 'From app sentences'),
                  onTap: onAppSentences,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/grammar_user_write.png',
                  title: ct(context, 'وارد کردن متن آماده', 'Paste ready text'),
                  onTap: onPaste,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _EntryCard(
                  asset: 'assets/icons/grammar_ai_ask.png',
                  title: ct(context, 'تحلیل گرامر با AI اپ', 'Analyze with app AI'),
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
  final String? asset;
  final String? emoji;
  final int count;
  final String title;
  final VoidCallback onTap;
  const _EntryCard({
    this.asset,
    this.emoji,
    this.count = 0,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(3, 10, 3, 8),
          child: Column(
            children: [
              SizedBox(
                height: 40,
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (emoji != null)
                        // همان 🧩 دکمه‌ی «افزودن به یادگیری گرامر»
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: FittedBox(child: Text(emoji!)),
                        )
                      else
                        Image.asset(asset!,
                            width: 40, height: 40, fit: BoxFit.contain),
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
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: c.ink,
                      fontSize: 10.5,
                      height: 1.5,
                      fontWeight: FontWeight.w800)),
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
  late String _prev = widget.text;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
  }

  /// چسباندن از خودِ کیبورد از _paste رد نمی‌شود؛ قالبِ همان متن اینجا برگردانده می‌شود.
  Future<void> _onTextChanged() async {
    final old = _prev;
    final now = _text.text;
    _prev = now;
    if (now.length - old.length < 20) return;
    final clip =
        (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim() ?? '';
    if (clip.length < 20 || old.contains(clip) || !now.contains(clip)) return;
    final md = await readClipboardAsMarkdown();
    if (!mounted || _text.text != now || md.isEmpty || md.trim() == clip) return;
    final end = now.indexOf(clip) + md.length;
    final next = now.replaceFirst(clip, md);
    _prev = next;
    _text.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: end),
    );
  }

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
    // این تغییر خودش قالب دارد؛ دوباره بررسی نشود
    _prev = sel.isValid
        ? v.text.replaceRange(sel.start, sel.end, t)
        : (v.text.isEmpty ? t : '${v.text}\n$t');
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
