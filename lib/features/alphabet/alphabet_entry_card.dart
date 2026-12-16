import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/category_icons.dart' show categoryVisual;
import '../../core/constants/topic_icons.dart' show badgeBgColor;
import '../../core/providers/card_view_provider.dart';
import '../../core/theme/app_theme_colors.dart';
import '../../core/utils/num_format.dart';
import '../../core/widgets/topic_row_card.dart';
import '../../core/usage/free_limit.dart';
import '../../core/usage/pro_status.dart';
import 'alphabet_i18n.dart';
import 'start_hub_page.dart';
import 'start_path_data.dart' show startHubLangs;

/// تنها کارتِ «الفبا، خط و تلفظ» داخلِ شبکه‌ی موضوع‌های Preschool در تبِ مکالمه
/// (الفبا/خط و تلفظ/قاعده‌ها ادغام شده‌اند). هم‌شکلِ کارت‌های موضوع؛ آیکون = دسته‌ی `world_scripts`.
class AlphabetEntryCard extends ConsumerWidget {
  const AlphabetEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 🔒 کاربرِ رایگان: هم‌ظاهرِ بقیه‌ی کارت‌های قفل (زمینه‌ی طلایی + قفل)
    final locked = !ref.watch(isProProvider);
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final v = categoryVisual('daily', 'world_scripts');
    final n = startHubLangs().length;
    final listMode = ref.watch(cardViewProvider) == CardViewMode.list;
    final countText =
        localizeDigits(context, AlphaI18n.t(ui, 'langsCount').replaceAll('{n}', '$n'));
    if (listMode) {
      return TopicRowCard(
        decoration: BoxDecoration(
          color: locked ? null : c.surface,
          gradient: locked
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.goldSoft.withOpacity(0.55), c.surface],
                )
              : null,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: locked ? c.gold.withOpacity(0.55) : c.cardBorder,
              width: locked ? 1.1 : 1),
        ),
        icon: v.icon,
        iconColor: v.color,
        iconBg: locked ? c.gold.withOpacity(0.14) : badgeBgColor(v.color),
        title: AlphaI18n.t(ui, 'hubTab'),
        footer: Text(
          countText,
          style: TextStyle(
              color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
        ),
        badge: locked
            ? Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.gold),
                alignment: Alignment.center,
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              )
            : null,
        onTap: () {
          if (!ProStatus.isPro) {
            FreeLimit.reportLocked();
            return;
          }
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(builder: (_) => const StartHubPage()),
          );
        },
      );
    }
    return GestureDetector(
      // 💎 الفبا مخصوص Pro
      onTap: () {
        if (!ProStatus.isPro) {
          FreeLimit.reportLocked();
          return;
        }
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (_) => const StartHubPage()),
        );
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
              decoration: BoxDecoration(
                color: locked ? null : c.surface,
                gradient: locked
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [c.goldSoft.withOpacity(0.55), c.surface],
                      )
                    : null,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: locked ? c.gold.withOpacity(0.55) : c.cardBorder,
                    width: locked ? 1.1 : 1),
              ),
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: locked
                            ? c.gold.withOpacity(0.14)
                            : badgeBgColor(v.color)),
                    alignment: Alignment.center,
                    child: Icon(v.icon, size: 24, color: v.color),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        AlphaI18n.t(ui, 'hubTab'),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.22,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 20,
                    child: Center(
                      child: Text(
                        countText,
                        style: TextStyle(
                            color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (locked)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 22,
                height: 22,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: c.gold),
                alignment: Alignment.center,
                child: const Icon(Icons.lock, size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
