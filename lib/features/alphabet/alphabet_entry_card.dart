import 'package:flutter/material.dart';

import '../../core/constants/category_icons.dart' show categoryVisual;
import '../../core/constants/topic_icons.dart' show badgeBgColor;
import '../../core/theme/app_theme_colors.dart';
import '../../core/usage/free_limit.dart';
import '../../core/usage/pro_status.dart';
import 'alphabet_i18n.dart';
import 'start_hub_page.dart';
import 'start_path_data.dart' show startHubLangs;

/// تنها کارتِ «الفبا، خط و تلفظ» داخلِ شبکه‌ی موضوع‌های Preschool در تبِ مکالمه
/// (الفبا/خط و تلفظ/قاعده‌ها ادغام شده‌اند). هم‌شکلِ کارت‌های موضوع؛ آیکون = دسته‌ی `world_scripts`.
class AlphabetEntryCard extends StatelessWidget {
  const AlphabetEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final v = categoryVisual('daily', 'world_scripts');
    final n = startHubLangs().length;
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
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.cardBorder, width: 1),
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: badgeBgColor(v.color)),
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
                  AlphaI18n.t(ui, 'langsCount')
                      .replaceAll('{n}', '$n'),
                  style: TextStyle(
                      color: c.inkSoft, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
