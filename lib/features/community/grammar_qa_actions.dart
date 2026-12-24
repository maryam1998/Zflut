// 👑 دو دکمه‌ی کوچکِ مدیر کنارِ هر پرسش‌وپاسخِ گرامر: اشتراک‌گذاری و قفل.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/grammar_locks.dart';
import '../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../core/theme/app_theme_colors.dart';
import 'community_share.dart';
import 'community_share_sheet.dart' show ShareGate;

class GrammarQaActions extends ConsumerStatefulWidget {
  /// `grammar:<شناسه‌ی یادداشت>`
  final String base;
  final String question;
  final String answer;
  final String lang;
  final String word;
  final String sentence;
  final String markdown;
  final String category;
  final String categoryLabel;

  /// بعد از تغییرِ قفل (برای به‌روزکردنِ نسخه‌ی منتشرشده‌ی کامل). false = قفل برگردد.
  final Future<bool> Function(bool locked)? onLockChanged;

  const GrammarQaActions({
    super.key,
    required this.base,
    required this.question,
    required this.answer,
    required this.lang,
    required this.word,
    required this.sentence,
    required this.markdown,
    this.category = '',
    this.categoryLabel = '',
    this.onLockChanged,
  });

  @override
  ConsumerState<GrammarQaActions> createState() => _GrammarQaActionsState();
}

class _GrammarQaActionsState extends ConsumerState<GrammarQaActions> {
  bool _busy = false;

  Future<void> _share(String qaId) async {
    await CommunityShare.shareGrammarQa(
      context,
      ref,
      qaId: qaId,
      lang: widget.lang,
      question: widget.question,
      answer: widget.answer,
      word: widget.word,
      sentence: widget.sentence,
      markdown: widget.markdown,
      category: widget.category,
      categoryLabel: widget.categoryLabel,
    );
    if (mounted) setState(() {});
  }

  Future<void> _toggleLock(String qaId, bool locked) async {
    setState(() => _busy = true);
    final prefs = ref.read(sharedPrefsProvider);
    // قفل: اگر تکی منتشر شده، اول از سرور برداشته می‌شود
    if (locked || await CommunityShare.dropPublished(context, ref, qaId)) {
      await GrammarLocks.setLocked(prefs, qaId, !locked);
      if (mounted && widget.onLockChanged != null) {
        if (!await widget.onLockChanged!(!locked)) {
          await GrammarLocks.setLocked(prefs, qaId, locked);
        }
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _icon(IconData icon, Color color, String tip, VoidCallback? onTap) => Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 18, color: color)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final qaId = GrammarLocks.id(widget.base, widget.question);
    final locked = GrammarLocks.isLocked(ref.read(sharedPrefsProvider), qaId);
    final shared = CommunityShare.isPublished(ref, qaId);
    final canShare = !_busy && !locked && widget.markdown.trim().length >= 20;
    return ShareGate(
      adminOnly: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _icon(
          shared ? Icons.public : Icons.ios_share,
          canShare ? c.gold : c.inkSoft.withOpacity(0.35),
          shared ? ct(context, 'لغوِ اشتراک', 'Unshare') : ct(context, 'اشتراک‌گذاری', 'Share'),
          canShare ? () => _share(qaId) : null,
        ),
        _icon(
          locked ? Icons.lock : Icons.lock_open,
          locked ? c.rose : c.inkSoft,
          locked
              ? ct(context, 'قفل است؛ منتشر نمی‌شود', 'Locked: never published')
              : ct(context, 'قفل کن تا منتشر نشود', 'Lock: do not publish'),
          _busy ? null : () => _toggleLock(qaId, locked),
        ),
      ]),
    );
  }
}
