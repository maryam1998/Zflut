import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/storage/local_storage.dart' show sharedPrefsProvider;
import '../../../core/tts/tts_config.dart';
import '../../../core/usage/pro_status.dart';
import '../../../core/utils/link_preview.dart' show loadThumb, peekThumb;

/// 📣 تبلیغ‌ها از /api/ads (پنل مدیریت). خاموش یا خطا → چیزی نشان نمی‌دهد.

const _kAdsCache = 'zflut-ads-v1';

List<Map<String, dynamic>> _parseAds(Object? data) {
  final d = data is String ? jsonDecode(data) : data;
  final list = d is Map ? d['ads'] : null;
  if (list is! List) return const [];
  return [for (final a in list) if (a is Map) Map<String, dynamic>.from(a)];
}

/// اول کشِ گوشی (نمایشِ فوری)، بعد سرور. هر ۳۰ دقیقه تازه می‌شود.
final _adsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) async* {
  final timer = Timer(const Duration(minutes: 30), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final prefs = ref.read(sharedPrefsProvider);
  _AdStats.init(prefs);
  try {
    final cached = prefs.getString(_kAdsCache);
    if (cached != null) yield _parseAds(cached);
  } catch (_) {}
  try {
    final r = await Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    )).get<dynamic>('${TtsConfig.backendUrl}/api/ads');
    final d = r.data is String ? jsonDecode(r.data as String) : r.data;
    if (d is Map && d['ads'] is List) {
      await prefs.setString(_kAdsCache, jsonEncode(d));
      yield _parseAds(d);
    }
  } catch (_) {}
});

/// 📊 بازدید/کلیک: صفِ کوچک روی گوشی؛ آفلاین یا خطا → بارِ بعد فرستاده می‌شود.
class _AdStats {
  static const _key = 'zflut-ad-events-v1';
  static SharedPreferences? _prefs;
  static Timer? _timer;
  static bool _sending = false;

  /// هر تبلیغ روی هر گوشی حداکثر هر ۳۰ دقیقه یک بازدید.
  static final Map<int, DateTime> _seen = {};
  static final Map<int, DateTime> _clicked = {};

  static void view(int id) => _add(_seen, id, 'view', const Duration(minutes: 30));
  static void click(int id) => _add(_clicked, id, 'click', const Duration(seconds: 2));

  static void _add(Map<int, DateTime> last, int id, String type, Duration gap) {
    final now = DateTime.now();
    final prev = last[id];
    if (id <= 0 || (prev != null && now.difference(prev) < gap)) return;
    last[id] = now;
    final q = _queue();
    q['$id|$type'] = (q['$id|$type'] ?? 0) + 1;
    _save(q);
    _timer?.cancel();
    // کلیک فوری فرستاده می‌شود (اپ بلافاصله به پس‌زمینه می‌رود)
    _timer = Timer(Duration(seconds: type == 'click' ? 0 : 5), flush);
  }

  static Map<String, int> _queue() {
    try {
      final d = jsonDecode(_prefs?.getString(_key) ?? '{}') as Map;
      return {for (final e in d.entries) '${e.key}': (e.value as num).toInt()};
    } catch (_) {
      return {};
    }
  }

  static void _save(Map<String, int> q) => _prefs?.setString(_key, jsonEncode(q));

  static void init(SharedPreferences prefs) {
    _prefs = prefs;
    flush();
  }

  static Future<void> flush() async {
    if (_sending) return;
    final batch = _queue().entries.take(100).toList();
    if (batch.isEmpty) return;
    _sending = true;
    try {
      await Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      )).post<dynamic>('${TtsConfig.backendUrl}/api/ads/event', data: {
        'events': [
          for (final e in batch)
            {'id': int.parse(e.key.split('|')[0]), 'type': e.key.split('|')[1], 'n': e.value},
        ],
      });
      final q = _queue();
      for (final e in batch) {
        final left = (q[e.key] ?? 0) - e.value;
        if (left > 0) {
          q[e.key] = left;
        } else {
          q.remove(e.key);
        }
      }
      _save(q);
    } catch (_) {
    } finally {
      _sending = false;
    }
  }
}

int _idOf(Map<String, dynamic> a) => (a['id'] as num?)?.toInt() ?? 0;

/// «بازدید» فقط وقتی ثبت می‌شود که کارت واقعاً حدودِ یک ثانیه روی صفحه دیده شود
/// (نه زیرِ صفحه، پشتِ تنظیمات یا در پس‌زمینه).
class _Seen extends StatefulWidget {
  final int id;
  final Widget child;
  _Seen({required this.id, required this.child}) : super(key: ValueKey('ad-seen-$id'));

  @override
  State<_Seen> createState() => _SeenState();
}

