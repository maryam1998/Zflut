import 'package:flutter/material.dart';

import '../../core/constants/category_icons.dart' show categoryVisual;
import '../../core/constants/topic_icons.dart' show badgeBgColor;
import '../../core/theme/app_theme_colors.dart';
import 'alphabet_data.dart' show kAlphabetScripts;
import 'alphabet_i18n.dart';
import 'alphabet_tab.dart';

/// کارتِ ورود به «الفبا و خط» (برای Preschool در تبِ مکالمه). همان آیکونِ دسته‌ی `world_scripts`.
class AlphabetEntryCard extends StatelessWidget {
  const AlphabetEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final ui = Localizations.localeOf(context).languageCode;
    final v = categoryVisual('daily', 'world_scripts');
    final n = kAlphabetScripts.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(builder: (_) => const AlphabetTab()),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: badgeBgColor(v.color)),
                alignment: Alignment.center,
                child: Icon(v.icon, size: 24, color: v.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AlphaI18n.t(ui, 'tab'),
                        style: TextStyle(
                            color: c.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(AlphaI18n.t(ui, 'scriptsCount').replaceAll('{n}', '$n'),
                        style: TextStyle(
                            color: c.inkSoft, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.inkSoft),
            ],
          ),
        ),
      ),
    );
  }
}
