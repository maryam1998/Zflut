// 👑 دو دکمه‌ی کوچکِ مدیر کنارِ هر پرسش‌وپاسخِ گرامر: اشتراک‌گذاری و خصوصی.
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
  });

  @override
  ConsumerState<GrammarQaActions> createState() => _GrammarQaActionsState();
}

class _GrammarQaActionsState extends ConsumerState<GrammarQaActions> {
  bool _busy = false;

  Future<void> _open(String qaId, {required bool private}) async {
    setState(() => _busy = true);
    await CommunityShare.manageGrammarQa(
      context,
      ref,
      private: private,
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
    final private = CommunityShare.isPrivate(ref, qaId);
    final shared = CommunityShare.isPublished(ref, qaId) && !private;
    final can = !_busy && widget.markdown.trim().length >= 20;
    final off = c.inkSoft.withOpacity(0.35);
    return ShareGate(
      adminOnly: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _icon(
          shared ? Icons.public : Icons.ios_share,
          can ? c.gold : off,
          ct(context, 'اشتراک‌گذاری', 'Share'),
          can ? () => _open(qaId, private: false) : null,
        ),
        _icon(
          private ? Icons.lock : Icons.lock_outline,
          can ? (private ? c.teal : c.inkSoft) : off,
          ct(context, 'خصوصی', 'Private'),
          can ? () => _open(qaId, private: true) : null,
        ),
      ]),
    );
  }
}
