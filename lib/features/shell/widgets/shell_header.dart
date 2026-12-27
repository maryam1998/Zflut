import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/tab_group.dart';
import '../../../core/providers/words_mix_provider.dart';
import '../../../core/practice/practice_follow.dart' show pinnedCallProvider;
import '../../tabs/_hope_panel.dart' show uiContentDirection;
import 'account_header.dart';
import 'header_tabs.dart';
import 'language_picker.dart';
import 'promo_card.dart' show AdSlider;
import 'settings_sheet.dart';
import 'spotlight_tour.dart' show TourTarget;
import 'sub_tabs_row.dart';
import '../../community/community_grammar_widgets.dart' show HomeSuggestions;

/// هدر + زبان‌ها + گروه‌ها + زیرتب‌ها.
///
/// مثل Hope: این بخش «داخلِ خودِ محتوا» است. هر تب آن را به‌عنوان اولین
/// آیتمِ لیستِ اسکرول‌شوندهٔ خودش می‌گذارد، پس همراهِ اسکرول بالا می‌رود
/// و فقط وقتی به ابتدای لیست برگردی دیده می‌شود. (بدون NestedScrollView،
/// بدون شناور/snap → اسکرول روان و بدون هماهنگی‌های اضافی.)
class ShellHeader extends StatelessWidget {
  /// «پیشنهاد برای شما» زیرِ تب‌ها؛ در صفحه‌های داخلی (مثلِ یک درسِ باز) خاموش می‌شود.
  final bool showSuggestions;
  const ShellHeader({super.key, this.showSuggestions = true});

  // بدون حساسیت به حروف: مسیر '/vocab-in-use' ↔ کلید 'vocabInUse'
  static String _normalize(String key) =>
      key.replaceAll('-', '').toLowerCase();

  static String routeOf(String tabKey) {
    switch (tabKey) {
      case 'conversations': return '/conversations';
      case 'story':         return '/story';
      case 'saved':         return '/saved';
      case 'grammar':       return '/grammar';
      case 'speaking':      return '/speaking';
      case 'community':     return '/community';
      case 'words':         return '/words';
      case 'vocabInUse':    return '/vocab-in-use';
      case 'slang':         return '/slang';
      case 'favorites':     return '/favorites';
      case 'review':        return '/review';
      case 'alphabet':      return '/alphabet';
      default:              return '/story';
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🎥 وقتی ویدیو کالِ تمرین بالای صفحه سنجاق است، هدر/زبان‌ها/تب‌ها زیرش تکرار نمی‌شوند
    return Consumer(builder: (context, ref, _) {
      if (ref.watch(pinnedCallProvider) != null) return const SizedBox.shrink();
      return _content(context);
    });
  }

  Widget _content(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final tabKey = _normalize(loc.replaceFirst('/', ''));

    final currentGroup = kTabGroups.firstWhere(
      (g) => g.tabs.any((t) => _normalize(t) == tabKey),
      orElse: () => kTabGroups.first,
    );
    final hasSubtabs = currentGroup.tabs.length > 1;
    // کلیدِ واقعیِ تبِ فعال (مثلاً 'vocabInUse') برای هایلایت در زیرتب‌ها
    final activeTab = currentGroup.tabs.firstWhere(
      (t) => _normalize(t) == tabKey,
      orElse: () => currentGroup.tabs.first,
    );

    // جهتِ هدر/تب‌ها/زیرتب‌ها طبقِ زبانِ رابط: فارسی و عربی راست‌به‌چپ،
    // بقیه‌ی زبان‌ها چپ‌به‌راست.
    return Directionality(
      textDirection: uiContentDirection(context),
      child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TourTarget(id: 'account', child: AccountHeader(
          onMenuTap: () => SettingsSheet.show(context),
          onAvatarTap: () => SettingsSheet.show(context),
          userName: null,
        )),
        const TourTarget(id: 'lang', child: LanguagePicker()),
        TourTarget(id: 'tabs', child: HeaderTabs(
          activeGroupKey: currentGroup.key,
          onGroupSelected: (group) => context.go(routeOf(group.tabs.first)),
          onSettingsTap: () => SettingsSheet.show(context),
        )),
        if (hasSubtabs && currentGroup.tabs.contains('words'))
          // لغات: دیکشنری من / لغات کاربردی / اسلنگ هم‌زمان قابلِ انتخاب‌اند
          Consumer(builder: (context, ref, _) {
            final mix = ref.watch(wordsMixProvider);
            final selected = wordsMixOn(mix, activeTab) ? mix : {activeTab};
            return SubTabsRow(
              group: currentGroup,
              activeTabKey: activeTab,
              activeTabKeys: selected,
              onTabSelected: (tab) {
                final next = <String>{...selected};
                if (!next.remove(tab)) next.add(tab);
                if (next.isEmpty) return; // دست‌کم یکی روشن می‌ماند
                ref.read(wordsMixProvider.notifier).state = next;
                if (!next.contains(activeTab)) {
                  context.go(
                      routeOf(currentGroup.tabs.firstWhere(next.contains)));
                }
              },
            );
          })
        else if (hasSubtabs)
          SubTabsRow(
            group: currentGroup,
            activeTabKey: activeTab,
            onTabSelected: (tab) => context.go(routeOf(tab)),
          ),
        // 📣 اسلایدرِ تبلیغ، فقط بالای صفحه‌ی اصلی
        if (showSuggestions && loc == '/conversations') const AdSlider(),
        // ⭐ فقط در تبِ «دروس»
        if (showSuggestions && loc == '/conversations')
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: HomeSuggestions(),
          ),
      ],
    ));
  }
}
