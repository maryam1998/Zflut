// 🖼 پیش‌نمایشِ لینک (عکس + عنوان) برای «ذخیره‌شده‌ها»ی یوتیوب/اینستاگرام/هر لینکی.
//
// ترتیب:
//  ۱) یوتیوب → عکس مستقیم از i.ytimg.com (بدونِ هیچ درخواستِ اضافه، آنی)
//  ۲) بقیه‌ی لینک‌ها → خواندنِ تگ‌های og:image / og:title از صفحه
//     (اول مستقیم، اگر نشد از پراکسیِ بک‌اند /api/fetch-url)
//  ۳) نتیجه در SharedPreferences کش می‌شود (برای همیشه، هر لینک فقط یک‌بار)
//  اگر چیزی پیدا نشد، کارت همان نمای قبلی را دارد (آیکنِ منبع روی پس‌زمینه‌ی رنگی).
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/worker_auth.dart';
import '../providers/ai_settings_provider.dart';
import '../storage/local_storage.dart' show sharedPrefsProvider;

class LinkPreview {
  final String? image;
  final String? title;
  const LinkPreview({this.image, this.title});

  bool get isEmpty => (image ?? '').isEmpty && (title ?? '').isEmpty;

  Map<String, dynamic> toJson() => {'i': image ?? '', 't': title ?? ''};
  factory LinkPreview.fromJson(Map<String, dynamic> j) => LinkPreview(
        image: (j['i'] as String?)?.isEmpty ?? true ? null : j['i'] as String,
        title: (j['t'] as String?)?.isEmpty ?? true ? null : j['t'] as String,
      );
}

/// شناسه‌ی ویدیوی یوتیوب (watch / youtu.be / shorts / embed / live) یا null.
String? youtubeIdOf(String url) {
  final u = Uri.tryParse(url);
  if (u == null) return null;
  final h = u.host.toLowerCase().replaceFirst(RegExp(r'^(www|m|music)\.'), '');
  final id11 = RegExp(r'^[A-Za-z0-9_-]{11}$');
  String? pick(String? v) => (v != null && id11.hasMatch(v)) ? v : null;
  if (h == 'youtu.be') {
    return u.pathSegments.isEmpty ? null : pick(u.pathSegments.first);
  }
  if (h == 'youtube.com' || h.endsWith('.youtube.com')) {
    final v = pick(u.queryParameters['v']);
    if (v != null) return v;
    final seg = u.pathSegments;
    if (seg.length >= 2 &&
        const {'shorts', 'embed', 'live', 'v'}.contains(seg.first)) {
      return pick(seg[1]);
    }
  }
  return null;
}

