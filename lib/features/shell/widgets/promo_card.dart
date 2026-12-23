import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/tts/tts_config.dart';

/// 📣 کارت تبلیغ اپ‌های دیگر؛ محتوایش از پنل مدیریت می‌آید. خاموش یا خطا → چیزی نشان نمی‌دهد.
class PromoCard extends StatefulWidget {
  const PromoCard({super.key});

  @override
  State<PromoCard> createState() => _PromoCardState();
}

class _PromoCardState extends State<PromoCard> {
  late final Future<Map<dynamic, dynamic>?> _promo = _load();

  Future<Map<dynamic, dynamic>?> _load() async {
    try {
      final r = await Dio().get<dynamic>('${TtsConfig.backendUrl}/api/promo');
      final d = r.data;
      return d is Map && d['on'] == true ? d : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<dynamic, dynamic>?>(
        future: _promo,
        builder: (context, snap) {
          final p = snap.data;
          if (p == null) return const SizedBox.shrink();
          final image = '${p['image'] ?? ''}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => launchUrl(Uri.parse('${p['link']}'),
                    mode: LaunchMode.externalApplication),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (image.isNotEmpty)
                      Image.network(image,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('${p['title']}', textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
