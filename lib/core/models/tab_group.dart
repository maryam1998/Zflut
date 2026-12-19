import 'package:flutter/material.dart';

@immutable
class TabGroup {
  final String key;
  final String labelKey;
  final IconData icon;
  final String? imageAsset; // آیکونِ تصویریِ جدید (اگر باشد به‌جای [icon] نشان داده می‌شود)
  final List<String> tabs;
  final bool isAiPowered;

  const TabGroup({
    required this.key,
    required this.labelKey,
    required this.icon,
    this.imageAsset,
    required this.tabs,
    this.isAiPowered = false,
  });
}

// ✅ ترتیب جدید: Talk → Words → Story → Practice
const List<TabGroup> kTabGroups = [
  TabGroup(
    key: 'talk',
    labelKey: 'group_talk',
    icon: Icons.chat_bubble_outline,
    imageAsset: 'assets/icons/kind_interactive.png',
    tabs: ['conversations'],
  ),
  TabGroup(
    key: 'words',
    labelKey: 'group_words',
    icon: Icons.menu_book_outlined,
    imageAsset: 'assets/icons/words_words.png',
    tabs: ['words', 'vocabInUse', 'slang'],
  ),
  TabGroup(
    key: 'story',
    labelKey: 'group_story',
    icon: Icons.auto_stories,
    imageAsset: 'assets/icons/files_media.png',
    tabs: ['story', 'grammar', 'speaking', 'community'],
  ),
  TabGroup(
    key: 'practice',
    labelKey: 'group_practice',
    icon: Icons.task_alt_rounded,
    imageAsset: 'assets/icons/review.png',
    tabs: ['review', 'favorites'],
  ),
];

TabGroup groupOfTab(String tabKey) {
  return kTabGroups.firstWhere(
    (g) => g.tabs.contains(tabKey),
    orElse: () => kTabGroups.first,
  );
}