class _SeenState extends State<_Seen> {
  Timer? _timer;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 600), (_) {
      _ticks = _visible() ? _ticks + 1 : 0;
      if (_ticks < 2) return;
      _ticks = 0;
      _AdStats.view(widget.id);
    });
  }

  bool _visible() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final hit = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
        hit, box.localToGlobal(box.size.center(Offset.zero)), View.of(context).viewId);
    return hit.path.any((e) => e.target == box);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MetaData(child: widget.child);
}

/// لینک‌ها به ترتیبِ اولویت: لینکِ مارکتِ همین نسخه، بعد لینکِ وب.
/// لینکِ مارکتِ دیگر هرگز باز نمی‌شود.
List<String> _linksOf(Map<String, dynamic> a) {
  var market = '';
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    market = switch (appFlavor) {
      'bazaar' => 'link_bazaar',
      'myket' => 'link_myket',
      'store' => 'link_play',
      _ => '',
    };
  }
  return [
    for (final k in [market, 'link_web'])
      if ('${a[k] ?? ''}'.isNotEmpty) '${a[k]}',
  ];
}

/// تبلیغ‌های یک محلِ نمایش، متناسب با رایگان/Pro بودنِ کاربر.
List<Map<String, dynamic>> _adsFor(WidgetRef ref, String placement) {
  final pro = ref.watch(isProProvider);
  final all = ref.watch(_adsProvider).valueOrNull ?? const [];
  return [
    for (final a in all)
      if (a['placements'] is List &&
          (a['placements'] as List).contains(placement) &&
          a['audience'] != (pro ? 'free' : 'pro') &&
          _linksOf(a).isNotEmpty)
        a,
  ];
}

Future<void> _open(Map<String, dynamic> a) async {
  _AdStats.click(_idOf(a));
  for (final link in _linksOf(a)) {
    try {
      if (await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // مارکت نصب نیست → لینکِ بعدی
    }
  }
}

/// کارت‌های تبلیغِ داخلِ تنظیمات.
class PromoCard extends ConsumerWidget {
  const PromoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ads = _adsFor(ref, 'settings');
    if (ads.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in ads)
          _Seen(id: _idOf(a), child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(a),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if ('${a['image'] ?? ''}'.isNotEmpty)
                      _AdImage(key: ValueKey(a['image']), url: '${a['image']}', height: 120),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text('${a['title'] ?? ''}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          if ('${a['description'] ?? ''}'.isNotEmpty)
                            Text('${a['description']}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )),
      ],
    );
  }
}

/// اسلایدرِ بالای صفحه‌ی اصلی (هر ۵ ثانیه ورق می‌خورد).
class AdSlider extends ConsumerStatefulWidget {
  const AdSlider({super.key});

  @override
  ConsumerState<AdSlider> createState() => _AdSliderState();
}

class _AdSliderState extends ConsumerState<AdSlider> {
  final _pages = PageController();
  Timer? _timer;
  int _page = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_count < 2 || !_pages.hasClients) return;
      _pages.animateToPage((_page + 1) % _count,
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ads = _adsFor(ref, 'home_top');
    _count = ads.length;
    if (ads.isEmpty) return const SizedBox.shrink();
    final page = _page < ads.length ? _page : 0;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 130,
            child: PageView.builder(
              controller: _pages,
              itemCount: ads.length,
              onPageChanged: (i) {
                setState(() => _page = i);
                _restart();
              },
              itemBuilder: (_, i) => _Seen(id: _idOf(ads[i]), child: _slide(ads[i], colors)),
            ),
          ),
          if (ads.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < ads.length; i++)
                    Container(
                      width: i == page ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == page ? colors.primary : colors.outlineVariant,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _slide(Map<String, dynamic> a, ColorScheme colors) {
    final image = '${a['image'] ?? ''}';
    final desc = '${a['description'] ?? ''}';
    final fg = image.isEmpty ? colors.onPrimaryContainer : Colors.white;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(a),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image.isNotEmpty) _AdImage(key: ValueKey(image), url: image),
            Container(
              alignment: AlignmentDirectional.bottomStart,
              padding: const EdgeInsets.all(12),
              decoration: image.isEmpty
                  ? null
                  : const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${a['title'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontWeight: FontWeight.bold)),
                  if (desc.isNotEmpty)
                    Text(desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: fg, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// تصویرِ کش‌شده (حافظه ← فایلِ گوشی ← شبکه).
class _AdImage extends StatefulWidget {
  final String url;
  final double? height;
  const _AdImage({super.key, required this.url, this.height});

  @override
  State<_AdImage> createState() => _AdImageState();
}

class _AdImageState extends State<_AdImage> {
  late final Future<Uint8List?> _bytes = loadThumb(widget.url, previewImage: widget.url);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _bytes,
        initialData: peekThumb(widget.url, previewImage: widget.url),
        builder: (_, snap) {
          final b = snap.data;
          if (b == null) return SizedBox(height: widget.height);
          return Image.memory(b,
              height: widget.height,
              width: double.infinity,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => SizedBox(height: widget.height));
        },
      );
}
