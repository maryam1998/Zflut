// 📁 مسیر: lib/core/community/content_version.dart
//
// 🔢 «آیا محتوای پیشنهادی عوض شده؟» — فقط یک عدد از Worker/D1 (GET /api/community/ver).
// بدونِ توکن و بدونِ Supabase. زمان‌های بررسی: باز شدنِ اپ، برگشت از پس‌زمینه،
// باز شدنِ صفحه‌ی پیشنهادی، و هر ۵ دقیقه تا وقتی آن صفحه باز است.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tts/tts_config.dart';

class ContentVersion with WidgetsBindingObserver {
  ContentVersion._();
  static final ContentVersion _observer = ContentVersion._();

  // پیشوندِ zflut-home-sugg- از همگام‌سازیِ ابری مستثناست
  static const String _kPref = 'zflut-home-sugg-ver';
  static const Duration _minGap = Duration(seconds: 30);
  static const Duration _every = Duration(minutes: 5);

  /// آخرین نسخه‌ی دیده‌شده؛ فقط وقتی عدد عوض شود به شنونده‌ها خبر می‌دهد.
  static final ValueNotifier<int> value = ValueNotifier<int>(0);

  /// ۰ = نامعلوم (آفلاین یا Workerِ قدیمی) → کش‌ها مثلِ قبل رفتار می‌کنند.
  static int get current => _failed ? 0 : value.value;

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: TtsConfig.backendUrl,
    connectTimeout: const Duration(seconds: 4),
    receiveTimeout: const Duration(seconds: 4),
    validateStatus: (_) => true,
  ));

  static SharedPreferences? _prefs;
  static bool _started = false;
  static bool _failed = false;
  static bool _background = false;
  static int _watchers = 0;
  static Timer? _timer;
  static DateTime? _askedAt;
  static Future<void>? _inflight;

  /// یک‌بار هنگامِ باز شدنِ اپ.
  static void start(SharedPreferences prefs) {
    if (_started) return;
    _started = true;
    _prefs = prefs;
    value.value = prefs.getInt(_kPref) ?? 0;
    WidgetsBinding.instance.addObserver(_observer);
    unawaited(check());
  }

  /// پرسیدنِ نسخه؛ درخواستِ هم‌زمان مشترک است و زودتر از ۳۰ ثانیه دوباره نمی‌پرسد.
  static Future<void> check() {
    final running = _inflight;
    if (running != null) return running;
    final at = _askedAt;
    if (at != null && DateTime.now().difference(at) < _minGap) {
      return Future<void>.value();
    }
    _askedAt = DateTime.now();
    return _inflight = _load().whenComplete(() => _inflight = null);
  }

  static Future<void> _load() async {
    try {
      final res = await _dio.get<dynamic>('/api/community/ver');
      final d = res.data;
      final v = res.statusCode == 200 && d is Map ? (d['v'] as num?)?.toInt() : null;
      if (v == null || v <= 0) {
        _failed = true;
        return;
      }
      _failed = false;
      if (v != value.value) {
        await _prefs?.setInt(_kPref, v);
        value.value = v;
      }
    } catch (_) {
      _failed = true;
    }
  }

  /// صفحه‌ی پیشنهادی باز شد / بسته شد (برای بررسیِ دوره‌ای).
  static void watch() {
    _watchers++;
    _syncTimer();
  }

  static void unwatch() {
    if (_watchers > 0) _watchers--;
    _syncTimer();
  }

  static void _syncTimer() {
    if (_watchers > 0 && !_background) {
      _timer ??= Timer.periodic(_every, (_) => unawaited(check()));
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_background) return;
      _background = false;
      unawaited(check());
      _syncTimer();
    } else if (state != AppLifecycleState.inactive) {
      _background = true;
      _syncTimer();
    }
  }
}
