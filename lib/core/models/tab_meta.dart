import 'package:flutter/material.dart';

@immutable
class TabMeta {
  final String key;
  final String labelKey;
  final IconData icon;
  final String? imageAsset; // آیکونِ تصویریِ جدید (اگر باشد به‌جای [icon])
  final String route;
  final bool isAiPowered;

  const TabMeta({
    required this.key,
    required this.labelKey,
    required this.icon,
    this.imageAsset,
    required this.route,
    this.isAiPowered = false,
  });
}

const List<TabMeta> kTabMetaList = [
  TabMeta(
    key: 'conversations',
    labelKey: 'tab_conversations',
    icon: Icons.chat_bubble_outline,
    route: '/conversations',
  ),
  TabMeta(
    key: 'story',
    labelKey: 'tab_story',
    icon: Icons.auto_stories,
    imageAsset: 'assets/icons/words_words.webp',
    route: '/story',
    isAiPowered: true,
  ),
  TabMeta(
    key: 'saved',
    labelKey: 'tab_saved',
    icon: Icons.bookmark_outline,
    imageAsset: 'assets/icons/story_saved_words.webp',
    route: '/saved',
  ),
  TabMeta(
    key: 'grammar',
    labelKey: 'tab_grammar',
    icon: Icons.text_format,
    imageAsset: 'assets/icons/sub_grammar.webp',
    route: '/grammar',
    isAiPowered: true,
  ),
  TabMeta(
    key: 'speaking',
    labelKey: 'tab_speaking',
    icon: Icons.mic_none_outlined,
    imageAsset: 'assets/icons/sub_speaking.webp',
    route: '/speaking',
    isAiPowered: true,
  ),
  TabMeta(
    key: 'community',
    labelKey: 'tab_community',
    icon: Icons.groups_outlined,
    route: '/community',
  ),
  TabMeta(
    key: 'words',
    labelKey: 'tab_words',
    icon: Icons.menu_book_outlined,
    imageAsset: 'assets/icons/words_my_dictionary.webp',
    route: '/words',
  ),
  TabMeta(
    key: 'vocabInUse',
    labelKey: 'tab_vocab_in_use',
    icon: Icons.layers_outlined,
    imageAsset: 'assets/icons/words_practical_words.webp',
    route: '/vocab-in-use',
  ),
  TabMeta(
    key: 'slang',
    labelKey: 'tab_slang',
    icon: Icons.format_quote,
    imageAsset: 'assets/icons/words_slang.webp',
    route: '/slang',
  ),
  TabMeta(
    key: 'favorites',
    labelKey: 'tab_favorites',
    icon: Icons.favorite_outline,
    imageAsset: 'assets/icons/favorites.webp',
    route: '/favorites',
  ),
  TabMeta(
    key: 'review',
    labelKey: 'tab_review',
    icon: Icons.task_alt_rounded,
    imageAsset: 'assets/icons/review.webp',
    route: '/review',
  ),
];

final Map<String, TabMeta> kTabMeta = {
  for (final m in kTabMetaList) m.key: m,
};
