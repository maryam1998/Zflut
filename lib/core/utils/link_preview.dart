// 🖼 پیش‌نمایشِ لینک (عکس + عنوان) برای «ذخیره‌شده‌ها»ی یوتیوب/اینستاگرام/هر لینکی.
//
// ترتیب:
//  ۱) یوتیوب → عکس مستقیم از i.ytimg.com (بدونِ هیچ درخواستِ اضافه، آنی)
//  ۲) بقیه‌ی لینک‌ها → خواندنِ تگ‌های og:image / og:title از صفحه
//     (اول مستقیم، اگر نشد از پراکسیِ بک‌اند /api/fetch-url)
//  ۳) نتیجه در SharedPreferences کش می‌شود (برای همیشه، هر لینک فقط یک‌بار)
//  اگر چیزی پیدا نشد، کارت همان نمای قبلی را دارد (آیکنِ منبع روی پس‌زمینه‌ی رنگی).
import 'dart:convert';
import 'dart:io' show Directory, File;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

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


// ───────────── ⚡ کشِ تصویرِ بندانگشتی (حافظه + فایلِ گوشی) ─────────────
// قبلاً هر بار Image.network دوباره از اینترنت می‌گرفت (بدونِ کشِ دیسک) و روی شبکه‌های کند/فیلتر
// ثانیه‌ها طول می‌کشید. حالا: اول حافظه (آنی) ← بعد فایلِ گوشی (چند میلی‌ثانیه) ← بعد شبکه
// (یک‌بار، و برای همیشه روی گوشی می‌ماند). لیستِ کارت‌ها هم تصویرها را از قبل (پیش‌گرفتن) می‌آورد.
final Map<String, Uint8List> _imgMem = {};
final Map<String, Future<Uint8List?>> _imgInflight = {};
Directory? _imgDir;
final Dio _imgDio = Dio(BaseOptions(
  responseType: ResponseType.bytes,
  connectTimeout: const Duration(seconds: 6),
  receiveTimeout: const Duration(seconds: 10),
));

