import 'package:flutter/material.dart';

import '../../core/theme/app_theme_colors.dart';
import 'story_topic.dart';

/// شبکه‌ی دو‌ستونه‌ی کارت‌های موضوعی.
class StoryTopicGrid extends StatelessWidget {
  final Map<String, int> counts;
  final ValueChanged<String> onOpen;
  final StoryCardInfo Function(String) info;
  final int Function(String) order;
  const StoryTopicGrid({
    super.key,
    required this.counts,
    required this.onOpen,
    this.info = storyCardInfo,
    this.order = storyCardOrder,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final keys = counts.keys.toList()
      ..sort((a, b) => order(a).compareTo(order(b)));
    return LayoutBuilder(builder: (_, box) {
      final w = (box.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final k in keys)
            SizedBox(
              width: w,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: c.cardBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onOpen(k),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor:
                              Color(info(k).color).withOpacity(0.14),
                          child: Text(info(k).emoji,
                              style: const TextStyle(fontSize: 24)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          info(k).label(ui),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: c.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text('${counts[k]}',
                            style: TextStyle(color: c.inkSoft, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

/// انتخابِ موضوعِ یک داستان یا ساختنِ موضوعِ تازه.
/// خروجی: کلیدِ کارت، '' = تشخیصِ خودکار، null = انصراف.
Future<String?> pickStoryTopic(
  BuildContext context,
  Set<String> customKeys, {
  Iterable<String>? keys,
  StoryCardInfo Function(String) info = storyCardInfo,
}) async {
  final ui = Localizations.localeOf(context).languageCode;
  final rtl = ui == 'fa' || ui == 'ar';
  final name = TextEditingController();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: Text(rtl ? '✨ خودکار' : '✨ Auto'),
                    onPressed: () => Navigator.pop(ctx, ''),
                  ),
                  for (final k in [...customKeys, ...keys ?? kStoryTopicCards.keys])
                    ActionChip(
                      label: Text(
                          '${info(k).emoji} ${info(k).label(ui)}'),
                      onPressed: () => Navigator.pop(ctx, k),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                maxLength: 30,
                decoration: InputDecoration(
                  hintText: rtl ? 'موضوعِ تازه‌ی خودم…' : 'My new topic…',
                  counterText: '',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add_circle),
                    onPressed: () {
                      final n = name.text.trim();
                      if (n.isNotEmpty) Navigator.pop(ctx, 'c:$n');
                    },
                  ),
                ),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) Navigator.pop(ctx, 'c:${v.trim()}');
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
