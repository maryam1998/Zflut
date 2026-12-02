import 'package:flutter/material.dart';

import '../../core/constants/category_icons.dart' show categoryVisual;
import '../../core/constants/topic_icons.dart' show badgeBgColor;
import '../../core/theme/app_theme_colors.dart';
import 'alphabet_data.dart' show kAlphabetScripts;
import 'alphabet_i18n.dart';
import 'alphabet_tab.dart';

/// کارتِ دسته‌ی «الفبا و خط» داخلِ شبکه‌ی موضوع‌های Preschool در تبِ مکالمه.
/// هم‌شکلِ کارت‌های موضوع (آیکونِ گرد، نام، شمارنده)؛ آیکون = دسته‌ی `world_scripts`.
class AlphabetEntryCard extends StatelessWidget {
  const AlphabetEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final v = categoryVisual('daily', 'world_scripts');
    final n = kAlphabetScripts.length;
    return GestureDetector(
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => const AlphabetTab()),
      ),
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
                  AlphaI18n.t(ui, 'tab'),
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
                  AlphaI18n.t(ui, 'scriptsCount').replaceAll('{n}', '$n'),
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