String _decode(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&#x27;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .trim();

/// مقدارِ یک تگِ meta (property= یا name=) — ترتیبِ صفت‌ها مهم نیست.
String? _meta(String html, List<String> keys) {
  for (final m in RegExp(r'<meta\s[^>]*>', caseSensitive: false)
      .allMatches(html)) {
    final tag = m.group(0)!;
    final k = RegExp(r'''(?:property|name)\s*=\s*["']([^"']+)["']''',
            caseSensitive: false)
        .firstMatch(tag)
        ?.group(1)
        ?.toLowerCase();
    if (k == null || !keys.contains(k)) continue;
    final v = RegExp(r'''content\s*=\s*["']([^"']*)["']''',
            caseSensitive: false)
        .firstMatch(tag)
        ?.group(1);
    if (v != null && v.trim().isNotEmpty) return _decode(v);
  }
  return null;
}

LinkPreview _parseHtml(String html, String pageUrl) {
  // فقط بخشِ <head> کافی است
  final end = html.toLowerCase().indexOf('</head>');
  final head = end > 0 ? html.substring(0, end) : html;
  var img = _meta(head, ['og:image', 'og:image:url', 'twitter:image']);
  if (img != null && !img.startsWith('http')) {
    img = Uri.tryParse(pageUrl)?.resolve(img).toString();
  }
  var title = _meta(head, ['og:title', 'twitter:title']);
  title ??= RegExp(r'<title[^>]*>([^<]+)</title>', caseSensitive: false)
      .firstMatch(head)
      ?.group(1);
  return LinkPreview(image: img, title: title == null ? null : _decode(title));
}

String _key(String url) => 'lp1-${url.hashCode}';

final Map<String, Future<LinkPreview>> _inflight = {};

/// پیش‌نمایشِ یک لینک؛ هر لینک فقط یک‌بار گرفته می‌شود.
final linkPreviewProvider =
    FutureProvider.family<LinkPreview, String>((ref, url) {
  return _inflight.putIfAbsent(url, () => _load(ref, url));
});

Future<LinkPreview> _load(Ref ref, String url) async {
  final prefs = ref.read(sharedPrefsProvider);
  final cached = prefs.getString(_key(url));
  if (cached != null) {
    try {
      return LinkPreview.fromJson(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {}
  }

  final yt = youtubeIdOf(url);
  if (yt != null) {
    final p = LinkPreview(image: 'https://i.ytimg.com/vi/$yt/hqdefault.jpg');
    await prefs.setString(_key(url), jsonEncode(p.toJson()));
    return p;
  }

  final dio = Dio(BaseOptions(
    responseType: ResponseType.plain,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 10),
    headers: const {
      // بعضی سایت‌ها (اینستاگرام/تلگرام) فقط به کراولرها تگ‌های og می‌دهند
      'User-Agent':
          'Mozilla/5.0 (compatible; facebookexternalhit/1.1; +http://www.facebook.com/externalhit_uatext.php)',
    },
  ));

  var p = const LinkPreview();
  try {
    final r = await dio.get<String>(url);
    p = _parseHtml(r.data ?? '', url);
  } catch (_) {}

  if (p.image == null) {
    try {
      final base = ref.read(aiSettingsProvider).baseUrl;
      await WorkerAuth.ensureFresh();
      final r = await dio.get<String>(
        '$base/api/fetch-url?url=${Uri.encodeComponent(url)}',
        options: Options(headers: WorkerAuth.headers),
      );
      final q = _parseHtml(r.data ?? '', url);
      p = LinkPreview(image: q.image, title: p.title ?? q.title);
    } catch (_) {}
  }

  // شکستِ شبکه را کش نکن (دفعه‌ی بعد دوباره امتحان شود)
  if (!p.isEmpty) {
    await prefs.setString(_key(url), jsonEncode(p.toJson()));
  } else {
    _inflight.remove(url);
  }
  return p;
}

/// تصویرِ بندانگشتیِ لینک؛ تا رسیدنِ عکس (یا اگر نبود) آیکنِ منبع روی پس‌زمینه‌ی رنگی.
class LinkThumb extends ConsumerWidget {
  final String url;
  final IconData icon;
  final Color color;
  final double width;
  final double height;
  final bool showPlay;

  const LinkThumb({
    super.key,
    required this.url,
    required this.icon,
    required this.color,
    this.width = 120,
    this.height = 68,
    this.showPlay = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final img = ref.watch(linkPreviewProvider(url)).maybeWhen(
          data: (p) => p.image,
          orElse: () => youtubeIdOf(url) != null
              ? 'https://i.ytimg.com/vi/${youtubeIdOf(url)}/hqdefault.jpg'
              : null,
        );
    final fallback = Container(
      color: color.withOpacity(0.14),
      alignment: Alignment.center,
      child: Icon(icon, size: 28, color: color),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (img == null)
              fallback
            else
              Image.network(
                img,
                fit: BoxFit.cover,
                cacheWidth: (width * 2).round(),
                errorBuilder: (_, __, ___) => fallback,
                loadingBuilder: (_, child, prog) =>
                    prog == null ? child : fallback,
              ),
            if (showPlay && img != null)
              Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded,
                      size: 20, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
