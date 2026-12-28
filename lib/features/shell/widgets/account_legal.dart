// 📁 مسیر: lib/features/shell/widgets/account_legal.dart
//
// 📄 لینکِ سیاستِ حریم خصوصی (پایینِ آیکون‌های تنظیمات، وسط).

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme_colors.dart';
import '../../../core/tts/tts_config.dart';

class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    return Center(
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: c.teal),
        icon: const Icon(Icons.privacy_tip_outlined, size: 16),
        label: Text(fa ? 'سیاست حریم خصوصی' : 'Privacy policy',
            style: const TextStyle(fontSize: 12)),
        onPressed: () => launchUrl(Uri.parse('${TtsConfig.backendUrl}/privacy'),
            mode: LaunchMode.externalApplication),
      ),
    );
  }
}
