import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/worker_auth.dart';
import '../../../core/tts/tts_config.dart';

/// 🛠 دکمه‌ی پنل مدیریت؛ فقط اندروید و فقط وقتی Worker حساب را مدیر بداند.
/// خودِ پنل ورودِ جداگانه با ایمیل و رمز دارد.
class AdminPanelRow extends StatefulWidget {
  const AdminPanelRow({super.key});

  @override
  State<AdminPanelRow> createState() => _AdminPanelRowState();
}

class _AdminPanelRowState extends State<AdminPanelRow> {
  late final Future<bool> _isAdmin = _check();

  Future<bool> _check() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final r = await Dio().get<dynamic>(
        '${TtsConfig.backendUrl}/api/admin-check',
        options: Options(headers: WorkerAuth.headers),
      );
      final d = r.data;
      return d is Map && d['admin'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _isAdmin,
        builder: (context, snap) => snap.data != true
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('پنل مدیریت'),
                  onPressed: () => launchUrl(
                    Uri.parse('${TtsConfig.backendUrl}/admin'),
                    mode: LaunchMode.inAppBrowserView,
                  ),
                ),
              ),
      );
}
