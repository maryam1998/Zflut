// 🎨 تصویرِ AIِ کارت‌های موضوعی: کارت فوراً با PNGِ آماده نشان داده می‌شود؛ تصویرِ اختصاصی در پس‌زمینه
// دانلود، روی دستگاه کش (sembast؛ موبایل = فایل، وب = IndexedDB) و خودکار جایگزین می‌شود.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:sembast/blob.dart';
import 'package:sembast/sembast.dart';

import '../auth/worker_auth.dart';
import '../constants/topic_images.dart' show TopicImage;
import '../storage/db_factory.dart';
import '../tts/tts_config.dart';

/// با عوض‌کردنِ نسخه (هم‌زمان با پیشوندِ `v1:` در Worker) همه‌ی تصویرها تازه می‌شوند.
const String _kVersion = 'v1';

/// آیا برای این کلید تصویرِ AI می‌سازیم؟ (کارت‌های «منبع» مثلِ PDF/یوتیوب همان آیکونِ خودشان)
bool topicArtEligible(String key) => key.isNotEmpty && !key.startsWith('src:');

class TopicArtStore {
  TopicArtStore._();
  static final TopicArtStore instance = TopicArtStore._();

  static const int _parallel = 2;
  static const List<int> _retrySeconds = [20, 45, 120];

  final Map<String, ValueNotifier<Blob?>> _art = {};
  final Set<String> _busy = {};
  final Map<String, DateTime> _notBefore = {};
  final Set<String> _peeking = {}; // درخواستِ «فقط از کش» در جریان
  final Set<String> _wanted = {}; // وسطِ آن، درخواستِ عادی (ساخت) هم رسیده
  final Map<String, DateTime> _peekNotBefore = {};
  final List<String> _queue = [];
  int _running = 0;

  final StoreRef<String, Blob> _store = StoreRef<String, Blob>('art');
  Future<Database>? _db;
  late final Dio _dio = () {
    final d = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      validateStatus: (_) => true,
    ));
    d.interceptors.add(WorkerAuthInterceptor(d));
    return d;
  }();

  Future<Database> get _database => _db ??= openCacheDatabase('topic_art.db');

  ValueNotifier<Blob?> watch(String key) =>
      _art.putIfAbsent(key, () => ValueNotifier<Blob?>(null));

  /// بی‌صدا و بدونِ انتظار؛ هرگز خطا پرتاب نمی‌کند.
  void request(String key, {int attempt = 0}) {
    if (_peeking.contains(key)) _wanted.add(key);
    if (watch(key).value != null || _busy.contains(key)) return;
    final wait = _notBefore[key];
    if (wait != null && DateTime.now().isBefore(wait)) return;
    _busy.add(key);
    unawaited(_load(key, attempt));
  }

  /// فقط تصویرِ آماده (دستگاه یا سرور)؛ هرگز ساختِ تازه درخواست نمی‌کند.
  void peek(String key) {
    if (watch(key).value != null || _busy.contains(key)) return;
    final wait = _peekNotBefore[key];
    if (wait != null && DateTime.now().isBefore(wait)) return;
    _busy.add(key);
    _peeking.add(key);
    unawaited(_load(key, 0));
  }

  Future<void> _load(String key, int attempt) async {
    try {
      final saved =
          await _store.record('$_kVersion|$key').get(await _database);
      if (saved != null) {
        watch(key).value = saved;
        _busy.remove(key);
        _peeking.remove(key);
        _wanted.remove(key);
        return;
      }
    } catch (_) {
      // کشِ دستگاه در دسترس نیست → از شبکه
    }
    _queue.add('$attempt|$key');
    _pump();
  }

  void _pump() {
    while (_running < _parallel && _queue.isNotEmpty) {
      final item = _queue.removeAt(0);
      final cut = item.indexOf('|');
      _running++;
      unawaited(_fetch(item.substring(cut + 1), int.parse(item.substring(0, cut)))
          .whenComplete(() {
        _running--;
        _pump();
      }));
    }
  }

  Future<void> _fetch(String key, int attempt) async {
    var pending = false;
    try {
      final r = await _dio.get<List<int>>(
        '${TtsConfig.backendUrl}/api/topic-image',
        queryParameters: {
          'key': key,
          if (_peeking.contains(key)) 'cached': '1',
        },
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = r.data;
      final type = r.headers.value('content-type') ?? '';
      if (r.statusCode == 200 && bytes != null && type.startsWith('image/')) {
        final blob = Blob.fromList(bytes);
        watch(key).value = blob;
        try {
          await _store.record('$_kVersion|$key').put(await _database, blob);
        } catch (_) {}
      } else {
        pending = r.statusCode == 202;
      }
    } catch (_) {
      // آفلاین → PNGِ آماده می‌ماند
    }
    _busy.remove(key);
    final wasPeek = _peeking.remove(key);
    final wanted = _wanted.remove(key);
    if (watch(key).value != null) return;
    if (wasPeek) {
      _peekNotBefore[key] = DateTime.now().add(const Duration(minutes: 10));
      if (wanted) request(key);
      return;
    }
    if (pending && attempt < _retrySeconds.length) {
      _busy.add(key); // تا زمانِ تلاشِ بعدی دوباره درخواست نشود
      Timer(Duration(seconds: _retrySeconds[attempt]), () {
        _busy.remove(key);
        request(key, attempt: attempt + 1);
      });
    } else {
      _notBefore[key] = DateTime.now().add(const Duration(minutes: 10));
    }
  }
}

/// تصویرِ کارت: اول [asset] (فوری)، بعد تصویرِ AI با محوشدنِ نرم.
class TopicArtImage extends StatefulWidget {
  final String artKey;
  final String asset;
  final double size;
  final IconData fallbackIcon;
  final Color fallbackColor;
  const TopicArtImage({
    super.key,
    required this.artKey,
    required this.asset,
    required this.size,
    required this.fallbackIcon,
    required this.fallbackColor,
  });

  @override
  State<TopicArtImage> createState() => _TopicArtImageState();
}

class _TopicArtImageState extends State<TopicArtImage> {
  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(TopicArtImage old) {
    super.didUpdateWidget(old);
    _ask();
  }

  void _ask() {
    if (topicArtEligible(widget.artKey)) {
      TopicArtStore.instance.request(widget.artKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = TopicImage(
      asset: widget.asset,
      size: widget.size,
      fallbackIcon: widget.fallbackIcon,
      fallbackColor: widget.fallbackColor,
    );
    return ValueListenableBuilder<Blob?>(
      valueListenable: TopicArtStore.instance.watch(widget.artKey),
      builder: (context, blob, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: blob == null
            ? placeholder
            : ClipRRect(
                key: ValueKey(widget.artKey),
                borderRadius: BorderRadius.circular(widget.size * 0.22),
                child: Image.memory(
                  blob.bytes,
                  width: widget.size,
                  height: widget.size,
                  fit: BoxFit.cover,
                  cacheWidth: (widget.size * 3).round(),
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => placeholder,
                ),
              ),
      ),
    );
  }
}