String _fnv(String s) {
  // FNV-1a ۳۲ بیتی (دو بار با دو بذرِ متفاوت؛ سازگار با وب و موبایل)
  int run(int seed) {
    var h = seed;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  return '${run(0x811c9dc5).toRadixString(16)}${run(0x2545f491).toRadixString(16)}${s.length}';
}

// 🖼 لینکِ تصویری که Worker همراهِ کارت فرستاده (شناسه‌ی ویدیو ← لینک)
final Map<String, String> _serverThumb = {};

void seedThumbUrl(String videoUrl, String? thumb) {
  final id = youtubeIdOf(videoUrl);
  if (id == null || thumb == null || !thumb.startsWith('http')) return;
  _serverThumb[id] = thumb;
}

/// آدرس‌های ممکنِ تصویرِ یک لینک (اولی سریع‌تر/سبک‌تر؛ بقیه جایگزین اگر نشد).
List<String> thumbUrlsFor(String url, {String? previewImage}) {
  final yt = youtubeIdOf(url);
  if (yt != null) {
    final srv = _serverThumb[yt];
    return [
      if (srv != null) srv,
      if (srv != 'https://i.ytimg.com/vi/$yt/mqdefault.jpg') 'https://i.ytimg.com/vi/$yt/mqdefault.jpg',
      'https://i.ytimg.com/vi/$yt/hqdefault.jpg',
      'https://img.youtube.com/vi/$yt/mqdefault.jpg',
    ];
  }
  return [if (previewImage != null && previewImage.isNotEmpty) previewImage];
}

/// اگر تصویر همین الان در حافظه باشد (همزمان) برمی‌گرداند؛ وگرنه null.
Uint8List? peekThumb(String url, {String? previewImage}) {
  for (final u in thumbUrlsFor(url, previewImage: previewImage)) {
    final b = _imgMem[u];
    if (b != null) return b;
  }
  return null;
}

Future<Uint8List?> _loadOne(String imgUrl) async {
  final m = _imgMem[imgUrl];
  if (m != null) return m;
  File? f;
  if (!kIsWeb) {
    try {
      _imgDir ??= Directory('${(await getApplicationSupportDirectory()).path}/thumbs');
      if (!await _imgDir!.exists()) await _imgDir!.create(recursive: true);
      f = File('${_imgDir!.path}/${_fnv(imgUrl)}.img');
      if (await f.exists()) {
        final b = await f.readAsBytes();
        if (b.length > 200) {
          _imgMem[imgUrl] = b;
          return b;
        }
      }
    } catch (_) {
      f = null;
    }
  }
  try {
    final r = await _imgDio.get<List<int>>(imgUrl);
    final data = r.data;
    if (r.statusCode == 200 && data != null && data.length > 200) {
      final b = Uint8List.fromList(data);
      if (_imgMem.length > 200) _imgMem.clear();
      _imgMem[imgUrl] = b;
      if (f != null) {
        try {
          await f.writeAsBytes(b, flush: false);
        } catch (_) {}
      }
      return b;
    }
  } catch (_) {}
  return null;
}

// تصویری که تازه نگرفتیم (اینترنتِ ضعیف/فیلتر) تا یک دقیقه دوباره امتحان نمی‌شود؛ وگرنه با هر جابه‌جاییِ تب
// چند درخواستِ کند (هرکدام تا ۱۶ ثانیه) دوباره راه می‌افتاد. کارت در این مدت با آیکنِ جایگزین دیده می‌شود.
final Map<String, int> _imgFailAt = {};

/// تصویرِ لینک را (حافظه ← گوشی ← شبکه) می‌گیرد؛ هر لینک فقط یک درخواستِ هم‌زمان دارد.
Future<Uint8List?> loadThumb(String url, {String? previewImage}) {
  final urls = thumbUrlsFor(url, previewImage: previewImage);
  if (urls.isEmpty) return Future.value(null);
  final key = urls.first;
  final failedAt = _imgFailAt[key];
  if (failedAt != null && DateTime.now().millisecondsSinceEpoch - failedAt < 60000) {
    return Future.value(null);
  }
  return _imgInflight.putIfAbsent(key, () async {
    try {
      for (final u in urls) {
        final b = await _loadOne(u);
        if (b != null) {
          _imgFailAt.remove(key);
          return b;
        }
      }
      _imgFailAt[key] = DateTime.now().millisecondsSinceEpoch;
      return null;
    } finally {
      // شکست را نگه نمی‌داریم تا بار بعد دوباره امتحان شود
      Future.delayed(const Duration(seconds: 20), () => _imgInflight.remove(key));
    }
  });
}

/// پیش‌گرفتنِ تصویرِ ویدیوها در پس‌زمینه (با رسیدنِ لیست؛ تا کارت‌ها بسازند آماده است).
void prefetchThumbs(Iterable<String> urls) {
  var n = 0;
  for (final u in urls) {
    if (youtubeIdOf(u) == null || peekThumb(u) != null) continue;
    if (++n > 16) break;
    loadThumb(u);
  }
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
    // یوتیوب: بدونِ هیچ Provider/خواندنِ SharedPreferences؛ آدرسِ تصویر از روی شناسه معلوم است
    final isYt = youtubeIdOf(url) != null;
    final prev = isYt
        ? null
        : ref.watch(linkPreviewProvider(url)).maybeWhen(data: (p) => p.image, orElse: () => null);
    final fallback = Container(
      color: color.withOpacity(0.14),
      alignment: Alignment.center,
      child: Icon(icon, size: 28, color: color),
    );
    final hasImg = isYt || (prev != null && prev.isNotEmpty);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!hasImg)
              fallback
            else
              _CachedThumb(
                url: url,
                previewImage: prev,
                cacheWidth: (width * 2).round(),
                fallback: fallback,
              ),
            if (showPlay && hasImg)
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

class _CachedThumb extends StatefulWidget {
  final String url;
  final String? previewImage;
  final int cacheWidth;
  final Widget fallback;
  const _CachedThumb({
    required this.url,
    required this.previewImage,
    required this.cacheWidth,
    required this.fallback,
  });

  @override
  State<_CachedThumb> createState() => _CachedThumbState();
}

class _CachedThumbState extends State<_CachedThumb> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = peekThumb(widget.url, previewImage: widget.previewImage);
    if (_bytes == null) _fetch();
  }

  @override
  void didUpdateWidget(covariant _CachedThumb old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || old.previewImage != widget.previewImage) {
      _bytes = peekThumb(widget.url, previewImage: widget.previewImage);
      if (_bytes == null) _fetch();
    }
  }

  Future<void> _fetch() async {
    final u = widget.url;
    final b = await loadThumb(u, previewImage: widget.previewImage);
    if (!mounted || u != widget.url || b == null) return;
    setState(() => _bytes = b);
  }

  @override
  Widget build(BuildContext context) {
    final b = _bytes;
    if (b == null) return widget.fallback;
    return Image.memory(
      b,
      fit: BoxFit.cover,
      cacheWidth: widget.cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => widget.fallback,
    );
  }
}
